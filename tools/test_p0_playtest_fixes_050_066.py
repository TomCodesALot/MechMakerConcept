#!/usr/bin/env python3
"""
Black-Box Acceptance & Regression Suite for the 9 P0 [LANE-A] Playtest Fixes:
  A-050: Selected chassis/lineage preserved end-to-end in Mech Builder
  A-051: Stage 1 Joint Welding single-click consumption & cooldown
  A-054: Zero bare show_toast() calls in scr_research_tree_system.gml
  A-063: Calibration (weld_active) & Crucible (quench_active) modal lock + [ESC]
  A-055: torso.cur <= 0 kill enforcement & check_combat_resolution() across all sites
  A-056: GBA-SRW unit destruction FX (no ironclad fallback, duel + hex fade/explosions)
  A-057: Player/Lead Commander portrait routed to spr_portrait_commander_silhouette
  A-058: Phantom debug ALLIED pruning & Era 0-1 Sector Defense gate/scaling
  A-066: Single modal-gated [O] Orbital Strike handler & combat_fx/resolution
  Plus:  Pure ASCII, balanced {}/(), no c_cyan, no bare object [$ across touched GML
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

TOUCHED_GML_FILES = [
    "objects/obj_HQTerminal/Create_0.gml",
    "objects/obj_HQTerminal/Step_0.gml",
    "objects/obj_HQTerminal/Draw_64.gml",
    "scripts/scr_research_tree_system/scr_research_tree_system.gml",
    "objects/obj_GameManager/Create_0.gml",
    "scripts/scr_vn_engine/scr_vn_engine.gml",
    "objects/obj_BattleManager/Create_0.gml",
    "objects/obj_BattleManager/Step_0.gml",
    "objects/obj_BattleManager/Draw_0.gml",
    "objects/obj_BattleManager/Draw_64.gml",
    "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
    "scripts/scr_nemesis_system/scr_nemesis_system.gml",
]


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def strip_gml(src, keep_strings=False):
    """Strip GML // and /* */ comments (and optionally string literals) preserving newlines."""
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
        elif c == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 2
        elif c == '"':
            j = i + 1
            while j < n and src[j] != '"':
                if src[j] == "\\" and j + 1 < n:
                    j += 2
                else:
                    j += 1
            j += 1
            if keep_strings:
                out.append(src[i:j])
            else:
                out.append('""')
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


def extract_braced_from(src, open_brace_idx):
    """Given index of '{', return substring up to matching '}' (string/comment aware)."""
    depth = 0
    i = open_brace_idx
    n = len(src)
    while i < n:
        c = src[i]
        if c == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if c == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if c == '"':
            i += 1
            while i < n and src[i] != '"':
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                else:
                    i += 1
            i += 1
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return src[open_brace_idx : i + 1]
        i += 1
    return src[open_brace_idx:]


def extract_fn_body(src, fn_name):
    """Extract body of `fn_name = function(...) { ... }` or `function fn_name(...) { ... }`."""
    pat = re.compile(
        rf"(?:\b{re.escape(fn_name)}\s*=\s*function\s*\([^)]*\)|\bfunction\s+{re.escape(fn_name)}\s*\([^)]*\))\s*\{{",
        re.S,
    )
    m = pat.search(src)
    if not m:
        return None
    return extract_braced_from(src, m.end() - 1)


def check_hygiene(errors):
    for rel in TOUCHED_GML_FILES:
        txt = read_text(rel)
        for lno, line in enumerate(txt.splitlines(), 1):
            bad = [f"U+{ord(ch):04X}" for ch in line if ord(ch) > 127]
            if bad:
                errors.append(f"[HYGIENE] {rel}:{lno}: non-ASCII character(s) {bad}")
                break

        code = strip_gml(txt, keep_strings=False)
        curly_delta = code.count("{") - code.count("}")
        paren_delta = code.count("(") - code.count(")")
        if curly_delta != 0:
            errors.append(f"[HYGIENE] {rel}: unbalanced '{{}}' (delta={curly_delta})")
        if paren_delta != 0:
            errors.append(f"[HYGIENE] {rel}: unbalanced '()' (delta={paren_delta})")
        if re.search(r"\bc_cyan\b", code):
            errors.append(f"[HYGIENE] {rel}: forbidden c_cyan token present")
        bad_obj_idx = re.findall(r"\b(?:obj_|scr_|spr_|rm_|snd_)[A-Za-z0-9_]+\s*\[\$", code)
        if bad_obj_idx:
            errors.append(f"[HYGIENE] {rel}: bare asset struct indexing {bad_obj_idx}")


def check_a050(errors):
    hq_draw = strip_gml(read_text("objects/obj_HQTerminal/Draw_64.gml"), keep_strings=True)
    hq_create = strip_gml(read_text("objects/obj_HQTerminal/Create_0.gml"), keep_strings=True)
    gm_create = strip_gml(read_text("objects/obj_GameManager/Create_0.gml"), keep_strings=True)

    # 1. _proto_spec + scarcity cost + weld_start_calibration(assembly_frame_idx)
    m_spec = re.search(r"var\s+_proto_spec\s*=\s*\{(.*?)\};", hq_draw, re.S)
    if not m_spec:
        errors.append("[A-050] obj_HQTerminal/Draw_64.gml: _proto_spec struct not found")
    else:
        spec_body = m_spec.group(1)
        if not re.search(r"\blineage_idx\s*:\s*assembly_frame_idx\b", spec_body):
            errors.append("[A-050] _proto_spec missing `lineage_idx: assembly_frame_idx`")
        if not re.search(r"\bchassis_id\s*:\s*_af_item\.id\b", spec_body):
            errors.append("[A-050] _proto_spec missing `chassis_id: _af_item.id`")
        if not re.search(r"\bsprite_asset\s*:\s*_af_item\.spr\b", spec_body):
            errors.append("[A-050] _proto_spec missing `sprite_asset: _af_item.spr`")

    # Scarcity surcharge parity with commission_unified_prototype
    m_forge_area = re.search(r"var\s+_cost_y\s*=.*?(?=if\s*\(weld_active\))", hq_draw, re.S)
    if not m_forge_area:
        errors.append("[A-050] Could not locate unified prototype cost/forge block in Draw_64.gml")
    else:
        fa = m_forge_area.group(0)
        if 'get_scarcity_surcharge_mult("Tungsten")' not in fa or 'get_scarcity_surcharge_mult("Flux")' not in fa:
            errors.append("[A-050] Unified prototype cost check missing Tungsten/Flux scarcity surcharge multiplier")
        if "weld_start_calibration(assembly_frame_idx)" not in fa:
            errors.append("[A-050] Forge button does not call weld_start_calibration(assembly_frame_idx)")
        if "weld_start_calibration(0)" in fa:
            errors.append("[A-050] Stale weld_start_calibration(0) still present in unified prototype forge block")

    # 2. Calibration Stages 1-5 and Stage 6 Results Pedestal sprite resolution
    m_weld_draw = re.search(r"if\s*\(weld_active\)\s*\{", hq_draw)
    if not m_weld_draw:
        errors.append("[A-050] Could not locate `if (weld_active)` draw block in Draw_64.gml")
    else:
        wd = extract_braced_from(hq_draw, m_weld_draw.end() - 1)
        if "pending_unified_prototype" not in wd or "sprite_asset" not in wd:
            errors.append("[A-050] weld_active missing pending_unified_prototype.sprite_asset rendering")
        if "build_mg_summary" not in wd or "mech_spr" not in wd:
            errors.append("[A-050] weld_active Stage 6 missing build_mg_summary.mech_spr rendering")
        # Ensure foundry_lineage default is overridden by pending_unified_prototype / build_mg_summary (not left last)
        idx_lin = wd.find("foundry_lineage")
        idx_pu = wd.find("pending_unified_prototype.sprite_asset")
        idx_bms = wd.find("mech_spr")
        if idx_lin != -1 and (idx_pu < idx_lin or idx_bms < idx_lin):
            errors.append("[A-050] foundry_lineage fallback must not override pending_unified_prototype.sprite_asset or build_mg_summary.mech_spr")

    # 3. weld_complete_calibration checks commission_unified_prototype return & preserves _pending_spr
    wcc = extract_fn_body(hq_create, "weld_complete_calibration")
    if not wcc:
        errors.append("[A-050] weld_complete_calibration not found in obj_HQTerminal/Create_0.gml")
    else:
        if "if (obj_GameManager.commission_unified_prototype(" not in wcc and not re.search(
            r"=\s*obj_GameManager\.commission_unified_prototype\(", wcc
        ):
            errors.append("[A-050] weld_complete_calibration does not gate on commission_unified_prototype() return value")
        if "_pending_spr" not in wcc or "mech_spr" not in wcc:
            errors.append("[A-050] weld_complete_calibration missing _pending_spr / mech_spr capture for Stage 6 summary")

    # 4. commission_unified_prototype & mass_produce_certified_blueprint propagate lineage_idx & chassis_id
    cup = extract_fn_body(gm_create, "commission_unified_prototype")
    mpcb = extract_fn_body(gm_create, "mass_produce_certified_blueprint")
    if not cup or not mpcb:
        errors.append("[A-050] Missing commission_unified_prototype or mass_produce_certified_blueprint in obj_GameManager/Create_0.gml")
    else:
        for label, body, req_count in [
            ("commission_unified_prototype (_new_mech & _bp_entry)", cup, 2),
            ("mass_produce_certified_blueprint (_copy_mech)", mpcb, 1),
        ]:
            if len(re.findall(r"\blineage_idx\s*:", body)) < req_count:
                errors.append(f"[A-050] {label} missing lineage_idx propagation (expected >= {req_count})")
            if len(re.findall(r"\bchassis_id\s*:", body)) < req_count:
                errors.append(f"[A-050] {label} missing chassis_id propagation (expected >= {req_count})")
            if "sprite_asset" not in body:
                errors.append(f"[A-050] {label} missing sprite_asset propagation")


def check_a051(errors):
    hq_create = strip_gml(read_text("objects/obj_HQTerminal/Create_0.gml"), keep_strings=True)
    hq_step = strip_gml(read_text("objects/obj_HQTerminal/Step_0.gml"), keep_strings=True)
    hq_draw = strip_gml(read_text("objects/obj_HQTerminal/Draw_64.gml"), keep_strings=True)

    # 1. Cooldown initialized and reset on Create / start / advance
    if "build_mg_weld_cooldown = 0" not in hq_create:
        errors.append("[A-051] obj_HQTerminal/Create_0.gml missing build_mg_weld_cooldown = 0 initialization")
    wsc = extract_fn_body(hq_create, "weld_start_calibration")
    was = extract_fn_body(hq_create, "weld_advance_stage")
    if not wsc or "build_mg_weld_cooldown = 0" not in wsc:
        errors.append("[A-051] weld_start_calibration missing build_mg_weld_cooldown reset")
    if not was or "build_mg_weld_cooldown = 0" not in was:
        errors.append("[A-051] weld_advance_stage missing build_mg_weld_cooldown reset")

    # 2. Step_0 handles both vk_space & mb_left in one cooldown-gated Stage 1 trigger
    idx_fb = hq_step.find("build_mg_fb_timer")
    m_st_lt5 = re.search(r"if\s*\(\s*weld_active\s*&&\s*build_mg_stage\s*<\s*5\s*\)\s*\{", hq_step)
    if not m_st_lt5:
        errors.append("[A-051] Missing `if (weld_active && build_mg_stage < 5)` block in obj_HQTerminal/Step_0.gml")
    else:
        if idx_fb == -1 or idx_fb > m_st_lt5.start():
            errors.append("[A-051] Preserved seam broken: build_mg_fb_timer must decrement before `if (weld_active && build_mg_stage < 5)`")
        st_lt5 = extract_braced_from(hq_step, m_st_lt5.end() - 1)
        if "exit;" not in st_lt5:
            errors.append("[A-051] Preserved seam broken: `if (weld_active && build_mg_stage < 5)` must contain `exit;`")

        m_s0 = re.search(r"if\s*\(\s*build_mg_stage\s*==\s*0\s*\)\s*\{", st_lt5)
        if not m_s0:
            errors.append("[A-051] Stage 1 `if (build_mg_stage == 0)` missing in Step_0.gml")
        else:
            s0 = extract_braced_from(st_lt5, m_s0.end() - 1)
            for req in [
                "build_mg_weld_cooldown",
                "vk_space",
                "mouse_check_button_pressed(mb_left)",
                "point_in_rectangle",
                "build_mg_weld_idx++",
            ]:
                if req not in s0:
                    errors.append(f"[A-051] Step_0 Stage 1 missing `{req}`")
            # Ensure cooldown assigned > 0 and decremented
            if not re.search(r"build_mg_weld_cooldown\s*=\s*[1-9]\d*", s0):
                errors.append("[A-051] Step_0 Stage 1 does not arm build_mg_weld_cooldown > 0 after welding a joint")
            if "build_mg_weld_cooldown--" not in s0 and not re.search(r"build_mg_weld_cooldown\s*-=", s0):
                errors.append("[A-051] Step_0 Stage 1 does not decrement build_mg_weld_cooldown")

    # 3. Draw_64 Stage 1 wi loop is pure rendering (no duplicate click handler)
    m_d_s0 = re.search(r"if\s*\(\s*build_mg_stage\s*==\s*0\s*\)\s*\{", hq_draw)
    if not m_d_s0:
        errors.append("[A-051] Draw_64.gml Stage 1 `if (build_mg_stage == 0)` not found")
    else:
        ds0 = extract_braced_from(hq_draw, m_d_s0.end() - 1)
        m_wi = re.search(r"for\s*\(\s*var\s+wi\s*=\s*0\s*;\s*wi\s*<\s*4\s*;\s*wi\+\+\s*\)\s*\{", ds0)
        if not m_wi:
            errors.append("[A-051] Draw_64.gml Stage 1 `for (var wi = 0; wi < 4; wi++)` loop not found")
        else:
            wi_body = extract_braced_from(ds0, m_wi.end() - 1)
            for forbidden in ("_click", "_raw_click", "mouse_check_button_pressed", "build_mg_weld_idx++"):
                if forbidden in wi_body:
                    errors.append(f"[A-051] Duplicate input logic `{forbidden}` still inside Draw_64.gml Stage 1 wi loop")


def check_a054(errors):
    src = strip_gml(read_text("scripts/scr_research_tree_system/scr_research_tree_system.gml"), keep_strings=False)
    for m in re.finditer(r"\bshow_toast\s*\(", src):
        prefix = src[max(0, m.start() - 24) : m.start()]
        if not prefix.endswith("obj_HQTerminal."):
            lno = src[: m.start()].count("\n") + 1
            errors.append(f"[A-054] scr_research_tree_system.gml:{lno}: bare show_toast() call without obj_HQTerminal. prefix")
    adv = extract_fn_body(src, "scr_research_advance_turn")
    if not adv:
        errors.append("[A-054] Could not locate scr_research_advance_turn()")
    elif "instance_exists(obj_HQTerminal)" not in adv:
        errors.append("[A-054] scr_research_advance_turn() missing instance_exists(obj_HQTerminal) guard")


def check_a063(errors):
    hq_step = strip_gml(read_text("objects/obj_HQTerminal/Step_0.gml"), keep_strings=True)
    hq_draw = strip_gml(read_text("objects/obj_HQTerminal/Draw_64.gml"), keep_strings=True)

    # 1. Step_0: quench_active and weld_active [ESC] zero-consume abort
    m_qa = re.search(r"if\s*\(\s*quench_active\s*\)\s*\{", hq_step)
    if not m_qa:
        errors.append("[A-063] Step_0.gml missing `if (quench_active)` block")
    else:
        qa = extract_braced_from(hq_step, m_qa.end() - 1)
        if "vk_escape" not in qa or "quench_active = false" not in qa or "crucible_repeat_queue = 0" not in qa:
            errors.append("[A-063] Step_0.gml `if (quench_active)` missing [ESC] abort resetting quench_active and crucible_repeat_queue = 0")

    m_wa = re.search(r"if\s*\(\s*weld_active\s*\)\s*\{", hq_step)
    if not m_wa:
        errors.append("[A-063] Step_0.gml missing `if (weld_active)` block")
    else:
        wa = extract_braced_from(hq_step, m_wa.end() - 1)
        if "vk_escape" not in wa or "weld_active = false" not in wa or "pending_unified_prototype = undefined" not in wa:
            errors.append("[A-063] Step_0.gml `if (weld_active)` missing [ESC] zero-consume abort")

    # 2. _high_prio_modal and _hq_modal_blocked include weld_active & quench_active
    m_hpm = re.search(r"var\s+_high_prio_modal\s*=\s*\((.*?)\);", hq_step, re.S)
    if not m_hpm:
        errors.append("[A-063] _high_prio_modal definition not found in Step_0.gml")
    else:
        hpm = m_hpm.group(1)
        if "weld_active" not in hpm or "quench_active" not in hpm:
            errors.append("[A-063] _high_prio_modal must include both weld_active and quench_active")

    m_hqb = re.search(r"var\s+_hq_modal_blocked\s*=\s*\((.*?)\);", hq_step, re.S)
    if not m_hqb:
        errors.append("[A-063] _hq_modal_blocked definition not found in Step_0.gml")
    else:
        hqb = m_hqb.group(1)
        if "weld_active" not in hqb or "quench_active" not in hqb:
            errors.append("[A-063] _hq_modal_blocked must include both weld_active and quench_active")

    # Fallback [ESC] handler in Step_0
    if not re.search(r"else\s+if\s*\([^)]*weld_active[^)]*quench_active|else\s+if\s*\([^)]*quench_active[^)]*weld_active", hq_step):
        errors.append("[A-063] Step_0.gml [ESC] chain missing `else if (weld_active || quench_active)` handler")

    # 3. Draw_64: _modal_blocking + _quench_overlay_blocked + top-bar guards
    m_mb = re.search(r"var\s+_modal_blocking\s*=\s*\((.*?)\);", hq_draw, re.S)
    if not m_mb:
        errors.append("[A-063] _modal_blocking definition not found in Draw_64.gml")
    else:
        mb = m_mb.group(1)
        if "weld_active" not in mb or "quench_active" not in mb:
            errors.append("[A-063] _modal_blocking must include both weld_active and quench_active")

    if not re.search(r"var\s+_quench_overlay_blocked\s*=", hq_draw):
        errors.append("[A-063] Draw_64.gml missing _quench_overlay_blocked helper")

    # Top-bar buttons section: from `_d_y = _top_y + 6` through `if (active_tab == 3)`
    m_top = re.search(r"var\s+_d_y\s*=\s*_top_y\s*\+\s*6;(.*?)if\s*\(\s*active_tab\s*==\s*3\s*\)", hq_draw, re.S)
    if not m_top:
        errors.append("[A-063] Could not locate top-bar buttons section in Draw_64.gml")
    else:
        top_sec = m_top.group(1)
        # Every top-bar hover variable should guard !quench_active as well as !weld_active
        for hov_name in ["_dhov", "_ops_hov", "_adv_hov", "_sort_hov", "_sv_hov", "_ld_hov", "_mute_hov", "_cfg_hov", "_hlp_hov"]:
            m_hov = re.search(rf"var\s+{hov_name}\s*=\s*\(([^;]+)\);", top_sec)
            if not m_hov:
                errors.append(f"[A-063] Top-bar hover guard `{hov_name}` not found")
            else:
                expr = m_hov.group(1)
                if "!weld_active" not in expr or "!quench_active" not in expr:
                    errors.append(f"[A-063] Top-bar `{hov_name}` must guard both !weld_active and !quench_active (got: {expr})")

    # 4. weld_active & quench_active internal clicks use _raw_click && !_quench_overlay_blocked
    m_wd = re.search(r"if\s*\(\s*weld_active\s*\)\s*\{", hq_draw)
    if m_wd:
        wd = extract_braced_from(hq_draw, m_wd.end() - 1)
        if "_raw_click" not in wd or "_quench_overlay_blocked" not in wd:
            errors.append("[A-063] Draw_64.gml weld_active modal clicks must use `_raw_click` guarded by `!_quench_overlay_blocked`")

    m_purg = re.search(r"\[PURGE HOPPER\].*?crucible_start_quench_cook\(\);", hq_draw, re.S)
    # Check around _purg_hov and _syn_hov before `[PURGE HOPPER]`
    m_cruc = re.search(r"var\s+_exec_y\s*=\s*_hop_y\s*\+\s*\d+;.*?(?=var\s+_ck3_x)", hq_draw, re.S)
    if not m_cruc:
        errors.append("[A-063] Could not locate Crucible Purge/Quench button block in Draw_64.gml")
    else:
        cruc = m_cruc.group(0)
        if "_raw_click" not in cruc or "_quench_overlay_blocked" not in cruc:
            errors.append("[A-063] Crucible quench/purge buttons must accept `_raw_click && !_quench_overlay_blocked` while quench_active is true")
        if "crucible_repeat_queue = 0" not in cruc:
            errors.append("[A-063] Crucible [PURGE HOPPER] must reset `crucible_repeat_queue = 0`")


def check_a055_and_a056(errors):
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)
    bm_step = strip_gml(read_text("objects/obj_BattleManager/Step_0.gml"), keep_strings=True)
    bm_draw = strip_gml(read_text("objects/obj_BattleManager/Draw_0.gml"), keep_strings=True)
    anim_scr = strip_gml(read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml"), keep_strings=True)

    # A-056: get_unit_sprite must NOT return spr_ms_ironclad_destroyed as universal fallback
    gus = extract_fn_body(bm_create, "get_unit_sprite")
    if not gus:
        errors.append("[A-056] get_unit_sprite() not found in obj_BattleManager/Create_0.gml")
    else:
        if re.search(r"return\s+spr_ms_ironclad_destroyed\s*;", gus):
            errors.append("[A-056] get_unit_sprite() still contains `return spr_ms_ironclad_destroyed;` fallback")
        if "hit_kinetic" not in gus or "_idle" not in gus:
            errors.append("[A-056] get_unit_sprite() missing unit's own _hit_kinetic / _idle fallback when lacking bespoke *_destroyed")
        for seam in ("spr_veh_wreckage_plane", "spr_veh_wreckage_tank", "sprite_exists"):
            if seam not in gus:
                errors.append(f"[A-056] Preserved seam missing in get_unit_sprite(): {seam}")

    # A-056: trigger_unit_destruction_fx exists & spawns multi-stage spr_fx_explosion on combat_fx and duel particles
    tudf = extract_fn_body(bm_create, "trigger_unit_destruction_fx")
    if not tudf:
        errors.append("[A-056] trigger_unit_destruction_fx(_u) not found in obj_BattleManager/Create_0.gml")
    else:
        for tok in [
            "is_destroyed = true",
            "destruction_fx_fired",
            "death_fx_timer",
            "death_alpha",
            "spr_fx_explosion",
            "combat_fx",
            "battle_cinematic.active",
            "battle_cinematic.particles",
            "def_death_timer",
            "atk_death_timer",
        ]:
            if tok not in tudf:
                errors.append(f"[A-056] trigger_unit_destruction_fx() missing `{tok}`")

    # A-056: battle_cinematic death timer/alpha fields & reset in start/skip + particle frame >= 0 guard
    for tok in ("def_death_timer", "atk_death_timer", "def_death_alpha", "atk_death_alpha"):
        if tok not in bm_create:
            errors.append(f"[A-056] obj_BattleManager/Create_0.gml missing `{tok}`")
    sbc = extract_fn_body(bm_create, "start_battle_cinematic")
    if not sbc or "def_death_timer" not in sbc or "atk_death_timer" not in sbc:
        errors.append("[A-056] start_battle_cinematic() must reset def_death_timer / atk_death_timer")

    dbcs = extract_fn_body(bm_create, "draw_battle_cinematic_stage")
    if not dbcs:
        errors.append("[A-056] draw_battle_cinematic_stage() not found")
    else:
        if not re.search(r"_pt\.frame\s*>=\s*0", dbcs):
            errors.append("[A-056] draw_battle_cinematic_stage() must guard `_pt.frame >= 0` for staggered explosion particles")
        if "def_death_timer" not in dbcs or "atk_death_timer" not in dbcs:
            errors.append("[A-056] draw_battle_cinematic_stage() missing dying unit flash/shake/fade rendering")

    # A-056: Step_0 pauses hex death_fx_timer while battle_cinematic.active is true
    if "death_fx_timer" not in bm_step or "!battle_cinematic.active" not in bm_step:
        errors.append("[A-056] obj_BattleManager/Step_0.gml must pause death_fx_timer countdown while battle_cinematic.active is true")
    # Duel death timer advancement exists in Step_0 or Create_0 cinematic tick
    if not re.search(r"def_death_timer\s*\+\+|def_death_timer\s*\+=", bm_step + "\n" + bm_create):
        errors.append("[A-056] def_death_timer advancement during active duel not found in Step_0.gml / Create_0.gml")

    # A-056: Draw_0 renders dying units with fade/shake and guards _fx.frame >= 0
    for tok in ("death_fx_timer", "death_alpha", "draw_set_alpha(1.0)"):
        if tok not in bm_draw:
            errors.append(f"[A-056] obj_BattleManager/Draw_0.gml missing `{tok}`")
    if not re.search(r"_fx\.frame\s*>=\s*0", bm_draw):
        errors.append("[A-056] obj_BattleManager/Draw_0.gml must guard `_fx.frame >= 0` on combat_fx draw")

    # A-056: scr_draw_animated_mobile_suit fallback & death_alpha
    if "death_alpha" not in anim_scr:
        errors.append("[A-056] scr_draw_animated_mobile_suit.gml missing death_alpha fade support")
    m_dest_anim = re.search(r'else\s+if\s*\(\s*_state\s*==\s*"destroyed"\s*\|\|\s*_state\s*==\s*"defeat"\s*\)\s*\{', anim_scr)
    if not m_dest_anim:
        errors.append("[A-056] scr_draw_animated_mobile_suit.gml missing destroyed/defeat branch")
    else:
        dest_anim_body = extract_braced_from(anim_scr, m_dest_anim.end() - 1)
        if "_hit_kinetic" not in dest_anim_body:
            errors.append("[A-056] scr_draw_animated_mobile_suit.gml destroyed/defeat branch missing _hit_kinetic fallback")

    # R1 / A-056: Never spawn miniature mobile suits (spr_ms_ironclad_hit_*_arm_off) into battle_cinematic.particles
    for bad_debris in ("spr_ms_ironclad_hit_right_arm_off", "spr_ms_ironclad_hit_left_arm_off"):
        if bad_debris in bm_create or bad_debris in read_text("objects/obj_BattleManager/Draw_64.gml"):
            errors.append(f"[R1/A-056] Forbidden full-body debris sprite `{bad_debris}` still referenced in obj_BattleManager")
    if "PLATOON_3" in dbcs:
        if "atk_death_alpha" not in dbcs or "def_death_alpha" not in dbcs:
            errors.append("[R1/A-056] draw_battle_cinematic_stage() must fade PLATOON_3 wingman contact shadows with atk_death_alpha / def_death_alpha")

    # A-055: check_combat_resolution failsafe & all 7 lethal damage sites
    ccr = extract_fn_body(bm_create, "check_combat_resolution")
    if not ccr:
        errors.append("[A-055] check_combat_resolution() not found in obj_BattleManager/Create_0.gml")
    else:
        # Must check torso.cur <= 0 && !units[u].is_destroyed BEFORE evaluating _any_hostile
        idx_torso_chk = ccr.find("torso.cur <= 0")
        idx_any_h = ccr.find("if (!_any_hostile")
        if idx_torso_chk == -1 or idx_any_h == -1 or idx_torso_chk > idx_any_h:
            errors.append("[A-055] check_combat_resolution() missing pre-check failsafe for `torso.cur <= 0` before `_any_hostile` evaluation")

    # Site 1: ORBITAL BARRAGE inside trigger_mid_battle_tactical_incursion
    tmb = extract_fn_body(bm_create, "trigger_mid_battle_tactical_incursion")
    if not tmb:
        errors.append("[A-055] trigger_mid_battle_tactical_incursion() not found")
    else:
        m_ob_act = re.search(r'1\.\s*\[ORBITAL BARRAGE.*?action\s*:\s*method\s*\([^)]*,\s*function\s*\(\)\s*\{', tmb, re.S)
        if not m_ob_act:
            errors.append("[A-055] Could not locate ORBITAL BARRAGE action() inside trigger_mid_battle_tactical_incursion")
        else:
            ob = extract_braced_from(tmb, m_ob_act.end() - 1)
            if "torso.cur <= 0" not in ob and "trigger_unit_destruction_fx" not in ob:
                errors.append("[A-055] ORBITAL BARRAGE missing torso.cur <= 0 destruction check")
            if "check_combat_resolution()" not in ob:
                errors.append("[A-055] ORBITAL BARRAGE missing check_combat_resolution() call")

    # Site 2: apply_ace_skill_damage
    aasd = extract_fn_body(bm_create, "apply_ace_skill_damage")
    if not aasd:
        errors.append("[A-055] apply_ace_skill_damage() not found")
    else:
        if re.search(r"\b_part\b", aasd) and not re.search(r"\bvar\s+_part\b", aasd):
            errors.append("[A-055] apply_ace_skill_damage() references undeclared `_part`")
        if not re.search(r"if\s*\(\s*_limb\.cur\s*<=\s*0\s*&&\s*\(\s*_limb\.intact\s*\|\|\s*!_target\.is_destroyed\s*\)\s*\)", aasd):
            errors.append("[A-055] apply_ace_skill_damage() must enforce `(_limb.cur <= 0 && (_limb.intact || !_target.is_destroyed))`")
        if "trigger_unit_destruction_fx(_target)" not in aasd:
            errors.append("[A-055] apply_ace_skill_damage() missing trigger_unit_destruction_fx(_target)")

    # Site 3: resolve_combat_impact
    rci = extract_fn_body(bm_create, "resolve_combat_impact")
    if not rci:
        errors.append("[A-055] resolve_combat_impact() not found")
    else:
        if "check_combat_resolution()" not in rci:
            errors.append("[A-055] resolve_combat_impact() missing check_combat_resolution()")
        if "trigger_unit_destruction_fx" not in rci and "torso.cur <= 0" not in rci:
            errors.append("[A-055] resolve_combat_impact() missing unconditional torso.cur <= 0 kill handling")

    # Site 4: call_flagship_orbital_strike
    cfos = extract_fn_body(bm_create, "call_flagship_orbital_strike")
    if not cfos:
        errors.append("[A-055] call_flagship_orbital_strike() not found")
    else:
        if "trigger_unit_destruction_fx" not in cfos:
            errors.append("[A-055] call_flagship_orbital_strike() missing trigger_unit_destruction_fx()")
        if "check_combat_resolution()" not in cfos:
            errors.append("[A-055] call_flagship_orbital_strike() missing check_combat_resolution()")

    # Sites 5 & 6: step_battle_cinematic_tick Phase 3 & Phase 4
    sbct = extract_fn_body(bm_create, "step_battle_cinematic_tick")
    if not sbct:
        errors.append("[A-055] step_battle_cinematic_tick() not found")
    else:
        m_p4 = re.search(r"battle_cinematic\.phase\s*=\s*4;.*?(?=battle_cinematic\.phase\s*=\s*5;)", sbct, re.S)
        if not m_p4:
            errors.append("[A-055] Could not locate battle_cinematic.phase = 4 in step_battle_cinematic_tick()")
        else:
            p4 = m_p4.group(0)
            if "trigger_unit_destruction_fx" not in p4 and "is_destroyed = true" not in p4:
                errors.append("[A-055] Phase 4 counterattack missing lethal torso destruction handling on _atk")
        m_p3 = re.search(r"battle_cinematic\.phase\s*=\s*3;.*?(?=battle_cinematic\.phase\s*=\s*4;)", sbct, re.S)
        if not m_p3:
            errors.append("[A-055] Could not locate battle_cinematic.phase = 3 in step_battle_cinematic_tick()")
        else:
            p3 = m_p3.group(0)
            if "trigger_unit_destruction_fx" not in p3:
                errors.append("[A-055] Phase 3 missing trigger_unit_destruction_fx() call")
            if p3.count("trigger_unit_destruction_fx") < 2:
                errors.append("[A-055] Phase 3 should invoke trigger_unit_destruction_fx() for both stack splash and primary torso kills")

    # Site 7: skip_battle_cinematic
    skip_fn = extract_fn_body(bm_create, "skip_battle_cinematic")
    if not skip_fn:
        errors.append("[A-055] skip_battle_cinematic() not found")
    else:
        if "check_combat_resolution()" not in skip_fn:
            errors.append("[A-055] skip_battle_cinematic() missing check_combat_resolution()")
        if "trigger_unit_destruction_fx" not in skip_fn:
            errors.append("[A-055] skip_battle_cinematic() missing trigger_unit_destruction_fx()")
        if not re.search(r"components\.torso\.cur\s*<=\s*0", skip_fn):
            errors.append("[A-055] skip_battle_cinematic() must enforce torso.cur <= 0 even if torso.intact was already false")


def check_a057(errors):
    gm_create = strip_gml(read_text("objects/obj_GameManager/Create_0.gml"), keep_strings=True)
    hq_draw = strip_gml(read_text("objects/obj_HQTerminal/Draw_64.gml"), keep_strings=True)
    vn_src = strip_gml(read_text("scripts/scr_vn_engine/scr_vn_engine.gml"), keep_strings=True)
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)

    # 1. GameManager defaults & collision cleanup
    for bad_name in ('"Cmdr. Morgan Vance"', '"Scrapper Vance"', '"Commander Vance"'):
        if bad_name in gm_create:
            errors.append(f"[A-057] obj_GameManager/Create_0.gml still contains colliding player name {bad_name}")

    m_pc = re.search(r"player_commander\s*=\s*\{(.*?)\};", gm_create, re.S)
    if not m_pc or "spr_portrait_commander_silhouette" not in m_pc.group(1):
        errors.append("[A-057] obj_GameManager.player_commander.portrait_asset must default to spr_portrait_commander_silhouette")

    aso = extract_fn_body(gm_create, "apply_salvager_origin")
    if not aso or "spr_portrait_commander_silhouette" not in aso:
        errors.append("[A-057] apply_salvager_origin() must fall back to spr_portrait_commander_silhouette")
    # Preserve test_commander_dossier_and_intro.py seam
    if "spr_portrait_commander_male" not in gm_create or "spr_portrait_commander_silhouette" not in gm_create:
        errors.append("[A-057] Preserved seam broken: obj_GameManager/Create_0.gml must retain both silhouette and male portraits")

    # 2. A-125 retired legacy show_commander_modal Salvager Dossier; verify retirement + roster entry silhouette default
    if "show_commander_modal" in hq_draw:
        errors.append("[A-057/A-125] Legacy show_commander_modal should remain retired in obj_HQTerminal/Draw_64.gml")
    bpcre = extract_fn_body(gm_create, "build_player_commander_roster_entry")
    if not bpcre or "spr_portrait_commander_silhouette" not in bpcre:
        errors.append("[A-057] build_player_commander_roster_entry() must default to spr_portrait_commander_silhouette")

    # 3. scr_vn_engine.gml player Command / Decision / Counsel Terminal nodes
    terminal_speakers = [
        "Tactical War Room // Decision Terminal",
        "Tactical War Room // Interrogation Terminal",
        "Officers' Mess // Personal Terminal",
    ]
    found_terminals = 0
    for spk in terminal_speakers:
        for m_spk in re.finditer(re.escape(f'speaker: "{spk}"'), vn_src):
            found_terminals += 1
            window = vn_src[m_spk.start() : m_spk.start() + 350]
            m_port = re.search(r"\bportrait\s*:\s*([A-Za-z0-9_]+)", window)
            if not m_port or m_port.group(1) != "spr_portrait_commander_silhouette":
                errors.append(f"[A-057] scr_vn_engine.gml `{spk}` node must use spr_portrait_commander_silhouette (got {m_port.group(1) if m_port else 'none'})")
    if found_terminals < 5:
        errors.append(f"[A-057] Expected >= 5 player VN terminal nodes in scr_vn_engine.gml, found {found_terminals}")

    # 4. BattleManager ALLIED_0 (both default & Prologue), 5a-ii guard, _ua_port, atk_portrait, _resolve_pilot_portrait
    a0_matches = list(re.finditer(r'\{\s*\n\s*id\s*:\s*"ALLIED_0"', bm_create))
    if len(a0_matches) < 2:
        errors.append(f"[A-057] Expected both default and Prologue ALLIED_0 unit blocks in obj_BattleManager/Create_0.gml (found {len(a0_matches)})")
    else:
        for idx_a0, m_a0 in enumerate(a0_matches[:2]):
            a0 = extract_braced_from(bm_create, m_a0.start())
            lbl = "Default ALLIED_0" if idx_a0 == 0 else "Prologue ALLIED_0"
            if '"Commander Vance"' in a0:
                errors.append(f"[A-057] {lbl} still has colliding pilot_name \"Commander Vance\"")
            if "pilot_is_player" not in a0 or "spr_portrait_commander_silhouette" not in a0:
                errors.append(f"[A-057] {lbl} missing pilot_is_player / spr_portrait_commander_silhouette")

    m_5aii = re.search(r"if\s*\(\s*instance_exists\(obj_GameManager\)\s*&&\s*variable_struct_exists\(obj_GameManager\.facilities,\s*\"roster_pilots\"\)\s*\)\s*\{", bm_create)
    if not m_5aii:
        errors.append("[A-057] Could not locate 5a-ii Pilot Roster Integration block")
    else:
        b5a = extract_braced_from(bm_create, m_5aii.end() - 1)
        if "pilot_is_player" not in b5a:
            errors.append("[A-057] 5a-ii Pilot Roster Integration must skip units with pilot_is_player == true")

    m_bc = re.search(r"battle_cinematic\s*=\s*\{(.*?)\};", bm_create, re.S)
    if not m_bc or not re.search(r"atk_portrait\s*:\s*spr_portrait_commander_silhouette", m_bc.group(1)):
        errors.append("[A-057] battle_cinematic.atk_portrait default must be spr_portrait_commander_silhouette")

    # _resolve_pilot_portrait / resolve_unit_pilot_portrait ordering: player checks BEFORE "Vance" (A-157 gates generic titles on player flag)
    m_rpp = re.search(r"(?:resolve_unit_pilot_portrait|var\s+_resolve_pilot_portrait)\s*=\s*function\([^)]*\)\s*\{", bm_create)
    if not m_rpp:
        errors.append("[A-057] resolve_unit_pilot_portrait / _resolve_pilot_portrait not found in obj_BattleManager/Create_0.gml")
    else:
        rpp = extract_braced_from(bm_create, m_rpp.end() - 1)
        idx_player = rpp.find("pilot_is_player")
        idx_sil = rpp.find("spr_portrait_commander_silhouette")
        idx_vance = rpp.find('"Vance"')
        if idx_player == -1 or idx_sil == -1 or idx_vance == -1 or idx_player > idx_vance or idx_sil > idx_vance:
            errors.append("[A-057] resolve_unit_pilot_portrait must check pilot_is_player & silhouette BEFORE \"Vance\" -> spr_portrait_vance")
        if 'string_pos("Commander"' not in rpp:
            errors.append('[A-057] resolve_unit_pilot_portrait missing "Commander" token check')

    if "_resolve_pilot_portrait(_atk.pilot_name, _atk)" not in bm_create or "_resolve_pilot_portrait(_def.pilot_name, _def)" not in bm_create:
        errors.append("[A-057] start_battle_cinematic must pass (_atk.pilot_name, _atk) and (_def.pilot_name, _def) to _resolve_pilot_portrait")

    if not re.search(r"_ua_port[^\n]*pilot_is_player[^\n]*spr_portrait_commander_silhouette", bm_create) and "pilot_is_player" not in bm_create[bm_create.find("_ua_port") : bm_create.find("_ua_port") + 400] and not ('_ua_plr = (_ua[$ "pilot_is_player"]' in bm_create and "resolve_banter_pilot_portrait(_ua, _ua_name, _ca_res, _ua_plr)" in bm_create and "spr_portrait_commander_silhouette" in bm_create[bm_create.find("resolve_banter_pilot_portrait = function") : bm_create.find("resolve_banter_pilot_portrait = function") + 600]):
        errors.append("[A-057] _ua_port spirit cut-in portrait check must honor pilot_is_player -> spr_portrait_commander_silhouette")

    # 5. R2: Tactical HUD portrait draw in obj_BattleManager/Draw_64.gml + scr_draw_composite_portrait player guard
    bm_draw64 = strip_gml(read_text("objects/obj_BattleManager/Draw_64.gml"), keep_strings=True)
    m_hud2 = re.search(r"var\s+_stat_x\s*=\s*20;(.*?)if\s*\(\s*state\s*==\s*COMBAT_STATE\.TARGET_MODE", bm_draw64, re.S)
    if not m_hud2:
        errors.append("[R2/A-057] Could not locate Section 2 ACTIVE UNIT STATUS & AP/HEAT HUD in obj_BattleManager/Draw_64.gml")
    else:
        hud2 = m_hud2.group(1)
        for req_tok in ("scr_draw_composite_portrait", "pilot_is_player", "spr_portrait_commander_silhouette"):
            if req_tok not in hud2:
                errors.append(f"[R2/A-057] Tactical HUD portrait box missing `{req_tok}` in obj_BattleManager/Draw_64.gml")
        if "draw_sprite_stretched(_pspr, 0, _port_x, _port_y, _port_sz, _port_sz)" not in hud2:
            errors.append("[R2/A-057] Tactical HUD fallback must call `draw_sprite_stretched(_pspr, 0, _port_x, _port_y, _port_sz, _port_sz)` without origin offset")
        if re.search(r"\b(?:_ox|_oy)\b", hud2):
            errors.append("[R2/A-057] Tactical HUD draw_sprite_stretched must not apply `_ox`/`_oy` offset")

    nem_src = strip_gml(read_text("scripts/scr_nemesis_system/scr_nemesis_system.gml"), keep_strings=True)
    dcp = extract_fn_body(nem_src, "scr_draw_composite_portrait")
    rps = extract_fn_body(nem_src, "scr_nemesis_resolve_portrait_sprite")
    if not dcp:
        errors.append("[R2/A-057] scr_draw_composite_portrait() not found in scr_nemesis_system.gml")
    else:
        dcp_and_helper = dcp + "\n" + (rps or "")
        for req_tok in ("is_player_commander", "pilot_is_player", "player_commander", "spr_portrait_commander_silhouette"):
            if req_tok not in dcp_and_helper:
                errors.append(f"[R2/A-057] scr_draw_composite_portrait() / helper missing player guard `{req_tok}`")
        if 'variable_struct_get(_c, "morale") < 30' in dcp:
            errors.append("[R2/A-057] scr_draw_composite_portrait() contains unguarded `variable_struct_get(_c, \"morale\") < 30`")
        if '(variable_struct_get(_c, "morale") ?? ' not in dcp:
            errors.append("[R2/A-057] scr_draw_composite_portrait() must null-coalesce `(variable_struct_get(_c, \"morale\") ?? ...)`")

    prd = extract_fn_body(nem_src, "scr_pilot_resolve_destruction")
    if not prd or "is_player_commander" not in prd:
        errors.append("[R2/R3] scr_pilot_resolve_destruction() must guard `is_player_commander` against permanent KIA")


def check_a058(errors):
    gm_create = strip_gml(read_text("objects/obj_GameManager/Create_0.gml"), keep_strings=True)
    hq_draw = strip_gml(read_text("objects/obj_HQTerminal/Draw_64.gml"), keep_strings=True)
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)

    # 1. GameManager pending_sector_defense gate
    if not re.search(
        r"is_undefined\(pending_sector_defense\)\s*&&\s*has_completed_prologue\s*&&\s*current_turn\s*>=\s*4\s*&&\s*array_length\(inventory\.deployable_mechs\)\s*>=\s*2",
        gm_create,
    ):
        errors.append("[A-058] obj_GameManager/Create_0.gml pending_sector_defense must require `current_turn >= 4 && array_length(inventory.deployable_mechs) >= 2`")

    # 2. HQTerminal Draw_64 sets is_sector_defense: true while preserving mission_objective & is_smuggler_intercept
    m_sd = re.search(r"FRONTLINE COUNTER-OFFENSIVE ALERT!(.*?)>> DEFEND MANUALLY <<", hq_draw, re.S)
    if not m_sd:
        errors.append("[A-058] Could not locate pending_sector_defense modal in obj_HQTerminal/Draw_64.gml")
    else:
        sd = m_sd.group(1)
        for req in ("is_sector_defense: true", "mission_objective", "is_smuggler_intercept"):
            if req not in sd:
                errors.append(f"[A-058] pending_sector_defense active_combat_context missing `{req}`")

    # 3. BattleManager prunes unsynced ALLIED mechs, scales Era <= 1 SD hostiles to 3-5, removes units[8] hardcode
    if "_synced_allied_refs" not in bm_create:
        errors.append("[A-058] obj_BattleManager/Create_0.gml missing _synced_allied_refs phantom ALLIED pruning")
    if not re.search(r"clamp\([^;]+,\s*3\s*,\s*5\s*\)", bm_create):
        errors.append("[A-058] obj_BattleManager/Create_0.gml missing Era 0-1 Sector Defense 3-5 hostile cap `clamp(..., 3, 5)`")
    if "is_sector_defense" not in bm_create:
        errors.append("[A-058] obj_BattleManager/Create_0.gml missing is_sector_defense hostile scaling check")

    boss_fn = extract_fn_body(bm_create, "setup_apex_crisis_boss")
    if not boss_fn:
        errors.append("[A-058] setup_apex_crisis_boss() not found in obj_BattleManager/Create_0.gml")
    elif "units[8]" in boss_fn:
        errors.append("[A-058] setup_apex_crisis_boss() must NOT hardcode `units[8]` (breaks when phantom ALLIED mechs are pruned)")

    m_va = re.search(r'"VOID_ANOMALY"\s*\)\s*\{', bm_create)
    if not m_va:
        errors.append("[A-058] VOID_ANOMALY block not found in obj_BattleManager/Create_0.gml")
    else:
        va = extract_braced_from(bm_create, m_va.end() - 1)
        if "units[8]" in va:
            errors.append("[A-058] VOID_ANOMALY block must look up Apex Boss dynamically instead of indexing `units[8]`")
        if "apex_boss_ouroboros" not in va and "is_apex_boss" not in va:
            errors.append("[A-058] VOID_ANOMALY block missing dynamic Apex Boss lookup")


def check_a066(errors):
    bm_step = strip_gml(read_text("objects/obj_BattleManager/Step_0.gml"), keep_strings=True)
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)

    o_matches = list(re.finditer(r'keyboard_check_pressed\(\s*ord\(\s*"O"\s*\)\s*\)', bm_step))
    if len(o_matches) != 1:
        errors.append(f"[A-066] obj_BattleManager/Step_0.gml must have exactly 1 [O] Orbital Strike handler (found {len(o_matches)})")
    else:
        o_pos = o_matches[0].start()
        for gate_tok in ("deployment_deck_active", "show_help_modal", "show_settings_modal"):
            g_pos = bm_step.find(gate_tok)
            if g_pos == -1 or o_pos < g_pos:
                errors.append(f"[A-066] [O] Orbital Strike handler must appear AFTER `{gate_tok}` modal gate in Step_0.gml")
        hc_pos = bm_step.find("hover_c =")
        if hc_pos == -1 or o_pos < hc_pos:
            errors.append("[A-066] [O] Orbital Strike handler must appear AFTER hover_c/hover_r computation in Step_0.gml")
        o_line_block = bm_step[max(0, o_pos - 40) : o_pos + 320]
        for modal_guard in ("!show_settings_modal", "!show_help_modal", "!deployment_deck_active"):
            if modal_guard not in o_line_block:
                errors.append(f"[A-066] [O] Orbital Strike handler missing `{modal_guard}` guard")

    cfos = extract_fn_body(bm_create, "call_flagship_orbital_strike")
    if not cfos:
        errors.append("[A-066] call_flagship_orbital_strike() not found in obj_BattleManager/Create_0.gml")
    else:
        if "combat_fx" not in cfos or "spr_fx_explosion" not in cfos:
            errors.append("[A-066] call_flagship_orbital_strike() must push spr_fx_explosion particles to combat_fx")
        if "check_combat_resolution()" not in cfos:
            errors.append("[A-066] call_flagship_orbital_strike() must call check_combat_resolution()")


def check_r3_commander_only_roster(errors):
    gm_create = strip_gml(read_text("objects/obj_GameManager/Create_0.gml"), keep_strings=True)
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)
    bm_draw64 = strip_gml(read_text("objects/obj_BattleManager/Draw_64.gml"), keep_strings=True)

    # 1. GameManager starting roster_pilots = strictly 1 pilot (Player Commander)
    if not extract_fn_body(gm_create, "build_player_commander_roster_entry"):
        errors.append("[R3] obj_GameManager/Create_0.gml missing build_player_commander_roster_entry()")
    m_init_rp = re.search(r"roster_pilots\s*:\s*\[(.*?)\]", gm_create, re.S)
    if not m_init_rp:
        errors.append("[R3] Could not locate facilities.roster_pilots initializer in obj_GameManager/Create_0.gml")
    else:
        irp = m_init_rp.group(1)
        if "build_player_commander_roster_entry()" not in irp:
            errors.append("[R3] Initial facilities.roster_pilots must contain build_player_commander_roster_entry()")
        for forbidden in ("Lt. Marcus Vance", "Sgt. Sarah Cole", "pilot_terran_vance_starter", "pilot_terran_cole"):
            if forbidden in irp:
                errors.append(f"[R3] Starting facilities.roster_pilots still pre-populates `{forbidden}`")

    rcs = extract_fn_body(gm_create, "reset_campaign_state")
    if not rcs:
        errors.append("[R3] reset_campaign_state() not found in obj_GameManager/Create_0.gml")
    else:
        m_rcs_rp = re.search(r"facilities\.roster_pilots\s*=\s*\[(.*?)\];", rcs, re.S)
        if not m_rcs_rp:
            errors.append("[R3] reset_campaign_state() facilities.roster_pilots assignment not found")
        else:
            rrp = m_rcs_rp.group(1)
            if "build_player_commander_roster_entry()" not in rrp:
                errors.append("[R3] reset_campaign_state() roster_pilots must initialize strictly with build_player_commander_roster_entry()")
            for forbidden in ("Lt. Marcus Vance", "Sgt. Sarah Cole", "pilot_terran_vance_starter", "pilot_terran_cole"):
                if forbidden in rrp:
                    errors.append(f"[R3] reset_campaign_state() roster_pilots still pre-populates `{forbidden}`")

    # 2. Prologue initial pirate battle spawns ONLY ALLIED_0 (no ALLIED_1)
    m_prol = re.search(r"if\s*\([^\n]*variable_struct_exists\s*\(\s*_combat_ctx\s*,\s*\"is_prologue\"\s*\)\s*&&\s*_combat_ctx\.is_prologue\s*\)\s*\{", bm_create)
    if not m_prol:
        errors.append("[R3] Could not locate is_prologue override block in obj_BattleManager/Create_0.gml")
    else:
        prol_body = extract_braced_from(bm_create, m_prol.end() - 1)
        if '"ALLIED_0"' not in prol_body:
            errors.append("[R3] Prologue override missing ALLIED_0")
        if '"ALLIED_1"' in prol_body or "DEFENSE-01" in prol_body:
            errors.append("[R3] Prologue override must spawn ONLY ALLIED_0 (remove ALLIED_1 / DEFENSE-01)")

    if '"VANGUARD-1"' in bm_draw64:
        errors.append("[R3] obj_BattleManager/Draw_64.gml still contains hardcoded VANGUARD-1 fallback")

    # 3. Poaching protection for is_player_commander in NemesisManager & GameManager
    nem_mgr_create = strip_gml(read_text("objects/obj_NemesisManager/Create_0.gml"), keep_strings=True)
    m_poach = re.search(r"if\s*\([^\n]*pending_poaching_offer[^\n]*\)\s*\{", nem_mgr_create)
    if not m_poach:
        errors.append("[R3] Could not locate pilot poaching selection block in obj_NemesisManager/Create_0.gml")
    else:
        poach_body = extract_braced_from(nem_mgr_create, m_poach.end() - 1)
        if "is_player_commander" not in poach_body:
            errors.append("[R3] obj_NemesisManager/Create_0.gml poaching selection must skip/protect `is_player_commander`")

    rpo = extract_fn_body(gm_create, "resolve_poaching_offer")
    if not rpo:
        errors.append("[R3] resolve_poaching_offer() not found in obj_GameManager/Create_0.gml")
    elif "is_player_commander" not in rpo:
        errors.append("[R3] obj_GameManager/Create_0.gml resolve_poaching_offer() must protect `is_player_commander` from defection")

    # 4. Market Vance insertion/exclusion, nodes[0]/deployable_mechs clean, scr_pilot_ensure_stats rank preservation
    pmfn = extract_fn_body(gm_create, "populate_market_from_nemesis")
    if not pmfn:
        errors.append("[R3] populate_market_from_nemesis() not found in obj_GameManager/Create_0.gml")
    else:
        if "_vance_in_roster" not in pmfn or "pilot_terran_vance_starter" not in pmfn:
            errors.append("[R3] populate_market_from_nemesis() must insert/exclude `pilot_terran_vance_starter` via `_vance_in_roster`")

    m_node0 = re.search(r'id\s*:\s*"node_asteroid_c14"(.*?)\}', gm_create, re.S)
    if not m_node0 or "Lt. Marcus Vance" in m_node0.group(1):
        errors.append("[R3] nodes[0] (node_asteroid_c14) must not pre-assign Lt. Marcus Vance")
    m_dep_init = re.search(r"deployable_mechs\s*:\s*\[(.*?)\]", gm_create, re.S)
    if not m_dep_init or "Lt. Marcus Vance" in m_dep_init.group(1):
        errors.append("[R3] Initial inventory.deployable_mechs must not pre-assign Lt. Marcus Vance")

    nem_src = strip_gml(read_text("scripts/scr_nemesis_system/scr_nemesis_system.gml"), keep_strings=True)
    spes = extract_fn_body(nem_src, "scr_pilot_ensure_stats")
    if not spes:
        errors.append("[R3] scr_pilot_ensure_stats() not found in scr_nemesis_system.gml")
    else:
        if "is_player_commander" not in spes or '"Commander"' not in spes:
            errors.append("[R3] scr_pilot_ensure_stats() must preserve \"Commander\" rank for `is_player_commander`")


def check_r6_unified_hp_bar(errors):
    bm_create = strip_gml(read_text("objects/obj_BattleManager/Create_0.gml"), keep_strings=True)
    dbcs = extract_fn_body(bm_create, "draw_battle_cinematic_stage")
    if not dbcs:
        errors.append("[R6] draw_battle_cinematic_stage() not found in obj_BattleManager/Create_0.gml")
        return
    for old_tok in ('"HD"', '"TR"', '"LA"', '"RA"', '"LG"'):
        if old_tok in dbcs:
            errors.append(f"[R6] draw_battle_cinematic_stage() still contains 5-limb HP bar token {old_tok}")
    if dbcs.count('"HP: "') < 2:
        errors.append("[R6] draw_battle_cinematic_stage() must draw unified `HP: cur / max` bars for both Attacker and Defender")


def main():
    errors = []
    checks = [
        ("GML Hygiene (ASCII, brackets, c_cyan, [$)", check_hygiene),
        ("A-050 Selected Chassis Preserved", check_a050),
        ("A-051 Stage 1 Joint Welding Single-Click", check_a051),
        ("A-054 Zero Bare show_toast() in Research", check_a054),
        ("A-063 Calibration & Crucible Modal Lock", check_a063),
        ("A-055 & A-056 torso<=0 & Destruction FX", check_a055_and_a056),
        ("A-057 Commander Silhouette Portrait", check_a057),
        ("A-058 Phantom ALLIED Prune & SD Gate/Scale", check_a058),
        ("A-066 Single Modal-Gated [O] Orbital Strike", check_a066),
        ("R3 Commander-Only Starting Roster & Prologue", check_r3_commander_only_roster),
        ("R6 Unified Single Hull HP Bar", check_r6_unified_hp_bar),
    ]

    for label, fn in checks:
        before = len(errors)
        fn(errors)
        if len(errors) == before:
            print(f"[PASS] {label}")
        else:
            print(f"[FAIL] {label} ({len(errors) - before} issue(s))")

    if errors:
        print("\nP0 PLAYTEST FIXES (A-050..A-066) REGRESSION SUITE FAILED:")
        for e in errors:
            print("  -", e)
        sys.exit(1)

    print("\nALL P0 PLAYTEST FIXES (A-050, A-051, A-054, A-055, A-056, A-057, A-058, A-063, A-066) VERIFIED: 100% PASS")


if __name__ == "__main__":
    main()
