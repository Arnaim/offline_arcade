# Android release checklist

## Stable 2.0.0 — new permanent signing lineage

The owner accepted a fresh install because the original v1 debug signing key could not be recovered. The production application ID remains `com.offlinearcade.offline_games`; existing v1 installations must be uninstalled before installing v2, which deletes the old local data. The separately installable preview is not the production release.

### One-time key setup (run on the owner's computer)

Install Python 3, JDK 17 or later (keytool), and GitHub CLI (gh). Sign in using `gh auth login` with an account that can manage Actions secrets for this repository. Review and run `python scripts/setup_release_signing.py` (or `python3`). It creates a new PKCS12 key once, retains its private key and password in a local directory outside the repo, sets five GitHub Actions secrets without printing them, and starts the signed release workflow. It never replaces a key or an already published v2 release. Save an offline encrypted backup of the local signing directory and protect it with access controls. Do not commit, upload publicly, or share signing credentials.

The workflow requires ARCADE_KEYSTORE_BASE64, ARCADE_KEYSTORE_PASSWORD, ARCADE_KEY_ALIAS, ARCADE_KEY_PASSWORD and ARCADE_SIGNER_SHA256. The last is the SHA-256 fingerprint of the permanent certificate. Before publishing, analysis, tests, optimized build, pinned certificate, application ID, version and absence of INTERNET/debuggable flags are checked. The release includes the APK, SHA256SUMS and public signer fingerprint. If the same key is used later, Android can update v2 in place.

### Device acceptance (not yet performed)

- Test the release in airplane mode; navigate all 19 games.
- Check small-phone, tablet and landscape controls, pause/resume, audio focus, volume and reduced motion.
- Verify rewards, daily mode, marathon, local versus and score persistence after force-close.
- Verify future updates use the same v2 signing certificate and preserve local data.
- Full screen-reader and landscape coverage of every original game is not claimed.
