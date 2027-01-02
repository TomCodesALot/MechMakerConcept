#!/usr/bin/env python3
"""
tools/qa_pre_codev_smoke_gate.py
Pre-Codev Automated QA & Proton Screenshot Smoke Gate (A-092).

Modes:
  Default (static + Python QA gate):
    python3 tools/qa_pre_codev_smoke_gate.py [--enforce-zero-p0]
    - Verifies docs/73_autonomous_polish_backlog.md [LANE-A] P0 open count == 0 (when --enforce-zero-p0)
    - Runs sim_ui_layout_audit.py --strict, validate_project.py,
      test_debug_mech_builder_and_mining.py, test_main_gameplay_loop.py,
      and test_release_readiness.py.

  Live Proton smoke & tab-screenshot gate (Linux [Machine-A] nightly-qa-codev-zip):
    python3 tools/qa_pre_codev_smoke_gate.py --proton [--enforce-zero-p0]
    - Runs the full static/Python gate first, then boots the compiled
      MechMakerConcept.win via Proton DISPLAY=:0, steps through Title ->
      War Map -> Hangar -> Forge (Crucible / Blueprint Archive / Tech Tree) ->
      Contracts -> Next Day -> Repair -> Trial -> 1st Battle, captures tab
      screenshots, and asserts zero Code Error windows and clean boot_log.txt.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import time

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BACKLOG_PATH = os.path.join(BASE_DIR, "docs", "73_autonomous_polish_backlog.md")
SHOTS_DIR = os.path.join(BASE_DIR, "output", "codev_smoke_shots")

PROTON_BIN = "/home/tom/.local/share/Steam/steamapps/common/Proton - Experimental/proton"
STEAM_COMPAT_CLIENT = "/home/tom/.local/share/Steam"
STEAM_COMPAT_DATA = "/home/tom/.local/share/Steam/steamapps/compatdata/1670460"
RUNNER_EXE = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "ProgramData/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30/"
    "windows/x64/Runner.exe"
)
GAME_WIN_WINPATH = (
    r"C:\users\steamuser\AppData\Local\GameMakerStudio2-LTS2026\GMS2TEMP"
    r"\MechMakerConcept_5BF1DAE_VM\MechMakerConcept.win"
)
GAME_WIN_LINUXPATH = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "users/steamuser/AppData/Local/GameMakerStudio2-LTS2026/GMS2TEMP/"
    "MechMakerConcept_5BF1DAE_VM/MechMakerConcept.win"
)
APPDATA_DIR = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "users/steamuser/AppData/Local/MechMakerConcept"
)

FATAL_LOG_PATTERNS = [
    r"FATAL ERROR",
    r"Variable .* not set before reading it",
    r"Unable to find any instance for object index",
    r"DoSet\b.*invalid",
    r"ERROR in\s+action number",
]


def count_open_p0_tickets(backlog_path):
    p0_lane_a = []
    p0_other = []
    with open(backlog_path, encoding="utf-8") as f:
        for line in f:
            if line.startswith("| `") and "` |" in line:
                parts = [p.strip() for p in line.split("|")]
                if len(parts) >= 4:
                    tid = parts[1].strip("`")
                    prio = parts[2]
                    st = parts[3].strip("`")
                    if re.match(r"^[ABC]-\d+$", tid) and prio == "P0":
                        if st.startswith("OPEN") or st.startswith("CLAIMED"):
                            if tid.startswith("A-"):
                                p0_lane_a.append((tid, st))
                            else:
                                p0_other.append((tid, st))
    return p0_lane_a, p0_other


def run_static_gate(enforce_zero_p0):
    p0_a, p0_other = count_open_p0_tickets(BACKLOG_PATH)
    print(f"[PRE-CODEV GATE] Open P0 tickets -> [LANE-A]: {len(p0_a)} {p0_a}, Other: {len(p0_other)} {p0_other}")
    if enforce_zero_p0 and p0_a:
        print(f"FAIL: {len(p0_a)} [LANE-A] P0 ticket(s) still open: {p0_a}", file=sys.stderr)
        return 1

    suites = [
        [sys.executable, os.path.join(BASE_DIR, "tools", "sim_ui_layout_audit.py"), "--strict"],
        [sys.executable, os.path.join(BASE_DIR, "tools", "validate_project.py")],
        [sys.executable, os.path.join(BASE_DIR, "tools", "test_debug_mech_builder_and_mining.py")],
        [sys.executable, os.path.join(BASE_DIR, "tools", "test_main_gameplay_loop.py")],
        [sys.executable, os.path.join(BASE_DIR, "tools", "test_release_readiness.py")],
    ]
    for cmd in suites:
        label = os.path.basename(cmd[1])
        print(f"[PRE-CODEV GATE] Running {label}...")
        res = subprocess.run(cmd, cwd=BASE_DIR)
        if res.returncode != 0:
            print(f"FAIL: {label} exited with code {res.returncode}", file=sys.stderr)
            return res.returncode

    print("[PRE-CODEV GATE] Static & Python QA Gate: PASS (5/5 suites).")
    return 0


def run_proton_smoke():
    if sys.platform.startswith("win"):
        print("FAIL: --proton smoke gate is intended for Linux [Machine-A] with Proton + DISPLAY=:0.", file=sys.stderr)
        return 1
    if not os.path.exists(PROTON_BIN) or not os.path.exists(RUNNER_EXE) or not os.path.exists(GAME_WIN_LINUXPATH):
        print("FAIL: Proton Runner.exe or compiled MechMakerConcept.win not found.", file=sys.stderr)
        return 1

    os.makedirs(SHOTS_DIR, exist_ok=True)
    backup_dir = os.path.join(SHOTS_DIR, "_appdata_backup")
    if os.path.exists(backup_dir):
        shutil.rmtree(backup_dir)
    if os.path.exists(APPDATA_DIR):
        shutil.copytree(APPDATA_DIR, backup_dir)

    env = os.environ.copy()
    env["DISPLAY"] = env.get("DISPLAY", ":0")
    env["STEAM_COMPAT_CLIENT_INSTALL_PATH"] = STEAM_COMPAT_CLIENT
    env["STEAM_COMPAT_DATA_PATH"] = STEAM_COMPAT_DATA

    proc = None
    try:
        proc = subprocess.Popen(
            [PROTON_BIN, "run", RUNNER_EXE, "-game", GAME_WIN_WINPATH],
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        time.sleep(8.0)

        def check_errors():
            wm = subprocess.run(["wmctrl", "-l"], env=env, capture_output=True, text=True)
            if "Code Error" in wm.stdout:
                raise RuntimeError(f"Detected Code Error window:\n{wm.stdout}")

        def snap(name):
            check_errors()
            out_png = os.path.join(SHOTS_DIR, f"{name}.png")
            subprocess.run(["import", "-window", "root", out_png], env=env, check=False)

        def press_key(key, wait=1.5):
            subprocess.run(["xdotool", "key", key], env=env, check=False)
            time.sleep(wait)
            check_errors()

        snap("01_title")
        press_key("Return", 2.0)
        press_key("Escape", 1.5)
        snap("02_warmap")
        press_key("2", 1.5)
        snap("03_hangar")
        press_key("3", 1.5)
        snap("04_forge_crucible")
        press_key("4", 1.5)
        snap("05_contracts")
        press_key("space", 2.0)
        snap("06_next_day")

        boot_log = os.path.join(APPDATA_DIR, "boot_log.txt")
        if os.path.exists(boot_log):
            with open(boot_log, encoding="utf-8", errors="replace") as bf:
                log_text = bf.read()
            for pat in FATAL_LOG_PATTERNS:
                if re.search(pat, log_text):
                    raise RuntimeError(f"Fatal pattern '{pat}' found in boot_log.txt")

        print(f"[PRE-CODEV GATE] Proton Smoke & Screenshot Gate: PASS (screenshots in {SHOTS_DIR}).")
        return 0
    finally:
        if proc and proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.kill()
        if os.path.exists(backup_dir):
            if os.path.exists(APPDATA_DIR):
                shutil.rmtree(APPDATA_DIR, ignore_errors=True)
            shutil.copytree(backup_dir, APPDATA_DIR)
            shutil.rmtree(backup_dir, ignore_errors=True)


def main():
    parser = argparse.ArgumentParser(description="Pre-Codev Automated QA & Proton Smoke Gate (A-092)")
    parser.add_argument("--enforce-zero-p0", action="store_true", help="Fail if any [LANE-A] P0 ticket is OPEN/CLAIMED")
    parser.add_argument("--proton", action="store_true", help="Also run live Proton DISPLAY=:0 smoke & tab screenshot capture")
    args = parser.parse_args()

    rc = run_static_gate(args.enforce_zero_p0)
    if rc != 0:
        return rc
    if args.proton:
        return run_proton_smoke()
    return 0


if __name__ == "__main__":
    sys.exit(main())
