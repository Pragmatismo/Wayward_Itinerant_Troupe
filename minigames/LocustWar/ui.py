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

from .art import Assets, FieldRenderer, field_layout
from .balance import BalanceSettings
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


class WoodButton(tk.Canvas):
    """Small keyboard-accessible action board with the normal button API."""
    def __init__(self, parent, assets, text, command, primary=False):
        self.assets, self.text, self.command = assets, text, command
        self.button_state, self.primary, self.hover = "normal", primary, False
        super().__init__(parent, height=36, width=300, bd=0, highlightthickness=0,
                         bg=PAPER, cursor="hand2", takefocus=True)
        self.bind("<Configure>", lambda e: self._paint())
        self.bind("<Button-1>", lambda e: self.invoke())
        self.bind("<Return>", lambda e: self.invoke())
        self.bind("<space>", lambda e: self.invoke())
        self.bind("<Enter>", lambda e: self._hover(True))
        self.bind("<Leave>", lambda e: self._hover(False))

    def _hover(self, value):
        self.hover = value
        self._paint()

    def _paint(self):
        self.delete("all")
        width, height = max(100, self.winfo_width()), 36
        self.board_image = self.assets.wood_board((width, height))
        self.create_image(0, 0, image=self.board_image, anchor="nw")
        if self.primary or self.hover:
            self.create_rectangle(2, 2, width-3, height-3, outline="#dec47a" if self.primary else "#f0d9a7", width=2)
        color = "#9c9683" if self.button_state == "disabled" else "#ecffd3" if self.primary else "#fff1cf"
        self.create_text(width/2+1, height/2+1, text=self.text, fill="#302318", font=("DejaVu Sans", 12, "bold"))
        self.create_text(width/2, height/2, text=self.text, fill=color, font=("DejaVu Sans", 12, "bold"))

    def configure(self, cnf=None, **kw):
        if cnf: kw.update(cnf)
        for key in ("text", "command", "state"):
            if key in kw:
                setattr(self, "button_state" if key == "state" else key, kw.pop(key))
        if kw: super().configure(**kw)
        self._paint()

    config = configure

    def cget(self, key):
        if key in ("text", "command", "state"):
            return getattr(self, "button_state" if key == "state" else key)
        return super().cget(key)

    def invoke(self):
        if self.button_state != "disabled" and self.command:
            return self.command()


class GameApp:
    def __init__(self, root, profile_path=None):
        self.root = root
        root.title("Locust War · Field command")
        root.geometry("1440x940")
        root.minsize(1100, 760)
        root.configure(bg=BG)
        self.profile = Profile(profile_path)
        self.balance_path = self.profile.save_path.with_suffix(".balance.json")
        self.balance_load_error = None
        try:
            self.balance_settings = BalanceSettings.load(self.balance_path) if self.balance_path.exists() else BalanceSettings()
        except ValueError as exc:
            self.balance_settings = BalanceSettings()
            self.balance_load_error = str(exc)
        self.dev_window = None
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
        self.render_scale = 2.0
        self.predator_icon_size = 86
        self.apparatus_icon_size = 54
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
        self.settings_window = None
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
        header = tk.Frame(self.root, bg=INK, height=82)
        header.pack(fill="x")
        header.pack_propagate(False)
        self._label(header, "LOCUST WAR", 22, "#f4f3d9", True).pack(side="left", padx=18)
        self.heading = self._label(header, "The first swarm", 19, "#68df45", True, justify="center")
        self.heading.place(relx=.5, rely=.5, anchor="center")
        header.bind("<Configure>", lambda e: self.heading.configure(wraplength=max(220, min(420, e.width-620))))
        actions = tk.Frame(header, bg=INK)
        actions.pack(side="right", padx=12, pady=6)
        self.currency_label = self._label(actions, "", 11, LIME, True)
        self.currency_label.pack(anchor="e", pady=(0, 5))
        links = tk.Frame(actions, bg=INK)
        links.pack()
        self._button(links, "Upgrade grove", self._open_lab, padx=10, pady=5).pack(side="left", padx=3)
        self._button(links, "Field guide", self._guide, padx=10, pady=5).pack(side="left", padx=3)

        body = tk.PanedWindow(self.root, orient="horizontal", bd=0, sashwidth=5, bg=INK,
                              sashrelief="flat", opaqueresize=True)
        body.pack(fill="both", expand=True)
        self.library = tk.Frame(body, bg=PAPER, width=350, bd=0, highlightthickness=0)
        body.add(self.library, minsize=320, width=350, stretch="never")
        self.library.pack_propagate(False)
        right = tk.Frame(body, bg=INK)
        body.add(right, minsize=450, stretch="always")

        self.sidebar_tail = tk.Frame(self.library, bg=PAPER)
        self.sidebar_tail.pack(side="bottom", fill="x")
        self.fund_canvas = tk.Canvas(self.sidebar_tail, height=100, bd=0, highlightthickness=0, bg=PAPER)
        self.fund_canvas.pack(fill="x", padx=6, pady=(4, 3))
        self.fund_canvas.bind("<Configure>", lambda e: self._draw_fund())
        self.sidebar_actions = tk.Frame(self.sidebar_tail, bg=PAPER)
        self.sidebar_actions.pack(fill="x", padx=6)
        self.auto_button = WoodButton(self.sidebar_actions, self.assets, "Quick formation", self._auto)
        self.auto_button.pack(fill="x", pady=2)
        self.clear_button = WoodButton(self.sidebar_actions, self.assets, "Clear field", self._clear)
        self.clear_button.pack(fill="x", pady=2)
        self.play_button = WoodButton(self.sidebar_actions, self.assets, "Release the flock  →", self._start, primary=True)
        self.play_button.pack(fill="x", pady=2)

        self.bottom_controls = tk.Frame(self.sidebar_tail, bg=PAPER)
        self.bottom_controls.pack(fill="x", padx=6, pady=(5, 7))
        modes = tk.Frame(self.bottom_controls, bg=PAPER)
        modes.pack(fill="x")
        self.campaign_button = self._button(modes, "Campaign", lambda: self._set_mode("campaign"), pady=5)
        self.campaign_button.pack(side="left", fill="x", expand=True, padx=(0, 2))
        self.sandbox_button = self._button(modes, "Sandbox", lambda: self._set_mode("sandbox"), pady=5)
        self.sandbox_button.pack(side="left", fill="x", expand=True, padx=(2, 0))
        tools = tk.Frame(self.bottom_controls, bg=PAPER)
        tools.pack(fill="x", pady=(3, 0))
        self.settings_button = self._button(tools, "Field settings", self._settings, padx=7, pady=5)
        self.settings_button.pack(side="left", fill="x", expand=True)
        self._button(tools, "−", lambda: self._zoom(.8), padx=7, pady=5).pack(side="left")
        self.zoom_label = self._label(tools, "", 8, MUTED, width=4)
        self.zoom_label.pack(side="left")
        self._button(tools, "+", lambda: self._zoom(1.25), padx=7, pady=5).pack(side="left")
        self._button(tools, "Fit", self._fit_view, padx=7, pady=5).pack(side="left")

        self.library_scroll = tk.Canvas(self.library, bg=PAPER, bd=0, highlightthickness=0)
        library_bar = ttk.Scrollbar(self.library, orient="vertical", command=self.library_scroll.yview)
        library_bar.pack(side="right", fill="y")
        self.library_scroll.pack(side="left", fill="both", expand=True)
        self.library_scroll.configure(yscrollcommand=library_bar.set)
        self.library_content = tk.Frame(self.library_scroll, bg=PAPER)
        self.library_window = self.library_scroll.create_window((0, 0), window=self.library_content, anchor="nw")
        self.library_content.bind("<Configure>", lambda e: self.library_scroll.configure(scrollregion=self.library_scroll.bbox("all")))
        self.library_scroll.bind("<Configure>", lambda e: self.library_scroll.itemconfigure(self.library_window, width=e.width))

        self.canvas = tk.Canvas(right, bg=INK, bd=0, highlightthickness=0)
        vbar = ttk.Scrollbar(right, orient="vertical", command=lambda *args: self._scroll("y", *args))
        hbar = ttk.Scrollbar(right, orient="horizontal", command=lambda *args: self._scroll("x", *args))
        self.canvas.configure(xscrollcommand=hbar.set, yscrollcommand=vbar.set)
        right.rowconfigure(0, weight=1)
        right.columnconfigure(0, weight=1)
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

        self.replay_bar = tk.Frame(self.sidebar_tail, bg=PAPER)
        playback = tk.Frame(self.replay_bar, bg=PAPER)
        playback.pack(fill="x")
        self.replay_label = self._label(playback, "TURN 0", 9, INK, True)
        self.replay_label.pack(side="left", padx=6)
        self.pause_button = self._button(playback, "Pause", self._toggle_play, padx=9, pady=5)
        self.pause_button.pack(side="left")
        self._button(playback, "↺", self._restart, padx=9, pady=5).pack(side="left")
        self.speed_button = self._button(playback, "1×", self._cycle_speed, padx=9, pady=5)
        self.speed_button.pack(side="left")
        self.timeline = tk.Scale(self.replay_bar, from_=0, to=1, orient="horizontal", showvalue=False,
                                 command=self._seek, bg=PAPER, troughcolor=LINE, highlightthickness=0,
                                 bd=0, sliderrelief="flat", activebackground=GREEN)
        self.timeline.pack(fill="x", padx=8)
        replay_actions = tk.Frame(self.replay_bar, bg=PAPER)
        replay_actions.pack(fill="x")
        self._button(replay_actions, "Report", self._show_report, padx=9, pady=5).pack(side="left", expand=True, fill="x")
        self._button(replay_actions, "Save replay", self._export, padx=9, pady=5).pack(side="left", expand=True, fill="x")
        # Status is kept for reports/errors, with no map-space labels.
        self.note = self._label(self.root, "")
        self.map_info = self._label(self.root, "")
        self.stage_info = self._label(self.root, "")
        self.budget_label = self._label(self.root, "")
        self.roster_label = self._label(self.root, "")

    def _draw_fund(self):
        if self.closing:
            return
        c = self.fund_canvas
        width, height = max(200, c.winfo_width()), 100
        c.delete("all")
        self.fund_image = self.assets.wood_board((width, height))
        c.create_image(0, 0, image=self.fund_image, anchor="nw")
        c.create_text(width/2, 19, text="Flock Fund", fill="#fff1c7", font=("DejaVu Sans", 16, "bold"))
        total = getattr(self, "budget", 240)
        remaining = max(0, total-self._spent())
        c.create_rectangle(17, 41, width-17, 60, fill="#322719", outline="#c59b58", width=1)
        if remaining:
            c.create_rectangle(19, 43, 19+(width-38)*remaining/max(1,total), 58, fill="#7ab54b", outline="")
        c.create_text(width/2, 51, text=f"{100*remaining/max(1,total):.0f}%",
                      fill="#213d30" if remaining >= total/2 else "#fff7df", font=("DejaVu Sans", 10, "bold"))
        c.create_text(width/2, 80, text=f"{remaining:,} / {total:,}", fill="#fff7df", font=("DejaVu Sans", 15, "bold"))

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
        self._label(self.library_content, "Predators", 15, INK, True).pack(anchor="w", padx=10, pady=(12, 6))
        self.cards = {}
        def add_row(kind, title, icon, size, price, unlocked=True):
            selected = kind == self.selected
            color = LIME if selected else PAPER
            card = tk.Frame(self.library_content, bg=color,
                            highlightbackground=GREEN if selected else LINE, highlightthickness=2 if selected else 1,
                            cursor="hand2")
            card.pack(fill="x", padx=6, pady=3)
            card.grid_columnconfigure(0, minsize=100)
            card.grid_columnconfigure(1, weight=1, minsize=110)
            card.grid_columnconfigure(2, minsize=54)
            photo = self.assets.photo(icon, size)
            picture = self._label(card, "", bg=color)
            picture.configure(image=photo)
            picture.image = photo
            picture.grid(row=0, column=0, padx=4, pady=3)
            if ' ' in title and len(title) > 10:
                words = title.split()
                middle = max(1, len(words)//2)
                title = ' '.join(words[:middle])+'\n'+' '.join(words[middle:])
            name = self._label(card, title, 12, INK if unlocked else MUTED, True, justify="center", anchor="center")
            name.grid(row=0, column=1, sticky="nsew", padx=3)
            name.bind("<Configure>", lambda e: e.widget.configure(wraplength=max(60,e.width-8)))
            price_box = tk.Frame(card, bg="#e8e7d7" if not selected else "#c3d58d", width=54,
                                 highlightbackground=LINE, highlightthickness=1)
            price_box.grid(row=0, column=2, sticky="nsew", padx=(3, 3), pady=3)
            value = self._label(price_box, str(price), 14, GREEN if unlocked else MUTED, True)
            value.pack(fill="both", expand=True, padx=5)
            def bind(widget):
                widget.bind("<Button-1>", lambda e: self._select(kind))
                for child in widget.winfo_children(): bind(child)
            bind(card)
            self.cards[kind] = card
        for kind, data in UNITS.items():
            add_row(kind, data["name"], kind, self.predator_icon_size, data["cost"], kind in self.profile.unlocked)
        self._label(self.library_content, "Field Apparatus", 15, INK, True).pack(anchor="w", padx=10, pady=(14, 6))
        for kind, data in APPARATUS.items():
            level = self.profile.apparatus_levels[kind]
            add_row(kind, data["level_names"][level-1], kind+str(level), self.apparatus_icon_size, data["cost"])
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
        self._draw_fund()
        planning = self.state == "planning"
        for btn in (self.auto_button, self.clear_button):
            btn.configure(state="normal" if planning else "disabled")
        self.settings_button.configure(state="normal" if self.state in ("planning", "replay") else "disabled")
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

    def _layout_saved_view(self):
        camera = self._camera()
        source = self.movie.layout
        if self.renderer.zoom is None:
            ratio = min(camera.width/self.movie.camera.width, camera.height/self.movie.camera.height)
        else:
            ratio = 96*self.renderer.zoom/source["cell"]
        world_w = max(camera.width, self.movie.camera.width*ratio)
        world_h = max(camera.height, self.movie.camera.height*ratio)
        origin_x = (world_w-self.movie.camera.width*ratio)/2
        origin_y = (world_h-self.movie.camera.height*ratio)/2
        layout = dict(source)
        for key in ("left", "right", "deploy_left", "deploy_right"):
            layout[key] = origin_x+source[key]*ratio
        for key in ("top", "bottom"):
            layout[key] = origin_y+source[key]*ratio
        layout.update(cell=source["cell"]*ratio, deploy_width=source["deploy_width"]*ratio,
                      world_width=world_w, world_height=world_h)
        self.renderer.layout = layout
        self.canvas.configure(scrollregion=(0, 0, layout["world_width"], layout["world_height"]))
        changed = self.reader.set_view(self._camera(), layout)
        if changed:
            self.last_uploaded = -1
            self.display_request += 1
        return changed

    def _draw(self):
        if self.closing or not self.canvas.winfo_exists():
            return
        if self.state == "replay" and self.movie is not None:
            self._layout_saved_view()
            self._present_when_ready(round(self.clock.position()))
            return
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
        resolution_scale = self.render_scale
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
                    lambda done, total: self.events.put(("render_progress", (generation, done, total))), cancel,
                    resolution_scale=resolution_scale)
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
        self._layout_saved_view()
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
                self.movie_item = self.canvas.create_image(self._camera().x, self._camera().y,
                                                           image=photo, anchor="nw")
            else:
                self.canvas.itemconfigure(self.movie_item, image=photo)
                self.canvas.coords(self.movie_item, self._camera().x, self._camera().y)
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
        if (not self.movie or self.state != "replay" or self.reader.view is None
                or self.reader.view.camera != self._camera()):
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
        self.zoom_label.configure(text="")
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
        upgrades = self.profile.effective_upgrades()
        balance = self.balance_settings.clone()
        run_id = self.run_id
        cancel = self.simulation_cancel = threading.Event()
        def progress(turn, spawned, alive):
            if cancel.is_set():
                raise RenderCancelled()
            self.events.put(("progress", (run_id, turn, spawned, alive)))
        def worker():
            try:
                result = Simulation(config, placements, apparatus, upgrades, balance=balance).run(progress)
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
        self.replay_bar.pack(fill="x", before=self.bottom_controls, padx=6, pady=(5, 0))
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
        raw_position = self.clock.position()
        stride = self._decode_stride()
        position = (round(raw_position/stride)*stride
                    if stride > 1 and raw_position < len(self.movie)-1 else raw_position)
        position = max(0, min(len(self.movie)-1, position))
        index = round(position)
        self.reader.request(position, stride)
        presented = self._present(index)
        if raw_position >= len(self.movie)-1 and presented:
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
        if self.state not in ("planning", "replay"):
            return
        if self.settings_window and self.settings_window.winfo_exists():
            self.settings_window.lift()
            return
        win = tk.Toplevel(self.root)
        self.settings_window = win
        win.title("Field settings")
        win.configure(bg=PAPER)
        win.resizable(False, False)
        win.transient(self.root)
        self._label(win, "Make room for nature.", 19, INK, True).grid(row=0, column=0, columnspan=2, padx=25, pady=(22, 6), sticky="w")
        self._label(win, "Campaign controls the swarm. Sandbox is yours to tune.", 9, MUTED).grid(row=1, column=0, columnspan=2, padx=25, pady=(0, 18))
        variables = {}
        fields = [("rows", "Plant rows", self.rows, 3, 10), ("cols", "Plant columns", self.cols, 3, 10),
                  ("locust_count", "Locusts", self.locust_count, 1, 2000), ("seed", "Random seed", self.seed, 0, 999999999),
                  ("intermediate_frames", "Intermediate frames / turn", self.intermediate_frames, 0, 20),
                  ("render_scale", "Replay resolution (× Fit)", self.render_scale, .5, 4.)]
        for row, (key, label, value, low, high) in enumerate(fields, 2):
            self._label(win, label, 11).grid(row=row, column=0, sticky="w", padx=25, pady=9)
            var = tk.StringVar(value=str(value))
            widget = tk.Spinbox(win, from_=low, to=high, textvariable=var, width=15, font=("DejaVu Sans", 11),
                                bg=BG, fg=INK, relief="flat", highlightthickness=1, highlightbackground=LINE)
            widget.grid(row=row, column=1, padx=25, pady=9)
            if key == "render_scale":
                widget.configure(increment=.25)
            if self.state != "planning" or (self.mode == "campaign" and key == "locust_count"):
                widget.configure(state="disabled")
            variables[key] = var
        self._label(win, "2× Fit is the default resolution. Zoom reuses the saved board images.", 9, MUTED).grid(row=8, column=0, columnspan=2, padx=25, pady=13)
        def apply():
            if self.state != "planning":
                return
            try:
                values = {key: float(var.get()) if key == "render_scale" else int(var.get()) for key, var in variables.items()}
                if not 3 <= values["rows"] <= 10 or not 3 <= values["cols"] <= 10 or not 1 <= values["locust_count"] <= 10000 or not 0 <= values["seed"] <= 999999999 or not 0 <= values["intermediate_frames"] <= 20 or not .5 <= values["render_scale"] <= 4 or (self.mode == "sandbox" and values["locust_count"] > 2000):
                    raise ValueError
            except ValueError:
                messagebox.showerror("Check the field settings", "Use 3–10 rows and columns, 1–2,000 sandbox locusts, 0–20 intermediate frames, 0.5–4× Fit resolution, and a non-negative seed up to 999,999,999.", parent=win)
                return
            for key, value in values.items():
                setattr(self, key, value)
            self.placements, self.apparatus = [], []
            if self.mode == "sandbox":
                self.spawn_rate = max(1, min(12, self.locust_count // 35))
            self._refresh()
            win.destroy()
        self._button(win, "Prepare field  →", apply, True,
                     state="normal" if self.state == "planning" else "disabled").grid(row=9, column=0, columnspan=2, padx=25, pady=(0, 9), sticky="ew")
        def dev_mode():
            win.destroy()
            self._open_dev_mode()
        self._button(win, "Dev mode · Balance lab", dev_mode,
                     state="normal" if self.state == "planning" else "disabled").grid(row=10, column=0, columnspan=2, padx=25, pady=(0, 12), sticky="ew")
        self._button(win, "Start new game", lambda: self._start_new_game(win)).grid(row=11, column=0, columnspan=2, padx=25, pady=(0, 4), sticky="ew")
        self._label(win, "Resets campaign, manure, unlocks, upgrades, balance tweaks and field settings.",
                    10, MUTED, wraplength=520, justify="center").grid(row=12, column=0, columnspan=2, padx=25, pady=(0, 18))

    def _start_new_game(self, parent=None):
        if self.state not in ("planning", "replay"):
            return False
        if not messagebox.askyesno("Start new game?",
                "Clear all progress and return to the first field?\n\n"
                "This resets manure, unlocks, flock training, species mastery, helper upgrades, "
                "balance tweaks, field settings and the current replay.",
                parent=parent or self.root, default="no"):
            return False
        if not self.profile.reset(self.balance_path):
            messagebox.showerror("Could not start a new game", self.profile.last_error, parent=parent or self.root)
            return False
        self.run_id = None  # Late worker results cannot award an old battle again.
        self._discard_movie()
        if self.dev_window and self.dev_window.winfo_exists():
            self.dev_window.close()
        self.dev_window = None
        for window in (self.lab, self.report_window, self.settings_window):
            if window and window.winfo_exists():
                window.destroy()
        self.lab = self.report_window = self.settings_window = None
        if self.cutscene:
            self.cutscene.destroy()
            self.cutscene = None
        self.balance_settings = BalanceSettings()
        self.balance_load_error = None
        self.mode = "campaign"
        self.selected = "chicken"
        self.intermediate_frames, self.render_scale = 5, 2.
        self.speed, self.frame_index = 1., 0
        self.resume_position, self.resume_after_render = 0., True
        self.last_uploaded, self.requested_frame = -1, -1
        self.display_request, self.display_deadline = 0, 0.
        self.pending_result = self.battle_config = None
        self.battle_level, self.battle_mode, self.reward = 1, "campaign", 0
        self.speed_button.configure(text="1×")
        self.pause_button.configure(text="Play", state="normal")
        self._new_plan()
        self.timeline.configure(to=1)
        self.timeline.set(0)
        self.library_scroll.yview_moveto(0)
        self._fit_view()
        return True

    def _open_dev_mode(self):
        if self.state != "planning":
            return
        if self.dev_window and self.dev_window.winfo_exists():
            self.dev_window.lift()
            return
        from .dev_mode import DevMode
        self.dev_window = DevMode(self.root, self.assets, self.balance_settings,
                                  self._apply_balance, self.balance_path, self.balance_load_error,
                                  field_size=(self.rows, self.cols))

    def _apply_balance(self, settings):
        # Save first: failed writes leave both the session and old file intact.
        settings.save(self.balance_path)
        self.balance_settings = settings.clone()
        self.balance_load_error = None
        if self.lab and self.lab.winfo_exists():
            self._lab_draw()

    def _open_lab(self, initial="training"):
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
        choices = [("training", "Flock training"), *[(kind, data["name"]) for kind, data in UNITS.items()], ("helpers", "Helpers")]
        for i, (kind, name) in enumerate(choices):
            tabs.columnconfigure(i % 4, weight=1, uniform="grove-tabs")
            self._button(tabs, name, lambda k=kind: self._lab_select(k), padx=9, pady=8).grid(row=i // 4, column=i % 4, sticky="ew", padx=2, pady=2)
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
        if kind == "training":
            self._label(self.lab_body, "Train once. The whole flock learns.", 20, INK, True).pack(anchor="w", pady=(8, 12))
            self._label(self.lab_body, "Core training applies to every species, including future unlocks.\nChoose a species tab for its special abilities and personal recovery upgrades.",
                        12, MUTED, justify="left", wraplength=800).pack(anchor="w", pady=(0, 16))
            levels = self.profile.training
            for key, title, description in [("speed", "Speed", "Movement + reach"),
                    ("appetite", "Appetite", "Consumption + capacity; Chicken and Starling keep one ordinary target"),
                    ("awareness", "Awareness", "Intelligence + vision")]:
                multipliers = " → ".join(f"{self.balance_settings.get(f'upgrade.{key}.{tier}'):g}×" for tier in (1, 2, 3))
                self._upgrade_row("training", key, f'{title}   {"●" * levels[key]}{"○" * (3 - levels[key])}', description + "\n" + multipliers)
            all_max = all(levels[key] == 3 for key in ("speed", "appetite", "awareness"))
            machine = self.balance_settings.get("upgrade.machine")
            self._upgrade_row("training", "machine", "Eating machine" + ("  ●" if levels["machine"] else ""),
                              f"{machine:g}× all stats for the flock · Opens when all three branches are complete", gate=all_max)
            self._bind_scroll(self.lab_body, self.lab_scroll)
            return
        if kind == "helpers":
            self._label(self.lab_body, "A little help goes a long way.", 19, INK, True).pack(anchor="w", pady=(4, 13))
            for key, data in APPARATUS.items():
                level = self.profile.apparatus_levels[key]
                card = tk.Frame(self.lab_body, bg=PAPER, highlightbackground=LINE, highlightthickness=1)
                card.pack(fill="x", pady=7)
                image = self._label(card, "")
                image.configure(image=self.assets.photo(key+str(level), 54))
                image.pack(side="left", padx=14, pady=14)
                content = tk.Frame(card, bg=PAPER)
                content.pack(side="left", expand=True, fill="x")
                self._label(content, data["level_names"][level-1], 12, INK, True).pack(anchor="w")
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
        stats = self.balance_settings.raw_stats(kind, self.profile.effective_upgrades()[kind])
        self._label(copy, "  ·  ".join(f"{key[:3].upper()} {value:g}" for key, value in stats.items()), 10, MUTED, wraplength=720, justify="left").pack(anchor="w", pady=6)
        self._label(copy, "Inherits shared flock training. Ordinary pecks eat one target." if kind in ("chicken", "starling") else "Inherits shared flock training.",
                    11, GREEN).pack(anchor="w")
        if kind not in self.profile.unlocked:
            self._label(self.lab_body, "A new ally for the field.", 16, INK, True).pack(anchor="w", pady=12)
            self._label(self.lab_body, data["role"], 12, MUTED).pack(anchor="w")
            cost = self.profile.unlock_cost(kind)
            self._button(self.lab_body, f"Unlock {data['name']} · {cost} manure", lambda: self._purchase("unlock", kind), True,
                         state="normal" if cost is not None and self.profile.manure >= cost else "disabled").pack(anchor="w", pady=20)
            self._bind_scroll(self.lab_body, self.lab_scroll)
            return
        levels = self.profile.upgrades[kind]
        self._label(self.lab_body, "SPECIES MASTERY  /  SPECIAL ABILITIES", 11, MUTED, True).pack(anchor="w", pady=(10, 5))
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
        text.pack(side="left", expand=True, fill="x", padx=12, pady=10)
        self._label(text, title, 12, INK, True).pack(anchor="w")
        desc = self._label(text, description, 10, MUTED, wraplength=620, justify="left")
        desc.pack(anchor="w", pady=(4, 0))
        text.bind("<Configure>", lambda e: desc.configure(wraplength=max(150, e.width)))
        cost = self.profile.training_cost(key) if kind == "training" else self.profile.upgrade_cost(kind, key)
        label = "Complete" if cost is None and gate else "Locked" if not gate else f"Grow · {cost}"
        self._button(row, label, lambda: self._purchase("training" if kind == "training" else "unit", kind, key),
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
        elif action == "training":
            ok = self.profile.upgrade_training(channel)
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
                    "6  GROW BETWEEN BATTLES\nEach eaten locust earns manure, even in a defeat. Victories add a plant-survival bonus. Buy Speed, Appetite and Awareness once in Flock training: all current and future species inherit them. Max all three branches to open the shared Eating machine boost. Species mastery teaches specials and shortens that species’ bathroom and drinking breaks. Chicken and Starling always eat one target per ordinary attack; named specials can hit several. Each ally can join at most one group-skill activation per turn.\n\n"
                    "7  TWO WAYS TO PLAY\nCampaign increases swarm size and pressure after each victory. Sandbox lets you tune the plant grid, locust count and seed. A round ends when all introduced locusts are eaten or the turn limit is reached. Clear the swarm with at least 40% of the plants left to pass. Save 40%, 60% or 80% for a bronze, silver or gold medal. Below 40%, retry the same field. Score compares turns taken and plants still standing.\n\n"
                    "Playback speeds range from 0.5× to 8×. Zoom with + / − or Ctrl+scroll. Middle-drag or use scrollbars to pan; Fit restores the whole field. Zoom and pan reuse the saved full-board images and preserve the current time. Field settings lets you choose 0–20 intermediate frames per turn (default 5). Walking animals route around plant cores; Starlings and reserves fly over them. The completion report shows each animal’s cumulative kills, with poop and drink markers.\n\nReplay files contain the complete battle as JSON. Permanent progress is saved locally; flock funds reset each round. In sandbox, progression unlocks still apply. Field settings → Start new game clears progress and balance tweaks and returns to the first field.")
        text.configure(state="disabled")
        self._button(win, "Back to the field", win.destroy, True).pack(anchor="e", padx=27, pady=20)

    def _close(self):
        self.closing = True
        self.playing = False
        if self.dev_window and self.dev_window.winfo_exists():
            self.dev_window.close()
        self._discard_movie()
        self.root.destroy()
