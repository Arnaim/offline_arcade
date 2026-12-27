#!/usr/bin/env python3
"""One-time local setup for the owner's permanent Offline Arcade v2 signing key.

Requires Python 3, JDK keytool and authenticated GitHub CLI. No key material is
printed, committed, or uploaded as an artifact. Keep a protected offline backup.
"""
import base64
import hashlib
import json
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import sys
import tempfile

REPO = "Arnaim/offline_arcade"
ALIAS = "offline-arcade"
ROOT = Path.home() / ".offline-arcade-signing"
KEY = ROOT / "release.p12"
PASSWORD = ROOT / "password.txt"
MARKER = ROOT / "initialized.json"


def run(args, **kwargs):
    return subprocess.run(args, check=True, **kwargs)


def private_write(path, data):
    fd = os.open(path, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(data)


def main():
    for program in ("gh", "keytool"):
        if not shutil.which(program):
            sys.exit(f"Install {program} and make it available on PATH first.")
    run(["gh", "auth", "status", "--hostname", "github.com"])
    existing = run(
        ["gh", "api", f"repos/{REPO}/actions/secrets", "--paginate",
         "--jq", ".secrets[].name"], capture_output=True, text=True
    ).stdout.splitlines()
    expected = {"ARCADE_KEYSTORE_BASE64", "ARCADE_KEYSTORE_PASSWORD",
                "ARCADE_KEY_ALIAS", "ARCADE_KEY_PASSWORD", "ARCADE_SIGNER_SHA256"}
    if not ROOT.exists() and expected.intersection(existing):
        sys.exit("Signing secrets already exist. Refusing to create a replacement key. "
                 "Recover your existing signing directory first.")
    release = run(
        ["gh", "release", "list", "--repo", REPO, "--limit", "100",
         "--json", "tagName"], capture_output=True, text=True
    )
    published = any(item["tagName"] == "v2.0.0" for item in json.loads(release.stdout))
    if published and not (KEY.exists() and PASSWORD.exists() and MARKER.exists()):
        sys.exit("Recover the encrypted signing backup before configuring secrets.")
    ROOT.mkdir(mode=0o700, exist_ok=True)
    if KEY.exists() != PASSWORD.exists():
        sys.exit("Incomplete local signing directory. Recover the matching backup; "
                 "do not generate a replacement.")
    if KEY.exists():
        password = PASSWORD.read_text(encoding="utf-8").strip()
    else:
        password = secrets.token_urlsafe(36)
        private_write(PASSWORD, password + "\n")
        env = dict(os.environ, ARCADE_LOCAL_KEY_PASSWORD=password)
        run(["keytool", "-genkeypair", "-keystore", str(KEY),
             "-storetype", "PKCS12", "-alias", ALIAS, "-keyalg", "RSA",
             "-keysize", "3072", "-validity", "10000",
             "-dname", "CN=Offline Arcade Release",
             "-storepass:env", "ARCADE_LOCAL_KEY_PASSWORD",
             "-keypass:env", "ARCADE_LOCAL_KEY_PASSWORD"], env=env)
        if os.name != "nt":
            KEY.chmod(0o600)
    env = dict(os.environ, ARCADE_LOCAL_KEY_PASSWORD=password)
    cert = run(["keytool", "-exportcert", "-keystore", str(KEY),
                "-storetype", "PKCS12", "-alias", ALIAS,
                "-storepass:env", "ARCADE_LOCAL_KEY_PASSWORD"],
               env=env, capture_output=True).stdout
    fingerprint = hashlib.sha256(cert).hexdigest()
    if MARKER.exists():
        old = json.loads(MARKER.read_text(encoding="utf-8"))
        if old["sha256"] != fingerprint:
            sys.exit("Local certificate changed. Refusing to replace the permanent key.")
    else:
        if "ARCADE_SIGNER_SHA256" in existing:
            sys.exit("A pinned signer already exists but this local directory has no "
                     "initialization marker. Recover the original signing directory.")
        private_write(MARKER, json.dumps({"sha256": fingerprint, "alias": ALIAS}) + "\n")
    if published:
        with tempfile.TemporaryDirectory() as temp:
            run(["gh", "release", "download", "v2.0.0", "--repo", REPO,
                 "--pattern", "SIGNER-SHA256.txt", "--dir", temp])
            pinned = (Path(temp) / "SIGNER-SHA256.txt").read_text().strip()
        if pinned.lower() != fingerprint:
            sys.exit("Recovered key does not match the published v2 certificate.")
    values = {
        "ARCADE_KEYSTORE_BASE64": base64.b64encode(KEY.read_bytes()).decode("ascii"),
        "ARCADE_KEYSTORE_PASSWORD": password,
        "ARCADE_KEY_ALIAS": ALIAS,
        "ARCADE_KEY_PASSWORD": password,
        "ARCADE_SIGNER_SHA256": fingerprint,
    }
    for name, value in values.items():
        run(["gh", "secret", "set", name, "--repo", REPO],
            input=value, text=True)
    print("Signing secrets configured. Back up this private directory:", ROOT)
    print("Public certificate SHA-256:", fingerprint)
    if not published:
        run(["gh", "workflow", "run", "signed-release.yml", "--repo", REPO,
             "--ref", "main", "-f", "publish=true"])
        print("Release workflow dispatched. Check the Actions tab for the actual result.")
    else:
        print("Existing release preserved. Permanent signing is configured for future builds.")


if __name__ == "__main__":
    main()
