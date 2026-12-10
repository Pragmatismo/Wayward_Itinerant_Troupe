"""Driver adjustments shared by the settings folio and fixed-step simulation."""
from math import isfinite

# Key, display label, factory value, minimum, maximum, step.
GROUPS = {
    "Drive": (
        ("drive", "Forward force ×", 2.5, .1, 5, .05),
        ("pace", "Forward speed limit ×", 1, .2, 4, .05),
        ("launch", "Extra launch force ×", 1.6, 0, 6, .1),
        ("walking", "Launch / walking cutoff (m/s)", 4, .25, 20, .25),
        ("falloff", "Low-speed taper exponent", 2, .25, 6, .25),
        ("brake", "Brake force (N)", 6100, 250, 24000, 250),
        ("reverse", "Reverse push (N)", 2350, 100, 16000, 100),
        ("reverse_cap", "Reverse speed limit (m/s)", 3.4, .2, 20, .2),
    ),
    "Steering": (
        ("steer", "Gentle turn angle (rad)", .65, .05, 1.4, .05),
        ("fast_reduce", "Fast turn angle reduction (rad)", .22, 0, 1, .02),
        ("fast", "Fast steering cutoff (m/s)", 12, 1, 50, 1),
        ("response", "Steering response (/s)", 5.6, .4, 24, .4),
        ("max_steer", "Maximum axle angle (rad)", .78, .08, 1.5, .02),
        ("lock", "Wheel-lock angle (rad)", .52, 0, 1.5, .02),
        ("pivot", "Wheel-lock pivot leverage", .8, 0, 4, .05),
        ("lock_brake", "Locked wheel braking", .49, .01, 2, .02),
    ),
    "Grip": (
        ("grip", "Surface grip ×", 2, .05, 4, .05),
        ("walk_grip", "Extra walking grip ×", .85, 0, 4, .05),
        ("rolling", "Rolling resistance ×", 1, 0, 4, .05),
        ("drag", "High-speed air drag ×", 1, 0, 4, .05),
        ("yaw_drag", "Yaw damping (/s)", .33, 0, 4, .05),
        ("yaw_cap", "Yaw limit (rad/s)", 2.5, .25, 8, .25),
    ),
    "Crew": (
        ("lift_rate", "Shift turn limit (rad/s)", 2.4, .1, 10, .1),
        ("lift_response", "Shift alignment response (/s)", 5, .25, 25, .25),
        ("lift_grip", "Shift grip fraction", .08, 0, 1, .02),
        ("lift_angle", "Shift reverse cutoff (degrees)", 165, 90, 180, 1),
        ("plant_rate", "Ctrl correction limit (rad/s)", 2.1, .1, 10, .1),
        ("plant_response", "Ctrl recovery response (/s)", 5, .25, 25, .25),
        ("plant_loss", "Ctrl speed loss per radian", .1, 0, 1, .01),
        ("assist_min", "Crew assist minimum (m/s)", .45, .05, 4, .05),
    ),
    "Boost & impact": (
        ("shout", "Hazzar impulse (seconds of push)", 2.5, .1, 8, .1),
        ("cost", "Hazzar reserve cost", 25, 1, 100, 1),
        ("shout_pivot", "Hazzar pivot leverage ×", 1, 0, 4, .05),
        ("absorb", "Speed loss on a clean smash ×", 1, 0, 2, .05),
        ("cheer", "Destruction cheer thrust ×", 2.5, 0, 8, .1),
    ),
    "Brake & locks": (
        ("brake_cut", "Brake to reverse cutoff (m/s)", .3, .05, 3, .05),
        ("rollback_cut", "Forward recovery cutoff (m/s)", .35, .05, 3, .05),
        ("rollback", "Forward rollback recovery (N)", 5500, 250, 20000, 250),
        ("lock_front", "Front grip loss per lock", .38, 0, 1, .02),
        ("lock_rear", "Rear grip loss per lock", .73, 0, 1, .02),
        ("min_grip", "Locked grip minimum", .12, .01, 1, .01),
        ("plant_grip", "Ctrl sliding grip fraction", .35, 0, 1, .05),
        ("plant_angle", "Ctrl reverse cutoff (degrees)", 150, 90, 180, 1),
    ),
    "Boost timing": (
        ("guard", "Hazzar trap protection (s)", .5, .05, 5, .05),
        ("campaign_haste", "Campaign speed pickup ×", 1.35, 1, 5, .05),
        ("arcade_haste", "Arcade speed pickup ×", 2.15, 1, 6, .05),
        ("cheer_points", "Cheer destruction target (pts)", 300, 25, 3000, 25),
        ("cheer_window", "Cheer scoring window (s)", 1.75, .1, 8, .05),
        ("cheer_rest", "Rest after crew cheer (s)", 2, 0, 10, .1),
    ),
    "Banks": (
        ("spring", "Lower slope restoring force", 3.2, .2, 15, .2),
        ("lip", "Outer slope steepness", .095, .005, .4, .005),
        ("pump", "Downhill crew thrust ×", 1.25, 0, 5, .05),
        ("pump_cap", "Pump speed cutoff ×", 1.65, .25, 5, .05),
        ("look", "Pivot anticipation (s)", .34, 0, 1, .02),
    ),
}
# Peak lateral grip and rolling resistance.
SURFACES = {
    "road": (0.80, 0.024),
    "tar": (0.52, 0.07),
    "bridge": (0.68, 0.028),
    "meadow": (0.59, 0.040),
    "soil": (0.46, 0.060),
    "ford": (0.34, 0.090),
    "gravel": (0.55, 0.054),
    "paving": (0.78, 0.030),
}


GROUPS["Terrain grip"] = tuple(
    ("grip_" + terrain, terrain.title() + " lateral grip", grip, .01, 3, .01)
    for terrain, (grip, _) in SURFACES.items()
)
GROUPS["Terrain drag"] = tuple(
    ("roll_" + terrain, terrain.title() + " rolling resistance", rolling, 0, .5, .002)
    for terrain, (_, rolling) in SURFACES.items()
)
DEFAULTS = {key: value for rows in GROUPS.values() for key, _, value, *_ in rows}


def load_values(saved):
    values = DEFAULTS.copy()
    if isinstance(saved, dict):
        for rows in GROUPS.values():
            for key, _, default, low, high, _ in rows:
                v = saved.get(key, default)
                if type(v) in (int, float) and low <= v <= high and isfinite(v):
                    values[key] = v
    return values
