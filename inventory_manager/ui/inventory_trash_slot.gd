class_name InventoryTrashSlot
extends PanelContainer
## Drop target for an [InventoryPanel]. Accepts dragged inventory slots and
## emits [signal item_dropped] so the panel can remove the dragged stack.

## Emitted when an inventory slot is dropped on this trash slot.
signal item_dropped(from_index: int)


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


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
