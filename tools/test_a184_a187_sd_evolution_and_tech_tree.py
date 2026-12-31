"""Verification suite for A-184 (SD Chassis Evolution & Live Refit) and A-187 (Era-Column Tech Research Tree Grid)."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check_latin1_and_delimiters(rel_path: str) -> None:
    text = (ROOT / rel_path).read_text(encoding="latin-1")
    for i, ch in enumerate(text):
        assert ord(ch) <= 255, f"{rel_path}: non-latin1 char at offset {i}: {ord(ch)}"
    # Track balanced (), [], {} ignoring string literals and comments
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
    edited_files = [
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
    ]
    for rel in edited_files:
        check_latin1_and_delimiters(rel)

    tech_gml = (ROOT / "scripts/scr_research_tree_system/scr_research_tree_system.gml").read_text(encoding="latin-1")
    draw_ms_gml = (ROOT / "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml").read_text(encoding="latin-1")
    gm_gml = (ROOT / "objects/obj_GameManager/Create_0.gml").read_text(encoding="latin-1")
    hq_create = (ROOT / "objects/obj_HQTerminal/Create_0.gml").read_text(encoding="latin-1")
    hq_draw = (ROOT / "objects/obj_HQTerminal/Draw_64.gml").read_text(encoding="latin-1")
    bm_create = (ROOT / "objects/obj_BattleManager/Create_0.gml").read_text(encoding="latin-1")
    save_gml = (ROOT / "scripts/scr_save_system/scr_save_system.gml").read_text(encoding="latin-1")

    # A-187: 6 locked tabs, single research slot, all 10 SD branches + 4 Chassis Evolution milestones
    for tab_id in [
        "ARMAMENTS",
        "ORDNANCE",
        "CHASSIS",
        "REACTORS_FORGE",
        "FABRICATION",
        "ERA5_SINGULARITY",
    ]:
        assert f'"{tab_id}"' in tech_gml, f"Missing UI tab {tab_id} in scr_research_tree_system.gml"

    assert "max_slots: 1" in tech_gml, "Single research slot must be enforced"
    assert "scr_research_normalize_ui_tab" in tech_gml
    assert "scr_research_resolve_node_sprite" in tech_gml
    assert "ERA 1: FOUNDATION" in tech_gml and "ERA 5: SINGULARITY" in tech_gml
    assert "req_forge_tier" in tech_gml and "get_forge_upgrade_tier" in tech_gml

    required_tech_ids = [
        "tech_arm_ripper_claw",
        "tech_arm_hyper_claw",
        "tech_arm_beam_lance",
        "tech_arm_trench_shotgun",
        "tech_arm_scatter_lord",
        "tech_arm_heavy_axe",
        "tech_arm_sovereign_glaive",
        "tech_ord_howitzer_150",
        "tech_ord_hyper_siege",
        "tech_ord_saturation_barrage",
        "tech_mob_orbital_vernier",
        "tech_mob_recon_optics",
        "tech_evo_mk2_refit",
        "tech_evo_mk3_modernization",
        "tech_evo_mk4_apex",
        "tech_evo_era5_singularity",
        "tech_era5_forbidden_gateway",
        "tech_era5_singularity_funnels",
        "tech_era5_nova_obliterator",
        "tech_era5_tachyon_wings",
        "tech_era5_hephaestus_prime",
    ]
    for tid in required_tech_ids:
        assert tid in tech_gml, f"Missing tech node {tid}"

    # Verify all referenced SD sprites in scr_research_tree_system.gml and scr_draw_animated_mobile_suit.gml exist on disk
    yyp_text = (ROOT / "MechMakerConcept.yyp").read_text(encoding="latin-1")
    for src_name, src_txt in [("scr_research_tree_system.gml", tech_gml), ("scr_draw_animated_mobile_suit.gml", draw_ms_gml)]:
        for spr in set(re.findall(r"spr_ms_(?:aegis|colossus|stratos|alloy|pmc)_[a-z0-9_]+", src_txt)):
            # Exclude dynamic prefix concatenation stems like spr_ms_aegis_
            if spr.endswith("_"):
                continue
            assert f'"{spr}"' in yyp_text, f"{src_name}: sprite {spr} not registered in MechMakerConcept.yyp"

    # A-184: Deterministic SD evolution, subtle tint, Factory Paint toggle, live fleet refit + builder parity
    assert "function scr_get_sd_chassis_generation" in draw_ms_gml
    assert "function scr_resolve_sd_variant_sprite" in draw_ms_gml
    assert "function scr_sync_mech_sd_sprite" in draw_ms_gml
    assert "merge_color(c_white, _tint, 0.32)" in draw_ms_gml
    assert "paint_factory" in hq_create and "Factory Paint" in hq_create
    assert "get_builder_primary_weapons = function" in gm_gml
    assert "get_builder_melee_weapons = function" in gm_gml
    assert "scr_resolve_sd_variant_sprite" in gm_gml
    assert "scr_resolve_sd_variant_sprite" in hq_draw
    assert "FINISH: FACTORY PAINT" in hq_draw and "BST:" in hq_draw
    assert "scr_resolve_sd_variant_sprite" in bm_create and "paint_factory" in bm_create
    assert "scr_sync_mech_sd_sprite" in save_gml and "scr_research_normalize_ui_tab" in save_gml

    print("PASS: A-184 SD evolution/refit & A-187 Era-Column Tech Research Tree checks passed!")


if __name__ == "__main__":
    main()
