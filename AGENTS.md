# Agent delivery contract
Read docs/GAME_DESIGN.md and docs/ARCHITECTURE.md before editing. Coordinator assigns one issue and isolated worktree per agent. Architect defines interfaces; simulation engineer owns domain logic; content engineer owns registry; UI/art engineer owns procedural visuals; QA engineer owns independent tests; reviewer checks diff and evidence. Agents exchange structured handoffs: issue, commit, changed interfaces, assumptions, tests, blockers. Resolve conflicts through coordinator; never silently change shared contracts. No reference titles, proprietary assets or binaries. No protected branch pushes or destructive operations without approval. Each PR links issue, tests, screenshots when applicable and migration impact. Do not claim tests passed unless executed. Stop at unresolved product decisions or unavailable prerequisites.

Active release scope and delivery order: read MASTER_PROMPT.md and docs/IMPLEMENTATION.md. Follow docs/development/WORKFLOW.md and RELEASE_GATES.md. Future expansions are deferred. Commerce runs in parallel for first commercial release, not a private alpha prerequisite.

## UI design contract
For any UI, HUD, navigation or visual styling change, read and follow
[docs/UI_DESIGN.md](docs/UI_DESIGN.md). Reuse `art/theme.gd`, `art/palette.gd`,
`ui/design.gd` and the adaptive layout primitives. New screens must use the shared
shell title/context, semantic button roles, progressive disclosure and responsive
48 px targets. Verify fresh and progressed states at phone and desktop widths;
run `tests/ui_design.gd` and the affected action suites. Document any intentional
new component role in the design guide instead of adding an isolated visual style.
