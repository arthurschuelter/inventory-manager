class_name InventoryManager
extends Resource

signal item_added(item: InvItemData, quantity: int)
signal item_removed(item: InvItemData, quantity: int)
signal item_moved(from_index: int, to_index: int)
signal inventory_sorted
signal inventory_changed

@export var max_capacity: int = 0
var inventory: Array[InvStack] = []

## Returns true if [param quantity] of [param item] can be added, taking
## stacking and [member max_capacity] into account.
func can_add(item: InvItemData, quantity: int = 1) -> bool:
	if item == null or quantity <= 0:
		return false
	if item.max_stack <= 0:
		return false

	var remaining := quantity
	for stack in inventory:
		if not _same_item(stack.item, item):
			continue
		remaining -= maxi(0, item.max_stack - stack.quantity)
		if remaining <= 0:
			return true

	if max_capacity <= 0:
		return true

	var free_slots := max_capacity - inventory.size()
	if free_slots <= 0:
		return false
	var needed_slots := ceili(float(remaining) / float(item.max_stack))
	return needed_slots <= free_slots


## Adds [param quantity] of [param item], filling existing stacks first.
## Returns false if the entire quantity does not fit.
func add_item(item: InvItemData, quantity: int = 1) -> bool:
	if not can_add(item, quantity):
		return false

	var remaining := quantity
	for stack in inventory:
		if remaining <= 0:
			break
		if not _same_item(stack.item, item):
			continue
		var room := item.max_stack - stack.quantity
		if room <= 0:
			continue
		var added := mini(room, remaining)
		stack.quantity += added
		remaining -= added

	while remaining > 0:
		var added := mini(item.max_stack, remaining)
		inventory.append(InvStack.new(item, added))
		remaining -= added

	item_added.emit(item, quantity)
	inventory_changed.emit()
	return true


## Removes [param quantity] of [param item]. Returns false if not enough are stored.
func remove_item(item: InvItemData, quantity: int = 1) -> bool:
	if item == null or quantity <= 0:
		return false
	if count_item(item) < quantity:
		return false

	var remaining := quantity
	for i in range(inventory.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var stack := inventory[i]
		if not _same_item(stack.item, item):
			continue
		var removed := mini(stack.quantity, remaining)
		stack.quantity -= removed
		remaining -= removed
		if stack.quantity <= 0:
			inventory.remove_at(i)

	item_removed.emit(item, quantity)
	inventory_changed.emit()
	return true


## Moves the stack at [param from_index] to [param to_index].
## Returns false if either index is out of bounds.
func move_item(from_index: int, to_index: int) -> bool:
	if from_index < 0 or from_index >= inventory.size():
		return false
	if to_index < 0 or to_index >= inventory.size():
		return false
	if from_index == to_index:
		return true

	var stack: InvStack = inventory.pop_at(from_index)
	inventory.insert(to_index, stack)
	item_moved.emit(from_index, to_index)
	inventory_changed.emit()
	return true


## Sorts stacks by each item's [method InvItemData.get_sort_key].
func sort_inventory() -> void:
	inventory.sort_custom(func(a: InvStack, b: InvStack) -> bool:
		return a.item.get_sort_key() < b.item.get_sort_key()
	)
	inventory_sorted.emit()
	inventory_changed.emit()


## Removes every stack from the inventory.
func clear() -> void:
	if inventory.is_empty():
		return
	inventory.clear()
	inventory_changed.emit()


## Returns the total quantity of [param item] across all stacks.
func count_item(item: InvItemData) -> int:
	if item == null:
		return 0
	var total := 0
	for stack in inventory:
		if _same_item(stack.item, item):
			total += stack.quantity
	return total


## Returns true if at least one of [param item] is stored.
func has_item(item: InvItemData) -> bool:
	return count_item(item) > 0


## Serializes the inventory as plain data. Items are stored by [member InvItemData.id]
## so a matching [InvItemData] can be resolved on load.
func to_dict() -> Dictionary:
	var stacks: Array[Dictionary] = []
	for stack in inventory:
		if stack == null or stack.item == null:
			continue
		stacks.append({
			"id": String(stack.item.id),
			"quantity": stack.quantity,
		})
	return {
		"max_capacity": max_capacity,
		"stacks": stacks,
	}


## Replaces the inventory from data produced by [method to_dict].
## [param item_database] maps item IDs (String or StringName) to [InvItemData].
func from_dict(data: Dictionary, item_database: Dictionary = {}) -> void:
	inventory.clear()
	max_capacity = int(data.get("max_capacity", max_capacity))
	var stacks: Variant = data.get("stacks", [])
	if stacks is Array:
		for entry: Variant in stacks:
			if not entry is Dictionary:
				continue
			var id := StringName(str(entry.get("id", "")))
			var item: InvItemData = _lookup_item(item_database, id)
			if item == null:
				continue
			var quantity := int(entry.get("quantity", 0))
			if quantity <= 0:
				continue
			inventory.append(InvStack.new(item, mini(quantity, item.max_stack)))
	inventory_changed.emit()


func _lookup_item(item_database: Dictionary, id: StringName) -> InvItemData:
	if id == &"":
		return null
	if item_database.has(id):
		return item_database[id] as InvItemData
	if item_database.has(String(id)):
		return item_database[String(id)] as InvItemData
	return null


func _same_item(a: InvItemData, b: InvItemData) -> bool:
	if a == b:
		return true
	if a == null or b == null:
		return false
	return a.id != &"" and a.id == b.id
