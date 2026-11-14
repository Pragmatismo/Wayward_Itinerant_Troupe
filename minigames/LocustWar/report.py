"""Completion report: individual cumulative curves, species colors and medals."""
from __future__ import annotations

import math
import tkinter as tk

from .catalog import UNITS, RESERVES

SPECIES_COLORS = {
    "guinea": "#8551ae", "chicken": "#d85832", "duck": "#008b8d",
    "starling": "#3179c8", "meerkat": "#bd8615", "dragon": "#608638",
    "robin": "#cf4386", "lark": "#795038", "bat": "#344353",
}
MEDAL_COLORS = {"bronze": "#bd7847", "silver": "#9cabb8", "gold": "#dbaf3b"}
PAPER, BG, INK, MUTED = "#fffcf4", "#f4f1e8", "#213d30", "#748074"


def species_name(kind):
    return (UNITS.get(kind) or RESERVES.get(kind) or {}).get("name", kind.title())


class BattleReport(tk.Toplevel):
    def __init__(self, parent, result, assets, available, reward, retry, next_field):
        super().__init__(parent)
        self.title("Field report · Locust War")
        self.geometry("1000x790")
        self.minsize(820, 690)
        self.configure(bg=BG)
        self.transient(parent)
        self.result, self.assets = result, assets
        self.available = list(dict.fromkeys(list(available) + [s["kind"] for s in result.animal_stats]))
        header = tk.Frame(self, bg=INK)
        header.pack(fill="x")
        tk.Label(header, text="The field report", bg=INK, fg=PAPER,
                 font=("DejaVu Sans", 22, "bold")).pack(side="left", padx=24, pady=18)
        tk.Label(header, text="A GOOD DAY'S WORK" if result.victory else "REGROUP & TRY AGAIN", bg=INK,
                 fg="#d9e8ab", font=("DejaVu Sans", 10, "bold")).pack(side="right", padx=24)
        graph = tk.Frame(self, bg=PAPER, highlightbackground="#dedfd0", highlightthickness=1)
        graph.pack(fill="both", expand=True, padx=23, pady=(17, 10))
        tk.Label(graph, text="EVERY APPETITE TELLS A STORY", bg=PAPER, fg=INK,
                 font=("DejaVu Sans", 10, "bold")).pack(anchor="w", padx=18, pady=(12, 6))
        legend = tk.Frame(graph, bg=PAPER)
        legend.pack(fill="x", padx=18)
        for i, kind in enumerate(self.available):
            label = tk.Label(legend, text=f'● {species_name(kind)}', fg=SPECIES_COLORS.get(kind, INK),
                             bg=PAPER, font=("DejaVu Sans", 9, "bold"), anchor="w")
            label.grid(row=i//5, column=i % 5, sticky="w", padx=(0, 22), pady=3)
        self.chart = tk.Canvas(graph, bg=PAPER, highlightthickness=0, height=285)
        self.chart.pack(fill="both", expand=True, padx=12)
        self.chart.bind("<Configure>", self._draw_chart)
        caption = tk.Frame(graph, bg=PAPER)
        caption.pack(fill="x", padx=18, pady=(3, 10))
        self.icons = {kind: assets.photo(kind, 15) for kind in ("poop", "droplet")}
        for kind, text in (("poop", "Pooped"), ("droplet", "Drank")):
            tk.Label(caption, image=self.icons[kind], text="  "+text, compound="left", bg=PAPER,
                     fg=MUTED, font=("DejaVu Sans", 8)).pack(side="left", padx=(0, 16))
        tk.Label(caption, text="One line per animal · Same species, same color · Caller flypasts share one line",
                 bg=PAPER, fg=MUTED, font=("DejaVu Sans", 8)).pack(side="right")
        stats = tk.Frame(self, bg=PAPER)
        stats.pack(fill="x", padx=23, pady=(0, 12))
        badge = tk.Canvas(stats, bg=PAPER, width=95, height=98, highlightthickness=0)
        badge.pack(side="left", padx=(12, 10))
        color = MEDAL_COLORS.get(result.medal, "#a1a995")
        badge.create_polygon(25, 45, 18, 91, 42, 77, 52, 91, 65, 45, fill="#456246", outline="")
        badge.create_oval(15, 8, 77, 70, fill=color, outline="#f2e0ac", width=3)
        badge.create_text(46, 39, text=result.medal[0].upper() if result.medal else "–", fill=PAPER,
                          font=("DejaVu Sans", 23, "bold"))
        facts = tk.Frame(stats, bg=PAPER)
        facts.pack(side="left", fill="both", expand=True, pady=14)
        tk.Label(facts, text=f'{result.saved_percent:.1f}% OF THE FIELD SAVED', bg=PAPER, fg=INK,
                 font=("DejaVu Sans", 18, "bold")).pack(anchor="w")
        title = f'{result.medal.title()} medal' if result.medal else "No medal · Save at least 40% to pass"
        tk.Label(facts, text=f'{title}   ·   {result.plants_remaining}/{result.total_plants} plants standing',
                 bg=PAPER, fg=MUTED, font=("DejaVu Sans", 10)).pack(anchor="w", pady=(5, 0))
        tk.Label(facts, text=f'{result.eaten:,} locusts eaten    /    {result.turns:,} turns    /    +{reward:,} manure',
                 bg=PAPER, fg=INK, font=("DejaVu Sans", 10, "bold")).pack(anchor="w", pady=(8, 0))
        tk.Label(self, text="BRONZE 40%     ·     SILVER 60%     ·     GOLD 80%", bg=BG, fg=MUTED,
                 font=("DejaVu Sans", 9, "bold")).pack()
        if not result.victory:
            tk.Label(self, text=result.reason, bg=BG, fg="#b8663d", wraplength=900,
                     font=("DejaVu Sans", 9)).pack(padx=25, pady=(7, 0))
        buttons = tk.Frame(self, bg=BG)
        buttons.pack(fill="x", padx=23, pady=15)
        def perform(callback):
            self.destroy()
            callback()
        tk.Button(buttons, text="Retry", command=lambda: perform(retry), bg=PAPER, fg=INK,
                  relief="flat", padx=27, pady=12, font=("DejaVu Sans", 11, "bold")).pack(side="right", padx=5)
        if result.victory:
            tk.Button(buttons, text="Next field  →", command=lambda: perform(next_field), bg=INK, fg=PAPER,
                      relief="flat", padx=27, pady=12, font=("DejaVu Sans", 11, "bold")).pack(side="right", padx=5)
        self.after_idle(self._draw_chart)

    def _draw_chart(self, event=None):
        c = self.chart
        c.delete("all")
        width, height = max(400, c.winfo_width()), max(180, c.winfo_height())
        left, top, right, bottom = 55, 23, width-22, height-35
        max_turn = max(1, self.result.turns)
        max_eaten = max(5, max((record["total"] for record in self.result.animal_stats), default=0))
        max_eaten = math.ceil(max_eaten / 5) * 5
        def point(turn, eaten):
            return left+(right-left)*turn/max_turn, bottom-(bottom-top)*eaten/max_eaten
        for i in range(5):
            value = max_eaten*i/4
            y = point(0, value)[1]
            c.create_line(left, y, right, y, fill="#e5e6db")
            c.create_text(left-10, y, text=f"{value:g}", anchor="e", fill=MUTED, font=("DejaVu Sans", 8))
        for i in range(6):
            turn = round(max_turn*i/5)
            x = point(turn, 0)[0]
            c.create_text(x, bottom+13, text=str(turn), fill=MUTED, font=("DejaVu Sans", 8))
        c.create_text(left, 9, text="CUMULATIVE LOCUSTS / ANIMAL", anchor="w", fill=MUTED, font=("DejaVu Sans", 8))
        c.create_text(right, bottom+27, text="TURN", anchor="e", fill=MUTED, font=("DejaVu Sans", 8))
        for record in self.result.animal_stats:
            series = record["series"]
            points = [point(t, value) for t, value in series]
            if series and series[-1][0] < max_turn:
                points.append(point(max_turn, record["total"]))
            if len(points) > 1:
                c.create_line(*[v for p in points for v in p], fill=SPECIES_COLORS.get(record["kind"], INK), width=1.6)
            for event in record["events"]:
                x, y = point(event["turn"], event["eaten"])
                c.create_image(x, y, image=self.icons["poop" if event["kind"] == "poop" else "droplet"])
