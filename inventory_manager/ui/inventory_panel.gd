class_name InventoryPanel
extends Control
## Emitted when a stack is dropped onto the Drop slot or dropped from the held
## stack, giving the [param item] and [param quantity] for the host to spawn in
## the world.
signal item_dropped(item: InvItemData, quantity: int)
## Emitted when a non-built-in option is chosen from the right-click context
## menu, such as [code]&"use"[/code] or [code]&"equip"[/code]. The panel
## handles [code]&"drop"[/code] and [code]&"cancel"[/code] itself.
signal context_action_selected(item: InvItemData, action: StringName)

## Optional UI view for an [InventoryManager]. Owns no inventory state: it
## listens to the manager's [signal InventoryManager.inventory_changed] signal
## and rebuilds a grid of slots from the manager. Hovering a slot shows a
## description box with the item's name and description.
##
## Stacks can be moved by dragging a slot, or by clicking: left click picks up
## the whole stack, ctrl + left click picks up one unit, and the next click
## drops the held stack (left click drops all, ctrl + left click drops one unit
## into an empty slot while keeping the rest held). Ctrl + left-clicking
## another slot with the same item picks up one more unit into the held stack.
## Clicking the Trash slot while holding discards the held stack, and clicking
## outside returns it to its original slot. Right-clicking an occupied slot
## opens a context menu with Use, Equip, Drop, and Cancel options.

## Scene used for each stack slot. Must have a script extending [InventorySlot]
## with a [code]setup(item, quantity)[/code] method and hover/click signals.
@export var slot_scene: PackedScene
## Number of columns in the slot grid.
@export_range(1, 20) var columns: int = 8

## Grid container holding the generated slot instances.
@onready var slots_container: GridContainer = $Content/Layout/Column/Slots
## Button that calls [method InventoryManager.sort_inventory] on the bound manager.
@onready var sort_button: Button = $Content/Layout/Column/Actions/SortButton
## Drop target that removes the dragged/held stack and emits [signal item_dropped].
@onready var drop_slot: InventoryDropSlot = $Content/Layout/Column/Actions/DropSlot
## Trash drop target that removes the dragged or held stack from the bound manager.
@onready var trash_slot: InventoryTrashSlot = $Content/Layout/Column/Actions/TrashSlot
## Floating menu opened by right-clicking an occupied slot.
@onready var context_menu: InventoryContextMenu = $ContextMenu
## Floating panel that displays details for the hovered item.
@onready var description_box: PanelContainer = $DescriptionBox
## Margin container inside the description box.
@onready var description_margin: MarginContainer = $DescriptionBox/Margin
## Label showing the hovered item's name.
@onready var description_name: Label = $DescriptionBox/Margin/Layout/NameLabel
## Label showing the hovered item's description.
@onready var description_text: Label = $DescriptionBox/Margin/Layout/DescriptionLabel

## The manager currently bound to this panel, if any.
var manager: InventoryManager = null
## Stack currently picked up by click interaction, or null.
var held_stack: InvStack = null
## Index of the slot the held stack came from, or -1.
var held_origin_index: int = -1
## True when only part of the original slot's stack was picked up.
var held_is_partial: bool = false
## Floating preview shown at the bottom-right of the cursor while holding.
var held_preview: Control = null
## Inventory slot the context menu is currently targeting, or -1.
var context_slot_index: int = -1


func _ready() -> void:
	slots_container.columns = columns
	sort_button.pressed.connect(_on_sort_pressed)
	drop_slot.item_dropped.connect(_on_drop_slot_dropped)
	drop_slot.clicked.connect(_on_drop_slot_clicked)
	context_menu.action_selected.connect(_on_context_action_selected)
	trash_slot.item_dropped.connect(_on_trash_dropped)
	trash_slot.clicked.connect(_on_trash_clicked)
	visibility_changed.connect(_on_visibility_changed)
	context_menu.visible = false
	description_box.visible = false
	refresh()


## Binds this panel to [param new_manager], replacing any previous binding.
func bind(new_manager: InventoryManager) -> void:
	if manager == new_manager:
		if is_node_ready():
			refresh()
		return
	cancel_held_stack()
	if manager != null and manager.inventory_changed.is_connected(refresh):
		manager.inventory_changed.disconnect(refresh)
	manager = new_manager
	if manager != null:
		manager.inventory_changed.connect(refresh)
	if is_node_ready():
		refresh()


## Removes the current binding and clears all slots.
func unbind() -> void:
	bind(null)


## Returns true while a stack is being held by click interaction.
func has_held_stack() -> bool:
	return held_stack != null and held_stack.item != null and held_stack.quantity > 0


## Returns the held stack to its original slot (or another free slot) and
## clears the held state. Returns true if a stack was held.
func cancel_held_stack() -> bool:
	if not has_held_stack():
		return false
	_settle_held_remainder(held_stack.item, held_stack.quantity, held_origin_index)
	return true


## Rebuilds the slot grid from [member manager]. Safe to call manually.
func refresh() -> void:
	if not is_node_ready():
		return
	_close_context_menu()
	_hide_description()
	for child in slots_container.get_children():
		slots_container.remove_child(child)
		child.queue_free()
	if manager == null:
		return
	var slot_count := manager.inventory.size()
	if manager.max_capacity > 0:
		slot_count = manager.max_capacity
	else:
		slot_count = maxi(slot_count, columns)
	for i in slot_count:
		var slot := _create_slot()
		if slot == null:
			continue
		slots_container.add_child(slot)
		slot.slot_index = i
		slot.panel = self
		var stack: InvStack = manager.inventory[i] if i < manager.inventory.size() else null
		if stack != null and stack.item != null:
			slot.setup(stack.item, stack.quantity)
		else:
			slot.setup(null, 0)
		slot.hovered.connect(_on_slot_hovered)
		slot.unhovered.connect(_on_slot_unhovered)
		slot.dropped.connect(_on_slot_dropped)
		slot.clicked.connect(_on_slot_clicked)


func _create_slot() -> InventorySlot:
	if slot_scene == null:
		return null
	var slot := slot_scene.instantiate() as InventorySlot
	if slot == null:
		push_warning("InventoryPanel: slot_scene root must use an InventorySlot script.")
		return null
	return slot


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed:
		return
	if context_menu.visible and not context_menu.get_global_rect().has_point(mouse_event.position):
		_close_context_menu()
	if not has_held_stack():
		return
	if mouse_event.button_index != MOUSE_BUTTON_LEFT and mouse_event.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _is_over_action_area(mouse_event.position):
		return
	cancel_held_stack()
	get_viewport().set_input_as_handled()


func _is_over_action_area(viewport_position: Vector2) -> bool:
	if drop_slot != null and drop_slot.is_visible_in_tree():
		if drop_slot.get_global_rect().has_point(viewport_position):
			return true
	if trash_slot != null and trash_slot.is_visible_in_tree():
		if trash_slot.get_global_rect().has_point(viewport_position):
			return true
	for child in slots_container.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			if (child as Control).get_global_rect().has_point(viewport_position):
				return true
	return false


func _on_slot_hovered(slot: InventorySlot) -> void:
	if has_held_stack() or (context_menu != null and context_menu.visible):
		_hide_description()
		return
	if slot.item_data == null:
		return
	var box_width := maxf(description_box.custom_minimum_size.x, description_box.size.x)
	var content_width := _description_content_width(box_width)
	# Size the labels before setting their text: the autowrapped description
	# label shapes its text using its current width. While the box is hidden it
	# has not been laid out yet (width ~0), which would make its minimum height
	# huge on the first hover.
	description_name.size.x = content_width
	description_text.size.x = content_width
	var title := slot.item_data.display_name
	if title == "":
		title = String(slot.item_data.id)
	description_name.text = title
	description_text.text = slot.item_data.description
	description_text.visible = slot.item_data.description != ""
	description_box.visible = true
	description_box.reset_size()
	_update_description_position()


func _description_content_width(box_width: float) -> float:
	var content_width := box_width
	var style := description_box.get_theme_stylebox("panel")
	if style != null:
		content_width -= style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)
	if description_margin != null:
		content_width -= description_margin.get_theme_constant("margin_left")
		content_width -= description_margin.get_theme_constant("margin_right")
	return maxf(content_width, 1.0)


func _process(_delta: float) -> void:
	if description_box != null and description_box.visible:
		_update_description_position()
	if held_preview != null and has_held_stack():
		_update_held_preview_position()


func _update_description_position() -> void:
	_position_description_at(get_global_mouse_position())


func _position_description_at(cursor_position: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	var box_size := description_box.size
	var offset_position := cursor_position + Vector2(4.0, 4.0)
	var pos := Vector2(
		clampf(offset_position.x, 0.0, maxf(0.0, viewport_size.x - box_size.x)),
		clampf(offset_position.y, 0.0, maxf(0.0, viewport_size.y - box_size.y))
	)
	# Snap to whole pixels: with a scaled-up low-resolution viewport the cursor
	# moves in sub-pixel steps, which makes pixel text and borders jitter.
	description_box.global_position = pos.floor()


func _update_held_preview_position() -> void:
	_position_held_preview_at(get_global_mouse_position())


func _position_held_preview_at(cursor_position: Vector2) -> void:
	if held_preview != null:
		held_preview.global_position = cursor_position.floor()


func _on_slot_unhovered(_slot: InventorySlot) -> void:
	_hide_description()


func _on_slot_clicked(slot: InventorySlot, button_index: int, ctrl_pressed: bool) -> void:
	if manager == null or slot == null:
		return
	if button_index == MOUSE_BUTTON_RIGHT:
		_open_context_menu_for_slot(slot)
		return
	if button_index != MOUSE_BUTTON_LEFT:
		return
	_close_context_menu()
	if has_held_stack():
		if ctrl_pressed and _try_add_unit_to_held(slot.slot_index):
			return
		_drop_held_on_slot(slot.slot_index, ctrl_pressed)
	else:
		_pick_up_from_slot(slot.slot_index, ctrl_pressed)


## Ctrl + left-clicking a slot holding the same item adds one unit to the held
## stack. Returns true when the click was consumed by the held stack (including
## when the held stack is already at max_stack and cannot take another unit).
func _try_add_unit_to_held(index: int) -> bool:
	if manager == null or not has_held_stack():
		return false
	if index < 0 or index >= manager.inventory.size():
		return false
	var stack: InvStack = manager.inventory[index]
	if stack == null or stack.item == null or stack.quantity <= 0:
		return false
	if not _same_item(stack.item, held_stack.item):
		return false
	if held_stack.quantity >= held_stack.item.max_stack:
		return true
	var taken := manager.take_from_slot(index, 1)
	if taken == null:
		return false
	held_stack.quantity += taken.quantity
	_update_held_preview()
	return true


func _pick_up_from_slot(index: int, unit_only: bool) -> void:
	if manager == null or index < 0 or index >= manager.inventory.size():
		return
	var stack: InvStack = manager.inventory[index]
	if stack == null or stack.item == null or stack.quantity <= 0:
		return
	var take_quantity := 1 if unit_only else stack.quantity
	var partial := take_quantity < stack.quantity
	var taken := manager.take_from_slot(index, take_quantity)
	if taken == null:
		return
	_set_held(taken, index, partial)


func _drop_held_on_slot(index: int, unit_only: bool) -> void:
	if not has_held_stack() or manager == null or index < 0:
		return
	if manager.max_capacity > 0 and index >= manager.max_capacity:
		return
	var item := held_stack.item
	var held_quantity := held_stack.quantity
	var amount := 1 if unit_only else held_quantity
	var origin := held_origin_index
	var partial := held_is_partial

	var target: InvStack = manager.inventory[index] if index < manager.inventory.size() else null
	var target_occupied := target != null and target.item != null
	if target_occupied and not _same_item(target.item, item):
		if amount >= held_quantity and not partial:
			_swap_held_with_slot(index, held_stack, origin)
		else:
			_settle_held_remainder(item, held_quantity, origin)
		return

	var placed := manager.add_to_slot(index, item, amount)
	var remaining := held_quantity - placed
	if unit_only and not target_occupied and remaining > 0:
		# Ctrl + left-clicking an empty slot places one unit and keeps holding the rest.
		held_stack.quantity = remaining
		_update_held_preview()
		return
	_settle_held_remainder(item, remaining, origin)


func _swap_held_with_slot(index: int, held: InvStack, origin: int) -> void:
	var target: InvStack = manager.inventory[index]
	var target_item := target.item
	var target_quantity := target.quantity
	var removed := manager.take_from_slot(index, target_quantity)
	if removed == null:
		_settle_held_remainder(held.item, held.quantity, origin)
		return
	var held_left := held.quantity - manager.add_to_slot(index, held.item, held.quantity)
	var target_left := _return_to_origin(target_item, target_quantity, origin)
	if held_left > 0:
		if target_left > 0 and not manager.add_item(target_item, target_left):
			push_warning("InventoryPanel: could not return swapped stack to inventory.")
		_set_held(InvStack.new(held.item, held_left), origin, true)
	elif target_left > 0:
		_set_held(InvStack.new(target_item, target_left), origin, true)
	else:
		_clear_held()


func _settle_held_remainder(item: InvItemData, remaining: int, origin: int) -> void:
	if remaining <= 0:
		_clear_held()
		return
	var left := _return_to_origin(item, remaining, origin)
	if left > 0:
		_set_held(InvStack.new(item, left), origin, true)
	else:
		_clear_held()


func _return_to_origin(item: InvItemData, quantity: int, origin: int) -> int:
	var left := quantity
	if origin >= 0:
		left -= manager.add_to_slot(origin, item, left)
	if left > 0 and manager.add_item(item, left):
		left = 0
	return left


func _set_held(stack: InvStack, origin: int, partial: bool) -> void:
	held_stack = stack
	held_origin_index = origin
	held_is_partial = partial
	_hide_description()
	_update_held_preview()


func _update_held_preview() -> void:
	_free_held_preview()
	if not has_held_stack():
		return
	held_preview = InventorySlot.create_stack_preview(held_stack.item, held_stack.quantity)
	held_preview.name = "HeldPreview"
	held_preview.z_index = 20
	add_child(held_preview)
	held_preview.top_level = true
	_update_held_preview_position()


func _free_held_preview() -> void:
	if held_preview != null and is_instance_valid(held_preview):
		if held_preview.get_parent() != null:
			held_preview.get_parent().remove_child(held_preview)
		held_preview.queue_free()
	held_preview = null


func _clear_held() -> void:
	held_stack = null
	held_origin_index = -1
	held_is_partial = false
	_free_held_preview()


func _on_slot_dropped(from_index: int, to_index: int) -> void:
	if manager != null:
		manager.move_item(from_index, to_index)


func _open_context_menu_for_slot(slot: InventorySlot) -> void:
	if has_held_stack() or slot.item_data == null or slot.slot_index < 0:
		_close_context_menu()
		return
	if slot.slot_index >= manager.inventory.size():
		_close_context_menu()
		return
	var stack: InvStack = manager.inventory[slot.slot_index]
	if stack == null or stack.item == null or stack.quantity <= 0:
		_close_context_menu()
		return
	context_slot_index = slot.slot_index
	_hide_description()
	context_menu.update_for_item(stack.item)
	context_menu.open_at(get_global_mouse_position())


func _close_context_menu() -> void:
	context_slot_index = -1
	if context_menu != null:
		context_menu.close()


func _on_context_action_selected(action: StringName) -> void:
	var index := context_slot_index
	_close_context_menu()
	if manager == null or index < 0 or index >= manager.inventory.size():
		return
	var stack: InvStack = manager.inventory[index]
	if stack == null or stack.item == null or stack.quantity <= 0:
		return
	if action == &"cancel":
		return
	if action == &"drop":
		_drop_slot_to_world(index)
		return
	if not stack.item.supports_action(action):
		return
	context_action_selected.emit(stack.item, action)


func _on_drop_slot_dropped(from_index: int) -> void:
	_drop_slot_to_world(from_index)


func _on_drop_slot_clicked() -> void:
	if not has_held_stack():
		return
	var item := held_stack.item
	var quantity := held_stack.quantity
	_clear_held()
	item_dropped.emit(item, quantity)


func _drop_slot_to_world(index: int) -> void:
	if manager == null or index < 0 or index >= manager.inventory.size():
		return
	var stack: InvStack = manager.inventory[index]
	if stack == null or stack.item == null or stack.quantity <= 0:
		return
	var taken := manager.take_from_slot(index, stack.quantity)
	if taken != null:
		item_dropped.emit(taken.item, taken.quantity)


func _on_trash_dropped(from_index: int) -> void:
	if manager != null:
		manager.remove_slot(from_index)


func _on_trash_clicked() -> void:
	if not has_held_stack():
		return
	# The held stack is already detached from the manager, so discarding it
	# simply clears the held state.
	_clear_held()


func _same_item(a: InvItemData, b: InvItemData) -> bool:
	if a == b:
		return true
	if a == null or b == null:
		return false
	return a.id != &"" and a.id == b.id


func _hide_description() -> void:
	if description_box != null:
		description_box.visible = false


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_hide_description()
		_close_context_menu()
		cancel_held_stack()


func _on_sort_pressed() -> void:
	if manager != null:
		manager.sort_inventory()
