class_name InventorySlot
extends PanelContainer
## Displays one stack: item icon, quantity in the bottom-right corner, and
## emits hover/click signals so an [InventoryPanel] can show item details and
## handle click interactions. Supports drag-and-drop between slots.

## Emitted when the mouse enters this slot, with [param slot] set to this slot.
signal hovered(slot: InventorySlot)
## Emitted when the mouse leaves this slot, with [param slot] set to this slot.
signal unhovered(slot: InventorySlot)
## Emitted when a slot is dropped onto this one, giving the source
## [param from_index] and this slot's [param to_index].
signal dropped(from_index: int, to_index: int)
## Emitted on a left click (press + release without dragging) or right click.
signal clicked(slot: InventorySlot, button_index: int, ctrl_pressed: bool)

## Offset from the cursor to the stack preview shown while holding or dragging.
const CURSOR_OFFSET := Vector2(4.0, 4.0)
## Size of the stack preview content (matches the slot size).
const PREVIEW_SIZE := 24.0

## Texture rect displaying the item icon.
@onready var icon_rect: TextureRect = $Content/Icon
## Label displaying the stack quantity.
@onready var quantity_label: Label = $Content/QuantityLabel

## Item displayed by this slot, or null when the slot is empty.
var item_data: InvItemData = null
## Quantity displayed by this slot.
var quantity: int = 0
## Position of this slot in the inventory grid. Assigned by the panel.
var slot_index: int = -1
## Panel that owns this slot, if any. Used to suppress dragging while a stack
## is being held by click interaction.
var panel: InventoryPanel = null

var _left_press_pending := false
var _left_ctrl_pressed := false
var _suppress_click := false
var _right_as_ctrl_left := false


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


## Displays [param item] and its [param quantity]. Call after adding the slot
## to the scene tree so its child nodes are ready.
func setup(item: InvItemData, quantity: int = 1) -> void:
	item_data = item
	self.quantity = quantity if item != null else 0
	if item_data == null:
		icon_rect.texture = null
		quantity_label.text = ""
		return
	icon_rect.texture = item_data.icon
	quantity_label.text = str(quantity)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	var button := mouse_event.button_index
	var ctrl := mouse_event.ctrl_pressed

	if button == MOUSE_BUTTON_RIGHT:
		if mouse_event.pressed and ctrl:
			_right_as_ctrl_left = true
		if _right_as_ctrl_left:
			button = MOUSE_BUTTON_LEFT
			ctrl = true
			if not mouse_event.pressed:
				_right_as_ctrl_left = false
	if button == MOUSE_BUTTON_LEFT:
		if mouse_event.pressed:
			_left_press_pending = true
			_left_ctrl_pressed = ctrl
			_suppress_click = false
		else:
			var emit_click := _left_press_pending and not _suppress_click
			var ctrl_pressed := _left_ctrl_pressed
			_left_press_pending = false
			_left_ctrl_pressed = false
			_suppress_click = false
			if emit_click:
				accept_event()
				clicked.emit(self, MOUSE_BUTTON_LEFT, ctrl_pressed)
	elif button == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
		accept_event()
		clicked.emit(self, MOUSE_BUTTON_RIGHT, false)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_data == null or slot_index < 0:
		return null
	if not _left_press_pending or _left_ctrl_pressed:
		return null
	if panel != null and panel.has_held_stack():
		return null
	_suppress_click = true
	set_drag_preview(create_stack_preview(item_data, quantity))
	return {"type": "inventory_slot", "from_index": slot_index}


## Builds a floating item icon + quantity preview. The content is offset to the
## bottom-right of the cursor/origin by [param offset].
static func create_stack_preview(
	item: InvItemData,
	stack_quantity: int,
	offset: Vector2 = CURSOR_OFFSET
) -> Control:
	var preview := Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.size = Vector2(PREVIEW_SIZE, PREVIEW_SIZE) + offset
	preview.custom_minimum_size = preview.size
	preview.modulate = Color(1.0, 1.0, 1.0, 0.9)

	var content := Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.position = offset
	content.size = Vector2(PREVIEW_SIZE, PREVIEW_SIZE)
	preview.add_child(content)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = item.icon if item != null else null
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(3.0, 3.0)
	icon.size = Vector2(18.0, 18.0)
	content.add_child(icon)

	var count := Label.new()
	count.name = "QuantityLabel"
	count.text = str(stack_quantity) if stack_quantity > 0 else ""
	count.position = Vector2.ZERO
	count.size = Vector2(PREVIEW_SIZE, PREVIEW_SIZE)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.add_theme_font_size_override("font_size", 6)
	count.add_theme_constant_override("outline_size", 1)
	count.add_theme_color_override("font_outline_color", Color.BLACK)
	content.add_child(count)
	return preview


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.get("type", "") != "inventory_slot":
		return false
	var from_index := int(data.get("from_index", -1))
	return from_index >= 0 and from_index != slot_index


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(_at_position, data):
		return
	dropped.emit(int(data.get("from_index", -1)), slot_index)


func _on_mouse_entered() -> void:
	self_modulate = Color(1.25, 1.25, 1.25, 1.0)
	hovered.emit(self)


func _on_mouse_exited() -> void:
	self_modulate = Color.WHITE
	unhovered.emit(self)
