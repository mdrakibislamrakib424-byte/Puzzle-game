#!/usr/bin/env python3
"""Generates the Mechanic Lab levels 81-110.

Every board is completely filled with snake arrows (same style as levels 1-80)
and each level adds one more rule on top: diagonal, rotating, double, curved,
locked, hidden, frozen, explosive, gem, ordered colours, two floors, odd
shapes, moving arrows and a growing board. Later levels mix them.

Each candidate is verified with tools/model.py (a port of the game rules and
solvers), so a level is only written when the game can really clear it.

Run from the project root:  python3 tools/generate_lab_levels.py
"""
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as M  # noqa: E402
import generate_levels as GL  # noqa: E402  (board sizes)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORTHO = [0, 2, 4, 6]
DIAG = [1, 3, 5, 7]
NEIGH = [(0, -1), (1, 0), (0, 1), (-1, 0)]

# id: (name, width, height, features)
# features: lmin,lmax (snake length), depth (wanted longest chain), and counts:
# diag rot dbl crv exp gem (single-cell arrows), lock hid frz (flags),
# colors (ordered bands), floor (top-layer snakes), holes walls (odd shapes)
LEVELS = {
    81: ("Long Road", 9, 12, dict(lmin=2, lmax=6, depth=16)),
    82: ("Diagonal Intro", 9, 12, dict(lmin=2, lmax=5, depth=20, diag=7)),
    83: ("Spin Up", 9, 13, dict(lmin=2, lmax=5, depth=21, rot=7)),
    84: ("Both Ways", 10, 13, dict(lmin=2, lmax=5, depth=22, dbl=7)),
    85: ("Bend It", 10, 14, dict(lmin=2, lmax=5, depth=22, crv=7)),
    86: ("Padlock", 10, 14, dict(lmin=2, lmax=5, depth=23, lock=7)),
    87: ("Mystery", 10, 15, dict(lmin=2, lmax=5, depth=23, hid=9)),
    88: ("Frozen Over", 11, 14, dict(lmin=2, lmax=5, depth=24, frz=7)),
    89: ("Boom", 11, 15, dict(lmin=2, lmax=5, depth=24, exp=6)),
    90: ("Gem Hunt", 11, 16, dict(lmin=2, lmax=5, depth=25, gem=6, exp=2)),
    91: ("Rainbow Order", 11, 16, dict(lmin=2, lmax=5, depth=25, colors=5)),
    92: ("Two Floors", 12, 15, dict(lmin=2, lmax=5, depth=25, floor=6)),
    93: ("Odd Shape", 12, 16, dict(lmin=2, lmax=5, depth=24, holes=14, walls=6)),
    94: ("Patrol", 0, 0, dict(kind="moving")),
    95: ("Growing Board", 0, 0, dict(kind="expansion")),
    96: ("Spin and Lock", 12, 17, dict(lmin=2, lmax=5, depth=27, rot=6, lock=6)),
    97: ("Hidden Frost", 12, 17, dict(lmin=2, lmax=5, depth=27, hid=8, frz=6)),
    98: ("Twist and Turn", 13, 16, dict(lmin=2, lmax=5, depth=27, crv=6, dbl=4)),
    99: ("Chain Reaction", 13, 17, dict(lmin=2, lmax=5, depth=28, exp=10, gem=3)),
    100: ("Century", 13, 18, dict(lmin=2, lmax=5, depth=28, rot=3, dbl=3, crv=3, exp=3, lock=3, hid=3, frz=3)),
    101: ("Rainbow Spin", 13, 18, dict(lmin=2, lmax=5, depth=28, colors=6, rot=5)),
    102: ("Odd Frost", 13, 19, dict(lmin=2, lmax=5, depth=28, holes=16, walls=6, frz=6, crv=3)),
    103: ("Two Floors II", 14, 17, dict(lmin=2, lmax=5, depth=29, floor=8, hid=6)),
    104: ("Locksmith", 14, 18, dict(lmin=2, lmax=5, depth=30, lock=10, hid=4)),
    105: ("Gem Rush", 14, 19, dict(lmin=2, lmax=5, depth=30, gem=8, exp=5)),
    106: ("Dizzy", 14, 19, dict(lmin=2, lmax=5, depth=30, rot=8, dbl=4, crv=4)),
    107: ("Deep Freeze", 14, 20, dict(lmin=2, lmax=5, depth=31, frz=12, lock=4)),
    108: ("Mixed Bag", 15, 19, dict(lmin=2, lmax=5, depth=31, rot=4, dbl=3, crv=3, exp=3, gem=2, lock=4, hid=4, frz=4)),
    109: ("Master Test", 15, 20, dict(lmin=2, lmax=5, depth=32, rot=4, dbl=3, crv=4, exp=3, gem=2, lock=5, hid=5, frz=5,
                                     holes=10, walls=4)),
    110: ("Grand Finale", 15, 20, dict(lmin=2, lmax=5, depth=33, rot=4, dbl=3, crv=4, exp=3, gem=3, lock=4, hid=4,
                                      frz=4, floor=5, holes=8, walls=3, diag=3)),
}


POOL = ["diag", "rot", "dbl", "crv", "exp", "gem", "lock", "hid", "frz", "colors", "floor", "shape"]
NAMES = ["Knot", "Maze", "Twist", "Weave", "Tangle", "Puzzle", "Riddle", "Labyrinth", "Gauntlet", "Trial"]


def extra_level(level_id):
    """Levels 111-200: full boards at 11x15 .. 15x20 mixing 3-7 mechanics, growing in count."""
    r = random.Random(level_id * 31337)
    t = (level_id - 111) / 89.0
    width = 11 + round(4 * t)
    height = 15 + round(5 * t)
    amount = 3 + int(3 * t) + (1 if r.random() < 0.5 else 0)
    chosen = r.sample(POOL, amount)
    feat = dict(lmin=2, lmax=5, depth=22 + round(14 * t))
    for key in chosen:
        if key == "colors":
            feat["colors"] = r.randint(4, 7)
        elif key == "floor":
            feat["floor"] = r.randint(4, 8)
        elif key == "shape":
            feat["holes"] = r.randint(8, 18)
            feat["walls"] = r.randint(2, 6)
        else:
            feat[key] = r.randint(3, 5 + int(6 * t))
    name = "%s %d" % (NAMES[(level_id - 111) % len(NAMES)], level_id - 110)
    return name, width, height, feat


for _id in range(111, 201):
    LEVELS[_id] = extra_level(_id)


def _densify():
    """v0.7.1: levels 81-200 use 19-21 columns (same board footprint, cells close together), more of every rule."""
    for level_id, entry in list(LEVELS.items()):
        if level_id < 81 or entry[3].get("kind"):
            continue
        name, _width, _height, feat = entry
        feat = dict(feat)
        for key in ("diag", "rot", "dbl", "crv", "exp", "gem", "lock", "hid", "frz", "floor", "holes", "walls"):
            if key in feat:
                feat[key] = int(round(feat[key] * 2.0))
        feat["depth"] = int(round(feat["depth"] * 1.5))
        new_width = 19 + int(round(2 * (level_id - 81) / 119.0))
        LEVELS[level_id] = (name, new_width, int(round(new_width * 1.27)), feat)


_densify()


def long_snake_limit(level_id):
    """Longest allowed snake: 10 cells early on, up to 38 in the last levels."""
    return 10 + round(28 * min(1.0, max(0.0, (level_id - 5) / 195.0)))


for _id in range(5, 81):
    _w, _h = GL.size_for(_id)
    LEVELS[_id] = ("Maze %d" % _id, _w, _h, dict(ratio=0.5))
for _id, _entry in LEVELS.items():
    _feat = _entry[3]
    if _feat.get("kind"):
        continue
    _feat["lmin"] = 2
    _feat["lmid"] = 5
    _feat["lmax"] = 40 if _id == 81 else long_snake_limit(_id)
    _feat["plong"] = 0.85 if _id == 81 else 0.7
    # v0.7.1 hardening: long chains, very few free snakes, more bends and turns.
    _feat["ratio"] = 0.7
    _feat["depth_w"] = 6.0
    _feat["noise"] = 1.0
    _feat["straight"] = -0.5
    _feat["free_max"] = 4
    _feat["lmax"] += 4


def level_path(level_id):
    world = (level_id - 1) // 50 + 1
    return os.path.join(ROOT, "data", "levels", "world_%02d" % world, "level_%03d.json" % level_id)


# ------------------------------------------------------------------ tiling
def tile(width, height, blocked, lmin, lmax, rng, lmid=None, plong=0.0, bend=1.3):
    owner = {}
    snakes = []
    cells = [(x, y) for x in range(width) for y in range(height) if (x, y) not in blocked]
    rng.shuffle(cells)

    def free_nb(cell):
        out = []
        for dx, dy in NEIGH:
            n = (cell[0] + dx, cell[1] + dy)
            if 0 <= n[0] < width and 0 <= n[1] < height and n not in owner and n not in blocked:
                out.append(n)
        return out

    for seed in cells:
        if seed in owner:
            continue
        if lmid and rng.random() < plong:
            target = rng.randint(lmid + 1, lmax)
        else:
            target = rng.randint(lmin, lmid or lmax)
        path = [seed]
        owner[seed] = len(snakes)
        while len(path) < target:
            options = free_nb(path[-1])
            if not options:
                break

            def score(cell):
                value = len(free_nb(cell)) + rng.random() * 1.6
                if len(path) >= 2:
                    straight = (path[-1][0] - path[-2][0], path[-1][1] - path[-2][1])
                    if (cell[0] - path[-1][0], cell[1] - path[-1][1]) != straight:
                        value -= bend
                return value
            options.sort(key=score)
            owner[options[0]] = len(snakes)
            path.append(options[0])
        snakes.append(path)

    changed = True
    while changed:
        changed = False
        for index, path in enumerate(snakes):
            if path is None or len(path) != 1:
                continue
            cell = path[0]
            for dx, dy in NEIGH:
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
    return [p for p in snakes if p is not None]


# ---------------------------------------------------------------- ordering
def ray_cells(width, height, head, direction):
    dx, dy = M.VECTORS[direction]
    x, y = head[0] + dx, head[1] + dy
    while 0 <= x < width and 0 <= y < height:
        yield (x, y)
        x += dx
        y += dy


def order_units(width, height, units, walls, cfg, rng):
    """units: list of dicts {path, dirs (allowed dirs for single cells)}.
    Returns chosen options and depths, or None on deadlock."""
    owner = {}
    for index, unit in enumerate(units):
        for cell in unit["path"]:
            owner[cell] = index
    options = {}
    for index, unit in enumerate(units):
        path = unit["path"]
        found = []
        if len(path) == 1:
            ends = [(path[0], None, False, unit["dirs"])]
        else:
            ends = []
            for head, neck, rev in ((path[0], path[1], False), (path[-1], path[-2], True)):
                step = (head[0] - neck[0], head[1] - neck[1])
                ends.append((head, neck, rev, [d for d in ORTHO if M.VECTORS[d] == step]))
        for head, neck, rev, dirs in ends:
            for direction in dirs:
                blockers = set()
                bad = False
                for cell in ray_cells(width, height, head, direction):
                    if cell in walls:
                        bad = True
                        break
                    other = owner.get(cell)
                    if other is None:
                        continue
                    if other == index:
                        bad = True  # never fly through its own body
                        break
                    blockers.add(other)
                if not bad:
                    found.append((rev, direction, frozenset(blockers)))
        options[index] = found
    depth = {}
    chosen = {}
    remaining = set(range(len(units)))
    while remaining:
        best = None
        for index in remaining:
            for rev, direction, blockers in options[index]:
                if all(b in depth for b in blockers):
                    d = 1 + max((depth[b] for b in blockers), default=0)
                    score = d * 3.0 + len(blockers) * 0.3 + rng.random() * cfg.get("noise", 2.0)
                    if best is None or score > best[0]:
                        best = (score, index, rev, direction, d)
        if best is None:
            return ("stuck", sorted(remaining))
        _, index, rev, direction, d = best
        depth[index] = d
        chosen[index] = (rev, direction)
        remaining.discard(index)
    return chosen, depth, owner



# ----------------------------------------------------- outside-in construction
def construct(width, height, holes, walls, reserved, feat, rng):
    """Builds a full board snake by snake in REMOVAL order, from the outside in.

    A snake may be placed when every cell in front of its head (up to the edge) is
    already filled, so it can only be blocked by snakes that leave before it.
    That makes long snakes, long chains and a guaranteed solution possible together.
    Returns (units, kind_of, chosen, depth, owner) or None.
    """
    filled = set(holes)  # void cells never block
    todo = {(x, y) for x in range(width) for y in range(height)} - set(holes) - set(walls)
    cell_unit = {}
    units, kind_of, depth_of = [], [], []
    plong = feat.get("plong", 0.0)
    lmin, lmid, lmax = feat["lmin"], feat.get("lmid") or feat["lmax"], feat["lmax"]
    dw = feat.get("depth_w", 3.0)
    noise = feat.get("noise", 2.0)
    straight_bonus = feat.get("straight", 0.9)

    def ray_state(cell, direction):
        """(ok, blocker unit set) for a head at cell looking along direction."""
        blockers = set()
        dx, dy = M.VECTORS[direction]
        x, y = cell[0] + dx, cell[1] + dy
        while 0 <= x < width and 0 <= y < height:
            c = (x, y)
            if c in walls:
                return False, None
            if c not in filled:
                return False, None
            if c in cell_unit:
                blockers.add(cell_unit[c])
            x += dx
            y += dy
        return True, blockers

    def free_nb(cell, taken):
        count = 0
        for dx, dy in NEIGH:
            n = (cell[0] + dx, cell[1] + dy)
            if n in todo and n not in taken and n not in reserved:
                count += 1
        return count

    while todo:
        best = None
        for cell in todo:
            single_only = cell in reserved
            dirs = [reserved[cell][1]] if False else None
            if single_only:
                dirs = DIAG if reserved[cell] == "diag" else ORTHO
            else:
                dirs = ORTHO
            for direction in dirs:
                ok, blockers = ray_state(cell, direction)
                if not ok:
                    continue
                d = 1 + max((depth_of[b] for b in blockers), default=0)
                neck = (cell[0] - M.VECTORS[direction][0], cell[1] - M.VECTORS[direction][1])
                has_neck = (not single_only and neck in todo and neck not in reserved)
                score = d * dw + len(blockers) * 0.3 + rng.random() * noise
                if has_neck:
                    score += 4.0
                elif not single_only:
                    score -= 10.0
                if best is None or score > best[0]:
                    best = (score, cell, direction, has_neck, d, single_only)
        if best is None:
            return None
        _, head, direction, has_neck, d, single_only = best
        path = [head]
        if has_neck:
            if rng.random() < plong and lmid < lmax:
                target = rng.randint(lmid + 1, lmax)
            else:
                target = rng.randint(lmin, lmid)
            taken = {head}
            neck = (head[0] - M.VECTORS[direction][0], head[1] - M.VECTORS[direction][1])
            path.append(neck)
            taken.add(neck)
            while len(path) < target:
                last = path[-1]
                options = []
                for dx, dy in NEIGH:
                    n = (last[0] + dx, last[1] + dy)
                    if n in todo and n not in taken and n not in reserved:
                        options.append(n)
                if not options:
                    break
                prev = path[-2]
                heading = (last[0] - prev[0], last[1] - prev[1])

                def walk_score(n):
                    value = free_nb(n, taken) + rng.random() * 1.2
                    if (n[0] - last[0], n[1] - last[1]) == heading:
                        value -= straight_bonus
                    return value
                options.sort(key=walk_score)
                path.append(options[0])
                taken.add(options[0])
        index = len(units)
        units.append({"path": path, "dirs": ORTHO})
        kind_of.append(reserved.get(head, "normal") if single_only else "normal")
        depth_of.append(d)
        for c in path:
            cell_unit[c] = index
            filled.add(c)
            todo.discard(c)
        units[index]["dir"] = direction
    chosen = {i: (False, units[i]["dir"]) for i in range(len(units))}
    depth = {i: depth_of[i] for i in range(len(units))}
    return units, kind_of, chosen, depth, cell_unit


# ------------------------------------------------------------- level build
def curved_free_options(width, height, head, direction, owner, walls, index, depth):
    """Bend/turn pairs whose bent route is only blocked by units that leave earlier."""
    found = []
    for bend in (1, 2, 3, 4):
        for turn in (1, -1):
            path = []
            step = M.VECTORS[direction]
            cur = head
            ok = True
            for _ in range(bend):
                cur = (cur[0] + step[0], cur[1] + step[1])
                if not (0 <= cur[0] < width and 0 <= cur[1] < height):
                    ok = False
                    break
                path.append(cur)
            if not ok or not path:
                continue
            ts = M.VECTORS[(direction + 2 * turn) % 8]
            cur = path[-1]
            while True:
                cur = (cur[0] + ts[0], cur[1] + ts[1])
                if not (0 <= cur[0] < width and 0 <= cur[1] < height):
                    break
                path.append(cur)
            good = True
            for cell in path:
                if cell in walls:
                    good = False
                    break
                other = owner.get(cell)
                if other is not None and (other == index or depth[other] >= depth[index]):
                    good = False
                    break
            if good:
                found.append((bend, turn))
    return found


def build_candidate(level_id, name, width, height, feat, rng):
    holes = set()
    walls = set()
    cells_all = [(x, y) for x in range(width) for y in range(height)]
    for _ in range(feat.get("holes", 0)):
        holes.add(rng.choice(cells_all))
    rim = [c for c in cells_all if c[0] in (0, width - 1) or c[1] in (0, height - 1)]
    for _ in range(feat.get("walls", 0)):
        cell = rng.choice(rim)  # walls on the rim keep most paths open
        if cell not in holes:
            walls.add(cell)
    blocked = holes | walls
    playable = [c for c in cells_all if c not in blocked]

    # Reserve single-cell arrows for the special kinds.
    kinds = []
    for key, kind in (("diag", "diag"), ("rot", "rotating"), ("dbl", "double"), ("crv", "curved"),
                      ("exp", "explosive"), ("gem", "special")):
        kinds += [kind] * feat.get(key, 0)
    pool = list(playable)
    rng.shuffle(pool)
    reserved = {cell: kind for cell, kind in zip(pool, kinds)}

    built = construct(width, height, holes, walls, reserved, feat, rng)
    if built is None:
        return None
    units, kind_of, chosen, depth, owner = built
    if len(units) < 8:
        return None
    if max(depth.values()) < min(feat.get("depth", 10 ** 6), int(len(units) * feat.get("ratio", 0.5))):
        return None
    if sum(1 for d in depth.values() if d == 1) < feat.get("free_min", 2):
        return None
    if sum(1 for d in depth.values() if d == 1) > feat.get("free_max", 10 ** 6):
        return None

    specs = []
    for index, unit in enumerate(units):
        rev, direction = chosen[index]
        cells = list(reversed(unit["path"])) if rev else list(unit["path"])
        spec = {"x": cells[0][0], "y": cells[0][1], "dir": direction}
        kind = kind_of[index]
        if kind in ("rotating", "double", "explosive", "special"):
            spec["type"] = kind
        elif kind == "curved":
            opts = curved_free_options(width, height, cells[0], direction, owner, walls, index, depth)
            if not opts:
                return None
            bend, turn = rng.choice(opts)
            spec.update({"type": "curved", "bend": bend, "turn": turn})
        if len(cells) > 1:
            spec["body"] = [list(c) for c in cells[1:]]
        specs.append(spec)

    level = {
        "id": level_id, "world": (level_id - 1) // 50 + 1, "name": name, "difficulty": "expert",
        "width": width, "height": height, "lives": 3, "par_moves": len(specs),
        "objective": "clear_all", "arrows": specs,
    }
    if holes:
        level["holes"] = sorted([list(c) for c in holes])
    if walls:
        level["walls"] = sorted([list(c) for c in walls])

    # Top floor: short snakes on the border that point outwards (always free).
    if feat.get("floor", 0):
        if not add_floor(level, feat["floor"], rng, blocked):
            return None

    solved = lambda: M.is_solvable(M.Model().load(level))[0]  # noqa: E731
    if not solved():
        return None

    # Ordered colours: bands follow the removal chain, so the board stays solvable.
    if feat.get("colors", 0):
        top = max(depth.values())
        level["ordered_colors"] = True
        for index in range(len(units)):
            spec = specs[index]
            spec["color"] = min((depth[index] - 1) * feat["colors"] // top, feat["colors"] - 1)
        if not solved():
            return None

    # Flags that must keep the board solvable: apply one by one and verify.
    plan = [("lock", feat.get("lock", 0)), ("hid", feat.get("hid", 0)), ("frz", feat.get("frz", 0))]
    base_n = len(units)
    for flag, count in plan:
        applied = 0
        tries = 0
        while applied < count and tries < count * 40:
            tries += 1
            index = rng.randrange(base_n)
            spec = specs[index]
            if flag in ("lock", "hid", "frz") and any(k in spec for k in ("lock", "hidden", "frozen")):
                continue
            if "layer" in spec:
                continue
            if flag == "lock":
                earlier = sum(1 for i in range(base_n) if depth[i] < depth[index])
                if earlier < 3:
                    continue
                spec["lock"] = rng.randint(max(2, earlier // 2), earlier)
            elif flag == "hid":
                spec["hidden"] = True
            else:
                if not any(depth[o] < depth[index] and touches(units[o]["path"], units[index]["path"])
                           for o in range(len(units)) if o != index):
                    continue
                spec["frozen"] = True
            if solved():
                applied += 1
            else:
                for key in ("lock", "hidden", "frozen"):
                    spec.pop(key, None)
        if applied < count:
            return None
    return level


def touches(first, second):
    return any(abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1 for a in first for b in second)


def add_floor(level, count, rng, blocked):
    width, height = level["width"], level["height"]
    used = set()
    added = 0
    for _ in range(count * 40):
        if added >= count:
            break
        side = rng.randrange(4)
        if side == 0:
            head, direction = (rng.randrange(width), 0), 0
        elif side == 1:
            head, direction = (width - 1, rng.randrange(height)), 2
        elif side == 2:
            head, direction = (rng.randrange(width), height - 1), 4
        else:
            head, direction = (0, rng.randrange(height)), 6
        back = M.VECTORS[(direction + 4) % 8]
        cells = [head]
        length = rng.randint(3, 5)
        while len(cells) < length:
            last = cells[-1]
            options = []
            for dx, dy in NEIGH:
                cell = (last[0] + dx, last[1] + dy)
                if cell in cells or not (0 <= cell[0] < width and 0 <= cell[1] < height):
                    continue
                options.append(cell)
            if len(cells) == 1:
                options = [(head[0] + back[0], head[1] + back[1])]
            options = [c for c in options if 0 <= c[0] < width and 0 <= c[1] < height]
            if not options:
                break
            cells.append(rng.choice(options))
        if len(cells) < 3 or any(c in used or c in blocked for c in cells):
            continue
        used.update(cells)
        level["arrows"].append({"x": head[0], "y": head[1], "dir": direction, "layer": 1,
                                "body": [list(c) for c in cells[1:]]})
        added += 1
    level["par_moves"] = len(level["arrows"])
    return added == count


# --------------------------------------------------------- special levels
def make_patrol(level_id, name, _rng):
    """Roomy board: three patrolling arrows move through a few empty cells. Exact solver verified."""
    width, height = 8, 9
    cells_all = [(x, y) for x in range(width) for y in range(height)]
    for attempt in range(6000):
        r = random.Random(level_id * 7919 + attempt)
        pool = list(cells_all)
        r.shuffle(pool)
        movers = pool[:3]
        empty = set(pool[3:7])
        snakes = tile(width, height, set(movers) | empty, 3, 6, r)
        units = [{"path": p, "dirs": ORTHO} for p in snakes] + [{"path": [c], "dirs": ORTHO} for c in movers]
        res = order_units(width, height, units, set(), dict(noise=2.0), r)
        if res is None or res[0] == "stuck":
            continue
        chosen, depth, _ = res
        specs = []
        for i, unit in enumerate(units):
            rev, d = chosen[i]
            cells = list(reversed(unit["path"])) if rev else list(unit["path"])
            spec = {"x": cells[0][0], "y": cells[0][1], "dir": d}
            if i >= len(snakes):
                patrol = [q for q in ORTHO if (cells[0][0] + M.VECTORS[q][0], cells[0][1] + M.VECTORS[q][1]) in empty]
                spec.update({"type": "moving", "patrol": r.choice(patrol or ORTHO)})
            elif len(cells) > 1:
                spec["body"] = [list(c) for c in cells[1:]]
            specs.append(spec)
        level = {"id": level_id, "world": (level_id - 1) // 50 + 1, "name": name, "difficulty": "expert",
                 "width": width, "height": height, "lives": 3, "par_moves": len(specs),
                 "objective": "clear_all", "arrows": specs}
        try:
            model = M.Model().load(level)
        except ValueError:
            continue
        ok, nodes = M.exact_solve(model, 4000)
        if ok and 0 < nodes <= 1200 and len(specs) >= 17:
            return level
    raise RuntimeError("patrol level failed")


def make_growing(level_id, name):
    """Base board that grows after some arrows are gone; verified with the exact solver."""
    base_w, base_h, new_w, new_h = 7, 8, 10, 11
    for attempt in range(6000):
        r = random.Random(level_id * 104729 + attempt)
        snakes = tile(base_w, base_h, set(), 3, 6, r)
        units = [{"path": p, "dirs": ORTHO} for p in snakes]
        res = order_units(base_w, base_h, units, set(), dict(noise=2.0), r)
        if res is None or res[0] == "stuck":
            continue
        chosen, _, _ = res
        base = []
        for i, unit in enumerate(units):
            rev, d = chosen[i]
            cells = list(reversed(unit["path"])) if rev else list(unit["path"])
            spec = {"x": cells[0][0], "y": cells[0][1], "dir": d}
            if len(cells) > 1:
                spec["body"] = [list(c) for c in cells[1:]]
            base.append(spec)
        blocked = {(x, y) for x in range(base_w) for y in range(base_h)}
        extra_snakes = tile(new_w, new_h, blocked, 3, 6, r)
        extra_units = [{"path": p, "dirs": ORTHO} for p in extra_snakes]
        if len(extra_units) < 5:
            continue
        # New snakes may point anywhere inside the grown board.
        added = []
        for unit in extra_units:
            path = unit["path"]
            rev = r.random() < 0.5 and len(path) > 1
            cells = list(reversed(path)) if rev else list(path)
            if len(cells) > 1:
                step = (cells[0][0] - cells[1][0], cells[0][1] - cells[1][1])
                direction = [d for d in ORTHO if M.VECTORS[d] == step][0]
            else:
                direction = r.choice(ORTHO)
            spec = {"x": cells[0][0], "y": cells[0][1], "dir": direction}
            if len(cells) > 1:
                spec["body"] = [list(c) for c in cells[1:]]
            added.append(spec)
        after = r.randint(len(base) // 3, len(base) // 2 + 1)
        level = {"id": level_id, "world": (level_id - 1) // 50 + 1, "name": name, "difficulty": "expert",
                 "width": base_w, "height": base_h, "lives": 3, "par_moves": len(base) + len(added),
                 "objective": "clear_all", "arrows": base,
                 "expansions": [{"after": after, "width": new_w, "height": new_h, "arrows": added}]}
        try:
            model = M.Model().load(level)
        except ValueError:
            continue
        ok, nodes = M.exact_solve(model, 4000)
        if ok and 0 < nodes <= 1200 and len(base) + len(added) >= 26:
            return level
    raise RuntimeError("growing level failed")


# ------------------------------------------------------------------ output
def fmt_arrow(spec):
    return json.dumps(spec, separators=(",", ":"))


def write_level(level):
    keys = ["id", "world", "name", "difficulty", "width", "height", "lives", "par_moves", "objective"]
    lines = []
    for key in keys:
        lines.append("  %s: %s" % (json.dumps(key), json.dumps(level[key])))
    for key in ("ordered_colors", "holes", "walls"):
        if key in level:
            lines.append("  %s: %s" % (json.dumps(key), json.dumps(level[key], separators=(",", ":"))))
    if "expansions" in level:
        info = level["expansions"][0]
        inner = ",\n".join("      " + fmt_arrow(a) for a in info["arrows"])
        lines.append('  "expansions": [{"after": %d, "width": %d, "height": %d, "arrows": [\n%s\n  ]}]' % (
            info["after"], info["width"], info["height"], inner))
    arrows = ",\n".join("    " + fmt_arrow(a) for a in level["arrows"])
    lines.append('  "arrows": [\n%s\n  ]' % arrows)
    text = "{\n" + ",\n".join(lines) + "\n}\n"
    os.makedirs(os.path.dirname(level_path(level["id"])), exist_ok=True)
    with open(level_path(level["id"]), "w", encoding="utf-8") as handle:
        handle.write(text)


def generate(level_id):
    name, width, height, feat = LEVELS[level_id]
    if feat.get("kind") == "moving":
        return make_patrol(level_id, name, None)
    if feat.get("kind") == "expansion":
        return make_growing(level_id, name)
    for attempt in range(3000):
        rng = random.Random(level_id * 15485863 + attempt)
        level = build_candidate(level_id, name, width, height, feat, rng)
        if level is not None:
            if level_id <= 80 and os.path.exists(level_path(level_id)):
                with open(level_path(level_id), encoding="utf-8") as handle:
                    level["difficulty"] = json.load(handle)["difficulty"]
            return level
    raise RuntimeError("no level for %d" % level_id)


def main():
    only = []
    for arg in sys.argv[1:]:
        if "-" in arg:
            low, high = arg.split("-")
            only += list(range(int(low), int(high) + 1))
        else:
            only.append(int(arg))
    for level_id in sorted(LEVELS):
        if only and level_id not in only:
            continue
        level = generate(level_id)
        write_level(level)
        model = M.Model().load(level)
        ok, nodes = M.is_solvable(model)
        assert ok, level_id
        print("level %3d %-16s arrows=%3d solver_nodes=%d" % (level_id, level["name"], len(level["arrows"]), nodes))
    return 0


if __name__ == "__main__":
    sys.exit(main())
