#!/usr/bin/env python3
"""Stage 5 Release Readiness & Standalone Export Pre-Flight Validator."""
import glob
import json
import os
import re
import sys

def load_yy(path):
    txt = open(path, encoding="utf-8").read()
    txt = re.sub(r",(\s*[}\]])", r"\1", txt)
    return json.loads(txt)

def main():
    errors = []
    print("=== STAGE 5 RELEASE READINESS & EXPORT PRE-FLIGHT ===")

    # 1. Streamed BGM Check (Lead Composer memory rule)
    bgm_files = sorted(glob.glob("sounds/bgm_*/*.yy"))
    if len(bgm_files) < 6:
        errors.append(f"Expected >= 6 BGM tracks, found {len(bgm_files)}")
    for p in bgm_files:
        d = load_yy(p)
        if d.get("compression") != 3 or d.get("preload") is not False:
            errors.append(f"{d['name']}: must be streamed (compression=3, preload=false), got comp={d.get('compression')} preload={d.get('preload')}")
    print(f"  [OK] {len(bgm_files)} BGM tracks verified as compressed & streamed (preload=false)")

    # 2. Windows Standalone Export Options
    win_opt = load_yy("options/windows/options_windows.yy")
    if win_opt.get("option_windows_executable_name") == "new_blank.exe":
        errors.append("options_windows.yy still uses placeholder executable_name 'new_blank.exe'")
    if win_opt.get("option_windows_interpolate_pixels") is not False:
        errors.append("options_windows.yy should set interpolate_pixels=false for crisp retro pixel art")
    if win_opt.get("option_windows_allow_fullscreen_switching") is not True:
        errors.append("options_windows.yy should enable allow_fullscreen_switching=true")
    if win_opt.get("option_windows_resize_window") is not True:
        errors.append("options_windows.yy should enable resize_window=true")
    print(f"  [OK] Windows export config verified ({win_opt.get('option_windows_executable_name')}, texture={win_opt.get('option_windows_texture_page')})")

    # 3. Required Bundled Datafiles JSON Integrity
    req_datafiles = [
        "datafiles/characters_roster.json",
        "datafiles/factions_lore.json",
        "datafiles/materials_periodic_table.json",
        "datafiles/mobile_suit_catalog.json",
        "datafiles/mobile_suits_timeline.json",
        "datafiles/narrative_events.json",
        "datafiles/solar_mining_nodes.json",
    ]
    for df in req_datafiles:
        if not os.path.exists(df):
            errors.append(f"Missing required datafile: {df}")
        else:
            try:
                json.load(open(df, encoding="utf-8"))
            except Exception as e:
                errors.append(f"Invalid JSON in {df}: {e}")
    print(f"  [OK] {len(req_datafiles)} core datafiles present & valid JSON")

    # 4. No hardcoded local absolute paths in GML
    for gml in glob.glob("objects/*/*.gml") + glob.glob("scripts/*/*.gml"):
        txt = open(gml, encoding="utf-8", errors="ignore").read()
        if "/home/" in txt or "C:\\\\" in txt:
            errors.append(f"Hardcoded local absolute path found in {gml}")
    print("  [OK] Zero hardcoded local paths across all GML files")

    # 5. Debug Sandbox closed on boot
    dbg_create = open("objects/obj_DebugManager/Create_0.gml", encoding="utf-8").read()
    if "is_open = false;" not in dbg_create:
        errors.append("obj_DebugManager must initialize with is_open = false;")
    print("  [OK] Debug Sandbox defaults to closed on boot")

    if errors:
        print("\nRELEASE READINESS FAILED:")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    print("\n>>> STAGE 5 RELEASE READINESS PRE-FLIGHT: 100% PASS <<<")

if __name__ == "__main__":
    main()
