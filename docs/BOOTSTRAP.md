# M0 bootstrap
Provisional Godot 4 compatibility renderer for broad device support. Exact engine version and exports remain to be validated. Run from repository root:
```sh
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --quit-after 2
godot --path .
```
No engine installed in authoring environment; commands not executed. Smoke test covers tick partitioning and invalid counts, not complete gameplay. Linked issues #1, #4, #18, #19. CI and independent review pending.
