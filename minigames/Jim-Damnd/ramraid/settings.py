"""Player preferences, rebindable driving actions and the settings folio."""
import sqlite3
import pygame as pg
from .audio import MUSIC_CATEGORIES
from .handling import GROUPS, DEFAULTS, load_values
from .storage import read_optional, write_atomic
from .render import WIDTH, HEIGHT, PAPER, GOLD, MUTED, PINK, BLUE, INK, label, hud_text
from .workshop import plate, recess

ACTIONS = {
    "forward": ("Push forward", pg.K_w, pg.K_UP),
    "reverse": ("Brake / reverse", pg.K_s, pg.K_DOWN),
    "left": ("Steer left", pg.K_a, pg.K_LEFT),
    "right": ("Steer right", pg.K_d, pg.K_RIGHT),
    "lock_left": ("Lock left wheels", pg.K_q, None),
    "lock_right": ("Lock right wheels", pg.K_e, None),
    "boost": ("Hazzar boost", pg.K_SPACE, None),
    "lift": ("Lift feet / drift", pg.K_LSHIFT, pg.K_RSHIFT),
    "plant": ("Plant feet / grip", pg.K_LCTRL, pg.K_RCTRL),
    "throw": ("Jim’s throw", pg.K_b, pg.K_RETURN),
}
RESERVED = {pg.K_ESCAPE, pg.K_RETURN, pg.K_KP_ENTER, pg.K_BACKSPACE, pg.K_TAB, pg.K_p, pg.K_m,
            pg.K_F1, pg.K_F2, pg.K_F9, pg.K_EQUALS, pg.K_MINUS, pg.K_KP_MINUS, pg.K_KP_PLUS,
            pg.K_LALT, pg.K_RALT, pg.K_LGUI, pg.K_RGUI}
TABS = ("Sound", "Controls", "Display", "High scores", "Campaign", "Handling")
TEAL = (119, 202, 195)
DARK = (35, 47, 48)


def reserved(action, key):
    return key in RESERVED and (action != "throw" or key != pg.K_RETURN)


class Preferences:
    def __init__(self, path):
        self.path = path
        self.keys = {k: list(v[1:]) for k, v in ACTIONS.items()}
        raw = read_optional(path, {})
        if not isinstance(raw, dict):
            raw = {}
        self.handling = load_values(raw.get("handling"))
        self.muted = raw.get("muted") is True
        for key, default in (("master", 100), ("effects", 100), ("crew", 100), ("music", 40)):
            v = raw.get(key, default)
            setattr(self, key, max(0, min(100, v)) if type(v) is int else default)
        saved_categories = raw.get("music_categories", {})
        if not isinstance(saved_categories, dict):
            saved_categories = {}
        self.music_categories = {key: saved_categories.get(key) is not False for key in MUSIC_CATEGORIES}
        self.text_size = raw.get("text_size", 100)
        if self.text_size not in (85, 100, 115, 130):
            self.text_size = 100
        bindings = raw.get("keys")
        additions = ("throw", "lift", "plant")
        if (isinstance(bindings, dict)
                and set(ACTIONS).difference(additions) <= bindings.keys() <= ACTIONS.keys()
                and all(isinstance(row, list) and len(row) == 2 for row in bindings.values())):
            # Keep older custom bindings, including players already using Shift.
            used = {k for row in bindings.values() for k in row if type(k) is int}
            for action in additions:
                if action not in bindings:
                    free = [k for k in self.keys[action] if k is not None and k not in used]
                    if not free:
                        free = [next(k for k in range(pg.K_a, pg.K_z + 1) if k not in used and not reserved(action, k))]
                    bindings[action] = (free + [None])[:2]
                    used.update(free)
        if isinstance(bindings, dict) and set(bindings) == set(ACTIONS):
            if all(isinstance(row, list) and len(row) == 2 and type(row[0]) is int
                   and all(v is None or (type(v) is int and v > 0 and not reserved(action, v)) for v in row)
                   for action, row in bindings.items()):
                assigned = [k for row in bindings.values() for k in row if k is not None]
                if len(set(assigned)) == len(assigned):
                    self.keys = bindings

    def held(self, action, keys):
        return any(k is not None and k in keys for k in self.keys[action])

    def bind(self, action, col, key):
        if key == pg.K_BACKSPACE and col == 1:
            self.keys[action][1] = None
            return
        if reserved(action, key) or not pg.key.name(key):
            raise ValueError("That key operates a menu. Choose another key.")
        for other, row in self.keys.items():
            if key in row and (other != action or row.index(key) != col):
                raise ValueError("Already assigned to " + ACTIONS[other][0].lower() + ".")
        self.keys[action][col] = key

    def save(self):
        fields = ("handling", "keys", "muted", "master", "effects", "crew", "music", "music_categories", "text_size")
        write_atomic(self.path, {key: getattr(self, key) for key in fields})


class Folio:
    def __init__(self):
        self.group = 0
        self.entry = None
        self.buffer = ""
        self.origin = "title"
        self.custom_scores = False
        self.tab = 0
        self.focus = 0
        self.capture = None
        self.confirm = False
        self.mode = "timed"
        self.rows = []
        self.controls = []
        self.message = ""

    def open(self, app, tab=0, origin="title"):
        app.buttons.clear()
        self.origin = origin
        app.acc = 0
        app.crew_taps.clear()
        self.turn(app, tab)
        app.mode = "settings"

    def turn(self, app, n):
        self.entry = None
        self.tab = n % len(TABS)
        self.focus = 0
        self.capture = None
        self.confirm = False
        self.controls = []
        self.message = ""
        if TABS[self.tab] == "High scores":
            try:
                self.rows = app.board.top(self.mode + ("_custom" if self.custom_scores else ""))
            except (sqlite3.Error, OSError):
                self.rows = []
                self.message = "The score table could not be read."

    def save(self, app):
        app.audio.configure(app.prefs, app.session_mute)
        app.art.text_scale = app.prefs.text_size / 100
        try:
            app.prefs.save()
        except OSError:
            self.message = "Settings apply for this session. The save folder is unavailable."

    def close(self, app):
        app.acc = 0
        app.buttons.clear()
        if self.origin == "title":
            app.to_title()
        else:
            app.mode = self.origin

    def set_value(self, app, row, value):
        key, _, _, low, high, _ = row
        app.prefs.handling[key] = round(max(low, min(high, value)), 6)
        self.save(app)

    def handling_panel(self, app, control):
        names = tuple(GROUPS)
        def page(delta):
            self.group = (self.group + delta) % len(names)
            self.entry = None
            self.focus = 0
        control((165, 199, 55, 32), "‹", lambda: page(-1))
        label(app.canvas, names[self.group], (370, 200), 22, GOLD, "book", "center")
        control((520, 199, 55, 32), "›", lambda: page(1))
        label(app.canvas, "Select a number to type a value", (622, 204), 15, MUTED, "book")
        for i, row in enumerate(GROUPS[names[self.group]]):
            key, name, default, low, high, step = row
            y = 245 + 40 * i
            label(app.canvas, name, (167, y + 3), 18, PAPER, "book")
            label(app.canvas, f"Stock {default:g}", (574, y + 6), 14, MUTED)
            def edit(row=row):
                self.entry = row
                self.buffer = ""
                self.message = f"Enter {row[3]:g} to {row[4]:g}, then press Return."
            def change(delta, row=row):
                self.entry = None
                self.set_value(app, row, app.prefs.handling[row[0]] + delta)
            control((707, y, 46, 32), "−", lambda fn=change, d=step: fn(-d))
            editing = self.entry == row
            value = self.buffer + "_" if editing else f"{app.prefs.handling[key]:g}"
            control((763, y, 120, 32), value, edit, editing)
            control((893, y, 46, 32), "+", lambda fn=change, d=step: fn(d))
        if self.origin == "title":
            control((655, 566, 285, 32), "Test drive · Harebell Ford", app.handling_test)
        def preset(experiment):
            app.prefs.handling.update(DEFAULTS)
            if experiment:
                app.prefs.handling.update(drive=1.25, launch=1.61, plant_rate=2.73, plant_response=6.5)
            self.entry = None
            self.message = ""
            self.save(app)
        control((168, 566, 190, 32), "Factory defaults", lambda: preset(False))
        control((369, 566, 170, 32), "Experiment", lambda: preset(True))

    def key(self, app, key, char=""):
        if self.entry:
            if key == pg.K_ESCAPE:
                self.entry = None
            elif key in (pg.K_RETURN, pg.K_KP_ENTER):
                try:
                    value = float(self.buffer)
                except ValueError:
                    return
                if not self.entry[3] <= value <= self.entry[4]:
                    return
                self.set_value(app, self.entry, value)
                self.entry = None
            elif key == pg.K_BACKSPACE:
                self.buffer = self.buffer[:-1]
            elif char and char in "0123456789." and len(self.buffer) < 10:
                self.buffer += char
            if self.entry is None:
                self.message = ""
            return
        if self.capture:
            if key == pg.K_ESCAPE:
                self.capture = None
                self.message = ""
                return
            try:
                app.prefs.bind(*self.capture, key)
            except ValueError as e:
                self.message = str(e)
            else:
                self.capture = None
                self.message = ""
                self.save(app)
            return
        if key == pg.K_ESCAPE:
            if self.confirm:
                self.confirm = False
            else:
                self.close(app)
        elif key in (pg.K_LEFT, pg.K_RIGHT):
            self.turn(app, self.tab + (-1 if key == pg.K_LEFT else 1))
        elif self.controls:
            if key in (pg.K_UP, pg.K_DOWN, pg.K_TAB):
                self.focus = (self.focus + (-1 if key == pg.K_UP else 1)) % len(self.controls)
            elif key in (pg.K_SPACE, pg.K_RETURN, pg.K_KP_ENTER):
                self.controls[self.focus]()

    def choose_mode(self, app, mode):
        self.mode = mode
        self.turn(app, 3)
        self.focus = 0 if mode == "timed" else 1

    def reset(self, app):
        if not self.confirm:
            self.confirm = True
            self.focus = 1
            return
        try:
            app.treasury.reset()
        except (sqlite3.Error, OSError):
            self.message = "The treasury could not be cleared."
            return
        app.pending.clear()
        app.run_token = None
        app.receipt = None
        app.records = {}
        app.sync_outfit()
        app.summit.selected = next(iter(app.valleys))
        self.confirm = False
        self.focus = 0
        self.message = "Campaign cleared. Jim returns as a Squire."

    def draw(self, app):
        dst = app.canvas
        dst.fill((30, 33, 40))
        dst.blit(app.title_cover, app.cover_pos)
        dst.blit(app.menu_veil, (0, 0))
        plate(dst, (108, 54, 936, 615), (36, 45, 47), (169, 136, 86))
        label(dst, "Settings", (153, 79), 38, PAPER, "serif")
        self.controls = []
        def control(rect, title, action, on=False, checkbox=False):
            r = pg.Rect(rect)
            idx = len(self.controls)
            chosen = self.focus == idx or r.collidepoint(app.pointer)
            plate(dst, r, (59, 81, 77) if on else (41, 53, 56), GOLD if chosen else (120, 107, 79))
            if checkbox:
                box = pg.Rect(r.left + 14, r.centery - 10, 20, 20)
                pg.draw.rect(dst, INK, box)
                pg.draw.rect(dst, TEAL if on else MUTED, box, 1)
                if on:
                    pg.draw.lines(dst, TEAL, False, [(box.x + 3, box.y + 10),
                                  (box.x + 8, box.y + 15), (box.x + 17, box.y + 4)], 3)
                label(dst, title, (box.right + 10, r.centery - 11), 17, PAPER, "book")
            else:
                label(dst, title, (r.centerx, r.centery - 11), 17, PAPER if chosen or on else MUTED, "book", "center")
            app.buttons.append((r, action))
            self.controls.append(action)
        for i, title in enumerate(TABS):
            r = pg.Rect(148 + i * 143, 147, 139, 40)
            plate(dst, r, (85, 64, 49) if i == self.tab else (35, 44, 47), GOLD if i == self.tab else (106, 98, 78))
            label(dst, title, (r.centerx, 154), 17, PAPER if i == self.tab else MUTED, "book", "center")
            app.buttons.append((r, lambda i=i: self.turn(app, i)))
        tx = 168
        p = app.prefs
        title = TABS[self.tab]
        if title == "Handling":
            self.handling_panel(app, control)
        elif title == "Sound":
            def mute():
                p.muted = not app.audio.muted
                app.session_mute = False
                self.save(app)
            label(dst, "Game sound", (tx, 225), 22, PAPER, "book")
            control((722, 218, 220, 42), "Off" if app.audio.muted else "On", mute, not app.audio.muted)
            levels = (("master", "Master volume"), ("effects", "Impacts & effects"),
                      ("crew", "Crew & footsteps"), ("music", "Music volume"))
            for i, (key, caption) in enumerate(levels):
                y = 278 + i * 50
                label(dst, caption, (tx, y), 21, PAPER, "book")
                value = getattr(p, key)
                pg.draw.rect(dst, (24, 31, 34), (450, y + 12, 231, 12))
                pg.draw.rect(dst, TEAL, (450, y + 12, round(231 * value / 100), 12))
                label(dst,f"{value}%", (750, y + 2), 17, GOLD, align="center")
                def adjust(delta, k=key):
                    setattr(p, k, max(0, min(100, getattr(p, k) + delta)))
                    self.save(app)
                    if k != "music":
                        app.play_chime("foot" if k == "crew" else "coin")
                control((799, y - 4, 55, 39), "−", lambda fn=adjust: fn(-10))
                control((868, y - 4, 55, 39), "+", lambda fn=adjust: fn(10))
            label(dst, "Music categories", (tx, 485), 20, GOLD, "book")
            def toggle_category(key):
                p.music_categories[key] = not p.music_categories[key]
                self.save(app)
            x = tx
            for key, caption in MUSIC_CATEGORIES.items():
                width = 300 if key == "swears" else 224
                control((x, 523, width, 44), caption, lambda k=key: toggle_category(k),
                        on=p.music_categories[key], checkbox=True)
                x += width + 13
        elif title == "Controls":
            label(dst, "Driving action", (tx, 204), 16, GOLD, "book")
            label(dst, "Primary", (648, 204), 16, GOLD, "book", "center")
            label(dst, "Alternate", (843, 204), 16, GOLD, "book", "center")
            for i, (action, (name, *_)) in enumerate(ACTIONS.items()):
                y = 228 + i * 34
                label(dst, name, (tx, y + 4), 20, PAPER, "book")
                for col, x in enumerate((563, 758)):
                    val = p.keys[action][col]
                    listening = self.capture == (action, col)
                    def listen(a=action, c=col):
                        self.capture = (a, c)
                        self.message = "Press a driving key. Esc cancels."
                    control((x, y, 170, 31), "Press a key…" if listening else pg.key.name(val).upper() if val else "—", listen, listening)
            def defaults():
                p.keys = {k: list(v[1:]) for k, v in ACTIONS.items()}
                self.capture = None
                self.message = "Default driving keys restored."
                self.save(app)
            control((718, 576, 210, 36), "Restore defaults", defaults)
        elif title == "Display":
            label(dst, "Driving HUD text", (tx, 248), 24, PAPER, "book")
            for i, value in enumerate((85, 100, 115, 130)):
                def change(v=value):
                    p.text_size = v
                    self.save(app)
                control((tx + i * 155, 310, 141, 48),f"{value}%", change, p.text_size == value)
            sample = hud_text("Hazzar", round(26 * app.art.text_scale))
            dst.blit(sample, (tx, 399))
        elif title == "High scores":
            for i, mode in enumerate(("timed", "destruction")):
                control((tx + i * 191, 209, 182, 37), mode.title(), lambda m=mode: self.choose_mode(app, m), self.mode == mode)
            def switch_board():
                self.custom_scores = not self.custom_scores
                self.turn(app, self.tab)
            control((715, 209, 242, 37), "Custom handling" if self.custom_scores else "Standard handling", switch_board)
            for caption, x, align in (("Rank", 175, "left"), ("Score", 523, "right"), ("Gates", 657, "right"), ("Distance", 804, "right"), ("Date", 956, "right")):
                label(dst, caption, (x, 263), 15, GOLD, "book", align)
            if not self.rows:
                label(dst, "The first place on this board is still open.", (tx, 344), 23, MUTED, "book")
            for i, row in enumerate(self.rows):
                y = 296 + i * 35
                pg.draw.line(dst, (69, 77, 74), (168, y + 29), (967, y + 29))
                for value, x, align in ((f"{i+1:02}", 175, "left"), (f"{row.score:,}", 523, "right"), (str(row.zones), 657, "right"), (f"{row.metres:,} m", 804, "right"), (row.date, 956, "right")):
                    label(dst, value, (x, y), 16, GOLD if i == 0 else PAPER, align=align)
        else:
            label(dst, "Queen’s Revenge", (tx, 235), 32, PAPER, "serif")
            label(dst, "Clear the six valleys, gold, honours and workshop fittings.", (tx, 299), 20, MUTED, "book")
            if self.origin != "title":
                label(dst, "Return to the title screen to reset the campaign.", (tx, 408), 18, MUTED)
            elif self.confirm:
                label(dst, "Erase this campaign and return Jim to his starting rank?", (tx, 369), 20, PINK, "book")
                control((tx, 432, 234, 46), "Erase campaign", lambda: self.reset(app))
                control((tx + 254, 432, 160, 46), "Keep campaign", lambda: setattr(self, "confirm", False))
            else:
                control((tx, 385, 260, 48), "Clear campaign progress", lambda: self.reset(app))
        if self.message:
            label(dst, self.message, (tx, 599), 14, TEAL, "book")
        back = pg.Rect(148, 619, 100, 32)
        label(dst, "‹  Back", (back.x + 6, back.y + 1), 18, GOLD, "book")
        app.buttons.append((back, lambda: self.close(app)))
        if self.controls:
            self.focus = min(self.focus, len(self.controls) - 1)
