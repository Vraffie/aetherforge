# Warm Basalt reference kit

The owner supplied `aetherforge-ui-design-kit.zip` from Downloads and selected
**Excavation — desktop and mobile**. `reference-spec.md` and `tokens.css` preserve
the supplied specification. Runtime colors live in `art/palette.gd`; the binding
implementation/future-change contract is [UI_DESIGN.md](../UI_DESIGN.md).

The PNGs in `previews/` are captures of the actual native Godot UI with fixture
progression, rather than the reference mockups. They are excluded from Godot
imports with `.gdignore` and are never used as runtime art. World art and icons
are procedural drawing code. Bundled font licenses live in `art/fonts/`.

Reproduce the captures with a graphical Godot session:

```sh
godot --path . --script res://tools/capture_workshop.gd -- /tmp/ui-previews
```

This tool intercepts save access and uses a disposable fixture. It captures
1440×810, 1280×720, 390×844 and 360×800, the mobile Finds/Crew/Forge views and a
fresh Excavation. The gameplay/save codec is not changed. Godot 4.4.1 and Linux
software OpenGL were used for these previews; physical Android/iOS testing is
still outstanding.
