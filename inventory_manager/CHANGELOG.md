# Changelog

All notable changes to the `inventory_manager` module are documented in this
file. The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- `InvItemDatabase` loads item definitions from a JSON data file
  (`load_file()` / `load_dict()`), with atlas-region icons via `icon_region`
  and relative icon paths. Its `items` plug straight into `from_dict()`.
- `InventoryManager.save_to_file()` and `load_from_file()` write and read the
  inventory as JSON; a failed load leaves the inventory unchanged.
- The demo defines its items in `demo/data/items.json` (replacing the
  `demo/items/*.tres` resources), world pickups reference items by `item_id`,
  and the player's inventory is restored from `user://inventory.json` on
  startup and saved after every change.

- `InventoryManager.take_from_slot()` and `add_to_slot()` for moving partial or
  whole stacks in and out of specific slots.
- Click-to-move UI: left click picks up a whole stack, ctrl + left click picks
  up one unit, and the next click drops it (ctrl + left click on an empty slot
  places one unit and keeps holding the rest). Ctrl + left-clicking a
  same-item slot keeps gathering units into the held stack up to `max_stack`.
  Clicking the Trash slot discards the held stack; clicking outside returns it
  to its original slot.
- Cursor stack preview showing the held/dragged item icon and quantity at the
  bottom-right of the cursor.
- Drop slot left of the Trash slot: dragging a stack onto it or clicking it
  while holding removes the stack and emits `InventoryPanel.item_dropped(item,
  quantity)` so the host can spawn a world drop. The demo spawns that pickup at
  the player's position.
- Right-click context menu on occupied slots with Use, Equip, Drop, and Cancel
  options. Use/Equip emit `InventoryPanel.context_action_selected(item, action)`;
  Drop emits `item_dropped`; Cancel or clicking outside closes the menu.
- Tooltip is hidden while holding a stack or while the context menu is open,
  including when hovering other slots with the menu open.
- `InvItemData.usable` and `InvItemData.equipable` flags (default `false`) plus
  `InvItemData.supports_action()`. The context menu disables Use and Equip for
  items that don't support them. The demo potion is usable.

### Fixed

- Ctrl + left click now picks up a single unit on macOS, which reports it as a
  ctrl + right click; it no longer opens the context menu.
- Tooltip and held-stack preview snap to whole pixels, removing jitter when
  the cursor moves in sub-pixel steps on a scaled-up viewport.
- Demo world pickups placed in the scene now draw beneath the player.

### Changed

- `make test` runs the headless suite and also fails on GDScript errors.

- Demo `pause` action also responds to Escape, in addition to Enter.
- Demo drops spawn before the player in the scene tree, so pickups draw beneath
  the player and the pause menu.

- Demo player moves with WASD or the arrow keys through dedicated `move_left`,
  `move_right`, `move_up`, and `move_down` input actions.
- Drag-and-drop preview shares the same bottom-right cursor offset and stack
  layout as the click-held preview.
- Single-unit pick up, placement, and same-item gathering now use
  ctrl + left click instead of right click, leaving right click for the
  context menu.

## [0.1.0] - 2026-12-28

### Added

- Core `InventoryManager` resource with slot-based storage, stacking,
  capacity limits (`max_capacity <= 0` means unlimited), sorting, moving,
  swapping, whole-stack removal via `remove_slot()`, and signals.
- `InvItemData` and `InvStack` resources; items are matched by resource
  identity or non-empty `id`.
- Serialization via `to_dict()` / `from_dict()`, preserving empty slot gaps.
- Optional `InventoryPanel` UI with a configurable column count, empty slots
  rendered up to `max_capacity`, item icons, stack quantities, hover
  descriptions, Sort button, and slot drag-and-drop reordering.
- `InventoryTrashSlot` drop target: dragging a stack onto it removes the stack
  from the inventory.
- Hover description box with margins, autowrapping, cursor-following
  positioning with a 4px offset, and viewport edge clamping.
- Demo project under `demo/` with item resources, pickups, pause menu
  integration, and a 4×8 inventory layout.
- Usage documentation in `README.md` and MIT `LICENSE`.
