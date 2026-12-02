# Clock extraction — 2026-12-02

Stage 2 owner twenty-seven, baseline `2446ab0`. Clock privately owns total and
credited away ticks. Public queries/actions, own tolerant serializer and package
fixture replace Session fields. Saved counter strings, envelope validation and
restore order are unchanged; no limit or extra Statistics settlement is added.
Wall time, revision and launch cursor remain persistence responsibilities.

Missing Clock disables dependent mutation before queue, timer or cursor changes.
Independent actual-code review caught missing read guards in Goals events and the
Bench-due projection; both were corrected and regression tested, then approved.
Reviewer ran no suites. All normal phase order and arithmetic remain identical.
Partial catch-up advances total ticks; completion credits away once. Reforge keeps
both counters. No new save fields, features, rates or time-away limits.

Eight actual pre-change cases cover bare/wrapped/legacy saves, large counters,
partial origin, malformed counters, bad checksum and unsupported envelope. All 157
historical traces match. The partial catch-up reload is a synthetic codec snapshot;
the product still refuses saving during active catch-up. Standalone tests cover
chunked counters, tolerant/atomic restore, detached views, large values, absence,
Reforge retention and actual-composition missing-provider/away completion cases.

All 87 required checks (import, 85 suites, startup) passed on official Godot 4.4.1.
Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact checks and hashes](evidence/clock-component-checks-2026-12-02.json).
Fresh/progressed Statistics and Bench captures were inspected at phone 1206×2622
(390 logical width) and desktop; images stay outside the repository. Fresh views
use fixture navigation below normal gates. Temporary HOME/XDG and synthetic saves
only. Existing software OpenGL V-Sync warning remains. Physical devices, human
pacing and multi-day behavior were not verified. No push, PR or merge.

Stage 2 is incomplete. Remaining boundaries are device preferences, aggregate
persistence, Completion projection and shared composition/effects dispatch. The
independent inventory audit identifies Ventures totals as composition rather than
another stock owner; dormant test-only prototypes need documented exclusion.
Stage 3 and queued bridge features have not started.
