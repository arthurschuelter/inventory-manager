extends Node2D
## Demo scene controller that loads the item database, restores and autosaves
## the player's inventory, toggles the pause menu, and spawns dropped items at
## the player's position.

const ITEM_PICKUP_SCENE: PackedScene = preload("res://demo/scenes/item_pickup.tscn")

## Total inventory slots (4 rows x 8 columns in the demo panel).
@export var max_capacity: int = 32
## JSON file listing every item definition (see [InvItemDatabase]).
@export_file("*.json") var item_database_path: String = "res://demo/data/items.json"
## Where the inventory is saved. It is loaded on startup and rewritten after
## every inventory change. Leave empty to disable saving.
@export var save_path: String = "user://inventory.json"

## Item definitions loaded from [member item_database_path].
var item_database := InvItemDatabase.new()

## Player node whose inventory manager is configured by this scene.
@onready var player: Player = $Player
## Pause menu shown while the game is paused.
@onready var pause_menu: PauseMenu = $UI/PauseMenu


func _ready() -> void:
	var error := item_database.load_file(item_database_path)
	if error != OK:
		push_error("Demo: could not load item database %s (%s)" % [item_database_path, error_string(error)])
	_resolve_world_pickups()

	player.inventory_manager.max_capacity = max_capacity
	load_inventory()
	player.inventory_manager.inventory_changed.connect(save_inventory)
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


## Restores the player's inventory from [member save_path], if a save exists.
func load_inventory() -> void:
	if save_path == "" or not FileAccess.file_exists(save_path):
		return
	var error := player.inventory_manager.load_from_file(save_path, item_database.items)
	if error != OK:
		push_warning("Demo: could not load save %s (%s)" % [save_path, error_string(error)])


## Writes the player's inventory to [member save_path].
func save_inventory() -> void:
	if save_path == "":
		return
	var error := player.inventory_manager.save_to_file(save_path)
	if error != OK:
		push_warning("Demo: could not save %s (%s)" % [save_path, error_string(error)])


func _resolve_world_pickups() -> void:
	for child in get_children():
		if not child is ItemPickup:
			continue
		var pickup := child as ItemPickup
		var item := item_database.get_item(pickup.item_id)
		if item == null:
			push_warning("Demo: pickup %s has unknown item id \"%s\"" % [pickup.name, pickup.item_id])
		pickup.setup(item, pickup.quantity)


func _on_inventory_item_dropped(item: InvItemData, quantity: int) -> void:
	if item == null or quantity <= 0:
		return
	var pickup: ItemPickup = ITEM_PICKUP_SCENE.instantiate()
	pickup.position = player.position
	# Insert before the player so the pickup draws beneath it and the UI.
	add_child(pickup)
	move_child(pickup, player.get_index())
	pickup.setup(item, quantity)


func _on_inventory_context_action_selected(item: InvItemData, action: StringName) -> void:
	if item == null:
		return
	print("Demo: context action '%s' on %s" % [String(action), item.display_name])
