"""Verification suite for A-202 (Colossus SD variant/socket wiring & research preview lineage) and A-203 (Mech Builder & Hangar melee pricing, power/mass accounting, and refit reactor checks)."""

from pathlib import Path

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
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / edited_gml[0]).read_text(encoding="latin-1")
    tech_gml = (ROOT / edited_gml[1]).read_text(encoding="latin-1")
    hq_d = (ROOT / edited_gml[2]).read_text(encoding="latin-1")

    # A-202 (1): Colossus Rifle/MG fallback handles _gen == 2 -> mk2_assault and _gen >= 4 -> mk4_hyper_siege
    sd_start = ms_gml.index("function scr_resolve_sd_variant_sprite(")
    sd_end = ms_gml.index("function scr_sync_mech_sd_sprite(", sd_start)
    sd_blk = ms_gml[sd_start:sd_end]
    assert "spr_ms_colossus_mk2_assault" in sd_blk, "Colossus gen-2 fallback missing spr_ms_colossus_mk2_assault"
    assert "spr_ms_colossus_mk4_hyper_siege" in sd_blk, "Colossus gen-4 fallback missing spr_ms_colossus_mk4_hyper_siege"
    assert "spr_ms_colossus_mk3_heavy_refit" in sd_blk, "Colossus gen-3 fallback missing spr_ms_colossus_mk3_heavy_refit"

    # A-202 (2): wp_beam_lance checks lineage mk2_beam_lancer and spr_ms_colossus_mk2_beam_lancer before aegis fallback
    lance_idx = sd_blk.index('string_pos("lance", _mel)')
    lance_blk = sd_blk[lance_idx:lance_idx + 600]
    pos_col_lance = lance_blk.index("spr_ms_colossus_mk2_beam_lancer")
    pos_aegis_fb = lance_blk.index("_pick_sd(_slug,")
    assert pos_col_lance < pos_aegis_fb, "spr_ms_colossus_mk2_beam_lancer must run before _pick_sd aegis fallback"

    # A-202 (3): All 13 spr_ms_colossus_* SD barrel sockets precede generic colossus/pmc_02
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_col = bs_blk.index('string_pos("colossus", _sid)')
    col_variants = [
        "colossus_bastion",
        "colossus_era5_titan_singularity",
        "colossus_mk1_ripper_claw",
        "colossus_mk1_siege_cannon",
        "colossus_mk1_trench_sweeper",
        "colossus_mk2_assault",
        "colossus_mk2_beam_lancer",
        "colossus_mk2_heavy_cannon",
        "colossus_mk2_riot_enforcer",
        "colossus_mk3_heavy_refit",
        "colossus_mk3_siege_battery",
        "colossus_mk3_storm_breacher",
        "colossus_mk4_hyper_siege",
    ]
    for cv in col_variants:
        pos_cv = bs_blk.index(f'"{cv}"')
        assert pos_cv < pos_gen_col, f"{cv} barrel socket must precede generic colossus check"

    # A-202 (4): scr_research_resolve_node_sprite handles spr_ms_pmc_aegis_visor & Colossus Mk-IV / cannon / breacher
    res_start = tech_gml.index("function scr_research_resolve_node_sprite(")
    res_end = tech_gml.index("function scr_research_award_salvage_intel(", res_start)
    res_blk = tech_gml[res_start:res_end]
    assert '"spr_ms_pmc_aegis_visor"' in res_blk, "Missing spr_ms_pmc_aegis_visor lineage swap"
    assert "spr_ms_colossus_mk4_hyper_siege" in res_blk, "Missing Colossus Mk-IV preview fallback"

    # A-203 (1): Mech Builder uses real melee cost_cr, power_draw, and mass
    mb_start = hq_d.index("var _cur_mi_b = assembly_melee_idx")
    mb_end = hq_d.index("var _wclass =", mb_start)
    mb_blk = hq_d[mb_start:mb_end]
    assert "(assembly_melee_idx * 4000)" not in mb_blk, "Mech Builder must not use assembly_melee_idx * 4000"
    for req in ("_mel_pwr", "_mel_mass", "_mel_cost", "+ _mel_pwr", "+ _mel_mass", "+ _mel_cost"):
        assert req in mb_blk, f"Mech Builder missing melee accounting token: {req}"

    # A-203 (2): Hangar MEL: refit uses real melee pricing & reactor MW check, and scr_sync_mech_refit_fields syncs melee power/mass
    mel_refit_start = hq_d.index("// Refit 2: Melee Weapon")
    mel_refit_end = hq_d.index("// Refit 3:", mel_refit_start)
    mel_refit_blk = hq_d[mel_refit_start:mel_refit_end]
    assert "var _rf2_cost = (!_mel_custom && !_mel_at_max) ? 4000 : 0;" not in mel_refit_blk
    for req in ("scr_resolve_refit_melee_part(", "_rf2_pwr_ok", "_miss_mw2", "REACTOR OVERLOAD:", "scr_refit_missing_mw("):
        assert req in mel_refit_blk, f"Hangar MEL refit missing {req}"

    assert "function scr_resolve_refit_melee_part(" in ms_gml
    sync_start = ms_gml.index("function scr_sync_mech_refit_fields(")
    sync_end = ms_gml.index("function scr_get_sd_chassis_generation(", sync_start)
    sync_blk = ms_gml[sync_start:sync_end]
    for req in ("scr_resolve_refit_melee_part(", "_mel_pwr_delta", "_mel_mass_delta"):
        assert req in sync_blk, f"scr_sync_mech_refit_fields missing {req}"

    print("PASS: A-202 Colossus SD wiring/sockets/previews & A-203 melee pricing/power/mass checks verified!")


if __name__ == "__main__":
    main()
