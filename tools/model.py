"""Python port of scripts/grid/grid_model.gd and the solvers.

Only used by the level tools to prove that generated levels are solvable.
Keep it in sync with the GDScript rules.
"""
import copy

VECTORS = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]

NORMAL, CURVED, DOUBLE, ROTATING, MOVING, EXPLOSIVE, SPECIAL = range(7)
KINDS = {"normal": NORMAL, "curved": CURVED, "double": DOUBLE, "rotating": ROTATING,
         "moving": MOVING, "explosive": EXPLOSIVE, "special": SPECIAL}

EXITED, BLOCKED, ROTATED, REVEALED, LOCKED, FROZEN, COVERED, WRONG_ORDER, INVALID = range(9)


def vec(direction):
    return VECTORS[direction % 8]


class Arrow:
    def __init__(self):
        self.id = 0
        self.kind = NORMAL
        self.dir = 0
        self.cells = []
        self.layer = 0
        self.color = -1
        self.lock = 0
        self.hidden = False
        self.revealed = True
        self.frozen = False
        self.bend = 1
        self.turn = 1
        self.patrol = 2

    def dup(self):
        other = Arrow()
        other.__dict__.update(self.__dict__)
        other.cells = list(self.cells)
        return other


class Model:
    def __init__(self):
        self.width = 0
        self.height = 0
        self.ordered_colors = False
        self.removed_count = 0
        self.arrows = {}
        self.cell_map = {}
        self.holes = set()
        self.walls = set()
        self.expansions = []
        self.applied = []
        self.next_id = 0

    # ------------------------------------------------------------ setup
    def load(self, level):
        self.width = level["width"]
        self.height = level["height"]
        self.ordered_colors = bool(level.get("ordered_colors", False))
        for cell in level.get("holes", []):
            self.holes.add(tuple(cell))
        for cell in level.get("walls", []):
            self.walls.add(tuple(cell))
        for info in level.get("expansions", []):
            self.expansions.append(copy.deepcopy(info))
            self.applied.append(False)
        for raw in level["arrows"]:
            if not self.add_arrow(normalise(raw)):
                raise ValueError("bad arrow %r" % (raw,))
        return self

    def is_inside(self, cell):
        return 0 <= cell[0] < self.width and 0 <= cell[1] < self.height

    def is_playable(self, cell):
        return self.is_inside(cell) and cell not in self.holes and cell not in self.walls

    def add_arrow(self, spec):
        kind = KINDS[spec.get("type", "normal")]
        arrow = Arrow()
        arrow.kind = kind
        arrow.dir = int(spec.get("dir", 0))
        head = (int(spec["x"]), int(spec["y"]))
        body = spec.get("body", [])
        if body:
            if kind != NORMAL:
                return False
            arrow.cells.append(head)
            for item in body:
                cell = (int(item[0]), int(item[1]))
                prev = arrow.cells[-1]
                if abs(cell[0] - prev[0]) + abs(cell[1] - prev[1]) != 1 or cell in arrow.cells:
                    return False
                arrow.cells.append(cell)
        else:
            length = max(int(spec.get("length", 1)), 1)
            if length > 1 and kind != NORMAL:
                return False
            step = vec(arrow.dir)
            for i in range(length):
                arrow.cells.append((head[0] - step[0] * i, head[1] - step[1] * i))
        arrow.layer = int(spec.get("layer", 0))
        arrow.color = int(spec.get("color", -1))
        arrow.lock = max(int(spec.get("lock", 0)), 0)
        arrow.hidden = bool(spec.get("hidden", False))
        arrow.revealed = not arrow.hidden
        arrow.frozen = bool(spec.get("frozen", False))
        arrow.bend = max(int(spec.get("bend", 1)), 1)
        arrow.turn = 1 if int(spec.get("turn", 1)) >= 0 else -1
        arrow.patrol = int(spec.get("patrol", 2))
        for cell in arrow.cells:
            if not self.is_playable(cell):
                return False
            for other in self.arrows.values():
                if other.layer == arrow.layer and cell in other.cells:
                    return False
        arrow.id = self.next_id
        self.next_id += 1
        self.arrows[arrow.id] = arrow
        self.reindex()
        return True

    def reindex(self):
        self.cell_map = {}
        for arrow in self.arrows.values():
            for cell in arrow.cells:
                self.cell_map.setdefault(cell, []).append(arrow.id)

    # ---------------------------------------------------------- queries
    def is_cleared(self):
        return not self.arrows and all(self.applied)

    def is_monotone(self):
        if any(a.kind == MOVING for a in self.arrows.values()):
            return False
        return all(self.applied)

    def top_arrow(self, cell):
        best = None
        for aid in self.cell_map.get(cell, []):
            arrow = self.arrows[aid]
            if best is None or arrow.layer > best.layer or (arrow.layer == best.layer and arrow.id > best.id):
                best = arrow
        return best

    def is_covered(self, arrow):
        for cell in arrow.cells:
            for oid in self.cell_map.get(cell, []):
                other = self.arrows[oid]
                if other is not arrow and other.layer > arrow.layer:
                    return True
        return False

    def straight_path(self, start, direction):
        path = []
        step = vec(direction)
        cur = (start[0] + step[0], start[1] + step[1])
        while self.is_inside(cur):
            path.append(cur)
            cur = (cur[0] + step[0], cur[1] + step[1])
        return path

    def curved_path(self, arrow):
        path = []
        step = vec(arrow.dir)
        cur = arrow.cells[0]
        for _ in range(arrow.bend):
            cur = (cur[0] + step[0], cur[1] + step[1])
            if not self.is_inside(cur):
                return path
            path.append(cur)
        turn_step = vec((arrow.dir + 2 * arrow.turn) % 8)
        cur = path[-1]
        while True:
            cur = (cur[0] + turn_step[0], cur[1] + turn_step[1])
            if not self.is_inside(cur):
                break
            path.append(cur)
        return path

    def get_paths(self, arrow):
        if arrow.kind == CURVED:
            return [self.curved_path(arrow)]
        if arrow.kind == DOUBLE:
            return [self.straight_path(arrow.cells[0], arrow.dir),
                    self.straight_path(arrow.cells[0], (arrow.dir + 4) % 8)]
        return [self.straight_path(arrow.cells[0], arrow.dir)]

    def path_blocked(self, arrow, path):
        for cell in path:
            if cell in self.walls:
                return True
            for oid in self.cell_map.get(cell, []):
                if oid != arrow.id:
                    return True
        return False

    def find_free_path(self, arrow):
        for index, path in enumerate(self.get_paths(arrow)):
            if not self.path_blocked(arrow, path):
                return index, path
        return None

    def violates_color_order(self, arrow):
        if not self.ordered_colors or arrow.color < 0:
            return False
        for other in self.arrows.values():
            if 0 <= other.color < arrow.color:
                return True
        return False

    # ------------------------------------------------------------ taps
    def tap(self, cell):
        arrow = self.top_arrow(cell)
        if arrow is None:
            return INVALID
        if self.is_covered(arrow):
            return COVERED
        if arrow.frozen:
            return FROZEN
        if arrow.lock > self.removed_count:
            return LOCKED
        if self.violates_color_order(arrow):
            return WRONG_ORDER
        if not arrow.revealed:
            arrow.revealed = True
            return REVEALED
        found = self.find_free_path(arrow)
        if found is not None:
            self.exit_arrow(arrow)
            return EXITED
        if arrow.kind == ROTATING:
            arrow.dir = (arrow.dir + 2) % 8
            return ROTATED
        return BLOCKED

    def exit_arrow(self, arrow):
        self.erase(arrow)
        removed = [arrow]
        self.reindex()
        queue = [arrow] if arrow.kind == EXPLOSIVE else []
        while queue:
            bomb = queue.pop(0)
            centre = bomb.cells[0]
            for vid in list(self.arrows.keys()):
                victim = self.arrows[vid]
                if victim.kind == SPECIAL or not self.is_near(victim, centre):
                    continue
                self.erase(victim)
                removed.append(victim)
                if victim.kind == EXPLOSIVE:
                    queue.append(victim)
        self.reindex()
        self.thaw(removed)
        self.apply_expansions()
        self.tick_moving()
        self.reindex()

    def erase(self, arrow):
        del self.arrows[arrow.id]
        self.removed_count += 1

    @staticmethod
    def is_near(arrow, centre):
        return any(max(abs(c[0] - centre[0]), abs(c[1] - centre[1])) <= 1 for c in arrow.cells)

    @staticmethod
    def touches(first, second):
        return any(abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1 for a in first.cells for b in second.cells)

    def thaw(self, removed):
        for frozen in self.arrows.values():
            if not frozen.frozen:
                continue
            for gone in removed:
                if self.touches(gone, frozen):
                    frozen.frozen = False
                    break

    def apply_expansions(self):
        for index, info in enumerate(self.expansions):
            if self.applied[index] or self.removed_count < int(info["after"]):
                continue
            self.applied[index] = True
            self.width = max(self.width, int(info["width"]))
            self.height = max(self.height, int(info["height"]))
            for raw in info["arrows"]:
                self.add_arrow(normalise(raw))

    def tick_moving(self):
        for arrow in list(self.arrows.values()):
            if arrow.kind != MOVING:
                continue
            if not self.try_shift(arrow, arrow.patrol):
                arrow.patrol = (arrow.patrol + 4) % 8
                self.try_shift(arrow, arrow.patrol)

    def try_shift(self, arrow, direction):
        step = vec(direction)
        shifted = []
        for cell in arrow.cells:
            target = (cell[0] + step[0], cell[1] + step[1])
            if not self.is_playable(target):
                return False
            for oid in self.cell_map.get(target, []):
                if oid != arrow.id:
                    return False
            shifted.append(target)
        arrow.cells = shifted
        self.reindex()
        return True

    # ---------------------------------------------------------- clones
    def clone(self):
        other = Model()
        other.width = self.width
        other.height = self.height
        other.ordered_colors = self.ordered_colors
        other.removed_count = self.removed_count
        other.holes = self.holes
        other.walls = self.walls
        other.expansions = self.expansions
        other.applied = list(self.applied)
        other.next_id = self.next_id
        other.arrows = {k: v.dup() for k, v in self.arrows.items()}
        other.reindex()
        return other

    def state_key(self):
        parts = [(self.width, self.height, self.removed_count, tuple(self.applied))]
        for aid, a in self.arrows.items():
            parts.append((aid, a.dir, a.cells[0], a.frozen, a.revealed, a.patrol))
        return tuple(parts)


def normalise(raw):
    if isinstance(raw, list):
        return {"x": raw[0], "y": raw[1], "dir": raw[2], "type": "normal"}
    spec = dict(raw)
    spec.setdefault("type", "normal")
    return spec


# ------------------------------------------------------------------ solvers
def greedy_solve(model):
    """Port of GreedySolver.solve. Returns True if the board gets cleared."""
    sim = model.clone()
    progressed = True
    while progressed and not sim.is_cleared():
        progressed = False
        for aid in list(sim.arrows.keys()):
            arrow = sim.arrows.get(aid)
            if arrow is None:
                continue
            cell = arrow.cells[0]
            for _ in range(6):
                result = sim.tap(cell)
                if result == EXITED:
                    progressed = True
                    break
                if result in (ROTATED, REVEALED):
                    continue
                break
    return sim.is_cleared()


def exact_solve(model, node_limit=200000):
    """Port of ExactSolver (same order, so node counts match the game). Returns (solved, nodes)."""
    visited = set()
    budget = [node_limit]
    used = [0]

    def search(state):
        if state.is_cleared():
            return True
        key = state.state_key()
        if key in visited or budget[0] <= 0:
            return False
        visited.add(key)
        budget[0] -= 1
        used[0] += 1
        for aid in list(state.arrows.keys()):
            cell = state.arrows[aid].cells[0]
            nxt = state.clone()
            result = nxt.tap(cell)
            if result in (EXITED, ROTATED, REVEALED):
                if search(nxt):
                    return True
        return False

    if model.is_cleared():
        return True, 0
    return search(model.clone()), used[0]


def is_solvable(model):
    if model.is_monotone():
        return greedy_solve(model), 0
    return exact_solve(model)
