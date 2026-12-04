# Procedural art
Related: issue #19. All gameplay art here is original and drawn by GDScript. No image files, external packs, downloaded textures or copied assets. Text uses the engine's default font.

## Layout
- art/palette.gd: shared colours. art/theme.gd: interface styling.
- art/shapes.gd: art registry. Unit-space polygons, cached per id and variant. Variants use a local hash and never touch simulation RNG.
- art/mine_floor.gd, art/icon.gd, art/bastion_view.gd: views. They read simulation state and never change it. The mine floor only requests hits through a signal.

## Screen layout
A bottom bar switches between Excavation, Bastion, Forge, Automatons, Skills and Reforge. The Bastion page stacks the battlefield, core and wave bars, then tier and speed controls, upgrade cards in Attack, Defense and Utility groups, and the run button. The cards sell run upgrades during a run and workshop upgrades otherwise.

## Bastion battle
The view draws the simulated run: each wraith sits at its own distance and direction, the beam follows the last shot, the turret faces it, and a burst marks each kill. Elites and bosses are larger and carry one or two rings; damaged enemies show a health bar. The inner teal ring is weapon range. The arcs around the platform show core integrity and shield. With reduced motion, kill bursts are left out and the beam does not fade; enemies still move, because their positions are game state.

## Mining interaction
Rocks sit scattered on a walled cave floor. A floor's twenty rocks show as two faces of ten: the second appears once the first is broken. Each rock has its own size and one of six silhouettes (boulder, spire, slab, twin peaks, overhang, wedge); ore icons keep the boulder. Tapping hits a rock once; holding hits two times a second and can be dragged between rocks. Arrow keys and accept work when the floor has focus. Floating controls sit on the right edge: up (previous floor; this also turns Repeat on), down (next floor), the Repeat switch and the automation switch. A cleared floor returns after one second: the next floor when Repeat is off, the same floor when it is on. Floating chest meters on the left show progress toward the next Salvage Cache and Sigil Coffer, and open them when ready; the crate and the pointed casket differ in shape as well as colour. Crafting sits in a panel under the floor. Each group of three floors yields one of the Hollow’s ten ores.
- art/gallery.tscn: preview of every registered id. tests/art_geometry.gd: registry geometry checks.

## Surface style
`art/hearthmark.gd` gives Aetherforge's pieces their own surface, built on the "Forged" rule: hammered facets and a chamfered edge lit from the upper left; on forged work a chiselled line that follows the outline, rivets and a three-notch maker's mark; on rock, pits and fractures; and a forked ember seam (on the mine wall only on a few blocks, at lower strength so rocks stay in front). Detail depends on size: nothing under 14 px, and small parts such as icon pieces get less, so silhouettes stay clean. The interface uses the same rule through `art/forged_plate.gd` (see UI_DESIGN.md, "Forged interface"). It is drawn from code as one triangle list per piece (one for the whole wall), built once and cached, with no clock or RNG. Building a screenful of new wall takes about 44 to 48 ms on the development desktop; it has not been measured on a phone.

## Readability
Resources and enemies differ by silhouette as well as colour. Rock damage shows as a number, a bar and cracks. Core integrity shows as a number and arc length. Reduced motion stops idle animation, rock shake and number movement, and holds enemies still; the setting is not yet saved.

## Outstanding for #19
Android rendering and performance profiling, shaders and particles, batching for large enemy counts, safe areas and text scaling. The Bastion view builds no new geometry per frame, but its redraw has not been profiled.
