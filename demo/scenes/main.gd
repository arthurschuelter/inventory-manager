extends Node2D

@onready var player: Player = $Player
@onready var pause_menu: PauseMenu = $UI/PauseMenu


func _ready() -> void:
	pause_menu.bind_inventory(player.inventory_manager)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	pause_menu.visible = get_tree().paused
