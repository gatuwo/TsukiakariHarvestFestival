extends Control

const TITLE_SCENE_PATH := "res://scenes/ui/Title.tscn"
const CHARACTER_PORTRAIT_LIBRARY := preload("res://scripts/ui/CharacterPortraitLibrary.gd")

const FIELD_ORDER := ["x", "y", "w", "h"]
const FIELD_LABELS := {
	"x": "X",
	"y": "Y",
	"w": "Width",
	"h": "Height",
}
const STEP_VALUES := [-10, -1, 1, 10]

@onready var character_list: VBoxContainer = %CharacterList
@onready var speaker_label: Label = %SpeakerLabel
@onready var portrait_preview: TextureRect = %PortraitPreview
@onready var region_label: Label = %RegionLabel
@onready var default_label: Label = %DefaultLabel
@onready var copy_status_label: Label = %CopyStatusLabel
@onready var controls_box: VBoxContainer = %ControlsBox
@onready var back_button: Button = %BackButton

var _current_speaker: String = ""
var _value_labels: Dictionary = {}


func _ready() -> void:
	_build_character_list()
	_build_control_rows()
	if CHARACTER_PORTRAIT_LIBRARY.get_debug_speaker_order().size() > 0:
		_select_speaker(CHARACTER_PORTRAIT_LIBRARY.get_debug_speaker_order()[0])
	back_button.grab_focus()


func _on_back_button_pressed() -> void:
	var error := get_tree().change_scene_to_file(TITLE_SCENE_PATH)
	if error != OK:
		push_warning("[PortraitDebug] Failed to open Title.tscn")


func _on_copy_button_pressed() -> void:
	if _current_speaker.is_empty():
		return

	var region := CHARACTER_PORTRAIT_LIBRARY.get_portrait_region(_current_speaker)
	var rect_text := "Rect2i(%d, %d, %d, %d)" % [
		region.position.x,
		region.position.y,
		region.size.x,
		region.size.y,
	]
	var clipboard_text := "\"%s\": %s," % [_current_speaker, rect_text]
	DisplayServer.clipboard_set(clipboard_text)
	copy_status_label.text = "コピーしました: %s" % clipboard_text


func _build_character_list() -> void:
	for child in character_list.get_children():
		child.queue_free()

	for speaker_name in CHARACTER_PORTRAIT_LIBRARY.get_debug_speaker_order():
		var button := Button.new()
		button.text = speaker_name
		button.custom_minimum_size = Vector2(0, 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_character_button_pressed.bind(speaker_name))
		character_list.add_child(button)


func _build_control_rows() -> void:
	for child in controls_box.get_children():
		child.queue_free()
	_value_labels.clear()

	for field_name in FIELD_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		controls_box.add_child(row)

		var name_label := Label.new()
		name_label.text = FIELD_LABELS[field_name]
		name_label.custom_minimum_size = Vector2(70, 0)
		row.add_child(name_label)

		for step_value in STEP_VALUES:
			var button := Button.new()
			button.text = "%+d" % step_value
			button.custom_minimum_size = Vector2(68, 42)
			button.pressed.connect(_on_adjust_pressed.bind(field_name, step_value))
			row.add_child(button)

		var value_label := Label.new()
		value_label.custom_minimum_size = Vector2(90, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		_value_labels[field_name] = value_label

	var reset_row := HBoxContainer.new()
	reset_row.add_theme_constant_override("separation", 12)
	controls_box.add_child(reset_row)

	var reset_button := Button.new()
	reset_button.text = "このキャラを初期値へ戻す"
	reset_button.custom_minimum_size = Vector2(240, 50)
	reset_button.pressed.connect(_on_reset_button_pressed)
	reset_row.add_child(reset_button)

	var note_label := Label.new()
	note_label.text = "現在値は上の Rect2i に反映されます。"
	note_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note_label.add_theme_color_override("font_color", Color(0.92, 0.89, 0.80, 0.7))
	reset_row.add_child(note_label)


func _on_character_button_pressed(speaker_name: String) -> void:
	_select_speaker(speaker_name)


func _on_adjust_pressed(field_name: String, delta: int) -> void:
	if _current_speaker.is_empty():
		return

	var region := CHARACTER_PORTRAIT_LIBRARY.get_portrait_region(_current_speaker)
	match field_name:
		"x":
			region.position.x += delta
		"y":
			region.position.y += delta
		"w":
			region.size.x = max(32, region.size.x + delta)
		"h":
			region.size.y = max(32, region.size.y + delta)

	CHARACTER_PORTRAIT_LIBRARY.set_portrait_region(_current_speaker, region)
	_refresh_preview()


func _on_reset_button_pressed() -> void:
	if _current_speaker.is_empty():
		return
	CHARACTER_PORTRAIT_LIBRARY.reset_portrait_region(_current_speaker)
	_refresh_preview()


func _select_speaker(speaker_name: String) -> void:
	_current_speaker = speaker_name
	_refresh_preview()


func _refresh_preview() -> void:
	if _current_speaker.is_empty():
		return

	speaker_label.text = _current_speaker
	portrait_preview.texture = CHARACTER_PORTRAIT_LIBRARY.get_portrait_texture(_current_speaker)
	CHARACTER_PORTRAIT_LIBRARY.style_portrait_rect(portrait_preview)

	var region := CHARACTER_PORTRAIT_LIBRARY.get_portrait_region(_current_speaker)
	var default_region := CHARACTER_PORTRAIT_LIBRARY.get_default_portrait_region(_current_speaker)
	region_label.text = "Rect2i(%d, %d, %d, %d)" % [
		region.position.x,
		region.position.y,
		region.size.x,
		region.size.y,
	]
	default_label.text = "初期値: Rect2i(%d, %d, %d, %d)" % [
		default_region.position.x,
		default_region.position.y,
		default_region.size.x,
		default_region.size.y,
	]
	copy_status_label.text = "表示中の Rect2i をコピーできます。"

	for field_name in FIELD_ORDER:
		var value_label: Label = _value_labels[field_name]
		match field_name:
			"x":
				value_label.text = str(region.position.x)
			"y":
				value_label.text = str(region.position.y)
			"w":
				value_label.text = str(region.size.x)
			"h":
				value_label.text = str(region.size.y)
