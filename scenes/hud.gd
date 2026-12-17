class_name Hud
extends CanvasLayer
## Score, best score, the first-jump hint and the game over overlay.

const CAUSE_TEXT: Dictionary[StringName, String] = {
	GameState.CAUSE_RADIUS_DEPLETED: "Your radius ran out",
	GameState.CAUSE_CRACKED_LEAF: "A cracked leaf took your last radius",
}
const UNKNOWN_CAUSE_TEXT: String = "Game over"
const NEW_BEST_TEXT: String = "New best!"

@onready var _score_label: Label = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _start_hint: Label = %StartHint
@onready var _game_over: Control = %GameOver
@onready var _cause_label: Label = %CauseLabel
@onready var _final_score_label: Label = %FinalScoreLabel
@onready var _new_best_label: Label = %NewBestLabel
@onready var _restart_hint: Label = %RestartHint


func show_playing(waiting_for_first_jump: bool) -> void:
	_game_over.visible = false
	_start_hint.visible = waiting_for_first_jump


func show_scores(score: int, best: int) -> void:
	_score_label.text = str(score)
	_best_label.text = "Best %d" % best


func show_game_over(cause: StringName, score: int, is_new_best: bool) -> void:
	_start_hint.visible = false
	_cause_label.text = CAUSE_TEXT.get(cause, UNKNOWN_CAUSE_TEXT)
	_final_score_label.text = str(score)
	_new_best_label.text = NEW_BEST_TEXT if is_new_best else ""
	_restart_hint.visible = false
	_game_over.visible = true


func set_restart_ready(is_ready: bool) -> void:
	_restart_hint.visible = is_ready
