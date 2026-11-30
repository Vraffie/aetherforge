# Aetherforge interface design

This is the presentation contract for all future UI changes. The owner's
2026-11-30 Warm Basalt brief and Downloads design kit supersede the earlier
workshop review. Excavation is the first fully adapted screen, on desktop and
mobile. Other screens use the shared shell and theme while retaining their
existing page components. Do not represent those pages as fully redesigned.

## Workshop clarity

The Hollow is an ancient underground forge: cut basalt, soot-stained iron,
burnished bronze and restrained mineral light. Keep chrome matte, architectural
and quiet. Atmosphere belongs inside the world viewport. No raster textures,
blur, gradients, shadows, bevels or decorative glow behind readouts. References
are layout/art direction, never runtime backgrounds or invented gameplay data.
The reference specification and web token mapping live in `docs/design-kit/`.

## Semantic tokens

`art/palette.gd` is the runtime source of truth. Existing constant names are
aliases retained for compatibility; use their semantic role consistently.

| Role | Hex | Runtime token |
| --- | --- | --- |
| World canvas | #121110 | VOID |
| Basalt chrome | #1B1917 | NAVY |
| Elevated cards | #24211E | SLATE |
| Hairline dividers | #38332E | EDGE |
| Primary bone text | #E4DFD7 | TEXT |
| Secondary ash text | #8F887F | TEXT_DIM |
| Disabled silhouettes | #4A453F | LOCKED |
| Active navigation, affordable purchase, unlock | #B88A4D | AMBER |
| Heat, timers, Blast Keg, temporary combat economy | #D96B27 | EMBER |
| Ore veins, positive deltas, growth, completion | #4E8C75 | TEAL |
| Aether, Sigils, rare anomalies, prestige | #7E6AA8 | VIOLET |
| Warning or shortfall, always paired with text/icon | #A84A3E | DANGER |

Aim for 60% surfaces, 30% neutral information and 10% functional accents.
Material-specific colors are reserved for identifiable ore/alloy artwork in
existing inventory pages. Never use them for unrelated interface decoration.
Bone and ash support ordinary text on basalt. Verdigris deltas use large bold
text (20 logical px); use bone/ash for smaller descriptions. Rust and locked
colors must not be the sole means of reading an instruction or requirement.

## Shared components

- `art/theme.gd` owns theme roles and states. `PrimaryButton` is bronze with soot
  text, `EmberButton` is the tactical/heat action, `QuietButton` is utility,
  `TabButton` switches local content and `NavButton` changes screens.
- Use 6 px chamfers with one straight segment per corner, 1 px borders, no
  shadows. Progress tracks are flat 2 px rectangles. Hover lifts the surface by
  6% with a bronze hairline; pressed surfaces change clearly; focus has a visible
  2 px bronze outline. Disabled purchases show a written reason and held/cost.
- Inter is the bundled sans-serif; `Numbers` uses bundled DejaVu Sans Mono.
  Their licenses are alongside the fonts. All ticking currencies, costs, deltas,
  timers and counts use monospaced numerals. Uppercase panel headings have
  approximately 0.06 em added spacing. Prefer sentence case for explanations.
- `ui/design.gd` supplies buttons, text, amounts and safe-area conversion.
  Spacing uses 4/8/12/16/24. Body text is normally 16 px; costs 14 px, contextual
  labels 12 px. Only short HUD captions and rail labels may use 9–11 px.
- `art/workshop_icon.gd` supplies named 16/24 px monoline icons, 1.5 px strokes,
  sharp joins and optional 6 px status dots. Pair icons with labels/tooltips.
- Use containers and existing adaptive primitives. Reserve absolute geometry
  for world art and tactical overlays; never manually position page text.

Every upgrade follows the same three beats: title and current→next level;
quantified benefit; named resource cost with held/required, affordability track
and action. Use domain calculations for costs and damage previews. Percentage
points must be labeled `pp`; a local modifier must not imply the final total
benefit after all multipliers. Maximum levels must never request an invalid
next material. No fictional queue, buff, balance, unlock or price may appear.

## Layout and navigation

The default scene is `ui/workshop.tscn`. Its adapter retains the established
action/save controller, screens and confirmation flows. `ui/workshop_shell.gd`
is presentation only. Do not mutate progression when resizing, switching tabs
or calculating previews. Do not rename saved screen IDs.

Desktop at 1000 logical px and above: 44 px HUD, 72 px rail, fluid world and
360 px inspector. The seven pillars are Mine, Forge, Bastion, Research, Garden,
Archive and Reforge. Garden stays disabled until a real cultivation screen is
implemented. Archive exposes secondary screens and Settings. Status dots
indicate actual work/encounters and retain text/tooltips explaining state.

Below 1000 px: compact Ore/Bars/Gold/Floor strip, world about 45% of usable
height, then a scrollable action drawer. A fixed five-slot Mine/Forge/Bastion/
Research/More bar remains outside scrolling. Drawer tabs are Tools, Finds and
Crew; Tools groups equipment into Tools, Field kit and Workshop. Every actual
upgrade remains reachable, including locked and maximum-level states. The
Blast Keg stays bottom-right inside the world, clear of rock targets.

Primary navigation is fixed in this shell. Saved pin preferences remain intact
for compatibility but do not hide secondary screens from Archive/More. Keep
refining reachable from the Excavation Tools drawer and the Forge page. Guide
links must open the appropriate drawer; secondary pages retain their current
objective and the Reforge guide-completion action. Guardian controls belong in Tools.
Unbuilt systems must remain explicitly unavailable, with no simulated action.

## Accessibility and disclosure

Minimum button targets are 48×48 logical px, with keyboard focus and wrapping
text. Mine targets retain the original pointer/hold and keyboard input model.
Use opacity feedback and static damage badges; never move hit targets or add
shake for feedback. Respect Reduced motion, including the automaton pose.
On mobile, physical display safe areas are converted to logical shell insets.
Long page/drawer content scrolls vertically; horizontal overflow is a defect.
Large HUD amounts abbreviate with exact tooltip values. Keep owned inventory
visible after Reforge, and expose complete materials/recipes through archives.
Reforge retains its loss/retention ledger and confirmation. Preserve all odds,
guarantees, costs, unlock requirements and irreversible-effect disclosures.
Save failures and newer-save notices must remain visible and lead to Settings.

## Acceptance for future changes

1. Read this contract and reuse its tokens/components. Add any new reusable
   component role here and in the theme, instead of creating an isolated style.
2. Verify fresh, progressed, unavailable, maximum-level and large-balance states.
3. Resize the running UI through 360×800, 390×844, 720×900, 1280×720, 1440×810
   and 1920×1080. Check every affected drawer/category, long content and archive.
4. Check real purchases, mining, refining, recruitment, finds, guide links and
   fixed navigation. Keep browsing and previews free of save-state mutations.
5. Run `tests/workshop_design.gd`, `tests/ui_design.gd` and affected action suites.
   Render desktop/mobile screenshots. Headless layout checks and Linux renders
   do not establish physical Android/iOS device usability; report it separately.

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

## Garden and preparations (2026-11-30)

Cultivation now has a real screen, so Garden is no longer permanently disabled:
it opens when cultivation opens (floor 7) and shows its goal while locked. This
replaces the earlier line that keeps Garden disabled. On a phone, Cultivation and
Provisions are reached through More.

Active meals and tonics are named above the mine, on Guardians and on Bastion, in
both layouts, using the same text as before (names and time only above a phone's
mine). The top bar's preparations slot counts them on desktop.

## 2026-11-30: the guardian screen

One guardian on a screen that pops out over the game (`ui/guardian_screen.gd`). It opens
from the guardian panel under Tools and from the Guardians page, never by itself. The
Challenge button lives only here; the panel's button now reads Open.

- Shows number, floor, name, art, health, fight timer or cooldown, armour, what the win
  opens and pays, and **Close**. **Previous** and **Next** look at any of the ten; only
  the next unbeaten one can be fought. Beaten ones are dimmed.
- One column on a phone, art beside the facts when wide, at most 880 x 760 with a 16 px
  margin. The facts scroll vertically if they do not fit; the buttons stay in place.
- Close and Escape hide it. A running fight goes on. Fight rules are unchanged.
- Art: add `guardian.1` (floor 3) to `guardian.10` (floor 30) to `art/shapes.gd`,
  `IDS` included. Until an id is there, the Guardians icon stands in.
