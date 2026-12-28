class_name InventorySlot
extends PanelContainer
## Visual representation of one stack in an [InventoryPanel].

@onready var item_label: Label = $ItemLabel


## Displays [param item] and its [param quantity]. Call after adding the slot
## to the scene tree so [member item_label] is ready.
func setup(item: InvItemData, quantity: int = 1) -> void:
	if item == null:
		item_label.text = ""
		tooltip_text = ""
		return
	var text := item.display_name if item.display_name != "" else String(item.id)
	if quantity > 1:
		text = "%s x%d" % [text, quantity]
	item_label.text = text
	tooltip_text = item.description
