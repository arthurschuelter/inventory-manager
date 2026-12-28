class_name InvStack
extends Resource
## A stack of one item type stored inside an [InventoryManager].

## The item stored in this stack.
@export var item: InvItemData
## Number of units in this stack.
@export var quantity: int = 1


func _init(p_item: InvItemData = null, p_quantity: int = 1) -> void:
	item = p_item
	quantity = p_quantity
