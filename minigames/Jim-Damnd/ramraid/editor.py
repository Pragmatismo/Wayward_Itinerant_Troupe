from copy import deepcopy
from functools import lru_cache
import math, re
import pygame as pg
from .common import WIDTH, HEIGHT, project, unproject, turn, placement_height
from .game import Race
from .render import Camera, panel, label, button, GOLD, PAPER, MUTED, GREEN, BLUE, INK
from .storage import folder, write_atomic, read_optional


class Workshop:
    def __init__(self, data, catalog, kits, assets):
        self.data = deepcopy(data)
        self.catalog = catalog
        self.kits = kits
        self.assets = assets
        self.groups = {"Assemblies": list(kits)}
        for k, s in catalog.items():
            if s["group"] not in ("Player", "Loot", "Honours"):
                self.groups.setdefault(s["group"], []).append(k)
        self.group = "Assemblies"
        self.index = 0
        self.angle = 0
        self.snap = 1
        self.cam = Camera(*self.data["spawn"])
        self.undo_stack = []
        self.changes = False
        self.message = ""
        self.msg_time = 0
        self.exit_armed = False
        self.dialog = None
        self.entry = ""
        self.choices = []
        self.choice = 0
        self.form_error = ""
        self.rebuild()

    def rebuild(self):
        self.race = Race(self.data, self.catalog, self.kits, self.assets.meta)

    @property
    def key(self):
        return self.groups[self.group][self.index]

    def notify(self, msg):
        self.message = msg
        self.msg_time = pg.time.get_ticks() + 3200

    def cycle_group(self, d):
        groups = list(self.groups)
        self.group = groups[(groups.index(self.group) + d) % len(groups)]
        self.index = 0

    def cycle_item(self, d):
        self.index = (self.index + d) % len(self.groups[self.group])

    def at(self, pos):
        ox, oy = self.cam.offsets((WIDTH, HEIGHT))
        x, y = unproject(pos[0] - ox, pos[1] - oy)
        return round(x / self.snap) * self.snap, round(y / self.snap) * self.snap

    def put(self, pos):
        x, y = self.at(pos)
        if not (0 < x < self.data["width"] and 0 < y < self.data["length"]):
            return
        p = dict(piece=self.key, x=x, y=y, r=self.angle)
        if self.key in self.catalog:
            p["z"] = placement_height(self.key, self.catalog[self.key])
        self.undo_stack.append(("add", len(self.data["placements"]), p))
        self.data["placements"].append(p)
        self.changed()

    def remove(self, pos):
        x, y = self.at(pos)
        near = self.race.world.query(x - 5, y - 5, x + 5, y + 5)
        closest = None
        for p in near:
            if p.owner < 0:  # Stage boundaries are laid by the course rules.
                continue
            lx, ly = turn(x - p.x, y - p.y, -p.a)
            w, h = p.spec["footprint"]
            dist = math.hypot(max(0, abs(lx) - w / 2), max(0, abs(ly) - h / 2))
            candidate = (dist, math.hypot(lx, ly), -p.owner)
            if closest is None or candidate < closest:
                closest = candidate
        if closest and closest[0] < 1.55:
            idx = -closest[2]
            item = self.data["placements"].pop(idx)
            self.undo_stack.append(("remove", idx, item))
            self.changed()

    def changed(self):
        self.changes = True
        self.exit_armed = False
        self.rebuild()

    def undo(self):
        if not self.undo_stack:
            return
        kind, i, item = self.undo_stack.pop()
        if kind == "layout":
            self.data = item
        elif kind == "add":
            self.data["placements"].pop(i)
        else:
            self.data["placements"].insert(i, item)
        self.changed()

    def save(self):
        data = deepcopy(self.data)
        if data["name"] == "The Crown Tithe":
            data["name"] = "Custom outskirts"
        try:
            write_atomic(folder() / "custom-course.json", data)
        except OSError as exc:
            self.notify("Save failed: " + str(exc))
            return
        self.data["name"] = data["name"]
        self.changes = False
        self.exit_armed = False
        self.notify("Custom course saved")

    def new_layout(self):
        self.undo_stack.append(("layout", 0, deepcopy(self.data)))
        self.data["placements"] = []
        self.data["name"] = "Custom outskirts"
        self.changed()
        self.notify("Empty layout. Z restores the previous layout.")

    def open_dialog(self, mode):
        self.form_error = ""
        self.dialog = mode
        self.entry = ""
        self.choice = 0
        if mode == "open":
            self.choices = sorted((folder() / "courses").glob("*.json"))
            if not self.choices:
                self.dialog = None
                self.notify("No named courses yet. Ctrl+Shift+S saves one.")

    def dialog_key(self, event):
        if event.key == pg.K_ESCAPE:
            self.dialog = None
            return
        if self.dialog == "name":
            if event.key == pg.K_RETURN:
                name = self.entry.strip()
                slug = re.sub("[^a-z0-9]+", "-", name.lower()).strip("-")
                if not slug:
                    self.form_error = "Give the course a name."
                    return
                path = folder() / "courses" / (slug + ".json")
                if path.exists():
                    self.form_error = "That name is taken. Choose another."
                    return
                data = dict(self.data, name=name)
                try:
                    write_atomic(path, data)
                except OSError:
                    self.form_error = "Could not save this course."
                    return
                self.data["name"] = name
                self.dialog = None
                self.save()
                self.notify("Named copy saved: " + name)
            elif event.key == pg.K_BACKSPACE:
                self.entry = self.entry[:-1]
            elif event.unicode.isprintable() and len(self.entry) < 32:
                self.entry += event.unicode
        elif self.dialog == "open":
            if event.key in (pg.K_DOWN, pg.K_UP):
                self.choice = (self.choice + (1 if event.key == pg.K_DOWN else -1)) % len(
                    self.choices
                )
            if event.key == pg.K_RETURN:
                data = read_optional(self.choices[self.choice], None)
                if not data:
                    self.form_error = "Could not open the selected course."
                    return
                self.undo_stack.append(("layout", 0, deepcopy(self.data)))
                self.data = data
                self.changed()
                self.cam = Camera(*data["spawn"])
                self.dialog = None
                self.notify("Opened " + data["name"])

    def draw_dialog(self, screen):
        panel(screen, (WIDTH // 2 - 237, HEIGHT // 2 - 95, 474, 190), GOLD)
        title = "Save a named course" if self.dialog == "name" else "Open a named course"
        label(screen, title, (WIDTH // 2, HEIGHT // 2 - 70), 24, PAPER, "serif", "center")
        value = self.entry + "▏" if self.dialog == "name" else self.choices[self.choice].stem
        label(screen, value, (WIDTH // 2, HEIGHT // 2 - 13), 19, GOLD, align="center")
        hint = "Type a name" if self.dialog == "name" else "↑ ↓ to choose"
        label(
            screen,
            self.form_error or hint + "   •   Enter to accept   •   Esc to cancel",
            (WIDTH // 2, HEIGHT // 2 + 48),
            12,
            MUTED,
            align="center",
        )

    def pan(self, keys, dt):
        if self.dialog:
            return
        dx = (keys[pg.K_d] or keys[pg.K_RIGHT]) - (keys[pg.K_a] or keys[pg.K_LEFT])
        dy = (keys[pg.K_w] or keys[pg.K_UP]) - (keys[pg.K_s] or keys[pg.K_DOWN])
        vel = 43 if keys[pg.K_LSHIFT] or keys[pg.K_RSHIFT] else 19
        self.cam.x = max(0, min(self.data["width"], self.cam.x + dx * dt * vel))
        self.cam.y = max(0, min(self.data["length"], self.cam.y + dy * dt * vel))

    @lru_cache(maxsize=72)
    def preview(self, key, angle):
        records = self.kits[key]["members"] if key in self.kits else [dict(piece=key, x=0, y=0)]
        cells = []
        for m in records:
            rot = math.radians(m.get("r", 0) + angle)
            model = m["piece"]
            s = self.catalog[model]
            dx, dy = turn(m["x"], m["y"], math.radians(angle))
            px, depth = project(dx, dy)
            z = m.get("z", 0) if key in self.kits else placement_height(key, s)
            _, py = project(dx, dy, z)
            sprite, ox, oy = self.assets.get(model, f'i0.{self.assets.direction(rot,s["angles"])}')
            cells.append(
                (
                    depth + (110 if s.get("roof") else 0),
                    len(cells),
                    sprite,
                    round(px + ox),
                    round(py + oy),
                )
            )
        x0 = min(v[3] for v in cells)
        y0 = min(v[4] for v in cells)
        w = max(v[3] + v[2].get_width() for v in cells) - x0
        h = max(v[4] + v[2].get_height() for v in cells) - y0
        surf = pg.Surface((w, h), pg.SRCALPHA)
        for _, __, img, x, y in sorted(cells):
            surf.blit(img, (x - x0, y - y0))
        ghost = surf.copy()
        ghost.set_alpha(155)
        scale = min(1.8, 190 / w, 80 / h)
        thumb = pg.transform.smoothscale(surf, (max(1, int(w * scale)), max(1, int(h * scale))))
        return ghost, x0, y0, thumb

    def draw(self, screen, render, mouse):
        position = render.world(screen, self.race, self.cam, True)
        if mouse[0] < WIDTH - 270:
            world = self.at(mouse)
            x, y = position(*world)
            pg.draw.circle(screen, GOLD, (round(x), round(y)), 6, 1)
            ghost, dx, dy, _ = self.preview(self.key, self.angle)
            screen.blit(ghost, (x + dx, y + dy))
        px = WIDTH - 265
        panel(screen, (px, 10, 255, HEIGHT - 20), BLUE)
        label(screen, "Map workshop", (px + 15, 22), 22, PAPER, "serif")
        label(screen, "THE OUTSKIRTS", (px + 16, 58), 12, GOLD)
        pg.draw.line(screen, (87, 90, 78), (px + 15, 85), (WIDTH - 25, 85))
        label(screen, "‹", (px + 15, 96), 21, GOLD)
        label(screen, self.group.upper(), (px + 126, 100), 14, PAPER, align="center")
        label(screen, "›", (WIDTH - 37, 96), 21, GOLD)
        y = 133
        start = max(0, min(self.index - 4, len(self.groups[self.group]) - 8))
        for i, k in enumerate(self.groups[self.group][start : start + 8], start):
            if i == self.index:
                pg.draw.rect(screen, (73, 78, 66), (px + 9, y - 3, 235, 24), border_radius=2)
            spec = self.kits.get(k) or self.catalog[k]
            label(screen, spec["name"][:29], (px + 17, y), 12, GOLD if i == self.index else PAPER)
            y += 26
        _, _, _, thumb = self.preview(self.key, self.angle)
        screen.blit(thumb, (px + 128 - thumb.get_width() // 2, 353))
        spec = self.catalog.get(self.key)
        detail = (
            f'{spec["strength_kj"]:g} kJ   /   {spec["points"]} pts'
            if spec
            else f'{len(self.kits[self.key]["members"])} pieces'
        )
        label(screen, detail, (px + 126, 440), 12, GREEN, align="center")
        label(
            screen,
            f"Rotation {self.angle}°   Grid {self.snap:g} m",
            (px + 126, 466),
            12,
            MUTED,
            align="center",
        )
        for i, line in enumerate(
            [
                "WASD / arrows   Pan",
                "Wheel / Tab     Piece / group",
                "LMB / RMB       Place / lift",
                "R / G / Z       Turn / grid / undo",
                "Ctrl+O / N      Open / empty layout",
                "Ctrl+Shift+S    Save named copy",
            ]
        ):
            label(screen, line, (px + 14, 488 + i * 17), 11, MUTED)
        button(screen, pg.Rect(px + 12, 603, 229, 32), "CTRL+S   Save course", False)
        button(screen, pg.Rect(px + 12, 646, 229, 36), "F5   Test drive")
        render.minimap(screen, self.race, (16, HEIGHT - 184, 78, 168), self.cam)
        msg = (
            self.message
            if pg.time.get_ticks() < self.msg_time
            else "Click the map to jump  •  Esc to leave"
        )
        panel(screen, (110, HEIGHT - 45, WIDTH - 499, 29))
        label(screen, msg[:58], (121, HEIGHT - 39), 12, GOLD if self.exit_armed else PAPER)
        if self.dialog:
            self.draw_dialog(screen)

    def click(self, pos, button_id):
        if self.dialog:
            return
        x, y = pos
        if x >= WIDTH - 265:
            if button_id != 1:
                return
            if 90 < y < 126:
                self.cycle_group(-1 if x < WIDTH - 140 else 1)
            if 130 < y < 338:
                start = max(0, min(self.index - 4, len(self.groups[self.group]) - 8))
                i = start + int((y - 130) // 26)
                if i < len(self.groups[self.group]):
                    self.index = i
            if 600 < y < 636:
                self.save()
            if 645 <= y <= 684:
                return "test"
        elif 16 <= x <= 94 and HEIGHT - 184 <= y <= HEIGHT - 16 and button_id == 1:
            self.cam.x = max(0, min(self.data["width"], (x - 21) / 68 * self.data["width"]))
            self.cam.y = max(
                0, min(self.data["length"], (HEIGHT - 21 - y) / 158 * self.data["length"])
            )
        elif button_id == 1:
            self.put(pos)
        elif button_id == 3:
            self.remove(pos)
        return None
