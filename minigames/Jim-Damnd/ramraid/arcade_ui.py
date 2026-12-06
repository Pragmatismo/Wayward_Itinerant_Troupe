"""Title controls over the original box art and the arcade results podium."""
import math
import pygame as pg
from .render import WIDTH, HEIGHT, hud_text, label, PAPER, GOLD, MUTED, BLUE
from .workshop import plate
from . import hud_art

CHOICES = (
    ("Timed", (50, 453, 121, 41)),
    ("Destruction", (181, 453, 160, 41)),
    ("Queen’s Revenge", (52, 546, 259, 41)),
    ("Enemies", (323, 546, 231, 41)),
    ("Map editor", (30, 603, 194, 38)),
    ("Settings", (30, 650, 194, 38)),
)


def title(app):
    dst = app.canvas
    dst.blit(app.title_cover, app.cover_pos)
    for text, y in (("Arcade Mode", 405), ("Campaign", 501)):
        stamp = hud_text(text, 31, "serif", (255, 229, 161), 3)
        dst.blit(stamp, (29, y))
    for i, (name, rect) in enumerate(CHOICES):
        r = pg.Rect(rect)
        active = i == app.title_focus or r.collidepoint(app.pointer)
        plate(dst, r, (68, 55, 64) if active else (41, 45, 52), (255, 206, 113) if active else (177, 145, 106))
        if active:
            pg.draw.polygon(dst, GOLD, [(r.x + 10, r.centery - 4), (r.x + 15, r.centery), (r.x + 10, r.centery + 4)])
        if name == "Enemies" and not app.enemies_unlocked:
            name = "Enemies · Locked"
        label(dst, name, (r.centerx + 2, r.centery - 13), 20, PAPER, "book", "center")
        app.buttons.append((r, lambda i=i: app.title_action(i)))


def ordinal(rank):
    if 11 <= rank % 100 <= 13:
        return f"{rank}th"
    return str(rank) + {1: "st", 2: "nd", 3: "rd"}.get(rank % 10, "th")


def result(app):
    dst = app.canvas
    r = app.race
    rank = app.arcade_rank
    podium = rank is not None and rank <= 3
    x = WIDTH // 2
    card = pg.Rect(x - 265, 112, 530, 498)
    plate(dst, card, (39, 48, 53), (210, 171, 99))
    label(dst, r.arcade.mode.upper() + "  /  ARCADE", (x, 136), 15, GOLD, align="center")
    if podium:
        metal = ((255, 207, 99), (206, 218, 227), (223, 157, 104))[rank - 1]
        # A little heraldic rosette with a stamped place and falling paper pennants.
        cy = 223
        for dx in (-11, 11):
            pg.draw.polygon(dst, (151, 70, 72), [(x + dx - 8, cy + 8), (x + dx + 8, cy + 8), (x + dx + 10, cy + 40), (x + dx, cy + 35), (x + dx - 7, cy + 42)])
        pts = [(x + math.sin(j * math.pi / 12) * (37 if j % 2 else 32),
              cy + math.cos(j * math.pi / 12) * (37 if j % 2 else 32)) for j in range(24)]
        pg.draw.polygon(dst, metal, pts)
        pg.draw.circle(dst, (81, 63, 58), (x, cy), 25)
        pg.draw.circle(dst, metal, (x, cy), 24, 2)
        label(dst, str(rank), (x, cy - 18), 29, metal, "serif", "center")
        t = (pg.time.get_ticks() - app.result_tick) / 1000
        if t < 4.8:
            for j in range(52):
                u = ((j * 179 + 19) % 481)
                v = (j * 67) % 185 - 160 + t * (79 + (j % 5) * 12)
                if 13 < v < 221:
                    cx = x - 239 + u + 8 * math.sin(t * 1.6 + j)
                    cy = card.y + v
                    pg.draw.line(dst, (metal, BLUE, (217, 114, 118))[j % 3], (cx, cy), (cx + 4 * math.sin(t * 3 + j), cy + 6), 3)
        label(dst, "Congratulations!", (x, 270), 38, PAPER, "serif", "center")
    else:
        label(dst, "The raid is over", (x, 221), 39, PAPER, "serif", "center")
    stamp = hud_art.number(f"{r.score:06d}", 4, hud_art.SCORE_INK)
    dst.blit(stamp, stamp.get_rect(midtop=(x, 327)))
    caption = (ordinal(rank) + " place") if rank else "Score save pending"
    label(dst, caption, (x, 382), 25, GOLD, "book", "center")
    reason = {"timeout": "Time ran out", "quota": "Three zone quotas missed"}.get(r.status, "The ram broke")
    label(dst,f"{reason}   ·   {r.arcade.cleared} gates   ·   {app.arcade_metres()} m", (x, 435), 18, MUTED, "book", "center")
    app.click_button((x - 205, 496, 199, 45), "Play again", app.replay)
    app.click_button((x + 7, 496, 199, 45), "High scores", lambda: app.open_scores(r.arcade.mode), False)
    label(dst, "T   Return to title", (x, 560), 14, MUTED, align="center")
    app.buttons.append((pg.Rect(x - 125, 548, 250, 39), app.to_title))
