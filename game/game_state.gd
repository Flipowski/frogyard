class_name GameState
extends RefCounted
## One run of the game, without nodes: the scene and the simulation drive it with tick().
## Treat the public fields as read-only; change state only through tick() and jump_to().

signal jumped(from_leaf: LeafData, to_leaf: LeafData)
signal landed(leaf: LeafData)
signal ended(cause: StringName)

const CAUSE_RADIUS_DEPLETED: StringName = &"radius_depleted"
const CAUSE_CRACKED_LEAF: StringName = &"cracked_leaf"
## The frog starts in the middle of the field, at forward distance 0.
const START_POSITION: Vector2 = Vector2(0.5, 0.0)

var tuning: Tuning
var radius: float
var frog_position: Vector2
var leaves: Array[LeafData] = []
## The leaf the frog stands on; null while jumping or after drowning mid-jump.
var current_leaf: LeafData
var forward_distance: float = 0.0
var bonus: int = 0
var jump_count: int = 0
var elapsed: float = 0.0
## False until the first jump; with clock_starts_on_first_jump the radius waits for it.
var has_started: bool = false
var is_over: bool = false
var end_cause: StringName = &""

var _generator: LeafGenerator
var _jump_from: Vector2
var _jump_target: LeafData
var _jump_elapsed: float = 0.0


func _init(p_tuning: Tuning, seed_value: int) -> void:
	tuning = p_tuning
	_generator = LeafGenerator.new(tuning, seed_value)
	radius = tuning.radius_start
	current_leaf = _generator.create_start_leaf(START_POSITION)
	frog_position = current_leaf.position
	var initial: Array[LeafData] = [current_leaf]
	leaves = initial
	_refresh_field()


func tick(dt: float) -> void:
	if is_over or dt <= 0.0:
		return
	if not has_started and tuning.clock_starts_on_first_jump:
		return
	elapsed += dt
	radius = RadiusRules.decay(radius, tuning.shrink_rate, dt)
	if is_jumping():
		_advance_jump(dt)
	if not is_over and RadiusRules.is_depleted(radius, tuning):
		_end(CAUSE_RADIUS_DEPLETED)


func is_jumping() -> bool:
	return _jump_target != null


## 0 at take-off, 1 at landing.
func jump_progress() -> float:
	if not is_jumping() or tuning.jump_duration <= 0.0:
		return 0.0
	return clampf(_jump_elapsed / tuning.jump_duration, 0.0, 1.0)


func is_reachable(leaf: LeafData) -> bool:
	return frog_position.distance_to(leaf.position) <= radius


func can_jump_to(leaf_id: int) -> bool:
	if is_over or is_jumping():
		return false
	if current_leaf != null and current_leaf.id == leaf_id:
		return false
	var leaf: LeafData = find_leaf(leaf_id)
	return leaf != null and is_reachable(leaf)


## Starts a jump. The leaf the frog leaves sinks immediately.
func jump_to(leaf_id: int) -> bool:
	if not can_jump_to(leaf_id):
		return false
	var from_leaf: LeafData = current_leaf
	_jump_target = find_leaf(leaf_id)
	_jump_from = frog_position
	_jump_elapsed = 0.0
	current_leaf = null
	has_started = true
	leaves = _without(leaves, from_leaf)
	jumped.emit(from_leaf, _jump_target)
	return true


func find_leaf(leaf_id: int) -> LeafData:
	for leaf: LeafData in leaves:
		if leaf.id == leaf_id:
			return leaf
	return null


## The reachable leaf under a tap at field position point, or null. Nearest centre wins.
func reachable_leaf_at(point: Vector2, padding: float) -> LeafData:
	var best: LeafData = null
	var best_distance: float = INF
	for leaf: LeafData in leaves:
		var distance: float = leaf.position.distance_to(point)
		if distance <= leaf.radius + padding and distance < best_distance and can_jump_to(leaf.id):
			best = leaf
			best_distance = distance
	return best


func score() -> int:
	return Scoring.score(forward_distance, bonus, tuning)


func _advance_jump(dt: float) -> void:
	_jump_elapsed += dt
	frog_position = _jump_from.lerp(_jump_target.position, jump_progress())
	if _jump_elapsed >= tuning.jump_duration:
		_land()


func _land() -> void:
	var leaf: LeafData = _jump_target
	_jump_target = null
	current_leaf = leaf
	frog_position = leaf.position
	radius = RadiusRules.after_landing(radius, leaf.cracked, tuning)
	if leaf.cracked:
		bonus += tuning.crack_bonus
	forward_distance = maxf(forward_distance, leaf.position.y - START_POSITION.y)
	jump_count += 1
	landed.emit(leaf)
	if RadiusRules.is_depleted(radius, tuning):
		_end(CAUSE_CRACKED_LEAF if leaf.cracked else CAUSE_RADIUS_DEPLETED)
		return
	_refresh_field()


func _refresh_field() -> void:
	var filled: Array[LeafData] = _generator.fill_until(leaves, frog_position.y + tuning.generate_ahead)
	var culled: Array[LeafData] = LeafGenerator.cull(filled, frog_position.y - tuning.cull_behind)
	leaves = _generator.ensure_guarantee(culled, frog_position, current_leaf.id, radius)


func _end(cause: StringName) -> void:
	is_over = true
	end_cause = cause
	_jump_target = null
	ended.emit(cause)


static func _without(field: Array[LeafData], leaf: LeafData) -> Array[LeafData]:
	var result: Array[LeafData] = []
	for other: LeafData in field:
		if other != leaf:
			result.append(other)
	return result
