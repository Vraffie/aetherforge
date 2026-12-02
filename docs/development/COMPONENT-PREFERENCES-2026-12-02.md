# Preferences extraction — 2026-12-02

Stage 2 owner twenty-eight, baseline `8a30fd9`. The device-file owner provides
read/write and pure encode/tolerant restore, using own metadata and no Session or
game-save state. World alone constructs it. The legacy API remains unchanged.
Defaults, size checks, matching-type reads, unknown-key writes, flush/error result
and acceptance of future notation strings stay identical. No new keys or version.
Reforge keeps device choices; game time has no operation on them. Existing device
UI actions remain their own display-setting path, with no gameplay action change.

Nine actual pre-change device-file traces match, including missing/malformed/
oversized files, wrong types, unknown fields and valid/future strings. All 157
historical game traces still match. Standalone tests cover the file round trip,
failed writes, copied defaults, pure encode/restore and unknown fields. Independent
actual-code review approved; reviewer ran no suites.

All 88 required checks (import, 86 suites, startup) passed on official Godot 4.4.1.
Seed-77 level-30 handoff pacing is byte-identical: 15.2 and 7.0 simulated minutes.
[Exact checks and hashes](evidence/preferences-component-checks-2026-12-02.json).
No UI source or binding changed, so no new screenshots were required. Settings,
layout and action suites ran. All executions used temporary HOME/XDG and synthetic
files; no real saves. Physical-device, human or multi-day pacing were not tested.
No push, PR or merge. Stage 2 remains incomplete; no new features started.
