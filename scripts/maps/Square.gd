extends Control

const HOME_FRONT_SCENE_PATH := "res://scenes/maps/HomeFront.tscn"
const SHOP_SCENE_PATH := "res://scenes/maps/Shop.tscn"
const BLACKSMITH_SCENE_PATH := "res://scenes/maps/Blacksmith.tscn"
const ROAN_FRONT_SCENE_PATH := "res://scenes/maps/RoanFront.tscn"
const FOREST_ENTRANCE_SCENE_PATH := "res://scenes/maps/ForestEntrance.tscn"
const TREE_HILL_SCENE_PATH := "res://scenes/maps/TreeHill.tscn"
const INPUT_COOLDOWN_MS := 180
const DAY_BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_square_day.png"
const FESTIVAL_BACKGROUND_TEXTURE_PATH := "res://assets/images/backgrounds/bg_square_festival_night.png"
const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")
const ACTIVE_PORTRAIT_MODULATE := Color(1, 1, 1, 0.97)
const INACTIVE_PORTRAIT_MODULATE := Color(0.62, 0.62, 0.7, 0.54)
const HARTON_SPEAKER_NAME := "ハルトン"

@onready var background_texture: TextureRect = $BackgroundTexture
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var companion_portrait: TextureRect = %CompanionPortrait
@onready var portrait_texture: TextureRect = %PortraitTexture
@onready var objective_label: Label = %ObjectiveLabel
@onready var status_label: Label = %StatusLabel
@onready var harton_button: Button = %HartonButton
@onready var villager_button: Button = %VillagerButton
@onready var home_button: Button = %HomeButton
@onready var shop_button: Button = %ShopButton
@onready var blacksmith_button: Button = %BlacksmithButton
@onready var roan_button: Button = %RoanButton
@onready var forest_button: Button = %ForestButton
@onready var tree_hill_button: Button = %TreeHillButton

var _sequence_lines: Array[String] = []
var _sequence_index: int = -1
var _sequence_kind: String = ""
var _last_input_msec: int = 0


func _ready() -> void:
	_play_bgm()
	_update_background_texture()
	_apply_player_portrait()
	_apply_friend_portrait()
	_apply_npc_portrait(HARTON_SPEAKER_NAME)
	_update_status_text()
	harton_button.grab_focus()


func _play_bgm() -> void:
	var bgm_manager := get_node_or_null("/root/BgmManager")
	if bgm_manager != null:
		bgm_manager.call("play_for_scene", scene_file_path)


func _on_harton_button_pressed() -> void:
	if not _consume_press():
		return
	_apply_npc_portrait(HARTON_SPEAKER_NAME)
	if _sequence_kind.is_empty():
		_start_harton_action()
	else:
		_advance_sequence()


func _on_villager_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	_hide_npc_portrait()
	_set_status_text("村人: 今日は朝から大さわぎだねえ。でも、だんだん祭りらしくなってきたよ。", CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
	villager_button.grab_focus()


func _on_home_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	_change_scene(HOME_FRONT_SCENE_PATH, "HomeFront")


func _on_shop_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	_change_scene(SHOP_SCENE_PATH, "Shop")


func _on_blacksmith_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	_change_scene(BLACKSMITH_SCENE_PATH, "Blacksmith")


func _on_roan_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	if not roan_button.visible:
		_set_status_text("今はロアンの家へ行く用事がない。")
		return
	if roan_button.disabled:
		_set_status_text("まだロアンに聞く段階ではない。")
		return
	_change_scene(ROAN_FRONT_SCENE_PATH, "RoanFront")


func _on_forest_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	if not forest_button.visible:
		_set_status_text("今は森へ行く必要がない。")
		return
	if forest_button.disabled:
		if _needs_roan_for_forest():
			_set_status_text("先にロアンに話を聞こう。")
		elif _get_flag("moss_obtained") or _get_flag("flower_obtained"):
			_set_status_text("今は広場へ戻ろう。")
		else:
			_set_status_text("まだ森へ行く理由がない。")
		return
	_change_scene(FOREST_ENTRANCE_SCENE_PATH, "ForestEntrance")


func _on_tree_hill_button_pressed() -> void:
	if not _consume_press():
		return
	if not _sequence_kind.is_empty():
		return
	if not tree_hill_button.visible:
		_set_status_text("今は大樹の丘へ向かう段階ではない。")
		return
	if tree_hill_button.disabled:
		_set_status_text("まだ祭りの準備が足りない。")
		return
	_change_scene(TREE_HILL_SCENE_PATH, "TreeHill")


func _start_harton_action() -> void:
	if not _get_flag("rope_problem_heard"):
		_start_sequence("rope_problem", [
			"ハルトン: %s、来てくれたか。祭りの準備で困りごとが出ておってな。" % _get_player_display_name(),
			"ハルトン: ひとつ、広場の鐘のひもが切れてしまった。",
			"ハルトン: 光ゴケも月見花も足りんが、まずは鐘を鳴らせねば始まらん。",
			"ハルトン: 先にひもをどうにかしてもらえるか？",
			"%s: うん、まずは鐘のひもだね。探してみるよ。" % _get_player_display_name(),
		])
		return
	if _get_flag("bell_fixed") and not _get_flag("moss_problem_heard"):
		_start_sequence("moss_problem", [
			"ハルトン: 鐘は直った。だが今度は、ランタン用の光ゴケが足りん。",
			"ハルトン: ロアンなら森に詳しい。次は光ゴケの手がかりを聞いてみてくれ。",
		])
		return
	if _is_festival_prepared() and not _get_flag("festival_ready"):
		_start_sequence("festival_ready", [
			"ハルトン: 鐘も灯りも月見花もそろった。これで準備は整ったな。",
			"ハルトン: 大樹の丘へ向かおう。月あかりの収穫祭の始まりだ。",
		])
		return

	if _get_flag("festival_ready"):
		_set_status_text("ハルトン: 準備は整った。大樹の丘でみんなが待っておるよ。")
	elif _get_flag("flower_obtained"):
		_set_status_text("ハルトン: 月見花まで見つかったか。あとは始まりを告げるだけだ。")
	elif _get_flag("flower_problem_heard"):
		_set_status_text("ハルトン: あとは月見花だけだ。森の奥を探してみてくれ。")
	elif _get_flag("moss_delivered"):
		_set_status_text("ハルトン: 光ゴケまで整った。次は供えの月見花だ。")
	elif _get_flag("moss_obtained"):
		_set_status_text("ハルトン: 光ゴケを見つけたか。雑貨屋へ届けてくれ。")
	elif _get_flag("moss_hint_heard"):
		_set_status_text("ハルトン: 森の入口の光ゴケが頼りだ。見つけたら雑貨屋へ回してくれ。")
	elif _get_flag("moss_problem_heard"):
		_set_status_text("ハルトン: 今度は光ゴケが足りん。ロアンに話を聞いてみてくれ。")
	elif _get_flag("rope_obtained"):
		_set_status_text("ハルトン: 麻ひもは手に入ったな。あとは鍛冶屋だ。")
	else:
		_set_status_text("ハルトン: まずは鐘のひもだ。")

	harton_button.grab_focus()


func _start_sequence(kind: String, lines: Array[String]) -> void:
	_sequence_kind = kind
	_sequence_lines = lines
	_sequence_index = 0
	_set_navigation_disabled(true)
	harton_button.disabled = false
	harton_button.text = "次へ"
	_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	harton_button.grab_focus()


func _advance_sequence() -> void:
	_sequence_index += 1
	if _sequence_index >= _sequence_lines.size():
		_finish_sequence()
		return
	_set_status_text(_sequence_lines[_sequence_index], CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
	harton_button.grab_focus()


func _finish_sequence() -> void:
	match _sequence_kind:
		"rope_problem":
			_set_flag("rope_problem_heard", true)
		"moss_problem":
			_set_flag("moss_problem_heard", true)
		"festival_ready":
			var game_state := _get_game_state()
			if game_state != null and game_state.has_method("mark_festival_ready"):
				game_state.call("mark_festival_ready")
			else:
				_set_flag("festival_ready", true)

	_sequence_kind = ""
	_sequence_lines.clear()
	_sequence_index = -1
	harton_button.text = "ハルトンと話す"
	_set_navigation_disabled(false)
	_apply_npc_portrait(HARTON_SPEAKER_NAME)
	_update_status_text()
	harton_button.grab_focus()


func _set_navigation_disabled(disabled: bool) -> void:
	villager_button.disabled = disabled
	home_button.disabled = disabled
	shop_button.disabled = disabled
	blacksmith_button.disabled = disabled
	roan_button.disabled = disabled
	forest_button.disabled = disabled
	tree_hill_button.disabled = disabled


func _update_status_text() -> void:
	_update_background_texture()
	_update_navigation_buttons()
	objective_label.text = _get_objective_text()

	if _get_flag("ending_done"):
		_set_status_text("祭りは始まった。村の空気もどこか穏やかだ。")
	elif _get_flag("festival_ready"):
		_set_status_text("準備はすべて整った。大樹の丘で祭りを始めよう。")
	elif _get_flag("flower_obtained"):
		_set_status_text("月見花も見つかった。広場へ戻ろう。")
	elif _get_flag("flower_problem_heard"):
		_set_status_text("月見花がまだ足りない。ロアンの話を頼りに森の奥を探そう。")
	elif _get_flag("moss_delivered"):
		_set_status_text("光ゴケは渡せた。次は月見花の手がかりを探そう。")
	elif _get_flag("moss_obtained"):
		_set_status_text("光ゴケを持ち帰った。マーニャへ渡そう。")
	elif _get_flag("moss_hint_heard"):
		_set_status_text("ロアンから場所を聞いた。森の入口の石かげを調べよう。")
	elif _get_flag("moss_problem_heard"):
		_set_status_text("ランタン用の光ゴケが足りない。ロアンなら森に詳しいはずだ。")
	elif _get_flag("bell_fixed"):
		_set_status_text("鐘は直った。次の困りごとを聞いてみよう。")
	elif _get_flag("rope_obtained"):
		_set_status_text("麻ひもは手に入った。ゴルドに鐘の修理を頼もう。")
	elif _get_flag("rope_problem_heard"):
		_set_status_text("ハルトンから困りごとを聞いた。最初は鐘のひもだ。")
	else:
		_set_status_text("祭りの準備で広場が慌ただしい。")


func _update_navigation_buttons() -> void:
	var show_roan := _needs_roan_for_forest() or _is_flower_stage_active()
	var show_forest := _is_moss_stage_active() or _is_flower_stage_active()
	var show_tree_hill := _get_flag("festival_ready")

	roan_button.visible = show_roan
	forest_button.visible = show_forest
	tree_hill_button.visible = show_tree_hill

	roan_button.disabled = false
	forest_button.disabled = false
	tree_hill_button.disabled = false

	roan_button.text = "ロアンの家の前へ行く"
	forest_button.text = "森の入口へ行く"
	tree_hill_button.text = "大樹の丘へ行く"


func _change_scene(path: String, label: String) -> void:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_warning("[Square] Failed to open %s.tscn" % label)


func _is_festival_prepared() -> bool:
	var game_state := _get_game_state()
	if game_state == null:
		return false
	if game_state.has_method("is_festival_prepared"):
		return bool(game_state.call("is_festival_prepared"))
	return (
		_get_flag("bell_fixed")
		and _get_flag("moss_delivered")
		and _get_flag("flower_obtained")
	)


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


func _get_objective_text() -> String:
	var game_state := _get_game_state()
	if game_state == null:
		return "目的: ハルトンに話を聞こう"
	if not _get_flag("rope_problem_heard"):
		return "目的: ハルトンに話を聞こう"
	return str(game_state.call("get_current_objective_text"))


func _consume_press() -> bool:
	var now := Time.get_ticks_msec()
	if now - _last_input_msec < INPUT_COOLDOWN_MS:
		return false
	_last_input_msec = now
	return true


func _update_background_texture() -> void:
	if background_texture == null:
		return

	var texture_path := DAY_BACKGROUND_TEXTURE_PATH
	if _get_flag("festival_ready") or _get_flag("ending_done"):
		texture_path = FESTIVAL_BACKGROUND_TEXTURE_PATH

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


func _hide_npc_portrait() -> void:
	if portrait_texture == null:
		return
	portrait_texture.texture = null
	portrait_texture.visible = false
	_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)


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
	if _line_starts_with_speaker(line_text, HARTON_SPEAKER_NAME) or _line_starts_with_speaker(line_text, "村人"):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_RIGHT if portrait_texture.visible else CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)
		return
	if _line_starts_with_speaker(line_text, "ナレーション"):
		_set_portrait_active_side(CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_NONE)
		return
	_set_portrait_active_side(fallback_side if portrait_texture.visible else CHARACTER_PORTRAIT_LIBRARY.PORTRAIT_SIDE_LEFT)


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


func _is_moss_stage_active() -> bool:
	return (
		_get_flag("moss_hint_heard")
		and not _get_flag("moss_obtained")
		and not _get_flag("moss_delivered")
	)


func _is_flower_stage_active() -> bool:
	return _get_flag("flower_problem_heard") and not _get_flag("flower_obtained")


func _needs_roan_for_forest() -> bool:
	return _get_flag("moss_problem_heard") and not _get_flag("moss_hint_heard")
