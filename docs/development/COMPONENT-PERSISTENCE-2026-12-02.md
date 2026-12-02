# Persistence extraction — 2026-12-02

Stage 2 owner thirty, baseline `01fa00c`. Persistence owns save IO, recovery,
revision and UTC catch-up cursor. World supplies flat aggregate snapshot/restore
and time effects through a per-operation SaveContext. Loaded records are opaque;
the owner uses only metadata and clock ports. A supplied Session factory keeps
imports acyclic. Existing saved keys/types, version 7, envelope format/content,
checksum and backup policy remain unchanged. The envelope implementation is an
exact move to shared immutable metadata, with its old static facade retained.

File precedence, unsupported-save protection, rename/copy rotation, recovery
choice and failed-write cursor/revision order remain identical. Existing virtual
copy/move overrides still run through the facade. Stats settlement remains before
envelope clock restoration. Away gets its initial fixed limit, advances in old
batches and credits once on completion. Missing providers refuse before cursor
consumption or write. No new schema, migration, cap or production feature.

Standalone fake-codec tests use an opaque RefCounted payload with no Session,
covering IO, metadata, failed writes, missing capabilities, fixed budget and
idempotence. Seven actual pre-change traces cover rotation, failed snapshot copy,
corrupt save, newer save, both run-recovery choices and failed path. All 170
historical game/IO traces and nine device-file traces match. Independent actual
review approved; its alias-guard suggestion was implemented with a negative
fixture. Reviewer ran no suites. Private metadata/reflection/recognized alias,
production fixture imports and opaque .session traversal fail architecture tests.

All 90 required checks (import, 88 suites, startup) passed on official Godot 4.4.1.
An initial mechanical double-static declaration caused parse failures; it was fixed
before the final complete run. No failed attempt is counted as passing. Seed-77
level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact final checks and hashes](evidence/persistence-component-checks-2026-12-02.json).
Fresh/progressed Settings/Statistics captures inspected at phone 1206×2622 (390
logical width) and desktop, outside the repository. Capture fixtures deliberately
turn saving off; Settings/recovery action suites exercise real synthetic slot IO.
Temporary HOME/XDG only, no real saves. Existing software OpenGL V-Sync warning.
Physical-device, human and multi-day pacing were not tested. No push, PR or merge.
Stage 2 remains incomplete pending shared Session/venture/unlock coordination.
