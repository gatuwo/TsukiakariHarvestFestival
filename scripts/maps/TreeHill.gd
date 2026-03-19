extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const ENDING_SCENE_PATH := "res://scenes/maps/Ending.tscn"
const INPUT_COOLDOWN_MS := 180
const BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_tree_hill.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var right_portrait: TextureRect = %RightPortrait
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var scene_note_label: Label = %FestivalNoteLabel
@onready var back_button: Button = %BackButton
@onready var announcement_texture: TextureRect = $AnnouncementTexture
@onready var fade_overlay: ColorRect = $FadeOverlay

var _festival_lines: Array[String] = []
var _festival_index: int = -1
var _festival_finished: bool = false
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_apply_background_texture()
	_apply_player_portrait()
	_apply_right_portrait(_get_childhood_friend_name())
	_play_fade_in()
	_update_status()
	back_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_back_button_pressed() -> void:
	if not _consume_press():
		return
	if _get_flag("festival_ready") and not _get_flag("ending_done"):
		if _festival_finished:
			var ending_error := get_tree().change_scene_to_file(ENDING_SCENE_PATH)
			if ending_error != OK:
				push_warning("[TreeHill] Failed to open Ending.tscn")
			return
		_advance_or_start_festival()
		return

	var error := get_tree().change_scene_to_file(SQUARE_SCENE_PATH)
	if error != OK:
		push_warning("[TreeHill] Failed to open Square.tscn")


func _advance_or_start_festival() -> void:
	if _festival_lines.is_empty():
		announcement_texture.visible = false
		_festival_finished = false
		_festival_lines = [
			"ナレーション: 大樹の丘には村のみんなが集まり、月あかりを待っていた。",
			"ロアン: 今年の月見花を、ここに。どうか今夜も、村と森をやさしく結んでおくれ。",
			"ナレーション: 月見花が供えられると、丘を渡る風がすこしだけ甘く香った。",
			"ハルトン: よし……今宵の始まりを告げよう。",
			"ナレーション: 鐘が高く澄んで鳴り、村じゅうのランタンに灯りがともる。",
			"ナレーション: 大樹は月光を受けて、やわらかく光りだした。",
			"ハルトン: 月あかりの収穫祭、始まりだ。",
		]
		_festival_index = 0
		back_button.text = "次へ"
		_set_status_text(_festival_lines[_festival_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		return

	_festival_index += 1
	if _festival_index >= _festival_lines.size():
		_festival_lines.clear()
		_festival_index = -1
		_festival_finished = true
		announcement_texture.visible = true
		_set_status_text("ナレーション: 月あかりの収穫祭が始まる。", CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		scene_note_label.text = "鐘と灯りが丘いっぱいに広がり、夜がやさしく開いていく。"
		back_button.text = "エンディングへ"
		return

	_set_status_text(_festival_lines[_festival_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)


func _update_status() -> void:
	objective_label.text = _get_objective_text()
	announcement_texture.visible = false
	if _get_flag("ending_done"):
		_set_status_text("祭りはすでに始まっている。丘には穏やかな光が残っている。")
		scene_note_label.text = "大樹のまわりには、祭りの余韻が静かに広がっている。"
		back_button.text = "広場へ戻る"
	elif _get_flag("festival_ready"):
		_set_status_text("準備は整った。ここで祭りを始めよう。")
		scene_note_label.text = "大樹の前に人々が集まり、祭りのはじまりを待っている。"
		back_button.text = "祭りを始める"
	else:
		_set_status_text("まだ祭りを始める準備が整っていない。")
		scene_note_label.text = "今は静かな丘だ。必要なものがそろってから来よう。"
		back_button.text = "広場へ戻る"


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


func _get_objective_text() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "目的: 祭りを始めよう"
	if _get_flag("festival_ready") and not _get_flag("ending_done"):
		return "目的: 祭りを始めよう"
	if _get_flag("ending_done"):
		return "目的: 祭りの余韻を見よう"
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


func _apply_player_portrait() -> void:
	if left_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(left_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_get_player_display_name())
	left_portrait.texture = portrait
	left_portrait.visible = portrait != null
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)


func _apply_right_portrait(speaker_name: String) -> void:
	if right_portrait == null:
		return
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(right_portrait)
	var portrait := CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(speaker_name)
	right_portrait.texture = portrait
	right_portrait.visible = portrait != null


func _set_status_text(text: String, fallback_side: String = CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT) -> void:
	status_label.text = text
	_update_portrait_focus_for_line(text, fallback_side)


func _update_portrait_focus_for_line(line_text: String, fallback_side: String) -> void:
	var player_name := _get_player_display_name()
	if _line_starts_with_speaker(line_text, player_name):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
		return
	if _line_starts_with_speaker(line_text, "ロアン"):
		_apply_right_portrait("ロアン")
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)
		return
	if _line_starts_with_speaker(line_text, "ハルトン"):
		_apply_right_portrait("ハルトン")
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT)
		return
	if _line_starts_with_speaker(line_text, _get_childhood_friend_name()):
		_apply_right_portrait(_get_childhood_friend_name())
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
