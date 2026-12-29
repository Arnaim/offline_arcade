#!/usr/bin/env python3
"""Exercise public release UI in a disposable emulator, never a real phone."""
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PACKAGE = "com.offlinearcade.offline_games"
ACTIVITY = PACKAGE + "/.MainActivity"
OUTPUT = Path("device-qa")
OUTPUT.mkdir(exist_ok=True)

def adb(*args, binary=False):
    return subprocess.check_output(["adb", *args], timeout=90, text=not binary)

def ui():
    adb("shell", "uiautomator", "dump", "/sdcard/arcade-window.xml")
    root = ET.fromstring(adb("shell", "cat", "/sdcard/arcade-window.xml"))
    return [(n.get("text", "") + "\n" + n.get("content-desc", ""), n.get("bounds", ""))
            for n in root.iter("node")]

def locate(text, timeout=40, exact=False):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        try:
            for label, bounds in ui():
                if bounds and (any(part.strip().lower() == text.lower() or part.lower().startswith(text.lower()+", tab") for part in label.splitlines()) if exact else text.lower() in label.lower()):
                    return bounds
        except (subprocess.SubprocessError, ET.ParseError):
            pass
        time.sleep(0.4)
    raise AssertionError(f"UI did not show {text!r}")

def tap_text(text, timeout=40, exact=False):
    x1,y1,x2,y2 = map(int,re.findall(r"\d+",locate(text,timeout,exact)))
    adb("shell","input","tap",str((x1+x2)//2),str((y1+y2)//2))

def launch():
    adb("shell","am","force-stop",PACKAGE)
    adb("shell","am","start","-W","-n",ACTIVITY)
    locate("OFFLINE ARCADE",60)

def screenshot(name):
    (OUTPUT/name).write_bytes(adb("exec-out","screencap","-p",binary=True))

def finish_reaction():
    tap_text("Games", exact=True)
    tap_text("Reaction")
    tap_text("Start")
    for _ in range(5):
        tap_text("TAP!", 60)
    locate("Play Again", 60)
    screenshot("reaction-result.png")
    adb("shell","input","keyevent","4")
    tap_text("Stats", exact=True)
    locate("Total sessions")
    labels = "\n".join(label for label,_ in ui())
    assert re.search(r"Total sessions\s+1(?:\D|$)",labels,re.IGNORECASE), "Seeded session count not visible"
    assert "Reaction" in labels, "Reaction favorite/record not visible"
    screenshot("seeded-stats.png")

def load(apk, replace=False):
    args=["install"] + (["-r"] if replace else []) + [apk]
    result=adb(*args)
    assert "Success" in result, result

def main():
    if len(sys.argv) not in (3,4):
        raise SystemExit("usage: android_release_smoke.py MODE NEW_APK [V2_APK]")
    mode,new=sys.argv[1:3]
    adb("shell","svc","wifi","disable")
    adb("shell","svc","data","disable")
    if mode=="upgrade":
        load(sys.argv[3])
        launch()
        finish_reaction()
        before=adb("shell","dumpsys","package",PACKAGE)
        assert "versionName=2.0.0" in before
        load(new,replace=True)
        launch()
        tap_text("Stats", exact=True)
        locate("Total sessions")
        locate("Reaction")
        labels = "\n".join(label for label,_ in ui())
        assert re.search(r"Total sessions\s+1(?:\D|$)",labels,re.IGNORECASE), "Seeded session not retained"
        screenshot("upgraded-stats.png")
        print("Same-package v2 to v3 upgrade accepted; seeded Reaction record visible.")
        tap_text("Home", exact=True)
    else:
        load(new)
        launch()
    locate("50 GAMES")
    assert "versionName=3.0.0" in adb("shell","dumpsys","package",PACKAGE)
    screenshot("home-v3-offline.png")
    print("v3 app launched offline; 50-game home and package version verified.")

if __name__ == "__main__":
    try:
        main()
    except Exception:
        screenshot("failure.png")
        raise
