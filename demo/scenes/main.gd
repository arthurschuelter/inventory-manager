extends Node2D

var is_paused: bool = false
@onready var player: Player = $Player
@onready var pause_menu: PauseMenu = $UI/PauseMenu


func _ready() -> void:
	pause_menu.bind_inventory(player.inventory_manager)


func _process(_delta: float) -> void:
	handle_pause()


func handle_pause() -> void:
	if Input.is_action_just_pressed("pause"):
		is_paused = not is_paused
		player.is_game_paused = is_paused
		pause_menu.visible = is_paused
