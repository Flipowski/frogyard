class_name FrogView
extends Node2D
## The frog (green disc) and its radius ring. The node sits on the frog's ground
## position; during a jump the body is lifted along an arc and casts a shadow.

const COLOR_BODY: Color = Color(0.3, 0.74, 0.37)
const COLOR_BODY_DROWNED: Color = Color(0.3, 0.45, 0.33, 0.55)
const COLOR_RING: Color = Color(0.9, 0.93, 0.95, 0.9)
const COLOR_RING_WARNING: Color = Color(0.94, 0.27, 0.22, 1.0)
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.25)
const RING_FILL_ALPHA: float = 0.06
const RING_WIDTH: float = 6.0
const RING_POINTS: int = 128
## Body radius in screen widths. Visual only: taps target leaves, not the frog.
const BODY_RADIUS: float = 0.042
## The body grows by this fraction at the top of the arc, to sell the height.
const ARC_SCALE_GAIN: float = 0.3
const SHADOW_SHRINK: float = 0.3

var _unit: float = 0.0
var _ring_radius_px: float = 0.0
var _warning: bool = false
var _lift: float = 0.0
var _lift_px: float = 0.0
var _drowned: bool = false


func show_state(state: GameState, unit: float) -> void:
	_unit = unit
	position = FieldSpace.to_world(state.frog_position, unit)
	_ring_radius_px = state.radius * unit
	_warning = RadiusRules.is_warning(state.radius, state.tuning)
	var progress: float = state.jump_progress()
	_lift = 4.0 * progress * (1.0 - progress)
	_lift_px = _lift * state.tuning.jump_arc_height * unit
	_drowned = state.is_over
	queue_redraw()


func _draw() -> void:
	var ring_color: Color = COLOR_RING_WARNING if _warning else COLOR_RING
	draw_circle(Vector2.ZERO, _ring_radius_px, Color(ring_color, RING_FILL_ALPHA), true, -1.0, true)
	draw_arc(Vector2.ZERO, _ring_radius_px, 0.0, TAU, RING_POINTS, ring_color, RING_WIDTH, true)
	var body_radius_px: float = BODY_RADIUS * _unit
	if _lift > 0.0:
		draw_circle(Vector2.ZERO, body_radius_px * (1.0 - SHADOW_SHRINK * _lift), COLOR_SHADOW, true, -1.0, true)
	var body_color: Color = COLOR_BODY_DROWNED if _drowned else COLOR_BODY
	var body_center: Vector2 = Vector2(0.0, -_lift_px)
	draw_circle(body_center, body_radius_px * (1.0 + ARC_SCALE_GAIN * _lift), body_color, true, -1.0, true)
