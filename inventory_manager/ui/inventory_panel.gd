class_name InventoryPanel
extends VBoxContainer
## Optional UI view for an [InventoryManager]. Owns no inventory state: it
## listens to the manager's [signal InventoryManager.inventory_changed] signal
## and rebuilds its slots from the manager.

## Scene used for each stack slot. Must have a script extending [InventorySlot]
## with a [code]setup(item, quantity)[/code] method.
@export var slot_scene: PackedScene

@onready var slots_container: VBoxContainer = $Slots
@onready var sort_button: Button = $SortButton

## The manager currently bound to this panel, if any.
var manager: InventoryManager = null


func _ready() -> void:
	if sort_button != null:
		sort_button.pressed.connect(_on_sort_pressed)
	refresh()


## Binds this panel to [param new_manager], replacing any previous binding.
func bind(new_manager: InventoryManager) -> void:
	if manager == new_manager:
		if is_node_ready():
			refresh()
		return
	if manager != null and manager.inventory_changed.is_connected(refresh):
		manager.inventory_changed.disconnect(refresh)
	manager = new_manager
	if manager != null:
		manager.inventory_changed.connect(refresh)
	if is_node_ready():
		refresh()


## Removes the current binding and clears all slots.
func unbind() -> void:
	bind(null)


## Rebuilds the slot list from [member manager]. Safe to call manually.
func refresh() -> void:
	if not is_node_ready():
		return
	for child in slots_container.get_children():
		slots_container.remove_child(child)
		child.queue_free()
	if manager == null:
		return
	for stack in manager.inventory:
		if stack == null or stack.item == null:
			continue
		var slot := _create_slot()
		if slot == null:
			continue
		slots_container.add_child(slot)
		slot.setup(stack.item, stack.quantity)


func _create_slot() -> InventorySlot:
	if slot_scene == null:
		return null
	var slot := slot_scene.instantiate() as InventorySlot
	if slot == null:
		push_warning("InventoryPanel: slot_scene root must use an InventorySlot script.")
		return null
	return slot


func _on_sort_pressed() -> void:
	if manager != null:
		manager.sort_inventory()
