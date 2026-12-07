"""Fixed-step race simulation, independent of the display and input device."""

from dataclasses import dataclass
from collections import deque
import math, random
from .common import ASSETS, read_json, turn
from .handling import DEFAULTS
from .physics import bank_width, Ram, Controls
from .world import World, Piece
from .throwing import THROWS, launch
from .campaign import BOONS, Valley
from .arcade import POWERS, STOCK, STRIDE, arcade_stats
from .defence import Arrow, TRAPS, advance_missiles, melee_step, release
from .equipment import BERTHS, Loadout, stats
from .riders import Riders, DEFENDERS, PEOPLE

STEP = 1 / 120
CHEER_POINTS = DEFAULTS["cheer_points"]
CHEER_WINDOW = DEFAULTS["cheer_window"]
TRAP_GRACE = DEFAULTS["guard"]


@dataclass
class Shard:
    key: str
    part: int
    x: float
    y: float
    z: float
    vx: float
    vy: float
    vz: float
    angle: float
    spin: float
    ttl: float
    resting: bool = False
    age: float = 0.0


@dataclass
class Puff:
    x: float
    y: float
    z: float
    vx: float
    vy: float
    vz: float
    life: float
    start: float
    size: float
    color: str


@dataclass
class Pickup:
    kind: str
    x: float
    y: float
    vx: float
    vy: float
    age: float = 0
    zone: int | None = None


@dataclass
class Runoff:
    key: str
    x: float
    y: float
    a: float
    vx: float
    vy: float
    age: float = 0.0
    lifetime: float = 1.65


@dataclass
class Airborne:
    key: str
    x: float
    y: float
    z: float
    vx: float
    vy: float
    vz: float
    a: float
    spin: float
    ejected: bool
    rotation: float = 0.0
    age: float = 0.0
    bounced: bool = False


@dataclass
class Note:
    text: str
    x: float
    y: float
    life: float
    color: str


class Race:
    def __init__(self, data, catalog=None, kits=None, atlas=None, loadout=None, arcade=None, cheer_seed=7237):
        self.data = data
        self.arcade = arcade
        self.world = arcade.world if arcade else World(data, catalog, kits)
        self.loadout = loadout or Loadout()
        self.display_fit = self.loadout
        self.rig = arcade_stats(self.loadout) if arcade else stats(self.loadout)
        self.course_health = float(self.rig.hull)
        self.ram = Ram(*data["spawn"], self.rig.mass, self.rig.drive, self.rig.cadence_limit)
        if arcade or "campaign" in data:
            self.ram.course_width = data["width"]
            self.ram.bank_width = bank_width(data["width"])
        if arcade:
            arcade.health = float(self.rig.hull)
            self.ram.reverse_assist = self.rig.drive / STOCK.drive
        self.riders = Riders(self.loadout.riders)
        self.held_item = None if arcade else "rock"
        self.throw_ready = 0.0
        self.throws = []
        self.trap_safe_until = 0.0
        self.smash_scores = deque()
        self.cheer_left = self.cheer_ready = 0.0
        self.cheer_rng = random.Random(arcade.seed if arcade else cheer_seed)
        self.airborne = []
        self.atlas = atlas or read_json(ASSETS / "sprites" / "index.json")
        self.rng = random.Random(2301)
        self.time = 0.0
        self.remaining = float(data["seconds"])
        self.multiplier = 1
        self.score = self.gold = self.food = self.broken = self.threats = 0
        self.handling_practice = False
        self.status = "running"
        self.time_bonus = 0
        self.events = []
        self.shards = []
        self.dust = []
        self.runoffs = []
        self.loot = []
        self.arrows = []
        self.notes = []
        self.ruins = []
        self.tracks = deque(maxlen=780)
        self.tread_origin = None
        self.tread_time = self.ai_time = self.arrow_grace = self.breath = 0.0
        self.best_combo = 0
        self.combo = 0
        self.last_smash = -10.0
        self.progress_y = self.ram.y
        self.valley = Valley(data["campaign"], self.world.barriers) if "campaign" in data else None
        self.powers = POWERS if arcade else BOONS
        self.boosts = {key: 0.0 for key in self.powers}
        self.aftermath = 0.0
        self.locked = (False, False)
        self.throne = None
        if self.valley:
            self.valley.health = float(self.rig.hull)
            goal = self.valley.stages[-1]["target"]
            self.throne = next(
                (
                    p
                    for p in self.world.pieces
                    if p.key == self.valley.rules["throne"] and math.dist((p.x, p.y), goal) < 0.15
                ),
                None,
            )
            self.remaining = self.valley.stage["seconds"]

    @property
    def district(self):
        if self.arcade:
            return self.arcade.stage_name
        if self.valley:
            return self.valley.stage["name"]
        return next(
            name for start, name in reversed(self.data["districts"]) if self.progress_y >= start
        )

    def puff(self, x, y, kind, n=4, z=0, speed=1.0):
        r = self.rng
        for _ in range(n):
            life = r.uniform(0.28, 0.71)
            self.dust.append(
                Puff(
                    x + r.uniform(-0.5, 0.5),
                    y + r.uniform(-0.5, 0.5),
                    z + r.uniform(0.1, 0.55),
                    r.uniform(-1, 1) * speed,
                    r.uniform(-1, 1) * speed,
                    r.uniform(0.4, 2.6),
                    life,
                    life,
                    r.uniform(0.15, 0.45),
                    kind,
                )
            )

    def emit_shards(self, p, indices, fall=False, source=None):
        ram = self.ram
        r = self.rng
        offsets = self.atlas[p.key]["fragments"]
        for i in indices:
            lx, ly, lz = offsets[i]
            dx, dy = turn(lx, ly, p.a)
            ox, oy = p.x + dx, p.y + dy
            cx, cy = source if source else (ram.x, ram.y)
            sx, sy = ox - cx, oy - cy
            d = max(0.3, math.hypot(sx, sy))
            scatter = r.uniform(0.8, 2.2) if fall else r.uniform(1.4, 3.4)
            inherit = 0.09 if fall else r.uniform(0.19, 0.48)
            self.shards.append(
                Shard(
                    p.key,
                    i,
                    ox,
                    oy,
                    p.z + lz,
                    (0 if source else ram.vx) * inherit + sx / d * scatter + r.uniform(-0.9, 0.9),
                    (0 if source else ram.vy) * inherit + sy / d * scatter + r.uniform(-0.9, 0.9),
                    r.uniform(-1, 0.8) if fall else r.uniform(2.2, 5.2),
                    p.a,
                    r.uniform(-4, 4),
                    r.uniform(4, 7),
                )
            )
        if len(self.shards) > 190:
            del self.shards[:-190]

    def chip(self, p, source=None):
        strength = (self.world.zones[p.uid // STRIDE].initial_hp[p.uid % STRIDE]
                    if self.arcade else p.spec["strength_kj"])
        if p.hp < strength * 0.66 and not p.chipped and p.spec["fractures"]:
            self.emit_shards(
                p, range(max(1, len(self.atlas[p.key]["fragments"]) // 4)), source=source
            )
            p.chipped = True

    def launch_person(self, p, impact):
        speed, ux, uy = impact
        # Alternate a dead-centre impact to either shoulder. Glancing hits retain their side.
        side_offset = turn(p.x - self.ram.x, p.y - self.ram.y, -self.ram.angle)[0]
        side = 1 if side_offset > 0.12 else -1 if side_offset < -0.12 else (1 if p.uid % 2 else -1)
        ejected = speed >= 7.2
        forward = 0.65 if ejected else 0.9
        outward = 1.15 if ejected else 0.6
        dx, dy = ux * forward + uy * side * outward, uy * forward - ux * side * outward
        length = max(0.01, math.hypot(dx, dy))
        distance = (36 + min(speed, 19) * 1.5) if ejected else (3.2 + speed * 1.1)
        vx, vy = dx / length * distance, dy / length * distance
        self.airborne.append(
            Airborne(
                p.key,
                p.x,
                p.y,
                p.z + 0.15,
                vx,
                vy,
                12.5 if ejected else 3.3 + speed * 0.49,
                math.atan2(vx, vy),
                side * (720 if ejected else 300),
                ejected,
            )
        )

    def demolish(self, p, collapse=False, launch=None, source=None):
        if not p.alive or (p is self.throne and not self.valley.in_keep):
            return
        if self.arcade:
            self.arcade.uncover(self, p)
        self.world.remove(p)
        self.broken += int(not collapse)
        if "behavior" in p.spec:
            # Route a struck character off the course in a cloud of dust.
            side = 1 if turn(p.x - self.ram.x, p.y - self.ram.y, -self.ram.angle)[0] > 0 else -1
            dx, dy = turn(side * 3.8, 0.9, self.ram.angle)
            if p.spec["behavior"] in PEOPLE and (launch or collapse):
                self.launch_person(p, launch or (2.3, dx / 3.91, dy / 3.91))
            else:
                self.runoffs.append(Runoff(p.key, p.x, p.y, math.atan2(dx, dy), dx, dy))
            self.puff(p.x, p.y, "dust", 6)
            self.threats += int(p.spec.get("behavior") in DEFENDERS)
            if p.spec.get("behavior") in DEFENDERS:
                self.ram.stamina = min(100, self.ram.stamina + 3)
            self.events.append("scatter")
        else:
            count = len(self.atlas[p.key]["fragments"])
            self.emit_shards(
                p, range(max(1, count // 4) if p.chipped else 0, count), collapse, source
            )
            self.ruins.append((p.x, p.y, p.spec["material"], p.uid))
            self.puff(p.x, p.y, p.spec["material"], 6 if collapse else 4, p.z * 0.25)
            self.events.append(p.spec["material"])
        points = self.arcade.value(p) if self.arcade else p.spec["points"]
        if not collapse and points >= 15:
            self.combo = self.combo + 1 if self.time - self.last_smash < 2.0 else 1
            self.best_combo = max(self.best_combo, self.combo)
            self.last_smash = self.time
            points += min(self.combo - 1, 6) * 3
        zone = self.valley.zone(p.y) if self.valley else p.uid // STRIDE
        scored = self.award(points, zone, destruction=True)
        self.count_destruction(points)
        if points >= 15 and not collapse:
            self.notes.append(Note(f"+{scored}", p.x, p.y, 0.9, "score"))
        for kind, amount in p.spec.get("drops", {}).items():
            for _ in range(amount):
                angle = self.rng.random() * math.tau
                self.loot.append(
                    Pickup(
                        kind,
                        p.x + math.sin(angle) * 0.7,
                        p.y + math.cos(angle) * 0.7,
                        math.sin(angle) * 2.1,
                        math.cos(angle) * 2.1,
                        zone=zone,
                    )
                )
        for roof in p.dependants:
            self.demolish(roof, True, source=source)
        if self.arcade and p.key.endswith("_throne"):
            self.arcade.throne_broken(self, p)

    def collisions(self):
        r = self.ram
        nearby = self.world.query(r.x - 4, r.y - 4, r.x + 4, r.y + 4)
        # Deterministic order, nearest contact first. Re-evaluate after each impulse.
        ordered = sorted(nearby, key=lambda p: ((r.x - p.x) ** 2 + (r.y - p.y) ** 2, p.uid))
        for p in ordered:
            if not p.alive:
                continue
            if "boon" in p.spec:
                if math.dist((r.x, r.y), (p.x, p.y)) < 3.35:
                    kind = p.spec["boon"]
                    self.boosts[kind] = BOONS[kind][1]
                    self.world.remove(p)
                    self.notes.append(Note(BOONS[kind][0].upper(), p.x, p.y, 1.15, "loot"))
                    self.events.append("boon")
                continue
            if not p.spec["solid"] or p.z > 2.6:
                continue
            w, d = p.spec["footprint"]
            hit = r.contact(p.x, p.y, w / 2, d / 2, p.a, with_face=True)
            if hit is None:
                continue
            depth, nx, ny, lever, closing, mass, nose = hit
            hazard = p.spec.get("hazard")
            if hazard and self.time >= max(p.hazard_ready, self.trap_safe_until):
                damage, recovery = TRAPS[hazard]
                p.hazard_ready = self.time + recovery
                self.hostile_hit(damage, "SPIKES" if hazard == "spikes" else "BLADE HIT")
            if self.arcade and self.boosts["breach"] > 0:
                person = p.spec.get("behavior") in PEOPLE
                self.demolish(p, launch=(max(8, r.speed), -nx, -ny) if person else None)
                continue
            energy = 0.0005 * mass * closing**2
            can_strike = self.time - p.hit_at > 0.19 and closing > 0.70
            if p is self.throne and not self.valley.in_keep:
                can_strike = False
            if can_strike:
                p.hit_at = self.time
                leverage = (3.4 if self.arcade else 1.7) if self.boosts["might"] > 0 else 1.0
                if nose:
                    leverage *= self.rig.impact / 16
                person_hit = p.spec.get("behavior") in PEOPLE
                speed_before = r.speed
                # A fast sweep of the side poles still throws a defender clear.
                contact_speed = max(0.76 * closing + 0.24 * speed_before, 0.82 * speed_before)
                absorbed = min(energy, p.hp / leverage)
                if person_hit and energy * leverage < p.hp:
                    absorbed = energy * 0.30
                if person_hit or energy * leverage >= p.hp:
                    speed_after = math.sqrt(max(0.0, closing**2 - 2000 * absorbed * r.handling["absorb"] / mass))
                    r.impulse((closing - speed_after) * mass, nx, ny, lever)
                    self.demolish(p, launch=(contact_speed, -nx, -ny) if person_hit else None)
                    continue
                p.hp -= energy * leverage
                self.chip(p)
                if energy > 1:
                    self.events.append("thud")
                    self.puff(r.x - nx, r.y - ny, "dust", 3)
            r.impulse(closing * mass * 1.04, nx, ny, lever)
            correction = min(0.75, max(0, depth - 0.003) * 0.95)
            r.x += nx * correction
            r.y += ny * correction
        # The lip catches exceptional impulses that carry the axle to the outer
        # boundary. Ordinary turns reverse on the curved face before this point.
        half = 1.6
        if r.x < half or r.x > self.data["width"] - half:
            if (r.x < half and r.vx < 0) or (r.x > self.data["width"] - half and r.vx > 0):
                r.vx *= -0.96 if r.bank_width else -0.16
            r.x = max(half, min(self.data["width"] - half, r.x))
        rear = self.world.low + half if self.arcade else half
        if r.y < rear or r.y > self.data["length"] - half:
            r.vy *= -0.16 if (r.y < rear) == (r.vy < 0) else 1
            r.y = max(rear, min(self.data["length"] - half, r.y))

    def move_actors(self, dt):
        r = self.ram
        for p in self.world.actors:
            if not p.alive or max(abs(p.x - r.x), abs(p.y - r.y)) > 24:
                continue
            dx, dy = p.x - r.x, p.y - r.y
            dist = max(0.01, math.hypot(dx, dy))
            p.move_vx = p.move_vy = 0.0
            role = p.spec["behavior"]
            p.cooldown -= dt
            if role == "archer" and 3.5 < dist < p.spec.get("bow_reach", 16) and p.cooldown <= 0:
                release(self, p, dist)
            if p.spec.get("melee") and melee_step(self, p, dt, dist):
                continue
            if p.z > 2.6:
                continue
            if role in ("farmer", "sheep", "cow", "archer"):
                threshold = 6.5 if role == "archer" else 8.5
                if dist < threshold:
                    p.flee = 0.75
                if p.flee > 0:
                    p.flee -= dt
                    speed = 3.2 if role == "sheep" else 2.5
                elif math.dist((p.x, p.y), p.home) > 2.8:
                    dx, dy = p.home[0] - p.x, p.home[1] - p.y
                    speed = 0.65
                else:
                    continue
            elif dist < 9.3:
                dx, dy = -dx, -dy
                speed = 1.4 if role == "soldier" else 1.9
            else:
                continue
            target = math.atan2(dx, dy)
            for offset in (0, 0.8, -0.8, 1.5, -1.5):
                angle = target + offset
                nx = p.x + math.sin(angle) * dt * speed
                ny = p.y + math.cos(angle) * dt * speed
                if not (1 < nx < self.data["width"] - 1 and 1 < ny < self.data["length"] - 1):
                    continue
                if self.arcade and abs(ny - p.home[1]) > 10:
                    continue
                if self.world.free_for_actor(nx, ny):
                    p.move_vx, p.move_vy = (nx - p.x) / dt, (ny - p.y) / dt
                    p.x, p.y, p.a = nx, ny, angle
                    p.stride = (p.stride + dt * speed * 0.8) % 1
                    self.world.index(p)
                    break

    @property
    def health(self):
        progress = self.valley or self.arcade
        return progress.health if progress else self.course_health

    def hostile_hit(self, damage, message):
        if self.arrow_grace > 0 or self.status != "running":
            return
        old = self.health
        self.hurt(damage * (1 - self.rig.armour / 100))
        blocked = self.health == old
        self.arrow_grace = .46
        self.notes.append(Note("DEFLECTED" if blocked else message, self.ram.x, self.ram.y,
                               .95, "loot" if blocked else "hit"))
        self.events.append("thud")

    def hurt(self, amount):
        if self.arcade:
            if self.boosts["ward"] <= 0:
                self.arcade.health = max(0.0, self.arcade.health - amount)
        elif self.valley:
            self.valley.health = max(
                0.0, self.valley.health - amount * (0.32 if self.boosts["ward"] > 0 else 1.0)
            )

        else:
            self.course_health = max(0, self.course_health - amount * (.32 if self.boosts["ward"] > 0 else 1.0))

    def visuals(self, dt):
        flying = []
        for actor in self.airborne:
            actor.age += dt
            actor.x += actor.vx * dt
            actor.y += actor.vy * dt
            actor.z += actor.vz * dt
            actor.vz -= 14 * dt
            actor.rotation = (actor.rotation + actor.spin * dt) % 360
            if actor.ejected:
                if actor.age < 1.95:
                    flying.append(actor)
                continue
            if actor.z <= 0 and actor.vz < 0:
                actor.z = 0
                if actor.bounced:
                    a = actor.a
                    self.runoffs.append(
                        Runoff(
                            actor.key,
                            actor.x,
                            actor.y,
                            a,
                            math.sin(a) * 4.0,
                            math.cos(a) * 4.0,
                            lifetime=2.45,
                        )
                    )
                    continue
                actor.bounced = True
                actor.vz = -actor.vz * 0.40
                actor.vx *= 0.54
                actor.vy *= 0.54
                actor.spin *= 0.6
                self.puff(actor.x, actor.y, "dust", 2)
            flying.append(actor)
        self.airborne = flying
        for runner in self.runoffs:
            runner.age += dt
            runner.x += runner.vx * dt
            runner.y += runner.vy * dt
        self.runoffs[:] = [runner for runner in self.runoffs if runner.age < runner.lifetime]
        for s in self.shards:
            s.ttl -= dt
            s.age += dt
            if s.resting:
                continue
            s.vz -= 10.5 * dt
            s.x += s.vx * dt
            s.y += s.vy * dt
            s.z += s.vz * dt
            s.angle += s.spin * dt
            if s.z <= 0:
                s.z = 0
                s.vz *= -0.25
                s.vx *= 0.63
                s.vy *= 0.63
                s.spin *= 0.52
                if s.vz < 0.52:
                    s.resting = True
        self.shards[:] = [s for s in self.shards if s.ttl > 0]
        for p in self.dust:
            p.life -= dt
            p.x += p.vx * dt
            p.y += p.vy * dt
            p.z += p.vz * dt
        self.dust[:] = [p for p in self.dust if p.life > 0][-120:]
        for n in self.notes:
            n.life -= dt
        self.notes[:] = [n for n in self.notes if n.life > 0][-12:]

    def effects(self, dt):
        self.visuals(dt)
        advance_missiles(self, dt)
        self.arrow_grace -= dt
        remaining = []
        for v in self.loot:
            v.age += dt
            v.x += v.vx * dt
            v.y += v.vy * dt
            v.vx *= math.exp(-4 * dt)
            v.vy *= math.exp(-4 * dt)
            dx, dy = turn(v.x - self.ram.x, v.y - self.ram.y, -self.ram.angle)
            d = math.hypot(max(0, abs(dx) - 1.7), max(0, abs(dy) - 2.8))
            if v.age > 0.11 and d < 1.9:
                if v.kind == "coin":
                    if self.arcade:
                        self.award(self.arcade.coin_points, v.zone)
                    else:
                        self.gold += 4
                        self.award(25, v.zone)
                else:
                    boost = {"ale": 12, "apple": 6, "grain": 8}[v.kind]
                    self.food += 1
                    self.award(8, v.zone)
                    self.ram.stamina = min(100, self.ram.stamina + boost)
                    self.breath = min(2.8, self.breath + 0.4)
                if not any(
                    n.text
                    == (
                        {
                            "coin": f"+{self.arcade.coin_points}" if self.arcade else "+4 GOLD",
                            "ale": "SMALL BEER",
                            "apple": "APPLES",
                            "grain": "GRAIN",
                        }[v.kind]
                    )
                    and n.life > 0.6
                    for n in self.notes
                ):
                    self.notes.append(
                        Note(
                            {
                                "coin": f"+{self.arcade.coin_points}" if self.arcade else "+4 GOLD",
                                "ale": "SMALL BEER",
                                "apple": "APPLES",
                                "grain": "GRAIN",
                            }[v.kind],
                            v.x,
                            v.y,
                            1.15,
                            "loot",
                        )
                    )
                self.events.append("coin" if v.kind == "coin" else "food")
            else:
                remaining.append(v)
        self.loot = remaining

    def award(self, points, zone=None, *, destruction=False):
        if destruction and self.valley and self.valley.rated:
            zone = self.valley.zone(self.ram.y) if zone is None else zone
            if zone >= self.valley.cleared:
                self.valley.points[zone] += points
        elif destruction and self.arcade:
            self.arcade.credit(self.arcade.current if zone is None else zone, points)
        scored = points * self.multiplier
        self.score += scored
        return scored

    def settle_zone(self, qualified):
        self.multiplier = self.multiplier + 1 if qualified else 1

    def count_destruction(self, points):
        if points <= 0 or self.status != "running" or self.time < self.cheer_ready:
            return
        while self.smash_scores and self.time - self.smash_scores[0][0] > self.ram.handling["cheer_window"]:
            self.smash_scores.popleft()
        self.smash_scores.append((self.time, points))
        if sum(score for _, score in self.smash_scores) < self.ram.handling["cheer_points"]:
            return
        self.smash_scores.clear()
        self.cheer_left = self.cheer_rng.uniform(.5, 1.5)
        self.cheer_ready = self.time + self.cheer_left + self.ram.handling["cheer_rest"]
        self.events.append("for_the_queen")
        self.notes.append(Note("FOR THE QUEEN!", self.ram.x, self.ram.y, 1.25, "loot"))
        dx, dy = turn(0, -2.1, self.ram.angle)
        self.puff(self.ram.x + dx, self.ram.y + dy, "dust", 9, speed=2.8)

    def throw(self):
        if self.status != "running" or self.held_item is None or self.time < self.throw_ready:
            return False
        kind = self.held_item
        self.throws.append(launch(self.ram, kind))
        self.events.append(THROWS[kind].sound)
        if self.arcade:
            self.held_item = None
        else:
            self.throw_ready = self.time + .65
        return True

    def shout(self, reverse=False, left_lock=False, right_lock=False):
        """One press of Space, independent of the render and physics tick rates."""
        if self.status != "running" or not self.ram.surge(reverse, left_lock, right_lock):
            return False
        r = self.ram
        self.trap_safe_until = self.time + self.ram.handling["guard"]
        dust = "water" if self.world.terrain.surface(r.x, r.y) == "ford" else "dust"
        for side, locked in ((-1.7, left_lock), (1.7, right_lock)):
            if not locked:
                dx, dy = turn(side, 1.45 if reverse else -1.55, r.angle)
                self.puff(r.x + dx, r.y + dy, dust, 6, speed=2.2)
        self.events.append("hazzar")
        return True

    def step(self, controls, dt=STEP):
        if self.status != "running":
            return
        self.time += dt
        self.locked = (controls.left_lock, controls.right_lock)
        if (self.valley and not self.handling_practice) or (self.arcade and self.arcade.mode == "timed"):
            self.remaining = max(0.0, self.remaining - dt)
        elif not self.arcade and not self.valley:
            self.remaining = max(0, self.data["seconds"] - self.time)
        for kind in self.boosts:
            old = self.boosts[kind]
            self.boosts[kind] = max(0.0, old - dt)
            if self.arcade and kind in ("blast", "rapid") and old > 0 and not self.boosts[kind]:
                self.arcade.arm(self)
        r = self.ram
        old_x, old_y = r.x, r.y
        surface = self.world.terrain.surface(r.x, r.y)
        if self.breath > 0 and controls.push > 0:
            r.vx += math.sin(r.angle) * 1.05 * dt
            r.vy += math.cos(r.angle) * 1.05 * dt
        self.breath = max(0, self.breath - dt)
        if self.cheer_left > 0:
            burn = min(self.cheer_left, dt)
            self.cheer_left -= burn
            impulse = r.drive_force * r.handling["cheer"] * burn
            r.impulse(impulse, math.sin(r.angle), math.cos(r.angle), 0)
        r.step(controls, surface, dt, r.handling["arcade_haste" if self.arcade else "campaign_haste"] if self.boosts["haste"] > 0 else 1.0)
        self.ai_time += dt
        if self.ai_time >= 0.066:
            self.move_actors(self.ai_time)
            self.ai_time = 0.0
        self.collisions()
        self.riders.step(self, dt)
        if self.throws:
            self.throws = [shot for shot in self.throws if shot.step(self, dt)]
        self.effects(dt)
        self.tread_time += dt
        if self.tread_time >= 0.07:
            self.tread_time = 0.0
            if r.speed > 1.8 and (
                r.slip > 0.7
                or controls.skid
                or controls.left_lock
                or controls.right_lock
                or surface in ("soil", "ford", "meadow")
            ):
                ends = []
                for side in (-1.08, 1.08):
                    dx, dy = turn(side, -1.55, r.angle)
                    ends.append((r.x + dx, r.y + dy))
                if self.tread_origin and math.dist(ends[0], self.tread_origin[0]) < 2:
                    hard = tuple(lock or controls.skid or r.slip > 1.7 for lock in self.locked)
                    self.tracks.append((self.tread_origin, ends, hard, surface))
                self.tread_origin = ends
                if r.slip > 0.9 or surface == "ford":
                    self.puff(ends[0][0], ends[0][1], "water" if surface == "ford" else "dust", 1)
            else:
                self.tread_origin = None
        self.progress_y = max(self.progress_y, r.y)
        if self.arcade:
            self.arcade.advance(self, (old_x, old_y))
            return
        if self.valley:
            self.update_valley((old_x, old_y))
            return
        if self.course_health <= 0:
            self.status = "wrecked"
            self.break_ram()
            return
        fx, fy, w = self.data["finish"]
        crossed = old_y < fy <= r.y
        cross_x = old_x + (r.x - old_x) * (fy - old_y) / (r.y - old_y) if crossed else old_x
        if crossed and abs(cross_x - fx) <= w / 2:
            self.status = "finished"
            self.time_bonus = int(self.remaining * 12)
            self.score += self.time_bonus
            self.events.append("finish")
        elif self.remaining <= 0:
            self.status = "timeout"
            self.events.append("end")

    def campaign_medals(self):
        valley = self.valley
        completed = valley.cleared
        return tuple((valley.grade(i) or -1) if i < completed else 0 for i in range(len(valley.stages)))

    def update_valley(self, start):
        v = self.valley
        if v.health <= 0 or self.remaining <= 1e-7:
            self.status = "wrecked" if v.health <= 0 else "timeout"
            if self.status == "timeout":
                self.remaining = 0.0
            self.break_ram()
            return
        if v.cross(start, (self.ram.x, self.ram.y)):
            if v.rated:
                self.settle_zone(v.grade(v.cleared) > 0)
            v.cleared += 1
            v.stage_at = self.time
            self.remaining = v.stage["seconds"] + min(3.0, self.remaining)
            self.score += 100
            self.events.append("checkpoint")
        elif v.in_keep and self.throne and not self.throne.alive:
            if v.rated:
                self.settle_zone(v.grade(v.cleared) > 0)
            v.cleared = len(v.stages)
            self.status = "finished"
            self.time_bonus = int(self.remaining * 12)
            self.score += self.time_bonus
            self.events.append("finish")
            self.arrows.clear()
            self.riders.shots.clear()
            self.throws.clear()

    def break_ram(self):
        r = self.ram
        hull = Piece("ram_hull", self.world.catalog["ram_hull"], r.x, r.y, r.angle, 0, -1, -1)
        self.emit_shards(hull, range(len(self.atlas["ram_hull"]["fragments"])))
        self.puff(r.x, r.y, "wood", 14, speed=2.8)
        bearer = "bearer_foot" if self.loadout.bearers == "hands" else "rig_" + self.loadout.bearers
        crew = [
            ("jim_foot", 0, 1.8),
            (bearer, -1.7, -1.4),
            (bearer, 1.7, -1.4),
            (bearer, -1.7, 1.1),
            (bearer, 1.7, 1.1),
        ]
        for slot, kind in enumerate(self.loadout.riders):
            if kind != "empty":
                x, y, _ = BERTHS[slot]
                crew.append(
                    ("archer" if kind in ("bow", "firebow") else "farmer", x + 0.45 * (slot - 1), y)
                )
        for index, (key, lx, ly) in enumerate(crew):
            dx, dy = turn(lx, ly, r.angle)
            # Fan out around the splinters and run back down the valley towards spawn.
            away = (self.data["spawn"][0] - r.x) / max(35, r.y - self.data["spawn"][1])
            heading = math.atan2(max(-0.85, min(0.85, away)) + lx * 0.16 + 0.055 * (index - 2), -1)
            speed = 4.4 + 0.22 * index
            self.runoffs.append(
                Runoff(
                    key,
                    r.x + dx,
                    r.y + dy,
                    heading,
                    math.sin(heading) * speed,
                    math.cos(heading) * speed,
                    lifetime=4.1,
                )
            )
        r.vx = r.vy = r.yaw = 0.0
        self.arrows.clear()
        self.riders.shots.clear()
        self.throws.clear()
        self.events.extend(["wood", "end"])

    def advance_aftermath(self, dt):
        self.aftermath += dt
        self.visuals(dt)
        return self.aftermath >= (1.2 if self.status == "finished" else 3.2)
