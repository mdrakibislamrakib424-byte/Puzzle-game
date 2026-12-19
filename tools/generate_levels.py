#!/usr/bin/env python3
"""Generates the gentle starter levels 1-4 (levels 5-200 come from generate_lab_levels.py)

Originally: maze levels 1-80 (data/levels/world_XX/level_NNN.json).

Every board is completely filled with snake arrows. A level is solvable by
construction: snakes get a removal order and each head direction is chosen so
that everything standing in its straight path is removed earlier.

Difficulty curve (see docs/LEVEL_FORMAT.md):
  1-10   gentle: short snakes, many free snakes at the start, 4+ rounds
  11-20  harder: longer snakes, fewer free snakes, deeper chains
  21-80  very hard looking, still solvable by thinking: long snakes, few free
         snakes at the start, long chains of dependencies

Run from the project root:  python3 tools/generate_levels.py
The Python rules below mirror scripts/grid/grid_model.gd (straight path of the
head, own body never blocks) and scripts/solver/greedy_solver.gd (count_layers).
"""
import json
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIRS = {0: (0, -1), 2: (1, 0), 4: (0, 1), 6: (-1, 0)}
NEIGHBOURS = [(0, -1), (1, 0), (0, 1), (-1, 0)]


# ------------------------------------------------------------------ levels
def size_for(level_id):
    """Levels 1-4 are tiny and gentle. From level 5 boards are big and grow up to 19 x 24 (same board footprint, cells close together)
    (dense boards, thin lines, no empty-looking space)."""
    small = {1: (10, 13), 2: (11, 14), 3: (12, 15), 4: (12, 16)}
    if level_id in small:
        return small[level_id]
    t = (level_id - 5) / 75.0
    width = 14 + round(5 * t)
    return width, round(width * 1.27)


def old_meta(level_id):
    path = level_path(level_id)
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    width, height = size_for(level_id)
    return width, height, data["world"], data["difficulty"]


def level_path(level_id):
    world = (level_id - 1) // 50 + 1
    return os.path.join(ROOT, "data", "levels", "world_%02d" % world, "level_%03d.json" % level_id)


def params(level_id):
    """Levels 1-4 gentle. From level 5 every level is very hard: many short twisting snakes,
    few free snakes at the start and a long chain of 'this must leave first'."""
    if level_id <= 4:
        # v0.7.1: even the first levels are real puzzles (still with a few free snakes to start).
        return dict(mode="hard", lmin=2, lmax=5, layers=0, span=0, free_min=3, free=0.2,
                    depth_w=2.5, block_w=0.3, noise=2.0, tries=700, ratio=0.45)
    return dict(mode="hard", lmin=2, lmax=5, layers=0, span=0, free_min=2, free=0.14,
                depth_w=3.0, block_w=0.3, noise=2.0, tries=700, ratio=0.5)


# ------------------------------------------------------------------ tiling
def make_tiling(width, height, lmin, lmax, rng):
    owner = {}
    snakes = []
    cells = [(x, y) for x in range(width) for y in range(height)]
    rng.shuffle(cells)

    def free_neighbours(cell):
        out = []
        for dx, dy in NEIGHBOURS:
            n = (cell[0] + dx, cell[1] + dy)
            if 0 <= n[0] < width and 0 <= n[1] < height and n not in owner:
                out.append(n)
        return out

    for seed in cells:
        if seed in owner:
            continue
        target = rng.randint(lmin, lmax)
        path = [seed]
        owner[seed] = len(snakes)
        while len(path) < target:
            options = free_neighbours(path[-1])
            if not options:
                break
            # Prefer cells that would otherwise become dead ends, and bends.
            def score(cell):
                value = len(free_neighbours(cell)) * 1.0 + rng.random() * 1.6
                if len(path) >= 2:
                    straight = (path[-1][0] - path[-2][0], path[-1][1] - path[-2][1])
                    if (cell[0] - path[-1][0], cell[1] - path[-1][1]) != straight:
                        value -= 1.3  # twisty snakes look harder
                return value
            options.sort(key=score)
            nxt = options[0]
            owner[nxt] = len(snakes)
            path.append(nxt)
        snakes.append(path)

    # Merge single-cell snakes into a neighbouring snake end where possible.
    changed = True
    while changed:
        changed = False
        for index, path in enumerate(snakes):
            if path is None or len(path) != 1:
                continue
            cell = path[0]
            for dx, dy in NEIGHBOURS:
                n = (cell[0] + dx, cell[1] + dy)
                other = owner.get(n)
                if other is None or other == index or snakes[other] is None:
                    continue
                target = snakes[other]
                if len(target) >= lmax + 2:
                    continue
                if target[0] == n:
                    target.insert(0, cell)
                elif target[-1] == n:
                    target.append(cell)
                else:
                    continue
                owner[cell] = other
                snakes[index] = None
                changed = True
                break
    return [path for path in snakes if path is not None]


# ---------------------------------------------------------------- ordering
def build_level(width, height, cfg, rng):
    snakes = make_tiling(width, height, cfg["lmin"], cfg["lmax"], rng)
    owner = {}
    for index, path in enumerate(snakes):
        for cell in path:
            owner[cell] = index

    # Candidate heads: (snake, head_index 0|-1, dir, blockers)
    options = {}
    for index, path in enumerate(snakes):
        found = []
        ends = [(path[0], path[1] if len(path) > 1 else None, False)]
        if len(path) > 1:
            ends.append((path[-1], path[-2], True))
        for head, neck, reverse in ends:
            if neck is None:
                directions = list(DIRS.items())  # single cell: any direction
            else:
                # The arrow head always looks the way the body is going, so the
                # snake leaves exactly where its arrow points.
                step = (head[0] - neck[0], head[1] - neck[1])
                directions = [(d, v) for d, v in DIRS.items() if v == step]
            for direction, (dx, dy) in directions:
                blockers = set()
                own_in_path = False
                x, y = head[0] + dx, head[1] + dy
                while 0 <= x < width and 0 <= y < height:
                    other = owner[(x, y)]
                    if other != index:
                        blockers.add(other)
                    else:
                        own_in_path = True
                    x += dx
                    y += dy
                if own_in_path:
                    continue  # never fly through its own body
                found.append((reverse, direction, frozenset(blockers)))
        options[index] = found

    depth = {}
    chosen = {}
    remaining = set(range(len(snakes)))
    while remaining:
        candidates = []
        for index in remaining:
            for reverse, direction, blockers in options[index]:
                if all(b in depth for b in blockers):
                    d = 1 + max((depth[b] for b in blockers), default=0)
                    score = d * cfg["depth_w"] + len(blockers) * cfg["block_w"] + rng.random() * cfg["noise"]
                    candidates.append((score, index, reverse, direction, d))
        if not candidates:
            return None  # deadlock, caller retries
        if cfg["mode"] == "hard":
            # Always take the option that extends the longest chain: deep, tightly linked boards.
            pick = max(candidates, key=lambda c: c[0])
        else:
            index = rng.choice(sorted({c[1] for c in candidates}))
            mine = sorted((c for c in candidates if c[1] == index), key=lambda c: -c[0])
            pick = mine[0] if rng.random() < 0.7 else rng.choice(mine)
        _, index, reverse, direction, d = pick
        depth[index] = d
        chosen[index] = (reverse, direction)
        remaining.discard(index)

    arrows = []
    for index, path in enumerate(snakes):
        reverse, direction = chosen[index]
        cells = list(reversed(path)) if reverse else list(path)
        arrows.append({"x": cells[0][0], "y": cells[0][1], "dir": direction,
                       "body": [list(c) for c in cells[1:]]})
    return arrows


# ---------------------------------------------------------------- checking
def analyse(width, height, arrows):
    """Independent re-implementation of the game rules. Returns (layers, free_at_start, solvable)."""
    cells = {}
    for index, arrow in enumerate(arrows):
        for cell in [(arrow["x"], arrow["y"])] + [tuple(c) for c in arrow["body"]]:
            assert cell not in cells, "overlap"
            assert 0 <= cell[0] < width and 0 <= cell[1] < height
            cells[cell] = index
    alive = set(range(len(arrows)))

    def exitable(index):
        arrow = arrows[index]
        dx, dy = DIRS[arrow["dir"]]
        x, y = arrow["x"] + dx, arrow["y"] + dy
        while 0 <= x < width and 0 <= y < height:
            other = cells.get((x, y))
            if other is not None and other != index and other in alive:
                return False
            x += dx
            y += dy
        return True

    layers = 0
    free_at_start = None
    while alive:
        free = [i for i in alive if exitable(i)]
        if not free:
            return layers, free_at_start, False
        if free_at_start is None:
            free_at_start = len(free)
        for i in free:
            alive.discard(i)
        layers += 1
    return layers, free_at_start, len(cells) == width * height


def generate(level_id):
    width, height, _, _ = old_meta(level_id)
    cfg = params(level_id)
    best = None
    for attempt in range(cfg["tries"] * int(os.environ.get("TRIES_X", "1"))):
        rng = random.Random(level_id * 100003 + attempt)
        arrows = build_level(width, height, cfg, rng)
        if arrows is None or len(arrows) < 8:
            continue
        layers, free, ok = analyse(width, height, arrows)
        if not ok:
            continue
        ratio = free / len(arrows)
        want = cfg["layers"] if cfg["ratio"] == 0.0 else int(len(arrows) * cfg["ratio"])
        span = cfg["span"] if cfg["ratio"] == 0.0 else 10 ** 6
        in_band = want <= layers <= want + span
        good = in_band and ratio <= cfg["free"] and free >= cfg["free_min"]
        quality = min(layers, want) * 10 - max(0.0, ratio - cfg["free"]) * 100
        if cfg["ratio"] != 0.0:
            quality += layers  # prefer longer chains
        if free < cfg["free_min"]:
            quality -= 50
        if best is None or quality > best[0]:
            best = (quality, arrows, layers, free)
        if good:
            break
    if best is None:
        raise RuntimeError("no level for %d" % level_id)
    return best[1], best[2], best[3]


def write_level(level_id, arrows):
    width, height, world, difficulty = old_meta(level_id)
    lines = []
    for arrow in arrows:
        if arrow["body"]:
            body = ",".join("[%d,%d]" % tuple(c) for c in arrow["body"])
            lines.append('    {"x":%d,"y":%d,"dir":%d,"body":[%s]}' % (arrow["x"], arrow["y"], arrow["dir"], body))
        else:
            lines.append("    [%d,%d,%d]" % (arrow["x"], arrow["y"], arrow["dir"]))
    text = (
        "{\n"
        '  "id": %d,\n  "world": %d,\n  "name": "Maze %d",\n  "difficulty": "%s",\n'
        '  "width": %d,\n  "height": %d,\n  "lives": 3,\n  "par_moves": %d,\n'
        '  "objective": "clear_all",\n  "arrows": [\n%s\n  ]\n}\n'
    ) % (level_id, world, level_id, difficulty, width, height, len(arrows), ",\n".join(lines))
    with open(level_path(level_id), "w", encoding="utf-8") as handle:
        handle.write(text)


def main():
    report = []
    only = [int(a) for a in sys.argv[1:]]
    for level_id in range(1, 5):
        if only and level_id not in only:
            continue
        arrows, layers, free = generate(level_id)
        write_level(level_id, arrows)
        report.append((level_id, len(arrows), layers, free))
        print("level %2d: snakes=%2d layers=%2d free_at_start=%2d" % report[-1])
    return 0


if __name__ == "__main__":
    sys.exit(main())
