class_name InventorySlot
extends PanelContainer
## Displays one stack: item icon, quantity in the bottom-right corner, and
## emits hover signals so an [InventoryPanel] can show item details. Supports
## drag-and-drop between slots.

## Emitted when the mouse enters this slot, with [param slot] set to this slot.
signal hovered(slot: InventorySlot)
## Emitted when the mouse leaves this slot, with [param slot] set to this slot.
signal unhovered(slot: InventorySlot)
## Emitted when a slot is dropped onto this one, giving the source
## [param from_index] and this slot's [param to_index].
signal dropped(from_index: int, to_index: int)

## Texture rect displaying the item icon.
@onready var icon_rect: TextureRect = $Content/Icon
## Label displaying the stack quantity.
@onready var quantity_label: Label = $Content/QuantityLabel

## Item displayed by this slot, or null when the slot is empty.
var item_data: InvItemData = null
## Position of this slot in the inventory grid. Assigned by the panel.
var slot_index: int = -1


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


## Displays [param item] and its [param quantity]. Call after adding the slot
## to the scene tree so its child nodes are ready.
func setup(item: InvItemData, quantity: int = 1) -> void:
	item_data = item
	if item_data == null:
		icon_rect.texture = null
		quantity_label.text = ""
		return
	icon_rect.texture = item_data.icon
	quantity_label.text = str(quantity)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_data == null or slot_index < 0:
		return null
	var preview := TextureRect.new()
	preview.texture = item_data.icon
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.size = Vector2(18, 18)
	preview.modulate = Color(1.0, 1.0, 1.0, 0.85)
	set_drag_preview(preview)
	return {"type": "inventory_slot", "from_index": slot_index}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.get("type", "") != "inventory_slot":
		return false
	var from_index := int(data.get("from_index", -1))
	return from_index >= 0 and from_index != slot_index


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	dropped.emit(int(data.get("from_index", -1)), slot_index)


func _on_mouse_entered() -> void:
	self_modulate = Color(1.25, 1.25, 1.25, 1.0)
	hovered.emit(self)


func _on_mouse_exited() -> void:
	self_modulate = Color.WHITE
	unhovered.emit(self)
