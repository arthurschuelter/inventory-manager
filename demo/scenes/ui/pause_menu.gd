extends Control
class_name PauseMenu

@onready var inventory_panel: InventoryPanel = $InventoryPanel


func _ready() -> void:
	visible = false


func bind_inventory(manager: InventoryManager) -> void:
	inventory_panel.bind(manager)
