#!/usr/bin/env python3
"""
tools/test_flagship_siege_mechanic.py
Comprehensive verification of the Flagship Siege Protocol (docs/64):
1. Faction offensive lockout (offensive_broken_turns), asymmetric war/skirmish lockout,
   siege evaluator guards, and resolve_flagship_siege_outcome() rewards/consequences.
2. flagship_captured_game_over init, save/load defaults, Game Over modal options,
   and reset in both [NEW CAMPAIGN] paths.
3. Map 24 (USN-X HEPHAESTUS // EXTERIOR HULL), 3-wave escalation for all 6 factions,
   check_combat_resolution() wave-3 gate, ATTACK_EXECUTION / AUTO_SIM routing,
   process_flagship_siege_turn_step() PD flak, retreat lock, and AAR resolution.
4. HQ Red Alert modal (_siege_modal_open) blocking, War Map "! UNDER SIEGE !"
   indicator, "flagship_siege" BGM hook, and Master GDD index registration.
"""

import os
import re

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_rel(rel_path):
    with open(os.path.join(BASE_DIR, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def slice_between(src, start_marker, end_marker=None, span=4000):
    pos = src.find(start_marker)
    assert pos != -1, f"Missing marker: {start_marker}"
    if end_marker:
        end = src.find(end_marker, pos + len(start_marker))
        if end != -1:
            return src[pos:end]
    return src[pos:pos + span]


def test_faction_lockout_and_siege_outcome():
    fm_code = read_rel("objects/obj_FactionManager/Create_0.gml")
    gm_code = read_rel("objects/obj_GameManager/Create_0.gml")
    tw_code = read_rel("scripts/scr_territory_war_system/scr_territory_war_system.gml")

    # 1. offensive_broken_turns init on all 6 factions + backfill + decrement + evaluator
    assert fm_code.count("offensive_broken_turns: 0") >= 6, (
        "Expected offensive_broken_turns: 0 initialized on all 6 factions (faction_a..faction_f)"
    )

    ew2_fn = slice_between(fm_code, "ensure_wave2_faction_state = function()", "tick_supply_corridors = function()")
    assert "offensive_broken_turns" in ew2_fn, "ensure_wave2_faction_state() must backfill offensive_broken_turns"

    ai_fn = slice_between(fm_code, "evaluate_faction_ai_turn = function()", "evaluate_flagship_siege_assault = function()")
    assert "offensive_broken_turns = max(0, _f.offensive_broken_turns - 1)" in ai_fn or "offensive_broken_turns - 1" in ai_fn, (
        "evaluate_faction_ai_turn() must decrement offensive_broken_turns"
    )

    siege_fn = slice_between(fm_code, "evaluate_flagship_siege_assault = function()", "player_broker_ceasefire = function(")
    for req in [
        "OPERATION FORGE BREACH",
        "peace_truce_turns_left > 0",
        "flagship_captured_game_over",
        '"under_siege"',
        '"offensive_broken_turns"',
    ]:
        assert req in siege_fn, f"evaluate_flagship_siege_assault() missing guard/hook: {req}"

    # 2. Asymmetric lockout in simulate_war_turn() and scr_territory_resolve_ai_skirmishes()
    sim_fn = slice_between(fm_code, "simulate_war_turn = function()", "var _total_factions =")
    for var_name in ["_brk_a", "_brk_b", "_brk_c", "_brk_d"]:
        assert var_name in sim_fn, f"simulate_war_turn() missing asymmetric offensive lockout flag {var_name}"
    assert "!_brk_a" in sim_fn and "!_brk_b" in sim_fn and "!_brk_c" in sim_fn and "!_brk_d" in sim_fn, (
        "simulate_war_turn() must gate attacker expansion with !_brk_a..d while keeping factions defendable"
    )

    skirm_fn = slice_between(tw_code, "function scr_territory_resolve_ai_skirmishes()", "function scr_territory_simulate_faction_clash()")
    assert "offensive_broken_turns" in skirm_fn, (
        "scr_territory_resolve_ai_skirmishes() must filter broken factions out of attacker candidates"
    )
    # Verify broken filter is on attacker candidate collection (_unlocked_keys), not _target_candidates
    cand_split = skirm_fn.split("_target_candidates")
    assert "offensive_broken_turns" in cand_split[0] and "offensive_broken_turns" not in cand_split[1], (
        "Asymmetric lockout violation: offensive_broken_turns must filter attackers (_unlocked_keys) only, not defenders (_target_candidates)"
    )

    # 3. resolve_flagship_siege_outcome() in obj_GameManager
    res_fn = slice_between(gm_code, "resolve_flagship_siege_outcome = function(", "get_hephaestus_max_hops = function()")
    for req in [
        "flagship.under_siege = false;",
        'flagship.siege_attacker = "";',
        'flagship.siege_attacker_name = "";',
        "add_funds(250000);",
        '"mat_076_os"',
        '"mat_002_he"',
        "offensive_broken_turns = 20;",
        "siege_cooldown = 20;",
        "flagship_captured_game_over = true;",
        'scr_audio_play_location_bgm("defeat")',
    ]:
        assert req in res_fn, f"resolve_flagship_siege_outcome() missing expected behavior: {req}"
    assert "under_siege: false" in gm_code, "flagship.under_siege missing from obj_GameManager!"
    assert "obj_FactionManager.evaluate_flagship_siege_assault()" in gm_code, "Siege evaluator call missing in end_turn!"
    assert "flagship.under_siege = true" in gm_code, "flagship.under_siege activation missing!"
    print("✓ Faction offensive lockout, asymmetric war gating & siege outcome verified!")


def test_game_over_persistence_and_resets():
    gm_code = read_rel("objects/obj_GameManager/Create_0.gml")
    save_code = read_rel("scripts/scr_save_system/scr_save_system.gml")
    hq_draw = read_rel("objects/obj_HQTerminal/Draw_64.gml")

    assert "flagship_captured_game_over = false;" in gm_code, "flagship_captured_game_over init missing in obj_GameManager"

    # Persistence + safe load fallback defaults
    assert "flagship_captured_game_over" in save_code, "flagship_captured_game_over missing from scr_save_system.gml"
    load_fn = slice_between(save_code, "function scr_load_game(", "function scr_save_get_slot_meta(", span=60000)
    for req in [
        'if (!variable_struct_exists(obj_GameManager.flagship, "under_siege")) obj_GameManager.flagship.under_siege = false;',
        'if (!variable_struct_exists(obj_GameManager.flagship, "siege_attacker")) obj_GameManager.flagship.siege_attacker = "";',
        'if (!variable_struct_exists(obj_GameManager.flagship, "siege_attacker_name")) obj_GameManager.flagship.siege_attacker_name = "";',
        "else obj_GameManager.flagship_captured_game_over = false;",
    ]:
        assert req in load_fn, f"scr_load_game() missing backward-compatible siege default: {req}"

    # Game Over modal: ONLY Load Slot & Return to Title / New Campaign (NO resume_sandbox / retire_career)
    go_modal = slice_between(hq_draw, "FOUNDRY CAPTURED // GAME OVER MODAL", "draw_set_halign(fa_left);")
    assert "[LOAD CAMPAIGN SLOT]" in go_modal, "Game Over modal missing [LOAD CAMPAIGN SLOT]"
    assert "[RETURN TO TITLE / NEW CAMPAIGN]" in go_modal, "Game Over modal missing [RETURN TO TITLE / NEW CAMPAIGN]"
    assert "resume_sandbox" not in go_modal, "Game Over modal must NOT invoke resume_sandbox!"
    assert "retire_career" not in go_modal, "Game Over modal must NOT invoke retire_career!"

    # Both [NEW CAMPAIGN] reset paths
    new_camp_1 = slice_between(hq_draw, "apply_ng_plus_legacy()", "active_tab = 0;")
    assert "obj_GameManager.flagship_captured_game_over = false;" in new_camp_1
    assert "obj_GameManager.flagship.under_siege = false;" in new_camp_1
    assert "_rf_s.offensive_broken_turns = 0;" in new_camp_1

    boot_new = slice_between(hq_draw, "show_boot_continue_modal = false;", ">> CONTINUE SAVED <<")
    assert "obj_GameManager.flagship_captured_game_over = false;" in boot_new
    assert "obj_GameManager.flagship.under_siege = false;" in boot_new
    assert "_bf_s.offensive_broken_turns = 0;" in boot_new
    print("✓ Game Over state, save/load defaults & New Campaign resets verified!")


def test_map24_and_three_wave_siege_combat():
    bm_create = read_rel("objects/obj_BattleManager/Create_0.gml")
    bm_step = read_rel("objects/obj_BattleManager/Step_0.gml")
    bm_draw0 = read_rel("objects/obj_BattleManager/Draw_0.gml")
    bm_draw64 = read_rel("objects/obj_BattleManager/Draw_64.gml")

    # Map 24 definition + required Draw_0 color keys + load_map(24) + Draw_0 bulkhead lines
    map24_blk = slice_between(bm_create, "id: 24,", "is_flagship_siege_battle = false;")
    for key in [
        'name: "USN-X HEPHAESTUS // EXTERIOR HULL"',
        "bg_col:",
        "grid_col_base:",
        "grid_col_elev1:",
        "grid_col_elev2:",
        "cliff_col_se:",
        "cliff_col_sw:",
        "ambient_tag:",
    ]:
        assert key in map24_blk, f"Map 24 definition missing required key: {key}"

    assert "else if (current_map_id == 24)" in bm_create, "load_map(24) branch missing in obj_BattleManager/Create_0.gml"
    assert "if (current_map_id == 24)" in bm_draw0, "Map 24 bulkhead seam drawing missing in obj_BattleManager/Draw_0.gml"
    assert "load_map(_target_map_id);" in bm_create and "_target_map_id = 24;" in bm_create, "Map 24 selection override missing"
    assert 'scr_audio_play_location_bgm("flagship_siege");' in bm_create, "flagship_siege BGM hook missing in BattleManager Create_0"

    # spawn_flagship_siege_wave() all 6 factions + find_free_hull_hex() + Wave 1..3
    assert "find_free_hull_hex = function(" in bm_create, "find_free_hull_hex() missing"
    spawn_fn = slice_between(bm_create, "spawn_flagship_siege_wave = function(_wave)", "if (is_flagship_siege_battle)")
    for fac in ["faction_b", "faction_c", "faction_d", "faction_e", "faction_f"]:
        assert fac in spawn_fn, f"spawn_flagship_siege_wave() missing faction support: {fac}"
    for wave_chk in ["_wave == 1", "_wave == 2", "_wave == 3", "OPERATION FORGE BREACH // WAVE 3"]:
        assert wave_chk in spawn_fn, f"spawn_flagship_siege_wave() missing wave escalation block: {wave_chk}"

    # check_combat_resolution() wave-3 gate
    res_fn = slice_between(bm_create, "check_combat_resolution = function()", "process_flagship_siege_turn_step = function()")
    assert "is_flagship_siege_battle && siege_wave < siege_max_waves" in res_fn, (
        "check_combat_resolution() missing Wave 1/2 -> Wave 3 progression gate"
    )
    assert "spawn_flagship_siege_wave(siege_wave);" in res_fn

    # ATTACK_EXECUTION & AUTO_SIM must route through check_combat_resolution() + process_flagship_siege_turn_step()
    atk_blk = slice_between(bm_step, "case COMBAT_STATE.ATTACK_EXECUTION:", "case COMBAT_STATE.AI_PHASE:")
    assert "if (check_combat_resolution())" in atk_blk, "ATTACK_EXECUTION missing check_combat_resolution() victory/wave gate"
    assert "state = COMBAT_STATE.VICTORY_AAR;" not in atk_blk, "ATTACK_EXECUTION must not bypass check_combat_resolution()"

    auto_blk = slice_between(bm_step, "case COMBAT_STATE.AUTO_SIM:", "// Combat Audio & Settings Shortcuts")
    assert "if (process_flagship_siege_turn_step()) exit;" in auto_blk, "AUTO_SIM missing process_flagship_siege_turn_step()"
    assert "if (check_combat_resolution()) exit;" in auto_blk, "AUTO_SIM missing check_combat_resolution()"
    assert "state = COMBAT_STATE.VICTORY_AAR;" not in auto_blk, "AUTO_SIM must not bypass check_combat_resolution()"

    ai_roll_blk = slice_between(bm_step, "// Hostile Phase Complete", "tick_team_ace_durations(\"ALLIED\");")
    assert "if (process_flagship_siege_turn_step()) exit;" in ai_roll_blk, "AI_PHASE turn rollover missing process_flagship_siege_turn_step()"

    # Retreat lock during siege in Step_0.gml (deployment deck + PLAYER_PHASE [ESC] -> [MENU]) and Draw_64.gml + AAR outcome call
    assert bm_step.count("if (is_flagship_siege_battle)") >= 1, "Expected siege retreat lock in deployment deck"
    assert "state == COMBAT_STATE.PLAYER_PHASE && keyboard_check_pressed(vk_escape)" in bm_step and "show_settings_modal = true;" in bm_step, (
        "Expected PLAYER_PHASE [ESC] to open Battle [MENU] (show_settings_modal)"
    )
    assert "[SIEGE: NO RETREAT]" in bm_draw64 and "[SIEGE: LOCKED]" in bm_draw64, (
        "Draw_64.gml missing [SIEGE: NO RETREAT] / [SIEGE: LOCKED] retreat button guards"
    )
    assert bm_draw64.count("if (is_flagship_siege_battle)") >= 3, (
        "Draw_64.gml missing siege retreat lock across top HUD, deployment deck, and [MENU]"
    )
    assert "obj_GameManager.resolve_flagship_siege_outcome(_is_win, _ctx.controlling_faction);" in bm_draw64, (
        "BattleManager AAR missing resolve_flagship_siege_outcome() dispatch"
    )
    assert "_has_pows" in bm_draw64 and re.search(r'_sb_y_off\s*=\s*_has_pows\s*\?', bm_draw64), (
        "BattleManager AAR must offset * SIEGE BONUS vertically when _has_pows is true"
    )
    print("✓ Map 24, 6-faction 3-wave combat, flak turn step, retreat lock & AAR verified!")


def test_hq_modals_war_map_and_audio_hook():
    hq_step = read_rel("objects/obj_HQTerminal/Step_0.gml")
    hq_draw = read_rel("objects/obj_HQTerminal/Draw_64.gml")
    aud_code = read_rel("scripts/scr_audio_manager/scr_audio_manager.gml")
    gdd_text = read_rel("docs/00_master_game_design_document.md")

    # HQ blocking guards + non-dismissible ESC
    assert "_siege_modal_open" in hq_draw and "_game_over_open" in hq_draw
    modal_blk = slice_between(hq_draw, "var _siege_modal_open =", "if (_game_over_open)")
    assert "|| _siege_modal_open" in modal_blk and "|| _game_over_open" in modal_blk, (
        "_modal_blocking in HQTerminal/Draw_64.gml must include _siege_modal_open and _game_over_open"
    )

    assert hq_step.count("|| _siege_modal_open") >= 2 and hq_step.count("|| _game_over_open") >= 2, (
        "_high_prio_modal and _hq_modal_blocked in HQTerminal/Step_0.gml must include _siege_modal_open and _game_over_open"
    )
    assert "(!title_screen_active && (_siege_modal_open || _game_over_open))" in hq_step, (
        "HQTerminal/Step_0.gml must block [ESC] dismissal of siege & game over modals"
    )

    # HQ Siege Red Alert modal + War Map indicator + BGM hook + GDD index
    siege_modal = slice_between(hq_draw, "URGENT FLAGSHIP SIEGE MODAL: OPERATION FORGE BREACH", "FOUNDRY CAPTURED // GAME OVER MODAL")
    for req in [
        "FLAGSHIP UNDER SIEGE",
        "is_flagship_siege: true",
        'mission_objective: "ELIMINATE"',
        'scr_audio_play_location_bgm("flagship_siege")',
        "room_goto(rm_combat)",
    ]:
        assert req in siege_modal, f"HQ Siege Red Alert modal missing: {req}"

    assert '"! UNDER SIEGE !"' in hq_draw or "HEPHAESTUS: ! UNDER SIEGE !" in hq_draw, (
        "HQTerminal/Draw_64.gml missing War Map '! UNDER SIEGE !' indicator"
    )
    assert 'case "flagship_siege":' in aud_code, "scripts/scr_audio_manager.gml missing case \"flagship_siege\":"
    assert "64_the_master_gameplay_loop_flagship_siege_and_campaign_goals.md" in gdd_text, "Doc 64 missing from master index!"

    # Concurrent _raw_click modals must yield when _siege_modal_open or _game_over_open is active
    concurrent_modal_patterns = [
        ("pending_crisis_modal", r'if\s*\([^\n]*pending_crisis_modal[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
        ("pending_raid", r'if\s*\([^\n]*pending_raid[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
        ("pending_foundry_audit", r'if\s*\([^\n]*pending_foundry_audit[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
        ("pending_sol_peace_conference", r'if\s*\([^\n]*pending_sol_peace_conference[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
        ("war_ledger_open", r'if\s*\([^\n]*war_ledger_open[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
        ("field_guide_open", r'if\s*\([^\n]*field_guide_open[^\n]*!_siege_modal_open\s*&&\s*!_game_over_open'),
    ]
    for modal_sym, modal_pat in concurrent_modal_patterns:
        assert re.search(modal_pat, hq_draw), (
            f"HQTerminal/Draw_64.gml: '{modal_sym}' modal must gate on !_siege_modal_open && !_game_over_open"
        )
    print("✓ HQ Red Alert modal, click blocking, War Map alert, BGM hook & Doc 64 index verified!")


def test_m2_siege_closure_and_sprite_hardening():
    import py_compile

    bm_create = read_rel("objects/obj_BattleManager/Create_0.gml")
    spawn_fn = slice_between(bm_create, "spawn_flagship_siege_wave = function(_wave)", "if (is_flagship_siege_battle)")
    assert "var _make_siege_unit = function(" in spawn_fn
    assert "_fac_id" in slice_between(spawn_fn, "var _make_siege_unit = function(", "var _hex = find_free_hull_hex"), (
        "_make_siege_unit must accept _fac_id explicitly rather than relying on outer var _fac_norm closure"
    )
    assert "faction_id: _fac_id," in spawn_fn and "faction_id: _fac_norm," not in spawn_fn, (
        "_make_siege_unit must use parameter _fac_id (never outer local _fac_norm)"
    )
    assert spawn_fn.count(", _fac_norm") >= 4, (
        "All Wave 1, Wave 2, Wave 3 Champion, and Wave 3 Escort _make_siege_unit calls must pass _fac_norm"
    )
    assert "clamp(" in slice_between(spawn_fn, "if (!is_undefined(_named_rv))", "var _w3_wpns"), (
        "Wave 3 named rival signature_chassis_tiers lookup must clamp era_tier index"
    )

    flak_fn = slice_between(bm_create, "process_flagship_siege_turn_step = function()", "draw_battle_cinematic_stage = function()")
    assert "if (variable_struct_exists(_hu, \"hp\")) _hu.hp = _hu.components.torso.cur;" in flak_fn, (
        "process_flagship_siege_turn_step() must sync _hu.hp with _hu.components.torso.cur"
    )

    harness_path = os.path.join(BASE_DIR, "tools", "qa_live_proton_flagship_siege_and_horizon.py")
    assert os.path.exists(harness_path), "Missing live Proton QA harness tools/qa_live_proton_flagship_siege_and_horizon.py"
    py_compile.compile(harness_path, doraise=True)
    print("✓ Siege _fac_id closure, Wave 3 tier clamp, PD Flak HP sync & live Proton harness compile verified!")


def test_modal_guard_and_aar_spacing():
    hq_draw = read_rel("objects/obj_HQTerminal/Draw_64.gml")
    # 1. debrief_modal_open must gate on higher-priority modals so its _raw_click_db
    # cannot overlap/click-through with _siege_modal_open, _game_over_open,
    # showing_victory_modal, save_modal_mode, show_settings_modal, or title_screen_active.
    debrief_hdr_m = re.search(
        r'if\s*\([^\n]*debrief_modal_open[^\n]*!is_undefined\(debrief_report\)[^\n]*\)',
        hq_draw,
    )
    assert debrief_hdr_m, "Missing debrief_modal_open render block in obj_HQTerminal/Draw_64.gml"
    debrief_cond = debrief_hdr_m.group(0)
    for req_guard in (
        "!title_screen_active",
        "!show_settings_modal",
        "save_modal_mode ==",
        "!_siege_modal_open",
        "!_game_over_open",
        "!showing_victory_modal",
    ):
        assert req_guard in debrief_cond, (
            f"HQTerminal/Draw_64.gml debrief_modal_open missing modal-priority guard '{req_guard}'"
        )

    # 2. war_ledger_open (including Campaign Horizon) must also block when title/settings/save/debrief is active.
    wl_hdr_m = re.search(
        r'if\s*\([^\n]*war_ledger_open[^\n]*war_demographics[^\n]*\)',
        hq_draw,
    )
    assert wl_hdr_m, "Missing war_ledger_open render block in obj_HQTerminal/Draw_64.gml"
    wl_cond = wl_hdr_m.group(0)
    for req_guard in ("!title_screen_active", "!show_settings_modal", "save_modal_mode ==", "!debrief_modal_open"):
        assert req_guard in wl_cond, (
            f"HQTerminal/Draw_64.gml war_ledger_open missing modal-priority guard '{req_guard}'"
        )

    # 3. obj_BattleManager/Draw_64.gml VICTORY_AAR / DEFEAT_AAR must dynamically compute
    # banter height (string_height_ext) so multi-line ACE COMM banter cannot overlap _btn_p_y.
    bm_draw = read_rel("objects/obj_BattleManager/Draw_64.gml")
    aar_block = slice_between(
        bm_draw,
        "if (state == COMBAT_STATE.VICTORY_AAR || state == COMBAT_STATE.DEFEAT_AAR)",
        "// 9. PROCEDURAL NEMESIS DROP-POD AMBUSH",
    )
    assert "string_height_ext(" in aar_block, (
        "obj_BattleManager/Draw_64.gml AAR modal must measure _aar_banter height with string_height_ext() "
        "before placing _btn_p_y so Siege+POW 2-3 line banter cannot overlap the proceed button"
    )
    print("✓ Debrief/WarLedger modal priority guards & BattleManager AAR dynamic banter spacing verified!")


def test_rc2_siege_pacing_and_hud_telemetry():
    bm_create = read_rel("objects/obj_BattleManager/Create_0.gml")
    bm_step = read_rel("objects/obj_BattleManager/Step_0.gml")
    bm_draw = read_rel("objects/obj_BattleManager/Draw_64.gml")

    # A-008 & A-011: Non-stacking wave escalation & deterministic AUTO_SIM pacing
    siege_step = slice_between(
        bm_create,
        "process_flagship_siege_turn_step = function()",
        "draw_battle_cinematic_stage = function()",
    )
    assert "siege_wave == 1 && turn_number >= 2" not in siege_step and "siege_wave == 2 && turn_number >= 3" not in siege_step, (
        "A-008/A-011: process_flagship_siege_turn_step() must not unconditionally stack Wave 2/3 at Turn 2/3"
    )
    assert "_pre_living_h == 0" in siege_step and "turn_number >= 5" in siege_step and "turn_number >= 8" in siege_step, (
        "A-008/A-011: Wave 2/3 escalation must gate on wave clear, <=1 foe at Turn 3/6, or stall Turn 5/8"
    )
    assert "auto_sim_step_count = 0;" in bm_create, "A-011: auto_sim_step_count must initialize to 0 in Create_0.gml"
    auto_blk = slice_between(bm_step, "case COMBAT_STATE.AUTO_SIM:", "// Combat Audio & Settings Shortcuts")
    assert "auto_sim_step_count" in auto_blk and "irandom(5) == 0" not in auto_blk, (
        "A-011: AUTO_SIM must use deterministic auto_sim_step_count pacing instead of irandom(5) == 0"
    )

    # A-011, A-019, A-020: Map 24 PD Flak telemetry, top-bar _obj_max_w clamp, AAR wrapping
    assert "PD FLAK:" in bm_draw and "NEXT WAVE" in bm_draw, (
        "A-011: Map 24 Hull Defense HUD must display PD FLAK DMG and NEXT WAVE trigger telemetry"
    )
    assert "_obj_max_w" in bm_draw and "_hlp_bx" in bm_draw, (
        "A-019: Objective label must clamp width against _hlp_bx ([? HELP] button)"
    )
    assert "_aar_lw" in bm_draw and "_sb_l1" in bm_draw and "draw_text_ext(_aar_lx" in bm_draw, (
        "A-020: AAR siege bonus & salvage lines must wrap cleanly inside _aar_lw"
    )
    print("✓ RC2 Siege non-stacking waves, deterministic AUTO_SIM, PD Flak HUD, _obj_max_w & AAR wrap verified!")


if __name__ == "__main__":
    test_faction_lockout_and_siege_outcome()
    test_game_over_persistence_and_resets()
    test_map24_and_three_wave_siege_combat()
    test_hq_modals_war_map_and_audio_hook()
    test_m2_siege_closure_and_sprite_hardening()
    test_modal_guard_and_aar_spacing()
    test_rc2_siege_pacing_and_hud_telemetry()
    print("All Flagship Siege verification checks PASSED!")

