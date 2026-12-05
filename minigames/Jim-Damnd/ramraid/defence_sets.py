"""The six regional defensive kits. IDs also identify editable voxel models and stamps."""
from typing import NamedTuple


class DefenceSet(NamedTuple):
    melee: str
    ranged: str
    trap: str
    platform: str
    screen: str


SETS = {
    "crown": DefenceSet("sheaf_swordsman", "tithe_arbalist", "harrow_spikes", "hayloft_rostrum", "sheaf_mantlet"),
    "harebell": DefenceSet("ford_spearman", "pitchreed_archer", "reedbed_spikes", "quayside_rostrum", "osier_mantlet"),
    "briar": DefenceSet("antler_pikeman", "grove_arbalist", "thorn_spikes", "coppice_rostrum", "hurdle_mantlet"),
    "iron": DefenceSet("iron_swordsman", "riveter_arbalist", "iron_saw_carousel", "foundry_rostrum", "boiler_mantlet"),
    "ember": DefenceSet("kiln_pikeman", "cinder_firearcher", "cinder_blade_wheel", "kiln_rostrum", "glazed_mantlet"),
    "blackthorn": DefenceSet("sable_spearman", "vesper_firearcher", "rose_blade_wheel", "belfry_rostrum", "vesper_mantlet"),
}
