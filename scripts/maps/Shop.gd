extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const INPUT_COOLDOWN_MS := 180
const BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_shop.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)
const NPC_SPEAKER_NAME := "マーニャ"

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var companion_portrait: TextureRect = %CompanionPortrait
@onready var portrait_texture: TextureRect = %PortraitTexture
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var marnya_note_label: Label = %NpcNoteLabel
@onready var talk_button: Button = %TalkButton
@onready var back_button: Button = %BackButton

var _sequence_lines: Array[String] = []
var _sequence_index: int = -1
var _sequence_kind: String = ""
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_apply_background_texture()
	_apply_player_portrait()
	_apply_friend_portrait()
	_apply_npc_portrait(NPC_SPEAKER_NAME)
	_update_status()
	talk_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_talk_button_pressed() -> void:
	if not _consume_press():
		return
	if _sequence_kind.is_empty():
		_start_scene_action()
	else:
		_advance_sequence()


func _on_back_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return

	var error := get_tree().change_scene_to_file(SQUARE_SCENE_PATH)
	if error != OK:
		push_warning("[Shop] Failed to open Square.tscn")


func _start_scene_action() -> void:
	if _get_flag("moss_obtained") and not _get_flag("moss_delivered"):
		_start_sequence("deliver_moss", _build_deliver_moss_lines())
		return
	if _get_flag("moss_delivered"):
		_set_status_text("マーニャ: 光ゴケは受け取ったよ。あとは月見花がそろえばばっちりさ。")
		talk_button.grab_focus()
		return
	if _get_flag("bell_fixed"):
		_set_status_text("マーニャ: 鐘は直ったけど、今度はランタン用の光ゴケが足りないんだって。")
		talk_button.grab_focus()
		return
	if _get_flag("rope_problem_heard") and not _get_flag("rope_obtained"):
		_start_sequence("get_rope", _build_rope_lines())
		return
	if _has_item(_get_hemp_rope_item_id()):
		_set_status_text("マーニャ: 麻ひもは渡したよ。あとは鍛冶屋で見てもらえば大丈夫。")
		talk_button.grab_focus()
		return

	_set_status_text("マーニャ: 祭りの日は細かいものがよく動くからねえ。必要な物が出たら、またおいで。")
	talk_button.grab_focus()


func _start_sequence(kind: String, lines: Array[String]) -> void:
	_sequence_kind = kind
	_sequence_lines = lines
	_sequence_index = 0
	back_button.disabled = true
	talk_button.text = "次へ"
	_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	talk_button.grab_focus()


func _advance_sequence() -> void:
	_sequence_index += 1
	if _sequence_index >= _sequence_lines.size():
		_finish_sequence()
		return
	_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	talk_button.grab_focus()


func _finish_sequence() -> void:
	if _sequence_kind == "get_rope":
		var rope_id := _get_hemp_rope_item_id()
		if not _has_item(rope_id):
			_add_item(rope_id)
		_set_flag("rope_obtained", true)
	elif _sequence_kind == "deliver_moss":
		var moss_id := _get_glow_moss_item_id()
		if _has_item(moss_id):
			_remove_item(moss_id)
		_set_flag("moss_delivered", true)
		_set_flag("flower_problem_heard", true)

	_sequence_kind = ""
	_sequence_lines.clear()
	_sequence_index = -1
	back_button.disabled = false
	talk_button.text = "マーニャと話す"
	_update_status()
	talk_button.grab_focus()


func _build_rope_lines() -> Array[String]:
	return [
		"マーニャ: あら、%s。鐘のひもが切れたって聞いたよ。" % _get_player_display_name(),
		"%s: うん。まずは丈夫なひもが必要なんだ。" % _get_player_display_name(),
		"マーニャ: それなら祭り用の麻ひもがあるよ。ゴルドに見てもらえば、鐘に合うように調整してくれるはずさ。",
	]


func _build_deliver_moss_lines() -> Array[String]:
	return [
		"%s: マーニャ、光ゴケを持ってきたよ。これで準備に使えそう？" % _get_player_display_name(),
		"マーニャ: 助かるよ。これでランタンの灯りは戻せるねえ。",
		"マーニャ: でも、まだ月見花が足りないんだ。次はその花を探さないとね。",
	]


func _update_status() -> void:
	objective_label.text = _get_objective_text()
	if _get_flag("moss_delivered"):
		_set_status_text("光ゴケは渡せた。次は月見花だ。")
		marnya_note_label.text = "世話焼きな雑貨屋。準備の抜けをすぐ見つける。"
	elif _has_item(_get_glow_moss_item_id()):
		_set_status_text("光ゴケを持っている。マーニャに渡そう。")
		marnya_note_label.text = "世話焼きな雑貨屋。ランタンの準備も担当している。"
	elif _get_flag("bell_fixed"):
		_set_status_text("鐘は直った。今度は光ゴケの準備が気になる。")
		marnya_note_label.text = "世話焼きな雑貨屋。祭りの不足品にいつも気がつく。"
	elif _has_item(_get_hemp_rope_item_id()):
		_set_status_text("麻ひもを持っている。鍛冶屋へ持っていこう。")
		marnya_note_label.text = "世話焼きな雑貨屋。必要な物をすぐ見つけてくれる。"
	elif _get_flag("rope_problem_heard"):
		_set_status_text("麻ひもの相談ができそうだ。マーニャに話しかけよう。")
		marnya_note_label.text = "世話焼きな雑貨屋。祭りの準備にも顔が広い。"
	else:
		_set_status_text("祭りの仕込みで店内もにぎやかだ。")
		marnya_note_label.text = "世話焼きな雑貨屋。近所の相談役でもある。"


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


func _get_inventory() -> Node:
	return get_node_or_null("/root/Inventory")


func _get_flag(flag_name: String) -> bool:
	var game_state := _get_game_state()
	if game_state == null:
		return false
	return bool(game_state.call("get_flag", flag_name))


func _set_flag(flag_name: String, value: bool) -> void:
	var game_state := _get_game_state()
	if game_state == null:
		return
	game_state.call("set_flag", flag_name, value)


func _get_player_display_name() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "リク"
	return str(game_state.call("get_player_display_name"))


func _get_childhood_friend_name() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "ユナ"
	return str(game_state.call("get_childhood_friend_name"))


func _get_objective_text() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "目的: 広場へ戻ろう"
	return str(game_state.call("get_current_objective_text"))


func _get_hemp_rope_item_id() -> String:
	var inventory := _get_inventory()
	if inventory == null:
		return "hemp_rope"
	return str(inventory.get("ITEM_HEMP_ROPE"))


func _get_glow_moss_item_id() -> String:
	var inventory := _get_inventory()
	if inventory == null:
		return "glow_moss"
	return str(inventory.get("ITEM_GLOW_MOSS"))


func _has_item(item_id: String) -> bool:
	var inventory := _get_inventory()
	if inventory == null:
		return false
	return bool(inventory.call("has_item", item_id, 1))


func _add_item(item_id: String) -> void:
	var inventory := _get_inventory()
	if inventory == null:
		return
	inventory.call("add_item", item_id, 1)


func _remove_item(item_id: String) -> void:
	var inventory := _get_inventory()
	if inventory == null:
		return
	inventory.call("remove_item", item_id, 1)


func _consume_press() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_input_msec < INPUT_COOLDOWN_MS:
		return false
	_last_input_msec = now
	return true


func _apply_background_texture() -> void:
	if background_texture == null:
		return
	background_texture.texture = TEXTURE_LOAD_HELPER.load_texture_from_res(BACKGROUND_TEXTURE_PATH)


func _apply_npc_portrait(speaker_name: String) -> void:
	if portrait_texture == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(portrait_texture)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(speaker_name)
	portrait_texture.texture = portrait
	portrait_texture.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _apply_player_portrait() -> void:
	if left_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(left_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_player_display_name())
	left_portrait.texture = portrait
	left_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _apply_friend_portrait() -> void:
	if companion_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(companion_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_childhood_friend_name())
	companion_portrait.texture = portrait
	companion_portrait.visible = portrait != null
	companion_portrait.modulate = INACTIVE_PORTRAIT_MODULATE


func _set_status_text(text: String, fallback_side: String = CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT) -> void:
	status_label.text = text
	_update_portrait_focus_for_line(text, fallback_side)


func _update_portrait_focus_for_line(line_text: String, fallback_side: String) -> void:
	var player_name := _get_player_display_name()
	var friend_name := _get_childhood_friend_name()
	if _line_starts_with_speaker(line_text, player_name):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
		return
	if _line_starts_with_speaker(line_text, friend_name):
		_set_portrait_active_side("companion")
		return
	if _line_starts_with_speaker(line_text, NPC_SPEAKER_NAME):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)
		return
	if _line_starts_with_speaker(line_text, "ナレーション"):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		return
	_set_portrait_active_side(fallback_side)


func _set_portrait_active_side(side: String) -> void:
	_set_portrait_modulate(left_portrait, side == CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
	_set_portrait_modulate(companion_portrait, side == "companion")
	_set_portrait_modulate(portrait_texture, side == CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _set_portrait_modulate(portrait_rect: TextureRect, is_active: bool) -> void:
	if portrait_rect == null or not portrait_rect.visible or portrait_rect.texture == null:
		return
	portrait_rect.modulate = ACTIVE_PORTRAIT_MODULATE if is_active else INACTIVE_PORTRAIT_MODULATE


func _line_starts_with_speaker(line_text: String, speaker_name: String) -> bool:
	return (
		line_text.begins_with("%s:" % speaker_name)
		or line_text.begins_with("%s：" % speaker_name)
	)
