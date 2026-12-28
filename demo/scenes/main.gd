extends Node2D
## Demo scene controller that configures the player's inventory capacity and
## toggles the pause menu.

## Total inventory slots (4 rows x 8 columns in the demo panel).
@export var max_capacity: int = 32

## Player node whose inventory manager is configured by this scene.
@onready var player: Player = $Player
## Pause menu shown while the game is paused.
@onready var pause_menu: PauseMenu = $UI/PauseMenu


func _ready() -> void:
	player.inventory_manager.max_capacity = max_capacity
	pause_menu.bind_inventory(player.inventory_manager)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()


## Toggles the scene tree's paused state and shows or hides the pause menu.
func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	pause_menu.visible = get_tree().paused
