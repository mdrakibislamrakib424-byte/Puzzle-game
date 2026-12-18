extends RefCounted
## Data for one arrow on the board. Behaviour lives in GridModel.

enum Kind { NORMAL, CURVED, DOUBLE, ROTATING, MOVING, EXPLOSIVE, SPECIAL }

var id: int = 0
var kind: Kind = Kind.NORMAL
## Direction index 0..7 (see Direction). Rotating arrows change it.
var dir: int = 0
## Occupied cells, head first. Long arrows have 2+ cells trailing behind the head.
var cells: Array[Vector2i] = []
## 0 = bottom layer. A higher-layer arrow covers lower ones in the same cell.
var layer: int = 0
## Colour index (-1 = automatic). Used for ordered-colour levels.
var color: int = -1
## Locked until this many arrows have been removed from the board.
var lock: int = 0
var hidden: bool = false
var revealed: bool = true
var frozen: bool = false
## Curved arrows: cells travelled straight, then a 90 degree turn (+1 clockwise, -1 counter).
var bend: int = 1
var turn: int = 1
## Moving arrows: current patrol direction.
var patrol: int = 2


func head() -> Vector2i:
	return cells[0]


func duplicate_arrow() -> RefCounted:
	var copy: Variant = get_script().new()
	copy.id = id
	copy.kind = kind
	copy.dir = dir
	copy.cells = cells.duplicate()
	copy.layer = layer
	copy.color = color
	copy.lock = lock
	copy.hidden = hidden
	copy.revealed = revealed
	copy.frozen = frozen
	copy.bend = bend
	copy.turn = turn
	copy.patrol = patrol
	return copy
