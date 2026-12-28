# Changelog

All notable changes to the `inventory_manager` module are documented in this
file. The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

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
