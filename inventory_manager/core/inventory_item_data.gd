class_name InvItemData
extends Resource
## Definition of an item type: identity, presentation, stacking, and sorting.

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


## Returns the key used to sort stacks of this item: [member sort_key] if set,
## otherwise [member display_name], otherwise [member id].
func get_sort_key() -> String:
	if sort_key != "":
		return sort_key
	if display_name != "":
		return display_name
	return String(id)
