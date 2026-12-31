"""Verification suite for A-199 (QA slice fixes) and A-200 (research_system save normalization, wp_beam_lance primary/melee/SD parity, and alloy barrel sockets)."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check_latin1_and_delimiters(rel_path: str) -> None:
    text = (ROOT / rel_path).read_text(encoding="latin-1")
    for i, ch in enumerate(text):
        assert ord(ch) <= 255, f"{rel_path}: non-latin1 char at offset {i}: {ord(ch)}"
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    n = len(text)
    i = 0
    in_line_comment = False
    in_block_comment = False
    in_str = False
    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue
        if in_block_comment:
            if ch == "*" and nxt == "/":
                in_block_comment = False
                i += 2
                continue
            i += 1
            continue
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
            continue
        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if ch == "/" and nxt == "*":
            in_block_comment = True
            i += 2
            continue
        if ch == '"':
            in_str = True
            i += 1
            continue
        if ch in "([{":
            stack.append(ch)
        elif ch in ")]}":
            assert stack and stack[-1] == pairs[ch], f"{rel_path}: mismatched {ch} at offset {i}"
            stack.pop()
        i += 1
    assert not stack, f"{rel_path}: unclosed delimiters {stack}"


def main() -> None:
    edited_gml = [
        "scripts/scr_save_system/scr_save_system.gml",
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    save_gml = (ROOT / "scripts/scr_save_system/scr_save_system.gml").read_text(encoding="latin-1")
    tech_gml = (ROOT / "scripts/scr_research_tree_system/scr_research_tree_system.gml").read_text(encoding="latin-1")
    ms_gml = (ROOT / "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml").read_text(encoding="latin-1")

    # 1. scr_load_game() research_system normalization uses real keys (slots, active_category, selected_tech_id)
    load_start = save_gml.index("function scr_load_game(")
    load_end = save_gml.index("function scr_save_get_slot_meta(", load_start)
    load_blk = save_gml[load_start:load_end]
    assert "research_system.active_slots" not in load_blk, "scr_load_game() must not normalize nonexistent active_slots"
    assert "_rs.slots" in load_blk and "_rs.active_category" in load_blk and "_rs.selected_tech_id" in load_blk
    assert "scr_research_normalize_ui_tab" in load_blk
    assert 'variable_struct_exists(_rdb, _sel_tid)' in load_blk

    get_sys_start = tech_gml.index("function scr_research_get_system(")
    get_sys_end = tech_gml.index("function scr_research_get_tech_db(", get_sys_start)
    get_sys_blk = tech_gml[get_sys_start:get_sys_end]
    assert "selected_tech_id" in get_sys_blk and "scr_research_get_tech_db()" in get_sys_blk

    # 2. wp_beam_lance refit, combat primary vs melee, and SD sprite resolution
    refit_start = ms_gml.index("function scr_resolve_refit_weapon_part(")
    refit_end = ms_gml.index("function scr_resolve_refit_melee_trial_bonus(", refit_start)
    refit_blk = ms_gml[refit_start:refit_end]
    assert '"wp_beam_lance"' in refit_blk and "Plasma Beam Lance" in refit_blk

    cwe_start = ms_gml.index("function scr_resolve_combat_weapon_entry(")
    cwe_end = ms_gml.index("function scr_resolve_combat_weapons_list(", cwe_start)
    cwe_blk = ms_gml[cwe_start:cwe_end]
    assert '_slot_role = "AUTO"' in cwe_blk
    assert '_slot_role == "PRIMARY"' in cwe_blk and 'type: "ENERGY"' in cwe_blk and 'type: "MELEE"' in cwe_blk

    cwl_start = ms_gml.index("function scr_resolve_combat_weapons_list(")
    cwl_end = ms_gml.index("function scr_refit_missing_mw(", cwl_start)
    cwl_blk = ms_gml[cwl_start:cwl_end]
    assert '(_i == 0) ? "PRIMARY" : "MELEE"' in cwl_blk

    sd_start = ms_gml.index("function scr_resolve_sd_variant_sprite(")
    sd_end = ms_gml.index("function scr_sync_mech_sd_sprite(", sd_start)
    sd_blk = ms_gml[sd_start:sd_end]
    assert '_prim == "wp_beam_lance"' in sd_blk

    # 3. Alloy barrel sockets evaluated before generic chassis prefixes (aegis/colossus/stratos)
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_alloy = bs_blk.index('string_pos("alloy_adamantine", _sid)')
    pos_aegis = bs_blk.index('string_pos("aegis", _sid)')
    pos_stratos = bs_blk.index('string_pos("stratos", _sid)')
    pos_colossus = bs_blk.index('string_pos("colossus", _sid)')
    assert pos_alloy < pos_aegis and pos_alloy < pos_stratos and pos_alloy < pos_colossus, (
        "alloy_* barrel sockets must be evaluated before generic aegis/stratos/colossus prefixes"
    )

    print("PASS: A-199 QA slices & A-200 save normalization, wp_beam_lance, and alloy barrel sockets verified!")


if __name__ == "__main__":
    main()
