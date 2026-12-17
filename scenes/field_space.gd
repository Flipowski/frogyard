class_name FieldSpace
extends RefCounted
## Converts between field coordinates (screen widths, y forward/up)
## and world pixels (y down). unit = pixels per screen width.


static func to_world(field_position: Vector2, unit: float) -> Vector2:
	return Vector2(field_position.x * unit, -field_position.y * unit)


static func to_field(world_position: Vector2, unit: float) -> Vector2:
	return Vector2(world_position.x / unit, -world_position.y / unit)
