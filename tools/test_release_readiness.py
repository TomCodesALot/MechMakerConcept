#!/usr/bin/env python3
"""Stage 5 Release Readiness & Standalone Export Pre-Flight Validator."""
import glob
import json
import os
import re
import sys

from PIL import Image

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

    esc_blk_m = re.search(r'var\s+_esc_handled\s*=\s*false;\s*if\s*\(keyboard_check_pressed\(vk_escape\)\)\s*\{(.*?)\n\}', hq_step, re.DOTALL)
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

    # 13. Era-0 Vehicle _fire Strip Parity (12 vehicles, 4 distinct 160x160 RGBA frames, origin 9 (80,145), >50 colors)
    _err_13 = len(errors)
    era0_vehicles = [
        "veh_terran_mammoth",
        "veh_terran_skyhammer",
        "veh_terran_sabre",
        "veh_colony_stiletto",
        "veh_colony_gunship",
        "veh_colony_dart",
        "veh_syndicate_technical",
        "veh_syndicate_chopper",
        "veh_syndicate_bomber",
        "veh_zaibatsu_kurogane",
        "veh_zaibatsu_rotor",
        "veh_zaibatsu_drone_jet",
    ]
    for vid in era0_vehicles:
        sname = f"spr_{vid}_fire"
        sdir = os.path.join("sprites", sname)
        yy_path = os.path.join(sdir, f"{sname}.yy")
        if not os.path.exists(yy_path):
            errors.append(f"{sname}: missing sprite metadata {yy_path}")
            continue
        sdata = load_yy(yy_path)
        seq = sdata.get("sequence", {})
        if sdata.get("origin") != 9 or seq.get("xorigin") != 80 or seq.get("yorigin") != 145:
            errors.append(
                f"{sname}: expected origin=9 (80, 145), got origin={sdata.get('origin')} ({seq.get('xorigin')}, {seq.get('yorigin')})"
            )
        frames = [f["name"] for f in sdata.get("frames", [])]
        if len(frames) != 4:
            errors.append(f"{sname}: expected 4 frames, found {len(frames)}")
            continue
        frame_hashes = set()
        opaque_colors = set()
        for idx, fid in enumerate(frames):
            fpng = os.path.join(sdir, f"{fid}.png")
            if not os.path.exists(fpng):
                errors.append(f"{sname}: missing frame {idx} PNG {fpng}")
                continue
            raw_im = Image.open(fpng)
            if raw_im.mode != "RGBA" or raw_im.size != (160, 160):
                errors.append(f"{sname} frame {idx}: expected 160x160 RGBA, got {raw_im.size} {raw_im.mode}")
                continue
            frame_hashes.add(raw_im.tobytes())
            for cnt, rgba in (raw_im.getcolors(maxcolors=256 * 256) or []):
                if rgba[3] > 0:
                    opaque_colors.add(rgba[:3])
        if len(frame_hashes) != 4:
            errors.append(f"{sname}: expected 4 distinct animation frames, found {len(frame_hashes)}")
        if len(opaque_colors) <= 50:
            errors.append(f"{sname}: expected > 50 unique opaque colors (GBA-SRW quality), found {len(opaque_colors)}")
    if len(errors) == _err_13:
        print(f"  [OK] {len(era0_vehicles)} Era-0 vehicle _fire strips verified (4f 160x160 RGBA, origin=9 (80,145), >50 colors)")

    # 14. scr_get_mech_barrel_socket() checks mech_type before id & covers all 12 veh_* types
    _err_14 = len(errors)
    anim_gml = open("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml", encoding="utf-8").read()
    bsock_m = re.search(
        r'function\s+scr_get_mech_barrel_socket\s*\([^)]*\)\s*\{(.*?)\n\}',
        anim_gml,
        re.DOTALL,
    )
    if not bsock_m:
        errors.append("scr_draw_animated_mobile_suit.gml: could not locate scr_get_mech_barrel_socket()")
    else:
        bsock_body = re.sub(r'//.*', '', bsock_m.group(1))
        sid_hdr = bsock_body.split("var _mx_off")[0]
        pos_mt = sid_hdr.find('"mech_type"')
        pos_id = sid_hdr.find('"id"')
        if pos_mt == -1 or (pos_id != -1 and pos_mt > pos_id):
            errors.append("scr_get_mech_barrel_socket(): must resolve 'mech_type' before 'id'")
        veh_branch_patterns = re.findall(r'string_pos\(\s*"([^"]+)"\s*,\s*_sid\s*\)\s*(?:>|!=)\s*0|_sid\s*==\s*"([^"]+)"', bsock_body)
        branch_tokens = [a or b for a, b in veh_branch_patterns]
        for vid in era0_vehicles:
            if not any(tok in vid and len(tok) >= 4 and not vid.startswith(tok + "_") for tok in branch_tokens):
                errors.append(f"scr_get_mech_barrel_socket(): missing barrel socket mapping for {vid}")

        # Parse sequential if/else-if barrel socket branches to verify exact resolution & no shadowing
        bs_rules = []
        bpos = 0
        while True:
            bm = re.search(r'\b(?:else\s+)?if\s*\(', bsock_body[bpos:])
            if not bm:
                break
            c_start = bpos + bm.end()
            depth = 1
            ci = c_start
            while ci < len(bsock_body) and depth > 0:
                if bsock_body[ci] == "(":
                    depth += 1
                elif bsock_body[ci] == ")":
                    depth -= 1
                ci += 1
            cond_str = bsock_body[c_start:ci - 1]
            if "_sid" in cond_str:
                blk_m = re.match(r'\s*\{([^}]*)\}', bsock_body[ci:])
                if blk_m:
                    blk = blk_m.group(1)
                    mx_m = re.search(r'_mx_off\s*=\s*(-?\d+)', blk)
                    my_m = re.search(r'_my_off\s*=\s*(-?\d+)', blk)
                    if mx_m and my_m:
                        bs_rules.append((cond_str, (int(mx_m.group(1)), int(my_m.group(1)))))
            bpos = ci

        def resolve_barrel_socket(sid_str):
            for c_str, coords in bs_rules:
                expr = c_str
                expr = re.sub(r'string_pos\(\s*"([^"]+)"\s*,\s*_sid\s*\)\s*(?:>|!=)\s*0',
                              lambda m: repr(m.group(1) in sid_str), expr)
                expr = re.sub(r'_sid\s*==\s*"([^"]+)"',
                              lambda m: repr(sid_str == m.group(1)), expr)
                expr = expr.replace("&&", " and ").replace("||", " or ").replace("!", " not ")
                if not re.fullmatch(r'[\s()A-Za-z]+', expr):
                    continue
                try:
                    if eval(expr, {"__builtins__": {}}, {}):
                        return coords
                except Exception:
                    continue
            return None

        marauder_coords = resolve_barrel_socket("ms_syndicate_marauder_02")
        if marauder_coords != (43, -93):
            errors.append(
                f"scr_get_mech_barrel_socket('ms_syndicate_marauder_02'): expected (43, -93) (not shadowed by hyena), got {marauder_coords}"
            )
        for req_sid in [
            "custom_biped", "custom_hover", "custom_aero",
            "vanguard_heavy", "ghost_sniper", "pmc_01", "pmc_04",
            "ms_syndicate_scrapper_01", "ms_colony_sylph_01",
        ]:
            if resolve_barrel_socket(req_sid) is None:
                errors.append(f"scr_get_mech_barrel_socket('{req_sid}'): falls through to default without an explicit socket branch")
    if len(errors) == _err_14:
        print("  [OK] scr_get_mech_barrel_socket() mech_type-first, 12 veh_*, marauder (43,-93) & custom/DB mappings verified")

    # 15. All 28 Top-Down Unit Tokens (spr_tok_*) exist as 48x48 RGBA with origin=9 (24,24)
    _err_15 = len(errors)
    expected_tokens = [
        "spr_tok_aether", "spr_tok_ballista", "spr_tok_bloodhound", "spr_tok_cassian",
        "spr_tok_centurion", "spr_tok_chronos", "spr_tok_gorgon", "spr_tok_hyena",
        "spr_tok_iron_reaver", "spr_tok_ironclad", "spr_tok_kage", "spr_tok_kamaitachi",
        "spr_tok_kepler", "spr_tok_marauder", "spr_tok_martian_seeker", "spr_tok_muramasa",
        "spr_tok_oberon", "spr_tok_pmc_aegis_visor", "spr_tok_pmc_colossus_forge",
        "spr_tok_pmc_stratos_vector", "spr_tok_ronin", "spr_tok_siegebreaker",
        "spr_tok_takahashi", "spr_tok_tessen", "spr_tok_titan_proto", "spr_tok_trenchcoat",
        "spr_tok_vandal", "spr_tok_zephyr",
    ]
    for tname in expected_tokens:
        tdir = os.path.join("sprites", tname)
        tyy = os.path.join(tdir, f"{tname}.yy")
        if not os.path.exists(tyy):
            errors.append(f"{tname}: missing sprite metadata {tyy}")
            continue
        tdata = load_yy(tyy)
        tseq = tdata.get("sequence", {})
        if tdata.get("origin") != 9 or tseq.get("xorigin") != 24 or tseq.get("yorigin") != 24:
            errors.append(
                f"{tname}: expected origin=9 (24, 24), got origin={tdata.get('origin')} ({tseq.get('xorigin')}, {tseq.get('yorigin')})"
            )
        tframes = [f["name"] for f in tdata.get("frames", [])]
        if len(tframes) != 1:
            errors.append(f"{tname}: expected 1 frame, found {len(tframes)}")
            continue
        tpng = os.path.join(tdir, f"{tframes[0]}.png")
        if not os.path.exists(tpng):
            errors.append(f"{tname}: missing frame PNG {tpng}")
            continue
        tim = Image.open(tpng)
        if tim.mode != "RGBA" or tim.size != (48, 48):
            errors.append(f"{tname}: expected 48x48 RGBA, got {tim.size} {tim.mode}")
    if len(errors) == _err_15:
        print(f"  [OK] {len(expected_tokens)} spr_tok_* tokens verified (48x48 RGBA, origin=9 (24,24))")

    # 16. obj_BattleManager get_unit_token_sprite canonical DB ID resolution & precedence
    _err_16 = len(errors)
    bm_create = open("objects/obj_BattleManager/Create_0.gml", encoding="utf-8").read()
    tok_fn_m = re.search(r'get_unit_token_sprite\s*=\s*function\(_u\)\s*\{(.*?)\n\};', bm_create, re.DOTALL)
    if not tok_fn_m:
        errors.append("objects/obj_BattleManager/Create_0.gml: could not locate get_unit_token_sprite")
    else:
        tok_body = re.sub(r'//.*', '', tok_fn_m.group(1))
        # Parse sequential if (...) return <spr>; statements via balanced parenthesis scanning
        tok_rules = []
        pos = 0
        while True:
            im_m = re.search(r'\b(?:else\s+)?if\s*\(', tok_body[pos:])
            if not im_m:
                break
            c_start = pos + im_m.end()
            depth = 1
            ci = c_start
            while ci < len(tok_body) and depth > 0:
                if tok_body[ci] == "(":
                    depth += 1
                elif tok_body[ci] == ")":
                    depth -= 1
                ci += 1
            cond_str = tok_body[c_start:ci - 1]
            ret_m = re.match(r'\s*\{?\s*return\s+([A-Za-z0-9_]+)\s*;', tok_body[ci:])
            if ret_m:
                tok_rules.append((cond_str, ret_m.group(1)))
            pos = ci

        def eval_tok_cond(cond_str, unit_type, lin=-1):
            expr = cond_str
            expr = re.sub(r'string_copy\(\s*_type\s*,\s*1\s*,\s*4\s*\)\s*==\s*"([^"]+)"',
                          lambda m: repr(unit_type[:4] == m.group(1)), expr)
            expr = re.sub(r'string_pos\(\s*"([^"]+)"\s*,\s*_type\s*\)\s*(?:>|!=)\s*0',
                          lambda m: repr(m.group(1) in unit_type), expr)
            expr = re.sub(r'_type\s*==\s*"([^"]+)"',
                          lambda m: repr(unit_type == m.group(1)), expr)
            expr = re.sub(r'_lin\s*==\s*(-?\d+)',
                          lambda m: repr(lin == int(m.group(1))), expr)
            expr = expr.replace("&&", " and ").replace("||", " or ").replace("!", " not ")
            if not re.fullmatch(r'[\s()A-Za-z]+', expr):
                return False
            try:
                return bool(eval(expr, {"__builtins__": {}}, {}))
            except Exception:
                return False

        def resolve_token(unit_type):
            for c_str, ret_spr in tok_rules:
                if eval_tok_cond(c_str, unit_type, -1):
                    return ret_spr
            return "get_unit_sprite"

        expected_tok_cases = [
            ("ms_terran_centurion_02", "spr_tok_centurion"),
            ("ms_colony_aether_01", "spr_tok_aether"),
            ("ms_syndicate_scrapper_01", "spr_tok_vandal"),
            ("scrapper_brawler", "spr_tok_ballista"),
            ("ms_zaibatsu_muramasa_03", "spr_tok_muramasa"),
            ("ms_martian_seeker_01", "spr_tok_martian_seeker"),
            ("custom_biped", "spr_tok_pmc_aegis_visor"),
            ("custom_tread", "spr_tok_ballista"),
            ("ms_colony_sylph_01", "spr_tok_zephyr"),
            ("hyena", "spr_tok_hyena"),
            ("vanguard_heavy", "spr_tok_pmc_aegis_visor"),
            ("bp_player_vanguard_heavy", "spr_tok_pmc_aegis_visor"),
            ("ghost_sniper", "spr_tok_kepler"),
            ("bp_player_ghost_sniper", "spr_tok_kepler"),
            ("pmc_04", "spr_tok_muramasa"),
        ]
        for uid, expected_spr in expected_tok_cases:
            got_spr = resolve_token(uid)
            if got_spr != expected_spr:
                errors.append(f"get_unit_token_sprite('{uid}'): expected {expected_spr}, resolved {got_spr}")

        # Verify scrapper_01 / scrapper_brawler precedence before hyena / scrapper
        idx_s01 = next((i for i, (c, _) in enumerate(tok_rules) if "scrapper_01" in c), -1)
        idx_sb = next((i for i, (c, _) in enumerate(tok_rules) if "scrapper_brawler" in c), -1)
        idx_hy = next((i for i, (c, _) in enumerate(tok_rules) if '"hyena"' in c or '"scrapper"' in c), -1)
        if idx_s01 == -1 or idx_sb == -1 or idx_hy == -1 or not (idx_s01 < idx_hy and idx_sb < idx_hy):
            errors.append(
                f"get_unit_token_sprite(): scrapper_01 ({idx_s01}) and scrapper_brawler ({idx_sb}) must precede hyena/scrapper ({idx_hy})"
            )
    if len(errors) == _err_16:
        print("  [OK] get_unit_token_sprite canonical DB ID resolution & precedence verified")

    # 17. Characters Roster parity (207 figures) & Stage 2B portrait assignments
    _err_17 = len(errors)
    stage2b_portraits = {
        "pilot_colony_elysium_zero": "spr_portrait_elysium",
        "char_syndicate_torval": "spr_portrait_torval",
        "char_zaibatsu_shiro_kuroda": "spr_portrait_kuroda",
    }
    for rpath in ["datafiles/characters_roster.json", "characters_roster.json"]:
        if not os.path.exists(rpath):
            errors.append(f"Missing roster file: {rpath}")
            continue
        rdata = json.load(open(rpath, encoding="utf-8"))
        chars = rdata.get("characters", [])
        if rdata.get("total_figures") != 207 or len(chars) != 207:
            errors.append(f"{rpath}: expected total_figures=207 and 207 entries, got total_figures={rdata.get('total_figures')} len={len(chars)}")
        cmap = {c.get("id"): c.get("portrait_asset") for c in chars}
        for cid, expected_port in stage2b_portraits.items():
            if cmap.get(cid) != expected_port:
                errors.append(f"{rpath}: {cid} expected portrait '{expected_port}', got '{cmap.get(cid)}'")
    if len(errors) == _err_17:
        print("  [OK] characters_roster.json (root & datafiles) 207-figure parity & Stage 2B portraits verified")

    # 18. Zero non-Latin1 (ord > 255) characters in obj_BattleManager Step_0, Draw_0, and Draw_64 code/string literals
    _err_18 = len(errors)

    def strip_gml_line_comment(line):
        in_str = False
        i = 0
        while i < len(line):
            ch = line[i]
            if ch == "\\" and in_str:
                i += 2
                continue
            if ch == '"':
                in_str = not in_str
            elif not in_str and ch == "/" and i + 1 < len(line) and line[i + 1] == "/":
                return line[:i]
            i += 1
        return line

    for bm_path in [
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
    ]:
        with open(bm_path, encoding="utf-8") as bf:
            for lno, raw_ln in enumerate(bf, 1):
                code_part = strip_gml_line_comment(raw_ln)
                non_latin1 = [f"U+{ord(ch):04X}" for ch in code_part if ord(ch) > 255]
                if non_latin1:
                    errors.append(f"{bm_path}:{lno}: non-Latin1 glyph(s) {non_latin1} in code/string literal")

    # W3-A: Zero non-Latin1 (ord > 255) characters across the 8 cleaned files
    # Strictly excludes objects/obj_BattleManager/Create_0.gml to preserve test_milestone_53_dramatis_personae_and_bible.py
    w3a_cleaned_files = [
        "objects/obj_GameManager/Create_0.gml",
        "scripts/scr_nemesis_system/scr_nemesis_system.gml",
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "scripts/scr_vn_engine/scr_vn_engine.gml",
        "scripts/scr_territory_war_system/scr_territory_war_system.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_BlueprintManager/Create_0.gml",
        "scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml",
    ]
    for w3_path in w3a_cleaned_files:
        with open(w3_path, encoding="utf-8") as wf:
            for lno, raw_ln in enumerate(wf, 1):
                non_latin1 = [f"U+{ord(ch):04X}" for ch in raw_ln if ord(ch) > 255]
                if non_latin1:
                    errors.append(f"{w3_path}:{lno}: non-Latin1 glyph(s) {non_latin1} found (W3-A cleanup incomplete)")
    if len(errors) == _err_18:
        print("  [OK] obj_BattleManager/{Step_0,Draw_0,Draw_64}.gml + 8 W3-A cleaned files zero non-Latin1 glyphs verified")

    # 19. W3-A Persistent settings.json (9 keys, try/catch + != -1 guards, boot load & UI/hotkey saves)
    _err_19 = len(errors)
    save_sys_src = open("scripts/scr_save_system/scr_save_system.gml", encoding="utf-8").read()
    for fn_sym in ["scr_get_default_settings", "scr_load_settings", "scr_save_settings", "scr_apply_settings"]:
        if fn_sym not in save_sys_src:
            errors.append(f"scripts/scr_save_system/scr_save_system.gml: missing {fn_sym}()")
    if '"settings.json"' not in save_sys_src:
        errors.append('scripts/scr_save_system/scr_save_system.gml: missing "settings.json" persistence target')
    req_setting_keys = [
        "master_volume", "bgm_volume", "sfx_volume",
        "master_muted", "bgm_muted", "sfx_muted",
        "fullscreen", "combat_speed", "duels_enabled",
    ]
    for skey in req_setting_keys:
        if skey not in save_sys_src:
            errors.append(f"scripts/scr_save_system/scr_save_system.gml: settings schema missing key '{skey}'")
    st_matches = list(re.finditer(r'file_text_open_\w+\(\s*"settings\.json"\s*\)', save_sys_src))
    if not st_matches:
        # Also support variable path inside scr_load_settings / scr_save_settings
        for sfn in ("scr_load_settings", "scr_save_settings"):
            sf_m = re.search(rf'function\s+{sfn}\s*\([^)]*\)\s*\{{(.*?)\n\}}', save_sys_src, re.DOTALL)
            if not sf_m:
                errors.append(f"scripts/scr_save_system/scr_save_system.gml: could not inspect {sfn}() body")
            else:
                sf_blk = sf_m.group(1)
                if "try" not in sf_blk or "file_text_open_" not in sf_blk or "!= -1" not in sf_blk:
                    errors.append(f"scripts/scr_save_system/scr_save_system.gml: {sfn}() must wrap file_text_open_* in try and guard with != -1")
    else:
        for m in st_matches:
            pre = save_sys_src[max(0, m.start() - 300):m.start()]
            post = save_sys_src[m.end():min(len(save_sys_src), m.end() + 260)]
            if "try" not in pre or "!= -1" not in post:
                errors.append(f"scripts/scr_save_system/scr_save_system.gml: settings.json open at offset {m.start()} must be wrapped in try and guarded with != -1")

    if "scr_load_settings" not in aud_create or "scr_save_settings" not in aud_create:
        errors.append("objects/obj_AudioManager/Create_0.gml: load_audio_prefs/save_audio_prefs must delegate to scr_load_settings/scr_save_settings")
    if "scr_load_settings" not in gm_create or "scr_apply_settings" not in gm_create:
        errors.append("objects/obj_GameManager/Create_0.gml: must load & apply settings.json on boot")
    if "scr_load_settings" not in bm_create or "scr_apply_settings" not in bm_create:
        errors.append("objects/obj_BattleManager/Create_0.gml: must load & apply settings.json after field init")
    if re.search(r'^\s*cinematic_combat_enabled\s*=\s*true\s*;', bm_create, re.MULTILINE):
        errors.append("objects/obj_BattleManager/Create_0.gml: hardcoded 'cinematic_combat_enabled = true;' must be replaced with global.game_settings.duels_enabled")
    if "cinematic_speed_accum" not in bm_create:
        errors.append("objects/obj_BattleManager/Create_0.gml: missing integer sub-step accumulator 'cinematic_speed_accum' for combat_speed")

    bm_step = open("objects/obj_BattleManager/Step_0.gml", encoding="utf-8").read()
    bm_draw64 = open("objects/obj_BattleManager/Draw_64.gml", encoding="utf-8").read()
    if "scr_save_settings" not in hq_step or "scr_save_settings" not in bm_step:
        errors.append("obj_HQTerminal/Step_0.gml & obj_BattleManager/Step_0.gml: fullscreen/duel hotkeys must persist via scr_save_settings")
    if "scr_save_settings" not in hq_draw or "scr_save_settings" not in bm_draw64:
        errors.append("obj_HQTerminal/Draw_64.gml & obj_BattleManager/Draw_64.gml: Settings modal / UI toggles must persist via scr_save_settings")
    if len(errors) == _err_19:
        print("  [OK] W3-A persistent settings.json (9 keys, guards, boot load, UI/hotkey sync, combat_speed accumulator) verified")

    # 20. Milestone 2 Live-Playtest & Blind-Tester Defect Regressions (D1..D5, D11, D12 + BattleManager pure ASCII)
    _err_20 = len(errors)
    if "c_cyan" in save_sys_src:
        errors.append("scripts/scr_save_system/scr_save_system.gml: undefined GML constant 'c_cyan' must not be used (use c_aqua)")
    for era_key in ["first_mobile_suit_deployed", "reverse_engineering_unlocked", "reverse_engineering_progress"]:
        if era_key not in save_sys_src:
            errors.append(f"scripts/scr_save_system/scr_save_system.gml: missing save/load key '{era_key}'")

    if hq_step.count("flagship_subtab") < 2 or "% 3" not in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: Tab 4 flagship_subtab Q/E cycling must use modulo 3")
    if re.search(r'flagship_subtab\s*=\s*\([^)]*%\s*2\b', hq_step):
        errors.append("objects/obj_HQTerminal/Step_0.gml: Tab 4 flagship_subtab still uses stale '% 2' modulo")
    if "show_commander_modal" in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: legacy show_commander_modal must stay removed (A-125)")
    if "!title_screen_active && intro_active" not in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: [O] shortcut on cold-boot Title Screen must not be blocked by intro_active")

    hq_create = open("objects/obj_HQTerminal/Create_0.gml", encoding="utf-8").read()
    if "launch_crisis_boss_sortie" not in hq_create or "active_crisis_boss_sortie" not in hq_create:
        errors.append("objects/obj_HQTerminal/Create_0.gml: launch_crisis_boss_sortie() must set both launch_crisis_boss_sortie and active_crisis_boss_sortie")
    if "active_crisis_boss_sortie" not in bm_create or "launch_crisis_boss_sortie" not in bm_create:
        errors.append("objects/obj_BattleManager/Create_0.gml: must honor and reset both active_crisis_boss_sortie and launch_crisis_boss_sortie")

    if '(_afid == "faction_f")' not in hq_draw or "spr_portrait_node0" not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: Audience Room must route faction_f separately with spr_portrait_node0")
    if 'else if (_afid == "faction_f") _aud_ace_id = "char_martian_node0"' not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: Audience Room must bind char_martian_node0 to faction_f (not faction_e)")

    nem_create = open("objects/obj_NemesisManager/Create_0.gml", encoding="utf-8").read()
    if 'variable_struct_exists(active_nemeses[i], "pilot_id")' not in nem_create:
        errors.append("objects/obj_NemesisManager/Create_0.gml: is_nemesis_active() must guard active_nemeses[i] with variable_struct_exists(..., \"pilot_id\")")

    gm_create = open("objects/obj_GameManager/Create_0.gml", encoding="utf-8").read()
    if "active_combat_context = undefined;" not in gm_create:
        errors.append("objects/obj_GameManager/Create_0.gml: must initialize active_combat_context = undefined;")
    if "obj_GameManager.active_combat_context = undefined;" not in save_sys_src:
        errors.append("scripts/scr_save_system/scr_save_system.gml: must reset obj_GameManager.active_combat_context = undefined; on load")
    bm_c_lines = bm_create.splitlines()
    for l_idx, b_ln in enumerate(bm_c_lines):
        if "obj_GameManager.active_combat_context" in b_ln:
            ctx_window = "\n".join(bm_c_lines[max(0, l_idx - 4):l_idx + 1])
            if 'variable_instance_exists(obj_GameManager, "active_combat_context")' not in ctx_window:
                errors.append(f"objects/obj_BattleManager/Create_0.gml:{l_idx+1}: unguarded obj_GameManager.active_combat_context read")

    for bm_path_all in [
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
    ]:
        with open(bm_path_all, encoding="utf-8") as bfa:
            for lno, raw_ln in enumerate(bfa, 1):
                non_latin1 = [f"U+{ord(ch):04X}" for ch in raw_ln if ord(ch) > 255]
                if non_latin1:
                    errors.append(f"{bm_path_all}:{lno}: non-Latin1 glyph(s) {non_latin1} found in obj_BattleManager")

    if len(errors) == _err_20:
        print("  [OK] Milestone 2 defect regressions (c_cyan, Era save sync, Tab 4 %3, [O] Title, Mars/Sidereal Audience, Apex Boss flags, Nemesis guard, BattleManager pure ASCII) verified")

    # 21. docs/64 Unified Campaign Victory, 3-Tier Horizon, Visible War-Map Feedback & Flagship Siege Pre-Flight
    _err_21 = len(errors)
    tw_src = open("scripts/scr_territory_war_system/scr_territory_war_system.gml", encoding="utf-8").read()
    aud_src = open("scripts/scr_audio_manager/scr_audio_manager.gml", encoding="utf-8").read()
    fm_create = open("objects/obj_FactionManager/Create_0.gml", encoding="utf-8").read()
    bm_draw0 = open("objects/obj_BattleManager/Draw_0.gml", encoding="utf-8").read()

    # Unified Campaign Victory & Endless Ops bridge
    for sym in ["path: _won_path", "victory_path: _won_path", "obj_HQTerminal.showing_victory_modal = true", "get_campaign_phase_status = function()", "resolve_flagship_siege_outcome = function(", "flagship_captured_game_over = false;"]:
        if sym not in gm_create:
            errors.append(f"objects/obj_GameManager/Create_0.gml: missing docs/64 symbol '{sym}'")

    if "|| showing_victory_modal" not in hq_step or "|| showing_retire_modal" not in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: showing_victory_modal / showing_retire_modal must be in high-priority modal guards")
    if "|| _siege_modal_open" not in hq_step or "|| _game_over_open" not in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: _siege_modal_open / _game_over_open must be in modal guards")
    if "|| _siege_modal_open" not in hq_draw or "|| _game_over_open" not in hq_draw or "|| showing_victory_modal" not in hq_draw or "|| showing_retire_modal" not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: _modal_blocking missing siege/gameover/victory/retire modal guards")
    if "MODULE 2: SRW CAMPAIGN HALL OF FAME" in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: duplicate MODULE 2: SRW CAMPAIGN HALL OF FAME modal must stay removed (unified into showing_victory_modal)")
    if "UNIFIED GRAND CAMPAIGN VICTORY ROUTING" not in hq_draw or "TOP SURVIVING SQUADRON ACES:" not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: unified showing_victory_modal / UNIFIED GRAND CAMPAIGN VICTORY ROUTING missing")
    if "war_ledger_view" not in hq_create or "[CAMPAIGN HORIZON]" not in hq_draw:
        errors.append("objects/obj_HQTerminal: missing war_ledger_view / [CAMPAIGN HORIZON] 3-Tier Horizon UI")

    # Visible War-Map Feedback
    if "mass_production_contracts" not in tw_src or "deployable_mechs" not in tw_src:
        errors.append("scripts/scr_territory_war_system/scr_territory_war_system.gml: scr_territory_get_garrison_spec() missing MP/Vanguard War-Map feedback")

    # Flagship Siege readiness (Map 24, 20T lockout, save defaults, BGM hook)
    if "offensive_broken_turns" not in fm_create:
        errors.append("objects/obj_FactionManager/Create_0.gml: missing offensive_broken_turns 20-turn lockout state")
    if "flagship_captured_game_over" not in save_sys_src:
        errors.append("scripts/scr_save_system/scr_save_system.gml: missing flagship_captured_game_over persistence")
    if 'case "flagship_siege":' not in aud_src:
        errors.append("scripts/scr_audio_manager/scr_audio_manager.gml: missing flagship_siege BGM route")
    if "USN-X HEPHAESTUS // EXTERIOR HULL" not in bm_create or "current_map_id == 24" not in bm_draw0:
        errors.append("objects/obj_BattleManager: missing Map 24 USN-X HEPHAESTUS // EXTERIOR HULL setup")
    if "check_combat_resolution()" not in bm_step or "process_flagship_siege_turn_step()" not in bm_step:
        errors.append("objects/obj_BattleManager/Step_0.gml: missing check_combat_resolution() / process_flagship_siege_turn_step() wiring")
    if "resolve_flagship_siege_outcome" not in bm_draw64:
        errors.append("objects/obj_BattleManager/Draw_64.gml: missing AAR resolve_flagship_siege_outcome() call")

    # Gate 1 regression guard: forbid struct accessor [$ ...] directly on obj_<Asset> instances
    import glob as _glob
    for gml_p in sorted(_glob.glob("objects/**/*.gml", recursive=True) + _glob.glob("scripts/**/*.gml", recursive=True)):
        with open(gml_p, encoding="utf-8") as gf:
            for lno, raw_ln in enumerate(gf, 1):
                code_part = strip_gml_line_comment(raw_ln)
                if re.search(r'\bobj_[A-Za-z0-9_]+\[\$', code_part):
                    errors.append(f"{gml_p}:{lno}: illegal struct accessor '[$' directly on object asset/instance (use variable_instance_exists)")

    if len(errors) == _err_21:
        print("  [OK] docs/64 Flagship Siege, Unified Campaign Victory, 3-Tier Horizon, War-Map Feedback & obj_[$] guard verified")

    # 22. Post-5a89060 Live Proton Defect Hardening Regressions (M2)
    _err_22 = len(errors)
    import py_compile as _py_compile
    bp_create = open("objects/obj_BlueprintManager/Create_0.gml", encoding="utf-8").read()

    # 22a. Twin spr_ms_siegebreaker_fire idle sprite bug fixed -> spr_ms_siegebreaker_anchor
    sb_match = re.search(r'id:\s*"ms_terran_siegebreaker_01"[^\n]*', bm_create)
    if not sb_match or "spr_ms_siegebreaker_anchor" not in sb_match.group(0) or "spr_ms_siegebreaker_fire" in sb_match.group(0):
        errors.append("objects/obj_BattleManager/Create_0.gml: ms_terran_siegebreaker_01 catalog entry must use spr_ms_siegebreaker_anchor (not _fire)")
    if "spr_ms_siegebreaker_fire" in bp_create:
        errors.append("objects/obj_BlueprintManager/Create_0.gml: idle/associated sprite assignment must not reference spr_ms_siegebreaker_fire")
    if bp_create.count("spr_ms_siegebreaker_anchor") < 2:
        errors.append("objects/obj_BlueprintManager/Create_0.gml: expected spr_ms_siegebreaker_anchor in both timeline & canonical blueprint loops")

    # 22b. campaign_victory_data save/load + legacy fallback + guarded showing_victory_modal
    save_fn_pos = save_sys_src.find("function scr_save_game(")
    load_fn_pos = save_sys_src.find("function scr_load_game(")
    save_body = save_sys_src[save_fn_pos:load_fn_pos]
    load_body = save_sys_src[load_fn_pos:]
    if "campaign_victory_data:" not in save_body:
        errors.append("scripts/scr_save_system/scr_save_system.gml: scr_save_game() must serialize campaign_victory_data")
    if "campaign_victory_data" not in load_body or "is_struct(obj_GameManager.campaign_victory_data)" not in load_body:
        errors.append("scripts/scr_save_system/scr_save_system.gml: scr_load_game() must restore campaign_victory_data with non-undefined fallback")
    if "obj_HQTerminal.showing_victory_modal = (obj_GameManager.pending_victory_modal && obj_GameManager.campaign_won && is_struct(obj_GameManager.campaign_victory_data))" not in load_body:
        errors.append("scripts/scr_save_system/scr_save_system.gml: showing_victory_modal must require campaign_won && is_struct(campaign_victory_data)")

    # 22c. _make_siege_unit explicit _fac_id parameter (no outer var _fac_norm closure)
    if "faction_id: _fac_norm" in bm_create or "_fac_id" not in bm_create:
        errors.append("objects/obj_BattleManager/Create_0.gml: _make_siege_unit must accept _fac_id explicitly instead of capturing outer var _fac_norm")

    # 22d. has_seen_ep01 & has_seen_cabin_intro init, save/load persistence, and post-battle VN suppression
    for req in ["has_seen_ep01 = false;", "has_seen_cabin_intro = false;"]:
        if req not in gm_create:
            errors.append(f"objects/obj_GameManager/Create_0.gml: missing '{req}'")
    for req in ["has_seen_ep01:", "has_seen_cabin_intro:"]:
        if req not in save_body:
            errors.append(f"scripts/scr_save_system/scr_save_system.gml: scr_save_game() missing '{req}'")
    for req in ['variable_struct_exists(_gs, "has_seen_ep01")', 'variable_struct_exists(_gs, "has_seen_cabin_intro")']:
        if req not in load_body:
            errors.append(f"scripts/scr_save_system/scr_save_system.gml: scr_load_game() missing '{req}'")
    if "_has_post_battle_modal" not in hq_create or "!obj_GameManager.has_seen_ep01" not in hq_create:
        errors.append("objects/obj_HQTerminal/Create_0.gml: must guard ep_01_inauguration/ep_00 with !_has_post_battle_modal and !obj_GameManager.has_seen_ep01")
    if "_deb_blk" not in hq_step or "_gm_blk" not in hq_step:
        errors.append("objects/obj_HQTerminal/Step_0.gml: VN auto-triggers must guard against debrief/victory/siege/gameover modals (_deb_blk && _gm_blk)")
    else:
        gm_blk_m = re.search(r'var\s+_gm_blk\s*=\s*[^\n;]+;', hq_step)
        if not gm_blk_m or "last_battle_report" not in gm_blk_m.group(0) or "pending_victory_modal" not in gm_blk_m.group(0):
            errors.append("objects/obj_HQTerminal/Step_0.gml: _gm_blk must include both last_battle_report and pending_victory_modal to prevent frame-0 VN/Debrief overlap")

    # 22e. Live Proton Flagship Siege & Horizon harness exists and compiles cleanly
    proton_harness = os.path.join("tools", "qa_live_proton_flagship_siege_and_horizon.py")
    if not os.path.exists(proton_harness):
        errors.append(f"Missing live Proton harness: {proton_harness}")
    else:
        try:
            _py_compile.compile(proton_harness, doraise=True)
        except Exception as _pce:
            errors.append(f"{proton_harness}: py_compile failed: {_pce}")

    if len(errors) == _err_22:
        print("  [OK] Post-5a89060 M2 regressions (siegebreaker_anchor, campaign_victory_data, _fac_id, has_seen_ep01/cabin, Proton harness) verified")

    # 23. RC2 Clean Crucible Regressions (A-003, A-012, A-022, A-023, A-025..A-028)
    _err_23 = len(errors)

    # A-003: scr_save_get_slot_meta & HQ slot metadata display
    if "function scr_save_get_slot_meta(" not in save_sys_src:
        errors.append("scripts/scr_save_system/scr_save_system.gml: missing scr_save_get_slot_meta()")
    if "scr_save_get_slot_meta(" not in hq_create or "save_slot_cache" not in hq_draw:
        errors.append("objects/obj_HQTerminal: missing save_slot_cache / scr_save_get_slot_meta() slot card metadata")

    # A-012: narrative_events.json mirror parity, pure ASCII & galactic_intel_wire schema
    ne_df_bytes = open("datafiles/narrative_events.json", "rb").read()
    ne_rt_bytes = open("narrative_events.json", "rb").read()
    if ne_df_bytes != ne_rt_bytes:
        errors.append("datafiles/narrative_events.json and narrative_events.json are NOT byte-identical")
    ne_df_txt = ne_df_bytes.decode("utf-8", errors="strict")
    if any(ord(ch) > 127 for ch in ne_df_txt):
        errors.append("datafiles/narrative_events.json contains non-ASCII characters")
    ne_json = json.loads(ne_df_txt)
    wire = ne_json.get("galactic_intel_wire", []) if isinstance(ne_json, dict) else []
    if len(wire) < 4:
        errors.append(f"datafiles/narrative_events.json: expected >= 4 galactic_intel_wire entries, got {len(wire)}")
    for item in wire:
        for rk in ("id", "topic", "faction_scope", "headline"):
            if rk not in item:
                errors.append(f"datafiles/narrative_events.json: galactic_intel_wire entry missing '{rk}'")
        if len(item.get("headline", "")) > 120:
            errors.append(f"datafiles/narrative_events.json: galactic_intel_wire '{item.get('id')}' headline exceeds 120 chars")

    # A-022: rm_init guarded boot_log.txt I/O & AudioManager cold-boot mute invariant
    rm_init_code = open("rooms/rm_init/RoomCreationCode.gml", encoding="utf-8").read()
    if "boot_log.txt" in rm_init_code:
        for m in re.finditer(r'file_text_open_\w+\(\s*"boot_log\.txt"\s*\)', rm_init_code):
            pre = rm_init_code[max(0, m.start() - 120):m.start()]
            post = rm_init_code[m.end():min(len(rm_init_code), m.end() + 220)]
            if "try" not in pre or "!= -1" not in post:
                errors.append(f"rooms/rm_init/RoomCreationCode.gml: boot_log.txt open at {m.start()} must be wrapped in try and != -1")
    if "master_muted = true;" not in aud_create:
        errors.append("objects/obj_AudioManager/Create_0.gml: cold-boot master_muted = true invariant violated")

    # A-023: show_boot_continue_modal dead gate removed from _vn_click & >= 0.72 scale floor
    if "show_boot_continue_modal = false;" not in hq_create:
        errors.append("objects/obj_HQTerminal/Create_0.gml: show_boot_continue_modal = false; must remain initialized")
    vn_click_m = re.search(r'var\s+_vn_click\s*=[^\n;]+;', hq_draw)
    if not vn_click_m or "show_boot_continue_modal" in vn_click_m.group(0):
        errors.append("objects/obj_HQTerminal/Draw_64.gml: _vn_click must not retain dead '|| show_boot_continue_modal' gate")
    if "clamp((_pb_w - 16) / max(1, string_width(_sg_txt)), 0.72" not in bm_draw64:
        errors.append("objects/obj_BattleManager/Draw_64.gml: Map 24 HUD telemetry must enforce >= 0.72 scale floor")

    # A-025..A-028: SIGINT current_turn, territory_database struct iteration, crisis gates, 1450 armor title, Kepler 22000
    ef_m = re.search(r'evaluate_flagship_turn\s*=\s*function\(\)\s*\{(.*?)\n\};', gm_create, re.DOTALL)
    if not ef_m or "turn_count" in ef_m.group(1) or "current_turn % _siphon_freq" not in ef_m.group(1):
        errors.append("objects/obj_GameManager/Create_0.gml: evaluate_flagship_turn() must use current_turn (never turn_count)")
    cfs_m = re.search(r'count_faction_sectors\s*=\s*function\(_fid\)\s*\{(.*?)\n\};', gm_create, re.DOTALL)
    if not cfs_m or "variable_struct_get_names(_db)" not in cfs_m.group(1) or "array_length(_db)" in cfs_m.group(1):
        errors.append("objects/obj_GameManager/Create_0.gml: count_faction_sectors() must iterate territory_database via variable_struct_get_names")
    cafc_m = re.search(r'check_and_advance_faction_crises\s*=\s*function\(\)\s*\{(.*?)\n\};', gm_create, re.DOTALL)
    if not cafc_m or "current_turn >= 14" in cafc_m.group(1) or "current_turn >= 16" in cafc_m.group(1):
        errors.append("objects/obj_GameManager/Create_0.gml: check_and_advance_faction_crises() must not unconditionally trigger on current_turn >= 14 / >= 16")
    if "Armor >= 1450" not in gm_create or "Armor >= 1400" in gm_create:
        errors.append("objects/obj_GameManager/Create_0.gml: t_terran_armor title must match Codex threshold 'Armor >= 1450'")
    if "daily_credits: 22000" not in tw_src:
        errors.append("scripts/scr_territory_war_system/scr_territory_war_system.gml: space_kepler_haven.daily_credits must be 22000 (A-028)")

    if len(errors) == _err_23:
        print("  [OK] RC2 regressions (A-003 slot meta, A-012 intel wire, A-022 boot/audio, A-023 victory/scale, A-025..A-028) verified")

    # 24. A-034 Part 2 & Crucible / 5-Stage Calibration / Stock Exchange UX Polish
    _err_24 = len(errors)
    ms_db_src = open("scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml", encoding="utf-8").read()

    # Pure ASCII check on modified GML modules
    for ascii_gml in [
        "objects/obj_BattleManager/Create_0.gml",
        "scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_GameManager/Create_0.gml",
    ]:
        with open(ascii_gml, encoding="utf-8") as af:
            for lno, raw_ln in enumerate(af, 1):
                bad_ch = [f"U+{ord(ch):04X}" for ch in raw_ln if ord(ch) > 127]
                if bad_ch:
                    errors.append(f"{ascii_gml}:{lno}: non-ASCII glyph(s) {bad_ch} detected")

    # Crucible polish: quench_flash_grade, hoisted target window before _win_x, Forge Lv pips, snd_ui_stamp guard
    for tok in ["quench_flash_grade", "quench_flash_col"]:
        if tok not in hq_create:
            errors.append(f"objects/obj_HQTerminal/Create_0.gml: missing Crucible flash state '{tok}'")
    if "audio_exists(snd_ui_stamp)" not in hq_create:
        errors.append("objects/obj_HQTerminal/Create_0.gml: snd_ui_stamp must be guarded with audio_exists(snd_ui_stamp)")
    pos_tgt_hoist = hq_draw.find("var _tgt_t_min = 1500;")
    pos_win_x = hq_draw.find("var _win_x = _c_x + 24;")
    if pos_tgt_hoist == -1 or pos_win_x == -1 or pos_tgt_hoist > pos_win_x:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: Crucible _tgt_t_min target window must be hoisted above _win_x")
    if "_ember_pulse" not in hq_draw or "quench_flash_grade" not in hq_draw or "for (var _fpi = 0; _fpi < 5; _fpi++)" not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: Crucible ember pulse, quench_flash_grade badge, or 5-pip Forge Tier indicator missing")

    # 5-Stage Calibration polish: feedback helper, Step_0 decrement before build_mg_stage < 5, Draw_64 overlay, audio_exists guards
    for tok in ["build_mg_fb_timer", "build_mg_pop_scale", "build_mg_trigger_feedback"]:
        if tok not in hq_create:
            errors.append(f"objects/obj_HQTerminal/Create_0.gml: missing 5-Stage Calibration feedback symbol '{tok}'")
    was_m = re.search(r'weld_advance_stage\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};', hq_create, re.DOTALL)
    if not was_m or "build_mg_fb_timer = 0" in was_m.group(1) or "build_mg_pop_scale = 0" in was_m.group(1):
        errors.append("objects/obj_HQTerminal/Create_0.gml: weld_advance_stage() must NOT reset build_mg_fb_timer or build_mg_pop_scale")
    pos_fb_dec = hq_step.find("if (build_mg_fb_timer > 0) build_mg_fb_timer--;")
    pos_stage_lt5 = hq_step.find("if (weld_active && build_mg_stage < 5)")
    if pos_fb_dec == -1 or pos_stage_lt5 == -1 or pos_fb_dec > pos_stage_lt5:
        errors.append("objects/obj_HQTerminal/Step_0.gml: build_mg_fb_timer decrement must execute BEFORE 'if (weld_active && build_mg_stage < 5)'")
    for snd_tok in ["audio_exists(snd_ui_confirm)", "audio_exists(snd_impact_armor)", "audio_exists(snd_alarm_critical)"]:
        if snd_tok not in hq_step and snd_tok not in hq_create and snd_tok not in hq_draw:
            errors.append(f"5-Stage Calibration: missing '{snd_tok}' guard")
    if "build_mg_fb_timer > 0" not in hq_draw or "build_mg_pop_scale" not in hq_draw:
        errors.append("objects/obj_HQTerminal/Draw_64.gml: missing cross-stage calibration feedback overlay")

    # Stock Exchange polish: 51% threshold marker & delta badges
    for tok in ["_m51_x", "_eq51_x", "pmc_prev_market_share_pct", "prev_market_share_pct", "_cd_hov"]:
        if tok not in hq_draw:
            errors.append(f"objects/obj_HQTerminal/Draw_64.gml: Stock Exchange missing '{tok}'")
    if "scr_ms_db_get_unit_sprite" not in ms_db_src or "_short_aliases" not in ms_db_src:
        errors.append("scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml: missing A-034 Part 2 _short_aliases fallback")

    if len(errors) == _err_24:
        print("  [OK] A-034 Part 2 & Crucible / 5-Stage Calibration / Stock Exchange polish verified")

    if errors:
        print("\nRELEASE READINESS FAILED:")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    print("\n>>> STAGE 5 RELEASE READINESS PRE-FLIGHT: 100% PASS <<<")

if __name__ == "__main__":
    main()
