extends RefCounted
## Demo tests for WASD input actions, player movement, dropped pickups, the
## JSON item database, and inventory autosave.

const PLAYER_SCENE := "res://demo/scenes/player.tscn"
const MAIN_SCENE := "res://demo/scenes/main.tscn"
const TEST_SAVE_PATH := "user://test_demo_inventory.json"


func run(t) -> void:
	await t.process_frame
	await _test_input_actions(t)
	await _test_player_movement(t)
	await _test_item_database(t)
	await _test_drop_spawns_at_player(t)
	await _test_save_and_load(t)


## Instances the main scene with saving redirected to [constant TEST_SAVE_PATH]
## so tests never touch the player's real save.
func _spawn_main(t) -> Node:
	var main = load(MAIN_SCENE).instantiate()
	main.save_path = TEST_SAVE_PATH
	t.root.add_child(main)
	await t.process_frame
	return main


func _test_item_database(t) -> void:
	var db := InvItemDatabase.new()
	t.check_eq(db.load_file("res://demo/data/items.json"), OK, "demo item database loads")
	var potion := db.get_item(&"potion")
	var coin := db.get_item(&"coin")
	t.check(potion != null and coin != null, "demo database defines potion and coin")
	if potion != null:
		t.check_eq(potion.max_stack, 10, "potion max_stack from data file")
		t.check(potion.usable, "potion is usable")
		t.check(potion.icon is AtlasTexture, "potion icon is an atlas region")
	if coin != null:
		t.check_eq(coin.max_stack, 100, "coin max_stack from data file")
		t.check(not coin.usable, "coin is not usable")

	DirAccess.remove_absolute(TEST_SAVE_PATH)
	var main = await _spawn_main(t)
	for child in main.get_children():
		if child is ItemPickup:
			var pickup := child as ItemPickup
			t.check(pickup.data != null and pickup.data.id == pickup.item_id, "%s resolves its item from the database" % pickup.name)
			t.check(pickup.data == main.item_database.get_item(pickup.item_id), "%s shares the database item" % pickup.name)
	main.queue_free()
	await t.process_frame


func _test_save_and_load(t) -> void:
	DirAccess.remove_absolute(TEST_SAVE_PATH)
	var main = await _spawn_main(t)
	var potion: InvItemData = main.item_database.get_item(&"potion")
	var coin: InvItemData = main.item_database.get_item(&"coin")
	t.check(not FileAccess.file_exists(TEST_SAVE_PATH), "no save is written before the inventory changes")
	main.player.inventory_manager.add_item(potion, 4)
	main.player.inventory_manager.add_item(coin, 7)
	main.player.inventory_manager.move_item(1, 5)
	t.check(FileAccess.file_exists(TEST_SAVE_PATH), "inventory changes autosave")
	main.queue_free()
	await t.process_frame

	var reloaded = await _spawn_main(t)
	var inventory: InventoryManager = reloaded.player.inventory_manager
	# Each scene loads its own database, so items match by id, not instance.
	t.check_eq(inventory.count_item(potion), 4, "reloaded scene restores potions")
	t.check_eq(inventory.count_item(coin), 7, "reloaded scene restores coins")
	t.check(inventory.inventory.size() == 6 and inventory.inventory[5] != null and inventory.inventory[5].item.id == &"coin", "reloaded scene restores slot positions")
	t.check(inventory.inventory[0].item == reloaded.item_database.get_item(&"potion"), "restored stacks use the new scene's database items")
	t.check_eq(inventory.max_capacity, 32, "reloaded scene keeps capacity")
	reloaded.queue_free()
	await t.process_frame
	DirAccess.remove_absolute(TEST_SAVE_PATH)


func _test_input_actions(t) -> void:
	var expected := {
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
		&"pause": [KEY_ENTER, KEY_ESCAPE],
	}
	for action: StringName in expected.keys():
		t.check(InputMap.has_action(action), "%s action exists" % String(action))
		var keys: Array = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys.append((event as InputEventKey).physical_keycode)
		for key in expected[action]:
			t.check(keys.has(key), "%s maps physical key %d" % [String(action), key])


func _test_player_movement(t) -> void:
	var player: Player = load(PLAYER_SCENE).instantiate()
	t.root.add_child(player)
	await t.process_frame

	var cases := [
		{"action": &"move_right", "label": "right", "x": 1.0, "y": 0.0, "animation": &"walk_right"},
		{"action": &"move_left", "label": "left", "x": -1.0, "y": 0.0, "animation": &"walk_left"},
		{"action": &"move_up", "label": "up", "x": 0.0, "y": -1.0, "animation": &"walk_up"},
		{"action": &"move_down", "label": "down", "x": 0.0, "y": 1.0, "animation": &"walk_down"},
	]
	for case in cases:
		var start := Vector2(100.0, 90.0)
		player.position = start
		player.velocity = Vector2.ZERO
		Input.action_press(case["action"])
		await t.physics_frame
		await t.physics_frame
		var moved: Vector2 = player.position - start
		var direction := Vector2(case["x"], case["y"])
		t.check(moved.dot(direction) > 0.0, "player moves %s with %s" % [case["label"], String(case["action"])])
		var cross_axis := moved.y if direction.x != 0.0 else moved.x
		t.check(is_zero_approx(cross_axis), "%s movement stays on its axis" % case["label"])
		t.check_eq(player.sprite.animation, case["animation"], "walking %s animation plays" % case["label"])
		Input.action_release(case["action"])
		await t.physics_frame
		await t.physics_frame
		t.check_eq(player.velocity, Vector2.ZERO, "player stops after releasing %s" % String(case["action"]))

	player.queue_free()
	await t.process_frame


func _test_drop_spawns_at_player(t) -> void:
	DirAccess.remove_absolute(TEST_SAVE_PATH)
	var main = await _spawn_main(t)

	var original_pickups: Array = []
	for child in main.get_children():
		if child is ItemPickup:
			original_pickups.append(child)

	var player: Player = main.player
	t.check(original_pickups.size() > 0, "main scene has world pickups")
	for pickup: ItemPickup in original_pickups:
		t.check(pickup.get_index() < player.get_index(), "%s draws below the player" % pickup.name)
	player.position = Vector2(42.0, 84.0)
	var potion: InvItemData = main.item_database.get_item(&"potion")
	player.inventory_manager.add_item(potion, 3)
	await t.process_frame

	var panel: InventoryPanel = main.pause_menu.inventory_panel
	panel.drop_slot._drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0})
	await t.process_frame

	var dropped: ItemPickup = null
	for child in main.get_children():
		if child is ItemPickup and not original_pickups.has(child):
			dropped = child
	t.check(dropped != null, "drop spawns a pickup in the scene")
	if dropped != null:
		t.check_eq(dropped.position, player.position, "dropped pickup spawns at the player's position")
		t.check(dropped.data == potion, "dropped pickup keeps the item data")
		t.check_eq(dropped.quantity, 3, "dropped pickup keeps the stack quantity")
		t.check(dropped.get_index() < player.get_index(), "dropped pickup draws below the player")
		t.check(dropped.get_index() < main.get_node("UI").get_index(), "dropped pickup draws below the UI")
	t.check(not player.inventory_manager.has_item(potion), "dropped stack leaves the inventory")

	main.queue_free()
	await t.process_frame
	DirAccess.remove_absolute(TEST_SAVE_PATH)
