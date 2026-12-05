"""Telegraphed hostile attacks in the driving simulation. Distances use course metres."""
from dataclasses import dataclass
import math
from typing import NamedTuple
from .common import turn


class Charge(NamedTuple):
    notice: float
    windup: float
    speed: float
    duration: float
    reach: float
    damage: float


CHARGES = {
    "sword": Charge(6.9, .42, 8.4, .57, 1.25, 8),
    "spear": Charge(7.6, .47, 7.8, .59, 1.85, 9),
    "pike": Charge(8.4, .57, 7.1, .62, 2.55, 11),
}
# Time to release, travel per metre, arc height and damage.
MISSILES = {
    "arrow": (.48, .036, 3.3, 6),
    "bolt": (.29, .026, 1.0, 9),
    "fire": (.51, .041, 3.0, 11),
}
TRAPS = {"spikes": (13, 1.3), "blade": (17, 1.05)}


@dataclass
class Arrow:
    x: float
    y: float
    tx: float
    ty: float
    elapsed: float
    duration: float
    origin_z: float = 1.7
    damage: float = 6
    kind: str = "arrow"
    cover: tuple = ()

    def height(self, t):
        return self.origin_z * (1-t) + MISSILES[self.kind][2] * 4*t*(1-t)


def clipped_segment(x0, y0, x1, y1, cx, cy, angle, w, h):
    """Return the part of a segment inside a rotated rectangle, as fractions [0, 1]."""
    ax, ay = turn(x0-cx, y0-cy, -angle)
    bx, by = turn(x1-cx, y1-cy, -angle)
    near, far = 0.0, 1.0
    for start, delta, half in ((ax, bx-ax, w/2), (ay, by-ay, h/2)):
        if abs(delta) < 1e-8:
            if abs(start) > half:
                return None
            continue
        t0, t1 = (-half-start)/delta, (half-start)/delta
        near, far = max(near, min(t0, t1)), min(far, max(t0, t1))
        if near > far:
            return None
    return near, far


def cover_height(piece):
    spec = piece.spec
    if "cover_height" in spec:
        return spec["cover_height"]
    if not spec["solid"] or "behavior" in spec:
        return 0
    if spec.get("roof"):
        return 1.45
    if piece.key.endswith(("_tower", "_turret")):
        return 4.8
    if spec["group"] == "Building kit" or piece.key.endswith(
            ("_wall", "_curtain", "_window", "_slit", "_gate")):
        return 3.15
    if piece.key in ("stone", "stakewall", "stakegate", "pavise", "roadblock"):
        return 1.65
    return 0


def cover_on_path(world, shot, shooter):
    covers = []
    for p in world.query(min(shot.x, shot.tx)-2, min(shot.y, shot.ty)-2,
                         max(shot.x, shot.tx)+2, max(shot.y, shot.ty)+2):
        h = cover_height(p)
        if not h or p is shooter:
            continue
        span = clipped_segment(shot.x, shot.y, shot.tx, shot.ty, p.x, p.y, p.a, *p.spec["footprint"])
        if span is None:
            continue
        near, far = span
        # An archer on a raised platform can shoot out of its own embrasure.
        if near < .01 and shooter.z > 2.6:
            continue
        top = p.z + h
        for t in (near, (near+far)/2, far):
            if p.z-.05 <= shot.height(t) <= top:
                covers.append((t, p.uid, p))
                break
    return tuple(sorted(covers))


def release(race, shooter, distance):
    kind = shooter.spec.get("projectile", "arrow")
    base, flight, _, damage = MISSILES[kind]
    alert = math.log2(1+race.arcade.cleared) if race.arcade else 0
    duration = base + distance*flight
    ram = race.ram
    lead = .54 if race.valley else .76
    shot = Arrow(shooter.x, shooter.y, ram.x+ram.vx*duration*lead,
                 ram.y+ram.vy*duration*lead, 0, duration, shooter.z+1.7,
                 damage*(1+.10*alert), kind)
    shot.cover = cover_on_path(race.world, shot, shooter)
    race.arrows.append(shot)
    shooter.a = math.atan2(shot.tx-shooter.x, shot.ty-shooter.y)
    shooter.cooldown = (shooter.spec.get("bow_reload", 2.6) + race.rng.random()*.9)/(1+.09*alert)
    race.events.append("firebow" if kind=="fire" else "bowshot" if kind=="bolt" else "arrow")


def advance_missiles(race, dt):
    flying = []
    for shot in race.arrows:
        shot.elapsed += dt
        fraction = min(1, shot.elapsed/shot.duration)
        hit = next((t for t, _, p in shot.cover if t <= fraction and p.alive), None)
        if hit is not None:
            x, y = shot.x+(shot.tx-shot.x)*hit, shot.y+(shot.ty-shot.y)*hit
            race.puff(x, y, "ember" if shot.kind=="fire" else "wood", 3, z=shot.height(hit))
            continue
        if fraction < 1:
            flying.append(shot)
            continue
        lx, ly = turn(shot.tx-race.ram.x, shot.ty-race.ram.y, -race.ram.angle)
        if abs(lx) < 1.7 and abs(ly) < 2.8:
            race.hostile_hit(shot.damage, {"arrow":"ARROW HIT", "bolt":"BOLT HIT", "fire":"FIRE ARROW"}[shot.kind])
        race.puff(shot.tx, shot.ty, "ember" if shot.kind=="fire" else "dust", 5 if shot.kind=="fire" else 2)
    race.arrows = flying


def attack_style(piece):
    return piece.spec.get("melee", "spear")


def melee_step(race, p, dt, distance):
    """A wind-up fixes the heading. Only the committed lunge can strike the carriage."""
    r = race.ram
    attack = CHARGES[attack_style(p)]

    def recover():
        p.attack_phase = ""
        p.cooldown = 1.7 + (p.uid % 5)*.13

    if not p.attack_phase:
        if p.cooldown > 0 or distance > attack.notice or p.z > .8:
            return False
        p.a = math.atan2(r.x-p.x, r.y-p.y)
        p.attack_phase, p.attack_left = "windup", attack.windup
        return True
    p.attack_left -= dt
    if p.attack_phase == "windup":
        if p.attack_left <= 0:
            p.attack_phase, p.attack_left = "charge", attack.duration
        return True

    # Short sweep steps keep a charging defender on their own side of an intact fence.
    dx, dy = math.sin(p.a), math.cos(p.a)
    old_x, old_y = p.x, p.y
    steps = max(1, math.ceil(attack.speed*dt/.2))
    travel = attack.speed*dt/steps
    for _ in range(steps):
        nx, ny = p.x+dx*travel, p.y+dy*travel
        if (not 1 < nx < race.data["width"]-1 or not 1 < ny < race.data["length"]-1
                or (race.arcade and abs(ny-p.home[1]) > 10)
                or not race.world.free_for_actor(nx, ny)):
            recover()
            break
        p.x, p.y = nx, ny
    p.move_vx, p.move_vy = (p.x-old_x)/dt, (p.y-old_y)/dt
    p.stride = (p.stride + attack.speed*dt*.8) % 1
    race.world.index(p)
    if p.attack_phase == "charge":
        end_x, end_y = p.x+dx*attack.reach, p.y+dy*attack.reach
        contact = clipped_segment(old_x, old_y, end_x, end_y, r.x, r.y, r.angle, 3.25, 5.25)
        if contact is not None:
            u = contact[0]
            hx, hy = old_x+(end_x-old_x)*u, old_y+(end_y-old_y)*u
            samples = max(1, math.ceil(math.hypot(hx-old_x, hy-old_y)/.28))
            if all(race.world.free_for_actor(old_x+(hx-old_x)*j/samples, old_y+(hy-old_y)*j/samples)
                   for j in range(1,samples+1)):
                race.hostile_hit(attack.damage, attack_style(p).upper()+" STRIKE")
            recover()
        elif p.attack_left <= 0:
            recover()
    return True
