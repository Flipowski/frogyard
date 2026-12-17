extends GutTest
## Guarantee rule: after every landing at least one safe leaf ahead is reachable
## with the radius that remains after guarantee_time seconds.

const SEEDS: int = 60
const JUMPS_PER_RUN: int = 60
const FRAME: float = 1.0 / 60.0
const OVERLAP_TOLERANCE: float = 1e-6

var tuning: Tuning


func before_each() -> void:
	tuning = Tuning.new()


func test_reach_is_radius_after_guarantee_time() -> void:
	var expected: float = 0.4 * exp(-tuning.shrink_rate * tuning.guarantee_time)
	assert_almost_eq(GuaranteeRule.reach(0.4, tuning), expected, 1e-9)


func test_empty_field_gets_a_guaranteed_leaf() -> void:
	var generator: LeafGenerator = LeafGenerator.new(tuning, 1)
	var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
	var field: Array[LeafData] = [start]
	var result: Array[LeafData] = generator.ensure_guarantee(field, start.position, start.id, 0.3)
	assert_true(GuaranteeRule.is_satisfied(result, start.position, 0.3, tuning))


func test_field_with_only_cracked_leaves_ahead_gets_a_safe_leaf() -> void:
	var generator: LeafGenerator = LeafGenerator.new(tuning, 2)
	var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
	var field: Array[LeafData] = [start]
	field.append(LeafData.new(100, Vector2(0.35, 0.2), 0.07, true))
	field.append(LeafData.new(101, Vector2(0.65, 0.2), 0.07, true))
	field.append(LeafData.new(102, Vector2(0.5, 0.3), 0.07, true))
	assert_false(GuaranteeRule.is_satisfied(field, start.position, 0.35, tuning))
	var result: Array[LeafData] = generator.ensure_guarantee(field, start.position, start.id, 0.35)
	assert_true(GuaranteeRule.is_satisfied(result, start.position, 0.35, tuning))


func test_satisfied_field_is_left_unchanged() -> void:
	var generator: LeafGenerator = LeafGenerator.new(tuning, 3)
	var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
	var safe: LeafData = LeafData.new(200, Vector2(0.5, 0.2), 0.07, false)
	var field: Array[LeafData] = [start, safe]
	var result: Array[LeafData] = generator.ensure_guarantee(field, start.position, start.id, 0.4)
	assert_eq(_ids(result), _ids(field))


func test_input_field_is_not_mutated() -> void:
	var generator: LeafGenerator = LeafGenerator.new(tuning, 4)
	var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
	var field: Array[LeafData] = [start]
	generator.ensure_guarantee(field, start.position, start.id, 0.3)
	assert_eq(field.size(), 1)


func test_guarantee_holds_at_minimum_radius() -> void:
	for seed_value: int in SEEDS:
		var generator: LeafGenerator = LeafGenerator.new(tuning, seed_value)
		var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
		var seed_field: Array[LeafData] = [start]
		var field: Array[LeafData] = generator.fill_until(seed_field, tuning.generate_ahead)
		var result: Array[LeafData] = generator.ensure_guarantee(
			field, start.position, start.id, tuning.radius_min
		)
		assert_true(
			GuaranteeRule.is_satisfied(result, start.position, tuning.radius_min, tuning),
			"seed %d" % seed_value
		)


func test_guarantee_holds_after_every_landing_in_random_play() -> void:
	var landings: int = 0
	for seed_value: int in SEEDS:
		var state: GameState = GameState.new(tuning, seed_value)
		var chooser: RandomNumberGenerator = RandomNumberGenerator.new()
		chooser.seed = seed_value
		for jump: int in JUMPS_PER_RUN:
			if state.is_over:
				break
			var options: Array[LeafData] = _reachable_leaves(state)
			if options.is_empty():
				break
			state.jump_to(options[chooser.randi_range(0, options.size() - 1)].id)
			_finish_jump(state)
			if state.is_over:
				break
			landings += 1
			assert_true(
				GuaranteeRule.is_satisfied(state.leaves, state.frog_position, state.radius, tuning),
				"seed %d, jump %d" % [seed_value, jump]
			)
	assert_gt(landings, SEEDS * 10, "random play should produce many landings")


func test_generated_leaves_do_not_overlap() -> void:
	for seed_value: int in SEEDS:
		var state: GameState = GameState.new(tuning, seed_value)
		for jump: int in 20:
			var options: Array[LeafData] = _reachable_leaves(state)
			if state.is_over or options.is_empty():
				break
			state.jump_to(options[0].id)
			_finish_jump(state)
			if state.is_over:
				break
			assert_eq(_overlaps(state.leaves, state.current_leaf), 0, "seed %d" % seed_value)


func test_leaves_stay_inside_the_field() -> void:
	var generator: LeafGenerator = LeafGenerator.new(tuning, 9)
	var start: LeafData = generator.create_start_leaf(Vector2(0.5, 0.0))
	var seed_field: Array[LeafData] = [start]
	var field: Array[LeafData] = generator.fill_until(seed_field, 40.0)
	for leaf: LeafData in field:
		assert_between(leaf.position.x - leaf.radius, tuning.leaf_margin - 1e-6, 1.0)
		assert_between(leaf.position.x + leaf.radius, 0.0, 1.0 - tuning.leaf_margin + 1e-6)


func test_generation_is_deterministic_per_seed() -> void:
	var a: GameState = GameState.new(tuning, 42)
	var b: GameState = GameState.new(tuning, 42)
	assert_eq(_positions(a.leaves), _positions(b.leaves))


func _reachable_leaves(state: GameState) -> Array[LeafData]:
	var result: Array[LeafData] = []
	for leaf: LeafData in state.leaves:
		if state.can_jump_to(leaf.id):
			result.append(leaf)
	return result


func _finish_jump(state: GameState) -> void:
	while state.is_jumping() and not state.is_over:
		state.tick(FRAME)


func _overlaps(field: Array[LeafData], current: LeafData) -> int:
	var count: int = 0
	for i: int in field.size():
		for j: int in range(i + 1, field.size()):
			var a: LeafData = field[i]
			var b: LeafData = field[j]
			if a == current or b == current:
				continue
			if a.position.distance_to(b.position) < a.radius + b.radius - OVERLAP_TOLERANCE:
				count += 1
	return count


func _ids(field: Array[LeafData]) -> Array[int]:
	var result: Array[int] = []
	for leaf: LeafData in field:
		result.append(leaf.id)
	return result


func _positions(field: Array[LeafData]) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for leaf: LeafData in field:
		result.append(leaf.position)
	return result
