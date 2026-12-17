class_name GuaranteeRule
extends RefCounted
## After each landing there must be at least one safe leaf ahead that is reachable
## with the radius that remains after tuning.guarantee_time seconds.


static func reach(radius: float, tuning: Tuning) -> float:
	return RadiusRules.decay(radius, tuning.shrink_rate, tuning.guarantee_time)


static func is_forward(leaf_position: Vector2, frog_position: Vector2, tuning: Tuning) -> bool:
	return leaf_position.y >= frog_position.y + tuning.guarantee_min_forward


static func qualifies(leaf: LeafData, frog_position: Vector2, max_distance: float, tuning: Tuning) -> bool:
	return (
		not leaf.cracked
		and is_forward(leaf.position, frog_position, tuning)
		and leaf.position.distance_to(frog_position) <= max_distance
	)


static func is_satisfied(
	leaves: Array[LeafData], frog_position: Vector2, radius: float, tuning: Tuning
) -> bool:
	var max_distance: float = reach(radius, tuning)
	for leaf: LeafData in leaves:
		if qualifies(leaf, frog_position, max_distance, tuning):
			return true
	return false
