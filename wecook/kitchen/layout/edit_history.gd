extends RefCounted
## Shared bounded, branching undo/redo. Caller supplies the mode's exact
## snapshot and validates the proposed restore before consuming history.
const LIMIT := 32
var past: Array[Dictionary] = []
var future: Array[Dictionary] = []

func clear() -> void:
	past.clear()
	future.clear()

func remember(snapshot: Dictionary) -> void:
	past.append(snapshot.duplicate(true))
	if past.size() > LIMIT: past.pop_front()
	future.clear()

func peek(redo: bool) -> Dictionary:
	var source := future if redo else past
	return {} if source.is_empty() else source.back().duplicate(true)

func step(current: Dictionary, redo: bool, accept := Callable()) -> Dictionary:
	var next := peek(redo)
	if next.is_empty() or (accept.is_valid() and not accept.call(next)): return {}
	var source := future if redo else past
	var target := past if redo else future
	target.append(current.duplicate(true))
	source.pop_back()
	return next
