class_name InvItemData
extends Resource
## Definition of an item type: identity, presentation, stacking, sorting, and
## available context menu actions.

## Unique identifier used for save data and item matching. When empty, items
## only match by resource identity.
@export var id: StringName = &""
## Name displayed to the player in the UI.
@export var display_name: String = ""
## Longer description shown in item tooltips.
@export_multiline var description: String = ""
## Icon texture displayed in inventory slots.
@export var icon: Texture2D
## Maximum number of units that fit in a single stack.
@export_range(1, 9999, 1) var max_stack: int = 1
## Optional key used to sort stacks. When empty, [method get_sort_key] falls
## back to [member display_name] and then [member id].
@export var sort_key: String = ""
## Whether the item can be used. Enables the Use option in the context menu.
@export var usable: bool = false
## Whether the item can be equipped. Enables the Equip option in the context
## menu.
@export var equipable: bool = false


## Returns whether the context menu [param action] applies to this item.
## [code]use[/code] requires [member usable] and [code]equip[/code] requires
## [member equipable]; any other action is always available.
func supports_action(action: StringName) -> bool:
	match action:
		&"use":
			return usable
		&"equip":
			return equipable
	return true


## Returns the key used to sort stacks of this item: [member sort_key] if set,
## otherwise [member display_name], otherwise [member id].
func get_sort_key() -> String:
	if sort_key != "":
		return sort_key
	if display_name != "":
		return display_name
	return String(id)
