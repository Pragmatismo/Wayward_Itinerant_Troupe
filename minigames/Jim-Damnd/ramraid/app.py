import argparse
from dataclasses import replace
import sqlite3
import uuid
import secrets
from pathlib import Path
import pygame as pg
from .common import ROOT, ASSETS, WIDTH, HEIGHT, read_json
from .riders import DEFENDERS
from .handling import DEFAULTS
from .physics import Controls
from .game import Race, STEP
from .render import (
    Renderer,
    Sprites,
    Camera,
    panel,
    label,
    font,
    button,
    INK,
    PAPER,
    GOLD,
    MUTED,
    PINK,
)
from .storage import folder, course_id, write_atomic, read_optional
from .audio import Audio, MIXER_RATE
from .editor import Workshop
from .campaign import Treasury, Record, VALLEYS
from .valley_ui import SummitMap, checks, honour_icon
from .workshop import RamWorkshop
from .equipment import Outfit
from .arcade import Arcade
from .scoreboard import Scoreboard
from .settings import Preferences, Folio
from . import arcade_ui


def default_window_size(desktop):
    # Leave space for the window manager and desktop panel, including on small laptops.
    w, h = desktop
    scale = min(2.0, w * .96 / WIDTH, h * .92 / HEIGHT)
    return max(1, int(WIDTH * scale)), max(1, int(HEIGHT * scale))


class App:
    def __init__(self, data, window=None, mute=False):
        pg.mixer.pre_init(MIXER_RATE, -16, 2, 512)
        pg.init()
        if window is None:
            window = default_window_size(pg.display.get_desktop_sizes()[0])
        self.window = pg.display.set_mode(window, pg.RESIZABLE)
        self.canvas = pg.Surface((WIDTH, HEIGHT)).convert()
        pg.display.set_caption("Jim Damnd’s Battering Ram 2")
        self.assets = Sprites()
        self.art = Renderer(self.assets)
        icon = self.assets.get("ram", "i0.7")[0]
        pg.display.set_icon(pg.transform.smoothscale(icon, (48, 48)))
        self.catalog = read_json(ASSETS / "catalog.json")
        self.kits = read_json(ASSETS / "prefabs.json")
        self.original = data
        self.active = data
        self.scores = read_optional(folder() / "records.json", {})
        if not isinstance(self.scores, dict):
            self.scores = {}
        self.audio = Audio()
        self.prefs = Preferences(folder() / "settings.json")
        self.session_mute = mute
        self.audio.configure(self.prefs, self.session_mute)
        self.art.text_scale = self.prefs.text_size / 100
        self.settings = Folio()
        self.title_focus = 0
        self.board = Scoreboard(folder() / "arcade.sqlite3")
        self.arcade_token = None
        self.arcade_rank = None
        self.score_queue = {}
        self.score_retry = 0
        self.result_tick = 0
        self.grain = pg.image.load(str(ASSETS / "arcade" / "ground-grain.png")).convert()
        self.alive = True
        self.mode = "title"
        self.help_back = "title"
        self.race = None
        self.editor = None
        self.cam = None
        self.buttons = []
        self.acc = 0.0
        self.held_keys = set()
        self.crew_taps = set()
        self.testing = False
        self.archive_notice = ""
        self.result_saved = False
        self.flash_msg = ""
        self.flash_until = 0
        self.zoom = 1.0
        self.viewport = None
        cover = self.art.cover
        factor = max(WIDTH / cover.get_width(), HEIGHT / cover.get_height())
        self.title_cover = pg.transform.smoothscale_by(cover, factor)
        self.cover_pos = ((WIDTH - self.title_cover.get_width()) // 2, 0)
        self.menu_veil = pg.Surface((WIDTH, HEIGHT), pg.SRCALPHA)
        self.menu_veil.fill((21, 25, 33, 211))
        self.valleys = {key: read_json(ROOT / "maps" / (key + ".json")) for key in VALLEYS}
        self.summit = SummitMap(self.valleys)
        self.bench = RamWorkshop()
        self.outfit = Outfit()
        self.pointer = (-999, -999)
        self.treasury = Treasury(folder() / "campaign.sqlite3")
        self.records = {}
        self.run_token = None
        self.pending = {}
        self.first_conquest = False
        self.retry_save_at = 0
        self.audience = None
        self.audience_image = None
        self.receipt = None
        self.sync_outfit()

    def toast(self, msg):
        self.flash_msg = msg
        self.flash_until = pg.time.get_ticks() + 3600

    def sync_outfit(self):
        try:
            self.outfit = self.treasury.outfit()
            self.records = self.treasury.read()
        except (OSError, sqlite3.Error):
            self.toast("The workshop ledger could not be read.")

    def play_chime(self, key):
        clip = self.audio.clips.get(key)
        if clip and not self.audio.muted:
            clip.play()

    def open_campaign(self):
        self.dispose_arcade()
        self.bank_run()
        self.flush_records()
        try:
            self.sync_outfit()
            self.audience = self.treasury.next_audience()
            if self.audience is not None:
                self.audience_image = pg.image.load(str(ASSETS / "audiences" / f"{self.audience}.webp")).convert_alpha()
        except (OSError, sqlite3.Error):
            self.toast("Campaign records could not be read.")
        self.run_token = None
        self.mode = "audience" if self.audience is not None else "campaign"
        self.acc = 0.0

    def dismiss_audience(self):
        try:
            self.treasury.dismiss(self.audience)
        except (OSError, sqlite3.Error):
            self.toast("The royal audience could not be saved.")
            return
        self.audience = None
        self.open_campaign()

    def inspect_valley(self, key):
        if key == "home":
            self.sync_outfit()
            self.bench.open()
            self.summit.selected = key
            self.mode = "keep"
        elif key in self.valleys:
            self.summit.selected = key
            self.mode = "briefing"

    def launch_valley(self):
        self.start(self.valleys[self.summit.selected], campaign=True)

    def handling_test(self):
        self.start(self.valleys["harebell"])
        self.race.handling_practice = True
        for piece in self.race.world.actors:
            if piece.spec.get("behavior") in DEFENDERS:
                self.race.world.remove(piece)
        self.toast("F2   Tune handling     F9   Restart     Esc   Finish test")

    def finish_handling_test(self):
        self.to_title()
        self.settings.open(self, 5)

    def replay(self):
        if self.race and self.race.handling_practice:
            self.handling_test()
            return
        if self.race and self.race.arcade:
            self.start_arcade(self.race.arcade.mode)
            return
        self.start(self.active, self.testing, campaign=self.run_token is not None)

    def flush_records(self):
        for token, (key, record) in list(self.pending.items()):
            try:
                receipt = self.treasury.save(token, key, record)
                if token == self.run_token:
                    self.receipt = receipt
            except (OSError, sqlite3.Error):
                self.retry_save_at = pg.time.get_ticks() + 2500
                self.toast("Treasury save pending. Check the save folder is writable.")
                break
            else:
                del self.pending[token]

    def bank_run(self):
        if not self.run_token or not self.race or self.receipt is not None:
            return
        race = self.race
        medals = race.campaign_medals()
        self.pending[self.run_token] = (
            race.valley.rules["id"],
            Record(race.gold, race.valley.cleared, race.status == "finished", race.score, medals),
        )
        self.flush_records()

    def start(self, data, testing=False, campaign=False):
        self.crew_taps.clear()
        self.dispose_arcade()
        self.bank_run()
        self.run_token = uuid.uuid4().hex if campaign else None
        self.receipt = None
        self.first_conquest = False
        self.active = data
        self.testing = testing
        if campaign:
            self.sync_outfit()
        self.race = Race(
            data,
            self.catalog,
            self.kits,
            self.assets.meta,
            loadout=self.outfit.loadout if campaign else None,
            cheer_seed=secrets.randbits(56),
        )
        if campaign:
            self.race.valley.rated = True
        self.race.ram.handling = self.prefs.handling
        self.cam = Camera(*data["spawn"])
        self.mode = "race"
        self.acc = 0.0
        self.result_saved = False
        self.archive_notice = ""
        if campaign:
            key = data["campaign"]["id"]
            record = self.records.get(key, Record())
            self.first_conquest = not record.won

    def dispose_arcade(self):
        if self.race and self.race.arcade:
            self.race.world.close()

    def to_title(self):
        self.bank_run()
        self.dispose_arcade()
        self.run_token = None
        self.testing = False
        self.race = self.cam = None
        self.mode = "title"
        self.acc = 0.0

    def open_scores(self, mode):
        self.dispose_arcade()
        self.settings.custom_scores = self.custom_run
        self.settings.mode = mode
        self.settings.open(self, 3)

    @property
    def enemies_unlocked(self):
        return all(self.records.get(key, Record()).won for key in VALLEYS)

    def title_action(self, index):
        self.title_focus = index
        if index < 2:
            self.start_arcade(("timed", "destruction")[index])
        elif index == 2:
            self.open_campaign()
        elif index == 3:
            self.toast("Enemies — coming soon" if self.enemies_unlocked else "Conquer all six valleys to unlock Enemies.")
        elif index == 4:
            self.workshop()
        else:
            self.settings.open(self)

    def start_arcade(self, mode, seed=None):
        self.crew_taps.clear()
        self.bank_run()
        self.dispose_arcade()
        self.run_token = None
        self.arcade_token = uuid.uuid4().hex
        self.arcade_rank = None
        run = Arcade(mode, secrets.randbits(56) if seed is None else seed, self.catalog, self.kits, self.grain, self.assets.warm)
        self.race = Race(run.data, self.catalog, self.kits, self.assets.meta, arcade=run)
        self.race.ram.handling = self.prefs.handling
        self.custom_run = False
        self.active = run.data
        self.cam = Camera(*run.data["spawn"])
        self.testing = self.result_saved = False
        self.mode = "race"
        self.acc = 0.0

    def arcade_metres(self):
        return max(0, round(self.race.progress_y - self.race.data["spawn"][1]))

    def bank_arcade(self):
        r = self.race
        if not (r and r.arcade and r.status != "running" and self.arcade_token and self.arcade_rank is None):
            return
        mode = r.arcade.mode + ("_custom" if self.custom_run else "")
        self.score_queue[self.arcade_token] = (mode, r.score, r.arcade.cleared, self.arcade_metres())
        self.flush_scores()

    def flush_scores(self):
        for token, values in tuple(self.score_queue.items()):
            try:
                rank = self.board.record(token, *values)
            except (OSError, sqlite3.Error):
                self.score_retry = pg.time.get_ticks() + 4000
                self.toast("Score save pending. Check the save folder.")
                break
            del self.score_queue[token]
            if token == self.arcade_token:
                self.arcade_rank = rank

    def start_custom(self):
        data = read_optional(folder() / "custom-course.json", None)
        if data:
            self.start(data)
        else:
            self.toast("Save a course in the map editor first.")

    def workshop(self):
        if self.race and self.race.arcade:
            self.to_title()
        if not (self.editor and self.testing):
            course = (
                self.active
                if self.mode not in ("title", "help")
                else read_optional(folder() / "custom-course.json", self.original)
            )
            self.editor = Workshop(course, self.catalog, self.kits, self.assets)
            if self.cam and self.mode not in ("title", "help"):
                self.editor.cam = Camera(self.cam.x, self.cam.y)
        self.mode = "editor"
        self.acc = 0.0

    def test_drive(self):
        self.start(self.editor.data, True)

    def end(self):
        if self.race.handling_practice:
            self.finish_handling_test()
            return
        if self.result_saved:
            return
        self.result_saved = True
        self.mode = "results"
        if self.race.arcade:
            self.bank_arcade()
            self.result_tick = pg.time.get_ticks()
            if self.arcade_rank is not None and self.arcade_rank <= 3:
                self.play_chime("finish")
            return
        if self.run_token:
            self.bank_run()
            self.sync_outfit()
            self.archive_notice = "Campaign treasury"
            return
        if self.testing:
            self.archive_notice = "Workshop test drive"
            return
        key = course_id(self.active)
        r = self.race
        old = self.scores.get(key, {"score": 0, "time": None})
        if r.status == "finished":
            time = min(old.get("time") or r.time, r.time)
            self.scores[key] = {"score": max(r.score, old["score"]), "time": time}
            try:
                write_atomic(folder() / "records.json", self.scores)
            except OSError:
                self.archive_notice = "Record kept for this session only"
        if not self.archive_notice:
            self.archive_notice = (
                "New course record"
                if r.status == "finished" and r.score > old["score"]
                else (
                    f'Course record  {old["score"]:06d}'
                    if r.status == "finished"
                    else "Reach the toll to bank your score"
                )
            )

    def back(self):
        if self.mode in ("race", "pause") and self.race.handling_practice:
            self.finish_handling_test()
            return
        if self.mode == "editor":
            if self.editor.changes and not self.editor.exit_armed:
                self.editor.exit_armed = True
                self.editor.notify("Unsaved edits. Esc again to discard, Ctrl+S to save.")
                return
            self.editor = None
            self.testing = False
            self.mode = "title"
        elif self.mode == "aftermath":
            if self.race.aftermath >= 0.55:
                self.end()
        elif self.mode in ("fitting", "cabinet"):
            self.bench.hover = self.bench.pinned = None
            self.mode = "keep"
        elif self.mode in ("briefing", "keep"):
            self.mode = "campaign"
        elif self.mode == "results" and self.run_token:
            self.open_campaign()
        elif self.mode == "race":
            self.mode = "pause"
            self.acc = 0.0
        elif self.mode == "pause":
            self.mode = "race"
            self.acc = 0.0
        elif self.mode == "help":
            self.mode = self.help_back
        elif self.mode == "results" and self.race.arcade:
            self.to_title()
        elif self.mode == "results" and self.testing:
            self.mode = "editor"
        elif self.mode == "title":
            self.alive = False
        else:
            self.mode = "title"

    def display_rect(self):
        w, h = self.window.get_size()
        s = min(w / WIDTH, h / HEIGHT)
        dw, dh = max(1, round(WIDTH * s)), max(1, round(HEIGHT * s))
        return pg.Rect((w - dw) // 2, (h - dh) // 2, dw, dh)

    def logical(self, pos):
        r = self.display_rect()
        return ((pos[0] - r.x) * WIDTH / r.w, (pos[1] - r.y) * HEIGHT / r.h)

    def click_button(self, rect, text, action, selected=True):
        r = pg.Rect(rect)
        button(self.canvas, r, text, selected)
        self.buttons.append((r, action))

    def help(self):
        self.help_back = self.mode if self.mode != "race" else "pause"
        self.mode = "help"
        self.acc = 0.0

    def handle(self, event):
        if self.mode == "editor" and self.editor.dialog and event.type == pg.KEYDOWN:
            self.editor.dialog_key(event)
            return
        if event.type == pg.QUIT:
            self.bank_arcade()
            self.dispose_arcade()
            self.bank_run()
            self.alive = False
            return
        if event.type == getattr(pg, "WINDOWFOCUSLOST", -1):
            self.held_keys.clear()
            self.crew_taps.clear()
            if self.mode == "race":
                self.mode = "pause"
                self.acc = 0.0
            return
        if event.type == pg.KEYUP:
            self.held_keys.discard(event.key)
            return
        if event.type == pg.MOUSEMOTION:
            self.pointer = self.logical(event.pos)
            return
        if event.type == getattr(pg, "WINDOWLEAVE", -1):
            self.pointer = (-999, -999)
            return
        if event.type == pg.MOUSEBUTTONDOWN and event.button in (1, 3):
            pos = self.pointer = self.logical(event.pos)
            if self.mode == "editor":
                if self.editor.click(pos, event.button) == "test":
                    self.test_drive()
            elif event.button == 1:
                for rect, action in self.buttons:
                    if rect.collidepoint(pos):
                        action()
                        break
            return
        if event.type == pg.MOUSEWHEEL and self.mode == "editor" and not self.editor.dialog:
            self.editor.cycle_item(-event.y)
            return
        if event.type != pg.KEYDOWN:
            return
        k = event.key
        # A short tap can be pressed and released between two display frames.
        # Read the modifiers at the instant of Jim's shout.
        repeated = k in self.held_keys or getattr(event, "repeat", False)
        self.held_keys.add(k)
        if k == pg.K_F2:
            if not repeated:
                if self.mode == "settings":
                    self.settings.close(self)
                else:
                    self.settings.open(self, 5, origin=self.mode)
            return
        if self.mode == "race" and not repeated:
            for action in ("lift", "plant"):
                if k in self.prefs.keys[action]:
                    self.crew_taps.add(action)
        if self.mode == "audience":
            if not repeated and k in (pg.K_RETURN, pg.K_SPACE, pg.K_ESCAPE):
                self.dismiss_audience()
            return
        if self.mode == "settings":
            self.settings.key(self, k, getattr(event, "unicode", ""))
            return
        if self.mode == "race" and k in self.prefs.keys["throw"]:
            if not repeated:
                self.race.throw()
            return
        if self.mode == "race" and k in self.prefs.keys["boost"]:
            if repeated:
                return
            self.race.shout(
                reverse=self.prefs.held("reverse", self.held_keys),
                left_lock=self.prefs.held("lock_left", self.held_keys),
                right_lock=self.prefs.held("lock_right", self.held_keys),
            )
            return
        self.pointer = (-999, -999)
        if k == pg.K_ESCAPE:
            self.back()
            return
        if k == pg.K_m:
            self.prefs.muted = not self.audio.muted
            self.session_mute = False
            self.settings.save(self)
            self.toast("Sound off" if self.audio.muted else "Sound on")
            return
        if k == pg.K_F1:
            if self.mode == "title":
                self.settings.open(self, 1)
            elif self.mode == "help":
                self.back()
            elif self.mode not in ("editor", "aftermath"):
                self.help()
            return
        if self.mode == "title":
            if k in (pg.K_RETURN, pg.K_SPACE):
                self.title_action(self.title_focus)
            elif k in (pg.K_UP, pg.K_LEFT, pg.K_DOWN, pg.K_RIGHT, pg.K_TAB):
                self.title_focus = (self.title_focus + (-1 if k in (pg.K_UP, pg.K_LEFT) else 1)) % len(arcade_ui.CHOICES)
            elif k == pg.K_e:
                self.workshop()
            elif k == pg.K_c:
                self.start_custom()
            elif k == pg.K_v:
                self.open_campaign()
        elif self.mode == "campaign":
            choices = [*self.valleys, "home"]
            if k in (pg.K_LEFT, pg.K_RIGHT, pg.K_UP, pg.K_DOWN, pg.K_TAB):
                i = choices.index(self.summit.selected)
                self.summit.selected = choices[
                    (i + (-1 if k in (pg.K_LEFT, pg.K_UP) else 1)) % len(choices)
                ]
            elif k in (pg.K_RETURN, pg.K_SPACE):
                self.inspect_valley(self.summit.selected)
            elif k == pg.K_h:
                self.inspect_valley("home")
        elif self.mode == "briefing" and k in (pg.K_RETURN, pg.K_SPACE):
            self.launch_valley()
        elif self.mode in ("keep", "fitting", "cabinet"):
            self.bench.key(self, k, getattr(event, "mod", 0))
        elif self.mode == "aftermath" and k in (pg.K_RETURN, pg.K_SPACE):
            self.back()
        elif self.mode in ("race", "pause", "results"):
            if self.mode == "results" and self.run_token and k in (pg.K_RETURN, pg.K_t):
                self.open_campaign()
            elif k == pg.K_F9 or (k == pg.K_RETURN and self.mode == "results"):
                self.replay()
            elif (k == pg.K_p and self.mode in ("race", "pause")) or (k == pg.K_RETURN and self.mode == "pause"):
                self.back()
            elif k == pg.K_t and self.mode != "race":
                if self.run_token:
                    self.open_campaign()
                elif self.testing:
                    self.mode = "editor"
                else:
                    self.to_title()
            elif k in (pg.K_MINUS, pg.K_EQUALS, pg.K_KP_MINUS, pg.K_KP_PLUS):
                self.zoom = max(
                    0.8,
                    min(1.25, self.zoom + (-0.05 if k in (pg.K_MINUS, pg.K_KP_MINUS) else 0.05)),
                )
        elif self.mode == "editor":
            e = self.editor
            if k == pg.K_TAB:
                e.cycle_group(-1 if getattr(event, "mod", 0) & pg.KMOD_SHIFT else 1)
            elif k in (pg.K_LEFTBRACKET, pg.K_RIGHTBRACKET):
                e.cycle_item(1 if k == pg.K_RIGHTBRACKET else -1)
            elif k == pg.K_r:
                e.angle = (e.angle + 90) % 360
            elif k == pg.K_g:
                e.snap = {1: 2, 2: 4, 4: 0.5, 0.5: 1}[e.snap]
            elif k == pg.K_z:
                e.undo()
            elif getattr(event, "mod", 0) & pg.KMOD_CTRL:
                if k == pg.K_s and event.mod & pg.KMOD_SHIFT:
                    e.open_dialog("name")
                elif k == pg.K_s:
                    e.save()
                elif k == pg.K_n:
                    e.new_layout()
                elif k == pg.K_o:
                    e.open_dialog("open")
            elif k == pg.K_F5:
                self.test_drive()
        elif self.mode == "help" and k == pg.K_RETURN:
            self.back()

    def advance(self, dt, ctl=None):
        self.audio.music.update()
        if self.pending and pg.time.get_ticks() >= self.retry_save_at:
            self.flush_records()
        if self.score_queue and pg.time.get_ticks() >= self.score_retry:
            self.flush_scores()
        if self.mode == "editor":
            self.editor.pan(pg.key.get_pressed(), dt)
            return
        if self.mode == "aftermath":
            if self.race.advance_aftermath(min(dt, 0.15)):
                self.end()
            return
        if self.mode != "race":
            self.crew_taps.clear()
            return
        keyboard = ctl is None
        if keyboard:
            def held(action):
                return self.prefs.held(action, self.held_keys)
            ctl = Controls(push=int(held("forward")) - int(held("reverse")),
                          steer=int(held("right")) - int(held("left")),
                          left_lock=held("lock_left"), right_lock=held("lock_right"),
                          lift=held("lift"), plant=held("plant"))
        self.acc += min(0.15, dt)
        if self.race.arcade and not self.custom_run and self.acc >= STEP:
            self.custom_run = self.prefs.handling != DEFAULTS
        while self.acc >= STEP and self.race.status == "running":
            step_controls = ctl
            if self.crew_taps:
                if keyboard:
                    step_controls = replace(ctl, lift=ctl.lift or "lift" in self.crew_taps,
                                            plant=ctl.plant or "plant" in self.crew_taps)
                self.crew_taps.clear()
            self.race.step(step_controls, STEP)
            self.acc -= STEP
        if any(e in ("wood", "tile", "stone", "thud") for e in self.race.events):
            self.cam.shake = min(2.3, self.cam.shake + 0.6)
        self.audio.race(self.race)
        self.cam.follow(self.race.ram, dt)
        if self.race.status != "running":
            self.bank_arcade()
            if self.race.valley or self.race.arcade or self.race.status == "wrecked":
                self.mode = "aftermath"
                self.acc = 0
            else:
                self.end()

    def draw_title(self):
        arcade_ui.title(self)

    def drive_guide(self):
        self.canvas.fill(INK)
        label(self.canvas, "Driving the ram", (68, 49), 35, PAPER, "serif")
        label(
            self.canvas,
            "CAMPAIGN   •   BREACH FOUR BARRIERS, THEN BREAK THE THRONE.",
            (70, 109),
            15,
            GOLD,
        )
        def binding(action):
            return " / ".join(pg.key.name(k).upper() for k in self.prefs.keys[action] if k is not None)
        lines = [
            (binding("forward"), "The bearers push. Give them distance to get the ram moving."),
            (binding("reverse"), "Brake. Keep holding once stopped to push backwards."),
            (binding("left").split(" / ")[0] + " / " + binding("right").split(" / ")[0], "Steer the front axle. Enter wide and aim the nose through the gap."),
            (
                binding("lock_left").split(" / ")[0] + " / " + binding("lock_right").split(" / ")[0],
                "Hold to lock the left or right wheels. Release when the nose comes round.",
            ),
            (binding("lift"), "Lift feet. Hold to swing the nose into the slide."),
            (binding("plant"), "Plant feet. Hold to pull the slide towards the nose and shed speed."),
            (binding("boost"), "Jim shouts! Hold reverse for a backwards jolt or a wheel lock to pivot."),
            (binding("throw"), "Jim throws straight ahead. In Arcade, collect a rock, bomb or rocket first."),
            ("APPLES & ALE", "Refill Hazzar. Time a shout within half a second of hitting spikes or blades."),
            ("CREW CHEER", "Smash enough in quick succession to hear “For the Queen!” and surge forward."),
            ("GOLD", "Campaign gold goes home after the Queen takes her tax."),
            (
                "BOOT / HORN / AEGIS",
                "Temporary speed, impact strength or protection. Ride over the plinth.",
            ),
            (
                "HEALTH & CLOCK",
                "Defenders and marked traps hurt the ram. Ordinary walls cost speed.",
            ),
            (
                "MULTIPLIER",
                "Smash enough before the gate to raise the score multiplier. A miss resets it to ×1.",
            ),
            ("VALLEY BANKS", "Carve the slopes at either edge. Hold forward on the descent to build speed."),
            ("−  /  +", "Adjust the chase distance."),
            ("P  /  F9  /  M", "Pause, restart the run or toggle sound."),
        ]
        for i, (a, b) in enumerate(lines):
            y = 142 + i * 27
            label(self.canvas, a, (72, y), 16, GOLD)
            label(self.canvas, b, (290, y), 14, PAPER)
        self.click_button((70, 613, 240, 44), "ENTER   Back", self.back)

    def draw_overlay(self):
        dst = self.canvas
        shade = pg.Surface((WIDTH, HEIGHT), pg.SRCALPHA)
        shade.fill((19, 20, 28, 151))
        dst.blit(shade, (0, 0))
        rect = (WIDTH // 2 - 245, 132, 490, 468)
        if self.mode == "results" and self.race.arcade:
            arcade_ui.result(self)
            return
        panel(dst, rect, GOLD)
        x = WIDTH // 2
        if self.mode == "pause":
            label(dst, "The crew waits", (x, 168), 33, PAPER, "serif", "center")
            label(dst, self.race.district, (x, 227), 14, GOLD, align="center")
            self.click_button((x - 156, 282, 312, 48), "P   Back to the raid", self.back)
            self.click_button(
                (x - 156, 348, 312, 40),
                "F9   Start again",
                self.replay,
                False,
            )
            if self.run_token:
                self.click_button(
                    (x - 156, 403, 312, 40), "T   Return to the summit", self.open_campaign, False
                )
                label(
                    dst,
                    f"{self.race.gold} gold secured this run",
                    (x, 475),
                    15,
                    GOLD,
                    align="center",
                )
            elif not self.race.arcade:
                self.click_button(
                    (x - 156, 403, 312, 40), "Map workshop", self.workshop, False
                )
            if not self.testing and not self.run_token:
                self.click_button(
                    (x - 156, 458, 312, 40),
                    "T   Title screen",
                    self.to_title,
                    False,
                )
            label(dst, "F1   Driving guide", (x, 543), 13, MUTED, align="center")
        elif self.race.valley:
            self.draw_campaign_result(x)
        else:
            r = self.race
            label(
                dst,
                "North Toll breached" if r.status == "finished" else "The ram broke" if r.status == "wrecked" else "The bell tolls",
                (x, 154),
                29,
                PAPER,
                "serif",
                "center",
            )
            label(dst, self.archive_notice.upper(), (x, 208), 13, GOLD, align="center")
            label(dst, f"{r.score:06d}", (x, 234), 48, GOLD, align="center")
            for i, (name, v) in enumerate(
                [
                    ("Gold looted", f"{r.gold} G"),
                    ("Food gathered", r.food),
                    ("Pieces / units cleared", r.broken),
                    ("Time bonus", f"+{r.time_bonus}"),
                    ("Race time", f"{r.time:.2f} s"),
                ]
            ):
                label(dst, name, (x - 171, 311 + i * 26), 14, MUTED)
                label(dst, str(v), (x + 171, 311 + i * 26), 14, PAPER, align="right")
            self.click_button(
                (x - 171, 461, 342, 43),
                "ENTER   Ride again",
                lambda: self.start(self.active, self.testing),
            )
            if self.testing:
                self.click_button(
                    (x - 171, 521, 342, 38), "Back to workshop", self.workshop, False
                )
            else:
                self.click_button(
                    (x - 171, 521, 342, 38),
                    "T   Title screen",
                    self.to_title,
                    False,
                )

    def draw_campaign_result(self, x):
        dst = self.canvas
        r = self.race
        v = r.valley
        won = r.status == "finished"
        label(
            dst,
            "Congratulations, Jim!" if won else "The ram is broken",
            (x, 150),
            30,
            PAPER,
            "serif",
            "center",
        )
        headline = (
            (v.stage["name"] + " has fallen")
            if won
            else {"timeout": "The crew missed the bell"}.get(r.status, "The carriage gave out")
        )
        label(dst, headline, (x, 198), 16, GOLD if won else PINK, align="center")
        checks(dst, x, 238, r.campaign_medals() if v.rated else v.cleared, 18)
        for i, (title, value) in enumerate(
            [
                ("Valley", r.data["name"]),
                ("Score", f"{r.score:,}"),
                ("Gold after tax", f"{self.receipt[1]} G  ({self.receipt[0]}% of {r.gold} G taxed)" if self.receipt else f"{r.gold} G"),
                ("Stages passed", f"{v.cleared} of 5"),
            ]
        ):
            label(dst, title, (x - 195, 289 + 26 * i), 14, MUTED)
            label(dst, value, (x + 195, 289 + 26 * i), 14, PAPER, align="right")
        if won and self.run_token:
            honour = "Honour awarded" if self.first_conquest else "Honour held"
            award = honour + "  ·  " + v.rules["reward"]
            left = x - (font(15).size(award)[0] + 39) / 2
            honour_icon(dst, self.assets, v.rules["trophy"], left + 16, 425)
            label(dst, award, (left + 39, 415), 15, GOLD)
        elif not won:
            label(
                dst,
                "Jim and the bearers have returned to the keep.",
                (x, 417),
                13,
                MUTED,
                align="center",
            )
        if not self.run_token:
            self.click_button((x - 173, 466, 346, 41), "ENTER   Repeat practice run", self.replay)
            if self.testing:
                self.click_button(
                    (x - 173, 522, 346, 38), "Back to workshop", self.workshop, False
                )
            return
        self.click_button(
            (x - 173, 466, 346, 41), "ENTER   Return to the summit", self.open_campaign
        )
        self.click_button(
            (x - 173, 522, 346, 38), "F9   Ride this valley again", self.replay, False
        )

    def draw(self):
        self.buttons = []
        if self.mode == "title":
            self.draw_title()
        elif self.mode == "settings":
            self.settings.draw(self)
        elif self.mode == "audience":
            self.summit.draw(self)
            self.buttons.clear()
            rect = self.audience_image.get_rect(center=(WIDTH//2, HEIGHT//2))
            self.canvas.blit(self.audience_image, rect)
            self.buttons.append((pg.Rect(rect.x+rect.w*.52, rect.y+rect.h*.78, rect.w*.46, rect.h*.20), self.dismiss_audience))
        elif self.mode == "campaign":
            self.summit.draw(self)
        elif self.mode == "briefing":
            self.summit.sheet(self)
        elif self.mode == "keep":
            self.bench.overview(self)
        elif self.mode == "fitting":
            self.bench.fitter(self)
        elif self.mode == "cabinet":
            self.bench.cabinet_view(self)
        elif self.mode == "help":
            self.drive_guide()
        elif self.mode == "editor":
            self.editor.draw(self.canvas, self.art, self.logical(pg.mouse.get_pos()))
        else:
            target = self.canvas
            if abs(self.zoom - 1) > 0.001:
                shape = (round(WIDTH / self.zoom), round(HEIGHT / self.zoom))
                if not self.viewport or self.viewport.get_size() != shape:
                    self.viewport = pg.Surface(shape)
                target = self.viewport
            self.art.world(target, self.race, self.cam)
            if target != self.canvas:
                pg.transform.scale(target, (WIDTH, HEIGHT), self.canvas)
            self.art.hud(self.canvas, self.race)
            if self.mode == "aftermath":
                x = WIDTH // 2
                panel(self.canvas, (x - 167, 94, 334, 47), GOLD)
                phrase = (
                    "The throne is broken!"
                    if self.race.status == "finished"
                    else "Back to the mountain!"
                )
                label(self.canvas, phrase, (x, 100), 23, PAPER, "serif", "center")
            if self.mode in ("pause", "results"):
                self.draw_overlay()
        if pg.time.get_ticks() < self.flash_until:
            panel(self.canvas, (WIDTH // 2 - 225, HEIGHT - 50, 450, 30))
            label(self.canvas, self.flash_msg, (WIDTH // 2, HEIGHT - 44), 13, PAPER, align="center")
        rect = self.display_rect()
        if self.window.get_size() == (WIDTH, HEIGHT):
            self.window.blit(self.canvas, (0, 0))
        else:
            self.window.fill(INK)
            self.window.blit(pg.transform.scale(self.canvas, rect.size), rect)
        pg.display.flip()

    def loop(self):
        clock = pg.time.Clock()
        while self.alive:
            dt = clock.tick(60) / 1000
            for event in pg.event.get():
                self.handle(event)
            self.advance(dt)
            self.draw()


def main():
    p = argparse.ArgumentParser(description="Jim Damnd’s Battering Ram 2")
    p.add_argument("--map", type=Path, default=ROOT / "maps" / "outskirts.json", help="Course JSON")
    p.add_argument("--mute", action="store_true", help="Launch without sound")
    p.add_argument("--drive", action="store_true", help="Skip title screen")
    p.add_argument("--workshop", action="store_true", help="Start in the map editor")
    p.add_argument("--campaign", action="store_true", help="Open the summit level select")
    p.add_argument(
        "--workbench", action="store_true", help="Open the battering ram upgrade workshop"
    )
    p.add_argument("--arcade", choices=("timed", "destruction"), help="Start an endless arcade run")
    p.add_argument("--seed", type=int, help="Arcade landscape seed")
    args = p.parse_args()
    app = App(read_json(args.map), mute=args.mute)
    if args.arcade:
        app.start_arcade(args.arcade, args.seed)
    elif args.workshop:
        app.workshop()
    elif args.workbench:
        app.open_campaign()
        app.inspect_valley("home")
    elif args.campaign:
        app.open_campaign()
    elif args.drive:
        key = app.original.get("campaign", {}).get("id")
        route = app.original
        if key in app.valleys and "description" not in route["campaign"]:
            route = {
                **route,
                "campaign": {
                    **route["campaign"],
                    "description": app.valleys[key]["campaign"]["description"],
                },
            }
        if key in app.valleys and route == app.valleys[key]:
            app.open_campaign()
            app.summit.selected = key
            app.launch_valley()
        else:
            app.start(app.original)
    try:
        app.loop()
    finally:
        app.bank_arcade()
        app.flush_scores()
        app.dispose_arcade()
        app.bank_run()
        pg.quit()
