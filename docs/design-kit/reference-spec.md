# Aetherforge UI Design System Specification

## 1. Color Palette (Warm Basalt & Burnished Bronze)

| Token | Hex | Semantic Role |
|---|---|---|
| `--bg-soot` | `#121110` | Deepest cavern and arena backdrop |
| `--surface-basalt` | `#1B1917` | Primary UI panels, top HUD bar, left nav rail |
| `--surface-hearth` | `#24211E` | Interactive cards, upgrade rows, secondary drawers |
| `--border-ash` | `#38332E` | `1px` hairline structural dividers and ruler ticks |
| `--accent-bronze` | `#B88A4D` | Active nav states, primary CTAs, mechanical trim |
| `--accent-ember` | `#D96B27` | Forge heat, Blast Kegs, Run Charge, active smelting |
| `--accent-verdigris` | `#4E8C75` | Mineral veins, positive stat deltas, Cultivation |
| `--accent-amethyst` | `#7E6AA8` | Restrained aether resonance, Sigils, Temper/Reforge |
| `--accent-rust` | `#A84A3E` | Unaffordable / warning indicators |
| `--text-bone` | `#E4DFD7` | Primary titles, active resource numbers |
| `--text-ash` | `#8F887F` | Secondary labels, costs, inactive tabs |

## 2. Core UX Patterns

- **Decision-Making Cards:** Title + Level -> Exact Quantified Delta (Oxidized Verdigris) -> Resource Cost with inline progress fill.
- **Bastion Dual-Economy Separation:** Temporary Run Charge (ember-accented strip attached to the combat viewport) is visually separated from Persistent Marks & Mining Materials (basalt cards in the right inspector).
- **Reforge Diff Preview:** Calm 3-column ledger (Resets This Cycle / Retained Permanently / Temper Payout) with next-floor payout threshold preview.
- **Progressive Disclosure:** Navigation pillars unlock as Guardians fall; tiny 6px status dots replace noisy bouncing badges.
- **Reduced Motion:** Crisp opacity flashes and static delta badges replace screen shake and heavy particle bursts when `prefers-reduced-motion` is enabled.
