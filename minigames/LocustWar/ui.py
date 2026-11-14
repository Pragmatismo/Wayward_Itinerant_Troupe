"""Tk desktop interface. Simulation work never touches Tk's main thread."""
from __future__ import annotations

import json
import math
import queue
import random
import threading
import time
import tkinter as tk
from tkinter import filedialog, messagebox, ttk
from uuid import uuid4

from .art import Assets, FieldRenderer
from .catalog import UNITS, APPARATUS, SPECIAL_DESCRIPTIONS
from .progression import Profile, campaign_config
from .simulation import BattleConfig, Simulation
from .navigation import PADDING
from .replay import interpolate_frame, write_replay
from .report import BattleReport
from .render_cache import Camera, FrameReader, PlaybackClock, RenderCancelled, bake_replay, MAX_DISPLAY_FPS

BG = "#f4f1e8"
PAPER = "#fffcf4"
INK = "#213d30"
MUTED = "#748074"
GREEN = "#2f573d"
LIME = "#d9e8ab"
LINE = "#dedfd0"
ORANGE = "#c87743"


class GameApp:
    def __init__(self, root, profile_path=None):
        self.root = root
        root.title("Locust War · Field command")
        root.geometry("1440x940")
        root.minsize(1100, 760)
        root.configure(bg=BG)
        self.profile = Profile(profile_path)
        self.assets = Assets(root)
        self.mode = "campaign"
        self.level = self.profile.campaign_level
        self.rows, self.cols, self.locust_count, self.seed = 6, 6, 120, random.randrange(1000000)
        self.placements, self.apparatus = [], []
        self.selected = "chicken"
        self.state = "planning"
        self.result = None
        self.frames = []
        self.frame_index = 0
        self.intermediate_frames = 5
        self.subframe = 6
        self.tail_age = 0.
        self.report_window = None
        self.report_shown = False
        self.playing = False
        self.tick_id = None
        self.movie = self.reader = self.clock = None
        self.movie_item = self.movie_photo = None
        self.render_cancel = None
        self.simulation_cancel = None
        self.render_camera = None
        self.render_generation = 0
        self.view_after_id = None
        self.resume_position = 0.
        self.resume_after_render = True
        self.display_deadline = 0.
        self.last_uploaded = -1
        self.display_request = 0
        self.requested_frame = -1
        self.speed = 1.0
        self.events = queue.Queue()
        self.run_id = None
        self.cutscene = None
        self.last_draw = 0
        self.closing = False
        self.lab = None
        self._build()
        self._apply_campaign()
        self._refresh_library()
        self._refresh()
        self.root.protocol("WM_DELETE_WINDOW", self._close)
        self.root.after(100, self._poll)

    def _label(self, parent, text, size=11, color=INK, bold=False, bg=None, **kw):
        return tk.Label(parent, text=text, font=("DejaVu Sans", size, "bold" if bold else "normal"),
                        bg=bg or parent.cget("bg"), fg=color, **kw)

    def _button(self, parent, text, command, primary=False, **kw):
        padx, pady = kw.pop("padx", 15), kw.pop("pady", 10)
        return tk.Button(parent, text=text, command=command, font=("DejaVu Sans", 10, "bold"),
                         bg=GREEN if primary else PAPER, fg="white" if primary else INK,
                         activebackground="#467052" if primary else LIME,
                         activeforeground="white" if primary else INK, relief="flat", bd=0,
                         padx=padx, pady=pady, cursor="hand2", highlightthickness=0, **kw)

    def _build(self):
        header = tk.Frame(self.root, bg=INK, height=91)
        header.pack(fill="x")
        header.pack_propagate(False)
        brand = tk.Frame(header, bg=INK)
        brand.pack(side="left", padx=25, pady=13)
        self._label(brand, "LOCUST WAR", 24, "#f4f3d9", True).pack(anchor="w")
        self._label(brand, "A LITTLE ECOSYSTEM. A BIG APPETITE.", 8, "#b7c7a8").pack(anchor="w")
        self.currency_label = self._label(header, "", 12, LIME, True)
        self.currency_label.pack(side="right", padx=25)
        self._button(header, "Field guide  ↗", self._guide).pack(side="right", padx=6)
        self._button(header, "Upgrade grove", self._open_lab).pack(side="right", padx=6)

        top = tk.Frame(self.root, bg=BG)
        top.pack(fill="x", padx=24, pady=(19, 15))
        titles = tk.Frame(top, bg=BG)
        titles.pack(side="left")
        self.heading = self._label(titles, "The first swarm", 23, INK, True)
        self.heading.pack(anchor="w")
        self.subtitle = self._label(titles, "Place your flock. Let nature take it from here.", 10, MUTED)
        self.subtitle.pack(anchor="w", pady=(4, 0))
        self.settings_button = self._button(top, "Field settings  ⚙", self._settings)
        self.settings_button.pack(side="right", padx=(14, 0))
        self.sandbox_button = self._button(top, "Sandbox", lambda: self._set_mode("sandbox"))
        self.sandbox_button.pack(side="right")
        self.campaign_button = self._button(top, "Campaign", lambda: self._set_mode("campaign"))
        self.campaign_button.pack(side="right", padx=(0, 4))

        body = tk.Frame(self.root, bg=BG)
        body.pack(fill="both", expand=True, padx=24)
        self.library = tk.Frame(body, bg=PAPER, width=252, highlightbackground=LINE, highlightthickness=1)
        self.library.pack(side="left", fill="y", padx=(0, 17))
        self.library.pack_propagate(False)
        self.library_scroll = tk.Canvas(self.library, bg=PAPER, bd=0, highlightthickness=0)
        library_bar = ttk.Scrollbar(self.library, orient="vertical", command=self.library_scroll.yview)
        library_bar.pack(side="right", fill="y")
        self.library_scroll.pack(side="left", fill="both", expand=True)
        self.library_scroll.configure(yscrollcommand=library_bar.set)
        self.library_content = tk.Frame(self.library_scroll, bg=PAPER)
        self.library_window = self.library_scroll.create_window((0, 0), window=self.library_content, anchor="nw")
        self.library_content.bind("<Configure>", lambda e: self.library_scroll.configure(scrollregion=self.library_scroll.bbox("all")))
        self.library_scroll.bind("<Configure>", lambda e: self.library_scroll.itemconfigure(self.library_window, width=e.width))

        right = tk.Frame(body, bg=BG)
        right.pack(side="left", fill="both", expand=True)
        info = tk.Frame(right, bg=PAPER, highlightbackground=LINE, highlightthickness=1)
        info.pack(fill="x", pady=(0, 10))
        self.map_info = self._label(info, "", 10, INK, True, padx=15, pady=12)
        self.map_info.pack(side="left")
        self.stage_info = self._label(info, "PLANNING PHASE", 9, GREEN, True, padx=15)
        self.stage_info.pack(side="right")
        viewport = tk.Frame(right, bg=BG)
        viewport.pack(fill="both", expand=True)
        self.canvas = tk.Canvas(viewport, bg="#b5bc8c", bd=0, highlightthickness=0)
        vbar = ttk.Scrollbar(viewport, orient="vertical", command=lambda *args: self._scroll("y", *args))
        hbar = ttk.Scrollbar(viewport, orient="horizontal", command=lambda *args: self._scroll("x", *args))
        self.canvas.configure(xscrollcommand=hbar.set, yscrollcommand=vbar.set)
        viewport.rowconfigure(0, weight=1)
        viewport.columnconfigure(0, weight=1)
        self.canvas.grid(row=0, column=0, sticky="nsew")
        vbar.grid(row=0, column=1, sticky="ns")
        hbar.grid(row=1, column=0, sticky="ew")
        self.renderer = FieldRenderer(self.canvas, self.assets)
        self.canvas.bind("<Configure>", lambda e: self._draw())
        self.canvas.bind("<Button-1>", self._place)
        self.canvas.bind("<Button-3>", self._remove)
        self.canvas.bind("<ButtonPress-2>", lambda e: self.canvas.scan_mark(e.x, e.y))
        self.canvas.bind("<B2-Motion>", self._pan)
        self.canvas.bind("<MouseWheel>", lambda e: self._scroll("y", "scroll", -1 if e.delta > 0 else 1, "units"))
        self.canvas.bind("<Button-4>", lambda e: self._scroll("y", "scroll", -1, "units"))
        self.canvas.bind("<Button-5>", lambda e: self._scroll("y", "scroll", 1, "units"))
        self.canvas.bind("<Control-MouseWheel>", lambda e: self._zoom(1.25 if e.delta > 0 else .8))
        self.canvas.bind("<Control-Button-4>", lambda e: self._zoom(1.25))
        self.canvas.bind("<Control-Button-5>", lambda e: self._zoom(.8))

        legend = tk.Frame(right, bg=BG)
        legend.pack(fill="x", pady=(8, 7))
        self._label(legend, "● THIRST", 8, "#4787a2", True).pack(side="left", padx=(0, 14))
        self._label(legend, "● FULLNESS", 8, GREEN, True).pack(side="left", padx=(0, 14))
        self._label(legend, "● SPECIAL CHARGE", 8, "#80548f", True).pack(side="left")
        self._button(legend, "Fit", self._fit_view, padx=8, pady=2).pack(side="right")
        self._button(legend, "+", lambda: self._zoom(1.25), padx=10, pady=2).pack(side="right", padx=2)
        self.zoom_label = self._label(legend, "FIT", 8, MUTED, width=6)
        self.zoom_label.pack(side="right")
        self._button(legend, "−", lambda: self._zoom(.8), padx=10, pady=2).pack(side="right", padx=2)

        self.replay_bar = tk.Frame(right, bg=PAPER, highlightbackground=LINE, highlightthickness=1)
        self.replay_label = self._label(self.replay_bar, "TURN 0", 9, INK, True, width=13)
        self.replay_label.pack(side="left", padx=6)
        self.pause_button = self._button(self.replay_bar, "Pause", self._toggle_play)
        self.pause_button.pack(side="left")
        self._button(self.replay_bar, "↺", self._restart).pack(side="left")
        self.speed_button = self._button(self.replay_bar, "1×", self._cycle_speed)
        self.speed_button.pack(side="left")
        self.timeline = tk.Scale(self.replay_bar, from_=0, to=1, orient="horizontal", showvalue=False,
                                 command=self._seek, bg=PAPER, troughcolor=LINE, highlightthickness=0,
                                 bd=0, sliderrelief="flat", activebackground=GREEN)
        self.timeline.pack(side="left", fill="x", expand=True, padx=8)
        self._button(self.replay_bar, "Save replay", self._export).pack(side="right")
        self._button(self.replay_bar, "Report", self._show_report, padx=10).pack(side="right")

        self.note = self._label(right, "", 10, MUTED, anchor="w", justify="left", wraplength=900)
        self.note.pack(fill="x", pady=(7, 4))

        footer = tk.Frame(self.root, bg=PAPER, highlightbackground=LINE, highlightthickness=1)
        footer.pack(fill="x", padx=24, pady=(12, 20))
        count = tk.Frame(footer, bg=PAPER)
        count.pack(side="left", padx=17, pady=11)
        self.budget_label = self._label(count, "", 13, INK, True)
        self.budget_label.pack(anchor="w")
        self.roster_label = self._label(count, "", 9, MUTED)
        self.roster_label.pack(anchor="w", pady=(3, 0))
        self.play_button = self._button(footer, "Release the flock  →", self._start, primary=True, width=23)
        self.play_button.pack(side="right", padx=13, pady=10)
        self.clear_button = self._button(footer, "Clear field", self._clear)
        self.clear_button.pack(side="right", padx=4)
        self.auto_button = self._button(footer, "Quick formation", self._auto)
        self.auto_button.pack(side="right", padx=4)

    def _apply_campaign(self):
        if self.mode == "campaign":
            cfg = campaign_config(self.level)
            self.rows, self.cols, self.locust_count = cfg["rows"], cfg["cols"], cfg["locusts"]
            self.budget = cfg["budget"]
            self.spawn_rate = cfg["spawn_per_turn"]
        else:
            self.budget = 2500
            self.spawn_rate = max(1, min(12, self.locust_count // 35))

    def _set_mode(self, mode):
        if self.state in ("calculating", "rendering"):
            return
        self.mode = mode
        self.level = self.profile.campaign_level
        self._new_plan()

    def _new_plan(self):
        self._discard_movie()
        if self.report_window and self.report_window.winfo_exists():
            self.report_window.destroy()
        self.level = self.profile.campaign_level
        self.state = "planning"
        self.playing = False
        self.result = None
        self.frames = []
        self.subframe, self.tail_age = self.intermediate_frames + 1, 0.
        self.report_shown = False
        self.placements, self.apparatus = [], []
        self.seed = random.randrange(1000000)
        self._apply_campaign()
        self.replay_bar.pack_forget()
        self._refresh_library()
        self._refresh()

    def _spent(self):
        return sum(UNITS[p["kind"]]["cost"] for p in self.placements) + sum(APPARATUS[p["kind"]]["cost"] for p in self.apparatus)

    def _refresh_library(self):
        scroll_position = self.library_scroll.yview()[0]
        for child in self.library_content.winfo_children():
            child.destroy()
        self._label(self.library_content, "YOUR FIELD CREW", 9, MUTED, True).pack(anchor="w", padx=15, pady=(14, 8))
        self.cards = {}
        for kind, data in UNITS.items():
            unlocked = kind in self.profile.unlocked
            selected = kind == self.selected
            card = tk.Frame(self.library_content, bg=LIME if selected else PAPER,
                            highlightbackground=GREEN if selected else LINE, highlightthickness=1, cursor="hand2")
            card.pack(fill="x", padx=10, pady=3)
            pic = self._label(card, "", bg=card.cget("bg"))
            pic.configure(image=self.assets.photo(kind, 43))
            pic.pack(side="left", padx=(7, 6), pady=5)
            text = tk.Frame(card, bg=card.cget("bg"))
            text.pack(side="left", fill="both", expand=True, pady=6)
            title = self._label(text, data["name"], 9 if len(data["name"]) > 12 else 10, INK if unlocked else MUTED, True)
            title.pack(anchor="w")
            self._label(text, data["role"], 8, MUTED).pack(anchor="w")
            cost = self._label(card, f'{data["cost"]}' if unlocked else "–", 9, GREEN if unlocked else MUTED, True)
            cost.pack(side="right", padx=8)
            def bind_all(widget, command):
                widget.bind("<Button-1>", lambda e: command())
                for child in widget.winfo_children():
                    bind_all(child, command)
            bind_all(card, lambda k=kind: self._select(k))
            self.cards[kind] = card
        self._label(self.library_content, "FIELD APPARATUS", 9, MUTED, True).pack(anchor="w", padx=15, pady=(15, 7))
        for kind, data in APPARATUS.items():
            selected = kind == self.selected
            btn = tk.Button(self.library_content,
                            text=f'  {data["name"]}  ·  Lv {self.profile.apparatus_levels[kind]}  ·  {data["cost"]}',
                            image=self.assets.photo(kind, 27), compound="left", anchor="w",
                            bg=LIME if selected else PAPER, fg=INK, activebackground=LIME,
                            relief="flat", bd=0, font=("DejaVu Sans", 9), padx=7, pady=5,
                            cursor="hand2", command=lambda k=kind: self._select(k))
            btn.pack(fill="x", padx=11, pady=2)
        self._label(self.library_content, "Flock funds reset each round.\nManure buys permanent upgrades.", 8, MUTED,
                    justify="left").pack(anchor="w", padx=15, pady=(13, 7))
        self._bind_scroll(self.library_content, self.library_scroll)
        self.root.after_idle(lambda: self.library_scroll.yview_moveto(scroll_position) if not self.closing else None)

    def _bind_scroll(self, widget, canvas):
        widget.bind("<MouseWheel>", lambda e: canvas.yview_scroll(-1 if e.delta > 0 else 1, "units"))
        widget.bind("<Button-4>", lambda e: canvas.yview_scroll(-1, "units"))
        widget.bind("<Button-5>", lambda e: canvas.yview_scroll(1, "units"))
        for child in widget.winfo_children():
            self._bind_scroll(child, canvas)

    def _select(self, kind):
        if self.state != "planning":
            return
        if kind in UNITS and kind not in self.profile.unlocked:
            self._open_lab(kind)
            return
        self.selected = kind
        self._refresh_library()
        self._refresh()

    def _refresh(self):
        self.currency_label.configure(text=f"✦  {self.profile.manure:,} MANURE")
        names = ["The first swarm", "Hungry on the horizon", "A gathering cloud", "Keep the green alive", "The great migration"]
        self.heading.configure(text=(f"{self.level:02d}  /  {names[min(self.level - 1, 4)]}" if self.mode == "campaign" else "Your field. Your experiment."))
        self.campaign_button.configure(bg=LIME if self.mode == "campaign" else PAPER)
        self.sandbox_button.configure(bg=LIME if self.mode == "sandbox" else PAPER)
        self.map_info.configure(text=f"{self.rows} × {self.cols} PLANTS     /     {self.locust_count:,} LOCUSTS     /     SEED {self.seed}")
        self.stage_info.configure(text={"planning": "01  /  PLAN YOUR DEFENCE", "calculating": "02  /  THE FLOCK TAKES FLIGHT", "rendering": "02  /  PREPARING THE REPLAY", "replay": "03  /  WATCH IT UNFOLD"}[self.state])
        self.budget_label.configure(text=f"{self.budget - self._spent():,} / {self.budget:,} flock funds")
        self.roster_label.configure(text=f"{len(self.placements)} predators  ·  {len(self.apparatus)} helpers  ·  release turns 1 / 5 / 10")
        planning = self.state == "planning"
        for btn in (self.auto_button, self.clear_button, self.settings_button):
            btn.configure(state="normal" if planning else "disabled")
        passed = self.result is not None and self.result.victory
        self.play_button.configure(text="Release the flock  →" if planning else "Preparing replay…" if self.state in ("calculating", "rendering") else "Next field  →" if passed else "Retry",
                                   state="disabled" if self.state in ("calculating", "rendering") or (planning and not self.placements) else "normal",
                                   command=self._start if planning else self._new_plan if passed else self._retry)
        if planning:
            self.note.configure(fg=MUTED)
            if self.selected in UNITS:
                data = UNITS[self.selected]
                self.note.configure(text=f'{data["name"]} · Click a slot between plant rows. Right-click removes. Ctrl+scroll zooms; middle-drag pans.')
            else:
                self.note.configure(text=f'{APPARATUS[self.selected]["name"]} · Place in the empty soil apron left of the crops. Right-click removes.')
        self._draw()

    def _planning_frame(self):
        return {"turn": 0, "units": [], "locusts": [], "effects": [], "eaten": 0, "spawned": 0,
                "plants": [{"id": r * self.cols + c, "x": c + .5, "y": r + .5, "leaves": [3] * 24, "stalk": True}
                           for r in range(self.rows) for c in range(self.cols)]}

    def _camera(self):
        return Camera(max(300, self.canvas.winfo_width()), max(220, self.canvas.winfo_height()),
                      self.renderer.zoom, round(self.canvas.canvasx(0)), round(self.canvas.canvasy(0)))

    def _draw(self):
        if self.closing or not self.canvas.winfo_exists():
            return
        if (self.state == "rendering" and self.render_camera is not None
                and self.render_camera != self._camera()):
            if self.render_cancel:
                self.render_cancel.set()
            self._queue_view()
        if self.state == "replay" and self.movie is not None:
            if self.movie.camera == self._camera():
                self._present_when_ready(round(self.clock.position()))
                return
            self._queue_view()
        # Setup/camera previews may render live. The playback path never does.
        if self.frames and self.state != "planning":
            current = self.frames[self.frame_index]
            frame = interpolate_frame(self.frames[max(0, self.frame_index-1)], current,
                                      self.subframe/(self.intermediate_frames+1), self.tail_age)
        else:
            frame = self._planning_frame()
        self.movie_item = self.movie_photo = None
        self.last_uploaded = -1
        self.renderer.draw(frame, self.rows, self.cols, placements=self.placements, apparatus=self.apparatus,
                           selected=self.selected, placement_mode=self.state == "planning")

    def _queue_view(self):
        if self.view_after_id is None:
            self.resume_position = self.clock.position() if self.clock else self.resume_position
            if self.state == "replay":
                self.resume_after_render = self.playing
            if self.clock:
                self.clock.pause()
            self.playing = False
            self._cancel_tick()
        else:
            self.root.after_cancel(self.view_after_id)
        self.view_after_id = self.root.after(180, self._prepare_replay)

    def _discard_movie(self):
        self._cancel_tick()
        if self.view_after_id is not None:
            self.root.after_cancel(self.view_after_id)
            self.view_after_id = None
        self.render_generation += 1
        if self.simulation_cancel is not None:
            self.simulation_cancel.set()
        if self.render_cancel is not None:
            self.render_cancel.set()
        if self.reader is not None:
            self.reader.close()
        if self.movie is not None:
            self.movie.close()
        self.movie = self.reader = self.clock = None
        self.render_camera = None
        self.movie_item = self.movie_photo = None
        self.last_uploaded = -1

    def _prepare_replay(self):
        self.view_after_id = None
        if self.closing or not self.frames:
            return
        self._discard_movie()
        generation = self.render_generation
        cancel = self.render_cancel = threading.Event()
        camera = self.render_camera = self._camera()
        frames, rows, cols, intermediate = self.frames, self.rows, self.cols, self.intermediate_frames
        self.state = "rendering"
        self.playing = False
        if not self.cutscene:
            self._show_cutscene()
        self.progress.stop()
        self.progress.configure(mode="determinate", maximum=100, value=0)
        self.calc_status.configure(text="Preparing every frame for smooth playback…")
        self.pause_button.configure(state="disabled", text="Preparing…")
        self._refresh()
        def worker():
            try:
                archive = bake_replay(frames, rows, cols, intermediate, camera,
                    lambda done, total: self.events.put(("render_progress", (generation, done, total))), cancel)
                if cancel.is_set() or self.closing:
                    archive.close()
                else:
                    self.events.put(("rendered", (generation, archive)))
            except RenderCancelled:
                pass
            except Exception as exc:
                self.events.put(("render_error", (generation, str(exc))))
        threading.Thread(target=worker, name="locust-war-render", daemon=True).start()

    def _finish_render(self, generation):
        if self.closing or generation != self.render_generation or self.state != "rendering":
            return
        if self.movie.camera != self._camera():
            self._prepare_replay()
            return
        target = max(0, min(len(self.movie)-1, round(self.resume_position)))
        stride = self._decode_stride()
        self.reader.request(target, stride)
        if self.reader.error:
            self._replay_error(str(self.reader.error))
            return
        if any(self.reader.get(min(len(self.movie)-1, round(target+i*stride))) is None for i in range(4)):
            self.root.after(8, lambda: self._finish_render(generation))
            return
        self.clock.seek(target)
        self.clock.set_speed(self.speed)
        self.renderer.layout = dict(self.movie.layout)
        if self.cutscene:
            self.cutscene.destroy()
            self.cutscene = None
        self.state = "replay"
        self.pause_button.configure(state="normal", text="Pause" if self.resume_after_render else "Play")
        self._refresh()
        self._result_note()
        self._present(target)
        self.playing = self.resume_after_render
        if self.playing:
            self.clock.play()
            self.display_deadline = 0.
            self._tick()

    def _present(self, index):
        if self.reader is None:
            return False
        packet = self.reader.get(index)
        if packet is None:
            return False
        if self.last_uploaded != index or self.movie_item is None:
            photo = tk.PhotoImage(master=self.root, data=packet, format="PPM")
            if self.movie_item is None:
                self.canvas.delete("all")
                self.movie_item = self.canvas.create_image(self.movie.camera.x, self.movie.camera.y,
                                                           image=photo, anchor="nw")
            else:
                self.canvas.itemconfigure(self.movie_item, image=photo)
            self.movie_photo = photo
            self.last_uploaded = index
        stamp = self.movie.stamps[index]
        changed = self.frame_index != stamp.turn_index
        self.frame_index, self.subframe, self.tail_age = stamp.turn_index, round(stamp.fraction*self.movie.steps), stamp.tail
        self.replay_label.configure(text=f"TURN {stamp.turn}")
        self.map_info.configure(text=f"{stamp.eaten:,} EATEN     /     {stamp.alive:,} IN FIELD     /     {stamp.spawned:,} ARRIVED")
        if changed:
            self.timeline.set(self.frame_index)
        return True

    def _present_when_ready(self, index):
        if not self.movie or self.state != "replay" or self.movie.camera != self._camera():
            return
        if self.reader.error:
            self._replay_error(str(self.reader.error))
            return
        if index != self.requested_frame:
            self.requested_frame = index
            self.display_request += 1
        request = self.display_request
        self.reader.request(index, self._decode_stride())
        if not self._present(index) and not self.playing:
            generation = self.render_generation
            def retry():
                if (generation == self.render_generation and request == self.display_request
                        and not self.closing and not self.playing):
                    self._present_when_ready(index)
            self.root.after(8, retry)

    def _decode_stride(self):
        if not self.movie:
            return 1.
        fps = self.speed/self.movie.frame_seconds
        return max(1., fps/MAX_DISPLAY_FPS)

    def _replay_error(self, message):
        self._discard_movie()
        if self.cutscene:
            self.cutscene.destroy()
            self.cutscene = None
        self.state, self.playing = "planning", False
        self.result, self.frames = None, []
        self.replay_bar.pack_forget()
        self._refresh()
        messagebox.showerror("Could not prepare the replay", message, parent=self.root)

    def _scroll(self, axis, *args):
        (self.canvas.xview if axis == "x" else self.canvas.yview)(*args)
        self._draw()

    def _pan(self, event):
        self.canvas.scan_dragto(event.x, event.y, gain=1)
        self._draw()

    def _zoom(self, factor):
        old = self.renderer.layout
        old_w, old_h = old.get("world_width", 1), old.get("world_height", 1)
        cx = (self.canvas.canvasx(0)+self.canvas.winfo_width()/2)/old_w
        cy = (self.canvas.canvasy(0)+self.canvas.winfo_height()/2)/old_h
        zoom = self.renderer.zoom
        if zoom is None:
            zoom = max(.35, old.get("cell", 96)/96)
        self.renderer.zoom = max(.3, min(4., zoom*factor))
        self.zoom_label.configure(text=f'{self.renderer.zoom*100:.0f}%')
        self._draw()
        new = self.renderer.layout
        self.canvas.xview_moveto(max(0, cx-self.canvas.winfo_width()/2/new["world_width"]))
        self.canvas.yview_moveto(max(0, cy-self.canvas.winfo_height()/2/new["world_height"]))
        self._draw()
        return "break"

    def _fit_view(self):
        self.renderer.zoom = None
        self.zoom_label.configure(text="FIT")
        self.canvas.xview_moveto(0)
        self.canvas.yview_moveto(0)
        self._draw()

    def _retry(self):
        self._discard_movie()
        if self.report_window and self.report_window.winfo_exists():
            self.report_window.destroy()
        self.playing = False
        self.state = "planning"
        self.result, self.frames = None, []
        self.subframe, self.tail_age = self.intermediate_frames+1, 0.
        self.report_shown = False
        self.replay_bar.pack_forget()
        for item in self.apparatus:
            item["level"] = self.profile.apparatus_levels[item["kind"]]
        self._refresh_library()
        self._refresh()

    def _place(self, event):
        if self.state != "planning":
            return
        hit = self.renderer.hit_test(event.x, event.y)
        if not hit:
            return
        if self.selected in UNITS and hit.get("area") == "deployment":
            new = {"kind": self.selected, "row": hit["row"], "lane": hit["lane"]}
            old = next((p for p in self.placements if p["row"] == new["row"] and p["lane"] == new["lane"]), None)
            price = UNITS[self.selected]["cost"] - (UNITS[old["kind"]]["cost"] if old else 0)
            if self._spent() + price > self.budget:
                self.note.configure(text="Not enough flock funds. Remove a piece or choose a cheaper predator.")
                return
            if old:
                self.placements.remove(old)
            self.placements.append(new)
        elif self.selected in APPARATUS and hit.get("area") == "apparatus":
            if self._spent() + APPARATUS[self.selected]["cost"] > self.budget:
                self.note.configure(text="Not enough flock funds for this helper.")
                return
            x, y = -PADDING/2, min(self.rows - .25, max(.25, hit["y"]))
            if any(abs(p["y"] - y) < .55 for p in self.apparatus):
                self.note.configure(text="Leave a little space between helpers.")
                return
            self.apparatus.append({"kind": self.selected, "x": x, "y": y,
                                   "level": self.profile.apparatus_levels[self.selected]})
        else:
            self.note.configure(text="Predators go in staging slots between plant rows. Helpers go in the clear left apron.")
            return
        self._refresh()

    def _remove(self, event):
        if self.state != "planning":
            return
        hit = self.renderer.hit_test(event.x, event.y)
        if not hit:
            return
        if hit.get("area") == "deployment":
            self.placements = [p for p in self.placements if not (p["row"] == hit["row"] and p["lane"] == hit["lane"])]
        elif hit.get("area") in ("field", "apparatus") and self.apparatus:
            item = min(self.apparatus, key=lambda p: (p["x"] - hit["x"]) ** 2 + (p["y"] - hit["y"]) ** 2)
            if (item["x"] - hit["x"]) ** 2 + (item["y"] - hit["y"]) ** 2 < .7:
                self.apparatus.remove(item)
        self._refresh()

    def _clear(self):
        self.placements, self.apparatus = [], []
        self._refresh()

    def _auto(self):
        self.placements, self.apparatus = [], []
        if self.budget >= 240:
            self.apparatus.append({"kind": "water", "x": -PADDING/2, "y": self.rows / 2,
                                   "level": self.profile.apparatus_levels["water"]})
        available = [k for k in ("guinea", "chicken", "duck", "starling", "meerkat", "dragon") if k in self.profile.unlocked]
        for i in range((self.rows-1) * 3):
            kind = "guinea" if i == 0 else "chicken" if self.budget <= 300 else available[i % len(available)]
            if self._spent() + UNITS[kind]["cost"] > self.budget:
                kind = min(available, key=lambda k: UNITS[k]["cost"])
            if self._spent() + UNITS[kind]["cost"] > self.budget:
                break
            row = i % 3
            lane = ((i // 3) + row * max(1, (self.rows-1) // 3)) % (self.rows-1)
            self.placements.append({"kind": kind, "row": row, "lane": lane})
        self._refresh()

    def _start(self):
        if self.state != "planning" or not self.placements:
            return
        self.state = "calculating"
        self.note.configure(fg=MUTED)
        self.run_id = uuid4().hex
        self.battle_level = self.level
        self.battle_mode = self.mode
        self.calc_start = time.monotonic()
        self._refresh()
        self._show_cutscene()
        config = BattleConfig(rows=self.rows, cols=self.cols, locusts=self.locust_count,
                             seed=self.seed, spawn_per_turn=self.spawn_rate)
        self.battle_config = config
        placements = [dict(p) for p in self.placements]
        apparatus = [dict(p) for p in self.apparatus]
        upgrades = json.loads(json.dumps(self.profile.upgrades))
        run_id = self.run_id
        cancel = self.simulation_cancel = threading.Event()
        def progress(turn, spawned, alive):
            if cancel.is_set():
                raise RenderCancelled()
            self.events.put(("progress", (run_id, turn, spawned, alive)))
        def worker():
            try:
                result = Simulation(config, placements, apparatus, upgrades).run(progress)
                self.events.put(("result", (run_id, result)))
            except RenderCancelled:
                return
            except Exception as exc:
                import traceback
                traceback.print_exc()
                self.events.put(("error", (run_id, str(exc))))
        threading.Thread(target=worker, name="locust-war-simulation", daemon=True).start()

    def _show_cutscene(self):
        self.cutscene = tk.Frame(self.canvas, bg=INK, highlightbackground="#688454", highlightthickness=2)
        self.cutscene.place(relx=.5, rely=.5, anchor="center", relwidth=.86, relheight=.94)
        self._label(self.cutscene, "MEANWHILE, AT THE FIELD GATE…", 10, LIME, True).pack(pady=(17, 8))
        self.cut_pic = self._label(self.cutscene, "")
        self.cut_pic.configure(image=self.assets.photo("guinea", 72))
        self.cut_pic.pack()
        self.dialog = self._label(self.cutscene, '“Stay focused. Stay hydrated.\nAnd absolutely no snacking on the seedlings.”',
                                  12, "#f6f2d8", justify="center", wraplength=560)
        self.dialog.pack(expand=True, padx=25, pady=7)
        self.calc_status = self._label(self.cutscene, "The flock is sizing up the situation…", 9, "#b8cba5")
        self.calc_status.pack(pady=9)
        self.progress = ttk.Progressbar(self.cutscene, mode="indeterminate", length=280)
        self.progress.pack(pady=(0, 7))
        self._button(self.cutscene, "Back to formation", self._cancel_preparation, padx=12, pady=5).pack(pady=(0, 9))
        self.progress.start(18)
        self.root.after(1300, lambda: self._cut_line(1))
        self.root.after(2700, lambda: self._cut_line(2))

    def _cancel_preparation(self):
        self.run_id = None
        self._discard_movie()
        if self.cutscene:
            self.cutscene.destroy()
            self.cutscene = None
        self.result, self.frames, self.playing = None, [], False
        self.state = "planning"
        self.replay_bar.pack_forget()
        self._refresh()

    def _cut_line(self, index):
        if not self.cutscene or not self.cutscene.winfo_exists():
            return
        lines = [('chicken', '“I heard ‘snacking’.\nWas there more to that briefing?”'),
                 ('guinea', '“Nature has a plan.\nIt just involves more bathroom breaks than expected.”')]
        kind, text = lines[index - 1]
        self.cut_pic.configure(image=self.assets.photo(kind, 72))
        self.dialog.configure(text=text)

    def _poll(self):
        if self.closing:
            return
        latest = None
        try:
            while True:
                event, data = self.events.get_nowait()
                if event == "progress":
                    if data[0] == self.run_id and self.state == "calculating":
                        latest = data[1:]
                elif event == "error":
                    if data[0] != self.run_id or self.state != "calculating":
                        continue
                    data = data[1]
                    if self.cutscene:
                        self.cutscene.destroy()
                        self.cutscene = None
                    self.state = "planning"
                    self._refresh()
                    messagebox.showerror("The flock needs a moment", data, parent=self.root)
                elif event == "result":
                    if data[0] == self.run_id and self.state == "calculating":
                        self.pending_result = data[1]
                        self._ready()
                elif event == "render_progress":
                    generation, done, total = data
                    if generation == self.render_generation and self.cutscene:
                        self.progress.configure(value=100*done/total)
                        self.calc_status.configure(text=f"Preparing replay · {100*done/total:.0f}% · {done:,}/{total:,} frames")
                elif event == "rendered":
                    generation, archive = data
                    if generation != self.render_generation:
                        archive.close()
                    else:
                        self.movie = archive
                        self.reader = FrameReader(archive)
                        self.clock = PlaybackClock(archive)
                        self._finish_render(generation)
                elif event == "render_error":
                    generation, message = data
                    if generation == self.render_generation:
                        self._replay_error(message)
        except queue.Empty:
            pass
        if latest and self.cutscene and self.cutscene.winfo_exists():
            self.calc_status.configure(text=f"Turn {latest[0]}  ·  {latest[1]:,} locusts arrived  ·  {latest[2]:,} still roaming")
        self.root.after(100, self._poll)

    def _ready(self):
        if self.closing or self.state != "calculating":
            return
        self.result = self.pending_result
        self.frames = self.result.frames
        self.frame_index = 0
        self.subframe, self.tail_age = self.intermediate_frames+1, 0.
        self.report_shown = False
        self.resume_position, self.resume_after_render = 0., True
        self.reward = self.profile.award(self.result, self.battle_mode, self.battle_level, self.run_id)
        self.timeline.configure(to=max(1, len(self.frames)-1))
        self.timeline.set(0)
        self.replay_bar.pack(fill="x", before=self.note, pady=(5, 0))
        self.state = "rendering"
        self.root.after_idle(self._prepare_replay)

    def _result_note(self):
        result = self.result
        outcome = f"{result.medal.upper()} MEDAL" if result.victory else "RETRY THIS FIELD"
        text = (f"{outcome}  ·  {result.saved_percent:.1f}% saved  ·  {result.turns} turns"
                f"  ·  +{self.reward} manure")
        if not result.victory:
            text += f"  ·  {result.reason}"
        if self.profile.last_error:
            text += "  ·  Progress could not be saved; check write permissions."
        self.note.configure(text=text, fg=GREEN if result.victory else ORANGE)

    def _tick(self):
        self.tick_id = None
        if self.closing or self.state != "replay" or not self.playing or not self.movie:
            return
        if self.reader.error:
            self._replay_error(str(self.reader.error))
            return
        started_at = time.perf_counter()
        position = self.clock.position()
        index = round(position)
        self.reader.request(position, self._decode_stride())
        presented = self._present(index)
        if index >= len(self.movie)-1 and presented:
            self.clock.pause()
            self.playing = False
            self.pause_button.configure(text="Play")
            if not self.report_shown:
                self._show_report()
            return
        now = time.perf_counter()
        period = 1/min(MAX_DISPLAY_FPS, self.speed/self.movie.frame_seconds)
        if not self.display_deadline:
            self.display_deadline = started_at
        self.display_deadline = max(self.display_deadline+period, now+.001)
        self.tick_id = self.root.after(max(1, math.ceil((self.display_deadline-now)*1000)), self._tick)

    def _cancel_tick(self):
        if self.tick_id is not None:
            self.root.after_cancel(self.tick_id)
            self.tick_id = None

    def _toggle_play(self):
        if not self.movie or self.state != "replay":
            return
        self._cancel_tick()
        self.playing = not self.playing
        if self.playing:
            if self.clock.position() >= len(self.movie)-1:
                self.clock.seek(0)
            self.clock.play()
            self.display_deadline = 0.
            self._tick()
        else:
            self.clock.pause()
        self.pause_button.configure(text="Pause" if self.playing else "Play")

    def _restart(self):
        if not self.frames:
            return
        self.resume_position = 0.
        if self.clock:
            self.clock.seek(0)
            self._present_when_ready(0)
        self.frame_index = 0
        self.timeline.set(0)

    def _seek(self, value):
        if not self.frames:
            return
        index = max(0, min(len(self.frames)-1, int(float(value))))
        if index == self.frame_index:
            return
        self.frame_index = index
        steps = self.intermediate_frames+1
        self.resume_position = index*steps
        if self.clock:
            self.clock.seek(self.resume_position)
            self._present_when_ready(round(self.resume_position))

    def _show_report(self):
        if not self.result:
            return
        self.playing = False
        self.resume_after_render = False
        self._cancel_tick()
        if self.clock:
            self.clock.pause()
        self.pause_button.configure(text="Play")
        if self.report_window and self.report_window.winfo_exists():
            self.report_window.lift()
            return
        self.report_shown = True
        self.report_window = BattleReport(self.root, self.result, self.assets, self.profile.unlocked,
                                          self.reward, self._retry, self._new_plan)

    def _cycle_speed(self):
        speeds = [.5, 1, 2, 4, 8]
        self.speed = speeds[(speeds.index(self.speed) + 1) % len(speeds)]
        self.speed_button.configure(text=f"{self.speed:g}×")
        if self.clock:
            self.clock.set_speed(self.speed)
            self.reader.request(round(self.clock.position()), self._decode_stride())
        if self.playing:
            self._cancel_tick()
            self.display_deadline = 0.
            self._tick()

    def _export(self):
        if not self.result:
            return
        name = filedialog.asksaveasfilename(parent=self.root, title="Save battle replay", defaultextension=".json",
                                          filetypes=[("Locust War replay", "*.json")], initialfile=f"locust-war-{self.seed}.json")
        if name:
            try:
                write_replay(name, self.battle_config, self.result)
            except OSError as exc:
                messagebox.showerror("Cannot save replay", str(exc), parent=self.root)

    def _settings(self):
        if self.state != "planning":
            return
        win = tk.Toplevel(self.root)
        win.title("Field settings")
        win.configure(bg=PAPER)
        win.resizable(False, False)
        win.transient(self.root)
        self._label(win, "Make room for nature.", 19, INK, True).grid(row=0, column=0, columnspan=2, padx=25, pady=(22, 6), sticky="w")
        self._label(win, "Campaign controls the swarm. Sandbox is yours to tune.", 9, MUTED).grid(row=1, column=0, columnspan=2, padx=25, pady=(0, 18))
        variables = {}
        fields = [("rows", "Plant rows", self.rows, 3, 10), ("cols", "Plant columns", self.cols, 3, 10),
                  ("locust_count", "Locusts", self.locust_count, 1, 2000), ("seed", "Random seed", self.seed, 0, 999999999),
                  ("intermediate_frames", "Intermediate frames / turn", self.intermediate_frames, 0, 20)]
        for row, (key, label, value, low, high) in enumerate(fields, 2):
            self._label(win, label, 11).grid(row=row, column=0, sticky="w", padx=25, pady=9)
            var = tk.StringVar(value=str(value))
            widget = tk.Spinbox(win, from_=low, to=high, textvariable=var, width=15, font=("DejaVu Sans", 11),
                                bg=BG, fg=INK, relief="flat", highlightthickness=1, highlightbackground=LINE)
            widget.grid(row=row, column=1, padx=25, pady=9)
            if self.mode == "campaign" and key == "locust_count":
                widget.configure(state="disabled")
            variables[key] = var
        self._label(win, "5 intermediate frames by default. Applying settings clears the formation.", 9, MUTED).grid(row=7, column=0, columnspan=2, padx=25, pady=13)
        def apply():
            try:
                values = {key: int(var.get()) for key, var in variables.items()}
                if not 3 <= values["rows"] <= 10 or not 3 <= values["cols"] <= 10 or not 1 <= values["locust_count"] <= 10000 or not 0 <= values["seed"] <= 999999999 or not 0 <= values["intermediate_frames"] <= 20 or (self.mode == "sandbox" and values["locust_count"] > 2000):
                    raise ValueError
            except ValueError:
                messagebox.showerror("Check the field settings", "Use 3–10 rows and columns, 1–2,000 sandbox locusts, 0–20 intermediate frames, and a non-negative seed up to 999,999,999.", parent=win)
                return
            for key, value in values.items():
                setattr(self, key, value)
            self.placements, self.apparatus = [], []
            if self.mode == "sandbox":
                self.spawn_rate = max(1, min(12, self.locust_count // 35))
            self._refresh()
            win.destroy()
        self._button(win, "Prepare field  →", apply, True).grid(row=8, column=0, columnspan=2, padx=25, pady=(0, 25), sticky="ew")

    def _open_lab(self, initial="guinea"):
        if self.state in ("calculating", "rendering"):
            return
        if self.lab and self.lab.winfo_exists():
            self.lab.lift()
            return
        self.lab = tk.Toplevel(self.root)
        self.lab.title("Upgrade grove · Locust War")
        self.lab.geometry("970x790")
        self.lab.minsize(880, 720)
        self.lab.configure(bg=BG)
        self.lab.transient(self.root)
        self.lab_kind = initial
        top = tk.Frame(self.lab, bg=INK)
        top.pack(fill="x")
        self._label(top, "The upgrade grove", 22, PAPER, True).pack(side="left", padx=23, pady=20)
        self.lab_money = self._label(top, "", 13, LIME, True)
        self.lab_money.pack(side="right", padx=24)
        tabs = tk.Frame(self.lab, bg=BG)
        tabs.pack(fill="x", padx=15, pady=13)
        for kind, data in UNITS.items():
            self._button(tabs, data["name"], lambda k=kind: self._lab_select(k), padx=9).pack(side="left", padx=2)
        self._button(tabs, "Helpers", lambda: self._lab_select("helpers")).pack(side="left", padx=2)
        lab_holder = tk.Frame(self.lab, bg=BG)
        lab_holder.pack(fill="both", expand=True, padx=23, pady=(0, 15))
        self.lab_scroll = tk.Canvas(lab_holder, bg=BG, highlightthickness=0, bd=0)
        scrollbar = ttk.Scrollbar(lab_holder, command=self.lab_scroll.yview)
        scrollbar.pack(side="right", fill="y")
        self.lab_scroll.pack(side="left", fill="both", expand=True)
        self.lab_scroll.configure(yscrollcommand=scrollbar.set)
        self.lab_body = tk.Frame(self.lab_scroll, bg=BG)
        self.lab_window = self.lab_scroll.create_window((0, 0), window=self.lab_body, anchor="nw")
        self.lab_body.bind("<Configure>", lambda e: self.lab_scroll.configure(scrollregion=self.lab_scroll.bbox("all")))
        self.lab_scroll.bind("<Configure>", lambda e: self.lab_scroll.itemconfigure(self.lab_window, width=e.width))
        self.lab_feedback = self._label(self.lab, "Every purchase stays with your flock, across every field.", 9, MUTED)
        self.lab_feedback.pack(fill="x", padx=23, pady=(0, 15))
        self._lab_draw()

    def _lab_select(self, kind):
        self.lab_kind = kind
        self.lab_scroll.yview_moveto(0)
        self._lab_draw()

    def _lab_draw(self):
        for child in self.lab_body.winfo_children():
            child.destroy()
        self.lab_money.configure(text=f"✦  {self.profile.manure:,} manure")
        kind = self.lab_kind
        if kind == "helpers":
            self._label(self.lab_body, "A little help goes a long way.", 19, INK, True).pack(anchor="w", pady=(4, 13))
            for key, data in APPARATUS.items():
                level = self.profile.apparatus_levels[key]
                card = tk.Frame(self.lab_body, bg=PAPER, highlightbackground=LINE, highlightthickness=1)
                card.pack(fill="x", pady=7)
                image = self._label(card, "")
                image.configure(image=self.assets.photo(key, 54))
                image.pack(side="left", padx=14, pady=14)
                content = tk.Frame(card, bg=PAPER)
                content.pack(side="left", expand=True, fill="x")
                self._label(content, f'{data["name"]} · Level {level}/{data["max_level"]}', 12, INK, True).pack(anchor="w")
                descriptions = data.get("descriptions", [])
                desc = descriptions[level - 1] if len(descriptions) >= level else "Supports your predators in the field."
                self._label(content, desc, 9, MUTED, wraplength=540, justify="left").pack(anchor="w", pady=(5, 0))
                cost = self.profile.apparatus_cost(key)
                self._button(card, f"Upgrade · {cost}" if cost is not None else "Max level", lambda k=key: self._purchase("apparatus", k),
                             state="normal" if cost is not None and self.profile.manure >= cost else "disabled").pack(side="right", padx=15)
            self._label(self.lab_body, "New helper levels apply to your placed apparatus before the next launch.", 9, MUTED).pack(anchor="w", pady=15)
            self._bind_scroll(self.lab_body, self.lab_scroll)
            return
        data = UNITS[kind]
        hero = tk.Frame(self.lab_body, bg=BG)
        hero.pack(fill="x", pady=(0, 13))
        image = self._label(hero, "")
        image.configure(image=self.assets.photo(kind, 72))
        image.pack(side="left", padx=(0, 16))
        copy = tk.Frame(hero, bg=BG)
        copy.pack(side="left", fill="x", expand=True)
        self._label(copy, data["name"], 20, INK, True).pack(anchor="w")
        stats = data["stats"]
        self._label(copy, "  ·  ".join(f"{key[:3].upper()} {value}" for key, value in stats.items()), 8, MUTED).pack(anchor="w", pady=6)
        if kind not in self.profile.unlocked:
            self._label(self.lab_body, "A new ally for the field.", 16, INK, True).pack(anchor="w", pady=12)
            self._label(self.lab_body, data["role"], 12, MUTED).pack(anchor="w")
            cost = self.profile.unlock_cost(kind)
            self._button(self.lab_body, f"Unlock {data['name']} · {cost} manure", lambda: self._purchase("unlock", kind), True,
                         state="normal" if cost is not None and self.profile.manure >= cost else "disabled").pack(anchor="w", pady=20)
            self._bind_scroll(self.lab_body, self.lab_scroll)
            return
        levels = self.profile.upgrades[kind]
        self._label(self.lab_body, "GROW YOUR STRENGTHS", 9, MUTED, True).pack(anchor="w", pady=(3, 6))
        for key, title, description in [("speed", "Speed", "Movement + reach"), ("appetite", "Appetite", "Consumption + capacity"), ("awareness", "Awareness", "Intelligence + vision")]:
            self._upgrade_row(kind, key, f'{title}   {"●" * levels[key]}{"○" * (3 - levels[key])}', description + "  /  1.25× → 1.5× → 2×")
        all_max = all(levels[key] == 3 for key in ("speed", "appetite", "awareness"))
        self._upgrade_row(kind, "machine", "Eating machine", "3× all stats · Opens when all three branches are complete", gate=all_max)
        self._label(self.lab_body, "SPECIAL ABILITIES  /  THREE TIERS EACH", 9, MUTED, True).pack(anchor="w", pady=(15, 5))
        for i, name in enumerate(data["specials"]):
            level = levels["specials"][i]
            self._upgrade_row(kind, f"special_{i}", f'{name}   {"●" * level}{"○" * (3 - level)}', SPECIAL_DESCRIPTIONS.get(name, "Unlock, then improve power and recharge"))
        bottom = tk.Frame(self.lab_body, bg=BG)
        bottom.pack(fill="x", pady=(12, 0))
        self._upgrade_row(kind, "poop", "Lighter on your feet", "Shorter retreat before pooping", parent=bottom)
        self._upgrade_row(kind, "drink", "Quick sip", "Spend fewer turns drinking", parent=bottom)
        self._bind_scroll(self.lab_body, self.lab_scroll)

    def _upgrade_row(self, kind, key, title, description, gate=True, parent=None):
        row = tk.Frame(parent or self.lab_body, bg=PAPER)
        row.pack(fill="x", pady=3)
        text = tk.Frame(row, bg=PAPER)
        text.pack(side="left", padx=12, pady=7)
        self._label(text, title, 10, INK, True).pack(anchor="w")
        self._label(text, description, 8, MUTED, wraplength=630, justify="left").pack(anchor="w", pady=(2, 0))
        cost = self.profile.upgrade_cost(kind, key)
        label = "Complete" if cost is None and gate else "Locked" if not gate else f"Grow · {cost}"
        self._button(row, label, lambda: self._purchase("unit", kind, key),
                     state="normal" if gate and cost is not None and self.profile.manure >= cost else "disabled").pack(side="right", padx=9, pady=3)

    def _purchase(self, action, kind, channel=None):
        if self.state in ("calculating", "rendering"):
            return
        if action == "unlock":
            ok = self.profile.unlock(kind)
        elif action == "apparatus":
            ok = self.profile.upgrade_apparatus(kind)
            if ok:
                for item in self.apparatus:
                    if item["kind"] == kind:
                        item["level"] = self.profile.apparatus_levels[kind]
        else:
            ok = self.profile.upgrade_unit(kind, channel)
        self.lab_feedback.configure(text="Your flock just got a little stronger." if ok else self.profile.last_error or "This upgrade is not available yet.")
        self._lab_draw()
        self._refresh_library()
        self._refresh()
        if self.result:
            self._result_note()

    def _guide(self):
        win = tk.Toplevel(self.root)
        win.title("Field guide · Locust War")
        win.geometry("730x760")
        win.configure(bg=PAPER)
        win.transient(self.root)
        self._label(win, "Small creatures. Big strategy.", 23, INK, True).pack(anchor="w", padx=27, pady=(25, 15))
        text = tk.Text(win, bg=PAPER, fg=INK, relief="flat", wrap="word", font=("DejaVu Sans", 11),
                       padx=27, pady=10, spacing3=13, bd=0, highlightthickness=0)
        text.pack(fill="both", expand=True)
        text.insert("1.0", "1  BUILD A FLOCK\nSelect an animal, then click a staging slot between plant rows, left of the field. The three columns release on turns 1, 5 and 10. Right-click to remove a piece. Quick formation builds a starting defence within your budget.\n\n"
                    "2  LEND A HELPING HAND\nPlace water dishes, catapults and bird callers in the empty soil apron left of the crops. Two natural water sources are always available. Helpers use the same round budget as predators.\n\n"
                    "3  RELEASE, THEN RELAX\nOnce released, the flock makes every decision. Watch a short field-gate conversation while the battle is calculated, then play, pause, speed up or scrub the complete replay. All action images are prepared before playback; preparation progress is shown. No mid-battle commands.\n\n"
                    "4  EVERY CREATURE HAS NEEDS\nVision and intelligence guide the hunt. Single attackers chase individuals; area attackers seek clusters. Full animals retreat and poop. Thirsty ones seek water. Blue above a token shows thirst; green below shows fullness; purple sides show special charge.\n\n"
                    "5  PROTECT THE PLANTS\nEach plant has 24 leaves in three staggered rings. Locusts must spend a full turn feeding to damage a leaf. Only one locust occupies a leaf at a time; it moves after a bite. Once the leaves are gone, the stalk is vulnerable.\n\n"
                    "6  GROW BETWEEN BATTLES\nEach eaten locust earns manure, even in a defeat. Victories add a plant-survival bonus. Spend it in the upgrade grove: unlock four new species, improve three stat branches, learn specials, and shorten bathroom and drinking breaks. Max all three branches to open Eating machine.\n\n"
                    "7  TWO WAYS TO PLAY\nCampaign increases swarm size and pressure after each victory. Sandbox lets you tune the plant grid, locust count and seed. A round ends when all introduced locusts are eaten or the turn limit is reached. Clear the swarm with at least 40% of the plants left to pass. Save 40%, 60% or 80% for a bronze, silver or gold medal. Below 40%, retry the same field. Score compares turns taken and plants still standing.\n\n"
                    "Playback speeds range from 0.5× to 8×. Zoom with + / − or Ctrl+scroll. Middle-drag or use scrollbars to pan; Fit restores the whole field. Camera changes prepare a new view and preserve the current time. Field settings lets you choose 0–20 intermediate frames per turn (default 5). Walking animals route around plant cores; Starlings and reserves fly over them. The completion report shows each animal’s cumulative kills, with poop and drink markers.\n\nReplay files contain the complete battle as JSON. Permanent progress is saved locally; flock funds reset each round. In sandbox, progression unlocks still apply.")
        text.configure(state="disabled")
        self._button(win, "Back to the field", win.destroy, True).pack(anchor="e", padx=27, pady=20)

    def _close(self):
        self.closing = True
        self.playing = False
        self._discard_movie()
        self.root.destroy()
