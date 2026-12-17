class_name LeafView
extends Node2D
## Grey disc for one leaf. Cracked leaves are darker and carry a crack.

const COLOR_SAFE: Color = Color(0.66, 0.68, 0.7)
const COLOR_CRACKED: Color = Color(0.4, 0.41, 0.43)
const COLOR_CRACK: Color = Color(0.13, 0.14, 0.15)
const CRACK_WIDTH: float = 7.0
const CRACK_SEGMENTS: int = 5
## How far the crack reaches from the centre, as a fraction of the leaf radius.
const CRACK_SPAN: float = 0.8
## Sideways zigzag of the crack, as a fraction of the leaf radius.
const CRACK_JAGGEDNESS: float = 0.25
const DIMMED_ALPHA: float = 0.28
const FADE_IN_TIME: float = 0.15
const SINK_TIME: float = 0.35
const SINK_SCALE: float = 0.55

var _radius_px: float = 0.0
var _cracked: bool = false
var _crack: PackedVector2Array = PackedVector2Array()
var _fade_tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, FADE_IN_TIME)


func show_leaf(leaf: LeafData, unit: float) -> void:
	position = FieldSpace.to_world(leaf.position, unit)
	var radius_px: float = leaf.radius * unit
	if is_equal_approx(radius_px, _radius_px) and leaf.cracked == _cracked:
		return
	_radius_px = radius_px
	_cracked = leaf.cracked
	_crack = _build_crack(leaf.id, radius_px) if leaf.cracked else PackedVector2Array()
	queue_redraw()


func set_dimmed(dimmed: bool) -> void:
	self_modulate.a = DIMMED_ALPHA if dimmed else 1.0


## Plays the sinking animation, then frees the node.
func sink() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2.ONE * SINK_SCALE, SINK_TIME)
	tween.tween_property(self, "modulate:a", 0.0, SINK_TIME)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius_px, COLOR_CRACKED if _cracked else COLOR_SAFE, true, -1.0, true)
	if _crack.size() > 1:
		draw_polyline(_crack, COLOR_CRACK, CRACK_WIDTH, true)


## A zigzag across the leaf. Seeded by the leaf id, so a leaf keeps its crack.
static func _build_crack(leaf_id: int, radius_px: float) -> PackedVector2Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = leaf_id
	var angle: float = rng.randf_range(0.0, TAU)
	var span: float = radius_px * CRACK_SPAN
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in CRACK_SEGMENTS + 1:
		var along: float = lerpf(-span, span, float(i) / CRACK_SEGMENTS)
		var across: float = rng.randf_range(-1.0, 1.0) * radius_px * CRACK_JAGGEDNESS
		points.append(Vector2(along, across).rotated(angle))
	return points
