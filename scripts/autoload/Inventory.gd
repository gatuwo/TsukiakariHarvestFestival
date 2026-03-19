extends Node

signal inventory_changed
signal item_added(item_id: String, new_count: int)
signal item_removed(item_id: String, new_count: int)

const ITEM_HEMP_ROPE := "hemp_rope"
const ITEM_GLOW_MOSS := "glow_moss"
const ITEM_MOON_FLOWER := "moon_flower"

const ITEM_DEFS := {
	ITEM_HEMP_ROPE: {
		"name": "麻ひも",
		"description": "鐘の修理に使えそうな丈夫なひも。",
	},
	ITEM_GLOW_MOSS: {
		"name": "光ゴケ",
		"description": "やわらかく発光する森のコケ。",
	},
	ITEM_MOON_FLOWER: {
		"name": "月見花",
		"description": "祭りの仕上げに必要な白い花。",
	},
}

const ITEM_FLAG_ON_OBTAIN := {
	ITEM_HEMP_ROPE: "rope_obtained",
	ITEM_GLOW_MOSS: "moss_obtained",
	ITEM_MOON_FLOWER: "flower_obtained",
}

var _items: Dictionary = {}


func _ready() -> void:
	reset_inventory()


func reset_inventory() -> void:
	_items.clear()
	print("[Inventory] Inventory reset.")
	inventory_changed.emit()


func add_item(item_id: String, amount: int = 1) -> bool:
	if not _is_valid_item(item_id):
		push_warning("[Inventory] Unknown item: %s" % item_id)
		return false
	if amount <= 0:
		push_warning("[Inventory] Invalid add amount: %s" % amount)
		return false

	var new_count: int = get_count(item_id) + amount
	_items[item_id] = new_count
	print("[Inventory] Added %s x%d (count=%d)" % [item_id, amount, new_count])
	_mark_story_flag_if_needed(item_id)
	item_added.emit(item_id, new_count)
	inventory_changed.emit()
	return true


func remove_item(item_id: String, amount: int = 1) -> bool:
	if not _is_valid_item(item_id):
		push_warning("[Inventory] Unknown item: %s" % item_id)
		return false
	if amount <= 0:
		push_warning("[Inventory] Invalid remove amount: %s" % amount)
		return false
	if not has_item(item_id, amount):
		print("[Inventory] Remove failed. item=%s amount=%d" % [item_id, amount])
		return false

	var new_count: int = get_count(item_id) - amount
	if new_count <= 0:
		_items.erase(item_id)
		new_count = 0
	else:
		_items[item_id] = new_count

	print("[Inventory] Removed %s x%d (count=%d)" % [item_id, amount, new_count])
	item_removed.emit(item_id, new_count)
	inventory_changed.emit()
	return true


func has_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	return get_count(item_id) >= amount


func get_count(item_id: String) -> int:
	return int(_items.get(item_id, 0))


func get_item_name(item_id: String) -> String:
	if not _is_valid_item(item_id):
		return item_id
	return ITEM_DEFS[item_id]["name"]


func get_item_description(item_id: String) -> String:
	if not _is_valid_item(item_id):
		return ""
	return ITEM_DEFS[item_id]["description"]


func get_items() -> Dictionary:
	return _items.duplicate(true)


func get_item_list() -> Array[Dictionary]:
	var item_list: Array[Dictionary] = []
	for item_id in ITEM_DEFS.keys():
		var count := get_count(item_id)
		if count <= 0:
			continue
		item_list.append({
			"id": item_id,
			"name": get_item_name(item_id),
			"description": get_item_description(item_id),
			"count": count,
		})
	return item_list


func clear_item(item_id: String) -> void:
	if not _items.has(item_id):
		return
	_items.erase(item_id)
	print("[Inventory] Cleared item %s" % item_id)
	item_removed.emit(item_id, 0)
	inventory_changed.emit()


func _is_valid_item(item_id: String) -> bool:
	return ITEM_DEFS.has(item_id)


func _mark_story_flag_if_needed(item_id: String) -> void:
	var flag_name: String = ITEM_FLAG_ON_OBTAIN.get(item_id, "")
	if flag_name.is_empty():
		return

	var game_state := get_node_or_null("/root/GameState")
	if game_state == null:
		return
	if game_state.has_method("set_flag"):
		game_state.set_flag(flag_name, true)
