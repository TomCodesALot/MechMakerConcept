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

    # 6. Guarded boot_log.txt file I/O (prevent read-only Windows export crash)
    for boot_gml in [
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_NemesisManager/Create_0.gml",
    ]:
        btxt = open(boot_gml, encoding="utf-8").read()
        matches = list(re.finditer(r'file_text_open_\w+\(\s*"boot_log\.txt"\s*\)', btxt))
        if not matches:
            errors.append(f"{boot_gml}: expected guarded boot_log.txt open call")
        for m in matches:
            pre = btxt[max(0, m.start() - 120):m.start()]
            post = btxt[m.end():min(len(btxt), m.end() + 220)]
            if "try" not in pre or "!= -1" not in post:
                errors.append(f"{boot_gml}: boot_log.txt open at offset {m.start()} must be wrapped in try and guarded with != -1")
    print("  [OK] boot_log.txt file handles guarded in HQTerminal & NemesisManager")

    # 7. Defeat BGM fallback readiness & one-shot completion cleanup
    aud_mgr = open("scripts/scr_audio_manager/scr_audio_manager.gml", encoding="utf-8").read()
    defeat_m = re.search(r'case\s+"defeat"\s*:(.*?)break;', aud_mgr, re.DOTALL)
    if not defeat_m:
        errors.append('scr_audio_manager.gml: missing case "defeat": handler')
    else:
        defeat_blk = defeat_m.group(1)
        if 'asset_get_index("bgm_defeat_somber")' not in defeat_blk or "audio_exists(" not in defeat_blk or "bgm_hq_ambience" not in defeat_blk:
            errors.append('scr_audio_manager.gml: case "defeat" must safely resolve bgm_defeat_somber via asset_get_index + audio_exists with bgm_hq_ambience fallback')

    aud_step = open("objects/obj_AudioManager/Step_0.gml", encoding="utf-8").read()
    if "!target_bgm_loop" not in aud_step or "!audio_is_playing(current_bgm_inst)" not in aud_step or "current_bgm_inst = noone;" not in aud_step or "current_bgm_asset = noone;" not in aud_step:
        errors.append("obj_AudioManager/Step_0.gml: missing natural completion cleanup for one-shot BGM tracks")
    print("  [OK] Defeat BGM fallback & one-shot audio cleanup verified")

    # 8. Restored HQTerminal UI modals & DIV 3-6 Flagship Divisions
    hq_draw = open("objects/obj_HQTerminal/Draw_64.gml", encoding="utf-8").read()
    if "field_guide_open" not in hq_draw or "HEPHAESTUS FIELD GUIDE" not in hq_draw:
        errors.append("obj_HQTerminal/Draw_64.gml: missing field_guide_open modal")
    if 'audience_faction_id != ""' not in hq_draw or "DIPLOMATIC AUDIENCE //" not in hq_draw:
        errors.append("obj_HQTerminal/Draw_64.gml: missing audience_faction_id diplomatic modal")

    divs_m = re.search(r'var\s+_divisions\s*=\s*\[(.*?)\n\s*\];', hq_draw, re.DOTALL)
    if not divs_m:
        errors.append("obj_HQTerminal/Draw_64.gml: could not locate Flagship _divisions array")
    else:
        divs_blk = divs_m.group(1)
        for div_num, div_id in [
            ("DIV 3", "defense_tier"),
            ("DIV 4", "weapons_tier"),
            ("DIV 5", "propulsion_tier"),
            ("DIV 6", "pilot_suite_tier"),
        ]:
            dm = re.search(rf'id:\s*"{div_id}".*?(?=\n\s*\{{|\Z)', divs_blk, re.DOTALL)
            if not dm:
                errors.append(f"obj_HQTerminal/Draw_64.gml: missing {div_num} ({div_id}) in Flagship _divisions")
            else:
                d_entry = dm.group(0)
                for req_key in ("desc:", "tiers:", "alloys:", "costs:"):
                    if req_key not in d_entry:
                        errors.append(f"obj_HQTerminal/Draw_64.gml: {div_num} ({div_id}) missing '{req_key}' field")
    print("  [OK] HQTerminal field_guide_open, audience_faction_id & DIV 3-6 Flagship Divisions verified")

    # 9. HQTerminal Step_0 modal guards against hotkey/VN leaks
    hq_step = open("objects/obj_HQTerminal/Step_0.gml", encoding="utf-8").read()
    vn_guard_m = re.search(r'if\s*\(!weld_active\s*&&\s*!quench_active\)\s*\{(.*?)\n\}', hq_step, re.DOTALL)
    if not vn_guard_m or "salvager_intro_active" not in vn_guard_m.group(1) or "patron_summons_modal" not in vn_guard_m.group(1):
        errors.append("obj_HQTerminal/Step_0.gml: post-prologue VN trigger must guard against salvager_intro_active and patron_summons_modal")
    hk_guard_m = re.search(r'var\s+_hq_modal_blocked\s*=\s*\((.*?)\);', hq_step, re.DOTALL)
    if not hk_guard_m or "salvager_intro_active" not in hk_guard_m.group(1) or "patron_summons_modal" not in hk_guard_m.group(1):
        errors.append("obj_HQTerminal/Step_0.gml: _hq_modal_blocked must guard salvager_intro_active and patron_summons_modal against hotkey leaks")
    print("  [OK] HQTerminal Step_0 salvager_intro_active & patron_summons_modal guards verified")

    # 10. AudioManager play_bgm fade-out race guard
    aud_create = open("objects/obj_AudioManager/Create_0.gml", encoding="utf-8").read()
    play_bgm_m = re.search(r'play_bgm\s*=\s*function\(_asset,\s*_fade_ms\s*=\s*800,\s*_loop\s*=\s*true\)\s*\{(.*?)\n\};', aud_create, re.DOTALL)
    if not play_bgm_m:
        errors.append("obj_AudioManager/Create_0.gml: could not locate play_bgm function")
    else:
        pb_body = play_bgm_m.group(1)
        if "fade_state != 1" not in pb_body or "current_bgm_loop == _loop" not in pb_body:
            errors.append("obj_AudioManager/Create_0.gml: play_bgm must verify fade_state != 1 and current_bgm_loop == _loop before early-returning")
    print("  [OK] obj_AudioManager play_bgm fade-out race guard verified")

    # 11. stronghold_defeat_modal_open & debrief_modal_open input/ESC guards
    draw_blk_m = re.search(r'var\s+_modal_blocking\s*=\s*\((.*?)\);', hq_draw, re.DOTALL)
    if not draw_blk_m or "stronghold_defeat_modal_open" not in draw_blk_m.group(1) or "debrief_modal_open" not in draw_blk_m.group(1):
        errors.append("obj_HQTerminal/Draw_64.gml: _modal_blocking must include stronghold_defeat_modal_open and debrief_modal_open")

    if not hk_guard_m or "stronghold_defeat_modal_open" not in hk_guard_m.group(1) or "debrief_modal_open" not in hk_guard_m.group(1):
        errors.append("obj_HQTerminal/Step_0.gml: _hq_modal_blocked must include stronghold_defeat_modal_open and debrief_modal_open")

    esc_blk_m = re.search(r'if\s*\(keyboard_check_pressed\(vk_escape\)\)\s*\{(.*?)\n\}', hq_step, re.DOTALL)
    if not esc_blk_m or "stronghold_defeat_modal_open" not in esc_blk_m.group(1) or "debrief_modal_open" not in esc_blk_m.group(1):
        errors.append("obj_HQTerminal/Step_0.gml: [ESC] handler must cover stronghold_defeat_modal_open and debrief_modal_open")
    print("  [OK] stronghold_defeat_modal_open & debrief_modal_open Draw/Step/ESC guards verified")

    # 12. Wave 2 legacy_vault.json I/O safety & Field Guide glossary completeness
    gm_create = open("objects/obj_GameManager/Create_0.gml", encoding="utf-8").read()
    lv_matches = list(re.finditer(r'file_text_open_\w+\(\s*"legacy_vault\.json"\s*\)', gm_create))
    if len(lv_matches) < 2:
        errors.append("objects/obj_GameManager/Create_0.gml: expected guarded legacy_vault.json read & write calls")
    for m in lv_matches:
        pre = gm_create[max(0, m.start() - 260):m.start()]
        post = gm_create[m.end():min(len(gm_create), m.end() + 260)]
        if "try" not in pre or "!= -1" not in post:
            errors.append(f"objects/obj_GameManager/Create_0.gml: legacy_vault.json open at offset {m.start()} must be wrapped in try and guarded with != -1")
    for fg_tag in ["PASS H", "PASS J", "PASS K", "PASS L", "PASSES M-N"]:
        if fg_tag not in hq_draw:
            errors.append(f"obj_HQTerminal/Draw_64.gml: Field Guide missing Wave 2 glossary entry ({fg_tag})")
    print("  [OK] legacy_vault.json guarded I/O & Wave 2 Field Guide glossary entries verified")

    if errors:
        print("\nRELEASE READINESS FAILED:")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    print("\n>>> STAGE 5 RELEASE READINESS PRE-FLIGHT: 100% PASS <<<")

if __name__ == "__main__":
    main()
