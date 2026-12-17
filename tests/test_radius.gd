extends GutTest
## Radius rules: proportional shrink, landing effects, game over threshold.

const EPSILON: float = 1e-9
const FRAME: float = 1.0 / 60.0

var tuning: Tuning


func before_each() -> void:
	tuning = Tuning.new()


func test_decay_is_exponential() -> void:
	var r: float = RadiusRules.decay(0.5, 0.15, 2.0)
	assert_almost_eq(r, 0.5 * exp(-0.3), EPSILON)


func test_decay_with_zero_time_keeps_radius() -> void:
	assert_almost_eq(RadiusRules.decay(0.42, 0.15, 0.0), 0.42, EPSILON)


func test_decay_is_frame_rate_independent() -> void:
	var stepped: float = 0.45
	for i: int in 60:
		stepped = RadiusRules.decay(stepped, tuning.shrink_rate, FRAME)
	var single: float = RadiusRules.decay(0.45, tuning.shrink_rate, 1.0)
	assert_almost_eq(stepped, single, 1e-6)


func test_decay_is_proportional() -> void:
	var big: float = RadiusRules.decay(0.6, tuning.shrink_rate, 1.0)
	var small: float = RadiusRules.decay(0.3, tuning.shrink_rate, 1.0)
	assert_almost_eq(big / 0.6, small / 0.3, EPSILON)


func test_safe_landing_adds_gain() -> void:
	var r: float = RadiusRules.after_landing(0.3, false, tuning)
	assert_almost_eq(r, 0.3 + tuning.safe_gain, EPSILON)


func test_safe_landing_is_capped_at_max() -> void:
	var r: float = RadiusRules.after_landing(tuning.radius_max - 0.01, false, tuning)
	assert_almost_eq(r, tuning.radius_max, EPSILON)


func test_cracked_landing_subtracts_loss() -> void:
	var r: float = RadiusRules.after_landing(0.4, true, tuning)
	assert_almost_eq(r, 0.4 - tuning.crack_loss, EPSILON)


func test_cracked_landing_can_deplete_radius() -> void:
	var r: float = RadiusRules.after_landing(tuning.radius_min + 0.05, true, tuning)
	assert_true(RadiusRules.is_depleted(r, tuning))


func test_depleted_only_below_min() -> void:
	assert_false(RadiusRules.is_depleted(tuning.radius_min, tuning))
	assert_true(RadiusRules.is_depleted(tuning.radius_min - 0.001, tuning))


func test_warning_below_fraction_of_max() -> void:
	var threshold: float = tuning.radius_warning_fraction * tuning.radius_max
	assert_false(RadiusRules.is_warning(threshold + 0.001, tuning))
	assert_true(RadiusRules.is_warning(threshold - 0.001, tuning))


func test_equilibrium_is_fixed_point_of_jump_cycle() -> void:
	var jump_time: float = 0.8
	var r: float = 0.1
	for i: int in 500:
		r = RadiusRules.decay(r, tuning.shrink_rate, jump_time) + tuning.safe_gain
	var expected: float = RadiusRules.equilibrium(tuning.safe_gain, tuning.shrink_rate, jump_time)
	assert_almost_eq(r, expected, 1e-6)


func test_clock_waits_for_first_jump_when_enabled() -> void:
	tuning.clock_starts_on_first_jump = true
	var state: GameState = GameState.new(tuning, 1)
	state.tick(5.0)
	assert_eq(state.radius, tuning.radius_start)
	assert_false(state.has_started)
	var target: LeafData = _first_reachable(state, false)
	assert_true(state.jump_to(target.id))
	assert_true(state.has_started)
	state.tick(FRAME)
	assert_lt(state.radius, tuning.radius_start)


func test_clock_runs_from_the_start_when_disabled() -> void:
	tuning.clock_starts_on_first_jump = false
	var state: GameState = GameState.new(tuning, 1)
	state.tick(1.0)
	assert_almost_eq(state.radius, RadiusRules.decay(tuning.radius_start, tuning.shrink_rate, 1.0), EPSILON)


func test_game_ends_when_radius_runs_out() -> void:
	tuning.clock_starts_on_first_jump = false
	var state: GameState = GameState.new(tuning, 1)
	var expected_time: float = log(tuning.radius_start / tuning.radius_min) / tuning.shrink_rate
	while not state.is_over and state.elapsed < expected_time + 1.0:
		state.tick(FRAME)
	assert_true(state.is_over)
	assert_eq(state.end_cause, GameState.CAUSE_RADIUS_DEPLETED)
	assert_almost_eq(state.elapsed, expected_time, FRAME * 1.5)


func test_radius_freezes_after_game_over() -> void:
	tuning.clock_starts_on_first_jump = false
	var state: GameState = GameState.new(tuning, 1)
	while not state.is_over:
		state.tick(FRAME)
	var final_radius: float = state.radius
	state.tick(1.0)
	assert_eq(state.radius, final_radius)


func test_safe_jump_applies_decay_then_gain() -> void:
	var state: GameState = GameState.new(tuning, 3)
	var target: LeafData = _first_reachable(state, false)
	assert_not_null(target, "guarantee should provide a reachable safe leaf")
	var before: float = state.radius
	assert_true(state.jump_to(target.id))
	state.tick(tuning.jump_duration)
	var expected: float = minf(
		RadiusRules.decay(before, tuning.shrink_rate, tuning.jump_duration) + tuning.safe_gain,
		tuning.radius_max
	)
	assert_almost_eq(state.radius, expected, EPSILON)
	assert_eq(state.current_leaf.id, target.id)


func test_unreachable_leaf_cannot_be_jumped_to() -> void:
	var state: GameState = GameState.new(tuning, 5)
	for leaf: LeafData in state.leaves:
		if not state.is_reachable(leaf):
			assert_false(state.jump_to(leaf.id))
			return
	fail_test("expected at least one unreachable leaf in the generated field")


func _first_reachable(state: GameState, cracked: bool) -> LeafData:
	for leaf: LeafData in state.leaves:
		if leaf != state.current_leaf and leaf.cracked == cracked and state.is_reachable(leaf):
			return leaf
	return null
