"""Interactive balance workbench. Drafts and trials never touch progression."""
from __future__ import annotations

import queue
import random
import threading
import tkinter as tk
from tkinter import font as tkfont
from tkinter import filedialog, messagebox, ttk

from .balance import BalanceSettings, CREATURE_KINDS, PARAMS, PREDATOR_KINDS, roll
from .catalog import APPARATUS, RESERVES, UNITS
from .dev_visuals import BalanceBoard
from .simulation import BattleConfig, Simulation

BG, PAPER, INK, GREEN, MUTED = "#eef1e6", "#fffdf3", "#213d30", "#325b40", "#627463"
ENTITY_NAMES = {**{k: v["name"] for k, v in UNITS.items()},
                **{k: v["name"] for k, v in RESERVES.items()}, "locust": "Locust",
                "water": "Water apparatus", "catapult": "Catapults", "caller": "Bird callers"}
METRIC_NAMES = {"speed": "Speed / movement", "range": "Attack reach", "attack_area": "Attack area",
                "intelligence": "Intelligence", "consumption": "Bugs per attack", "vision": "Vision",
                "capacity": "Capacity", "thirst": "Thirst resistance", "thirst_per_turn": "Thirst per turn",
                "poop": "Poop retreat", "drink": "Drinking time", "feeding_turns": "Feeding time",
                "wander_speed": "Wandering speed", "special_0": "Special 1", "special_1": "Special 2",
                "special_2": "Special 3", "apparatus": "Apparatus effectiveness"}


def run_trial(settings, seed=42, locusts=120, tier=0, apparatus_level=1, progress=None):
    """Seeded trial with one of every predator, with no profile or reward access."""
    upgrades = {}
    for kind, data in UNITS.items():
        upgrades[kind] = {**settings.tier_upgrades(tier),
                          "specials": [min(3, tier)] * len(data["specials"])}
    placements = [{"kind": kind, "row": i % 3, "lane": i % 5} for i, kind in enumerate(UNITS)]
    apparatus = [{"kind": kind, "level": min(apparatus_level, data["max_level"]),
                  "x": -.25, "y": 1 + i * 2} for i, (kind, data) in enumerate(APPARATUS.items())]
    config = BattleConfig(rows=6, cols=6, locusts=locusts, seed=seed,
                          spawn_per_turn=max(1, min(12, locusts // 35)), max_turns=600)
    simulation = Simulation(config, placements, apparatus, upgrades, balance=settings)
    for i, kind in enumerate(RESERVES):
        simulation._add_unit(kind, -.72, i + 1., 1)
    return simulation.run(progress)


class DevMode(tk.Toplevel):
    """A generic editor for every registered simulation parameter and its preview."""
    def __init__(self, parent, assets, settings, on_apply, balance_path=None, load_error=None, field_size=(6, 6)):
        super().__init__(parent)
        self.title("Dev mode · Balance lab")
        self.geometry(f"{min(1500, self.winfo_screenwidth()-40)}x{min(1000, self.winfo_screenheight()-90)}")
        self.minsize(1100, 760)
        self.field_size = field_size
        self.text_size = 14
        self.ui_font = tkfont.Font(root=self, family="DejaVu Sans", size=self.text_size)
        self.bold_font = tkfont.Font(root=self, family="DejaVu Sans", size=self.text_size, weight="bold")
        self.configure(bg=BG)
        self.transient(parent)
        self.draft = settings.clone()
        self.on_apply, self.balance_path = on_apply, balance_path
        self.invalid, self.widgets, self.editor_vars = {}, {}, {}
        self.loading = False
        self.preview_after = None
        self.trial_after = None
        self.trial_cancel = threading.Event()
        self.trial_events = queue.Queue()
        self.trial_running = False
        self.last_trial = None
        self.closed = False
        self.study_window = None
        self.random_seed = 42
        self.kind_var = tk.StringVar(value="Chicken")
        self.stat_var = tk.StringVar(value=METRIC_NAMES["speed"])
        self.scope_var = tk.StringVar(value="Selected creature / apparatus")
        self.filter_var = tk.StringVar()
        self.show_all = tk.BooleanVar(value=False)
        self.status_var = tk.StringVar(value=load_error or "Edit a value to update the board. Apply to game saves settings for future battles.")
        self.metric_keys = list(METRIC_NAMES)
        for key in PARAMS:
            var = tk.StringVar(value=f"{self.draft.get(key):g}")
            var.trace_add("write", lambda *_args, k=key: self._edited(k))
            self.editor_vars[key] = var
        self._build(assets)
        self.protocol("WM_DELETE_WINDOW", self.close)
        self.bind("<Escape>", lambda _e: self.close())
        self.grab_set()
        self._populate_editor()
        self.status_var.set(load_error or "Edit a value to update the board. Apply to game saves settings for future battles.")

    def _label(self, parent, text=None, **kw):
        kw.setdefault("fg", INK)
        return tk.Label(parent, text=text, bg=parent.cget("bg"),
                        font=self.ui_font, **kw)

    def _button(self, parent, text, command, primary=False):
        return tk.Button(parent, text=text, command=command, bg=GREEN if primary else PAPER,
                         fg="white" if primary else INK, activebackground="#d7e8b8", relief="flat",
                         font=self.bold_font, padx=12, pady=7, cursor="hand2")

    def _combo(self, parent, **kw):
        return ttk.Combobox(parent, font=self.ui_font, **kw)

    def _build(self, assets):
        self.option_add("*TCombobox*Listbox.font", ("DejaVu Sans", self.text_size))
        header = tk.Frame(self, bg=INK)
        header.pack(fill="x")
        tk.Label(header, text="BALANCE LAB", bg=INK, fg="#daeeaa", font=("DejaVu Sans", 22, "bold")).pack(side="left", padx=18, pady=12)
        self._button(header, "Close dev mode", self.close).pack(side="right", padx=(4, 14))
        self.apply_button = self._button(header, "Apply to game", self.apply_to_game, True)
        self.apply_button.pack(side="right", padx=4)
        tools = tk.Frame(self, bg=BG)
        tools.pack(fill="x", padx=14, pady=8)
        for text, callback in (("Save preset", self.save_preset), ("Load preset", self.load_preset),
                               ("Reset defaults", self.reset_defaults), ("Automated study", self.open_study)):
            self._button(tools, text, callback).pack(side="left", padx=(0, 6))
        text_controls = tk.Frame(tools, bg=BG)
        text_controls.pack(side="right")
        self._button(text_controls, "A−", lambda: self._change_text_size(-1)).pack(side="left")
        self.text_size_var = tk.StringVar(value="Text 14")
        self._label(text_controls, textvariable=self.text_size_var).pack(side="left", padx=6)
        self._button(text_controls, "A+", lambda: self._change_text_size(1)).pack(side="left")

        self.status_label = self._label(self, textvariable=self.status_var, anchor="w", justify="left", wraplength=1250)
        self.status_label.pack(side="bottom", fill="x", padx=18, pady=8)
        self.bind("<Configure>", lambda e: self.status_label.configure(wraplength=max(500, e.width-40)) if e.widget == self else None)
        split = tk.PanedWindow(self, orient="horizontal", bg=BG, sashwidth=9, bd=0)
        split.pack(fill="both", expand=True, padx=14, pady=(0, 4))
        editor = tk.Frame(split, bg=PAPER)
        right = tk.Frame(split, bg=BG)
        split.add(editor, minsize=330, width=370)
        split.add(right, minsize=620)
        entity_controls = tk.Frame(editor, bg=PAPER)
        entity_controls.pack(fill="x", padx=12, pady=10)
        self._label(entity_controls, "Select a piece on the field", anchor="w").pack(fill="x")
        self.entity_combo = self._combo(entity_controls, textvariable=self.kind_var,
                                        values=list(ENTITY_NAMES.values()), state="readonly")
        self.entity_combo.pack(fill="x", pady=(6, 2))
        self.entity_combo.bind("<<ComboboxSelected>>", self._entity_changed)
        style = ttk.Style(self)
        self.notebook_style = f"Balance{id(self)}.TNotebook"
        style.configure(self.notebook_style+".Tab", font=self.ui_font, padding=(12, 8))
        book = ttk.Notebook(editor, style=self.notebook_style)
        book.pack(fill="both", expand=True)
        parameters, trial = tk.Frame(book, bg=PAPER), tk.Frame(book, bg=PAPER)
        book.add(parameters, text="Parameters")
        book.add(trial, text="Trial battle")
        controls = tk.Frame(parameters, bg=PAPER)
        controls.pack(fill="x", padx=12, pady=10)
        self.scope_combo = self._combo(controls, textvariable=self.scope_var,
            values=("Selected creature / apparatus", "Upgrade multipliers", "Global constants", "All parameters"), state="readonly")
        self.scope_combo.pack(fill="x")
        self.scope_combo.bind("<<ComboboxSelected>>", lambda _e: self._populate_editor())
        self._label(controls, "Filter parameters", fg=MUTED).pack(anchor="w", pady=(8, 3))
        search = tk.Entry(controls, textvariable=self.filter_var, bg=BG, relief="flat", font=self.ui_font)
        search.pack(fill="x", ipady=5)
        self.filter_var.trace_add("write", lambda *_a: self._populate_editor())
        holder = tk.Frame(parameters, bg=PAPER)
        holder.pack(fill="both", expand=True)
        self.editor_canvas = tk.Canvas(holder, bg=PAPER, highlightthickness=0, bd=0)
        scroll = ttk.Scrollbar(holder, command=self.editor_canvas.yview)
        scroll.pack(side="right", fill="y")
        self.editor_canvas.pack(side="left", fill="both", expand=True)
        self.editor_canvas.configure(yscrollcommand=scroll.set)
        self.editor_body = tk.Frame(self.editor_canvas, bg=PAPER)
        self.editor_window = self.editor_canvas.create_window(0, 0, window=self.editor_body, anchor="nw")
        self.editor_body.bind("<Configure>", lambda _e: self.editor_canvas.configure(scrollregion=self.editor_canvas.bbox("all")))
        self.editor_canvas.bind("<Configure>", lambda e: self.editor_canvas.itemconfigure(self.editor_window, width=e.width))
        self.editor_canvas.bind("<MouseWheel>", lambda e: self.editor_canvas.yview_scroll(-int(e.delta / 120), "units"))
        for button, delta in (("<Button-4>", -3), ("<Button-5>", 3)):
            self.editor_canvas.bind(button, lambda _e, d=delta: self.editor_canvas.yview_scroll(d, "units"))
        self.help_var = tk.StringVar(value="Select an input for its units and allowed range.")
        self.help_label = self._label(parameters, textvariable=self.help_var, wraplength=315, justify="left", anchor="w")
        self.help_label.pack(fill="x", padx=12, pady=10)
        parameters.bind("<Configure>", lambda e: self.help_label.configure(wraplength=max(240, e.width-28)))

        visual_controls = tk.Frame(right, bg=BG)
        visual_controls.pack(fill="x", pady=(0, 7))
        self._label(visual_controls, "Visualize").pack(side="left")
        self.metric_combo = self._combo(visual_controls, textvariable=self.stat_var,
                                        values=list(METRIC_NAMES.values()), state="readonly", width=20)
        self.metric_combo.pack(side="left", fill="x", expand=True, padx=8)
        self.metric_combo.bind("<<ComboboxSelected>>", lambda _e: self._metric_changed())
        tk.Checkbutton(visual_controls, text="All overlays", variable=self.show_all, command=self._schedule_draw,
                       bg=BG, fg=INK, activebackground=BG, font=self.ui_font).pack(side="left")
        random_row = tk.Frame(right, bg=BG)
        random_row.pack(fill="x", pady=(0, 7))
        self._label(random_row, "Variation ±").pack(side="left")
        self.random_var = tk.StringVar()
        self.random_spin = tk.Spinbox(random_row, from_=0, to=100, increment=1, width=5,
                                      textvariable=self.random_var, font=self.ui_font)
        self.random_spin.pack(side="left", padx=6)
        self._label(random_row, "%").pack(side="left")
        self.random_var.trace_add("write", self._random_edited)
        self._button(random_row, "Reroll", self.reroll).pack(side="left", padx=12)
        self._label(random_row, "dashes = roll limits", fg=MUTED).pack(side="left")
        view_controls = tk.Frame(right, bg=BG)
        view_controls.pack(fill="x", pady=(0, 7))
        self._label(view_controls, f"Field {self.field_size[0]} × {self.field_size[1]}").pack(side="left")
        self._button(view_controls, "Fit", self._fit_field).pack(side="right")
        self._button(view_controls, "+", lambda: self._zoom_by(1.3)).pack(side="right", padx=3)
        self.zoom_var = tk.StringVar(value="Fit")
        self._label(view_controls, textvariable=self.zoom_var, width=6).pack(side="right")
        self._button(view_controls, "−", lambda: self._zoom_by(1/1.3)).pack(side="right", padx=3)

        field_split = tk.PanedWindow(right, orient="vertical", bg=BG, sashwidth=8, bd=0)
        field_split.pack(fill="both", expand=True)
        diagram_holder = tk.Frame(field_split, bg=BG)
        field_split.add(diagram_holder, minsize=220, stretch="always")
        self.board_canvas = tk.Canvas(diagram_holder, bg="#1a2d24", bd=0, highlightthickness=0)
        vscroll = ttk.Scrollbar(diagram_holder, command=self.board_canvas.yview)
        hscroll = ttk.Scrollbar(diagram_holder, orient="horizontal", command=self.board_canvas.xview)
        self.board_canvas.grid(row=0, column=0, sticky="nsew")
        vscroll.grid(row=0, column=1, sticky="ns")
        hscroll.grid(row=1, column=0, sticky="ew")
        diagram_holder.grid_columnconfigure(0, weight=1)
        diagram_holder.grid_rowconfigure(0, weight=1)
        self.board_canvas.configure(xscrollcommand=hscroll.set, yscrollcommand=vscroll.set)
        self.board = BalanceBoard(self.board_canvas, assets, *self.field_size)
        self.board_canvas.bind("<Button-1>", self._board_click)
        self.board_canvas.bind("<Configure>", lambda _e: self._schedule_draw())
        self.board_canvas.bind("<MouseWheel>", self._field_wheel)
        self.board_canvas.bind("<Button-4>", lambda e: self._field_wheel(e, 1))
        self.board_canvas.bind("<Button-5>", lambda e: self._field_wheel(e, -1))
        self.board_canvas.bind("<ButtonPress-2>", lambda e: self.board_canvas.scan_mark(e.x, e.y))
        self.board_canvas.bind("<B2-Motion>", lambda e: self.board_canvas.scan_dragto(e.x, e.y, gain=1))
        readout = tk.Frame(field_split, bg=INK)
        field_split.add(readout, minsize=100, height=180, stretch="never")
        self.sample_var = tk.StringVar()
        self.readout_heading = self._label(readout, textvariable=self.sample_var, fg="white", anchor="w", justify="left", wraplength=700)
        self.readout_heading.pack(fill="x", padx=12, pady=(8, 4))
        self.readout_text = tk.Text(readout, height=5, wrap="word", bg=INK, fg="white", relief="flat",
                                    font=self.ui_font, padx=12, pady=3, cursor="arrow", state="disabled")
        readout_scroll = ttk.Scrollbar(readout, command=self.readout_text.yview)
        readout_scroll.pack(side="right", fill="y")
        self.readout_text.pack(fill="both", expand=True)
        self.readout_text.configure(yscrollcommand=readout_scroll.set)
        readout.bind("<Configure>", lambda e: self.readout_heading.configure(wraplength=max(400, e.width-30)))
        self._build_trial(trial)
        self._metric_changed()

    def _build_trial(self, trial):
        trial_controls = tk.Frame(trial, bg=PAPER)
        trial_controls.pack(fill="x", padx=12, pady=12)
        trial_controls.grid_columnconfigure(1, weight=1)
        self.trial_seed_var, self.trial_locusts_var = tk.StringVar(value="42"), tk.StringVar(value="120")
        self.trial_tier_var, self.trial_apparatus_var = tk.StringVar(value="Base"), tk.StringVar(value="1")
        for row, (label, var, lo, hi) in enumerate((("Seed", self.trial_seed_var, 0, 999999999),
                                                   ("Locusts", self.trial_locusts_var, 1, 1000))):
            self._label(trial_controls, label).grid(row=row, column=0, sticky="w", padx=(0, 8), pady=8)
            tk.Spinbox(trial_controls, from_=lo, to=hi, width=10, textvariable=var, font=self.ui_font).grid(row=row, column=1, sticky="ew")
        self._label(trial_controls, "Upgrades").grid(row=2, column=0, sticky="w", pady=8)
        self._combo(trial_controls, values=("Base", "I", "II", "III", "Eating Machine"),
                    textvariable=self.trial_tier_var, state="readonly", width=12).grid(row=2, column=1, sticky="ew")
        self._label(trial_controls, "Helper tier").grid(row=3, column=0, sticky="w", pady=8)
        tk.Spinbox(trial_controls, from_=1, to=10, width=5, textvariable=self.trial_apparatus_var,
                   font=self.ui_font).grid(row=3, column=1, sticky="ew")
        self.trial_button = self._button(trial_controls, "Run trial", self.start_trial, True)
        self.trial_button.grid(row=4, column=0, columnspan=2, sticky="ew", pady=(10, 0))
        text_holder = tk.Frame(trial, bg=PAPER)
        text_holder.pack(fill="both", expand=True, padx=8, pady=(0, 10))
        self.trial_text = tk.Text(text_holder, width=20, height=6, wrap="word", bg=PAPER, fg=INK, relief="flat",
                                  font=self.ui_font, padx=8, pady=3)
        scroll = ttk.Scrollbar(text_holder, command=self.trial_text.yview)
        scroll.pack(side="right", fill="y")
        self.trial_text.pack(fill="both", expand=True)
        self.trial_text.configure(yscrollcommand=scroll.set)
        self._trial_message("Trials use one of every predator and all three helpers on a 6 × 6 field, for up to 600 turns. Base disables specials; upgrades enable them. Trials award no manure and do not advance the campaign.")

    def _change_text_size(self, delta):
        self.text_size = max(12, min(22, self.text_size+delta))
        self.ui_font.configure(size=self.text_size)
        self.bold_font.configure(size=self.text_size)
        self.option_add("*TCombobox*Listbox.font", ("DejaVu Sans", self.text_size))
        self.text_size_var.set(f"Text {self.text_size}")
        self.board.font_size = self.text_size
        self._schedule_draw()

    def _zoom_by(self, factor):
        current = self.board.zoom if self.board.zoom is not None else self.board.scale/96
        self.board.zoom = max(.25, min(3., current*factor))
        self._draw()
        x, y = self.board.to_canvas(*self.board.positions[self._kind()])
        b, c = self.board.layout, self.board_canvas
        c.xview_moveto(max(0, (x-c.winfo_width()/2)/b['world_width']))
        c.yview_moveto(max(0, (y-c.winfo_height()/2)/b['world_height']))

    def _fit_field(self):
        self.board.zoom = None
        self.board_canvas.xview_moveto(0)
        self.board_canvas.yview_moveto(0)
        self._draw()

    def _field_wheel(self, event, direction=None):
        direction = direction if direction is not None else (1 if event.delta > 0 else -1)
        if event.state & 4:
            self._zoom_by(1.3 if direction > 0 else 1/1.3)
        else:
            self.board_canvas.yview_scroll(-direction*3, "units")
        return "break"

    def _kind(self):
        return next((k for k, name in ENTITY_NAMES.items() if name == self.kind_var.get()), "chicken")

    def open_study(self):
        if not self._valid():
            return
        if self.study_window and self.study_window.winfo_exists():
            self.study_window.lift()
            return
        from pathlib import Path
        from .workbench_ui import WorkbenchWindow
        output_base = Path(self.balance_path).parent / "balance-studies" if self.balance_path else Path.cwd()/"balance-studies"
        self.study_window = WorkbenchWindow(self, self.draft, output_base)

    def _metric(self):
        return next((k for k, name in METRIC_NAMES.items() if name == self.stat_var.get()), "speed")

    def _entity_changed(self, _event=None):
        kind = self._kind()
        metric = self._metric()
        if kind in APPARATUS:
            self.stat_var.set(METRIC_NAMES["apparatus"])
        elif metric == "apparatus":
            self.stat_var.set(METRIC_NAMES["speed"])
        self._populate_editor()
        self._metric_changed()

    def _parameter_keys(self):
        scope, kind, query = self.scope_var.get(), self._kind(), self.filter_var.get().strip().casefold()
        for key, param in PARAMS.items():
            if scope == "Selected creature / apparatus" and not (f".{kind}." in f".{key}." or key.startswith(kind + ".")):
                continue
            if scope == "Upgrade multipliers" and not key.startswith("upgrade."):
                continue
            if scope == "Global constants" and (key.startswith(("creature.", "random.", "specials.", "upgrade.")) or key.split(".")[0] in APPARATUS):
                continue
            if query and query not in f"{param.name} {param.group} {key}".casefold():
                continue
            yield key

    def _populate_editor(self):
        for child in self.editor_body.winfo_children():
            child.destroy()
        self.widgets.clear()
        last_group = None
        count = 0
        for key in self._parameter_keys():
            param = PARAMS[key]
            if param.group != last_group:
                self._label(self.editor_body, param.group, anchor="w", wraplength=340).pack(fill="x", padx=12, pady=(12, 4))
                last_group = param.group
            row = tk.Frame(self.editor_body, bg=PAPER)
            row.pack(fill="x", padx=12, pady=3)
            row.grid_columnconfigure(0, weight=1)
            name = self._label(row, param.name, justify="left", anchor="w", wraplength=205)
            name.grid(row=0, column=0, sticky="ew", padx=(0, 8))
            widget = tk.Spinbox(row, from_=param.minimum, to=param.maximum, increment=param.step,
                                textvariable=self.editor_vars[key], width=9, font=self.ui_font,
                                bg="#ffe2d5" if key in self.invalid else BG, relief="flat")
            widget.grid(row=0, column=1, sticky="e", ipady=3)
            row.bind("<Configure>", lambda e, label=name, field=widget:
                     label.configure(wraplength=max(80, e.width-field.winfo_reqwidth()-14)))
            widget.bind("<FocusIn>", lambda _e, k=key: self._show_help(k))
            widget.bind("<Return>", lambda _e: self._draw())
            name.bind("<Enter>", lambda _e, k=key: self._show_help(k))
            self.widgets[key] = widget
            count += 1
        if not count:
            self._label(self.editor_body, "No matching parameters.").pack(padx=12, pady=20)
        self.editor_canvas.yview_moveto(0)

    def _show_help(self, key):
        p = PARAMS[key]
        self.help_var.set(f"{p.description}\nRange {p.minimum:g}–{p.maximum:g}; default {p.default:g}\n{key}")

    def _edited(self, key):
        if self.loading or self.closed:
            return
        try:
            self.draft.set(key, float(self.editor_vars[key].get()))
        except ValueError as exc:
            self.invalid[key] = str(exc)
            self.status_var.set(f"Check {PARAMS[key].name}: enter {PARAMS[key].minimum:g}–{PARAMS[key].maximum:g}.")
        else:
            self.invalid.pop(key, None)
            self.status_var.set("Draft updated. Apply to game to use these values in future battles.")
            if key == self._random_key():
                self._sync_random()
            self._schedule_draw()
        if key in self.widgets:
            self.widgets[key].configure(bg="#ffe2d5" if key in self.invalid else BG)

    def _random_key(self):
        return f"random.{self._kind()}.{self._metric()}"

    def _sync_random(self):
        self.syncing_random = True
        key = self._random_key()
        self.random_spin.configure(state="normal" if key in PARAMS else "disabled")
        self.random_var.set(self.editor_vars[key].get() if key in PARAMS else "—")
        self.syncing_random = False

    def _random_edited(self, *_args):
        if getattr(self, "syncing_random", False):
            return
        key = self._random_key()
        if key in PARAMS:
            self.editor_vars[key].set(self.random_var.get())

    def _metric_changed(self):
        self._sync_random()
        metric, kind = self._metric(), self._kind()
        if metric.startswith("special_"):
            index = int(metric[-1])
            specials = UNITS.get(kind, {}).get("specials", [])
            name = specials[index] if index < len(specials) else "No ability in this slot"
            self.status_var.set(f"{ENTITY_NAMES[kind]} · {name}. Ability overlays show unlocked tiers; base trial has specials disabled.")
        self._schedule_draw()

    def _schedule_draw(self):
        if self.closed:
            return
        if self.preview_after is not None:
            self.after_cancel(self.preview_after)
        self.preview_after = self.after(100, self._draw)

    def _draw(self):
        if self.preview_after is not None:
            self.after_cancel(self.preview_after)
        self.preview_after = None
        if self.closed:
            return
        kind, metric = self._kind(), self._metric()
        rng = random.Random(self.random_seed)
        samples = {}
        tier = 1 if metric.startswith("special_") else 0
        for creature in CREATURE_KINDS:
            try:
                preview = self.draft.preview(creature, metric, tier)
                if metric == "attack_area" and creature != "locust":
                    reach = self.draft.preview(creature, "range")
                    sample = roll(reach["value"], self.draft.get(f"random.{creature}.range", 0), rng)
                    sample *= roll(self.draft.get(f"creature.{creature}.attack_area"), preview.get("random_percent", 0), rng)
                else:
                    sample = roll(preview.get("roll_value", preview["value"]), preview.get("random_percent", 0), rng)
                if preview.get("integer"):
                    sample = max(preview.get("minimum", 0), round(sample))
                    if "maximum" in preview:
                        sample = min(preview["maximum"], sample)
                samples[creature] = sample
            except ValueError:
                continue
        self.board.draw(self.draft, metric, selected_kind=kind, show_all=self.show_all.get(), samples=samples)
        self.zoom_var.set("Fit" if self.board.zoom is None else f"{self.board.zoom*100:.0f}%")
        self.readout_text.configure(state="normal")
        self.readout_text.delete("1.0", "end")
        for index, (color, text) in enumerate(self.board.details):
            tag = f"tier_{index}"
            self.readout_text.tag_configure(tag, foreground=color, spacing3=5)
            self.readout_text.insert("end", text+"\n", tag)
        self.readout_text.configure(state="disabled")
        try:
            preview = self.draft.apparatus_preview(kind, 1) if kind in APPARATUS else self.draft.preview(kind, metric, tier)
            self.sample_var.set(f"{ENTITY_NAMES[kind]} · {preview.get('label', METRIC_NAMES.get(metric, metric))}"
                                + (f" · sample {samples[kind]:.3g}" if kind in samples else ""))
        except ValueError as exc:
            self.sample_var.set(str(exc))

    def _board_click(self, event):
        kind = self.board.hit_test(event.x, event.y)
        if kind in ENTITY_NAMES:
            self.kind_var.set(ENTITY_NAMES[kind])
            self._entity_changed()

    def reroll(self):
        self.random_seed += 1
        self._draw()

    def _valid(self):
        if self.invalid:
            key = next(iter(self.invalid))
            messagebox.showerror("Check balance values", f"{key}: {self.invalid[key]}", parent=self)
            return False
        return True

    def apply_to_game(self):
        if not self._valid():
            return False
        try:
            self.on_apply(self.draft.clone())
        except (OSError, ValueError) as exc:
            messagebox.showerror("Cannot apply balance settings", str(exc), parent=self)
            return False
        self.status_var.set(f"Applied and saved. Future battles use these values. {self.balance_path or ''}")
        return True

    def save_preset(self):
        if not self._valid():
            return
        path = filedialog.asksaveasfilename(parent=self, title="Save balance preset", defaultextension=".json",
                                           filetypes=[("Balance preset", "*.json")], initialfile="locust-war-balance.json")
        if path:
            try:
                self.draft.save(path)
                self.status_var.set(f"Preset saved: {path}")
            except (OSError, ValueError) as exc:
                messagebox.showerror("Cannot save preset", str(exc), parent=self)

    def _replace_draft(self, settings):
        self.draft, self.loading = settings.clone(), True
        self.invalid.clear()
        for key, var in self.editor_vars.items():
            var.set(f"{self.draft.get(key):g}")
        self.loading = False
        self._populate_editor()
        self._sync_random()
        self._draw()

    def load_preset(self):
        path = filedialog.askopenfilename(parent=self, title="Load balance preset", filetypes=[("Balance preset", "*.json")])
        if path:
            try:
                settings = BalanceSettings.load(path)
            except (OSError, ValueError) as exc:
                messagebox.showerror("Cannot load preset", str(exc), parent=self)
                return
            self._replace_draft(settings)
            self.status_var.set(f"Preset loaded into draft: {path}. Apply to game to save it for future battles.")

    def reset_defaults(self):
        self._replace_draft(BalanceSettings())
        self.status_var.set("Defaults restored in the draft. Apply to game to save them.")

    def _trial_message(self, text):
        self.trial_text.configure(state="normal")
        self.trial_text.delete("1.0", "end")
        self.trial_text.insert("1.0", text)
        self.trial_text.configure(state="disabled")

    def start_trial(self):
        if self.trial_running or not self._valid():
            return
        try:
            seed, locusts, apparatus = int(self.trial_seed_var.get()), int(self.trial_locusts_var.get()), int(self.trial_apparatus_var.get())
            if not 0 <= seed <= 999999999 or not 1 <= locusts <= 1000 or not 1 <= apparatus <= 10:
                raise ValueError
            tier = ("Base", "I", "II", "III", "Eating Machine").index(self.trial_tier_var.get())
        except ValueError:
            messagebox.showerror("Check trial settings", "Use seed 0–999,999,999, 1–1,000 locusts and apparatus tier 1–10.", parent=self)
            return
        snapshot = self.draft.clone()
        self.trial_running = True
        self.trial_cancel.clear()
        self.trial_button.configure(state="disabled")
        self._trial_message("Running seeded trial in the background…")
        def progress(turn, spawned, alive):
            if self.trial_cancel.is_set():
                raise InterruptedError("Trial cancelled")
            self.trial_events.put(("progress", (turn, spawned, alive)))
        def worker():
            try:
                result = run_trial(snapshot, seed, locusts, tier, apparatus, progress)
                self.trial_events.put(("result", result))
            except Exception as exc:
                self.trial_events.put(("error", str(exc)))
        threading.Thread(target=worker, name="locust-balance-trial", daemon=True).start()
        self.trial_after = self.after(80, self._poll_trial)

    def _poll_trial(self):
        self.trial_after = None
        if self.closed:
            return
        try:
            while True:
                event, data = self.trial_events.get_nowait()
                if event == "progress":
                    turn, spawned, alive = data
                    self._trial_message(f"Turn {turn} · {spawned} introduced · {alive} locusts still alive…")
                elif event == "error":
                    self.trial_running = False
                    self.trial_button.configure(state="normal")
                    self._trial_message(f"Trial failed: {data}")
                elif event == "result":
                    self.trial_running = False
                    self.trial_button.configure(state="normal")
                    counts = {kind: 0 for kind in PREDATOR_KINDS}
                    drinks = poops = 0
                    for animal in data.animal_stats:
                        counts[animal["kind"]] = counts.get(animal["kind"], 0) + animal["total"]
                        for entry in animal.get("events", []):
                            event_name = entry.get("kind", "") if isinstance(entry, dict) else ""
                            drinks += event_name == "drink"
                            poops += event_name == "poop"
                    outcome = "Passed" if data.victory else "Retry"
                    text = f"{outcome} · {data.turns} turns · {data.eaten} eaten · {data.saved_percent:.1f}% field saved · {drinks} drinks · {poops} poops\n"
                    text += "  |  ".join(f"{ENTITY_NAMES[k]} {n}" for k, n in counts.items())
                    if self.last_trial:
                        text += f"\nChange from last trial: {data.turns-self.last_trial.turns:+d} turns; {data.saved_percent-self.last_trial.saved_percent:+.1f} percentage points saved."
                    self._trial_message(text)
                    # Keep a small summary, not the trial's potentially large replay.
                    data.frames = []
                    self.last_trial = data
        except queue.Empty:
            pass
        if self.trial_running:
            self.trial_after = self.after(80, self._poll_trial)

    def close(self):
        self.closed = True
        if self.study_window and self.study_window.winfo_exists():
            self.study_window.close(restore_grab=False)
        self.trial_cancel.set()
        for job in (self.preview_after, self.trial_after):
            if job is not None:
                self.after_cancel(job)
        self.grab_release()
        self.destroy()
