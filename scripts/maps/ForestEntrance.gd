extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const FOREST_DEEP_SCENE_PATH := "res://scenes/maps/ForestDeep.tscn"
const INPUT_COOLDOWN_MS := 180
const FOREST_ENTRANCE_BACKGROUND_PATH := "res://assets/images/backgrounds/bg_forest_entrance.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)
const NPC_SPEAKER_NAME := "ポポル"

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var companion_portrait: TextureRect = %CompanionPortrait
@onready var portrait_texture: TextureRect = %PortraitTexture
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var popol_note_label: Label = %NpcNoteLabel
@onready var gather_button: Button = %GatherButton
@onready var deep_button: Button = %DeepButton
@onready var back_button: Button = %BackButton

var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_apply_background_texture()
	_apply_player_portrait()
	_apply_friend_portrait()
	_apply_npc_portrait(NPC_SPEAKER_NAME)
	deep_button.visible = false
	deep_button.disabled = true
	_update_status()
	if gather_button.visible:
		gather_button.grab_focus()
	else:
		back_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_gather_button_pressed() -> void:
	if not _consume_press():
		return
	if not gather_button.visible:
		_set_status_text("今は先へ進む必要がない。")
		return

	if _is_forest_path_open():
		var error := get_tree().change_scene_to_file(FOREST_DEEP_SCENE_PATH)
		if error != OK:
			push_warning("[ForestEntrance] Failed to open ForestDeep.tscn")
		return

	_set_status_text("まだ森へ行く理由がない。")


func _on_deep_button_pressed() -> void:
	if not _consume_press():
		return
	_set_status_text("先へ進むなら左のボタンを使おう。")


func _on_back_button_pressed() -> void:
	if not _consume_press():
		return

	var error := get_tree().change_scene_to_file(SQUARE_SCENE_PATH)
	if error != OK:
		push_warning("[ForestEntrance] Failed to open Square.tscn")


func _update_status() -> void:
	_apply_background_texture()
	objective_label.text = _get_objective_text()
	if _is_flower_stage():
		_set_status_text("森の入口だ。月あかりの届く奥へ進もう。")
		popol_note_label.text = "入口の先には、月見花の気配が静かに続いている。"
	elif _has_pending_moss_search():
		_set_status_text("森の入口だ。光ゴケを探しに、先へ進もう。")
		popol_note_label.text = "石かげの先から、やわらかな光がうっすら漏れている。"
	elif _get_flag("flower_obtained"):
		_set_status_text("月見花は迎えた。広場へ戻ろう。")
		popol_note_label.text = "森の空気は落ち着き、帰り道をそっと照らしている。"
	elif _get_flag("moss_obtained"):
		_set_status_text("光ゴケは確保した。広場へ戻ろう。")
		popol_note_label.text = "森の灯りは静かに揺れ、もう十分だと告げている。"
	else:
		_set_status_text("まだ森へ行く理由がない。")
		popol_note_label.text = "森の入口は静かだが、奥から小さな気配がする。"

	gather_button.visible = _is_forest_path_open()
	gather_button.disabled = false
	gather_button.text = "先へ進む"


func _get_game_state() -> Node:
	return get_node_or_null("/root/GameState")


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


func _get_objective_text() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "目的: 広場へ戻ろう"
	return str(game_state.call("get_current_objective_text"))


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


func _consume_press() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_input_msec < INPUT_COOLDOWN_MS:
		return false
	_last_input_msec = now
	return true


func _apply_background_texture() -> void:
	if background_texture == null:
		return
	background_texture.texture = TEXTURE_LOAD_HELPER.load_texture_from_res(FOREST_ENTRANCE_BACKGROUND_PATH)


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


func _has_pending_moss_search() -> bool:
	return (
		_get_flag("moss_hint_heard")
		and not _get_flag("moss_obtained")
		and not _get_flag("moss_delivered")
	)


func _is_flower_stage() -> bool:
	return _get_flag("flower_problem_heard") and not _get_flag("flower_obtained")


func _is_forest_path_open() -> bool:
	return _has_pending_moss_search() or _is_flower_stage()
