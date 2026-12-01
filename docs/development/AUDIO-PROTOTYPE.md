# The Hollow procedural soundboard

Open [the single-file soundboard](../../tools/hollow_soundboard.html) in a modern
browser and choose Enable audio. No server, build, audio files, fonts, libraries
or network connection are required. This is a browser prototype, not audio
integration into the Godot game.

## Graph and data

`MATERIALS` describes noise, swept tones, FM partials, debris and occasional
details. `CUES` holds reusable primitives. `GUARDIANS` describes event timelines.
All events are scheduled against the audio context's clock. A short lookahead
poll schedules ambience and crew work; wall-clock timers never fire individual
audio events.

The dry bus stays independent of architectural returns. `SPACES` describes
parallel damped feedback taps. Cold Intake uses 23/34 ms reflections and 1.4 kHz
damping; Rootbound uses 79/97/109 ms taps and 950 Hz damping. Floor 2 enables a
140 ms, 500 Hz recess reply. Inputs crossfade with equal-power gains, preserving
old tails. The master chain is a 30 Hz high-pass, gentle safety compressor,
volume and analyser. The compressor is not a calibrated true-peak limiter.

All sources have at least 3 ms attack and a finite decay, with a final linear
ramp to zero before stopping. FM depth also reaches zero. Cancellation uses an
8 ms fade. Buffers are freshly generated finite noise events, never loops.

## Owner feedback: slower and less repetitive

The original automatic footsteps were too busy. The default activity pace is
now 0.65x and adjustable from 0.35x to 1.20x. A larger crew's individual cadence
slows with the square root of its count; amplitude scales by its inverse square
root. Units have independent offsets, variable intervals, individual pauses and
longer shared rests. The three-footfall stealing cap remains.

Ambience excludes its two most recent types where choices allow. Bounded
exponential gaps are scaled by activity pace: about 4.6–21.5 seconds at default.
Sustained ambience has a final 3.2 kHz low-pass. Pick contact remains immediate,
while fragment intervals are longer. Three coherent strike articulations vary
body/crack balance and decay without repeating the last articulation. Pitch and
filter variation remain subtle.

The seeded one-minute scheduler probe with six units produced 36, 60 and 109
footfalls at 0.35x, 0.65x and 1.20x respectively. It included long rests and no
immediately repeated ambient types. This is scheduler evidence, not a listening
study or a guarantee that every listener will find the sound comfortable.

## Verification actually run

Chromium UI checks: all six presets, material selection, floor-2 recess routing,
floor-4/floor-5 blends, manual blend, pitch editing/export and tuning reset.
The 390 px layout has no horizontal overflow. The file loaded directly through
`file:`; clipboard fallback worked when clipboard permission was denied.

Offline audio renders: six floor/impact cases, four guardian sequences for each
guardian, forge, ambience and a six-unit stress case (17 total). Every rendered
sample was finite; peak amplitude stayed below 0.24, DC was negligible and tails
decayed below the test threshold. The footfall stress case held at three voices.
Live startup, six-unit activity and Stop all also worked with no page exceptions.
Measured results are in `evidence/audio-validation-2026-12-01.json`.

No claim of Safari/Firefox testing, physical phone validation, subjective
listening approval or finished game audio is made.

## Extending toward 510 floors

Add stable material IDs, new space recipes and floor records independently.
Each floor chooses its material, guardian and normalized architectural weights;
ore boundaries do not have to match architecture boundaries. `SpaceNetwork`
builds every registered architecture without a per-floor DSP implementation.
Add guardian sequences by combining existing primitives or introducing a new
primitive renderer. The UI's six-floor selector would become a depth browser.

JSON export includes the active material, all spaces, relevant guardian timeline,
shared cues, mix, pace and envelope rules. JSON is portable data; another engine
needs equivalent DSP adapters. Neither this prototype nor its export adds
unimplemented floors to the game.
