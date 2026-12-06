"""Pixel numerals and painted gauges for the driving overlay."""

from functools import lru_cache
import math
import pygame as pg

# A six-pixel-wide arcade face. The narrow colon keeps the clock compact.
DIGITS = {
    "0": ("011110", "111111", "110011", "110011", "110011", "110011", "110011", "111111", "011110"),
    "1": ("001100", "011100", "111100", "001100", "001100", "001100", "001100", "111111", "111111"),
    "2": ("011110", "111111", "000011", "000011", "011110", "110000", "110000", "111111", "111111"),
    "3": ("111110", "111111", "000011", "000011", "011110", "000011", "000011", "111111", "111110"),
    "4": ("000110", "001110", "011110", "110110", "110110", "111111", "111111", "000110", "000110"),
    "5": ("111111", "111111", "110000", "111110", "111111", "000011", "000011", "111111", "111110"),
    "6": ("011110", "111110", "110000", "111110", "111111", "110011", "110011", "111111", "011110"),
    "7": ("111111", "111111", "000011", "000110", "001100", "001100", "011000", "011000", "011000"),
    "8": ("011110", "111111", "110011", "110011", "011110", "110011", "110011", "111111", "011110"),
    "9": ("011110", "111111", "110011", "110011", "111111", "011111", "000011", "011111", "011110"),
    "-": ("0000", "0000", "0000", "0000", "1111", "0000", "0000", "0000", "0000"),
    ":": ("00", "00", "11", "11", "00", "00", "11", "11", "00"),
}
SCORE_INK = ((255, 246, 166), (255, 202, 64), (239, 143, 45))
TIME_INK = ((255, 255, 235), (246, 248, 225), (159, 216, 218))
HURRY_INK = ((255, 239, 181), (255, 137, 79), (248, 76, 73))
EDGE = (35, 24, 39)
CHARGE = (47, 184, 189)
GREEN = (68, 178, 89)
AMBER = (241, 147, 48)
RED = (223, 60, 65)


def outline(face, radius, drop=0):
    """Keep the backing transparent outside the lettering, including the digit counters."""
    w, h = face.get_size()
    out = pg.Surface((w + 2 * radius, h + 2 * radius + drop), pg.SRCALPHA)
    mask = pg.mask.from_surface(face)
    edge = mask.to_surface(
        surface=pg.Surface((w, h), pg.SRCALPHA), setcolor=EDGE, unsetcolor=(0, 0, 0, 0)
    )
    for dx in range(-radius, radius + 1):
        for dy in range(-radius, radius + 1):
            if dx * dx + dy * dy <= radius * (radius + 1):
                out.blit(edge, (radius + dx, radius + dy))
                if drop and dy >= 0:
                    out.blit(edge, (radius + dx, radius + dy + drop))
    out.blit(face, (radius, radius))
    return out


@lru_cache(maxsize=220)
def number(text, pixel, palette):
    widths = [len(DIGITS[c][0]) for c in text]
    face = pg.Surface(((sum(widths) + len(text) - 1) * pixel + pixel, 9 * pixel), pg.SRCALPHA)
    x = 0
    for char, width in zip(text, widths):
        for row, bits in enumerate(DIGITS[char]):
            t = row / 4
            start, end = palette[:2] if t <= 1 else palette[1:]
            color = pg.Color(start).lerp(end, t if t <= 1 else t - 1)
            slant = round((8 - row) * pixel / 8)
            for col, bit in enumerate(bits):
                if bit == "1":
                    pg.draw.rect(face, color, (x + slant + col * pixel, row * pixel, pixel, pixel))
        x += (width + 1) * pixel
    return outline(face, max(2, pixel - 1), max(1, pixel // 2))


def coin(dst, x, y):
    pg.draw.ellipse(dst, EDGE, (x, y, 17, 19))
    pg.draw.ellipse(dst, (155, 86, 43), (x + 2, y + 2, 13, 15))
    pg.draw.ellipse(dst, (255, 206, 71), (x + 3, y + 2, 10, 13))
    pg.draw.line(dst, (255, 244, 159), (x + 6, y + 5), (x + 6, y + 10), 2)


def health_style(fraction, clock):
    if fraction > 0.50:
        return GREEN, None
    if fraction > 0.25:
        return AMBER, None
    if fraction >= 0.05:
        return RED, None
    pulse = (1 + math.cos(clock * math.tau * 1.6)) / 2
    return pg.Color(177, 19, 41).lerp((255, 94, 81), pulse), pulse


def bevel(rect):
    x, y, w, h = rect
    return [
        (x + 4, y),
        (x + w - 5, y),
        (x + w - 1, y + 4),
        (x + w - 1, y + h - 5),
        (x + w - 5, y + h - 1),
        (x + 4, y + h - 1),
        (x, y + h - 5),
        (x, y + 4),
    ]


def gauge(dst, rect, fraction, color, caption, *, quarters=False, alarm=None, flash=0.0):
    """The critical pulse also reaches the rim so a nearly empty fill remains visible."""
    fraction = max(0, min(1, fraction))
    rim = (194, 173, 128) if alarm is None else pg.Color(110, 24, 48).lerp((255, 104, 91), alarm)
    trough = (42, 43, 50) if alarm is None else pg.Color(57, 30, 41).lerp((124, 35, 48), alarm)
    if flash:
        rim = pg.Color(rim).lerp((255, 246, 179), flash)
        trough = pg.Color(trough).lerp((177, 113, 29), flash)
        color = pg.Color(color).lerp((255, 209, 61), flash)
    pg.draw.polygon(dst, EDGE, bevel(rect.move(0, 2)))
    pg.draw.polygon(dst, EDGE, bevel(rect))
    pg.draw.polygon(dst, rim, bevel(rect.inflate(-4, -4)))
    inner = rect.inflate(-8, -8)
    shape = bevel(inner)
    pg.draw.polygon(dst, trough, shape)
    width = round(inner.w * fraction)
    if width:
        old = dst.get_clip()
        dst.set_clip(old.clip((inner.x, inner.y, width, inner.h)))
        pg.draw.polygon(dst, color, shape)
        glint = pg.Color(color).lerp((255, 255, 227), 0.45)
        pg.draw.line(dst, glint, (inner.x + 4, inner.y + 1), (inner.right - 5, inner.y + 1))
        dst.set_clip(old)
    if quarters:
        for i in (1, 2, 3):
            x = inner.x + i * inner.w // 4
            pg.draw.line(dst, EDGE, (x, inner.top), (x, inner.top + 3), 2)
            pg.draw.line(dst, EDGE, (x, inner.bottom - 4), (x, inner.bottom - 1), 2)
    dst.blit(caption, caption.get_rect(center=rect.center))
