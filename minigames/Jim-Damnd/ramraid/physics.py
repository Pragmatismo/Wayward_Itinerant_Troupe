"""Planar two-axle dynamics. Metres, seconds, radians, newtons, kilograms."""

from dataclasses import dataclass
import math
from .handling import DEFAULTS, SURFACES


@dataclass
class Controls:
    push: float = 0.0
    steer: float = 0.0
    skid: bool = False
    left_lock: bool = False
    right_lock: bool = False
    lift: bool = False
    plant: bool = False


WHEEL_HALF_TRACK = 1.10  # metres from centre to each line of wheels
HAZZAR_COST = DEFAULTS["cost"]
# One full shout delivers the two crews' ordinary pushing force for 1.8 seconds as an impulse.
SHOUT_IMPULSE_SECONDS = DEFAULTS["shout"]

def bank_width(course_width):
    return min(12.0, course_width * 0.18)


def bank_height(depth):
    """Compressed display height in metres, measured outwards from the valley floor."""
    return 0.037 * depth * depth


class Ram:
    def __init__(self, x, y, mass=1080.0, drive_force=4500.0, cadence_limit=15.8):
        self.x = x
        self.y = y
        self.angle = 0.0
        self.vx = self.vy = self.yaw = self.steer = 0.0
        self.reverse_assist = 1.0
        self.mass = mass
        self.drive_force = drive_force
        self.cadence_limit = cadence_limit
        self.inertia = self.mass * (4.9**2 + 2.65**2) / 12
        self.stamina = 100.0  # Hazzar available for the next shout.
        self.slip = 0.0
        self.surface = "road"
        self.stride = 0.0
        self.odometer = 0.0
        self.bank_width = 0.0
        self.handling = DEFAULTS.copy()
        self.course_width = 0.0

    @property
    def speed(self):
        return math.hypot(self.vx, self.vy)

    @property
    def forward_speed(self):
        return self.vx * math.sin(self.angle) + self.vy * math.cos(self.angle)

    def surge(self, reverse=False, left_lock=False, right_lock=False):
        """Apply a single push at the free wheels, preserving the existing velocity and yaw."""
        free_sides = 2 - int(left_lock) - int(right_lock)
        if free_sides == 0 or self.stamina <= 0:
            return False
        cost = self.handling["cost"]
        spent = min(cost, self.stamina)
        impulse = self.drive_force * self.handling["shout"] * (spent / cost) * free_sides / 2
        if reverse:
            impulse = -impulse
        # With one side locked the force acts one half-track away from the centre of mass.
        lever = WHEEL_HALF_TRACK * self.handling["shout_pivot"] * (int(right_lock) - int(left_lock))
        self.impulse(impulse, math.sin(self.angle), math.cos(self.angle), lever)
        self.stamina -= spent
        return True

    def step(self, ctl, surface, dt, haste=1.0):
        if surface == "tar" and self.surface != "tar":
            self.vx *= .06
            self.vy *= .06
            self.yaw *= .35
        self.surface = surface
        speed = self.speed
        fwd = self.forward_speed
        lift = ctl.lift and not ctl.plant
        h = self.handling
        walking = max(0.0, 1 - speed / h["walking"]) ** h["falloff"]
        lock_turn = int(ctl.right_lock) - int(ctl.left_lock)
        # The crew pulls the tiller into the locked side and pushes on the free side.
        steer_target = max(
            -h["max_steer"], min(h["max_steer"], ctl.steer * max(0, h["steer"] - h["fast_reduce"] * min(speed / h["fast"], 1)) + lock_turn * h["lock"])
        )
        self.steer += (steer_target - self.steer) * (1 - math.exp(-h["response"] * dt))
        sa, ca = math.sin(self.angle), math.cos(self.angle)
        grip, rolling = h["grip_" + surface], h["roll_" + surface]
        grip *= h["grip"]
        rolling *= h["rolling"]
        side = -1 if self.x < self.course_width / 2 else 1
        depth = self.bank_width - min(self.x, self.course_width - self.x) if self.bank_width else 0
        bank = min(1.0, max(0.0, depth) * 1.3)
        if surface == "tar":
            bank = 0.0
        drive = (
            ctl.push
            * self.drive_force * h["drive"]
            * haste
            * max(0, 1 - max(0, fwd) / (self.cadence_limit * h["pace"] * haste))
        )
        if ctl.push < 0:
            drive = (-h["brake"] if fwd > h["brake_cut"] else -h["reverse"] * max(0, 1 - max(0, -fwd) / h["reverse_cap"])) * self.reverse_assist
        if ctl.push > 0 and fwd < -h["rollback_cut"]:
            drive = h["rollback"] * h["drive"] * self.reverse_assist
        if ctl.push > 0 and fwd >= -h["rollback_cut"]:
            drive *= 1 + h["launch"] * walking
        if lift:
            drive = 0
        fx, fy = drive * sa, drive * ca
        torque = lock_turn * drive * h["pivot"]
        if bank:
            # Only the cross-valley component climbs. The curved lip stores energy
            # progressively faster near the edge, leaving travel along the valley free.
            gravity = depth * (h["spring"] + h["lip"] * depth * depth)
            if ctl.push > 0:
                # Runners ease off while climbing and avoid pushing against a rollback.
                alignment = max(0.0, fwd / max(0.1, speed))
                exertion = 1 - bank * (1 - 0.52 * alignment)
                fx *= exertion
                fy *= exertion
            downhill = max(0.0, -side * self.vx)
            if ctl.push > 0 and downhill and not lift:
                # Work done by the runners in the direction of travel on the return.
                effort = ctl.push * min(1.0, downhill / 2) * self.drive_force / self.mass
                taper = max(0.0, 1 - speed / (self.cadence_limit * h["pace"] * haste * h["pump_cap"]))
                if speed > 0.01:
                    assist = self.mass * effort * taper * bank * h["pump"]
                    fx += assist * self.vx / speed
                    fy += assist * self.vy / speed
            fx -= side * gravity * self.mass
            # At the crest the crew lets the nose follow the carve. Q/E and
            # deliberate steering take over from this assistance.
            if not (ctl.left_lock or ctl.right_lock) and ctl.push >= 0 and not (lift or ctl.plant):
                # Look a fraction of a second down the curve so a square-on
                # approach starts to pivot as its uphill velocity runs out.
                heading = math.atan2(self.vx - side * gravity * h["look"], self.vy)
                error = (heading - self.angle + math.pi) % math.tau - math.pi
                turn = max(-2.4, min(2.4, error * 4))
                torque += self.inertia * (turn - self.yaw) * 9 * bank * (1 - abs(ctl.steer))
            # A banked wheel can slide down the face without scrubbing away the
            # energy of the climb. Keep steer and lock authority while sliding.
            grip *= 1 - bank * (0.92 - 0.45 * max(abs(ctl.steer), abs(lock_turn)))
            rolling *= 1 - 0.86 * bank
        slip_max = 0.0
        locks = int(ctl.left_lock) + int(ctl.right_lock)
        for lateral_offset, locked in [
            (-WHEEL_HALF_TRACK, ctl.left_lock),
            (WHEEL_HALF_TRACK, ctl.right_lock),
        ]:
            if not locked:
                continue
            contact_speed = fwd - lateral_offset * self.yaw
            brake = -self.mass * 9.81 * grip * h["lock_brake"] * math.tanh(contact_speed / 0.48)
            fx += brake * sa
            fy += brake * ca
            torque -= lateral_offset * brake
        for offset, steering, weight in [(1.55, self.steer, 0.52), (-1.55, 0.0, 0.48)]:
            wx, wy = self.x + sa * offset, self.y + ca * offset
            vx = self.vx + ca * offset * self.yaw
            vy = self.vy - sa * offset * self.yaw
            wa = self.angle + steering
            rx, ry = math.cos(wa), -math.sin(wa)
            lateral = vx * rx + vy * ry
            slip_max = max(slip_max, abs(lateral))
            limit = self.mass * 9.81 * grip * weight
            if lift:
                limit *= h["lift_grip"]
            elif ctl.plant:
                # Most lateral effort is spent redirecting travel below.
                limit *= h["plant_grip"] + (1 - h["plant_grip"]) * walking
            else:
                limit *= 1 + h["walk_grip"] * walking
            if locks:
                # Sliding wheels spend most of their friction budget on braking.
                limit *= max(h["min_grip"], 1 - locks * (h["lock_front"] if offset > 0 else h["lock_rear"]))
            if offset < 0 and ctl.skid:
                limit *= 0.24
            lateral_force = -limit * math.tanh(6.0 * lateral / max(2.8, speed))
            tx, ty = rx * lateral_force, ry * lateral_force
            fx += tx
            fy += ty
            torque += (wy - self.y) * tx - (wx - self.x) * ty
        if speed > 0.001:
            drag = rolling * self.mass * 9.81 + 3.0 * h["drag"] * speed * speed * (1 - .85 * bank) + (900 if ctl.skid else 0)
            drag = min(drag, self.mass * speed / dt)
            fx -= self.vx / speed * drag
            fy -= self.vy / speed * drag
        self.vx += fx / self.mass * dt
        self.vy += fy / self.mass * dt
        self.yaw += (torque / self.inertia - self.yaw * h["yaw_drag"]) * dt
        self.yaw = max(-self.handling["yaw_cap"], min(self.handling["yaw_cap"], self.yaw))
        assist_turn = 0.0
        if (lift or ctl.plant) and self.speed > h["assist_min"]:
            travel = math.atan2(self.vx, self.vy)
            slip_angle = (travel - self.angle + math.pi) % math.tau - math.pi
            # Preserve an intentional straight reverse. Planted feet can also
            # catch a reversing slide without suddenly flipping forward.
            if ctl.plant and fwd < 0 and (ctl.push < 0 or abs(slip_angle) > math.radians(h["plant_angle"])):
                slip_angle = (slip_angle % math.tau) - math.pi
            if ctl.plant:
                correction = max(-h["plant_rate"] * dt, min(h["plant_rate"] * dt, slip_angle * (1 - math.exp(-h["plant_response"] * dt))))
                retained = self.speed * math.exp(-h["plant_loss"] * abs(correction))
                self.vx = retained * math.sin(travel - correction)
                self.vy = retained * math.cos(travel - correction)
            elif abs(slip_angle) < math.radians(h["lift_angle"]):
                # Apply the crew's turn only this tick so release ends the assist.
                assist_turn = max(-h["lift_rate"] * dt, min(h["lift_rate"] * dt, slip_angle * (1 - math.exp(-h["lift_response"] * dt))))
        if surface == "tar":
            # A shove can turn the ram in pitch, but cannot skip the pool.
            limit = 1.85
            drag = min(math.exp(-1.4 * dt), limit / max(limit, self.speed))
            self.vx *= drag
            self.vy *= drag
        self.x += self.vx * dt
        self.y += self.vy * dt
        self.angle = (self.angle + self.yaw * dt + assist_turn) % math.tau
        self.slip += (slip_max - self.slip) * min(1, dt * 14)
        self.stride = (self.stride + speed * dt * 0.69) % 1
        self.odometer += speed * dt

    def contact(self, ox, oy, half_x, half_y, other_angle, with_face=False):
        """Find overlap and a lever arm for the carriage or its projecting ram head."""
        ca, sa = math.cos(self.angle), math.sin(self.angle)
        cb, sb = math.cos(other_angle), math.sin(other_angle)
        ra, fa = (ca, -sa), (sa, ca)
        rb, fb = (cb, -sb), (sb, cb)
        collisions = []
        for w, d, offset in [(1.30, 2.43, -0.03), (0.62, 0.59, 2.85)]:
            cx, cy = self.x + sa * offset, self.y + ca * offset
            dx, dy = cx - ox, cy - oy
            depth = 1e8
            for ux, uy in (ra, fa, rb, fb):
                span = (
                    w * abs(ra[0] * ux + ra[1] * uy)
                    + d * abs(fa[0] * ux + fa[1] * uy)
                    + half_x * abs(rb[0] * ux + rb[1] * uy)
                    + half_y * abs(fb[0] * ux + fb[1] * uy)
                )
                sep = dx * ux + dy * uy
                overlap = span - abs(sep)
                if overlap <= 0:
                    break
                if overlap < depth:
                    depth = overlap
                    normal = (ux, uy) if sep >= 0 else (-ux, -uy)
            else:
                nx, ny = normal
                # Centre of the overlapping face. A corner strike gets a real yaw impulse.
                lx = max(-w, min(w, -dx * ca + dy * sa))
                ly = max(-d, min(d, -dx * sa - dy * ca))
                ax, ay = ca * lx + sa * (ly + offset), -sa * lx + ca * (ly + offset)
                lever = ay * nx - ax * ny
                closing = max(0.0, -(self.vx * nx + self.vy * ny + self.yaw * lever))
                eff_mass = 1 / (1 / self.mass + lever * lever / self.inertia)
                collisions.append(
                    (
                        closing * closing * eff_mass,
                        depth,
                        nx,
                        ny,
                        lever,
                        closing,
                        eff_mass,
                        offset > 2,
                    )
                )
        if collisions:
            return max(collisions)[1:] if with_face else max(collisions)[1:-1]
        return None

    def impulse(self, magnitude, nx, ny, lever):
        self.vx += magnitude * nx / self.mass
        self.vy += magnitude * ny / self.mass
        self.yaw = max(-self.handling["yaw_cap"], min(self.handling["yaw_cap"], self.yaw + magnitude * lever / self.inertia))
