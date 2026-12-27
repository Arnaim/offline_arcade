# Asset provenance

The v2 game boards, tile bevels, starfields, skyline, patterned backgrounds, and game sprites are original vector drawings implemented in Dart. They are rendered locally and require no downloads or third-party assets. No external art or fonts are included in this milestone. Audio and additional artwork are separate work.

## Audio

The original eight-bar chiptune loop and nine short feedback/pad sounds are synthesized using square/triangle waves, envelopes and deterministic noise. No existing music or samples were used. All PCM WAV resources are bundled under `android/app/src/main/res/raw/`. Android playback uses the platform MediaPlayer and SoundPool, with independent volume and foreground/audio-focus handling. Other platforms use system feedback only.
