extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const INPUT_COOLDOWN_MS := 180
const BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_well.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var right_portrait: TextureRect = %RightPortrait
@onready var objective_label: Label = %ObjectiveLabel
@onready var friend_name_label: Label = %FriendNameLabel
@onready var friend_note_label: Label = %FriendNoteLabel
@onready var status_label: Label = %StatusLabel
@onready var to_square_button: Button = %ToSquareButton
@onready var talk_button: Button = %TalkButton

var _intro_lines: Array[String] = []
var _intro_index: int = -1
var _intro_running: bool = false
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_apply_background_texture()
	_apply_player_portrait()
	_apply_friend_portrait()
	_refresh_labels()
	_refresh_ui()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _refresh_labels() -> void:
	var player_name: String = _get_player_display_name()
	var friend_name: String = _get_childhood_friend_name()

	friend_name_label.text = "幼馴染: %s" % friend_name
	if _is_player_riku():
		friend_note_label.text = "%sが先に来て、%sをやわらかく急かしている。" % [friend_name, player_name]
	else:
		friend_note_label.text = "%sが腕を組み、%sをぶっきらぼうに急かしている。" % [friend_name, player_name]


func _refresh_ui() -> void:
	_update_objective()
	if _intro_running:
		to_square_button.disabled = true
		talk_button.disabled = false
		talk_button.text = "次へ"
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		talk_button.grab_focus()
		return

	if not _get_flag("start_event_done"):
		_set_status_text("まだ広場へ行けない。先に幼馴染と合流しよう。")
		to_square_button.disabled = true
		talk_button.disabled = false
		talk_button.text = "幼馴染と合流する"
		talk_button.grab_focus()
		return

	_set_status_text("%sと合流した。広場へ行こう。" % _get_childhood_friend_name())
	to_square_button.disabled = false
	talk_button.disabled = false
	talk_button.text = "幼馴染と話す"
	to_square_button.grab_focus()


func _build_intro_lines() -> Array[String]:
	if _is_player_riku():
		return [
			"ナレーション: 今日は月あかりの収穫祭。家の前にも、もう祭りの灯りが揺れていた。",
			"ユナ: リク、やっと出てきた。広場はもう準備でばたばただよ。",
			"リク: そんなに急がなくても、祭りは逃げないって。",
			"ユナ: のんびりしてると手伝いそこねるよ。ほら、いこ。",
			"リク: わかった。じゃあ、まずは広場だね。",
		]

	return [
		"ナレーション: 今日は月あかりの収穫祭。家の前まで、祭りのざわめきが届いていた。",
		"トウマ: ミナ、遅い。広場が騒がしいんだ、さっさと行くぞ。",
		"ミナ: よーし、祭りの日は元気に動かなきゃ！",
		"トウマ: 元気なのはいいが、空回りはするな。まずは広場だ。",
		"ミナ: うん、広場で何が起きてるか見に行こう！",
	]


func _get_revisit_line() -> String:
	if _is_player_riku():
		return "ユナ: 広場、まだばたばたしてるよ。のんびりしすぎる前に戻ろう？"
	return "トウマ: まだ広場の話が終わってない。寄り道はほどほどにしろ。"


func _start_intro_event() -> void:
	_intro_lines = _build_intro_lines()
	_intro_index = 0
	_intro_running = true
	_set_status_text(_intro_lines[_intro_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	_refresh_ui()


func _advance_intro_event() -> void:
	if not _intro_running:
		return

	_intro_index += 1
	if _intro_index >= _intro_lines.size():
		_finish_intro_event()
		return

	_set_status_text(_intro_lines[_intro_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	_refresh_ui()


func _finish_intro_event() -> void:
	_intro_running = false
	_intro_lines.clear()
	_intro_index = -1
	_set_flag("start_event_done", true)
	_set_status_text("%sと合流した。広場へ行こう。" % _get_childhood_friend_name())
	_refresh_ui()


func _on_to_square_button_pressed() -> void:
	if not _consume_press():
		return
	if _intro_running:
		return

	var error := get_tree().change_scene_to_file(SQUARE_SCENE_PATH)
	if error != OK:
		push_warning("[HomeFront] Failed to open Square.tscn")


func _on_talk_button_pressed() -> void:
	if not _consume_press():
		return
	if _intro_running:
		_advance_intro_event()
		return

	if not _get_flag("start_event_done"):
		_start_intro_event()
		return

	_set_status_text(_get_revisit_line())
	talk_button.grab_focus()


func _update_objective() -> void:
	var game_state := _get_game_state()
	if game_state == null:
		objective_label.text = "目的: 幼馴染と合流しよう"
		return
	objective_label.text = str(game_state.call("get_current_objective_text"))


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


func _is_player_riku() -> bool:
	var game_state := _get_game_state()
	if game_state == null:
		return true
	return bool(game_state.call("is_player_riku"))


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


func _apply_player_portrait() -> void:
	if left_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(left_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_player_display_name())
	left_portrait.texture = portrait
	left_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _apply_friend_portrait() -> void:
	if right_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(right_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_childhood_friend_name())
	right_portrait.texture = portrait
	right_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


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
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)
		return
	if _line_starts_with_speaker(line_text, "ナレーション"):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		return
	_set_portrait_active_side(fallback_side)


func _set_portrait_active_side(side: String) -> void:
	_set_portrait_modulate(left_portrait, side == CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
	_set_portrait_modulate(right_portrait, side == CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _set_portrait_modulate(portrait_rect: TextureRect, is_active: bool) -> void:
	if portrait_rect == null or not portrait_rect.visible or portrait_rect.texture == null:
		return
	portrait_rect.modulate = ACTIVE_PORTRAIT_MODULATE if is_active else INACTIVE_PORTRAIT_MODULATE


func _line_starts_with_speaker(line_text: String, speaker_name: String) -> bool:
	return (
		line_text.begins_with("%s:" % speaker_name)
		or line_text.begins_with("%s：" % speaker_name)
	)
