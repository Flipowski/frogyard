class_name Difficulty
extends RefCounted
## Difficulty grows with forward distance through the leaves, never through k.


static func progress(distance: float, tuning: Tuning) -> float:
	if tuning.difficulty_ramp_distance <= 0.0:
		return 1.0
	return clampf(distance / tuning.difficulty_ramp_distance, 0.0, 1.0)


static func row_gap(distance: float, tuning: Tuning) -> float:
	return lerpf(tuning.row_gap_start, tuning.row_gap_end, progress(distance, tuning))


static func leaf_radius(distance: float, tuning: Tuning) -> float:
	return lerpf(tuning.leaf_radius_start, tuning.leaf_radius_end, progress(distance, tuning))


static func crack_share(distance: float, tuning: Tuning) -> float:
	return lerpf(tuning.crack_share_start, tuning.crack_share_end, progress(distance, tuning))
