class_name Main
extends Node2D
## Connects a GameState to the views and turns taps into jumps.

const TUNING: Tuning = preload("res://config/tuning.tres")
const LEAF_SCENE: PackedScene = preload("res://scenes/leaf.tscn")
const RANDOM_SEED: int = -1

## Fixed seed for reproducible runs (used by tools/capture.gd); -1 = random per run.
@export var fixed_seed: int = RANDOM_SEED
## Off for tooling, so captures do not overwrite the player's best score.
@export var persist_best_score: bool = true

var _state: GameState
var _leaf_views: Dictionary[int, LeafView] = {}
var _unit: float = 0.0
var _best: int = 0
var _time_since_end: float = 0.0

@onready var _leaf_layer: Node2D = $World/Leaves
@onready var _frog: FrogView = $World/Frog
@onready var _camera: Camera2D = $Camera
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_unit = float(ProjectSettings.get_setting("display/window/size/viewport_width"))
	_best = BestScoreStore.load_best() if persist_best_score else 0
	_camera.position_smoothing_speed = TUNING.camera_follow_speed
	_start_run()


func get_state() -> GameState:
	return _state


func field_to_world(field_position: Vector2) -> Vector2:
	return FieldSpace.to_world(field_position, _unit)


func _process(delta: float) -> void:
	if _state.is_over:
		_time_since_end += delta
		_hud.set_restart_ready(_can_restart())
	else:
		_state.tick(delta)
	_sync_view()


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var local: InputEventMouseButton = make_input_local(click) as InputEventMouseButton
	_handle_tap(FieldSpace.to_field(local.position, _unit))
	get_viewport().set_input_as_handled()


func _handle_tap(point: Vector2) -> void:
	if _state.is_over:
		if _can_restart():
			_start_run()
		return
	var leaf: LeafData = _state.reachable_leaf_at(point, TUNING.tap_padding)
	if leaf != null:
		_state.jump_to(leaf.id)


func _can_restart() -> bool:
	return _time_since_end >= TUNING.restart_delay


func _start_run() -> void:
	for view: LeafView in _leaf_views.values():
		view.queue_free()
	_leaf_views = {}
	var seed_value: int = fixed_seed if fixed_seed != RANDOM_SEED else randi()
	_state = GameState.new(TUNING, seed_value)
	_state.jumped.connect(_on_jumped)
	_state.ended.connect(_on_ended)
	_time_since_end = 0.0
	_sync_view()
	_camera.reset_smoothing()


func _sync_view() -> void:
	_sync_leaves()
	_frog.show_state(_state, _unit)
	_camera.position = _camera_target()
	_hud.show_scores(_state.score(), maxi(_best, _state.score()))
	if not _state.is_over:
		_hud.show_playing(not _state.has_started)


func _sync_leaves() -> void:
	var present: Dictionary[int, bool] = {}
	for leaf: LeafData in _state.leaves:
		present[leaf.id] = true
		var view: LeafView = _leaf_views.get(leaf.id)
		if view == null:
			view = _spawn_leaf_view(leaf.id)
		view.show_leaf(leaf, _unit)
		view.set_dimmed(not _state.is_reachable(leaf))
	for id: int in _leaf_views.keys():
		if not present.has(id):
			_leaf_views[id].queue_free()
			_leaf_views.erase(id)


func _spawn_leaf_view(leaf_id: int) -> LeafView:
	var view: LeafView = LEAF_SCENE.instantiate() as LeafView
	_leaf_layer.add_child(view)
	_leaf_views[leaf_id] = view
	return view


## Keeps the frog at camera_frog_screen_fraction from the top, the field centred horizontally.
func _camera_target() -> Vector2:
	var visible_height: float = get_viewport().get_visible_rect().size.y
	var frog_world: Vector2 = field_to_world(_state.frog_position)
	var offset: float = (0.5 - TUNING.camera_frog_screen_fraction) * visible_height
	return Vector2(_unit * 0.5, frog_world.y + offset)


func _on_jumped(from_leaf: LeafData, _to_leaf: LeafData) -> void:
	if from_leaf == null or not _leaf_views.has(from_leaf.id):
		return
	var view: LeafView = _leaf_views[from_leaf.id]
	_leaf_views.erase(from_leaf.id)
	view.sink()


func _on_ended(cause: StringName) -> void:
	var score: int = _state.score()
	var is_new_best: bool = score > _best
	if is_new_best:
		_best = score
		if persist_best_score:
			BestScoreStore.save_best(score)
	_hud.show_game_over(cause, score, is_new_best)
