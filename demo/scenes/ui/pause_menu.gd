extends Control
class_name PauseMenu
## Demo pause screen that hosts and binds an [InventoryPanel].

## Inventory panel instance owned by this menu.
@onready var inventory_panel: InventoryPanel = $InventoryPanel


func _ready() -> void:
	visible = false


## Binds [param manager] to the menu's [member inventory_panel].
func bind_inventory(manager: InventoryManager) -> void:
	inventory_panel.bind(manager)
