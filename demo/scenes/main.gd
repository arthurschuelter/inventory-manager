extends Node2D
## Demo scene controller that configures the player's inventory capacity and
## toggles the pause menu.

const ITEM_PICKUP_SCENE: PackedScene = preload("res://demo/scenes/item_pickup.tscn")

## Total inventory slots (4 rows x 8 columns in the demo panel).
@export var max_capacity: int = 32

## Player node whose inventory manager is configured by this scene.
@onready var player: Player = $Player
## Pause menu shown while the game is paused.
@onready var pause_menu: PauseMenu = $UI/PauseMenu

var _drop_index: int = 0


func _ready() -> void:
	player.inventory_manager.max_capacity = max_capacity
	pause_menu.bind_inventory(player.inventory_manager)
	pause_menu.item_dropped.connect(_on_inventory_item_dropped)
	pause_menu.context_action_selected.connect(_on_inventory_context_action_selected)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()


## Toggles the scene tree's paused state and shows or hides the pause menu.
func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	pause_menu.visible = get_tree().paused


func _on_inventory_item_dropped(item: InvItemData, quantity: int) -> void:
	if item == null or quantity <= 0:
		return
	var pickup: ItemPickup = ITEM_PICKUP_SCENE.instantiate()
	pickup.position = _next_drop_position()
	add_child(pickup)
	pickup.setup(item, quantity)


func _on_inventory_context_action_selected(item: InvItemData, action: StringName) -> void:
	if item == null:
		return
	print("Demo: context action '%s' on %s" % [String(action), item.display_name])


func _next_drop_position() -> Vector2:
	var viewport_size := get_viewport_rect().size
	var right_area_left := viewport_size.x * 0.68
	var x0 := right_area_left + 24.0
	var x1 := viewport_size.x - 24.0
	var x := x0 if _drop_index % 2 == 0 else x1
	var y := clampf(36.0 + float(_drop_index % 4) * 32.0, 24.0, viewport_size.y - 24.0)
	_drop_index += 1
	return Vector2(x, y)
