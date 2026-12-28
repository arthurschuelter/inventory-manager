class_name InventorySlot
extends PanelContainer
## Displays one stack: item icon, quantity in the bottom-right corner, and
## emits hover signals so an [InventoryPanel] can show item details.

signal hovered(slot: InventorySlot)
signal unhovered(slot: InventorySlot)

@onready var icon_rect: TextureRect = $Content/Icon
@onready var quantity_label: Label = $Content/QuantityLabel

var item_data: InvItemData = null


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


func _on_mouse_entered() -> void:
	self_modulate = Color(1.25, 1.25, 1.25, 1.0)
	hovered.emit(self)


func _on_mouse_exited() -> void:
	self_modulate = Color.WHITE
	unhovered.emit(self)
