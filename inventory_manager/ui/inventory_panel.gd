class_name InventoryPanel
extends Control
## Optional UI view for an [InventoryManager]. Owns no inventory state: it
## listens to the manager's [signal InventoryManager.inventory_changed] signal
## and rebuilds a grid of slots from the manager. Hovering a slot shows a
## description box with the item's name and description.

## Scene used for each stack slot. Must have a script extending [InventorySlot]
## with a [code]setup(item, quantity)[/code] method and hover signals.
@export var slot_scene: PackedScene
## Number of columns in the slot grid.
@export_range(1, 20) var columns: int = 8

## Grid container holding the generated slot instances.
@onready var slots_container: GridContainer = $Content/Layout/Column/Slots
## Button that calls [method InventoryManager.sort_inventory] on the bound manager.
@onready var sort_button: Button = $Content/Layout/Column/Actions/SortButton
## Trash drop target that removes the dragged stack from the bound manager.
@onready var trash_slot: InventoryTrashSlot = $Content/Layout/Column/Actions/TrashSlot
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


func _ready() -> void:
	slots_container.columns = columns
	sort_button.pressed.connect(_on_sort_pressed)
	trash_slot.item_dropped.connect(_on_trash_dropped)
	visibility_changed.connect(_on_visibility_changed)
	description_box.visible = false
	refresh()


## Binds this panel to [param new_manager], replacing any previous binding.
func bind(new_manager: InventoryManager) -> void:
	if manager == new_manager:
		if is_node_ready():
			refresh()
		return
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


## Rebuilds the slot grid from [member manager]. Safe to call manually.
func refresh() -> void:
	if not is_node_ready():
		return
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
		var stack: InvStack = manager.inventory[i] if i < manager.inventory.size() else null
		if stack != null and stack.item != null:
			slot.setup(stack.item, stack.quantity)
		else:
			slot.setup(null, 0)
		slot.hovered.connect(_on_slot_hovered)
		slot.unhovered.connect(_on_slot_unhovered)
		slot.dropped.connect(_on_slot_dropped)


func _create_slot() -> InventorySlot:
	if slot_scene == null:
		return null
	var slot := slot_scene.instantiate() as InventorySlot
	if slot == null:
		push_warning("InventoryPanel: slot_scene root must use an InventorySlot script.")
		return null
	return slot


func _on_slot_hovered(slot: InventorySlot) -> void:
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
	description_box.global_position = pos


func _on_slot_unhovered(_slot: InventorySlot) -> void:
	_hide_description()


func _on_slot_dropped(from_index: int, to_index: int) -> void:
	if manager != null:
		manager.move_item(from_index, to_index)


func _on_trash_dropped(from_index: int) -> void:
	if manager != null:
		manager.remove_slot(from_index)


func _hide_description() -> void:
	if description_box != null:
		description_box.visible = false


func _on_visibility_changed() -> void:
	if not visible:
		_hide_description()


func _on_sort_pressed() -> void:
	if manager != null:
		manager.sort_inventory()
