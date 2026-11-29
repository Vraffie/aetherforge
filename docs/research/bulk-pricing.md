# Phase 10 — Bulk pricing
Reference B static candidate mapping, using metadata token slots and ELF relocations. Function spans estimated from next distinct mapped pointer.

| Path | Bytes | Direct calls | FP add | FP multiply | FP compare |
|---|---:|---:|---:|---:|---:|
| Standard dispatcher | 136 | 3 | 0 | 0 | 0 |
| Special dispatcher | 128 | 4 | 0 | 0 | 0 |
| Standard fixed quantity | 1400 | 11 | 13 | 9 | 6 |
| Standard maximum | 1668 | 11 | 15 | 9 | 10 |
| Special fixed quantity | 660 | 2 | 3 | 2 | 0 |
| Special maximum | 1096 | 4 | 5 | 2 | 4 |

Both dispatchers call their corresponding fixed and maximum helpers. Both standard helpers call the upgrade cost multiplier twice. Standard immediate floating constants: -1, -0.5, 0.5, 1. Special helpers: 1. Exact meanings, rounding rules and cost curves are unresolved. Counts are static call sites, not execution frequencies.

## Original Aetherforge proposal
Define a pricing policy with cost(level), cumulative_cost(level, quantity), max_affordable(level, balance, cap). For an independently chosen geometric curve c(n)=b*r^n, cumulative unrounded cost is b*r^n*(r^q-1)/(r-1), with linear limit for r=1. If individual costs are rounded, sum rounded prices or use a verified equivalent; never assume rounding commutes with summation. Find maximum quantity by monotone binary search with finite caps and exact affordability checks. Apply purchases atomically and test against repeated single purchases, insufficient funds, caps, zero quantity, huge numbers and discount boundaries. This is a design proposal, not a recovered reference formula.
