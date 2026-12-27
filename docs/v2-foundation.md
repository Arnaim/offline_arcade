# Offline Arcade 2.0 — Foundation

This development milestone preserves the ten existing game engines and old score/statistic keys. The new schema marker is version 2; migration adds an independent vibration preference and never deletes records. Existing sound and theme settings stay intact.

The retro design uses locally painted pixel art, a midnight/gold palette, a cream light theme and responsive game grids. Android has a vector launcher, adaptive icon, branded native splash and an optional reduced-motion-aware home logo entrance.

The original four tabs remain during foundation work; Rewards navigation will be introduced with working progression rather than placeholders. Daily featured games are not yet daily challenges. New games, rewards, music, deeper statistics and game-specific enhancements are subsequent milestones.

CI runs static analysis, tests and builds a debug APK using the existing pinned Flutter SDK. Debug APKs from a different signing key cannot update an existing installation; production signing is a separate release task. Test on a spare device before replacing existing installations.
