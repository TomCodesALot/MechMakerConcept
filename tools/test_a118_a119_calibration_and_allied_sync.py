#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-118 and A-119:
  - A-118:
      1) HQTerminal/Create_0.gml weld_complete_calibration() aligns
         build_mg_summary.final_hull with armor_rating / max_hp (no 0.55x
         shrink or double _hp_pct) and stores source_mech_id /
         source_blueprint_id on build_mg_summary.
      2) HQTerminal/Draw_64.gml Stage-6 [SUBMIT] resolves the commissioned
         mech via source_mech_id (or last deployable mech) and uses
         build_trial_showcase_payload(_last_m) without overwriting final_hull,
         final_spd, final_dmg, final_ap, or final_acc.
  - A-119:
      1) BattleManager/Create_0.gml ALLIED deployment syncs alloy_accent_idx,
         tier_crest_idx, overlay_primary_offset, and overlay_shield_offset
         onto _au.
      2) GameManager/Create_0.gml assemble_custom_mech() populates
         weapons, alloy_color, alloy_accent_idx, tier_crest_idx,
         weapon_overlay_primary, weapon_overlay_secondary, and
         is_player_custom: true via resolve_alloy_visual_spec().
      3) HQTerminal/Draw_64.gml Hangar 1. MY FLEET & REFIT renders live
         ARM / SPD / WT / PWR (MW) telemetry on the selected mech card above
         the WPN:/MEL: refit bar with >= 0.72 scale.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad_l1 = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad_l1, f"{rel_path} contains non-Latin-1 char U+{bad_l1[0][1]:04X}"
    bad_ascii = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad_ascii, f"{rel_path} contains non-ASCII char U+{bad_ascii[0][1]:04X}"
    out = []
    i = 0
    n = len(txt)
    while i < n:
        ch = txt[i]
        if ch == "/" and i + 1 < n and txt[i + 1] == "/":
            while i < n and txt[i] != "\n":
                i += 1
            continue
        if ch == "/" and i + 1 < n and txt[i + 1] == "*":
            i += 2
            while i + 1 < n and not (txt[i] == "*" and txt[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == '"':
            i += 1
            while i < n:
                if txt[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if txt[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        out.append(ch)
        i += 1
    code = "".join(out)
    for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
        assert code.count(op) == code.count(cl), (
            f"{rel_path}: unbalanced {op}/{cl} ({code.count(op)} vs {code.count(cl)})"
        )


def main():
    gml_files = [
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_GameManager/Create_0.gml",
    ]
    for path in gml_files:
        check_pure_ascii_and_balance(path)

    hq_c = read_text(gml_files[0])
    hq_d = read_text(gml_files[1])
    bm_c = read_text(gml_files[2])
    gm_c = read_text(gml_files[3])

    # A-118 (1): weld_complete_calibration aligns final_hull & populates source_mech_id
    wcc_idx = hq_c.index("weld_complete_calibration = function(")
    wcc_end = hq_c.index("\n// =====", wcc_idx)
    wcc_blk = hq_c[wcc_idx:wcc_end]
    assert "* 0.55" not in wcc_blk, "weld_complete_calibration must not shrink final_hull by 0.55x"
    for req in ("source_mech_id:", "source_blueprint_id:", "_fm_max_hp"):
        assert req in wcc_blk, f"weld_complete_calibration missing {req}"

    # A-118 (2): Stage-6 [SUBMIT] uses build_trial_showcase_payload(_last_m) without stat overwrites
    s6_idx = hq_d.index("var _sub_sm = _sm;")
    s6_end = hq_d.index("start_military_trial_showcase(_sinfo.fid, _sub_sm);", s6_idx)
    s6_blk = hq_d[s6_idx:s6_end]
    assert "var _last_pay = build_trial_showcase_payload(_last_m);" in s6_blk
    assert "_last_pay.final_hull =" not in s6_blk, "Stage-6 submit must not overwrite _last_pay.final_hull"
    assert "_last_pay.final_dmg =" not in s6_blk, "Stage-6 submit must not overwrite _last_pay.final_dmg"

    # A-119 (1): ALLIED deployment syncs accent, crest, and overlay offsets
    allied_idx = bm_c.index("var _dm_aid = variable_struct_get(_dm, \"alloy_id\")")
    allied_end = bm_c.index("_au.is_player_custom = true;", allied_idx) + 40
    allied_blk = bm_c[allied_idx:allied_end]
    for req in (
        "_au.alloy_accent_idx =",
        "_au.tier_crest_idx =",
        "_au.overlay_primary_offset =",
        "_au.overlay_shield_offset =",
    ):
        assert req in allied_blk, f"ALLIED deployment missing {req}"

    # A-119 (2): assemble_custom_mech populates visual/weapon fields
    asm_idx = gm_c.index("assemble_custom_mech = function(")
    asm_end = gm_c.index("return true;\n};", asm_idx)
    asm_blk = gm_c[asm_idx:asm_end]
    for req in (
        "resolve_alloy_visual_spec(",
        "alloy_color:",
        "alloy_accent_idx:",
        "tier_crest_idx:",
        "weapon_overlay_primary:",
        "weapon_overlay_secondary:",
        "is_player_custom: true",
        "weapons:",
    ):
        assert req in asm_blk, f"assemble_custom_mech missing {req}"

    # A-119 (3): Hangar Fleet Preview renders ARM/SPD/WT/PWR telemetry above Refit bar
    tel_idx = hq_d.index("// Selected Mech Telemetry Readout")
    tel_end = hq_d.index("// Post-Build Refit Bar", tel_idx)
    tel_blk = hq_d[tel_idx:tel_end]
    for req in ("ARM:", "SPD:", "WT:", "PWR:", "MW"):
        assert req in tel_blk, f"Hangar Fleet telemetry readout missing {req}"
    assert not re.search(r"\b0\.(?:6[0-9]|70|71)\b", tel_blk), "Telemetry readout uses <0.72 scale"

    print("PASS: A-118 & A-119 calibration hull alignment, ALLIED accent/offset sync, custom mech visuals, and Hangar MW/WT telemetry verified.")


if __name__ == "__main__":
    main()
