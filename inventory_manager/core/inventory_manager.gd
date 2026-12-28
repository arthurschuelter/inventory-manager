class_name InventoryManager
extends Resource
## Stores stacks of [InvItemData] in numbered slots and emits signals on every
## change. Slots may be empty (`null` entries in [member inventory]), which
## allows moving/swapping items between arbitrary grid slots.

## Emitted after [param quantity] of [param item] has been added.
signal item_added(item: InvItemData, quantity: int)
## Emitted after [param quantity] of [param item] has been removed.
signal item_removed(item: InvItemData, quantity: int)
## Emitted after a stack is moved from [param from_index] to [param to_index].
signal item_moved(from_index: int, to_index: int)
## Emitted after [method sort_inventory] reorders the inventory.
signal inventory_sorted
## Emitted after any change to [member inventory].
signal inventory_changed

## Maximum number of occupied slots. Values <= 0 mean unlimited.
@export var max_capacity: int = 0

## Slot contents, indexed by slot position. Entries can be null for empty
## slots. Treat as read-only; mutate through this class's methods so signals
## are emitted.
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
		if not _is_occupied(stack) or not _same_item(stack.item, item):
			continue
		remaining -= maxi(0, item.max_stack - stack.quantity)
		if remaining <= 0:
			return true

	if max_capacity <= 0:
		return true

	var free_slots := max_capacity - _occupied_count()
	if free_slots <= 0:
		return false
	var needed_slots := ceili(float(remaining) / float(item.max_stack))
	return needed_slots <= free_slots


## Adds [param quantity] of [param item], filling existing stacks first and
## then empty slots. Returns false if the entire quantity does not fit.
func add_item(item: InvItemData, quantity: int = 1) -> bool:
	if not can_add(item, quantity):
		return false

	var remaining := quantity
	for stack in inventory:
		if remaining <= 0:
			break
		if not _is_occupied(stack) or not _same_item(stack.item, item):
			continue
		var room := item.max_stack - stack.quantity
		if room <= 0:
			continue
		var added := mini(room, remaining)
		stack.quantity += added
		remaining -= added

	while remaining > 0:
		var added := mini(item.max_stack, remaining)
		var new_stack := InvStack.new(item, added)
		var empty_index := _find_empty_slot()
		if empty_index >= 0:
			inventory[empty_index] = new_stack
		else:
			inventory.append(new_stack)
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
		var stack: InvStack = inventory[i]
		if not _is_occupied(stack) or not _same_item(stack.item, item):
			continue
		var removed := mini(stack.quantity, remaining)
		stack.quantity -= removed
		remaining -= removed
		if stack.quantity <= 0:
			inventory[i] = null

	_trim_trailing_empty()
	item_removed.emit(item, quantity)
	inventory_changed.emit()
	return true


## Removes up to [param quantity] from the stack at [param index] and returns
## the taken stack, or null if the slot is empty or out of bounds. The returned
## stack is detached from the inventory.
func take_from_slot(index: int, quantity: int = 1) -> InvStack:
	if quantity <= 0 or index < 0 or index >= inventory.size():
		return null
	var stack: InvStack = inventory[index]
	if not _is_occupied(stack):
		return null
	var taken_quantity := mini(quantity, stack.quantity)
	var taken := InvStack.new(stack.item, taken_quantity)
	stack.quantity -= taken_quantity
	if stack.quantity <= 0:
		inventory[index] = null
		_trim_trailing_empty()
	item_removed.emit(taken.item, taken_quantity)
	inventory_changed.emit()
	return taken


## Places up to [param quantity] of [param item] into [param index] and returns
## the amount placed (0 if the slot holds a different item, is out of bounds,
## or is full). An existing stack of the same item is merged up to
## [member InvItemData.max_stack].
func add_to_slot(index: int, item: InvItemData, quantity: int = 1) -> int:
	if item == null or quantity <= 0 or item.max_stack <= 0 or index < 0:
		return 0
	if max_capacity > 0 and index >= max_capacity:
		return 0
	var stack: InvStack = inventory[index] if index < inventory.size() else null
	if _is_occupied(stack):
		if not _same_item(stack.item, item):
			return 0
		var placed := mini(maxi(0, item.max_stack - stack.quantity), quantity)
		if placed <= 0:
			return 0
		stack.quantity += placed
		item_added.emit(item, placed)
		inventory_changed.emit()
		return placed
	var placed := mini(item.max_stack, quantity)
	while inventory.size() <= index:
		inventory.append(null)
	inventory[index] = InvStack.new(item, placed)
	item_added.emit(item, placed)
	inventory_changed.emit()
	return placed


## Removes the entire stack at [param index] (for example when dropped on a
## trash slot). Returns false if the slot is empty or out of bounds.
func remove_slot(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var stack: InvStack = inventory[index]
	if not _is_occupied(stack):
		return false
	inventory[index] = null
	_trim_trailing_empty()
	item_removed.emit(stack.item, stack.quantity)
	inventory_changed.emit()
	return true


## Moves the stack at [param from_index] to [param to_index]. If the target
## slot is occupied, the two stacks swap places. Empty slots are preserved so
## items can be arranged anywhere in the grid. Returns false if [param from_index]
## is empty/invalid or [param to_index] is out of bounds.
func move_item(from_index: int, to_index: int) -> bool:
	if from_index < 0 or from_index >= inventory.size():
		return false
	if not _is_occupied(inventory[from_index]):
		return false
	if to_index < 0:
		return false
	if max_capacity > 0 and to_index >= max_capacity:
		return false
	if from_index == to_index:
		return true

	while inventory.size() <= to_index:
		inventory.append(null)
	var stack: InvStack = inventory[from_index]
	inventory[from_index] = inventory[to_index]
	inventory[to_index] = stack
	_trim_trailing_empty()

	item_moved.emit(from_index, to_index)
	inventory_changed.emit()
	return true


## Sorts occupied stacks by each item's [method InvItemData.get_sort_key],
## compacting them toward slot 0.
func sort_inventory() -> void:
	var stacks: Array[InvStack] = []
	for stack in inventory:
		if _is_occupied(stack):
			stacks.append(stack)
	stacks.sort_custom(func(a: InvStack, b: InvStack) -> bool:
		return a.item.get_sort_key() < b.item.get_sort_key()
	)
	inventory.clear()
	for stack in stacks:
		inventory.append(stack)
	inventory_sorted.emit()
	inventory_changed.emit()


## Removes every stack from the inventory.
func clear() -> void:
	if inventory.is_empty():
		return
	inventory.clear()
	inventory_changed.emit()


## Returns the total quantity of [param item] across all slots.
func count_item(item: InvItemData) -> int:
	if item == null:
		return 0
	var total := 0
	for stack in inventory:
		if _is_occupied(stack) and _same_item(stack.item, item):
			total += stack.quantity
	return total


## Returns true if at least one of [param item] is stored.
func has_item(item: InvItemData) -> bool:
	return count_item(item) > 0


## Serializes the inventory as plain data. Items are stored by [member InvItemData.id]
## together with their slot index so gaps survive a save/load round trip.
func to_dict() -> Dictionary:
	var stacks: Array[Dictionary] = []
	for i in inventory.size():
		var stack: InvStack = inventory[i]
		if not _is_occupied(stack):
			continue
		stacks.append({
			"id": String(stack.item.id),
			"quantity": stack.quantity,
			"slot": i,
		})
	return {
		"max_capacity": max_capacity,
		"stacks": stacks,
	}


## Replaces the inventory from data produced by [method to_dict].
## [param item_database] maps item IDs (String or StringName) to [InvItemData].
## Entries without a [code]slot[/code] key fall back to sequential slots.
func from_dict(data: Dictionary, item_database: Dictionary = {}) -> void:
	inventory.clear()
	max_capacity = int(data.get("max_capacity", max_capacity))
	var stacks: Variant = data.get("stacks", [])
	if stacks is Array:
		var next_slot := 0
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
			var slot := int(entry.get("slot", next_slot))
			if slot < 0:
				continue
			if max_capacity > 0 and slot >= max_capacity:
				continue
			while inventory.size() <= slot:
				inventory.append(null)
			if _is_occupied(inventory[slot]):
				var empty_index := _find_empty_slot()
				if empty_index >= 0:
					slot = empty_index
				elif max_capacity <= 0 or inventory.size() < max_capacity:
					inventory.append(null)
					slot = inventory.size() - 1
				else:
					continue
			inventory[slot] = InvStack.new(item, mini(quantity, item.max_stack))
			next_slot = slot + 1
	_trim_trailing_empty()
	inventory_changed.emit()


## Writes [method to_dict] to [param path] as JSON (e.g.
## [code]user://inventory.json[/code]). Returns [constant OK] or the file error.
func save_to_file(path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(to_dict(), "\t")):
		return ERR_FILE_CANT_WRITE
	return OK


## Replaces the inventory from a JSON file written by [method save_to_file]
## (see [method from_dict] for [param item_database]). Returns [constant OK],
## the file's open error (e.g. [constant ERR_FILE_NOT_FOUND]),
## [constant ERR_PARSE_ERROR] for malformed JSON, or [constant ERR_INVALID_DATA]
## if the top-level value is not an object. The inventory is unchanged on error.
func load_from_file(path: String, item_database: Dictionary = {}) -> Error:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return ERR_PARSE_ERROR
	if not json.data is Dictionary:
		return ERR_INVALID_DATA
	from_dict(json.data, item_database)
	return OK


func _lookup_item(item_database: Dictionary, id: StringName) -> InvItemData:
	if id == &"":
		return null
	if item_database.has(id):
		return item_database[id] as InvItemData
	if item_database.has(String(id)):
		return item_database[String(id)] as InvItemData
	return null


func _is_occupied(stack: InvStack) -> bool:
	return stack != null and stack.item != null


func _occupied_count() -> int:
	var count := 0
	for stack in inventory:
		if _is_occupied(stack):
			count += 1
	return count


func _find_empty_slot() -> int:
	for i in inventory.size():
		if not _is_occupied(inventory[i]):
			return i
	return -1


func _trim_trailing_empty() -> void:
	while not inventory.is_empty():
		var last: InvStack = inventory.back()
		if _is_occupied(last):
			break
		inventory.pop_back()


func _same_item(a: InvItemData, b: InvItemData) -> bool:
	if a == b:
		return true
	if a == null or b == null:
		return false
	return a.id != &"" and a.id == b.id
