# Changelog

All notable changes to the `inventory_manager` module are documented in this
file. The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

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

### Changed

- Drag-and-drop preview shares the same bottom-right cursor offset and stack
  layout as the click-held preview.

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
