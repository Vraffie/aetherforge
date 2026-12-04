# Aetherforge interface design

This is the presentation contract for future UI changes. The owner's Swiss
Industrial Workshop brief supersedes the previous Warm Basalt reference kit.
Excavation and the shared chrome implement this direction in native Godot vector
controls. Secondary screens retain their existing layouts; spatial Research,
Bastion's separate run inspector and accounting-sheet Reforge layouts remain
future screen work. No additional gameplay systems are introduced.

## Workshop clarity

The Hollow is an ancient underground forge: cut basalt, soot-stained iron,
burnished bronze and restrained mineral light. Keep chrome matte, architectural
and quiet. Atmosphere belongs inside the world viewport. No raster textures,
blur, gradients, shadows, bevels or decorative glow behind readouts. References
are layout/art direction, never runtime backgrounds or invented gameplay data.

Later sections replace part of this: bevels came back with the forged interface, and
shading in the world view, art and icons with "2026-12-03: Lighting". The ban on blur
and on glow behind readouts stands.
The reference specification and web token mapping live in `docs/design-kit/`.

## Semantic tokens

`art/palette.gd` is the runtime source of truth. Existing constant names are
aliases retained for compatibility; use their semantic role consistently.

| Role | Hex | Runtime token |
| --- | --- | --- |
| World canvas | #111010 | VOID |
| Backdrop behind menu pages and overlays | #2B2723 | BACKDROP |
| Basalt chrome | #181715 | NAVY |
| Elevated cards | #211F1C | SLATE |
| Hairline dividers | #2E2B28 | EDGE |
| Primary bone text | #E6E1D8 | TEXT |
| Secondary ash text | #8E877D | TEXT_DIM |
| Disabled silhouettes | #4F4A44 | LOCKED |
| Active navigation, affordable purchase, unlock | #C29A5B | AMBER |
| Heat, timers, Blast Keg, temporary combat economy | #D46A28 | EMBER |
| Ore veins, positive deltas, growth, completion | #548C73 | TEAL |
| Aether, Sigils, rare anomalies, prestige | #8770B5 | VIOLET |
| Warning or shortfall, always paired with text/icon | #A64B42 | DANGER |

Aim for 90% neutral surfaces/information and 10% functional accents.
`FUNDING` (#26231F) is the neutral affordability fill behind purchase rows.
Material-specific colors are reserved for identifiable ore/alloy artwork in
existing inventory pages. Never use them for unrelated interface decoration.
Bone and ash support ordinary text on basalt. Verdigris identifies available
upgrade deltas; disabled descriptions use ash. Small semantic text always has a
plain-language label and exact details in its row tooltip. Rust and locked
colors must not be the sole means of reading an instruction or requirement.

## Shared components

- `art/theme.gd` owns theme roles and states. `PrimaryButton` is bronze with soot
  text, `EmberButton` is the tactical/heat action, `QuietButton` is utility,
  `TabButton` switches local content and `NavButton` changes screens.
- Use square, flat surfaces without ornamental borders, chamfers or shadows.
  Major zones use sparse 1 px dividers. Progress tracks are flat 2 px rectangles.
  Hover uses `SLATE`; selected tabs have a brass bottom edge; focus retains a
  visible 2 px brass outline. No ruler ticks, coordinates or hatch texture.
- `ui/purchase_row.gd` is a 56 px whole-row purchase target, with item and level,
  quantified delta, right-aligned cost and held/required. A full-height neutral
  fill reflects held/cost, clamped to [0,1]. Available rows have a 2 px brass
  left edge; unavailable rows dim and show rust costs when short. A full fill
  never bypasses level/depth locks. Maximum ranks show Complete. Tooltips carry
  exact held/cost and previews. This component does not mutate simulation.
- Inter is the bundled sans-serif; `Numbers` uses bundled DejaVu Sans Mono.
  Their licenses are alongside the fonts. All ticking currencies, costs, deltas,
  timers and counts use monospaced numerals. Uppercase panel headings have
  approximately 0.06 em added spacing. Prefer sentence case for explanations.
- `ui/design.gd` supplies buttons, text, amounts and safe-area conversion.
  Spacing uses 4/8/12/16/24. Body text is normally 16 px; costs 14 px, contextual
  labels 12 px. Only short HUD captions and rail labels may use 9–11 px.
- `art/workshop_icon.gd` supplies named 16/24 px filled icons (see Forged interface)
  with optional 5 px status dots. Pair icons with labels/tooltips.
- Use containers and existing adaptive primitives. Reserve absolute geometry
  for world art and tactical overlays; never manually position page text.

Every upgrade shows title/current level, quantified benefit and named cost with
held/required. The row itself is the action; there are no stacked Upgrade buttons. Use domain calculations for costs and damage previews. Percentage
points must be labeled `pp`; a local modifier must not imply the final total
benefit after all multipliers. Maximum levels must never request an invalid
next material. No fictional queue, buff, balance, unlock or price may appear.

## Layout and navigation

The default scene is `ui/workshop.tscn`. Its adapter retains the established
action/save controller, screens and confirmation flows. `ui/workshop_shell.gd`
is presentation only. Do not mutate progression when resizing, switching tabs
or calculating previews. Do not rename saved screen IDs.

Desktop at 1000 logical px and above: 40 px HUD, 76 px rail with icon and label, fluid world and
35% inspector (360–480 px). Pages keep a 900 px column, centred. The seven pillars are Mine, Forge, Bastion, Research, Garden,
Archive and Reforge. Garden stays disabled until a real cultivation screen is
implemented. Archive exposes secondary screens and Settings. Status dots
indicate actual work/encounters and retain text/tooltips explaining state.

Below 1000 px: compact Ore/Bars/Gold/Floor icon-and-number strip, world about 45% of usable
height, then a scrollable action drawer. A fixed five-slot Mine/Forge/Bastion/
Research/More bar remains outside scrolling. Drawer tabs are Tools, Finds and
Crew; Tools groups equipment into Tools, Field kit and Workshop. Every actual
upgrade remains reachable, including locked and maximum-level states. Short landscape windows (at least 600 px wide and below 600 px tall)
place world and scrollable inspector side by side while retaining the mobile
bottom bar. The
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
Phones stay in portrait and are never shown in landscape; only tablets rotate
(`ui/orientation.gd`).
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
3. The workshop suite exercises 21 logical viewport sizes in fresh/progressed
   states: phones 360×800, 375×667, 390×844, 412×915, 430×932; short windows
   (not phones, which stay in portrait) 667×375, 844×390, 932×430; intermediate 720×900; tablets 768×1024,
   800×1280, 820×1180, 834×1194, 1024×1366, 1024×768, 1180×820,
   1280×800, 1366×1024; desktops 1280×720, 1440×810, 1920×1080.
   Check every affected drawer/category, long content and archive. These are
   representative layout sizes, not a device market-share ranking.
4. Check real purchases, mining, refining, recruitment, finds, guide links and
   fixed navigation. Keep browsing and previews free of save-state mutations.
5. Run `tests/workshop_design.gd`, `tests/ui_design.gd` and affected action suites.
   Run `tests/workshop_scaling.gd` for the actual canvas scaling path at
   1170×2532 and 1080×2400 in portrait, and 1640×2360 and 2048×2732 in both
   orientations. Render desktop/mobile screenshots. Headless layout checks and Linux renders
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
from the guardian panel under Tools (**Open**) and from the Guardians page, never by
itself. The Challenge button lives only here.

- The roster is 90 guardians, one every third floor, floors 3 to 270. The art is
  `art/guardian_portrait.gd`, and each later guardian is drawn larger.
- Only the first ten can be fought: the mine ends at floor 30. The other 80 read **Not
  available yet** and show no health, armour, rewards or unlocks.
- Browse with **‹ ›** or the list of all 90. Browsing changes nothing. Only the next
  unbeaten guardian can be fought; beaten ones are drawn dimmed.
- Art beside the facts from 760 px wide, stacked below that. The facts scroll; the header,
  list and Challenge stay in place. At most 1100 x 780, with a 16 px margin inside the
  device safe area. Controls are at least 48 px, list entries included.
- Close and Escape hide it and give focus back to what opened it. A running fight goes
  on. Fight rules are unchanged.
- Phones stay in portrait; there is no phone landscape layout. Tablets rotate.

## Stepped catch-up progress (b23b175)

`CatchUpView` covers the game while long offline progress is simulated in bounded
steps. Its heading, time-away readout and progress track use the shared palette and
theme. It takes all input while the job runs, so nothing can be bought, mined or
challenged against a partly restored session.

## 2026-11-30: living guardians

`art/guardian_portrait.gd` now moves, which replaces its earlier static drawing.
A living guardian breathes (its feet stay put) and carries an element
(`art/guardian_element.gd`). Each of the ten that can be fought has the element of
the ore layer it closes: shapes grown on the body, and particles around it.

| Floor | Ore | On the body | In motion |
| --- | --- | --- | --- |
| 3 | Cinderite | cracked coal lumps | rising embers |
| 6 | Mossiron | moss and sprigs | drifting spores |
| 9 | Palecopper | copper terminals | jumping sparks |
| 12 | Gloomsilver | hanging silver blades | passing mist |
| 15 | Rustvein | rust veins and scabs | falling flakes |
| 18 | Duskcobalt | cobalt studs | circling motes |
| 21 | Boneglass | glass splinters | turning shards |
| 24 | Emberquartz | quartz clusters | flames and cinders |
| 27 | Voidtin | rimmed holes | rings drawn inward |
| 30 | Hollowgold | gold crown and inlay | turning halo and glints |

- The shared rules still hold: shapes are shaded by the one light (see "Lighting"),
  with no blur or glow behind readouts. Fading is plain opacity. The element colour is an accent, and the screen names the floor.

Past floor 30 the mine has no layers, so the other 80 take one of eight themes made
for the art alone, ten guardians to each. They name no world, ore or reward.
They do not follow the planned regions yet; `docs/WORLD_THEMES.md` drafts themes
that would.

| Floors | Theme | On the body | In motion |
| --- | --- | --- | --- |
| 33–60 | frost | ice crystals and icicles | falling snow |
| 63–90 | venom | swollen sacs with drips | bubbles that rise and burst |
| 93–120 | storm | lightning rods | rain and bolts striking the rods |
| 123–150 | tide | branching coral | spreading rings and thrown drops |
| 153–180 | bloom | thorned blossoms | petals carried round the body |
| 183–210 | ash | charred plates with hot cracks | climbing smoke and cinders |
| 213–240 | stars | joined stars | twinkling and falling stars |
| 243–270 | aether | held rune stones | ribbons winding upward |

Within a theme the colour shifts a little from one guardian to the next, the
particles grow in number and pace, and the growths change places and grow larger;
the tenth carries them everywhere.

- A beaten guardian is still and loses its particles; its growths turn grey.
- Reduced motion holds one frame, with the particles in place.
- Nothing animates while the screen is closed. It redraws at most 30 times a second.
  The art takes no input, so nothing that can be pressed moves.

## 2026-11-30: the Hollow behind the rocks

The mine of World 1 has its own backdrop (`art/hollow_backdrop.gd`): an old forge
cut into columnar basalt, with soot-stained iron straps, bronze rivets and a
sagging lintel. It follows the world view rules above: shapes shaded by the one light,
mostly neutral, no input.

Each of the ten ore layers adds its own growths on the side walls, in its ore
colour, and its own slow motion: vents, moss, pipes, blades, chains, studs, ribs,
quartz, hollows and gilding. Floors deeper in a layer carry more of them. The
quartz layer has a channel along the floor and the last layer an arch. Growths and
motion stay at the sides so that rocks read clearly.

Motion is drawn on its own layer, 20 times a second, so the stonework is not
redrawn. With Reduced motion it holds still. Frame cost on a phone is not
measured. Another world needs its own backdrop.

## 2026-12-01: phone side space

The main phone target is 1206 x 2622 pixels, portrait. The canvas scales from 390
logical pixels wide, about 3.09 times there, and grows taller with the screen.

- On phones every page except the mine keeps 16 logical pixels at each side. The
  mine art still reaches both edges.
- One-sign buttons such as ‹ and › use the `StepButton` role: narrow padding, still
  at least 48 x 48, so the control beside them keeps its words.

Safe areas and touch on a real device are not verified.

## 2026-12-01: Depth

The owner found the flat look too plain and asked for a layout with raised,
solid controls. This replaces the earlier rule against bevels and shadows. The
palette, the type, the icons and the 48 px touch targets stay.

- Panels, buttons, tabs and menu tiles are solid blocks: a dark outline, a deeper
  lip under the face and a light line along the top (`art/bevel.gd`). A pressed
  block loses its lip. Slots and progress bars are cut into the surface.
- Depth in chrome comes from the lip and outline. No gradients, blur or glow behind readouts.
- The owner found the near-black behind menus too dark. Menu pages and full-screen
  overlays sit on `BACKDROP`; `VOID` stays for outlines, slots and bar tracks.
- Phones: a compact top bar; a mine that fills the screen with cobbles and raised
  side walls; two upright meters on the left; floor arrows on the right; a
  floating bottom panel; and a bottom bar of pinned screens around the menu
  button, with a close button when a screen is open.
- Menu: section strips over four columns of square tiles. A locked tile shows a
  padlock and the floor that opens it. Only real features have tiles.
- Desktop keeps its structure and gains the same raised look.

## 2026-12-01: the mine's panel is behind Menu

The owner asked for the Tools, Finds and Crew panel to be behind Menu. This
replaces the floating bottom panel above, on phones only.

- The mine screen is the mine alone, with the meters, the floor arrows and the keg.
- Menu has an "At the mine" section with Tools, Finds and Crew. Each opens the
  panel over the whole mine on its tab. Tools is marked while a guardian waits,
  Finds while a cache or coffer can be opened. These entries cannot be pinned.
- A find meter opens Finds, and the getting-started guide opens the tab it needs.
- While the panel is open, the bar lights Menu and shows Close. Close, or the Mine
  button when pinned, returns to the mine. Leaving the screen shuts the panel.
- Mine notices are drawn over the top of the mine while the panel is shut.
- Desktop keeps the panel beside the mine and has no "At the mine" section.
- Menu order: At the mine, This Reforge, Permanent, Other.

## 2026-12-01: material identity and direct guardian access

The mine and Forge stockpile share `art/ore_shapes.gd`. Each named ore has its
own silhouette and mineral structure; changing only its colour is insufficient.
Stable ore identities beyond the Hollow generate their own geometry rather than
cycling through ten tier designs. Future visual studies are review artwork,
not playable materials or additional floors. Colour and grayscale review sheets
are under `docs/design-kit/previews/`.

The mine has a 128 by 48 Guardian button at bottom left, opposite the Blast Keg.
It opens the existing encounter and roster directly, including previews before
the gate and an active fight. The bottom lane keeps rocks above both controls.
On a phone the button is hidden while Menu's panel covers the mine.

Automata move along the simulation's saved routes to randomly selected live
rocks. Their walking positions map through the current layout's rock anchors,
so resizing does not change the route or the target. Reduced motion suppresses
the decorative gait while preserving essential travel. Mining starts after
arrival; rendered positions do not decide damage or rewards.

## 2026-12-01: current-level Reforge wording

Reforge eligibility, payout and automatic targets name **player level**, never
floor depth or lifetime best. Show the next higher paying level and disclose the
current XP cap when it is beyond it. Existing reset/retention disclosure and
confirmation remain. No new screen or component style. The real 1206×2622 scaled
portrait path covers unavailable/available level-based states and 48px targets.

## 2026-12-04: Forged interface

The owner asked for the surface style across the whole interface. This replaces the
earlier plain faces and monoline icons; layout, palette, type and 48 px targets stay.

- Blocks have cut corners, a hammered face, a chiselled groove, rivets and the maker's
  mark (`art/forged_plate.gd`, drawn by `art/bevel.gd`). Wide cards are quieter, and
  disabled ones quieter still. A chosen or selected button carries the ember seam.
- Titles and section headings sit on a chiselled rule (`art/forged_rule.gd`). Progress
  bars are a channel of molten metal (`art/forged_bar.gd`). Menu pages stand on riveted
  iron sheets with a low ember glow (`art/forge_backdrop.gd`).
- Icons are filled two-tone silhouettes (`art/workshop_icon.gd`).
- Still no blur, and no glow behind text or numbers.

## 2026-12-03: Lighting

The owner asked for shading and shaders. This replaces every earlier "flat shapes, no
gradients, blur or glow" rule for the world view, art and icons. Chrome behind readouts
stays quiet.

- One light for the whole game: a warm ember key from the upper left (`art/lit.gd`).
  Faces are lighter toward it and darker away from it. Never a second direction.
- A DIM colour is the shaded side of its base colour, and now differs from it.
- Allowed in the world and icons: per-vertex gradients, contact shadows, rim light in
  the ore or theme colour, glow from things that give off light, shaders.
- Still not allowed: blur or glow behind text and numbers, colour as the only cue,
  anything that breaks Reduced motion (hold one still frame) or that needs a random
  number (use `Shapes.noise` or an identity hash).
- Low-end Android is the budget: gl_compatibility only, and effects can be turned off.

## Shader effects

`art/fx.gd` puts two canvas-item shaders (`art/shaders/`) behind and over the Hollow backdrop: drifting fog with a forge glow, and rising embers. Settings has an Effects choice (off, low, high), kept on the device; Reduced motion freezes the shader clock. The shaders read no screen texture and have no loops. `tests/fx.gd` checks the setting; `tests/fx_compile.gd` compiles them on a real renderer under xvfb in CI. Any new shader opts in through `Fx`, never straight onto a node.
