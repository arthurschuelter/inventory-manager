class_name InventoryContextMenu
extends PanelContainer
## Context menu opened by right-clicking an inventory slot. Builds one button
## per configured action and emits [signal action_selected] with the action id.
## The hosting [InventoryPanel] handles opening/closing and interprets actions.

## Emitted when a menu option is chosen.
signal action_selected(action: StringName)

## Actions shown in the menu, in order. The panel handles [code]drop[/code] and
## [code]cancel[/code]; other actions are forwarded via the panel's
## [signal InventoryPanel.context_action_selected].
const ACTIONS: Array[Dictionary] = [
	{"action": &"use", "label": "Use"},
	{"action": &"equip", "label": "Equip"},
	{"action": &"drop", "label": "Drop"},
	{"action": &"cancel", "label": "Cancel"},
]

## Vertical container holding the generated option buttons.
@onready var options: VBoxContainer = $Margin/Options


func _ready() -> void:
	for entry in ACTIONS:
		var action: StringName = entry["action"]
		var button := Button.new()
		button.name = String(action).capitalize()
		button.text = entry["label"]
		button.custom_minimum_size = Vector2(56.0, 14.0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 7)
		button.pressed.connect(_on_action_pressed.bind(action))
		options.add_child(button)
	visible = false


## Enables or disables each option for [param item] using
## [method InvItemData.supports_action]. A null item enables every option.
func update_for_item(item: InvItemData) -> void:
	for button in options.get_children():
		var entry: Dictionary = ACTIONS[button.get_index()]
		(button as Button).disabled = item != null and not item.supports_action(entry["action"])


## Shows the menu at [param cursor_position], clamped to the viewport.
func open_at(cursor_position: Vector2) -> void:
	reset_size()
	var viewport_size := get_viewport_rect().size
	var menu_size := get_combined_minimum_size()
	size = menu_size
	var target := Vector2(
		clampf(cursor_position.x, 0.0, maxf(0.0, viewport_size.x - menu_size.x)),
		clampf(cursor_position.y, 0.0, maxf(0.0, viewport_size.y - menu_size.y))
	)
	global_position = target
	visible = true


## Hides the menu.
func close() -> void:
	visible = false


func _on_action_pressed(action: StringName) -> void:
	visible = false
	action_selected.emit(action)
