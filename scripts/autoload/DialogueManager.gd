extends Node

signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String)

const DIALOGUE_BOX_SCENE_PATH := "res://scenes/ui/DialogueBox.tscn"
const PLAYER_RIKU := "riku"
const PLAYER_MINA := "mina"

# ここに dialogue_id ごとの会話を足していく想定。
# speaker_key / variants を使うと主人公差分を増やしやすい。
const DIALOGUES := {
	"character_select_preview": {
		"lines": [
			{
				"speaker": "ナレーション",
				"text": "今夜は、年に一度の月あかりの収穫祭。",
			},
			{
				"speaker_key": "player",
				"variants": {
					PLAYER_RIKU: "{player_name}は家の前で夜風を吸い込み、祭りの始まりを待っていた。",
					PLAYER_MINA: "{player_name}は家の前で夜風を吸い込み、祭りの灯りを見つめていた。",
				},
			},
			{
				"speaker_key": "friend",
				"variants": {
					PLAYER_RIKU: "{friend_name}「広場が慌ただしいね。何か手伝えることがあるかも」",
					PLAYER_MINA: "{friend_name}「広場が慌ただしいな。何か手伝えることがあるかも」",
				},
			},
			{
				"speaker_key": "player",
				"text": "{player_name}「うん。祭りが始まる前に、村を見て回ろう」",
			},
		],
	},
}

var _dialogue_box: Node = null
var _current_dialogue_id: String = ""
var _current_lines: Array[Dictionary] = []
var _current_line_index: int = -1
var _finish_callback: Callable = Callable()


func _ready() -> void:
	var game_state := _get_game_state()
	if game_state == null or not game_state.has_signal("game_reset"):
		return
	var reset_callable := Callable(self, "reset_dialogue_state")
	if not game_state.is_connected("game_reset", reset_callable):
		game_state.connect("game_reset", reset_callable)


func is_dialogue_running() -> bool:
	return not _current_dialogue_id.is_empty()


func show_message(speaker_name: String, text: String, finish_callback: Callable = Callable()) -> bool:
	var dialogue_data := {
		"lines": [
			{
				"speaker": speaker_name,
				"text": text,
			},
		],
	}
	return start_dialogue_data("single_message", dialogue_data, finish_callback)


func start_dialogue(dialogue_id: String, finish_callback: Callable = Callable()) -> bool:
	if not DIALOGUES.has(dialogue_id):
		push_warning("[DialogueManager] Unknown dialogue id: %s" % dialogue_id)
		return false
	if is_dialogue_running():
		print("[DialogueManager] Dialogue is already running: %s" % _current_dialogue_id)
		return false

	var dialogue_data: Dictionary = DIALOGUES[dialogue_id]
	return start_dialogue_data(dialogue_id, dialogue_data, finish_callback)


func start_dialogue_data(dialogue_id: String, dialogue_data: Dictionary, finish_callback: Callable = Callable()) -> bool:
	if is_dialogue_running():
		print("[DialogueManager] Dialogue is already running: %s" % _current_dialogue_id)
		return false

	_current_lines = _build_resolved_lines(dialogue_data)
	if _current_lines.is_empty():
		print("[DialogueManager] Dialogue has no lines: %s" % dialogue_id)
		return false

	_current_dialogue_id = dialogue_id
	_current_line_index = -1
	_finish_callback = finish_callback
	_ensure_dialogue_box()

	if _dialogue_box == null:
		_print_fallback_dialogue()
		_finish_current_dialogue()
		return true

	print("[DialogueManager] Start dialogue: %s" % dialogue_id)
	dialogue_started.emit(dialogue_id)
	if _dialogue_box.has_method("open_box"):
		_dialogue_box.call("open_box")
	_show_next_line()
	return true


func reset_dialogue_state() -> void:
	_current_dialogue_id = ""
	_current_lines.clear()
	_current_line_index = -1
	_finish_callback = Callable()
	if _dialogue_box != null:
		if _dialogue_box.has_method("close_box"):
			_dialogue_box.call("close_box")
		if is_instance_valid(_dialogue_box):
			_dialogue_box.queue_free()
	_dialogue_box = null


func get_dialogue_definition(dialogue_id: String) -> Dictionary:
	if not DIALOGUES.has(dialogue_id):
		return {}
	return DIALOGUES[dialogue_id].duplicate(true)


func _show_next_line() -> void:
	_current_line_index += 1
	if _current_line_index >= _current_lines.size():
		_finish_current_dialogue()
		return

	var line_data: Dictionary = _current_lines[_current_line_index]
	if _dialogue_box != null and _dialogue_box.has_method("set_line"):
		_dialogue_box.call("set_line", line_data)
	else:
		_finish_current_dialogue()


func _finish_current_dialogue() -> void:
	var finished_dialogue_id: String = _current_dialogue_id
	_current_dialogue_id = ""
	_current_lines.clear()
	_current_line_index = -1

	if _dialogue_box != null and _dialogue_box.has_method("close_box"):
		_dialogue_box.call("close_box")

	var callback: Callable = _finish_callback
	_finish_callback = Callable()
	if callback.is_valid():
		callback.call()

	if not finished_dialogue_id.is_empty():
		print("[DialogueManager] Finish dialogue: %s" % finished_dialogue_id)
		dialogue_finished.emit(finished_dialogue_id)


func _ensure_dialogue_box() -> void:
	if is_instance_valid(_dialogue_box):
		return

	var loaded_resource: Resource = load(DIALOGUE_BOX_SCENE_PATH)
	if loaded_resource == null or not loaded_resource is PackedScene:
		push_warning("[DialogueManager] Failed to load DialogueBox.tscn")
		_dialogue_box = null
		return

	var dialogue_scene: PackedScene = loaded_resource
	_dialogue_box = dialogue_scene.instantiate()
	var root: Window = get_tree().root
	if root == null:
		push_warning("[DialogueManager] Scene tree root is not available.")
		_dialogue_box = null
		return

	root.add_child(_dialogue_box)
	var advance_callable := Callable(self, "_on_advance_requested")
	if _dialogue_box.has_signal("advance_requested") and not _dialogue_box.is_connected("advance_requested", advance_callable):
		_dialogue_box.connect("advance_requested", advance_callable)


func _build_resolved_lines(dialogue_data: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw_lines: Array = []
	if dialogue_data.has("lines") and dialogue_data["lines"] is Array:
		raw_lines = dialogue_data["lines"]

	for raw_line in raw_lines:
		if not raw_line is Dictionary:
			continue

		var line_data: Dictionary = raw_line
		var resolved_text: String = _resolve_line_text(line_data)
		if resolved_text.is_empty():
			continue

		result.append({
			"speaker_name": _resolve_speaker_name(line_data),
			"text": resolved_text,
		})

	return result


func _resolve_speaker_name(line_data: Dictionary) -> String:
	if line_data.has("speaker"):
		return str(line_data["speaker"])

	var speaker_key: String = ""
	if line_data.has("speaker_key"):
		speaker_key = str(line_data["speaker_key"])

	match speaker_key:
		"player":
			return _get_player_display_name()
		"friend":
			return _get_childhood_friend_name()
		_:
			return ""


func _resolve_line_text(line_data: Dictionary) -> String:
	var resolved_text: String = ""
	if line_data.has("text"):
		resolved_text = str(line_data["text"])
	elif line_data.has("variants") and line_data["variants"] is Dictionary:
		var variants: Dictionary = line_data["variants"]
		var player_type: String = _get_player_type()
		if variants.has(player_type):
			resolved_text = str(variants[player_type])
		elif variants.has("default"):
			resolved_text = str(variants["default"])

	return _apply_placeholders(resolved_text)


func _apply_placeholders(text: String) -> String:
	var replaced_text := text
	replaced_text = replaced_text.replace("{player_name}", _get_player_display_name())
	replaced_text = replaced_text.replace("{friend_name}", _get_childhood_friend_name())
	return replaced_text


func _print_fallback_dialogue() -> void:
	for line_data in _current_lines:
		var speaker_name: String = ""
		var text: String = ""
		if line_data.has("speaker_name"):
			speaker_name = str(line_data["speaker_name"])
		if line_data.has("text"):
			text = str(line_data["text"])
		print("[DialogueFallback][%s] %s" % [speaker_name, text])


func _on_advance_requested() -> void:
	if not is_dialogue_running():
		return
	_show_next_line()


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _get_player_type() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return PLAYER_RIKU
	return str(game_state.get("player_type"))


func _get_player_display_name() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "リク"
	if game_state.has_method("get_player_display_name"):
		return str(game_state.call("get_player_display_name"))
	return "リク"


func _get_childhood_friend_name() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "ユナ"
	if game_state.has_method("get_childhood_friend_name"):
		return str(game_state.call("get_childhood_friend_name"))
	return "ユナ"
