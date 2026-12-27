# Android release checklist

## Preview (safe alongside v1)
The release-mode preview has the application ID `com.offlinearcade.offline_games.preview` and label **Offline Arcade Preview**. It uses separate local storage and a CI debug signing key. Installing it cannot replace v1 or transfer its scores. CI must pass Flutter analysis, tests, APK signature verification, package ID and no-INTERNET checks. Preview-to-preview upgrades may require matching CI signing keys.

## Stable 2.0 upgrade
Original v1.0.1 source uses debug signing; the exact installed APK signing key must be recovered from the machine that produced it. The release workflow refuses to use a newly generated key for an upgrade. Keep v1 installed until compatibility is verified. Never uninstall to solve a certificate mismatch.

Configure GitHub Actions secrets privately: ARCADE_KEYSTORE_BASE64, ARCADE_KEYSTORE_PASSWORD, ARCADE_KEY_ALIAS, ARCADE_KEY_PASSWORD. These must represent the original signing key, not a new debug key. Do not commit or share the keystore/password. For the old debug.keystore the alias may be androiddebugkey, but confirm against the actual file. The signed-release workflow on main builds version 2.0.0 (code 4), verifies its signer against the archived v1 APK, and checks package identity and permissions. A push changing pubspec.yaml on main triggers the verified release automatically; after configuring secrets, manually run Signed Android release with publish=true or rerun the failed release workflow. No signing secret is required for the optional development preview.

## Device acceptance (not yet performed)
- Install preview next to v1; launch in airplane mode; navigate all 19 games.
- Test gameplay and controls on a small portrait phone, a tablet and landscape.
- Verify pause, background/resume, mute, volume, vibration, audio focus and reduced motion.
- Verify rewards, daily mode, marathon, local versus and score persistence after force-close.
- On a backup/test device with v1 installed, install the matching signed APK over v1 and verify records/settings survive.
- Confirm release APK is not debuggable, no network permission, hash and signing certificate match expected values.
- Device acceptance remains recommended and has not been performed. Publication was requested for 2.0.0 with automated gates and exact signing compatibility; the release notes disclose the device-testing limitation. Full accessibility for every game and cross-platform custom audio are not claimed.
