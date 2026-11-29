# Aetherforge monetization specification v1.0
Status: owner direction approved; catalogue, exact prices, balancing and technical design proposed, not implemented.
## Owner decisions (2026-11-29)
1. All core content free. 2. Paid progression advantages up to 2–5x. 3. Mining, resources, research and Bastion bonuses. 4. One purchase per upgrade. 5. Individual prices NOK 59–149. 6. No all-inclusive bundle. 7. Bundle credit undecided (not applicable to current catalogue). 8. Permanent across every prestige reset. 9. Free players can earn partially equivalent bonuses. 10. Disabling purchased bonuses undecided. 11. Purchasable forge/Bastion skins, mining/combat effects, companion appearances, UI and environment themes. 12. Founder's Edition with exclusive cosmetics and permanent bonuses. 13. All expansions free. 14. No consumable purchases. 15. Optional donation-style supporter membership. 16. Shop accessible from main menu and dedicated gameplay tab. 17. Quiet occasional seasonal discounts, no notifications. 18. Cross-platform ownership where technically possible, optional account linking. 19. One shared competitive ranking. 20. Cover expenses, substantial side income, potentially full-time development.
No ads of any kind or ad SDKs. No unsolicited offers, purchase prompts, sales notifications, countdowns, shop badges, forced visits, or deliberate progression friction to sell relief. No paid randomized rewards or purchasable premium currency proposed. No content or prestige gates requiring payment.
## Proposed permanent catalogue
| SKU | Effect | NOK |
|---|---|---:|
| excavation_mastery | 2x mining damage | 99 |
| swift_excavation | 1.5x mining speed | 79 |
| abundant_veins | 2x mined resource yield | 129 |
| industrial_mastery | 2x refining speed | 79 |
| bastion_mastery | 2x weapon damage | 99 |
| eternal_fortress | 2x core health | 99 |
| defense_prosperity | 2x ordinary defense rewards | 129 |
| enlightenment | 2x research speed | 149 |
Total NOK 862. No all-inclusive bundle. Prices illustrative local retail prices, not verified store tiers.
## Balance contract (proposed)
Balance free progression first. Interpret 2–5x as target aggregate effective acceleration, not guaranteed per-SKU or global hard cap. Mining damage, speed and yield could nominally multiply to 6x; prototype alternative values or a clearly disclosed stacking rule before selling. Do not silently cap promised effects. Benchmark free and paid cohorts across all prestige layers; exclude one-time milestone rewards and prestige currencies from ordinary reward multipliers unless explicitly approved. Paid advantages affect shared rankings; disclose this and optionally show ownership/boost status with privacy safeguards. No claim of competitive parity. Exact formulas and ability to disable bonuses pending.
## Founder and supporter (proposed)
Founder NOK 199–249, exclusive cosmetic set plus distinct modest permanent bonus, not an all-upgrade bundle. Define exact bonus and overlap before launch. Optional supporter membership NOK 29–59/month, no gameplay advantages or expiring permanent purchases; transparent recurring billing, cancellation and restore as applicable. Not a charitable donation. Cosmetics direct purchases, previewable, no randomness. Free expansions indefinitely under current policy. No artificial scarcity.
## Commerce architecture
Platform-specific billing adapters, shared stable SKU registry and entitlement ledger independent of save and prestige. Verify transactions, idempotent fulfillment, pending/cancelled/refunded/revoked states, restore eligible purchases, optional account linking, explicit cross-platform limitations, offline cached verified entitlements with documented reconciliation. Never block core simulation on store availability. Do not trust save-file ownership flags. No actual billing until platform rules, tax, privacy, account security and refund handling reviewed. No promise of cross-platform portability until verified. Shared rankings require server-side validation and clear disclosure of paid advantage; defer online leaderboard implementation until security design approved.
## Delivery
M0–M2 free alpha; no real billing. M3–M4 mock catalogue and entitlement contracts; M5–M6 sandbox billing and balance tests; M7 commercial beta only after approval; M8 launch. No ads at any stage. Open: exact bonuses and stacking, founder effect, membership benefits, discount schedule, purchase disable, cross-platform rules, pricing and operating costs. No revenue forecast or validated balance claimed.
