# Inventory Manager

Reusable inventory module for Godot 4.8+. Copy the `inventory_manager/` folder into a project (for example under `res://addons/inventory_manager/`) and keep its `.uid` and `.import` files.

## Structure

```
inventory_manager/
  core/
    inventory_item_data.gd   # InvItemData (Resource): item definition
    inventory_stack.gd       # InvStack (Resource): item + quantity
    inventory_manager.gd     # InventoryManager (Resource): data/controller
  ui/                        # optional; safe to delete if you only need core
    inventory_panel.tscn/.gd # InventoryPanel: grid view bound to a manager
    inventory_slot.tscn/.gd  # InventorySlot: icon + quantity, hover details
```

`core/` has no scene tree, input, font, or demo dependencies.

## Quick start

1. Create an `InvItemData` resource (`.tres`) per item type: set `id`, `display_name`, `description`, `max_stack`, optional `icon`/`sort_key`.
2. Create an inventory:

   ```gdscript
   var inventory := InventoryManager.new()
   inventory.max_capacity = 20  # <= 0 means unlimited

   if inventory.add_item(potion_data, 2):
       print("added")
   ```

3. Prefer a child node/controller to own the inventory instance and connect to `inventory_changed` for UI updates.

### Optional UI

Instance `ui/inventory_panel.tscn` and bind it:

```gdscript
inventory_panel.bind(inventory)
```

The panel listens to `inventory_changed` and rebuilds a grid of slots from `inventory.inventory`. Each slot shows the item's `icon` and stack quantity in the bottom-right corner; hovering a slot displays a description box with the item's `display_name` and `description`. Override `slot_scene` to customize the slot look and `columns` to change the grid width.

## API

`InventoryManager` signals:

- `item_added(item: InvItemData, quantity: int)`
- `item_removed(item: InvItemData, quantity: int)`
- `item_moved(from_index: int, to_index: int)`
- `inventory_sorted`
- `inventory_changed`

Methods:

- `can_add(item, quantity = 1) -> bool`
- `add_item(item, quantity = 1) -> bool`
- `remove_item(item, quantity = 1) -> bool`
- `move_item(from_index, to_index) -> bool`
- `sort_inventory() -> void`
- `clear() -> void`
- `count_item(item) -> int`
- `has_item(item) -> bool`
- `to_dict() -> Dictionary`
- `from_dict(data, item_database = {}) -> void`

Items are matched by resource identity or, when `id` is non-empty, by `id`.

`InvItemData` fields: `id`, `display_name`, `description`, `icon`, `max_stack`, `sort_key`. `get_sort_key()` falls back to `display_name`, then `id`.

## Save/load

`to_dict()` returns `{"max_capacity": int, "stacks": [{"id": String, "quantity": int}, ...]}`. On load, pass a dictionary mapping item IDs (String or StringName) to `InvItemData` resources:

```gdscript
inventory.from_dict(saved_data, {&"potion": potion_data, &"coin": coin_data})
```

## Notes

- The package requires Godot 4.8+ (or adjust if your target projects use an older 4.x version).
- The demo under `demo/` and the `assets/` it uses are not part of the package.
