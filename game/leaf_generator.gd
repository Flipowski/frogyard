class_name LeafGenerator
extends RefCounted
## Builds the leaf field ahead of the frog and enforces the guarantee rule.
## Never mutates the arrays it receives: every method returns a new array.
## Owns its random state, so the same seed reproduces the same field.

## The guaranteed leaf is placed slightly inside the reach, so float rounding never pushes it out.
const GUARANTEE_REACH_MARGIN: float = 0.95
const NO_ID: int = -1

var _tuning: Tuning
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_id: int = 0
var _origin_y: float = 0.0
var _next_row_y: float = 0.0


func _init(tuning: Tuning, seed_value: int) -> void:
	_tuning = tuning
	_rng.seed = seed_value


func create_start_leaf(at: Vector2) -> LeafData:
	_origin_y = at.y
	_next_row_y = at.y + Difficulty.row_gap(0.0, _tuning)
	return LeafData.new(_take_id(), at, Difficulty.leaf_radius(0.0, _tuning), false)


## Adds rows of leaves until the field reaches y_limit.
func fill_until(leaves: Array[LeafData], y_limit: float) -> Array[LeafData]:
	var result: Array[LeafData] = leaves.duplicate()
	while _next_row_y <= y_limit:
		result = _with_row(result, _next_row_y)
		_next_row_y += Difficulty.row_gap(_distance(_next_row_y), _tuning)
	return result


## Removes leaves that lie below min_y.
static func cull(leaves: Array[LeafData], min_y: float) -> Array[LeafData]:
	var result: Array[LeafData] = []
	for leaf: LeafData in leaves:
		if leaf.position.y >= min_y:
			result.append(leaf)
	return result


## Returns a field in which GuaranteeRule.is_satisfied holds for this frog and radius.
## Tries, in order: a new safe leaf in a free spot, a new safe leaf that may touch the
## frog's own leaf (it sinks on the next jump), repairing a cracked leaf in range,
## and finally a forced leaf straight ahead that pushes overlapping leaves away.
func ensure_guarantee(
	leaves: Array[LeafData], frog_position: Vector2, current_leaf_id: int, radius: float
) -> Array[LeafData]:
	if GuaranteeRule.is_satisfied(leaves, frog_position, radius, _tuning):
		return leaves.duplicate()
	var max_distance: float = GuaranteeRule.reach(radius, _tuning) * GUARANTEE_REACH_MARGIN
	var leaf_radius: float = Difficulty.leaf_radius(_distance(frog_position.y), _tuning)
	for ignore_id: int in [NO_ID, current_leaf_id]:
		var spot: Vector2 = _find_guarantee_spot(leaves, frog_position, ignore_id, max_distance, leaf_radius)
		if spot.is_finite():
			return _appended(leaves, LeafData.new(_take_id(), spot, leaf_radius, false))
	var repair_index: int = _convertible_index(leaves, frog_position, max_distance)
	if repair_index != NO_ID:
		return _replaced(leaves, repair_index, leaves[repair_index].with_cracked(false))
	return _with_forced_leaf(leaves, frog_position, current_leaf_id, max_distance, leaf_radius)


func _with_row(leaves: Array[LeafData], row_y: float) -> Array[LeafData]:
	var result: Array[LeafData] = leaves.duplicate()
	var distance: float = _distance(row_y)
	var radius: float = Difficulty.leaf_radius(distance, _tuning)
	var crack_share: float = Difficulty.crack_share(distance, _tuning)
	var count: int = _rng.randi_range(_tuning.leaves_per_row_min, _tuning.leaves_per_row_max)
	for i: int in count:
		var spot: Vector2 = _find_row_spot(result, row_y, radius)
		if spot.is_finite():
			result.append(LeafData.new(_take_id(), spot, radius, _rng.randf() < crack_share))
	return result


func _find_row_spot(leaves: Array[LeafData], row_y: float, radius: float) -> Vector2:
	var low_x: float = _tuning.leaf_margin + radius
	var high_x: float = 1.0 - low_x
	for attempt: int in _tuning.leaf_place_attempts:
		var candidate: Vector2 = Vector2(
			_rng.randf_range(low_x, high_x),
			row_y + _rng.randf_range(-_tuning.row_jitter, _tuning.row_jitter)
		)
		if _is_free(leaves, candidate, radius, NO_ID):
			return candidate
	return Vector2.INF


func _find_guarantee_spot(
	leaves: Array[LeafData], frog_position: Vector2, ignore_id: int, max_distance: float, radius: float
) -> Vector2:
	if max_distance < _tuning.guarantee_min_forward:
		return Vector2.INF
	for attempt: int in _tuning.guarantee_attempts:
		var dy: float = _rng.randf_range(_tuning.guarantee_min_forward, max_distance)
		var half_width: float = sqrt(max_distance * max_distance - dy * dy)
		var candidate: Vector2 = frog_position + Vector2(_rng.randf_range(-half_width, half_width), dy)
		if _fits_in_field(candidate, radius) and _is_free(leaves, candidate, radius, ignore_id):
			return candidate
	return Vector2.INF


func _convertible_index(leaves: Array[LeafData], frog_position: Vector2, max_distance: float) -> int:
	for i: int in leaves.size():
		var repaired: LeafData = leaves[i].with_cracked(false)
		if leaves[i].cracked and GuaranteeRule.qualifies(repaired, frog_position, max_distance, _tuning):
			return i
	return NO_ID


## Last resort: a leaf straight ahead at the edge of reach. If the reach is shorter than
## guarantee_min_forward the rule cannot be met; that only happens with extreme tuning.
func _with_forced_leaf(
	leaves: Array[LeafData], frog_position: Vector2, current_leaf_id: int, max_distance: float, radius: float
) -> Array[LeafData]:
	var spot: Vector2 = frog_position + Vector2(0.0, maxf(max_distance, _tuning.guarantee_min_forward))
	var result: Array[LeafData] = []
	for leaf: LeafData in leaves:
		if leaf.id == current_leaf_id or not leaf.overlaps(spot, radius, _tuning.leaf_min_gap):
			result.append(leaf)
	result.append(LeafData.new(_take_id(), spot, radius, false))
	return result


func _is_free(leaves: Array[LeafData], spot: Vector2, radius: float, ignore_id: int) -> bool:
	for leaf: LeafData in leaves:
		if leaf.id != ignore_id and leaf.overlaps(spot, radius, _tuning.leaf_min_gap):
			return false
	return true


func _fits_in_field(spot: Vector2, radius: float) -> bool:
	var margin: float = _tuning.leaf_margin + radius
	return spot.x >= margin and spot.x <= 1.0 - margin


func _distance(y: float) -> float:
	return y - _origin_y


func _take_id() -> int:
	var id: int = _next_id
	_next_id += 1
	return id


static func _appended(leaves: Array[LeafData], leaf: LeafData) -> Array[LeafData]:
	var result: Array[LeafData] = leaves.duplicate()
	result.append(leaf)
	return result


static func _replaced(leaves: Array[LeafData], index: int, leaf: LeafData) -> Array[LeafData]:
	var result: Array[LeafData] = leaves.duplicate()
	result[index] = leaf
	return result
