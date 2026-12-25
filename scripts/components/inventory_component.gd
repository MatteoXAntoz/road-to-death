class_name InventoryComponent
extends Node
## SYS-013 Inventory & limited resources.

signal changed(items: Dictionary)

var items: Dictionary = {}  # item_id -> int count


func add_item(item_id: String, count: int = 1) -> void:
	items[item_id] = int(items.get(item_id, 0)) + count
	changed.emit(items)
	EventBus.inventory_changed.emit(items)


func remove_item(item_id: String, count: int = 1) -> bool:
	var cur := int(items.get(item_id, 0))
	if cur < count:
		return false
	var nxt := cur - count
	if nxt <= 0:
		items.erase(item_id)
	else:
		items[item_id] = nxt
	changed.emit(items)
	EventBus.inventory_changed.emit(items)
	return true


func has_item(item_id: String, min_count: int = 1) -> bool:
	return int(items.get(item_id, 0)) >= min_count


func get_count(item_id: String) -> int:
	return int(items.get(item_id, 0))


func clear_all() -> void:
	items.clear()
	changed.emit(items)
	EventBus.inventory_changed.emit(items)
