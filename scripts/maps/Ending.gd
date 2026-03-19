extends Control

const TITLE_SCENE_PATH := "res://scenes/ui/Title.tscn"
const INPUT_COOLDOWN_MS := 180
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)

@onready var left_portrait: TextureRect = %LeftPortrait
@onready var right_portrait: TextureRect = %RightPortrait
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var partner_name_label: Label = %PartnerNameLabel
@onready var partner_note_label: Label = %PartnerNoteLabel
@onready var title_button: Button = %TitleButton
@onready var quit_button: Button = %QuitButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var _ending_lines: Array[String] = []
var _ending_index: int = -1
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_apply_player_portrait()
	_apply_partner_portrait()
	_play_fade_in()
	_update_status()
	title_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_title_button_pressed() -> void:
	if not _consume_press():
		return
	if not _get_flag("ending_done"):
		_advance_or_start_ending()
		return

	var error := get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	if error != OK:
		push_warning("[Ending] Failed to open Title.tscn")


func _on_quit_button_pressed() -> void:
	if not _consume_press():
		return
	if not _get_flag("ending_done"):
		return
	get_tree().quit()


func _advance_or_start_ending() -> void:
	if _ending_lines.is_empty():
		_ending_lines = _build_ending_lines()
		_ending_index = 0
		title_button.text = "次へ"
		quit_button.disabled = true
		_set_status_text(_ending_lines[_ending_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		return

	_ending_index += 1
	if _ending_index >= _ending_lines.size():
		var game_state := _get_game_state()
		if game_state != null and game_state.has_method("mark_ending_done"):
			game_state.call("mark_ending_done")
		else:
			_set_flag("ending_done", true)
		_update_status()
		title_button.grab_focus()
		return

	_set_status_text(_ending_lines[_ending_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)


func _build_ending_lines() -> Array[String]:
	if _is_player_riku():
		return [
			"リク: なんとか間に合ったね。祭りの灯りを見ると、ちゃんと報われた気がするよ。",
			"ユナ: ……うん。今日はちゃんと頼もしかった。ちょっとだけ見直したかも。",
			"ユナ: だからさ、もう少しだけいっしょに見てよ。今夜くらいは。",
		]

	return [
		"ミナ: やりきったー！ ここまで走り回ったかいがあったね。",
		"トウマ: ……まあ、よくやった。おまえが最後まで止まらなかったから、ちゃんと間に合ったしな。",
		"トウマ: ほら、祭りの間くらいはおとなしく隣にいろ。",
	]


func _update_status() -> void:
	objective_label.text = _get_objective_text()
	if _get_flag("ending_done"):
		_set_status_text("祭りの夜はまだ続いている。タイトルへ戻るか、そのまま終えることができる。")
		title_button.text = "タイトルへ戻る"
		quit_button.disabled = false
	else:
		_set_status_text("祭りのはじまりのあと、幼馴染とことばを交わす。")
		title_button.text = "会話を見る"
		quit_button.disabled = true

	if _is_player_riku():
		partner_name_label.text = "幼馴染: ユナ"
		partner_note_label.text = "ユナが少し照れながらも、やわらかく声をかけてくる。"
	else:
		partner_name_label.text = "幼馴染: トウマ"
		partner_note_label.text = "トウマがぶっきらぼうに、でもどこかやさしく立っている。"


func _play_fade_in() -> void:
	fade_overlay.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(fade_overlay, "modulate:a", 0.0, 0.45)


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


func _is_player_riku() -> bool:
	var game_state := _get_game_state()
	if game_state == null:
		return true
	return bool(game_state.call("is_player_riku"))


func _get_objective_text() -> String:
	if _get_flag("ending_done"):
		return "目的: タイトルへ戻るか終了しよう"
	return "目的: 幼馴染と話そう"


func _consume_press() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_input_msec < INPUT_COOLDOWN_MS:
		return false
	_last_input_msec = now
	return true


func _apply_player_portrait() -> void:
	if left_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(left_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_player_display_name())
	left_portrait.texture = portrait
	left_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


func _apply_partner_portrait() -> void:
	if right_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(right_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_childhood_friend_name())
	right_portrait.texture = portrait
	right_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)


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


func _set_status_text(text: String, fallback_side: String = CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT) -> void:
	status_label.text = text
	_update_portrait_focus_for_line(text, fallback_side)


func _update_portrait_focus_for_line(line_text: String, fallback_side: String) -> void:
	var player_name := _get_player_display_name()
	var partner_name := _get_childhood_friend_name()
	if _line_starts_with_speaker(line_text, player_name):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
		return
	if _line_starts_with_speaker(line_text, partner_name):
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
