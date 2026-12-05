"""Small enamel field badges. Brass hexagons are fittings, round silver ones are powers."""
from functools import lru_cache
import math
import pygame as pg
from .arcade import POWERS
from .throwing import THROWS

INK = (41, 37, 49)
GOLD = (255, 210, 103)
LIGHT = (255, 243, 195)
STEEL = (160, 209, 218)
WOOD = (190, 130, 75)
COPPER = (255, 143, 78)

THROW_COLORS = {"rock": (178, 207, 216), "bomb": (255, 180, 96), "rocket": (255, 119, 113)}


@lru_cache(maxsize=24)
def badge(kind):
    s = pg.Surface((41, 47), pg.SRCALPHA)
    def poly(c, points):
        pg.draw.polygon(s, c, points)
    def line(c, a, b, w=2):
        pg.draw.line(s, c, a, b, w)
    def circle(c, p, r):
        pg.draw.circle(s, c, p, r)
    upgrade = kind in ("head", "shaft", "bearers", "riders")
    tint = GOLD if upgrade else POWERS[kind][2] if kind in POWERS else (143, 226, 158)
    if kind in THROWS:
        tint = THROW_COLORS[kind]
        poly(INK, [(20, 0), (40, 19), (40, 23), (20, 44), (0, 23), (0, 19)])
        poly(tint, [(20, 3), (37, 21), (20, 39), (3, 21)])
        poly((46, 51, 67), [(20, 7), (33, 21), (20, 35), (7, 21)])
    elif upgrade:
        rim = [(20, 1), (37, 9), (37, 28), (20, 41), (3, 28), (3, 9)]
        poly(INK, rim)
        poly(tint, [(20, 4), (34, 11), (34, 27), (20, 37), (6, 27), (6, 11)])
        poly((75, 58, 56), [(20, 7), (31, 13), (31, 25), (20, 33), (9, 25), (9, 13)])
        poly(tint, [(14, 36), (20, 40), (26, 36), (26, 39), (20, 44), (14, 39)])
    else:
        circle(INK, (20, 21), 19)
        circle(tint, (20, 20), 16)
        circle((44, 57, 69), (20, 20), 13)
        line(LIGHT, (11, 9), (17, 6))
    if kind == "rock":
        poly((108, 125, 139), [(10, 23), (14, 15), (22, 12), (28, 18), (25, 26), (17, 28)])
        poly(STEEL, [(10, 23), (14, 15), (22, 12), (20, 19)])
        line(LIGHT, (15, 16), (20, 14))
    elif kind == "bomb":
        line(WOOD, (20, 16), (23, 11), 3)
        circle(GOLD, (26, 12), 3)
        circle(COPPER, (19, 22), 8)
        circle((58, 67, 80), (19, 21), 7)
        line(LIGHT, (15, 20), (17, 17))
    elif kind == "rocket":
        poly(COPPER, [(10, 30), (13, 20), (20, 26)])
        poly(GOLD, [(11, 29), (14, 23), (17, 25)])
        poly(tint, [(12, 24), (12, 19), (21, 14), (29, 10), (26, 20), (21, 28), (17, 28)])
        poly(LIGHT, [(15, 21), (21, 15), (25, 18), (20, 24)])
    elif kind == "head":
        line(WOOD, (11, 26), (25, 13), 5)
        poly(STEEL, [(16, 15), (24, 9), (30, 11), (28, 18), (23, 23)])
        line(LIGHT, (21, 15), (28, 11))
    elif kind == "shaft":
        poly(WOOD, [(9, 23), (25, 11), (31, 17), (14, 30)])
        line(LIGHT, (11, 23), (24, 13))
        line(STEEL, (17, 19), (22, 25), 3)
        line(STEEL, (23, 14), (28, 20), 3)
    elif kind == "bearers":
        for x, y in ((16, 19), (25, 17)):
            circle(COPPER, (x, y - 3), 4)
            poly(STEEL, [(x - 5, y - 4), (x - 3, y - 8), (x + 1, y - 9), (x + 4, y - 6), (x + 4, y - 3)])
            poly((141, 196, 177), [(x - 5, y + 1), (x + 2, y), (x + 5, y + 7), (x - 5, y + 8)])
    elif kind == "riders":
        pg.draw.arc(s, WOOD, (9, 10, 20, 20), -.9, 2.6, 3)
        line(LIGHT, (12, 27), (28, 12))
        poly(STEEL, [(25, 11), (30, 10), (28, 16)])
    elif kind == "haste":
        poly(tint, [(8, 14), (18, 15), (22, 12), (27, 13), (23, 21), (28, 21), (29, 25), (15, 28), (14, 23)])
        line(LIGHT, (9, 16), (17, 18))
        line(LIGHT, (11, 20), (16, 21))
    elif kind == "ward":
        poly(tint, [(20, 9), (29, 12), (27, 22), (20, 30), (13, 24), (11, 12)])
        poly((95, 110, 169), [(20, 13), (25, 14), (24, 21), (20, 25)])
    elif kind == "might":
        poly(tint, [(9, 12), (14, 20), (19, 21), (25, 17), (29, 10), (29, 19), (24, 26), (19, 28), (12, 23)])
        line(LIGHT, (13, 18), (17, 21))
    elif kind == "breach":
        for x, y in ((13, 24), (21, 24), (23, 16), (10, 16)):
            pg.draw.rect(s, (206, 164, 143), (x, y, 6, 5))
        poly(tint, [(21, 8), (14, 19), (20, 19), (16, 28), (27, 15), (21, 15)])
    elif kind == "blast":
        poly(COPPER, [(13, 24), (9, 20), (14, 20), (12, 15), (17, 18), (18, 11), (21, 17), (26, 15), (22, 22)])
        line(LIGHT, (15, 27), (28, 12))
        poly(tint, [(23, 12), (30, 10), (28, 17)])
    elif kind == "rapid":
        for x, y in ((9, 23), (14, 25), (19, 27)):
            line(tint, (x, y), (x + 9, y - 12))
            poly(LIGHT, [(x + 6, y - 12), (x + 11, y - 14), (x + 9, y - 8)])
    elif kind == "repair":
        line(WOOD, (13, 29), (25, 13), 4)
        poly(STEEL, [(15, 12), (18, 9), (30, 17), (27, 22)])
    return s
