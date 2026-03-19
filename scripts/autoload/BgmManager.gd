extends Node

const TRACK_OYASUMI := "oyasumi_no_jikan"
const TRACK_HUMMING := "humming"
const TRACK_VILLAGE := "cheerful_steps"
const TRACK_FOREST := "seirei_no_sumau_mori"
const DEFAULT_VOLUME_DB := -12.0

const TRACKS := {
	TRACK_OYASUMI: {
		"display_name": "おやすみの時間",
		"path": "res://assets/audio/bgm/oyasumi_no_jikan.mp3",
	},
	TRACK_HUMMING: {
		"display_name": "ハミング",
		"path": "res://assets/audio/bgm/humming.mp3",
	},
	TRACK_VILLAGE: {
		"display_name": "Cheerful_steps",
		"path": "res://assets/audio/bgm/cheerful_steps.mp3",
	},
	TRACK_FOREST: {
		"display_name": "精霊の棲まう森",
		"path": "res://assets/audio/bgm/seirei_no_sumau_mori.mp3",
	},
}

const SCENE_TO_TRACK := {
	"res://scenes/ui/Title.tscn": TRACK_OYASUMI,
	"res://scenes/ui/Credits.tscn": TRACK_OYASUMI,
	"res://scenes/ui/CharacterSelect.tscn": TRACK_OYASUMI,
	"res://scenes/maps/TreeHill.tscn": TRACK_OYASUMI,
	"res://scenes/maps/HomeFront.tscn": TRACK_HUMMING,
	"res://scenes/maps/Ending.tscn": TRACK_HUMMING,
	"res://scenes/maps/Square.tscn": TRACK_VILLAGE,
	"res://scenes/maps/Shop.tscn": TRACK_VILLAGE,
	"res://scenes/maps/Blacksmith.tscn": TRACK_VILLAGE,
	"res://scenes/maps/RoanFront.tscn": TRACK_VILLAGE,
	"res://scenes/maps/ForestEntrance.tscn": TRACK_FOREST,
	"res://scenes/maps/ForestDeep.tscn": TRACK_FOREST,
}

var _player: AudioStreamPlayer
var _current_track_id: String = ""
var _stream_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "BgmPlayer"
	_player.volume_db = DEFAULT_VOLUME_DB
	add_child(_player)


func play_for_scene(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	if not SCENE_TO_TRACK.has(scene_path):
		return
	play_track(str(SCENE_TO_TRACK[scene_path]))


func play_track(track_id: String) -> void:
	if track_id.is_empty():
		return
	if _current_track_id == track_id and _player.playing:
		return

	var stream := _get_stream(track_id)
	if stream == null:
		push_warning("[BgmManager] Missing stream for track: %s" % track_id)
		return

	_player.stop()
	_player.stream = stream
	_player.volume_db = DEFAULT_VOLUME_DB
	_player.play()
	_current_track_id = track_id


func stop_bgm() -> void:
	_player.stop()
	_player.stream = null
	_current_track_id = ""


func get_track_id_for_scene(scene_path: String) -> String:
	if not SCENE_TO_TRACK.has(scene_path):
		return ""
	return str(SCENE_TO_TRACK[scene_path])


func get_track_display_name(track_id: String) -> String:
	if not TRACKS.has(track_id):
		return ""
	return str(TRACKS[track_id]["display_name"])


func get_track_path(track_id: String) -> String:
	if not TRACKS.has(track_id):
		return ""
	return str(TRACKS[track_id]["path"])


func _get_stream(track_id: String) -> AudioStream:
	if _stream_cache.has(track_id):
		return _stream_cache[track_id]

	var track_path := get_track_path(track_id)
	if track_path.is_empty():
		return null

	var loaded_stream := load(track_path)
	if loaded_stream == null:
		return null

	var stream: AudioStream = loaded_stream.duplicate()
	_enable_loop(stream)
	_stream_cache[track_id] = stream
	return stream


func _enable_loop(stream: AudioStream) -> void:
	for property_info in stream.get_property_list():
		if str(property_info.name) == "loop":
			stream.set("loop", true)
			return
