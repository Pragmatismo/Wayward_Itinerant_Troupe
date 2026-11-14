"""Ground routes around the central half of each standing plant.

Distances use plant spacings. Airborne creatures bypass this navigator; ground
routes carry their actual waypoints into the replay, rather than interpolating
a straight line through an obstacle.
"""
from __future__ import annotations

import heapq
import math

PADDING = .5  # Roughly one outer leaf, on either side of the planted plot.
CORE_RADIUS = .25
FLYING = frozenset(("starling", "robin", "lark", "bat"))


def segment_distance(point, start, end):
    dx, dy = end[0] - start[0], end[1] - start[1]
    length2 = dx * dx + dy * dy
    t = max(0., min(1., ((point[0] - start[0]) * dx + (point[1] - start[1]) * dy) / max(length2, 1e-12)))
    return math.hypot(point[0] - start[0] - t * dx, point[1] - start[1] - t * dy)


class GroundNavigator:
    STEP = .25
    CLEARANCE = CORE_RADIUS + .008

    def __init__(self, rows, cols):
        self.rows, self.cols = rows, cols
        self.standing = frozenset(range(rows * cols))
        self.version = 0
        self._clear = {}

    def update(self, plants):
        standing = frozenset(p.id for p in plants if p.stalk)
        if standing != self.standing:
            self.standing = standing
            self.version += 1
            self._clear.clear()

    def nearby_cores(self, start, end):
        for r in range(max(0, math.floor(min(start[1], end[1]) - .8)),
                       min(self.rows, math.ceil(max(start[1], end[1]) + .8))):
            for c in range(max(0, math.floor(min(start[0], end[0]) - .8)),
                           min(self.cols, math.ceil(max(start[0], end[0]) + .8))):
                if r * self.cols + c in self.standing:
                    yield c + .5, r + .5

    def clear(self, start, end):
        return all(segment_distance(core, start, end) >= self.CLEARANCE - 1e-8
                   for core in self.nearby_cores(start, end))

    def project(self, point, approach):
        """Stop at a core's edge when the prey is feeding inside the core."""
        x, y = point
        c, r = math.floor(x), math.floor(y)
        if 0 <= c < self.cols and 0 <= r < self.rows and r * self.cols + c in self.standing:
            cx, cy = c + .5, r + .5
            if math.hypot(x - cx, y - cy) < self.CLEARANCE:
                dx, dy = approach[0] - cx, approach[1] - cy
                length = math.hypot(dx, dy)
                if length < 1e-8:
                    dx, dy, length = -1., 0., 1.
                return cx + dx / length * self.CLEARANCE, cy + dy / length * self.CLEARANCE
        return point

    def _position(self, node):
        return node[0] * self.STEP, node[1] * self.STEP

    def _node_clear(self, node):
        if node not in self._clear:
            x, y = self._position(node)
            self._clear[node] = (-1.5 <= x <= self.cols + PADDING and 0 <= y <= self.rows
                                 and self.clear((x, y), (x, y)))
        return self._clear[node]

    def _connector(self, point):
        ix, iy = round(point[0] / self.STEP), round(point[1] / self.STEP)
        candidates = [(ix + dx, iy + dy) for dx in range(-2, 3) for dy in range(-2, 3)]
        candidates.sort(key=lambda node: math.dist(point, self._position(node)))
        return next((node for node in candidates if self._node_clear(node)
                     and self.clear(point, self._position(node))), None)

    def route(self, start, target):
        target = self.project(target, start)
        if self.clear(start, target):
            return [target]
        first, goal = self._connector(start), self._connector(target)
        if first is None or goal is None:
            return []
        frontier = [(math.dist(first, goal), 0., first)]
        cost, parent = {first: 0.}, {}
        while frontier:
            _, distance, node = heapq.heappop(frontier)
            if distance > cost[node] + 1e-8:
                continue
            if node == goal:
                nodes = [goal]
                while nodes[-1] != first:
                    nodes.append(parent[nodes[-1]])
                points = [self._position(n) for n in reversed(nodes)] + [target]
                # String-pulling retains every obstacle while reducing turns.
                result, origin = [], start
                while points:
                    index = len(points) - 1
                    while index and not self.clear(origin, points[index]):
                        index -= 1
                    origin = points[index]
                    result.append(origin)
                    points = points[index + 1:]
                return result
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                neighbor = node[0] + dx, node[1] + dy
                if not self._node_clear(neighbor) or not self.clear(self._position(node), self._position(neighbor)):
                    continue
                new_cost = distance + math.hypot(dx, dy)
                if new_cost + 1e-8 < cost.get(neighbor, float("inf")):
                    cost[neighbor], parent[neighbor] = new_cost, node
                    heapq.heappush(frontier, (new_cost + math.dist(neighbor, goal), new_cost, neighbor))
        return []
