# Inventory Manager

Reusable inventory module for Godot 4.8+ with an optional grid UI, plus a demo
project showing it in use.

- **Package:** [`inventory_manager/`](inventory_manager/) — copy this folder
  into your project. See [`inventory_manager/README.md`](inventory_manager/README.md)
  for setup, API, UI, and save/load docs.
- **Demo:** [`demo/`](demo/) — playable example with a 4×8 grid, drag-and-drop
  and click-to-move reordering, trash and drop slots, right-click item actions,
  item tooltips, stacking, WASD/arrow movement, and pause menu integration.
- **Changelog:** [`inventory_manager/CHANGELOG.md`](inventory_manager/CHANGELOG.md)
- **License:** MIT — [`inventory_manager/LICENSE`](inventory_manager/LICENSE)

Run the demo with Godot 4.8+:

```bash
godot --path .
```

Demo controls: move with **WASD** or the arrow keys, pick up items with
**Space**, and open the inventory with the pause action.

Run the headless test suite with:

```bash
make test
```

This imports the project first and also fails if Godot reports a script error.
Use `make test GODOT=/path/to/godot` to pick a different Godot binary. Without
`make`, run `godot --headless --path . --script res://tests/test_runner.gd`.
