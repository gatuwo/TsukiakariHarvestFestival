extends Control

const SQUARE_SCENE_PATH := "res://scenes/maps/Square.tscn"
const FOREST_ENTRANCE_SCENE_PATH := "res://scenes/maps/ForestEntrance.tscn"
const INPUT_COOLDOWN_MS := 180
const GLOW_MOSS_BACKGROUND_PATH := "res://assets/images/backgrounds/bg_forest_glow_moss.png"
const MOONFLOWER_BACKGROUND_PATH := "res://assets/images/backgrounds/bg_forest_moonflower.png"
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
@onready var flower_button: Button = %FlowerButton
@onready var entrance_button: Button = %EntranceButton
@onready var square_button: Button = %SquareButton

var _sequence_lines: Array[String] = []
var _sequence_index: int = -1
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_update_background_texture()
	_apply_player_portrait()
	_apply_friend_portrait()
	_apply_npc_portrait(NPC_SPEAKER_NAME)
	_update_status()
	flower_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_flower_button_pressed() -> void:
	if not _consume_press():
		return
	if _sequence_lines.is_empty():
		if _is_flower_stage():
			_sequence_lines = [
				"ナレーション: 森の奥の月あかりが差す場所に、白く淡い花がひっそり揺れていた。",
				"ポポル: みつけたね。それは月見花。大樹がよろこぶ、やわらかな花だよ。",
				"ポポル: 村と森は、お祭りの夜だけもっと近くなるの。花も今夜はここで待ってたんだ。",
				"ナレーション: そっと摘むと、花びらは月光を含んでやさしく光った。",
			]
			_sequence_index = 0
			entrance_button.disabled = true
			square_button.disabled = true
			flower_button.text = "次へ"
			_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
			return
		if _get_flag("flower_obtained"):
			_set_status_text("ポポル: 月見花は迎えられたよ。村へ戻って、夜をつないであげて。")
			return
		if _is_glow_moss_stage():
			_sequence_lines = [
				"ナレーション: 木々の影のあいだに、やわらかく光るコケがひっそり広がっている。",
				"ポポル: ……やさしく、やさしく。森の灯りは驚かせないでね。",
				"ナレーション: そっと摘むと、光ゴケはするりと手の中に収まった。これならランタンに使えそうだ。",
			]
			_sequence_index = 0
			entrance_button.disabled = true
			square_button.disabled = true
			flower_button.text = "次へ"
			_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
			return
		if _get_flag("moss_obtained"):
			_set_status_text("ポポル: 光ゴケはもう持っていくぶんがあるよ。")
			return
		_set_status_text("まだ森の奥へ来る理由がない。")
		return

	_sequence_index += 1
	if _sequence_index >= _sequence_lines.size():
		if _is_flower_stage():
			var flower_item_id := _get_moon_flower_item_id()
			if not _has_item(flower_item_id):
				_add_item(flower_item_id)
			_set_flag("flower_obtained", true)
		elif _is_glow_moss_stage():
			var moss_item_id := _get_glow_moss_item_id()
			if not _has_item(moss_item_id):
				_add_item(moss_item_id)
			_set_flag("moss_obtained", true)
		_sequence_lines.clear()
		_sequence_index = -1
		flower_button.text = "調べる"
		entrance_button.disabled = false
		square_button.disabled = false
		_update_status()
		return

	_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)


func _on_entrance_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_lines.is_empty():
		return
	var error := get_tree().change_scene_to_file(FOREST_ENTRANCE_SCENE_PATH)
	if error != OK:
		push_warning("[ForestDeep] Failed to open ForestEntrance.tscn")


func _on_square_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_lines.is_empty():
		return
	var error := get_tree().change_scene_to_file(SQUARE_SCENE_PATH)
	if error != OK:
		push_warning("[ForestDeep] Failed to open Square.tscn")


func _update_status() -> void:
	objective_label.text = _get_objective_text()
	_update_background_texture()
	if _is_flower_stage():
		_set_status_text("月あかりの差す場所に、月見花が咲いている気配がある。")
		popol_note_label.text = "森の奥は静かだが、どこか歓迎されているような空気がある。"
		flower_button.text = "月見花を調べる"
	elif _get_flag("flower_obtained"):
		_set_status_text("月見花を迎えた。広場へ戻れば祭りの支度が整う。")
		popol_note_label.text = "小さな気配が、森の奥で満足そうに揺れている。"
		flower_button.text = "月見花を調べる"
	elif _is_glow_moss_stage():
		_set_status_text("森の奥に、光ゴケのやわらかな明かりが見える。")
		popol_note_label.text = "木々の根元に、そっと触れれば摘めそうな光が揺れている。"
		flower_button.text = "光ゴケを調べる"
	elif _get_flag("moss_obtained"):
		_set_status_text("光ゴケを確保した。森の入口を通って広場へ戻ろう。")
		popol_note_label.text = "小さな気配が、灯りはもう足りると告げている。"
		flower_button.text = "光ゴケを調べる"
	else:
		_set_status_text("まだ森の奥へ来る理由がない。")
		popol_note_label.text = "森の気配は深く静かで、今はただ見守っている。"
		flower_button.text = "調べる"


func _update_background_texture() -> void:
	if background_texture == null:
		return

	var texture_path := GLOW_MOSS_BACKGROUND_PATH
	if _is_flower_stage() or _get_flag("flower_obtained"):
		texture_path = MOONFLOWER_BACKGROUND_PATH

	background_texture.texture = TEXTURE_LOAD_HELPER.load_texture_from_res(texture_path)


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


func _get_moon_flower_item_id() -> String:
	var inventory := _get_inventory()
	if inventory == null:
		return "moon_flower"
	return str(inventory.get("ITEM_MOON_FLOWER"))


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


func _is_glow_moss_stage() -> bool:
	return (
		_get_flag("moss_hint_heard")
		and not _get_flag("moss_obtained")
		and not _get_flag("moss_delivered")
	)


func _is_flower_stage() -> bool:
	return _get_flag("flower_problem_heard") and not _get_flag("flower_obtained")


func _consume_press() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_input_msec < INPUT_COOLDOWN_MS:
		return false
	_last_input_msec = now
	return true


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
