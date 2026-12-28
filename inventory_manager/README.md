# Inventory Manager

Reusable inventory module for Godot 4.8+. Copy `inventory_manager/` into your
project (e.g. `res://addons/inventory_manager/`), keeping its `.uid`/`.import`
files. The `demo/` folder is a separate example, not part of the package.

## Structure

- `core/` — `InvItemData` (item definition resource), `InvStack` (item +
  quantity), `InventoryManager` (controller `Resource`). No scene, input, font,
  or demo dependencies.
- `ui/` — optional `InventoryPanel`, `InventorySlot`, `InventoryDropSlot`,
  `InventoryTrashSlot`, and `InventoryContextMenu`; delete this folder if you
  only need the core.

## Quick start

Create an `InvItemData` resource (`.tres`) per item with `id`, `display_name`,
`description`, `max_stack`, and optional `icon`/`sort_key`, then:

```gdscript
var inventory := InventoryManager.new()
inventory.max_capacity = 32  # <= 0 means unlimited
inventory.add_item(potion_data, 2)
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
`from_dict(data, item_database = {})`.

- Items match by resource identity or non-empty `id`.
- `inventory` is an `Array[InvStack]` indexed by slot; entries may be `null`
  for empty slots. Treat it as read-only and mutate through methods.
- `InvItemData` fields: `id`, `display_name`, `description`, `icon`,
  `max_stack`, `sort_key` (`get_sort_key()` falls back to `display_name`/`id`).

## Save/load

`to_dict()` returns `{"max_capacity": int, "stacks": [{"id", "quantity", "slot"}]}`
where `slot` preserves empty gaps (entries without `slot` fall back to
sequential slots). Load with:

```gdscript
inventory.from_dict(saved_data, {&"potion": potion_data, &"coin": coin_data})
```
