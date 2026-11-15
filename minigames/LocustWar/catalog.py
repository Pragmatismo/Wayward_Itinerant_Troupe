"""Shared game data for Locust War.

All animal stats are modifiers of the simulation's common base values.  Costs
are deployment supplies; unlocks and upgrades are purchased with manure.
"""

STAT_NAMES = ("speed", "range", "intelligence", "consumption", "vision", "capacity", "thirst")


def _unit(name, role, cost, unlock_cost, stats, specials, description):
    return {"name": name, "role": role, "cost": cost,
            "unlock_cost": unlock_cost, "stats": dict(zip(STAT_NAMES, stats)),
            "specials": specials, "description": description}


UNITS = {
    "guinea": _unit("Guinea Fowl", "Heavy tank", 70, 0,
                    (3.5, 4.5, 4, 2, 3.5, 6, 3),
                    ["Running Peck", "Flock Call", "Screech"],
                    "A sturdy, high-capacity defender. Slow feet, steady appetite."),
    "chicken": _unit("Chicken", "Fast single target", 45, 0,
                     (5, 6, 5, 1, 4, 4, 2),
                     ["Scratch Storm", "Peck Combo", "Wing Flurry"],
                     "Quick, flighty and always thirsty. Excellent at chasing lone locusts."),
    "duck": _unit("Duck", "Area sweep", 85, 140,
                  (5, 5, 6, 3, 5, 5, 2),
                  ["Bill Sweep", "Flying Dash"],
                  "A broad bill catches clusters; frequent water breaks keep it working."),
    "starling": _unit("Starling", "Rapid interceptor", 65, 220,
                      (8, 3, 6, 1, 7, 4, 3),
                      ["Dive Frenzy", "Murmuration"],
                      "Long sight and darting speed make this bird a straggler specialist."),
    "meerkat": _unit("Meerkat", "Clever pack hunter", 110, 330,
                     (4, 4.5, 8, 5, 5, 7, 5),
                     ["Sentry Stance", "Mob"],
                     "Intelligent, economical hunters share everything they can see."),
    "dragon": _unit("Bearded Dragon", "Heavy area attack", 130, 460,
                    (2.5, 5.5, 5, 9, 5, 9, 9),
                    ["Dash", "Tongue Snap", "Sun Bake"],
                    "A slow-moving appetite with a huge sweep and exceptional thirst resistance."),
}

APPARATUS = {
    "water": {
        "name": "Water dish", "cost": 35, "max_level": 5,
        "descriptions": [
            "Water dish: another place to drink. Drinking takes 3 turns.",
            "Hanging water bowl: drinking takes 2 turns.",
            "Water fountain: drinking takes 1 turn.",
            "Water turret: fires water to thirsty animals within a third of the field width.",
            "Robo turret: follows predators and waters them remotely in a single turn.",
        ],
        "level_names": ["Water dish", "Hanging bowl", "Water fountain", "Water turret", "Robo turret"],
        "description": "Shorter water trips mean more time defending the crop.",
    },
    "catapult": {
        "name": "Catapult", "cost": 55, "max_level": 5,
        "descriptions": [
            "Spring board: launches a predator roughly a quarter of the field to the right.",
            "Catapult: launches roughly half the field to the right.",
            "Swivel catapult: launches half the field toward a locust group, with low accuracy.",
            "Mechanical catapult: targets groups up to three quarters of the field away, with medium accuracy.",
            "Cannon: targets locust groups across the full field, with medium accuracy.",
        ],
        "level_names": ["Spring board", "Catapult", "Swivel catapult", "Mechanical catapult", "Cannon"],
        "description": "Idle predators within reach board it for a shortcut toward the swarm.",
    },
    "caller": {
        "name": "Bird caller", "cost": 50, "max_level": 10,
        "descriptions": [
            "Low chance of a single starling flypast.",
            "Medium chance of a single starling flypast.",
            "Low chance of a small-flock flypast.",
            "Medium chance of a small-flock flypast.",
            "Low chance of a medium-flock flypast.",
            "Medium chance of a medium-flock flypast.",
            "Low chance of a large-flock flypast.",
            "Medium chance of a large-flock flypast.",
            "Low chance of a multidirectional blitz.",
            "Medium chance of a multidirectional blitz.",
        ],
        "level_names": ["Reed whistle", "Twin whistle", "Song perch", "Copper chime", "Flock bell",
                        "Wind chimes", "Echo horn", "Dawn trumpet", "Storm beacon", "Sky chorus"],
        "description": "Calls flypasts from the north. Each level also improves the chance of a lasting Robin, Lark or Bat reserve.",
    },
}

SPECIAL_DESCRIPTIONS = {
    "Running Peck": "Charge in a straight line, pecking several targets along the path.",
    "Flock Call": "Gather nearby Guinea Fowl for a coordinated sweep. Each ally can join one group activation per turn.",
    "Screech": "Stun nearby locusts, delaying movement and feeding.",
    "Scratch Storm": "Pivot through a circle to catch multiple nearby locusts.",
    "Peck Combo": "Chain pecks, with a diminishing chance of each additional attack.",
    "Wing Flurry": "Interrupt feeding locusts so they cannot bite this turn.",
    "Bill Sweep": "Clear a semicircle in front of the duck.",
    "Flying Dash": "When nothing is visible, sometimes fly toward the nearest locust group.",
    "Dive Frenzy": "Chain long-range dives, with a diminishing chance of another attack.",
    "Murmuration": "Call a single sweeping flypast of Starlings.",
    "Sentry Stance": "When no locusts are visible, triple vision; all Meerkats share the view.",
    "Mob": "Nearby Meerkats converge for an extra movement and attack. Each ally can join one group activation per turn.",
    "Dash": "Dart forward, cutting a swathe through nearby locusts.",
    "Tongue Snap": "Strike at three times normal attack range.",
    "Sun Bake": "When nothing is visible, bask for up to three turns to gain a temporary stat boost.",
}

UPGRADE_CHANNELS = {
    "speed": {"name": "Speed", "stats": ("speed", "range"), "multipliers": (1.2, 1.45, 1.75)},
    "appetite": {"name": "Appetite", "stats": ("consumption", "capacity"), "multipliers": (1.2, 1.45, 1.75)},
    "awareness": {"name": "Awareness", "stats": ("intelligence", "vision"), "multipliers": (1.2, 1.45, 1.75)},
}

# Ordinary attacks retain their role regardless of stat multipliers or rolls.
# Named specials explicitly supply their own quantities and are not capped.
SINGLE_TARGET = frozenset(("chicken", "starling", "robin", "lark"))

RESERVES = {
    "robin": {"name": "Robin", "base": "starling", "speed": 1.0, "intelligence": 1.0},
    "lark": {"name": "Lark", "base": "starling", "speed": 0.8, "intelligence": 0.75},
    "bat": {"name": "Bat", "base": "starling", "speed": 1.45, "intelligence": 1.0, "capacity": 2.0, "consumption": 3.0},
}
