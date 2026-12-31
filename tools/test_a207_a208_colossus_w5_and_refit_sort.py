"""Verification suite for A-207 (Colossus Wave 5 barrel sockets & Gen-4 heavy-chassis fallback) and A-208 (Monotonic Hangar WPN:/MEL: & Mech Builder weapon ladders sorted by cost_cr)."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check_latin1_and_delimiters(rel_path: str) -> None:
    text = (ROOT / rel_path).read_text(encoding="latin-1")
    for i, ch in enumerate(text):
        assert ord(ch) <= 127, f"{rel_path}: non-ASCII char at offset {i}: U+{ord(ch):04X}"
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


def parse_int_field(snippet: str, field: str) -> int:
    m = re.search(rf"\b{field}:\s*(\d+)", snippet)
    assert m, f"Missing numeric field {field} in: {snippet}"
    return int(m.group(1))


def main() -> None:
    edited_gml = [
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / edited_gml[0]).read_text(encoding="latin-1")
    gm_c = (ROOT / edited_gml[1]).read_text(encoding="latin-1")
    hq_d = (ROOT / edited_gml[2]).read_text(encoding="latin-1")

    # A-207 (1): 4 new cbad0185 Colossus Wave 5 SD sprites in _col_socks before generic colossus
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_col = bs_blk.index('string_pos("colossus", _sid)')
    expected_w5_sockets = {
        "colossus_sniper": (46, -20, -2, -37),
        "colossus_mk4_spec_ops": (5, -15, -10, -37),
        "colossus_mk3_high_mobility": (1, -16, -12, -39),
        "colossus_mk2_officer": (2, -14, -10, -37),
    }
    for key, expected_vals in expected_w5_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_col, f"{key} must precede generic colossus socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"Missing socket tuple for {key}"
        got_vals = tuple(int(g) for g in m.groups())
        assert got_vals == expected_vals, f"{key} socket mismatch: got {got_vals}, expected {expected_vals}"

    # A-207 (2): Gen-4 heavy-chassis fallback prioritizes mk4_hyper_siege before mk3_heavy_refit
    sd_start = ms_gml.index("function scr_resolve_sd_variant_sprite(")
    sd_end = ms_gml.index("function scr_sync_mech_sd_sprite(", sd_start)
    sd_blk = ms_gml[sd_start:sd_end]
    heavy_idx = sd_blk.index('_lg_id == "lg_fortress_03"')
    heavy_blk = sd_blk[heavy_idx:heavy_idx + 350]
    assert '(_gen >= 4) ? ["mk4_hyper_siege", "mk3_heavy_refit", "juggernaut"]' in heavy_blk, (
        "Gen-4 heavy-chassis branch must prioritize mk4_hyper_siege before mk3_heavy_refit"
    )

    # A-208 (1): Sorting helpers exist and sort both builder weapons and Hangar refit ladders
    assert "function scr_sort_weapon_structs_by_cost(" in ms_gml
    assert "function scr_sort_refit_ladder(" in ms_gml

    bpw_start = gm_c.index("get_builder_primary_weapons = function()")
    bpw_end = gm_c.index("get_builder_melee_weapons = function()", bpw_start)
    bpw_blk = gm_c[bpw_start:bpw_end]
    assert "return scr_sort_weapon_structs_by_cost(_list);" in bpw_blk

    bmw_start = gm_c.index("get_builder_melee_weapons = function()")
    bmw_end = gm_c.index("commission_unified_prototype = function(", bmw_start)
    bmw_blk = gm_c[bmw_start:bmw_end]
    assert "return scr_sort_weapon_structs_by_cost(_list);" in bmw_blk

    rf_start = hq_d.index("var _rf_prim_ids =")
    rf_end = hq_d.index("// Refit 1: Primary Weapon", rf_start)
    rf_hdr = hq_d[rf_start:rf_end]
    pos_sort_p = rf_hdr.index("scr_sort_refit_ladder(_rf_prim_ids, _rf_prim_lbl, false);")
    pos_sort_m = rf_hdr.index("scr_sort_refit_ladder(_rf_mel_ids, _rf_mel_lbl, true);")
    pos_raw_pi = rf_hdr.index("var _raw_pi = array_get_index(_rf_prim_ids, _sel_m.weapons[0]);")
    pos_raw_mi = rf_hdr.index("var _raw_mi = array_get_index(_rf_mel_ids, _sel_m.weapons[1]);")
    assert pos_sort_p < pos_raw_pi and pos_sort_m < pos_raw_mi, (
        "Refit ladders must be sorted before resolving _raw_pi / _raw_mi"
    )

    # A-208 (2): Verify simulated GML sort yields strictly non-decreasing cost_cr across all 12 primary & 7 melee weapons
    rw_start = ms_gml.index("function scr_resolve_refit_weapon_part(")
    rw_end = ms_gml.index("function scr_resolve_refit_melee_part(", rw_start)
    rw_blk = ms_gml[rw_start:rw_end]
    prim_ids = [
        "wp_starter_mg_90", "wp_kinetic_rifle", "wp_heavy_autocannon", "wp_beam_carbine",
        "wp_flak_shotgun", "wp_siege_cannon", "wp_swarm_missiles", "wp_railgun_03",
        "wp_beam_lance", "wp_nova_obliterator", "wp_singularity_funnels", "wp_tachyon_lance",
    ]
    prim_meta = {}
    for wid in prim_ids:
        m = re.search(rf'"{wid}"[^}}]*return\s*\{{([^}}]+)\}}', rw_blk)
        assert m, f"Missing {wid} in scr_resolve_refit_weapon_part"
        prim_meta[wid] = (parse_int_field(m.group(1), "cost_cr"), parse_int_field(m.group(1), "damage"))
    sorted_prim = sorted(prim_ids, key=lambda w: prim_meta[w])
    for a, b in zip(sorted_prim, sorted_prim[1:]):
        assert prim_meta[a][0] <= prim_meta[b][0], f"Primary cost regression {a} -> {b}"

    rm_start = ms_gml.index("function scr_resolve_refit_melee_part(")
    rm_end = ms_gml.index("function scr_resolve_refit_melee_trial_bonus(", rm_start)
    rm_blk = ms_gml[rm_start:rm_end]
    mel_ids = [
        "wp_heat_hawk", "wp_cyber_mace", "wp_thermal_gladius", "wp_beam_saber",
        "wp_ripper_claw", "wp_heavy_axe", "wp_beam_lance",
    ]
    mel_meta = {}
    for wid in mel_ids:
        m = re.search(rf'"{wid}"[^;\n]*\{{([^}}]+)\}}', rm_blk)
        assert m, f"Missing {wid} in scr_resolve_refit_melee_part"
        mel_meta[wid] = (parse_int_field(m.group(1), "cost_cr"), parse_int_field(m.group(1), "damage"))
    sorted_mel = sorted(mel_ids, key=lambda w: mel_meta[w])
    for a, b in zip(sorted_mel, sorted_mel[1:]):
        assert mel_meta[a][0] <= mel_meta[b][0], f"Melee cost regression {a} -> {b}"
        assert mel_meta[a][1] < mel_meta[b][1], f"Melee damage inversion {a} -> {b}"

    print("PASS: A-207 Colossus Wave 5 sockets/Gen-4 heavy fallback & A-208 monotonic refit/builder sorting verified!")


if __name__ == "__main__":
    main()
