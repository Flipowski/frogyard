class_name RadiusRules
extends RefCounted
## Pure functions for the radius: timer, life and jump range in one.


## Proportional shrink: R *= exp(-k * dt). Frame-rate independent.
static func decay(radius: float, shrink_rate: float, dt: float) -> float:
	return radius * exp(-shrink_rate * dt)


static func after_landing(radius: float, cracked: bool, tuning: Tuning) -> float:
	if cracked:
		return radius - tuning.crack_loss
	return minf(radius + tuning.safe_gain, tuning.radius_max)


static func is_depleted(radius: float, tuning: Tuning) -> bool:
	return radius < tuning.radius_min


static func is_warning(radius: float, tuning: Tuning) -> bool:
	return radius < tuning.radius_warning_fraction * tuning.radius_max


## Radius right after landing when every jump cycle takes mean_jump_time seconds:
## R* = gain / (1 - exp(-k * T)).
static func equilibrium(gain: float, shrink_rate: float, mean_jump_time: float) -> float:
	return gain / (1.0 - exp(-shrink_rate * mean_jump_time))
