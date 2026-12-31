extends RefCounted
## Shared layout geometry and edit proposals. Mode adapters supply footprint,
## serialization and policy; a proposal never mutates authoritative records.
enum Placement { CLEAR, BLOCKED, PEOPLE }
enum Edit { REJECT, SELECT, MOVE, ROTATE }
const DIRECTIONS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]

static func world(cell: Vector2, pitch: float, origin := Vector2.ZERO) -> Vector3:
	return Vector3(origin.x + cell.x * pitch, 0.0, origin.y + cell.y * pitch)

static func grid(pos: Vector3, pitch: float, origin := Vector2.ZERO) -> Vector2i:
	return Vector2i(((Vector2(pos.x, pos.z) - origin) / pitch).round())

static func turn_next(turn: int) -> int:
	return (turn + 1) % 4

# Single-cell queries (e.g. editor drawing/selection) stop at first match;
# bulk routing uses occupied() once instead of repeated scanning.
static func index_at(records: Array, cell: Vector2i, footprint: Callable, ignored: Callable) -> int:
	for i in records.size():
		if not ignored.call(records[i]) and cell in footprint.call(records[i]):
			return i
	return -1


static func occupied(records: Array, footprint: Callable, skip := -1) -> Dictionary:
	var out := {}
	for i in records.size():
		if i != skip:
			for cell in footprint.call(records[i]):
				out[cell] = i
	return out

static func placement(cells: Array, taken: Dictionary, bounds: Rect2i, reserved: Array, people: Array = []) -> Placement:
	for cell in cells:
		if not bounds.has_point(cell) or cell in reserved or taken.has(cell):
			return Placement.BLOCKED
	for cell in cells:
		if cell in people:
			return Placement.PEOPLE
	return Placement.CLEAR


static func fits(cells: Array, taken: Dictionary, bounds: Rect2i, reserved: Array, people: Array = []) -> bool:
	return placement(cells, taken, bounds, reserved, people) == Placement.CLEAR

static func proposal(record: Dictionary, cell: Vector2i, rotate: bool, facing_key: String, encode_cell: Callable) -> Dictionary:
	var next := record.duplicate()
	if rotate:
		next[facing_key] = turn_next(int(record[facing_key]))
	else:
		next.cell = encode_cell.call(cell)
	return next

# One pure selection/move/rotate transaction. The editor keeps a selection
# across placements; the restaurant releases a carried fixture on placement.
# Locked/immovable fixtures and service-phase permission remain mode policies.
# Failed validation returns the original selection and no mutable record.
static func edit_plan(records: Array, selected: int, target: int, cell: Vector2i, rotate: bool, persistent: bool, facing_key: String, encode_cell: Callable, validate: Callable) -> Dictionary:
	var result := {"action": Edit.REJECT, "id": -1, "selection": selected, "status": Placement.BLOCKED}
	if selected < -1 or selected >= records.size() or target < -1 or target >= records.size():
		return result
	if not rotate and target >= 0 and (persistent or selected < 0):
		result.action = Edit.SELECT
		result.id = target
		result.selection = target
		result.status = Placement.CLEAR
		return result
	var id := selected if selected >= 0 else target
	if id < 0:
		return result
	var next := proposal(records[id], cell, rotate, facing_key, encode_cell)
	result.status = validate.call(id, next)
	if result.status != Placement.CLEAR:
		return result
	result.action = Edit.ROTATE if rotate else Edit.MOVE
	result.id = id
	result.record = next
	result.selection = selected if rotate or persistent else -1
	return result


# One commit path for desktop selection and controller-carried furniture.
# SELECT does not touch records; only an already validated MOVE/ROTATE does.
static func commit_plan(records: Array, plan: Dictionary) -> int:
	if plan.action in [Edit.MOVE,Edit.ROTATE]: records[plan.id] = plan.record
	return plan.selection


enum Preview { BLOCKED, ROUTE_BLOCKED, READY }

static func preview_plan(records: Array, plan: Dictionary, route_check: Callable) -> Preview:
	if plan.action not in [Edit.MOVE,Edit.ROTATE]: return Preview.BLOCKED
	var proposed := records.duplicate()
	commit_plan(proposed,plan)
	return Preview.READY if not route_check.is_valid() or route_check.call(proposed) else Preview.ROUTE_BLOCKED


static func routes(bounds: Rect2i, blocked: Dictionary, start: Vector2i, directions: Array = DIRECTIONS) -> Dictionary:
	var queue := [start]
	var parent := {start: start}
	var index := 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for direction in directions:
			var next: Vector2i = cell + direction
			if bounds.has_point(next) and not blocked.has(next) and not parent.has(next):
				parent[next] = cell
				queue.append(next)
	return parent

static func adjacent_reachable(cell: Vector2i, reached: Dictionary, directions: Array = DIRECTIONS) -> bool:
	for direction in directions:
		if reached.has(cell + direction):
			return true
	return false
