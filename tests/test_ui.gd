extends RefCounted
## UI tests for InventoryPanel, InventorySlot, InventoryTrashSlot, and tooltips.

const PANEL_SCENE := "res://inventory_manager/ui/inventory_panel.tscn"


func run(t) -> void:
	await t.process_frame
	await _test_panel_slots(t)
	await _test_panel_interactions(t)
	await _test_tooltip(t)


func _make_item(id: StringName, display_name: String, max_stack: int, description: String = "") -> InvItemData:
	var item := InvItemData.new()
	item.id = id
	item.display_name = display_name
	item.description = description
	item.max_stack = max_stack
	return item


func _make_panel(t) -> InventoryPanel:
	var panel: InventoryPanel = load(PANEL_SCENE).instantiate()
	t.root.add_child(panel)
	return panel


func _test_panel_slots(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_item(potion, 2)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	t.check_eq(panel.slots_container.columns, 8, "default panel columns is 8")
	t.check_eq(panel.slots_container.columns, panel.columns, "grid columns matches panel setting")
	t.check_eq(panel.slots_container.get_child_count(), 4, "panel creates max_capacity slots")

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	var slot1: InventorySlot = panel.slots_container.get_child(1)
	t.check_eq(slot0.slot_index, 0, "slot 0 index assigned")
	t.check(slot0.item_data == potion, "slot 0 has item")
	t.check_eq(slot0.quantity_label.text, "2", "slot 0 shows quantity")
	t.check(slot1.item_data == null, "empty slot rendered")
	t.check_eq(slot1.quantity_label.text, "", "empty slot has no quantity")

	inv.add_item(potion, 2)
	await t.process_frame
	slot0 = panel.slots_container.get_child(0)
	slot1 = panel.slots_container.get_child(1)
	t.check_eq(slot0.quantity_label.text, "3", "panel refreshes on add: full stack")
	t.check_eq(slot1.quantity_label.text, "1", "panel refreshes on add: new stack")
	t.check(slot1.item_data == potion, "new stack slot populated")

	panel.unbind()
	await t.process_frame
	t.check_eq(panel.slots_container.get_child_count(), 0, "unbind clears slots")
	panel.queue_free()
	await t.process_frame


func _test_panel_interactions(t) -> void:
	var potion := _make_item(&"potion", "Potion", 3)
	var coin := _make_item(&"coin", "Coin", 100)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_item(potion, 2)
	inv.add_item(coin)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	var slot1: InventorySlot = panel.slots_container.get_child(1)
	var slot3: InventorySlot = panel.slots_container.get_child(3)

	# Drop data validation helpers.
	t.check(slot3._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0}), "slot accepts inventory drag")
	t.check(not slot3._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 3}), "slot rejects drop from itself")
	t.check(not slot3._can_drop_data(Vector2.ZERO, {"type": "other"}), "slot rejects unrelated drag")
	t.check(panel.trash_slot._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0}), "trash accepts inventory drag")
	t.check(not panel.trash_slot._can_drop_data(Vector2.ZERO, {"type": "other"}), "trash rejects unrelated drag")
	t.check(not panel.trash_slot._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": -1}), "trash rejects invalid index")

	# Drop slot 0 onto empty slot 3 -> move.
	slot3._drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0})
	await t.process_frame
	t.check(inv.inventory[3] != null and inv.inventory[3].item == potion, "dropping on empty slot moves stack")
	t.check_eq(inv.inventory[0], null, "source slot emptied after move")
	t.check(panel.slots_container.get_child(3).item_data == potion, "panel shows moved stack")

	# Drop slot 3 onto occupied slot 1 -> swap.
	slot1 = panel.slots_container.get_child(1)
	slot1._drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 3})
	await t.process_frame
	t.check(inv.inventory[1].item == potion, "potion swapped into slot 1")
	t.check(inv.inventory[3].item == coin, "coin swapped into slot 3")

	# Drop slot 1 onto trash -> remove whole stack.
	panel.trash_slot._drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 1})
	await t.process_frame
	t.check(not inv.has_item(potion), "trash drop removes whole stack")
	t.check(inv.count_item(coin) == 1, "trash drop leaves other items")
	t.check(panel.slots_container.get_child(1).item_data == null, "trash drop clears slot in UI")

	# Sort button forwards to manager.sort_inventory().
	inv.add_item(potion)
	await t.process_frame
	panel.sort_button.pressed.emit()
	await t.process_frame
	t.check(inv.inventory[0].item == coin, "sort button places coin first")
	t.check(inv.inventory[1].item == potion, "sort button places potion second")
	t.check(panel.slots_container.get_child(0).item_data == coin, "panel reflects sorted order")

	panel.queue_free()
	await t.process_frame


func _test_tooltip(t) -> void:
	var description := "A long potion description that should wrap across multiple lines inside the fixed width tooltip without growing to the height of the window."
	var potion := _make_item(&"potion", "Potion", 3, description)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_item(potion)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	var slot1: InventorySlot = panel.slots_container.get_child(1)
	var box := panel.description_box

	t.check(not box.visible, "tooltip hidden initially")
	slot0.hovered.emit(slot0)
	t.check(box.visible, "hover shows tooltip")
	t.check_eq(panel.description_name.text, "Potion", "tooltip shows item name")
	t.check_eq(panel.description_text.text, description, "tooltip shows description")
	t.check_eq(box.size.x, 110.0, "tooltip keeps configured width on first hover")
	t.check(box.size.y > 25.0 and box.size.y < 120.0, "wrapped tooltip height is reasonable on first hover")

	panel._position_description_at(Vector2(100.0, 50.0))
	t.check_eq(box.global_position, Vector2(104.0, 54.0), "tooltip top-left offset 4px from cursor")

	var viewport_size: Vector2 = panel.get_viewport_rect().size
	panel._position_description_at(viewport_size + Vector2(100.0, 100.0))
	var expected := Vector2(
		viewport_size.x - box.size.x,
		viewport_size.y - box.size.y
	)
	t.check_eq(box.global_position, expected, "tooltip clamps to viewport edges")

	slot0.unhovered.emit(slot0)
	t.check(not box.visible, "unhover hides tooltip")
	slot1.hovered.emit(slot1)
	t.check(not box.visible, "hovering empty slot does not show tooltip")

	panel.queue_free()
	await t.process_frame
