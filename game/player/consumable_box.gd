class_name ConsumableBox
extends RefCounted

var slots: Array[Dictionary] = []
var selected := -1


func _init(size: int) -> void:
	slots.resize(size)
	clear()


func clear() -> void:
	for index in slots.size():
		slots[index] = {}
	selected = -1


func item_at(index: int) -> ItemDefinition:
	return slots[index].get("item") if index >= 0 and index < slots.size() else null


func count_at(index: int) -> int:
	return slots[index].get("count", 0) if index >= 0 and index < slots.size() else 0


func selected_item() -> ItemDefinition:
	return item_at(selected)


func can_add(item: ItemDefinition) -> bool:
	for index in slots.size():
		var current := item_at(index)
		if current == null or (current == item and count_at(index) < item.max_stack):
			return true
	return false


func add(item: ItemDefinition, quantity: int) -> int:
	var remaining := quantity
	for index in slots.size():
		if item_at(index) == item:
			var add_count := mini(remaining, item.max_stack - count_at(index))
			slots[index]["count"] += add_count
			remaining -= add_count
	for index in slots.size():
		if remaining <= 0:
			break
		if item_at(index) == null:
			var add_count := mini(remaining, item.max_stack)
			slots[index] = {"item": item, "count": add_count}
			remaining -= add_count
	_choose_available()
	return quantity - remaining


func remove(index: int, quantity: int) -> int:
	if item_at(index) == null:
		return 0
	var removed := mini(quantity, count_at(index))
	slots[index]["count"] -= removed
	if count_at(index) <= 0:
		slots[index] = {}
		_choose_available()
	return removed


func total() -> int:
	var count := 0
	for index in slots.size():
		count += count_at(index)
	return count


func _choose_available() -> void:
	if item_at(selected) != null:
		return
	var before := selected
	selected = -1
	for offset in range(1, slots.size() + 1):
		var index := posmod(before + offset, slots.size())
		if item_at(index) != null:
			selected = index
			return
