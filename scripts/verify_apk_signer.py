#!/usr/bin/env python3
"""Check the actual verified signing certificates, supporting old and new SDK output."""
import re
import sys
from pathlib import Path

def verify(report, expected):
    expected = re.sub(r"[:\s]", "", expected).lower()
    if not re.fullmatch(r"[0-9a-f]{64}", expected):
        raise ValueError("Invalid expected SHA-256 fingerprint")
    # Current Android build-tools: V3.0 Signer: certificate SHA-256 digest: ...
    # Older build-tools: Signer #1 certificate SHA-256 digest: ...
    hashes = re.findall(
        r"(?im)^\s*(?:V\d+(?:\.\d+)*\s+)?Signer(?:\s*#?\s*\d+)?\s*:?\s+certificate\s+SHA-256\s+digest\s*:\s*([0-9a-f:]+)\s*$",
        report,
    )
    actual = {h.replace(":", "").lower() for h in hashes}
    counts = re.findall(r"(?im)^\s*Number of signers:\s*(\d+)\s*$", report)
    if not counts or any(count != "1" for count in counts):
        raise ValueError(f"Expected exactly one signer; reported counts: {counts}")
    if actual != {expected}:
        raise ValueError(f"Expected certificate {expected}, found {sorted(actual)}")
    return expected

if __name__ == "__main__":
    try:
        print(verify(Path(sys.argv[1]).read_text(), sys.argv[2]))
    except (ValueError, IndexError, OSError) as exc:
        sys.exit(str(exc))
