extends RefCounted
## UI tests for InventoryPanel, InventorySlot, InventoryTrashSlot, and tooltips.

const PANEL_SCENE := "res://inventory_manager/ui/inventory_panel.tscn"


func run(t) -> void:
	await t.process_frame
	await _test_panel_slots(t)
	await _test_panel_interactions(t)
	await _test_click_left_hold(t)
	await _test_ctrl_click_unit(t)
	await _test_macos_ctrl_click_unit(t)
	await _test_ctrl_click_gathers_units(t)
	await _test_ctrl_click_empty_keeps_holding(t)
	await _test_click_merge_and_swap(t)
	await _test_click_trash_and_cancel(t)
	await _test_drop_slot(t)
	await _test_context_menu(t)
	await _test_tooltip(t)
	await _test_tooltip_disabled_while_holding(t)


func _make_item(
	id: StringName,
	display_name: String,
	max_stack: int,
	description: String = "",
	icon: Texture2D = null
) -> InvItemData:
	var item := InvItemData.new()
	item.id = id
	item.display_name = display_name
	item.description = description
	item.max_stack = max_stack
	item.icon = icon
	return item


func _left_click(slot: InventorySlot) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	slot._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	slot._gui_input(release)


func _right_click(slot: InventorySlot) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	slot._gui_input(press)


func _ctrl_left_click(slot: InventorySlot) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.ctrl_pressed = true
	slot._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.ctrl_pressed = true
	slot._gui_input(release)


## Simulates macOS, which reports ctrl + left click as a right-button press and
## release with ctrl held. [param release_ctrl] mimics letting go of ctrl first.
func _mac_ctrl_click(slot: InventorySlot, release_ctrl: bool = true) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.ctrl_pressed = true
	slot._gui_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	release.ctrl_pressed = release_ctrl
	slot._gui_input(release)


func _test_macos_ctrl_click_unit(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 4)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	_mac_ctrl_click(slot0)
	await t.process_frame
	t.check(not panel.context_menu.visible, "macOS ctrl+click does not open the context menu")
	t.check(panel.has_held_stack(), "macOS ctrl+click picks up a unit")
	t.check_eq(panel.held_stack.quantity, 1, "macOS ctrl+click holds a single unit")
	t.check_eq(inv.inventory[0].quantity, 3, "macOS ctrl+click leaves the rest")

	_mac_ctrl_click(panel.slots_container.get_child(0) as InventorySlot, false)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 2, "macOS ctrl+click completes when ctrl is released first")

	_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	_right_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check(panel.context_menu.visible, "plain right click still opens the context menu")

	panel.queue_free()
	await t.process_frame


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


func _test_click_left_hold(t) -> void:
	var texture := PlaceholderTexture2D.new()
	var potion := _make_item(&"potion", "Potion", 5, "", texture)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	t.check(slot0.panel == panel, "slot knows its panel")
	_left_click(slot0)
	await t.process_frame

	t.check(panel.has_held_stack(), "left click picks up a stack")
	t.check(panel.held_stack.item == potion, "held stack has the clicked item")
	t.check_eq(panel.held_stack.quantity, 3, "left click holds the whole stack")
	t.check(not inv.has_item(potion), "held stack is detached from inventory")
	t.check(panel.held_preview != null, "held preview is visible")
	var content := panel.held_preview.get_node("Content") as Control
	t.check_eq(content.position, Vector2(4.0, 4.0), "held preview sits bottom-right of cursor")
	t.check_eq(content.size, Vector2(24.0, 24.0), "held preview keeps slot size")
	var icon := content.get_node("Icon") as TextureRect
	t.check(icon.texture == texture, "held preview shows the item icon")
	var count := content.get_node("QuantityLabel") as Label
	t.check_eq(count.text, "3", "held preview shows the stack quantity")
	t.check_eq(count.horizontal_alignment, HORIZONTAL_ALIGNMENT_RIGHT, "quantity is right aligned")
	t.check_eq(count.vertical_alignment, VERTICAL_ALIGNMENT_BOTTOM, "quantity is bottom aligned")

	panel._position_held_preview_at(Vector2(100.0, 50.0))
	t.check_eq(panel.held_preview.global_position, Vector2(100.0, 50.0), "held preview follows cursor origin")

	var slot3: InventorySlot = panel.slots_container.get_child(3)
	_left_click(slot3)
	await t.process_frame
	t.check(not panel.has_held_stack(), "second left click drops the held stack")
	t.check(panel.held_preview == null, "held preview is removed after drop")
	t.check(inv.inventory[3] != null and inv.inventory[3].item == potion, "stack dropped into target slot")
	t.check_eq(inv.inventory[3].quantity, 3, "dropped stack keeps quantity")
	t.check_eq(inv.count_item(potion), 3, "no items lost on drop")
	var shown_slot: InventorySlot = panel.slots_container.get_child(3)
	t.check(shown_slot.item_data == potion, "panel shows dropped stack in target slot")

	panel.queue_free()
	await t.process_frame


func _test_ctrl_click_unit(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 4)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	_right_click(slot0)
	await t.process_frame
	t.check(not panel.has_held_stack(), "plain right click no longer picks up a unit")
	t.check_eq(inv.inventory[0].quantity, 4, "plain right click leaves stack untouched")

	_ctrl_left_click(slot0)
	await t.process_frame
	t.check(panel.has_held_stack(), "ctrl+left click picks up one unit")
	t.check_eq(panel.held_stack.quantity, 1, "ctrl+left click holds a single unit")
	t.check(panel.held_is_partial, "unit pickup is marked partial")
	t.check_eq(inv.inventory[0].quantity, 3, "source stack keeps the rest")
	var count := panel.held_preview.get_node("Content/QuantityLabel") as Label
	t.check_eq(count.text, "1", "held preview shows quantity 1")

	var slot1: InventorySlot = panel.slots_container.get_child(1)
	_left_click(slot1)
	await t.process_frame
	t.check(not panel.has_held_stack(), "clicking a slot drops the held unit")
	t.check(inv.inventory[0] != null and inv.inventory[0].quantity == 3, "origin stack unchanged")
	t.check(inv.inventory[1] != null and inv.inventory[1].item == potion, "unit placed in target slot")
	t.check_eq(inv.inventory[1].quantity, 1, "target receives exactly one unit")

	panel.queue_free()
	await t.process_frame


func _test_ctrl_click_gathers_units(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)
	inv.add_to_slot(2, potion, 3)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	_ctrl_left_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 1, "first ctrl+left click holds one unit")

	_ctrl_left_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 2, "ctrl+left clicking same slot picks another unit")
	t.check_eq(inv.inventory[0].quantity, 1, "origin stack loses another unit")
	var count := panel.held_preview.get_node("Content/QuantityLabel") as Label
	t.check_eq(count.text, "2", "held preview updates gathered quantity")

	_ctrl_left_click(panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 3, "ctrl+left clicking another same-item slot picks another unit")
	t.check_eq(inv.inventory[2].quantity, 2, "other same-item stack loses one unit")
	count = panel.held_preview.get_node("Content/QuantityLabel") as Label
	t.check_eq(count.text, "3", "preview reflects all gathered units")
	t.check(panel.held_is_partial, "gathered held stack stays partial")
	t.check_eq(panel.held_origin_index, 0, "held origin stays at initial slot")
	t.check_eq(inv.count_item(potion) + panel.held_stack.quantity, 6, "no units lost while gathering")

	_left_click(panel.slots_container.get_child(3) as InventorySlot)
	await t.process_frame
	t.check(not panel.has_held_stack(), "left click drops gathered stack")
	t.check_eq(inv.inventory[3].quantity, 3, "gathered stack dropped together")
	t.check_eq(inv.inventory[0].quantity, 1, "origin remainder stays in place")
	t.check_eq(inv.inventory[2].quantity, 2, "source stack remainder stays in place")
	t.check_eq(inv.count_item(potion), 6, "all units preserved after drop")

	panel.queue_free()
	await t.process_frame

	# Gathering stops at max_stack without dropping the held stack.
	var capped_potion := _make_item(&"potion", "Potion", 3)
	var capped := InventoryManager.new()
	capped.max_capacity = 3
	capped.add_to_slot(0, capped_potion, 2)
	capped.add_to_slot(1, capped_potion, 2)
	var cap_panel := _make_panel(t)
	cap_panel.bind(capped)
	await t.process_frame

	_ctrl_left_click(cap_panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	_ctrl_left_click(cap_panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	_ctrl_left_click(cap_panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check_eq(cap_panel.held_stack.quantity, 3, "gathering fills up to max_stack")
	t.check_eq(capped.inventory.size(), 1, "fully gathered trailing stack is trimmed")
	t.check_eq(capped.inventory[0].quantity, 1, "first source keeps its remaining unit")
	_ctrl_left_click(cap_panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check_eq(cap_panel.held_stack.quantity, 3, "held stack never exceeds max_stack")
	t.check_eq(capped.inventory[0].quantity, 1, "source untouched when held stack is full")
	t.check(cap_panel.has_held_stack(), "ctrl+left click on same item when full keeps holding")

	cap_panel.queue_free()
	await t.process_frame


func _test_ctrl_click_empty_keeps_holding(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 4)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	_left_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 4, "left click holds full stack")

	_ctrl_left_click(panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	t.check(panel.has_held_stack(), "ctrl+left click on empty slot keeps holding")
	t.check_eq(panel.held_stack.quantity, 3, "held stack loses one unit")
	t.check(inv.inventory[2] != null and inv.inventory[2].item == potion, "empty slot receives the item")
	t.check_eq(inv.inventory[2].quantity, 1, "empty slot receives exactly one unit")
	t.check_eq(inv.count_item(potion) + panel.held_stack.quantity, 4, "placed and held units add up")
	var count := panel.held_preview.get_node("Content/QuantityLabel") as Label
	t.check_eq(count.text, "3", "held preview updates after placing one unit")

	_ctrl_left_click(panel.slots_container.get_child(3) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 2, "ctrl+left click places another single unit")
	t.check_eq(inv.inventory[3].quantity, 1, "second empty slot receives one unit")

	panel.cancel_held_stack()
	await t.process_frame
	t.check(not panel.has_held_stack(), "cancel ends holding")
	t.check_eq(inv.inventory[0].quantity, 2, "held remainder returns to origin slot")
	t.check_eq(inv.inventory[2].quantity, 1, "previously placed unit stays in slot 2")
	t.check_eq(inv.inventory[3].quantity, 1, "previously placed unit stays in slot 3")
	t.check_eq(inv.count_item(potion), 4, "total count preserved after splitting")

	panel.queue_free()
	await t.process_frame

	# Placing the final held unit clears the held state and preview.
	var last_inv := InventoryManager.new()
	last_inv.max_capacity = 4
	last_inv.add_to_slot(0, potion, 1)
	var last_panel := _make_panel(t)
	last_panel.bind(last_inv)
	await t.process_frame

	_left_click(last_panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	_ctrl_left_click(last_panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	t.check(not last_panel.has_held_stack(), "placing last unit ends holding")
	t.check(last_panel.held_preview == null, "held preview removed after last unit")
	t.check(last_inv.inventory[2] != null and last_inv.inventory[2].quantity == 1, "last unit placed in empty slot")

	last_panel.queue_free()
	await t.process_frame


func _test_click_merge_and_swap(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var coin := _make_item(&"coin", "Coin", 100)

	# Merge held stack into a partial same-item stack; overflow returns to origin.
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)
	inv.add_to_slot(2, potion, 4)
	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	_left_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	_left_click(panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	t.check(not panel.has_held_stack(), "merge drop ends holding")
	t.check_eq(inv.inventory[2].quantity, 5, "target stack filled to max_stack")
	t.check_eq(inv.inventory[0].quantity, 2, "overflow returned to origin slot")
	t.check_eq(inv.count_item(potion), 7, "merge preserves total quantity")

	panel.queue_free()
	await t.process_frame

	# Swap held whole stack with a different item stack.
	var swap_inv := InventoryManager.new()
	swap_inv.max_capacity = 4
	swap_inv.add_to_slot(0, potion, 2)
	swap_inv.add_to_slot(1, coin, 10)
	var swap_panel := _make_panel(t)
	swap_panel.bind(swap_inv)
	await t.process_frame

	_left_click(swap_panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	_left_click(swap_panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check(not swap_panel.has_held_stack(), "swap drop ends holding")
	t.check(swap_inv.inventory[1].item == potion and swap_inv.inventory[1].quantity == 2, "held stack swapped into target")
	t.check(swap_inv.inventory[0].item == coin and swap_inv.inventory[0].quantity == 10, "target stack swapped into origin")
	t.check_eq(swap_inv.count_item(potion), 2, "swap preserves held item count")

	# A single unit picked with ctrl+left click cannot swap with a different stack.
	swap_inv.add_to_slot(2, potion, 4)
	await t.process_frame
	_ctrl_left_click(swap_panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	_left_click(swap_panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check(not swap_panel.has_held_stack(), "invalid unit drop returns unit to origin")
	t.check_eq(swap_inv.inventory[2].quantity, 4, "unit returned to source stack")
	t.check(swap_inv.inventory[0].item == coin, "different stack left untouched")

	swap_panel.queue_free()
	await t.process_frame


func _test_click_trash_and_cancel(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var coin := _make_item(&"coin", "Coin", 100)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)
	inv.add_to_slot(1, coin, 5)
	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	_left_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	panel.trash_slot.clicked.emit()
	await t.process_frame
	t.check(not panel.has_held_stack(), "trash click discards held stack")
	t.check(not inv.has_item(potion), "trash click removes whole held stack")
	t.check_eq(inv.count_item(coin), 5, "trash click leaves other items untouched")
	t.check(panel.held_preview == null, "trash click hides held preview")

	_ctrl_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check_eq(panel.held_stack.quantity, 1, "ctrl+left click grabs one coin")
	panel.trash_slot.clicked.emit()
	await t.process_frame
	t.check(not panel.has_held_stack(), "trash click discards held unit")
	t.check_eq(inv.inventory[1].quantity, 4, "source stack keeps remaining coins")

	_ctrl_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	panel.cancel_held_stack()
	await t.process_frame
	t.check(not panel.has_held_stack(), "cancel returns held stack")
	t.check_eq(inv.inventory[1].quantity, 4, "cancelled unit returned to origin")

	_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check(panel.has_held_stack(), "holding stack before panel hides")
	panel.visible = false
	await t.process_frame
	t.check(not panel.has_held_stack(), "hiding panel cancels held stack")
	t.check(panel.held_preview == null, "hiding panel removes held preview")
	t.check_eq(inv.count_item(coin), 4, "hidden panel returns held stack to inventory")
	panel.visible = true
	await t.process_frame

	panel.queue_free()
	await t.process_frame


func _test_drop_slot(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	t.check(panel.drop_slot != null, "panel has a drop slot")
	t.check_eq(panel.drop_slot.get_index(), panel.trash_slot.get_index() - 1, "drop slot sits left of trash slot")
	t.check_eq(panel.drop_slot.custom_minimum_size, Vector2(24.0, 24.0), "drop slot matches trash size")
	t.check(panel.drop_slot.position.x < panel.trash_slot.position.x, "drop slot is left of trash horizontally")

	var dropped: Array = []
	panel.item_dropped.connect(func(item: InvItemData, quantity: int) -> void:
		dropped.append([item, quantity])
	)
	t.check(panel.drop_slot._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0}), "drop slot accepts inventory drag")
	t.check(not panel.drop_slot._can_drop_data(Vector2.ZERO, {"type": "other"}), "drop slot rejects unrelated drag")
	t.check(not panel.drop_slot._can_drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": -1}), "drop slot rejects invalid index")
	panel.drop_slot._drop_data(Vector2.ZERO, {"type": "inventory_slot", "from_index": 0})
	await t.process_frame
	t.check_eq(dropped.size(), 1, "dragging stack to drop slot emits item_dropped")
	t.check(dropped[0][0] == potion and dropped[0][1] == 3, "item_dropped reports stack item and quantity")
	t.check(not inv.has_item(potion), "dropped stack removed from inventory")
	t.check(panel.slots_container.get_child(0).item_data == null, "dropped slot clears in UI")

	inv.add_to_slot(1, potion, 2)
	await t.process_frame
	_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	panel.drop_slot.clicked.emit()
	await t.process_frame
	t.check(not panel.has_held_stack(), "drop slot click clears held stack")
	t.check(panel.held_preview == null, "drop slot click removes held preview")
	t.check_eq(dropped.size(), 2, "drop slot click emits item_dropped")
	t.check(dropped[1][0] == potion and dropped[1][1] == 2, "click-drop reports held stack")
	t.check(not inv.has_item(potion), "click-dropped stack removed from inventory")

	panel.queue_free()
	await t.process_frame


func _test_context_menu(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5)
	potion.usable = true
	var coin := _make_item(&"coin", "Coin", 100)
	coin.equipable = true
	var rock := _make_item(&"rock", "Rock", 10)
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 3)
	inv.add_to_slot(1, coin, 2)
	inv.add_to_slot(2, rock, 1)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var menu := panel.context_menu
	t.check(menu != null, "panel has a context menu")
	t.check(not menu.visible, "context menu hidden initially")
	var labels: Array = []
	for child in menu.options.get_children():
		labels.append((child as Button).text)
	t.check_eq(labels, ["Use", "Equip", "Drop", "Cancel"], "context menu lists use, equip, drop, cancel")

	var actions: Array = []
	panel.context_action_selected.connect(func(item: InvItemData, action: StringName) -> void:
		actions.append([item, action])
	)
	var dropped: Array = []
	panel.item_dropped.connect(func(item: InvItemData, quantity: int) -> void:
		dropped.append([item, quantity])
	)

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	slot0.hovered.emit(slot0)
	_right_click(slot0)
	await t.process_frame
	t.check(menu.visible, "right click on occupied slot opens context menu")
	t.check_eq(panel.context_slot_index, 0, "context menu targets right-clicked slot")
	t.check(not panel.description_box.visible, "opening context menu hides tooltip")
	var slot1: InventorySlot = panel.slots_container.get_child(1)
	slot1.hovered.emit(slot1)
	t.check(not panel.description_box.visible, "hovering another slot keeps tooltip hidden while menu is open")
	t.check(not (menu.options.get_node("Use") as Button).disabled, "use enabled for usable item")
	t.check((menu.options.get_node("Equip") as Button).disabled, "equip disabled for non-equipable item")
	t.check(not (menu.options.get_node("Drop") as Button).disabled, "drop always enabled")
	t.check(not (menu.options.get_node("Cancel") as Button).disabled, "cancel always enabled")

	var viewport_size: Vector2 = panel.get_viewport_rect().size
	menu.open_at(viewport_size + Vector2(100.0, 100.0))
	t.check_eq(menu.global_position, viewport_size - menu.size, "context menu clamps to viewport edges")

	var cancel_button := menu.options.get_node("Cancel") as Button
	cancel_button.pressed.emit()
	await t.process_frame
	t.check(not menu.visible, "cancel closes context menu")
	t.check_eq(panel.context_slot_index, -1, "closing context menu clears target")
	t.check_eq(actions.size(), 0, "cancel does not emit context_action_selected")
	t.check_eq(inv.inventory[0].quantity, 3, "cancel leaves inventory unchanged")

	_right_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check(menu.visible, "context menu reopens for use")
	(menu.options.get_node("Use") as Button).pressed.emit()
	await t.process_frame
	t.check(not menu.visible, "use closes context menu")
	t.check_eq(actions.size(), 1, "use emits one action")
	t.check(actions[0][0] == potion and actions[0][1] == &"use", "use forwards item and action")
	t.check_eq(inv.inventory[0].quantity, 3, "use leaves inventory unchanged by default")

	_right_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check((menu.options.get_node("Use") as Button).disabled, "use disabled for non-usable item")
	t.check(not (menu.options.get_node("Equip") as Button).disabled, "equip enabled for equipable item")
	(menu.options.get_node("Equip") as Button).pressed.emit()
	await t.process_frame
	t.check_eq(actions.size(), 2, "equip emits an action")
	t.check(actions[1][0] == coin and actions[1][1] == &"equip", "equip forwards item and action")
	t.check_eq(inv.inventory[1].quantity, 2, "equip leaves inventory unchanged by default")

	_right_click(panel.slots_container.get_child(2) as InventorySlot)
	await t.process_frame
	t.check((menu.options.get_node("Use") as Button).disabled, "use disabled for plain item")
	t.check((menu.options.get_node("Equip") as Button).disabled, "equip disabled for plain item")
	panel._on_context_action_selected(&"use")
	t.check_eq(actions.size(), 2, "unsupported action is not emitted")
	t.check(not menu.visible, "unsupported action still closes menu")
	inv.remove_slot(2)
	await t.process_frame

	_right_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	(menu.options.get_node("Drop") as Button).pressed.emit()
	await t.process_frame
	t.check(not menu.visible, "drop closes context menu")
	t.check_eq(dropped.size(), 1, "drop emits item_dropped")
	t.check(dropped[0][0] == coin and dropped[0][1] == 2, "drop reports whole stack")
	t.check(not inv.has_item(coin), "drop removes stack from inventory")

	_right_click(panel.slots_container.get_child(3) as InventorySlot)
	await t.process_frame
	t.check(not menu.visible, "right click on empty slot does not open menu")
	t.check_eq(panel.context_slot_index, -1, "empty slot leaves context target cleared")

	inv.add_to_slot(1, coin, 2)
	await t.process_frame
	_right_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check(menu.visible, "context menu opens before outside click")
	var outside_click := InputEventMouseButton.new()
	outside_click.button_index = MOUSE_BUTTON_LEFT
	outside_click.pressed = true
	outside_click.position = menu.global_position - Vector2(20.0, 20.0)
	panel._input(outside_click)
	t.check(not menu.visible, "clicking outside closes context menu")
	t.check_eq(panel.context_slot_index, -1, "outside click clears context target")

	_left_click(panel.slots_container.get_child(1) as InventorySlot)
	await t.process_frame
	t.check(panel.has_held_stack(), "stack held before right click")
	_right_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check(not menu.visible, "right click while holding does not open context menu")

	panel.cancel_held_stack()
	await t.process_frame
	_right_click(panel.slots_container.get_child(0) as InventorySlot)
	await t.process_frame
	t.check(menu.visible, "context menu opens before hiding panel")
	panel.visible = false
	await t.process_frame
	t.check(not menu.visible, "hiding panel closes context menu")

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
	panel._position_description_at(Vector2(100.25, 50.75))
	t.check_eq(box.global_position, Vector2(104.0, 54.0), "tooltip snaps sub-pixel cursor to whole pixels")

	var viewport_size: Vector2 = panel.get_viewport_rect().size
	panel._position_description_at(viewport_size + Vector2(100.0, 100.0))
	var expected := Vector2(
		viewport_size.x - box.size.x,
		viewport_size.y - box.size.y
	).floor()
	t.check_eq(box.global_position, expected, "tooltip clamps to viewport edges")

	slot0.unhovered.emit(slot0)
	t.check(not box.visible, "unhover hides tooltip")
	slot1.hovered.emit(slot1)
	t.check(not box.visible, "hovering empty slot does not show tooltip")

	panel.queue_free()
	await t.process_frame


func _test_tooltip_disabled_while_holding(t) -> void:
	var potion := _make_item(&"potion", "Potion", 5, "Restores health.")
	var coin := _make_item(&"coin", "Coin", 100, "Currency.")
	var inv := InventoryManager.new()
	inv.max_capacity = 4
	inv.add_to_slot(0, potion, 2)
	inv.add_to_slot(1, coin, 5)

	var panel := _make_panel(t)
	panel.bind(inv)
	await t.process_frame

	var slot0: InventorySlot = panel.slots_container.get_child(0)
	slot0.hovered.emit(slot0)
	t.check(panel.description_box.visible, "tooltip visible before holding")

	_left_click(slot0)
	await t.process_frame
	t.check(panel.has_held_stack(), "stack is held")
	t.check(not panel.description_box.visible, "tooltip hides when pickup starts")

	var coin_slot: InventorySlot = panel.slots_container.get_child(1)
	coin_slot.hovered.emit(coin_slot)
	t.check(not panel.description_box.visible, "hovering occupied slot while holding keeps tooltip hidden")

	var target_slot: InventorySlot = panel.slots_container.get_child(3)
	_left_click(target_slot)
	await t.process_frame
	t.check(not panel.has_held_stack(), "stack dropped")
	var coin_slot_after: InventorySlot = panel.slots_container.get_child(1)
	coin_slot_after.hovered.emit(coin_slot_after)
	t.check(panel.description_box.visible, "tooltip works again after dropping")
	t.check_eq(panel.description_name.text, "Coin", "tooltip shows hovered item after dropping")

	panel.queue_free()
	await t.process_frame
