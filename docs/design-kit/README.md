# Aetherforge interface references

Historical reference: the owner supplied `aetherforge-ui-design-kit.zip` from Downloads and selected
**Excavation — desktop and mobile**. `reference-spec.md` and `tokens.css` preserve
the supplied specification. Runtime colors live in `art/palette.gd`; the binding
implementation/future-change contract is [UI_DESIGN.md](../UI_DESIGN.md).

The current Swiss Industrial Workshop direction is defined in
[UI_DESIGN.md](../UI_DESIGN.md) and supersedes the archived CSS tokens.

The PNGs in `previews/` are captures of the actual native Godot UI with fixture
progression, rather than the reference mockups. They are excluded from Godot
imports with `.gdignore` and are never used as runtime art. World art and icons
are procedural drawing code. Bundled font licenses live in `art/fonts/`.

Reproduce the captures with a graphical Godot session:

```sh
godot --path . --script res://tools/capture_workshop.gd -- /tmp/ui-previews
```

This tool intercepts save access and uses a disposable fixture. It captures
1440×810, 1280×720, 390×844, 360×800, 768×1024, 820×1180,
1024×768 and 844×390 (a short window, not a phone), the mobile Finds/Crew/Forge views and a
fresh Excavation. The gameplay/save codec is not changed. Godot 4.7.2 and Linux
software OpenGL were used for these previews; physical Android/iOS testing is
still outstanding.

Current captures: [desktop](previews/excavation-desktop.png),
[phone](previews/excavation-mobile.png),
[fresh game](previews/excavation-fresh.png). The guardian screen and roster are in
[guardians.md](guardians.md).

Validation for this pass: `workshop_design`, `workshop_scaling`, `ui_design`,
`actions`, `mine_floor_input` and `art_geometry` passed on Godot 4.7.2.
The layout suite covers 21 logical sizes in fresh/progressed states; the scaling
suite covers phones in portrait and tablets in both orientations.
These Linux checks do not replace physical Android/iOS testing.
