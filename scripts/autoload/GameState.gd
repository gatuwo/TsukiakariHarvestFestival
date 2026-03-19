extends Node

signal game_reset
signal player_type_changed(new_player_type: String)
signal flag_changed(flag_name: String, value: bool)
signal festival_ready_changed(is_ready: bool)

const PLAYER_RIKU := "riku"
const PLAYER_MINA := "mina"

const PLAYER_DISPLAY_NAMES := {
	PLAYER_RIKU: "リク",
	PLAYER_MINA: "ミナ",
}

const CHILDHOOD_FRIEND_NAMES := {
	PLAYER_RIKU: "ユナ",
	PLAYER_MINA: "トウマ",
}

const FLAG_DEFAULTS := {
	"start_event_done": false,
	"rope_problem_heard": false,
	"rope_obtained": false,
	"bell_fixed": false,
	"moss_problem_heard": false,
	"moss_hint_heard": false,
	"moss_obtained": false,
	"moss_delivered": false,
	"flower_problem_heard": false,
	"flower_obtained": false,
	"festival_ready": false,
	"ending_done": false,
}

var player_type: String = PLAYER_RIKU
var _flags: Dictionary = {}


func _ready() -> void:
	reset_for_new_game()


func reset_for_new_game(default_player_type: String = PLAYER_RIKU) -> void:
	player_type = _normalize_player_type(default_player_type)
	_flags = FLAG_DEFAULTS.duplicate(true)
	_reset_inventory_if_available()
	print("[GameState] New game started. player_type=%s" % player_type)
	player_type_changed.emit(player_type)
	game_reset.emit()


func set_player_type(new_player_type: String) -> void:
	var normalized := _normalize_player_type(new_player_type)
	if player_type == normalized:
		return

	player_type = normalized
	print("[GameState] Player type changed to %s" % player_type)
	player_type_changed.emit(player_type)


func get_player_display_name() -> String:
	return PLAYER_DISPLAY_NAMES.get(player_type, "リク")


func get_childhood_friend_name() -> String:
	return CHILDHOOD_FRIEND_NAMES.get(player_type, "ユナ")


func is_player_riku() -> bool:
	return player_type == PLAYER_RIKU


func is_player_mina() -> bool:
	return player_type == PLAYER_MINA


func set_flag(flag_name: String, value: bool = true) -> void:
	if not FLAG_DEFAULTS.has(flag_name):
		push_warning("[GameState] Unknown flag: %s" % flag_name)
		return

	var previous_value: bool = _flags.get(flag_name, false)
	if previous_value == value:
		return

	_flags[flag_name] = value
	print("[GameState] Flag changed: %s=%s" % [flag_name, value])
	flag_changed.emit(flag_name, value)
	_refresh_festival_ready()


func get_flag(flag_name: String) -> bool:
	if not FLAG_DEFAULTS.has(flag_name):
		push_warning("[GameState] Unknown flag requested: %s" % flag_name)
		return false

	return _flags.get(flag_name, false)


func has_flag(flag_name: String) -> bool:
	return get_flag(flag_name)


func get_all_flags() -> Dictionary:
	return _flags.duplicate(true)


func get_story_snapshot() -> Dictionary:
	return {
		"player_type": player_type,
		"flags": get_all_flags(),
	}


func apply_story_snapshot(snapshot: Dictionary) -> void:
	var loaded_player_type: String = str(snapshot.get("player_type", PLAYER_RIKU))
	var loaded_flags: Dictionary = snapshot.get("flags", {})

	player_type = _normalize_player_type(loaded_player_type)
	_flags = FLAG_DEFAULTS.duplicate(true)
	for flag_name in loaded_flags.keys():
		if FLAG_DEFAULTS.has(flag_name):
			_flags[flag_name] = bool(loaded_flags[flag_name])

	_refresh_festival_ready()
	print("[GameState] Story snapshot applied.")
	player_type_changed.emit(player_type)
	game_reset.emit()


func is_next_goal_bell() -> bool:
	return get_flag("rope_problem_heard") and not get_flag("bell_fixed")


func is_next_goal_moss() -> bool:
	return get_flag("bell_fixed") and not get_flag("moss_delivered")


func is_next_goal_flower() -> bool:
	return get_flag("moss_delivered") and not get_flag("flower_obtained")


func can_start_festival() -> bool:
	return get_flag("festival_ready")


func can_show_ending() -> bool:
	return get_flag("festival_ready") and not get_flag("ending_done")


func get_current_objective_text() -> String:
	if get_flag("ending_done"):
		return "目的: 祭りの夜を見届けよう"
	if get_flag("festival_ready"):
		return "目的: 大樹の丘へ行こう"
	if is_festival_prepared():
		return "目的: 広場へ戻ろう"
	if get_flag("flower_problem_heard"):
		return "目的: 森の奥で月見花を探そう"
	if get_flag("moss_delivered"):
		return "目的: ロアンに月見花のことを聞こう"
	if get_flag("moss_obtained"):
		return "目的: マーニャに光ゴケを渡そう"
	if get_flag("moss_hint_heard"):
		return "目的: 森の入口で光ゴケを探そう"
	if get_flag("moss_problem_heard"):
		return "目的: ロアンに光ゴケのことを聞こう"
	if get_flag("bell_fixed"):
		return "目的: 広場で次の話を聞こう"
	if get_flag("rope_obtained"):
		return "目的: ゴルドに麻ひもを見せよう"
	if get_flag("rope_problem_heard"):
		return "目的: 麻ひもを探そう"
	if get_flag("start_event_done"):
		return "目的: 広場へ行こう"
	return "目的: 幼馴染と合流しよう"


func is_festival_prepared() -> bool:
	return (
		get_flag("bell_fixed")
		and get_flag("moss_delivered")
		and get_flag("flower_obtained")
	)


func mark_festival_ready() -> void:
	if not is_festival_prepared():
		print("[GameState] Festival is not prepared yet.")
		return
	set_flag("festival_ready", true)


func mark_festival_started() -> void:
	mark_festival_ready()
	print("[GameState] Festival start requested. ready=%s" % get_flag("festival_ready"))


func mark_ending_done() -> void:
	set_flag("ending_done", true)


func _refresh_festival_ready() -> void:
	var should_be_ready := is_festival_prepared()

	var current_value: bool = _flags.get("festival_ready", false)
	if should_be_ready:
		return
	if current_value == should_be_ready:
		return

	_flags["festival_ready"] = should_be_ready
	print("[GameState] Festival ready updated: %s" % should_be_ready)
	flag_changed.emit("festival_ready", should_be_ready)
	festival_ready_changed.emit(should_be_ready)


func _normalize_player_type(value: String) -> String:
	if value == PLAYER_MINA:
		return PLAYER_MINA
	return PLAYER_RIKU


func _reset_inventory_if_available() -> void:
	var inventory := get_node_or_null("/root/Inventory")
	if inventory == null:
		return
	if inventory.has_method("reset_inventory"):
		inventory.reset_inventory()
