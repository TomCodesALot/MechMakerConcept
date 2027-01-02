#!/usr/bin/env python3
"""
Regression tests for A-195 and A-196:
  - A-195:
      1) Decouple War Map movement (`move_hephaestus_to_sector`) from overwriting deep-space
         mining stationing (`Jovian Outer Sphere`, `Saturnian Outer Sphere`, `Deep Solar Frontier`),
         and normalize `jump_hephaestus_sphere`, `ensure_flagship_nav_fields`, and
         `reset_campaign_state` to canonical sphere names (`Earth Sphere`, `Asteroid Belt`, `Martian Sphere`)
         while checking `flagship.current_sector_id` in `flagship_is_in_theater`.
      2) `is_node_in_hephaestus_sphere` matches `"mars & asteroids"` to both `"martian sphere"` and
         `"asteroid belt"`, and `"space"` / `"space & colonies"` to `"asteroid belt"` / `"earth sphere"`.
      3) Turn-1 Mining UX: `seed_node_surface_deposit` seeds `UNCLAIMED` nodes at init and
         `reset_campaign_state`; `can_extract_node` uses `"DEPLETED - 1T"` instead of `"EMPTY"`;
         `Draw_64.gml` hides the `MARS` mining filter tab until `mars_unlocked`.
  - A-196:
      1) `assault_mining_node(_node_idx, false)` sets `_node.status = "ACTIVE_MINING"` (not `"UNCLAIMED"`),
         `Draw_64.gml` gates `[RECALL]` vs `[DEPLOY]` on `_has_esc_disp`, and
         `evaluate_rival_corporations_turn` protects `_has_p_escort || _has_p_claim` via `pending_raid`.
      2) `can_extract_node` blocks same-turn re-extraction when `extracted_today` is true, and
         `extract_node_storage` marks `escort_bonus_used = true` when paying the +35% escort bonus.
  - Also verifies pure ASCII/Latin-1 (ord <= 255) and balanced braces/parens on modified GML files.
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_latin1_and_balance(rel_path, errors):
    txt = read_text(rel_path)
    bad = [(i + 1, ch, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    if bad:
        errors.append(f"{rel_path}: non-Latin1 chars at {bad[:5]}")

    i = 0
    n = len(txt)
    brace = 0
    paren = 0
    in_str = False
    in_line_cmt = False
    in_blk_cmt = False
    while i < n:
        ch = txt[i]
        nxt = txt[i + 1] if i + 1 < n else ""
        if in_line_cmt:
            if ch == "\n":
                in_line_cmt = False
        elif in_blk_cmt:
            if ch == "*" and nxt == "/":
                in_blk_cmt = False
                i += 1
        elif in_str:
            if ch == "\\" and nxt:
                i += 1
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line_cmt = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_blk_cmt = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                brace += 1
            elif ch == "}":
                brace -= 1
            elif ch == "(":
                paren += 1
            elif ch == ")":
                paren -= 1
        i += 1
    if brace != 0 or paren != 0:
        errors.append(f"{rel_path}: unbalanced delimiters brace={brace}, paren={paren}")


def extract_gml_function_body(src, fn_name):
    m = re.search(rf"{re.escape(fn_name)}\s*=\s*function\([^)]*\)\s*\{{([\s\S]*?)\n\}};", src)
    return m.group(1) if m else ""


def main():
    errors = []

    for gf in (
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ):
        check_latin1_and_balance(gf, errors)

    gm = read_text("objects/obj_GameManager/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-195 (1): War Map vs Mining Sphere decoupling & canonical normalization
    th_fn = extract_gml_function_body(gm, "flagship_is_in_theater")
    if "current_sector_id" not in th_fn or "scr_territory_get" not in th_fn:
        errors.append("A-195: flagship_is_in_theater() must inspect flagship.current_sector_id region")

    nav_fn = extract_gml_function_body(gm, "ensure_flagship_nav_fields")
    for tok in ('"Earth Sphere"', '"Asteroid Belt"', '"Martian Sphere"'):
        if tok not in nav_fn:
            errors.append(f"A-195: ensure_flagship_nav_fields() must normalize legacy sphere to {tok}")

    mv_fn = extract_gml_function_body(gm, "move_hephaestus_to_sector")
    if "Jovian Outer Sphere" not in mv_fn or "Saturnian Outer Sphere" not in mv_fn or "Deep Solar Frontier" not in mv_fn:
        errors.append("A-195: move_hephaestus_to_sector() must preserve deep-space mining stationing")
    if 'current_sphere = "Space & Colonies"' in mv_fn or 'current_sphere = "Mars & Asteroids"' in mv_fn:
        errors.append("A-195: move_hephaestus_to_sector() must not write non-canonical War Map strings to current_sphere")

    jmp_fn = extract_gml_function_body(gm, "jump_hephaestus_sphere")
    if '"Asteroid Belt"' not in jmp_fn or '"Martian Sphere"' not in jmp_fn:
        errors.append("A-195: jump_hephaestus_sphere() must map SPACE/MARS to canonical mining spheres")

    rst_fn = extract_gml_function_body(gm, "reset_campaign_state")
    if 'flagship.current_sphere = "Earth Sphere";' not in rst_fn:
        errors.append("A-195: reset_campaign_state() must initialize flagship.current_sphere to Earth Sphere")

    # A-195 (2): is_node_in_hephaestus_sphere Mars+Asteroids & Space+Earth matching
    sph_fn = extract_gml_function_body(gm, "is_node_in_hephaestus_sphere")
    if '"mars & asteroids"' not in sph_fn or '"asteroid belt"' not in sph_fn:
        errors.append("A-195: is_node_in_hephaestus_sphere() must match mars & asteroids to martian sphere and asteroid belt")

    # A-195 (3): Turn-1 surface ore deposit, DEPLETED - 1T badge, and MARS tab gate
    seed_fn = extract_gml_function_body(gm, "seed_node_surface_deposit")
    if not seed_fn or "yield_rate_primary" not in seed_fn:
        errors.append("A-195: seed_node_surface_deposit() missing or incomplete")
    if gm.count("seed_node_surface_deposit(") < 2:
        errors.append("A-195: seed_node_surface_deposit() must be called at init and reset_campaign_state()")

    can_fn = extract_gml_function_body(gm, "can_extract_node")
    if '"DEPLETED - 1T"' not in can_fn or '"EMPTY"' in can_fn:
        errors.append("A-195: can_extract_node() must use DEPLETED - 1T instead of EMPTY")

    if "if (_mars_rev_m)" not in hq_d or 'mining_sphere_filter == "Martian Sphere"' not in hq_d:
        errors.append("A-195: Draw_64.gml must hide MARS mining filter tab until mars_unlocked")

    # A-196 (1): assault_mining_node ACTIVE_MINING, [DEPLOY] vs [RECALL], and rival lockout
    asn_fn = extract_gml_function_body(gm, "assault_mining_node")
    if '_node.owner_id = "player";' not in asn_fn:
        errors.append("A-196: assault_mining_node() missing player owner_id on capture")
    cap_blk = asn_fn.split("} else if (_atk_pwr >= _def_pwr * 0.85)")[0]
    if '"ACTIVE_MINING"' not in cap_blk or '"UNCLAIMED"' in cap_blk:
        errors.append("A-196: assault_mining_node() capture branch must set status = ACTIVE_MINING instead of UNCLAIMED")

    if 'var _dep_lbl_m = _has_esc_disp ? "[RECALL]" : "[DEPLOY]";' not in hq_d or "if (_has_esc_disp) {\n                    _gm_mn.recall_from_node(_master_idx);" not in hq_d:
        errors.append("A-196: Draw_64.gml must gate [RECALL] vs [DEPLOY] on _has_esc_disp")

    eval_fn = extract_gml_function_body(gm, "evaluate_rival_corporations_turn")
    if "_has_p_claim" not in eval_fn or "if (_has_p_escort || _has_p_claim)" not in eval_fn:
        errors.append("A-196: evaluate_rival_corporations_turn() must protect player ACTIVE_MINING claims with pending_raid")

    # A-196 (2): Escort extraction double-dip guard
    if "_ext_today" not in can_fn or "if (_ext_today)" not in can_fn:
        errors.append("A-196: can_extract_node() must block re-extraction when extracted_today is true")
    ext_fn = extract_gml_function_body(gm, "extract_node_storage")
    if ext_fn.count("_node.escort_bonus_used = true;") < 2:
        errors.append("A-196: extract_node_storage() must set escort_bonus_used = true on +35% escort bonus payout too")

    if errors:
        print("FAIL:")
        for e in errors:
            print(" -", e)
        return 1

    print("PASS: A-195 (Mining Sphere Decoupling & Turn-1 UX) and A-196 (Captured Node & Escort Double-Dip Guards) verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
