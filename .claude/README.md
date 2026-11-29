# Aetherforge agent team

Start a Claude Code session from the repository root and ask the main session to coordinate work using the project agents in `.claude/agents/`. The main session is responsible for actual dispatch; the coordinator definition is not a background daemon.

## Workflow
1. Inspect main, CI, AGENTS.md, design and open issues.
2. Assign a single issue and isolated worktree per implementation agent; record base SHA, file ownership and acceptance criteria.
3. Ask principal-architect to review shared contracts. Relay findings to affected specialists before edits.
4. Dispatch independent implementation tasks concurrently only when file ownership and dependencies permit.
5. QA independently tests; independent-reviewer reviews the diff; specialists respond to findings. Security-reviewer joins trust-boundary changes.
6. Main session integrates reviewed changes, release-engineer verifies CI, documentation-engineer updates checkpoint. Obtain applicable approval before merge.

Use direct agent messaging only if the runtime actually supports it; otherwise relay structured handoffs through the main session. No autonomous execution after session termination. Read-only tool allowlists restrict reviewers; other ownership boundaries are instructions, not sandbox enforcement.

## First task
Integrate authoritative gameplay session and move UI-owned transactions into domain commands, preserving current save compatibility. Add regression tests before expanding the interface. Do not finalize unresolved prestige or server-time policy.
