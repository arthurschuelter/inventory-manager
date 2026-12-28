extends RefCounted
## Unit tests for InvItemData, InvStack, and InventoryManager.


func run(t) -> void:
	await t.process_frame
	_test_add_and_stack(t)
	_test_invalid_inputs(t)
	_test_capacity(t)
	_test_remove_item(t)
	_test_move_and_slots(t)
	_test_remove_slot(t)
	_test_slot_transactions(t)
	_test_sort(t)
	_test_signals(t)
	_test_serialization(t)
	_test_file_persistence(t)
	_test_item_database(t)
	_test_clear(t)
	_test_item_matching(t)


func _make_item(id: StringName, display_name: String = "", max_stack: int = 1, sort_key: String = "") -> InvItemData:
	var item := InvItemData.new()
	item.id = id
	item.display_name = display_name
	item.max_stack = max_stack
	item.sort_key = sort_key
	return item


func _test_add_and_stack(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	var added: Array = []
	inv.item_added.connect(func(item: InvItemData, quantity: int) -> void:
		added.append([item, quantity])
	)

	t.check(inv.can_add(potion, 5), "can_add stackable item")
	t.check(inv.add_item(potion, 5), "add_item stacks across slots")
	t.check_eq(inv.inventory.size(), 2, "uses two slots for 5 items with max_stack 3")
	t.check_eq(inv.inventory[0].quantity, 3, "first stack full")
	t.check_eq(inv.inventory[1].quantity, 2, "second stack remainder")
	t.check_eq(inv.count_item(potion), 5, "count_item sums stacks")
	t.check(inv.has_item(potion), "has_item true when stored")
	t.check_eq(added.size(), 1, "item_added emitted once")
	t.check(added[0][0] == potion and added[0][1] == 5, "item_added carries item and quantity")

	t.check(inv.add_item(potion, 1), "add fills existing partial stack first")
	t.check_eq(inv.inventory[0].quantity, 3, "first stack stays full")
	t.check_eq(inv.inventory[1].quantity, 3, "partial stack filled")
	t.check_eq(inv.count_item(potion), 6, "count after topping up")

	var inv_empty := InventoryManager.new()
	var item := _make_item(&"stick", "Stick", 1)
	t.check(inv_empty.add_item(item), "default quantity is 1")
	t.check_eq(inv_empty.count_item(item), 1, "quantity stored")


func _test_invalid_inputs(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var zero_stack := _make_item(&"bad", "Bad", 0)
	var inv := InventoryManager.new()

	t.check(not inv.can_add(null), "can_add rejects null")
	t.check(not inv.can_add(potion, 0), "can_add rejects zero quantity")
	t.check(not inv.can_add(potion, -2), "can_add rejects negative quantity")
	t.check(not inv.can_add(zero_stack), "can_add rejects max_stack <= 0")
	t.check(not inv.add_item(null), "add_item rejects null")
	t.check(not inv.add_item(potion, 0), "add_item rejects zero quantity")
	t.check(inv.inventory.is_empty(), "failed adds leave inventory empty")

	t.check_eq(inv.count_item(null), 0, "count_item null is 0")
	t.check(not inv.has_item(null), "has_item null is false")
	t.check(not inv.remove_item(null), "remove_item rejects null")
	t.check(not inv.remove_item(potion, 0), "remove_item rejects zero quantity")
	t.check(not inv.remove_item(potion, 1), "remove_item fails when not stored")
	t.check(not inv.remove_slot(0), "remove_slot rejects empty inventory")
	t.check(not inv.move_item(0, 1), "move_item rejects empty source")
	t.check(inv.inventory.is_empty(), "invalid operations keep inventory empty")


func _test_capacity(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	inv.max_capacity = 2

	t.check(inv.can_add(potion, 6), "can_add exactly full capacity")
	t.check(not inv.can_add(potion, 7), "can_add rejects overflow")
	t.check(not inv.add_item(potion, 7), "add_item rejects atomic overflow")
	t.check(inv.inventory.is_empty(), "failed add does not partially add")
	t.check(inv.add_item(potion, 6), "add up to capacity")
	t.check(not inv.can_add(potion, 1), "cannot add when full")
	t.check_eq(inv.inventory.size(), 2, "two occupied slots")

	var unlimited := InventoryManager.new()
	unlimited.max_capacity = 0
	var coin := _make_item(&"coin", "Coin", 1)
	for i in 5:
		unlimited.add_item(coin)
	t.check_eq(unlimited.inventory.size(), 5, "max_capacity <= 0 allows unlimited slots")
	t.check(unlimited.can_add(coin, 100), "unlimited can_add accepts large quantity")


func _test_remove_item(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	inv.add_item(potion, 5)
	var removed: Array = []
	inv.item_removed.connect(func(item: InvItemData, quantity: int) -> void:
		removed.append([item, quantity])
	)

	t.check(inv.remove_item(potion, 4), "remove partial quantity across stacks")
	t.check_eq(inv.count_item(potion), 1, "count after partial removal")
	t.check_eq(inv.inventory.size(), 1, "trailing empty slot trimmed")
	t.check_eq(removed.size(), 1, "item_removed emitted")
	t.check(removed[0][0] == potion and removed[0][1] == 4, "item_removed reports removed quantity")
	t.check(not inv.remove_item(potion, 2), "remove more than stored fails")
	t.check_eq(inv.count_item(potion), 1, "failed remove leaves items")
	t.check(inv.remove_item(potion, 1), "remove remaining")
	t.check(inv.inventory.is_empty(), "inventory empty after removing all")


func _test_move_and_slots(t) -> void:
	var coin := _make_item(&"coin", "Coin", 100)
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	inv.max_capacity = 5
	inv.add_item(coin)

	var moved: Array = []
	inv.item_moved.connect(func(from_index: int, to_index: int) -> void:
		moved.append([from_index, to_index])
	)

	t.check(inv.move_item(0, 2), "move stack to later empty slot")
	t.check_eq(inv.inventory.size(), 3, "empty gap preserved")
	t.check(inv.inventory[0] == null, "source slot emptied")
	t.check(inv.inventory[2] != null and inv.inventory[2].item == coin, "coin moved to slot 2")
	t.check_eq(moved.size(), 1, "item_moved emitted")
	t.check(moved[0][0] == 0 and moved[0][1] == 2, "item_moved carries indices")

	t.check(inv.add_item(potion), "add fills first empty gap")
	t.check_eq(inv.inventory[0].item, potion, "new stack placed in gap")
	t.check_eq(inv.inventory[0].quantity, 1, "default quantity 1")
	t.check(inv.inventory[1] == null, "middle gap remains")

	t.check(inv.move_item(0, 2), "swap occupied slots")
	t.check_eq(inv.inventory[2].item, potion, "potion moved to slot 2")
	t.check_eq(inv.inventory[0].item, coin, "coin swapped to slot 0")

	t.check(inv.move_item(0, 0), "move to same slot succeeds")
	t.check(not inv.move_item(-1, 0), "negative source rejected")
	t.check(not inv.move_item(0, -1), "negative target rejected")
	t.check(not inv.move_item(0, 5), "target beyond max_capacity rejected")
	t.check(not inv.move_item(4, 0), "empty source rejected")
	t.check(not inv.move_item(0, 99), "target beyond max_capacity rejected without resizing")
	t.check_eq(inv.inventory.size(), 3, "failed moves do not resize")

	inv.remove_slot(2)
	t.check_eq(inv.inventory.size(), 1, "removing trailing slot trims empties")
	t.check(inv.inventory[0].item == coin, "remaining stack intact")


func _test_remove_slot(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var coin := _make_item(&"coin", "Coin", 100)
	var inv := InventoryManager.new()
	inv.add_item(potion, 3)
	inv.add_item(coin)
	var removed: Array = []
	inv.item_removed.connect(func(item: InvItemData, quantity: int) -> void:
		removed.append([item, quantity])
	)

	t.check(inv.remove_slot(0), "remove_slot removes full stack")
	t.check(not inv.has_item(potion), "removed stack gone")
	t.check_eq(inv.count_item(coin), 1, "other stack untouched")
	t.check_eq(removed.size(), 1, "item_removed emitted once")
	t.check(removed[0][0] == potion and removed[0][1] == 3, "reports full stack quantity")
	# Removing slot 0 leaves a gap, so coin stays at index 1.
	t.check(not inv.remove_slot(0), "removed slot becomes an empty gap")
	t.check(inv.remove_slot(1), "remove_slot at later gap index")
	t.check(inv.inventory.is_empty(), "inventory trimmed after removing coin")
	t.check(not inv.remove_slot(-1), "negative slot rejected")
	t.check(not inv.remove_slot(0), "empty inventory slot rejected")


func _test_slot_transactions(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var coin := _make_item(&"coin", "Coin", 10)
	var bad := _make_item(&"bad", "Bad", 0)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	var added: Array = []
	var removed: Array = []
	var changed: Array = []
	inv.item_added.connect(func(item: InvItemData, quantity: int) -> void:
		added.append([item, quantity])
	)
	inv.item_removed.connect(func(item: InvItemData, quantity: int) -> void:
		removed.append([item, quantity])
	)
	inv.inventory_changed.connect(func() -> void: changed.append(true))

	t.check_eq(inv.add_to_slot(1, potion, 2), 2, "add_to_slot creates stack in specific slot")
	t.check_eq(inv.inventory.size(), 2, "add_to_slot expands with gap for slot 1")
	t.check_eq(inv.inventory[0], null, "slot 0 remains empty gap")
	t.check_eq(inv.inventory[1].quantity, 2, "added quantity stored at slot 1")
	t.check_eq(added.size(), 1, "add_to_slot emits item_added")
	t.check(added[0][0] == potion and added[0][1] == 2, "item_added reports placed quantity")
	t.check_eq(changed.size(), 1, "add_to_slot emits inventory_changed")

	t.check_eq(inv.add_to_slot(1, potion, 3), 1, "add_to_slot merges up to max_stack")
	t.check_eq(inv.inventory[1].quantity, 3, "stack capped at max_stack")
	t.check_eq(inv.add_to_slot(1, coin, 1), 0, "add_to_slot rejects different item")
	t.check_eq(inv.add_to_slot(2, coin, 5), 5, "add_to_slot creates separate stack")
	t.check_eq(inv.add_to_slot(4, coin, 1), 0, "add_to_slot respects max_capacity")
	t.check_eq(inv.add_to_slot(-1, coin, 1), 0, "add_to_slot rejects negative slot")
	t.check_eq(inv.add_to_slot(0, null, 1), 0, "add_to_slot rejects null item")
	t.check_eq(inv.add_to_slot(0, coin, 0), 0, "add_to_slot rejects zero quantity")
	t.check_eq(inv.add_to_slot(0, bad, 1), 0, "add_to_slot rejects invalid max_stack")

	var taken := inv.take_from_slot(1, 1)
	t.check(taken != null and taken.item == potion and taken.quantity == 1, "take_from_slot returns partial stack")
	t.check_eq(inv.inventory[1].quantity, 2, "take_from_slot leaves remainder")
	t.check_eq(removed.size(), 1, "take_from_slot emits item_removed")
	t.check(removed[0][0] == potion and removed[0][1] == 1, "item_removed reports taken quantity")
	t.check_eq(taken.quantity, 1, "taken stack is detached")

	taken = inv.take_from_slot(1, 5)
	t.check(taken != null and taken.quantity == 2, "take_from_slot clamps to stack quantity")
	t.check_eq(inv.inventory[1], null, "taking whole stack leaves empty slot")
	t.check(inv.take_from_slot(0, 1) == null, "take_from_slot rejects empty slot")
	t.check(inv.take_from_slot(-1, 1) == null, "take_from_slot rejects negative slot")
	t.check(inv.take_from_slot(1, 0) == null, "take_from_slot rejects zero quantity")
	t.check(inv.take_from_slot(99, 1) == null, "take_from_slot rejects out-of-bounds slot")

	taken = inv.take_from_slot(2, 10)
	t.check(taken != null and taken.item == coin and taken.quantity == 5, "take_from_slot takes whole coin stack")
	t.check(inv.inventory.is_empty(), "taking last stack trims trailing empty slots")
	t.check_eq(changed.size(), 6, "slot transactions emit change once per mutation")


func _test_sort(t) -> void:
	var apple := _make_item(&"apple", "Apple", 3, "a")
	var mango := _make_item(&"mango", "Mango", 3, "m")
	var beta := _make_item(&"beta", "", 3)
	var zebra := _make_item(&"zebra", "Zebra", 3, "z")
	var inv := InventoryManager.new()
	inv.max_capacity = 5
	inv.add_item(zebra)
	inv.add_item(apple)
	inv.move_item(1, 4)
	inv.add_item(mango)
	inv.add_item(beta)

	var sorted_emits: Array = []
	var changed_emits: Array = []
	inv.inventory_sorted.connect(func() -> void: sorted_emits.append(true))
	inv.inventory_changed.connect(func() -> void: changed_emits.append(true))
	inv.sort_inventory()

	t.check_eq(inv.inventory.size(), 4, "sort compacts gaps")
	t.check_eq(inv.inventory[0].item, apple, "sort key a first")
	t.check_eq(inv.inventory[1].item, beta, "fallback to id for missing names")
	t.check_eq(inv.inventory[2].item, mango, "sort key m third")
	t.check_eq(inv.inventory[3].item, zebra, "sort key z last")
	t.check_eq(sorted_emits.size(), 1, "inventory_sorted emitted")
	t.check_eq(changed_emits.size(), 1, "inventory_changed emitted by sort")


func _test_signals(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	var changed: Array = []
	inv.inventory_changed.connect(func() -> void: changed.append(true))

	inv.add_item(potion)
	t.check_eq(changed.size(), 1, "add emits inventory_changed")
	inv.remove_item(potion)
	t.check_eq(changed.size(), 2, "remove emits inventory_changed")
	inv.add_item(potion)
	inv.move_item(0, 1)
	t.check_eq(changed.size(), 4, "move emits inventory_changed")
	inv.sort_inventory()
	t.check_eq(changed.size(), 5, "sort emits inventory_changed")
	inv.clear()
	t.check_eq(changed.size(), 6, "clear emits inventory_changed")


func _test_serialization(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var coin := _make_item(&"coin", "Coin", 100)
	var inv := InventoryManager.new()
	inv.max_capacity = 5
	inv.add_item(coin)
	inv.move_item(0, 3)
	inv.add_item(potion, 4)

	var data := inv.to_dict()
	t.check_eq(data["max_capacity"], 5, "to_dict stores max_capacity")
	t.check_eq(data["stacks"].size(), 3, "to_dict stores occupied stacks")
	t.check_eq(data["stacks"][0]["id"], "potion", "serializes id")
	t.check_eq(data["stacks"][0]["slot"], 0, "serializes slot 0")
	t.check_eq(data["stacks"][0]["quantity"], 3, "serializes quantity clamped to max_stack")
	t.check_eq(data["stacks"][1]["slot"], 1, "serializes slot 1")
	t.check_eq(data["stacks"][2]["id"], "coin", "serializes coin")
	t.check_eq(data["stacks"][2]["slot"], 3, "preserves empty slot gap")

	var rebuilt := InventoryManager.new()
	var changed: Array = []
	rebuilt.inventory_changed.connect(func() -> void: changed.append(true))
	rebuilt.from_dict(data, {&"potion": potion, &"coin": coin})
	t.check_eq(rebuilt.max_capacity, 5, "from_dict restores max_capacity")
	t.check_eq(changed.size(), 1, "from_dict emits inventory_changed once")
	t.check_eq(rebuilt.inventory.size(), 4, "from_dict preserves gap length")
	t.check(rebuilt.inventory[0].item == potion and rebuilt.inventory[0].quantity == 3, "restores slot 0")
	t.check(rebuilt.inventory[1].item == potion and rebuilt.inventory[1].quantity == 1, "restores slot 1")
	t.check(rebuilt.inventory[2] == null, "restores empty gap")
	t.check(rebuilt.inventory[3].item == coin, "restores slot 3")

	# Legacy entries without slot and String dictionary keys.
	var legacy := InventoryManager.new()
	legacy.from_dict(
		{"stacks": [{"id": "potion", "quantity": 2}, {"id": "coin", "quantity": 1}]},
		{"potion": potion, "coin": coin}
	)
	t.check_eq(legacy.inventory.size(), 2, "legacy sequential slots restored")
	t.check(legacy.inventory[0].item == potion and legacy.inventory[1].item == coin, "legacy order preserved")

	# Unknown items, invalid quantities/slots, and out-of-capacity slots ignored.
	var invalid := InventoryManager.new()
	invalid.max_capacity = 2
	invalid.from_dict({
		"max_capacity": 2,
		"stacks": [
			{"id": "unknown", "quantity": 1, "slot": 0},
			{"id": "potion", "quantity": 0, "slot": 0},
			{"id": "potion", "quantity": 1, "slot": -1},
			{"id": "potion", "quantity": 1, "slot": 2},
		],
	}, {&"potion": potion})
	t.check(invalid.inventory.is_empty(), "invalid save entries ignored")

	# Slot collision falls back to another open slot.
	var collided := InventoryManager.new()
	collided.from_dict({
		"max_capacity": 2,
		"stacks": [
			{"id": "potion", "quantity": 2, "slot": 0},
			{"id": "coin", "quantity": 1, "slot": 0},
		],
	}, {&"potion": potion, &"coin": coin})
	t.check_eq(collided.inventory[0].item, potion, "first colliding entry keeps slot")
	t.check_eq(collided.inventory[1].item, coin, "second colliding entry moves to free slot")


func _test_file_persistence(t) -> void:
	var path := "user://test_core_inventory.json"
	var potion := _make_item(&"potion", "Potion", 3)
	var coin := _make_item(&"coin", "Coin", 100)
	var inv := InventoryManager.new()
	inv.max_capacity = 6
	inv.add_item(potion, 2)
	inv.add_item(coin, 42)
	inv.move_item(1, 4)

	t.check_eq(inv.save_to_file(path), OK, "save_to_file succeeds")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	t.check(parsed is Dictionary and parsed.has("stacks"), "save file is JSON from to_dict")

	var loaded := InventoryManager.new()
	t.check_eq(loaded.load_from_file(path, {&"potion": potion, &"coin": coin}), OK, "load_from_file succeeds")
	t.check_eq(loaded.max_capacity, 6, "file round trip keeps max_capacity")
	t.check_eq(loaded.inventory.size(), 5, "file round trip keeps slot gaps")
	t.check(loaded.inventory[0].item == potion and loaded.inventory[0].quantity == 2, "file round trip keeps slot 0")
	t.check(loaded.inventory[4].item == coin and loaded.inventory[4].quantity == 42, "file round trip keeps slot 4")
	t.check_eq(typeof(loaded.inventory[4].quantity), TYPE_INT, "JSON numbers load back as ints")

	t.check_eq(loaded.load_from_file("user://missing_inventory.json"), ERR_FILE_NOT_FOUND, "missing save returns ERR_FILE_NOT_FOUND")
	t.check_eq(loaded.inventory.size(), 5, "failed load leaves the inventory unchanged")

	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	t.check_eq(loaded.load_from_file(path), ERR_PARSE_ERROR, "malformed save returns ERR_PARSE_ERROR")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[1, 2]")
	file.close()
	t.check_eq(loaded.load_from_file(path), ERR_INVALID_DATA, "non-object save returns ERR_INVALID_DATA")
	t.check_eq(loaded.inventory.size(), 5, "rejected saves leave the inventory unchanged")
	DirAccess.remove_absolute(path)


func _test_item_database(t) -> void:
	var db := InvItemDatabase.new()
	var added := db.load_dict({
		"items": [
			{
				"id": "sword",
				"display_name": "Sword",
				"description": "Sharp.",
				"icon": "res://icon.svg",
				"icon_region": [0, 0, 16, 16],
				"max_stack": 1,
				"equipable": true,
			},
			{"id": "gem", "max_stack": 50.0, "icon": "res://icon.svg"},
			{"display_name": "No id"},
			{"id": "sword", "display_name": "Duplicate"},
			"not an object",
		],
	})
	t.check_eq(added, 2, "load_dict adds only valid, unique entries")
	t.check_eq(db.get_ids().size(), 2, "database holds two items")
	var sword := db.get_item(&"sword")
	t.check(sword != null and sword.display_name == "Sword", "first definition of a duplicate id wins")
	t.check(sword.equipable and not sword.usable, "flags load with defaults for missing ones")
	t.check(sword.icon is AtlasTexture, "icon_region builds an AtlasTexture")
	if sword.icon is AtlasTexture:
		t.check_eq((sword.icon as AtlasTexture).region, Rect2(0, 0, 16, 16), "atlas region matches")
	var gem := db.get_item(&"gem")
	t.check_eq(gem.max_stack, 50, "max_stack loads as int")
	t.check(gem.icon is Texture2D and not gem.icon is AtlasTexture, "icon without region loads directly")
	t.check_eq(gem.display_name, "", "missing fields keep defaults")
	t.check(db.get_item(&"missing") == null, "unknown id returns null")
	t.check(not db.add_item(_make_item(&"gem")), "add_item rejects taken ids")
	t.check(db.add_item(_make_item(&"rope")), "add_item registers new ids")

	var inv := InventoryManager.new()
	inv.from_dict({"stacks": [{"id": "gem", "quantity": 3, "slot": 1}]}, db.items)
	t.check(inv.inventory[1].item == gem, "database items plug into from_dict")

	var path := "user://test_item_database.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"items": [{"id": "shell"}]}))
	file.close()
	var from_file := InvItemDatabase.new()
	t.check_eq(from_file.load_file(path), OK, "load_file succeeds")
	t.check(from_file.has_item(&"shell"), "load_file registers items")
	t.check_eq(from_file.load_file("user://missing_items.json"), ERR_FILE_NOT_FOUND, "missing database file errors")
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ broken")
	file.close()
	t.check_eq(from_file.load_file(path), ERR_PARSE_ERROR, "malformed database file errors")
	t.check_eq(from_file.get_ids().size(), 1, "failed load adds nothing")
	DirAccess.remove_absolute(path)

	var res_db := InvItemDatabase.new()
	t.check_eq(res_db.load_dict({"items": [{"id": "rel", "icon": "icon.svg"}]}, "res://"), 1, "relative icon entry loads")
	t.check(res_db.get_item(&"rel").icon != null, "relative icon resolves against base_dir")
	db.clear()
	t.check(db.get_ids().is_empty(), "clear empties the database")


func _test_clear(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	var changed: Array = []
	inv.inventory_changed.connect(func() -> void: changed.append(true))
	inv.clear()
	t.check_eq(changed.size(), 0, "clear on empty inventory emits nothing")
	inv.add_item(potion)
	t.check_eq(changed.size(), 1, "add emits change")
	inv.clear()
	t.check(inv.inventory.is_empty(), "clear empties inventory")
	t.check_eq(changed.size(), 2, "clear emits change once")


func _test_item_matching(t) -> void:
	var first := _make_item(&"potion", "Potion", 3)
	var second := _make_item(&"potion", "Potion", 3)
	var other := _make_item(&"coin", "Coin", 10)
	var inv := InventoryManager.new()
	inv.add_item(first, 2)
	inv.add_item(second, 2)
	t.check_eq(inv.count_item(first), 4, "items with same id stack/count together")
	t.check_eq(inv.inventory.size(), 2, "second resource fills first stack then new slot")
	inv.add_item(other)
	t.check_eq(inv.inventory.size(), 3, "different ids use separate slots")
	t.check_eq(inv.inventory[2].item, other, "other item stored separately")
