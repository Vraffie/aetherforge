# Aetherforge interface design

This is the presentation contract for new screens and changes to existing screens.
The owner approved the complete UI review on 2026-11-30 and requested that future
work follow the same design. This dated direction supersedes earlier references
to navy dashboard panels or a star field behind the interface. World art remains
procedural, and gameplay, content IDs and saved progression remain independent.

## Character

An underground mining workshop: charcoal, stone, brass and mineral light. Use the
existing procedural silhouettes and material colors. Keep texture in the mine and
combat views. Data, menus and inventories have a quiet, solid background. Do not
add decorative stars, gradients, glow, floating dashboard cards or new color
palettes to make a page look finished. Give each screen a specific player purpose.

## Shared implementation

- `art/palette.gd` owns all semantic colors. Charcoal is the ground; warm brass
  marks the main action and selected navigation; mineral green signals progress;
  violet belongs to resonance and rare rewards. Label every status; color alone
  must never carry meaning.
- `art/theme.gd` owns surfaces, states and focus. Default buttons are secondary.
  `PrimaryButton` identifies the main action, `QuietButton` is a low-emphasis
  utility, `TabButton` switches local views, and `NavButton` switches screens.
  `ResourcePanel` is a borderless HUD grouping. Reuse these roles; do not recreate
  styles inside a page. World overlays may use a thin border for legibility.
- `ui/design.gd` owns text roles, spacing, touch targets and common constructors.
  Use title 26, section 18, body 16 and detail 14 logical pixels. The brand and HUD
  captions may use 12; instructions, costs and benefits must remain readable.
  Spacing follows 4/8/12/16/24. Corners are 3 px, not pill-shaped.
- `ui/adaptive_grid.gd` and `ui/adaptive_row.gd` own responsive arrangements.
  Prefer containers over manual offsets; absolute positioning is reserved for
  world overlays and the procedural views.

## Hierarchy and navigation

Each screen has one clear title in the persistent shell, a brief contextual
subtitle, then its work area. Never substitute a balance or empty-state message
for the page title. Balances belong beside the decision they affect; do not show
unrelated mining balances on every page. Keep one dominant action per work area.
Use clear verbs: Refine, Research, Deliver, Claim. Keep names, benefits and prices
in separate text roles. Avoid paragraphs embedded in buttons.

The mine is the main surface on Excavation. Equipment is expandable, settings
live under More, and the guide is one current objective with optional instructions.
Detailed cancellation consequences belong at the confirmation interaction.
Reforge must always display losses, retained progress and its separate confirmation.
Do not hide odds, guarantees, prices, unlock requirements or irreversible effects.

The bottom bar contains the saved pins and More. More lists available unpinned
screens, previews the next discovery and exposes the complete future-discovery
list on demand. Customization still exposes every screen and preserves pin rules.
Do not rename saved screen IDs when changing visible navigation labels.

## Progressive disclosure

Show discovered materials and owned inventory by default, with the next material
and its floor as a hint. The material archive exposes all materials and recipes.
Never hide inventory merely because a Reforge moved the player to an earlier
floor. Gate presentation from existing domain state; do not introduce new unlocks
or change costs. Never discard unavailable controls or content from the game:
keep them discoverable through the appropriate archive, prerequisite or catalog.

## Responsive and accessible behavior

The base canvas is 390 × 844 with `canvas_items` and `expand`; the desktop window
opens at 720 × 900. Layouts must reflow, not shrink a fixed desktop dashboard.
Below 560 logical px the mine controls move above the rocks, freeing both side
lanes. Description/action rows stack below 500 px. Grids choose columns from
available width and visible content. Navigation remains outside page scrolling. On mobile, display safe-area insets
are converted from physical pixels to logical margins around the shell.
Keep interactive targets at least 48 × 48 logical px, explicit keyboard focus,
wrapping descriptions, named icons, and the Reduced motion preference. Abbreviate
long HUD values with the exact value available in a tooltip. Do not clip costs or
prerequisite text. Use a scrollable page for long content rather than shrinking
text. Do not add nested scroll areas without a specific interaction need.

## Acceptance for future changes

Before delivering a UI change:

1. Read this file and reuse the theme, text roles and adaptive layout primitives.
2. Check fresh progression, unavailable content, owned content and large balances.
3. Render at 360 × 800, 390 × 844, 720 × 900 and a wide desktop viewport. Resize
   an already-open page to catch stale layouts. Expand equipment and catalogs.
4. Check title/context, primary action, focus visibility, wrapped costs, touch
   targets, scrolling and bottom navigation. Check running combat and guardian
   states when affected. Preserve disclosure of odds and destructive consequences.
5. Run `tests/ui_design.gd` and the affected action/regression suites. Attach
   representative screenshots to the review. A successful headless test does not
   establish physical-device usability; record device testing separately.

Any new component role belongs in the shared theme/design API and this document,
not in a one-off per-screen style. Preserve game actions and persistence contracts.

## Statistics and completion (2026-11-30)

Statistics opens with the World 1 completion total in the title text role, a
progress bar and a detail line that says what is counted. The per-area list is
folded behind a full-width `QuietButton` ("Show what is counted"), 48 px tall.
Statistic rows are a dim name and a right-aligned value at 14 px, both wrapping;
bounded values read "x of y · z%" so the percentage is never the only signal.
The Records checklist uses the same areas and the same total as its heading.

## Layout rules from the first farm review (2026-11-30)

- A HUD amount of 100 or more drops its decimal, so three-digit balances are not
  clipped at 360 px. The exact value stays in the tooltip.
- A menu tile grows to fit its note. Do not give it a fixed height.
- When something waits on the player, such as a run perk, say so where they are,
  including while paused or with a full queue, and list that section first.
- A chosen option in a set (`SelectedButton`) stays lit after focus moves away.
- A disabled action says why in text, such as a harvest that waits because the
  store is full.
- Write the singular for one: "1 bar", not "1 bars". Label a list of ingredients
  with what it is for ("To craft:").
- Shown effect text never promises more than a run can actually carry.
