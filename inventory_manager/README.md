# Inventory Manager

Reusable inventory module for Godot 4.8+. Copy `inventory_manager/` into your
project (e.g. `res://addons/inventory_manager/`), keeping its `.uid`/`.import`
files. The `demo/` folder is a separate example, not part of the package.

## Structure

- `core/` — `InvItemData` (item definition resource), `InvStack` (item +
  quantity), `InventoryManager` (controller `Resource`), and `InvItemDatabase`
  (item definitions loaded from JSON). No scene, input, font, or demo
  dependencies.
- `ui/` — optional `InventoryPanel`, `InventorySlot`, `InventoryDropSlot`,
  `InventoryTrashSlot`, and `InventoryContextMenu`; delete this folder if you
  only need the core.

## Quick start

Define your items in a JSON data file (see [Item database](#item-database)) or
as one `InvItemData` resource (`.tres`) per item, then:

```gdscript
var items := InvItemDatabase.new()
items.load_file("res://data/items.json")

var inventory := InventoryManager.new()
inventory.max_capacity = 32  # <= 0 means unlimited
inventory.add_item(items.get_item(&"potion"), 2)
```

Own the inventory from a node/controller and listen to `inventory_changed` to
update your game.

### Optional UI

Instance `ui/inventory_panel.tscn` and call `inventory_panel.bind(inventory)`.

- Renders one slot per `max_capacity` (or occupied slots/`columns` when
  unlimited), empty slots included. `columns` is configurable (default 8) and
  `slot_scene` can be overridden.
- Slots show icons and stack quantities. Drag a filled slot onto another slot
  to move or swap stacks, onto the Trash slot to remove the whole stack, or
  onto the Drop slot to remove it and emit `item_dropped(item, quantity)` so
  the host can spawn a world drop. Clicking the Drop slot while holding a stack
  does the same.
- Click interactions: left click grabs the whole stack, ctrl + left click
  grabs one unit, and the next click drops it (left click drops all,
  ctrl + left click drops one; into an empty slot, it keeps holding the rest).
  Ctrl + left-clicking another slot with the same item adds another unit to
  the held stack (up to `max_stack`). While holding or dragging, the icon and
  quantity follow the cursor at its bottom-right. Clicking the Trash slot
  discards the held stack; clicking outside returns it to its original slot.
- Right-clicking an occupied slot opens a context menu at the cursor with
  **Use**, **Equip**, **Drop**, and **Cancel**. Use is enabled only for items
  with `usable = true` and Equip only for items with `equipable = true` (both
  default to `false`); disabled options are greyed out. Use and Equip emit
  `context_action_selected(item, action)` for the host to handle; Drop removes
  the whole stack and emits `item_dropped`; Cancel just closes the menu.
  Clicking outside the menu also closes it.
- Hovering shows an item name/description tooltip that follows the cursor
  (hidden while holding a stack or when the context menu opens); the Sort
  button calls `sort_inventory()`.

## API

`InventoryManager` signals: `item_added(item, quantity)`,
`item_removed(item, quantity)`, `item_moved(from_index, to_index)`,
`inventory_sorted`, `inventory_changed`.

`InventoryPanel` signals: `item_dropped(item, quantity)` and
`context_action_selected(item, action)`.

Methods: `can_add(item, quantity = 1)`, `add_item(...)`, `remove_item(...)`,
`take_from_slot(index, quantity = 1)`, `add_to_slot(index, item, quantity = 1)`,
`remove_slot(index)`, `move_item(from_index, to_index)`, `sort_inventory()`,
`clear()`, `count_item(item)`, `has_item(item)`, `to_dict()`,
`from_dict(data, item_database = {})`, `save_to_file(path)`,
`load_from_file(path, item_database = {})`.

`InvItemDatabase` methods: `load_file(path)`, `load_dict(data, base_dir = "")`,
`add_item(item)`, `get_item(id)`, `has_item(id)`, `get_ids()`, `clear()`, and
the static `item_from_dict(entry, base_dir = "")`. Its `items` dictionary maps
ids to `InvItemData`.

- Items match by resource identity or non-empty `id`.
- `inventory` is an `Array[InvStack]` indexed by slot; entries may be `null`
  for empty slots. Treat it as read-only and mutate through methods.
- `InvItemData` fields: `id`, `display_name`, `description`, `icon`,
  `max_stack`, `sort_key` (`get_sort_key()` falls back to `display_name`/`id`).

## Item database

`InvItemDatabase` builds `InvItemData` definitions from a JSON file, so items
live in data instead of code or one resource per item:

```json
{
	"items": [
		{
			"id": "potion",
			"display_name": "Potion",
			"description": "Restores health.",
			"icon": "res://sprites/items.png",
			"icon_region": [0, 0, 16, 16],
			"max_stack": 10,
			"sort_key": "potion",
			"usable": true,
			"equipable": false
		}
	]
}
```

- Only `id` is required; other fields keep their `InvItemData` defaults.
- `icon` may be relative to the JSON file's folder. With `icon_region`
  (`[x, y, w, h]`) the icon becomes an `AtlasTexture` region of a sprite sheet.
- Entries without an id or with an id already loaded are skipped with a
  warning. `load_file()` adds to what is already loaded, so several files can be
  combined; call `clear()` first to reload.
- `load_file()` returns `OK`, the file's open error, `ERR_PARSE_ERROR`, or
  `ERR_INVALID_DATA`.

## Save/load

Save to and load from a JSON file, passing the database's `items` to resolve
ids back to item definitions:

```gdscript
inventory.save_to_file("user://inventory.json")
var error := inventory.load_from_file("user://inventory.json", items.items)
```

`load_from_file()` returns `OK`, the file's open error (`ERR_FILE_NOT_FOUND`
when there is no save yet), `ERR_PARSE_ERROR`, or `ERR_INVALID_DATA`; on error
the inventory is left unchanged. Stacks whose id is unknown are skipped.

The file holds `to_dict()`:
`{"max_capacity": int, "stacks": [{"id", "quantity", "slot"}]}`, where `slot`
preserves empty gaps (entries without `slot` fall back to sequential slots).
Use `to_dict()` / `from_dict(data, item_database)` directly to embed the
inventory in a larger save. `item_database` can also be any dictionary mapping
ids (String or StringName) to `InvItemData`:

```gdscript
inventory.from_dict(saved_data, {&"potion": potion_data, &"coin": coin_data})
```
