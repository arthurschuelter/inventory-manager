class_name InvItemDatabase
extends RefCounted
## Registry of [InvItemData] definitions keyed by [member InvItemData.id],
## typically loaded from a JSON data file instead of hardcoded resources.
##
## Expected JSON shape:
## [codeblock]
## {
##     "items": [
##         {
##             "id": "potion",
##             "display_name": "Potion",
##             "description": "Restores health.",
##             "icon": "res://sprites/items.png",
##             "icon_region": [0, 0, 16, 16],
##             "max_stack": 10,
##             "sort_key": "potion",
##             "usable": true,
##             "equipable": false
##         }
##     ]
## }
## [/codeblock]
## Only [code]id[/code] is required. [code]icon[/code] may be relative to the
## data file's folder; [code]icon_region[/code] ([code][x, y, w, h][/code])
## turns it into an [AtlasTexture] region of a sprite sheet.

## Item definitions keyed by id. Treat as read-only; use [method add_item],
## [method load_file] or [method load_dict] to populate it. Pass it directly as
## the [code]item_database[/code] argument of [method InventoryManager.from_dict]
## and [method InventoryManager.load_from_file].
var items: Dictionary[StringName, InvItemData] = {}


## Reads the JSON file at [param path] and adds its items (see
## [method load_dict]). Returns [constant OK], the file's open error,
## [constant ERR_PARSE_ERROR] for malformed JSON, or [constant ERR_INVALID_DATA]
## if the top-level value is not an object. Nothing is added on error.
func load_file(path: String) -> Error:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_warning("InvItemDatabase: %s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return ERR_PARSE_ERROR
	if not json.data is Dictionary:
		return ERR_INVALID_DATA
	load_dict(json.data, path.get_base_dir())
	return OK


## Adds every valid entry of [code]data["items"][/code] and returns how many
## were added. Entries without an id, or whose id is already registered, are
## skipped with a warning. Relative icon paths resolve against [param base_dir].
func load_dict(data: Dictionary, base_dir: String = "") -> int:
	var entries: Variant = data.get("items", [])
	if not entries is Array:
		push_warning("InvItemDatabase: \"items\" must be an array")
		return 0
	var added := 0
	for entry: Variant in entries:
		if not entry is Dictionary:
			push_warning("InvItemDatabase: skipping non-object item entry")
			continue
		var item := item_from_dict(entry, base_dir)
		if item != null and add_item(item):
			added += 1
	return added


## Registers [param item] under its id. Returns false (with a warning) if the
## item is null, has an empty id, or the id is already taken.
func add_item(item: InvItemData) -> bool:
	if item == null or item.id == &"":
		push_warning("InvItemDatabase: skipping item without an id")
		return false
	if items.has(item.id):
		push_warning("InvItemDatabase: duplicate item id \"%s\"" % item.id)
		return false
	items[item.id] = item
	return true


## Returns the item registered under [param id], or null.
func get_item(id: StringName) -> InvItemData:
	return items.get(id)


## Returns true if an item is registered under [param id].
func has_item(id: StringName) -> bool:
	return items.has(id)


## Returns every registered id.
func get_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(items.keys())
	return ids


## Removes every registered item.
func clear() -> void:
	items.clear()


## Builds an [InvItemData] from one JSON item entry, or returns null if the
## entry has no id. Missing fields keep their [InvItemData] defaults.
static func item_from_dict(entry: Dictionary, base_dir: String = "") -> InvItemData:
	var id := str(entry.get("id", "")).strip_edges()
	if id == "":
		push_warning("InvItemDatabase: skipping item without an id")
		return null
	var item := InvItemData.new()
	item.id = StringName(id)
	item.display_name = str(entry.get("display_name", item.display_name))
	item.description = str(entry.get("description", item.description))
	item.max_stack = clampi(int(entry.get("max_stack", item.max_stack)), 1, 9999)
	item.sort_key = str(entry.get("sort_key", item.sort_key))
	item.usable = bool(entry.get("usable", item.usable))
	item.equipable = bool(entry.get("equipable", item.equipable))
	item.icon = _load_icon(entry, base_dir)
	return item


static func _load_icon(entry: Dictionary, base_dir: String) -> Texture2D:
	var path := str(entry.get("icon", ""))
	if path == "":
		return null
	if path.is_relative_path() and base_dir != "":
		path = base_dir.path_join(path)
	var texture := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if texture == null:
		push_warning("InvItemDatabase: icon \"%s\" not found for \"%s\"" % [path, entry.get("id")])
		return null
	var region: Variant = entry.get("icon_region")
	if region is Array and region.size() == 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
		return atlas
	return texture
