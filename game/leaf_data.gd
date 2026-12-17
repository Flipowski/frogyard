class_name LeafData
extends RefCounted
## One leaf on the water. Immutable: change a leaf by creating a new one.
## Position is in screen widths (W), with y pointing forward (up the screen).

var id: int:
	get:
		return _id
var position: Vector2:
	get:
		return _position
var radius: float:
	get:
		return _radius
var cracked: bool:
	get:
		return _cracked

var _id: int
var _position: Vector2
var _radius: float
var _cracked: bool


func _init(p_id: int, p_position: Vector2, p_radius: float, p_cracked: bool) -> void:
	_id = p_id
	_position = p_position
	_radius = p_radius
	_cracked = p_cracked


func with_cracked(value: bool) -> LeafData:
	return LeafData.new(_id, _position, _radius, value)


func overlaps(other_position: Vector2, other_radius: float, min_gap: float) -> bool:
	return _position.distance_to(other_position) < _radius + other_radius + min_gap
