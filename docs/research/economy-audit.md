# Phase 9 — Economy dependency audit
Static analysis of Reference B, using the candidate main assembly pointer table and adjacent pointer boundaries.

| Candidate method | Estimated bytes | Direct calls | Named matches |
|---|---:|---:|---:|
| Wave damage | 1904 | 45 | 0 |
| Wave health | 2088 | 49 | 0 |
| Upgrade cost multiplier | 284 | 2 | 0 |
| Workshop upgrade cost | 3628 | 57 | 45 |

Workshop cost candidate calls a bulk-purchase helper at 42 sites and a special bulk-purchase helper at 3 sites. This supports investigating shared pricing logic rather than treating each upgrade independently. The wave functions' direct calls did not resolve against the candidate main assembly map; other assemblies or runtime helpers may account for them. Exact formulas and semantic mapping remain unverified.

## Original design proposal
Use one authoritative pricing service for single and bulk purchases. Define independent cost curves, validate affordability against cumulative cost, test rounding and overflow, and ensure bulk buying produces the same result as repeated single purchases. Do not copy reference tables or code.
