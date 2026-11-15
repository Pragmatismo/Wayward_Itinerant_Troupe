"""Clipped pixel polygons shared by field previews and saved replay images.

The engine's hit predicates live in simulation.py. These polygons describe the
same forward sectors and their unions along straight movement segments.
"""
from __future__ import annotations

import math


def sector_points(origin, radius, angle, facing, viewport):
    """Apex plus circular arc, safely bounded outside the visible rectangle."""
    cx, cy = origin
    width, height = viewport
    furthest = max(math.hypot(cx-x, cy-y) for x in (0, width) for y in (0, height))
    radius = min(max(0., radius), furthest+3)
    direction = math.atan2(facing[1], facing[0])
    angle = max(1., min(360., angle))
    aperture = math.radians(angle)
    steps = max(2, math.ceil(angle))
    return [(cx, cy), *[(cx+radius*math.cos(direction-aperture/2+aperture*i/steps),
                        cy+radius*math.sin(direction-aperture/2+aperture*i/steps))
                       for i in range(steps+1)]]


def convex_hull(points):
    points = sorted(set(points))
    if len(points) < 3:
        return points
    def cross(a, b, c):
        return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    lower, upper = [], []
    for sequence, target in ((points, lower), (reversed(points), upper)):
        for point in sequence:
            while len(target) >= 2 and cross(target[-2], target[-1], point) <= 0:
                target.pop()
            target.append(point)
    return lower[:-1]+upper[:-1]


def swept_cone_polygons(path, radius, angle, viewport, facing=(1, 0)):
    """A convex sector extruded along each segment, with local forward facing."""
    if not path:
        return []
    if len(path) == 1:
        return [sector_points(path[0], radius, angle, facing, viewport)]
    polygons = []
    for a, b in zip(path, path[1:]):
        direction = b[0]-a[0], b[1]-a[1]
        if math.hypot(*direction) < 1e-9:
            direction = facing
        polygons.append(convex_hull(sector_points(a, radius, angle, direction, viewport)+
                                    sector_points(b, radius, angle, direction, viewport)))
    return polygons


def revealed_path(path, fraction):
    """Reveal a prefix without cutting across the actual route's corners."""
    if not path:
        return []
    budget = max(0., min(1., fraction))*sum(math.dist(a,b) for a,b in zip(path, path[1:]))
    result = [path[0]]
    for a, b in zip(path, path[1:]):
        length = math.dist(a, b)
        if length > budget:
            if budget:
                result.append(tuple(x+(y-x)*budget/length for x,y in zip(a,b)))
            break
        result.append(b)
        budget -= length
    return result
