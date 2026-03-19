extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const INPUT_COOLDOWN_MS := 180
const BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_roan_house.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)
const NPC_SPEAKER_NAME := "ロアン"

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var companion_portrait: TextureRect = %CompanionPortrait
@onready var portrait_texture: TextureRect = %PortraitTexture
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var roan_note_label: Label = %NpcNoteLabel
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
		push_warning("[RoanFront] Failed to open Square.tscn")


func _start_scene_action() -> void:
	if _get_flag("flower_problem_heard") and not _get_flag("flower_obtained"):
		_start_sequence("flower_hint", [
			"ロアン: 月見花は大樹へのお供えに欠かせぬ花じゃ。今年はいつもの場所に咲いておらんでな。",
			"ロアン: 森の奥の、月あかりが差す場所を探してごらん。やさしく迎えれば、大樹もよろこぶ。",
		])
		return
	if _get_flag("flower_obtained"):
		_set_status_text("ロアン: 月見花を迎えられたか。それなら大樹の丘も、今夜をよろこぶじゃろう。")
		talk_button.grab_focus()
		return
	if _get_flag("moss_problem_heard") and not _get_flag("moss_hint_heard"):
		_start_sequence("moss_hint", [
			"ロアン: 光ゴケが足りぬとな。森の入口の石かげを、そっとのぞいてごらん。",
			"ロアン: 月の気配を吸って育つコケじゃ。森のものは、ていねいに扱うのだよ。",
		])
		return
	if _get_flag("moss_hint_heard"):
		_set_status_text("ロアン: 光ゴケは急がず、やさしく扱うことじゃ。")
		talk_button.grab_focus()
		return

	_set_status_text("ロアン: 祭りの日ほど、ゆっくり周りを見るのがよい。")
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
	if _sequence_kind == "moss_hint":
		_set_flag("moss_hint_heard", true)

	_sequence_kind = ""
	_sequence_lines.clear()
	_sequence_index = -1
	back_button.disabled = false
	talk_button.text = "ロアンと話す"
	_update_status()
	talk_button.grab_focus()


func _update_status() -> void:
	objective_label.text = _get_objective_text()
	if _get_flag("flower_obtained"):
		_set_status_text("ロアンの話どおり、月見花は森の奥にあった。")
		roan_note_label.text = "穏やかな老人。祭りと大樹のつながりを静かに見守っている。"
	elif _get_flag("flower_problem_heard"):
		_set_status_text("ロアンが月見花について知っていそうだ。")
		roan_note_label.text = "穏やかな老人。古い祭りの作法や大樹への供えに詳しい。"
	elif _get_flag("moss_hint_heard"):
		_set_status_text("ロアンから森の入口の石かげに光ゴケがあると聞いた。")
		roan_note_label.text = "穏やかな老人。古い村の習わしや森のことによく通じている。"
	elif _get_flag("moss_problem_heard"):
		_set_status_text("ロアンなら、森や光ゴケのことを知っていそうだ。")
		roan_note_label.text = "穏やかな老人。昔から祭りのことをよく知っている。"
	else:
		_set_status_text("ロアンの家の前は静かだ。")
		roan_note_label.text = "穏やかな老人。話すと何か含みのある助言をくれる。"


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
