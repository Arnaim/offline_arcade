# Android release checklist

## Stable 2.0.0 — new permanent signing lineage

The owner accepted a fresh install because the original v1 debug signing key could not be recovered. The production application ID remains `com.offlinearcade.offline_games`; existing v1 installations must be uninstalled before installing v2, which deletes the old local data. The separately installable preview is not the production release.

### First release and future updates

The one-time bootstrap workflow creates the permanent v2 signing key in a temporary CI directory, verifies the release APK, and publishes an authenticated encrypted backup (`signing-backup.cms`) alongside the APK. The private recovery PEM is delivered separately to the owner; only its public certificate is committed. Keep the private recovery PEM and encrypted backup securely offline. The recovery PEM is not the Android signing key by itself.

To configure future signing, download `signing-backup.cms` and recover it locally with OpenSSL 3:

```sh
umask 077
mkdir -p "$HOME/.offline-arcade-signing"
openssl cms -decrypt -binary -inform DER -in signing-backup.cms -inkey Offline_Arcade_v2_recovery_key.pem -out signing-backup.tar.gz
tar -xzf signing-backup.tar.gz -C "$HOME/.offline-arcade-signing"
rm signing-backup.tar.gz
python3 scripts/setup_release_signing.py
```

The setup script verifies the recovered key against the published v2 certificate before uploading secrets. Never generate a replacement key once v2 is published. Keep the recovery PEM private.

### Alternative manual initial key setup (only before first release)

Install Python 3, JDK 17 or later (keytool), and GitHub CLI (gh). Sign in using `gh auth login` with an account that can manage Actions secrets for this repository. Review and run `python scripts/setup_release_signing.py` (or `python3`). It creates a new PKCS12 key once, retains its private key and password in a local directory outside the repo, sets five GitHub Actions secrets without printing them, and starts the signed release workflow. It never replaces a key or an already published v2 release. Save an offline encrypted backup of the local signing directory and protect it with access controls. Do not commit, upload publicly, or share signing credentials.

The workflow requires ARCADE_KEYSTORE_BASE64, ARCADE_KEYSTORE_PASSWORD, ARCADE_KEY_ALIAS, ARCADE_KEY_PASSWORD and ARCADE_SIGNER_SHA256. The last is the SHA-256 fingerprint of the permanent certificate. Before publishing, analysis, tests, optimized build, pinned certificate, application ID, version and absence of INTERNET/debuggable flags are checked. The release includes the APK, SHA256SUMS and public signer fingerprint. If the same key is used later, Android can update v2 in place.

### Device acceptance (not yet performed)

- Test the release in airplane mode; navigate all 19 games.
- Check small-phone, tablet and landscape controls, pause/resume, audio focus, volume and reduced motion.
- Verify rewards, daily mode, marathon, local versus and score persistence after force-close.
- Verify future updates use the same v2 signing certificate and preserve local data.
- Full screen-reader and landscape coverage of every original game is not claimed.
