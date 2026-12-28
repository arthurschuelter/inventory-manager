extends Control
class_name PauseMenu
## Demo pause screen that hosts and binds an [InventoryPanel].
## Forwards the panel's [signal InventoryPanel.item_dropped] and
## [signal InventoryPanel.context_action_selected] signals to the demo.

## Emitted when the player drops an item out of the inventory.
signal item_dropped(item: InvItemData, quantity: int)
## Emitted when the player picks Use or Equip from an item's context menu.
signal context_action_selected(item: InvItemData, action: StringName)

## Inventory panel instance owned by this menu.
@onready var inventory_panel: InventoryPanel = $InventoryPanel


func _ready() -> void:
	visible = false
	inventory_panel.item_dropped.connect(_on_inventory_item_dropped)
	inventory_panel.context_action_selected.connect(_on_inventory_context_action_selected)


## Binds [param manager] to the menu's [member inventory_panel].
func bind_inventory(manager: InventoryManager) -> void:
	inventory_panel.bind(manager)


func _on_inventory_item_dropped(item: InvItemData, quantity: int) -> void:
	item_dropped.emit(item, quantity)


func _on_inventory_context_action_selected(item: InvItemData, action: StringName) -> void:
	context_action_selected.emit(item, action)
