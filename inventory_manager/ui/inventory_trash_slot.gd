class_name InventoryTrashSlot
extends PanelContainer
## Drop target for an [InventoryPanel]. Accepts dragged inventory slots and
## emits [signal item_dropped] so the panel can remove the dragged stack.
## Clicking it emits [signal clicked] so a click-held stack can be discarded.

## Emitted when an inventory slot is dropped on this trash slot.
signal item_dropped(from_index: int)
## Emitted when the trash slot is clicked.
signal clicked()


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and (
			mouse_event.button_index == MOUSE_BUTTON_LEFT
			or mouse_event.button_index == MOUSE_BUTTON_RIGHT
		):
			accept_event()
			clicked.emit()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.get("type", "") != "inventory_slot":
		return false
	return int(data.get("from_index", -1)) >= 0


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	item_dropped.emit(int(data.get("from_index", -1)))


func _on_mouse_entered() -> void:
	self_modulate = Color(1.35, 0.75, 0.75, 1.0)


func _on_mouse_exited() -> void:
	self_modulate = Color.WHITE
