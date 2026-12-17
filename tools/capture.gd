extends SceneTree
## Renders the main scene offscreen at the base resolution (1080x1920), plays a few
## jumps through real input events, lets the radius run out and saves screenshots:
## start.png, playing.png and game_over.png.
##
## Usage (needs a display, not --headless):
##   $GODOT --path . --script res://tools/capture.gd -- --out=/abs/dir [--seed=1] [--jumps=8]

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const DEFAULT_SEED: int = 1
const DEFAULT_JUMPS: int = 8
## Real seconds to wait so jumps, tweens and camera smoothing settle.
const SETTLE_SECONDS: float = 0.8
## Speeds up the wait for game over after the scripted jumps.
const FAST_FORWARD: float = 8.0
const GAME_OVER_TIMEOUT_SECONDS: float = 30.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options: Dictionary = _parse_options(OS.get_cmdline_user_args())
	var out_dir: String = options.get("out", "")
	if out_dir.is_empty():
		printerr("capture: missing --out=<dir>")
		quit(1)
		return
	var error: Error = DirAccess.make_dir_recursive_absolute(out_dir)
	if error != OK:
		printerr("capture: cannot create %s: %s" % [out_dir, error_string(error)])
		quit(1)
		return
	var viewport: SubViewport = _make_viewport()
	var main: Main = (load(MAIN_SCENE_PATH) as PackedScene).instantiate() as Main
	main.fixed_seed = int(options.get("seed", DEFAULT_SEED))
	main.persist_best_score = false
	viewport.add_child(main)
	await _wait(SETTLE_SECONDS)
	_save(viewport, out_dir.path_join("start.png"))
	await _play_jumps(viewport, main, int(options.get("jumps", DEFAULT_JUMPS)))
	_save(viewport, out_dir.path_join("playing.png"))
	await _wait_for_game_over(main)
	_save(viewport, out_dir.path_join("game_over.png"))
	var state: GameState = main.get_state()
	print("capture: jumps=%d score=%d cause=%s" % [state.jump_count, state.score(), state.end_cause])
	quit(await _check_restart(viewport, main))


## One tap after game over must start a fresh run.
func _check_restart(viewport: SubViewport, main: Main) -> int:
	_click(viewport, main, main.get_state().frog_position)
	await _wait(SETTLE_SECONDS)
	var state: GameState = main.get_state()
	if state.is_over or state.jump_count != 0:
		printerr("capture: restart failed (over=%s, jumps=%d)" % [state.is_over, state.jump_count])
		return 1
	print("capture: restart ok")
	return 0


func _make_viewport() -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width")),
		int(ProjectSettings.get_setting("display/window/size/viewport_height"))
	)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	return viewport


func _play_jumps(viewport: SubViewport, main: Main, jumps: int) -> void:
	for i: int in jumps:
		var state: GameState = main.get_state()
		if state.is_over:
			return
		var target: LeafData = _pick_forward_leaf(state)
		if target == null:
			return
		_click(viewport, main, target.position)
		await _wait(SETTLE_SECONDS)


func _wait_for_game_over(main: Main) -> void:
	Engine.time_scale = FAST_FORWARD
	var deadline: int = Time.get_ticks_msec() + int(GAME_OVER_TIMEOUT_SECONDS * 1000.0)
	while not main.get_state().is_over and Time.get_ticks_msec() < deadline:
		await process_frame
	Engine.time_scale = 1.0
	if not main.get_state().is_over:
		printerr("capture: no game over within %.0f s" % GAME_OVER_TIMEOUT_SECONDS)
	await _wait(SETTLE_SECONDS)


## Furthest reachable safe leaf, else any reachable leaf.
static func _pick_forward_leaf(state: GameState) -> LeafData:
	var best: LeafData = null
	for leaf: LeafData in state.leaves:
		if not state.can_jump_to(leaf.id):
			continue
		var better_type: bool = best != null and best.cracked and not leaf.cracked
		var same_type_further: bool = best != null and best.cracked == leaf.cracked and leaf.position.y > best.position.y
		if best == null or better_type or same_type_further:
			best = leaf
	return best


static func _click(viewport: SubViewport, main: Main, field_position: Vector2) -> void:
	var screen: Vector2 = main.get_viewport().get_canvas_transform() * main.field_to_world(field_position)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = screen
		event.global_position = screen
		viewport.push_input(event, true)


## Forces a draw instead of awaiting frame_post_draw: macOS stops drawing a hidden window.
func _save(viewport: SubViewport, path: String) -> void:
	RenderingServer.force_draw(false)
	var error: Error = viewport.get_texture().get_image().save_png(path)
	if error != OK:
		printerr("capture: cannot save %s: %s" % [path, error_string(error)])
	else:
		print("capture: saved %s" % path)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


static func _parse_options(args: PackedStringArray) -> Dictionary:
	var options: Dictionary = {}
	for arg: String in args:
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
