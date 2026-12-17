class_name Scoring
extends RefCounted
## Score = forward distance travelled (in points) plus bonus points.


static func score(forward_distance: float, bonus: int, tuning: Tuning) -> int:
	return floori(maxf(forward_distance, 0.0) * tuning.score_per_width) + bonus
