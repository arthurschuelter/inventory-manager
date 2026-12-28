class_name InvItemData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export_range(1, 9999, 1) var max_stack: int = 1
@export var sort_key: String = ""


func get_sort_key() -> String:
	if sort_key != "":
		return sort_key
	if display_name != "":
		return display_name
	return String(id)
