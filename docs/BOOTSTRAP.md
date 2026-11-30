# Running Aetherforge

The project uses Godot 4 with the compatibility renderer. Use Godot 4.4.1 to match the CI container. From the repository root:

```sh
godot --headless --path . --editor --import
godot --path .
```

For headless verification, run the first-cycle suite and load the main scene:

```sh
godot --headless --path . --script res://tests/reforge.gd
godot --headless --path . --quit-after 2
```

The [CI workflow](../.github/workflows/headless.yml) runs the full suite and checks each JSON result. On Linux, set `XDG_DATA_HOME` to a temporary directory when running scene tests to isolate test saves from your game.
