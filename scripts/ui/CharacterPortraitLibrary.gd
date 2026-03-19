extends RefCounted

const TEXTURE_LOAD_HELPER := preload("res://scripts/common/TextureLoadHelper.gd")
const PORTRAIT_KEY_SHADER := preload("res://assets/shaders/portrait_key.gdshader")
const DEFAULT_PORTRAIT_REGION := Rect2i(0, 0, 384, 1024)
const PORTRAIT_SIDE_LEFT := "left"
const PORTRAIT_SIDE_RIGHT := "right"
const PORTRAIT_SIDE_NONE := ""

const SPEAKER_TO_SHEET_PATH := {
	"リク": "res://assets/images/characters/ch_riku_sheet.png",
	"ミナ": "res://assets/images/characters/ch_mina_sheet.png",
	"ユナ": "res://assets/images/characters/ch_yuna_sheet.png",
	"トウマ": "res://assets/images/characters/ch_touma_sheet.png",
	"ハルトン": "res://assets/images/characters/ch_halton_sheet.png",
	"村長": "res://assets/images/characters/ch_halton_sheet.png",
	"マーニャ": "res://assets/images/characters/ch_marnya_sheet.png",
	"ゴルド": "res://assets/images/characters/ch_goldo_sheet.png",
	"ロアン": "res://assets/images/characters/ch_roan_sheet.png",
	"ポポル": "res://assets/images/characters/ch_poporu_sheet.png",
	"ポポル？": "res://assets/images/characters/ch_poporu_sheet.png",
}

const SPEAKER_ALIASES := {
	"村長ハルトン": "ハルトン",
	"雑貨屋マーニャ": "マーニャ",
	"鍛冶屋ゴルド": "ゴルド",
	"爺さん": "ロアン",
	"妖精ポポル": "ポポル",
	"ポポル?": "ポポル？",
}

const DEFAULT_SPEAKER_TO_REGION := {
	"リク": Rect2i(28, 26, 402, 898),
	"ミナ": Rect2i(34, 24, 428, 870),
	"ユナ": Rect2i(30, 22, 448, 874),
	"トウマ": Rect2i(32, 24, 400, 854),
	"ハルトン": Rect2i(20, 18, 486, 852),
	"マーニャ": Rect2i(30, 26, 404, 820),
	"ゴルド": Rect2i(18, 18, 458, 840),
	"ロアン": Rect2i(30, 22, 432, 726),
	"ポポル": Rect2i(20, 34, 440, 594),
	"ポポル？": Rect2i(20, 34, 440, 594),
}

const DEBUG_SPEAKER_ORDER := [
	"リク",
	"ミナ",
	"ユナ",
	"トウマ",
	"ハルトン",
	"マーニャ",
	"ゴルド",
	"ロアン",
	"ポポル？",
]

const LEFT_SIDE_SPEAKERS := {
	"リク": true,
	"ミナ": true,
}

static var _portrait_cache: Dictionary = {}
static var _portrait_material: ShaderMaterial = null
static var _speaker_to_region: Dictionary = DEFAULT_SPEAKER_TO_REGION.duplicate(true)


static func get_portrait_texture(speaker_name: String) -> Texture2D:
	var normalized_name := _normalize_speaker_name(speaker_name)
	if normalized_name.is_empty():
		return null

	if _portrait_cache.has(normalized_name):
		return _portrait_cache[normalized_name]

	if not SPEAKER_TO_SHEET_PATH.has(normalized_name):
		return null

	var sheet_texture := TEXTURE_LOAD_HELPER.load_texture_from_res(SPEAKER_TO_SHEET_PATH[normalized_name])
	if sheet_texture == null:
		return null

	var portrait_texture := AtlasTexture.new()
	portrait_texture.atlas = sheet_texture
	portrait_texture.region = _get_portrait_region(normalized_name)
	portrait_texture.filter_clip = true
	_portrait_cache[normalized_name] = portrait_texture
	return portrait_texture


static func style_portrait_rect(portrait_rect: TextureRect) -> void:
	if portrait_rect == null:
		return
	portrait_rect.material = _get_portrait_material()


static func get_portrait_region(speaker_name: String) -> Rect2i:
	var normalized_name := _normalize_speaker_name(speaker_name)
	return _get_portrait_region(normalized_name)


static func get_portrait_side(speaker_name: String) -> String:
	var normalized_name := _normalize_speaker_name(speaker_name)
	if normalized_name.is_empty():
		return PORTRAIT_SIDE_NONE
	if LEFT_SIDE_SPEAKERS.has(normalized_name):
		return PORTRAIT_SIDE_LEFT
	if SPEAKER_TO_SHEET_PATH.has(normalized_name):
		return PORTRAIT_SIDE_RIGHT
	return PORTRAIT_SIDE_NONE


static func get_debug_speaker_order() -> Array[String]:
	var result: Array[String] = []
	for speaker_name in DEBUG_SPEAKER_ORDER:
		result.append(str(speaker_name))
	return result


static func set_portrait_region(speaker_name: String, region: Rect2i) -> void:
	var normalized_name := _normalize_speaker_name(speaker_name)
	if normalized_name.is_empty():
		return
	_speaker_to_region[normalized_name] = region
	_portrait_cache.erase(normalized_name)


static func reset_portrait_region(speaker_name: String) -> void:
	var normalized_name := _normalize_speaker_name(speaker_name)
	if normalized_name.is_empty():
		return
	if DEFAULT_SPEAKER_TO_REGION.has(normalized_name):
		_speaker_to_region[normalized_name] = DEFAULT_SPEAKER_TO_REGION[normalized_name]
	else:
		_speaker_to_region.erase(normalized_name)
	_portrait_cache.erase(normalized_name)


static func get_default_portrait_region(speaker_name: String) -> Rect2i:
	var normalized_name := _normalize_speaker_name(speaker_name)
	if DEFAULT_SPEAKER_TO_REGION.has(normalized_name):
		return DEFAULT_SPEAKER_TO_REGION[normalized_name]
	return DEFAULT_PORTRAIT_REGION


static func _normalize_speaker_name(speaker_name: String) -> String:
	var normalized_name := speaker_name.strip_edges()
	normalized_name = normalized_name.replace("?", "？")
	normalized_name = normalized_name.replace("「", "")
	normalized_name = normalized_name.replace("」", "")
	normalized_name = normalized_name.replace("：", "")
	normalized_name = normalized_name.replace(":", "")
	if SPEAKER_ALIASES.has(normalized_name):
		return str(SPEAKER_ALIASES[normalized_name])
	for alias_name in SPEAKER_ALIASES.keys():
		if normalized_name.contains(alias_name):
			return str(SPEAKER_ALIASES[alias_name])
	for speaker_key in SPEAKER_TO_SHEET_PATH.keys():
		if normalized_name.contains(speaker_key):
			return str(speaker_key)
	return normalized_name


static func _get_portrait_material() -> ShaderMaterial:
	if _portrait_material != null:
		return _portrait_material
	_portrait_material = ShaderMaterial.new()
	_portrait_material.shader = PORTRAIT_KEY_SHADER
	return _portrait_material


static func _get_portrait_region(speaker_name: String) -> Rect2i:
	if _speaker_to_region.has(speaker_name):
		return _speaker_to_region[speaker_name]
	return DEFAULT_PORTRAIT_REGION
