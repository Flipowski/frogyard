class_name BestScoreStore
extends RefCounted
## Keeps the best score on disk (user://). Failures are reported, never fatal.

const PATH: String = "user://best_score.cfg"
const SECTION: String = "scores"
const KEY: String = "best"


static func load_best() -> int:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(PATH)
	if error == ERR_FILE_NOT_FOUND:
		return 0
	if error != OK:
		push_warning("Could not read best score from %s: %s" % [PATH, error_string(error)])
		return 0
	var value: Variant = config.get_value(SECTION, KEY, 0)
	if typeof(value) != TYPE_INT or int(value) < 0:
		push_warning("Ignoring invalid best score in %s: %s" % [PATH, value])
		return 0
	return int(value)


static func save_best(score: int) -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION, KEY, score)
	var error: Error = config.save(PATH)
	if error != OK:
		push_warning("Could not save best score to %s: %s" % [PATH, error_string(error)])
