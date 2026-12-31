"""Verification suite for A-209 (Colossus Wave 6 barrel sockets & juggernaut fallback) and A-210 (Monotonic melee cost/builder/combat/trial ladder)."""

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
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / edited_gml[0]).read_text(encoding="latin-1")
    gm_c = (ROOT / edited_gml[1]).read_text(encoding="latin-1")

    # A-209 (1): 4 new c7dde2d6 Colossus Wave 6 SD sprites in _col_socks before generic colossus
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_col = bs_blk.index('string_pos("colossus", _sid)')
    expected_w6_sockets = {
        "colossus_commander": (11, -13, -12, -37),
        "colossus_juggernaut": (0, -13, -14, -37),
        "colossus_recon": (-3, -11, -14, -37),
        "colossus_ghost": (-6, -15, -16, -38),
    }
    for key, expected_vals in expected_w6_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_col, f"{key} must precede generic colossus socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"Missing socket tuple for {key}"
        got_vals = tuple(int(g) for g in m.groups())
        assert got_vals == expected_vals, f"{key} socket mismatch: got {got_vals}, expected {expected_vals}"

    # A-209 (2): scr_resolve_sd_variant_sprite prioritizes juggernaut on lg_titan_03 / heavy armor at Era 1-2
    sd_start = ms_gml.index("function scr_resolve_sd_variant_sprite(")
    sd_end = ms_gml.index("function scr_sync_mech_sd_sprite(", sd_start)
    sd_blk = ms_gml[sd_start:sd_end]
    heavy_idx = sd_blk.index('_lg_id == "lg_fortress_03"')
    heavy_blk = sd_blk[heavy_idx:heavy_idx + 450]
    assert "_prefer_jugg" in heavy_blk, "Missing _prefer_jugg check in heavy-chassis branch"
    assert '_prefer_jugg ? ["juggernaut", "mk2_riot_enforcer", "bastion"]' in heavy_blk, (
        "Era 1-2 heavy-chassis branch must prioritize juggernaut when _prefer_jugg is true"
    )

    # A-210: All 7 melee weapons strictly monotonic across cost_cr, builder damage, combat damage, and trial bonus
    mel_order = [
        "wp_heat_hawk",
        "wp_cyber_mace",
        "wp_thermal_gladius",
        "wp_beam_saber",
        "wp_ripper_claw",
        "wp_heavy_axe",
        "wp_beam_lance",
    ]

    bmw_start = gm_c.index("get_builder_melee_weapons = function()")
    bmw_end = gm_c.index("commission_unified_prototype = function(", bmw_start)
    bmw_blk = gm_c[bmw_start:bmw_end]

    rm_start = ms_gml.index("function scr_resolve_refit_melee_part(")
    rm_end = ms_gml.index("function scr_resolve_refit_melee_trial_bonus(", rm_start)
    rm_blk = ms_gml[rm_start:rm_end]

    tb_start = ms_gml.index("function scr_resolve_refit_melee_trial_bonus(")
    tb_end = ms_gml.index("function scr_sort_weapon_structs_by_cost(", tb_start)
    tb_blk = ms_gml[tb_start:tb_end]

    cw_start = ms_gml.index("function scr_resolve_combat_weapon_entry(")
    cw_end = ms_gml.index("function scr_resolve_combat_weapons_list(", cw_start)
    cw_blk = ms_gml[cw_start:cw_end]

    stats = []
    for wid in mel_order:
        m_rm = re.search(rf'"{wid}"[^;\n]*\{{([^}}]+)\}}', rm_blk)
        assert m_rm, f"Missing {wid} in scr_resolve_refit_melee_part"
        rm_s = m_rm.group(1)

        m_bm = re.search(rf'id:\s*"{wid}"[^}}]*', bmw_blk)
        assert m_bm, f"Missing {wid} in get_builder_melee_weapons"
        bm_s = m_bm.group(0)

        for fld in ("damage", "mass", "power_draw", "cost_cr"):
            assert parse_int_field(rm_s, fld) == parse_int_field(bm_s, fld), (
                f"{wid} {fld} mismatch between refit and builder"
            )

        if wid == "wp_beam_lance":
            m_cw = re.search(r'"wp_beam_lance"\)\s*\{.*?return\s*\{\s*name:\s*"Thermal Beam Lance"([^}]+)\}', cw_blk, re.S)
        else:
            m_cw = re.search(rf'"{wid}"[^;\n]*\{{([^}}]+)\}}', cw_blk)
        assert m_cw, f"Missing {wid} MELEE entry in scr_resolve_combat_weapon_entry"
        combat_dmg = parse_int_field(m_cw.group(1), "damage")

        m_tb = re.search(rf'"{wid}"\)\s*return\s*(\d+);', tb_blk)
        trial_bonus = int(m_tb.group(1)) if m_tb else 0

        stats.append((
            wid,
            parse_int_field(rm_s, "cost_cr"),
            parse_int_field(rm_s, "damage"),
            combat_dmg,
            trial_bonus,
        ))

    for a, b in zip(stats, stats[1:]):
        assert a[1] < b[1], f"Melee cost inversion: {a} vs {b}"
        assert a[2] < b[2], f"Melee builder damage inversion: {a} vs {b}"
        assert a[3] < b[3], f"Melee combat damage inversion: {a} vs {b}"
        assert a[4] < b[4], f"Melee trial bonus inversion: {a} vs {b}"

    print("PASS: A-209 Colossus Wave 6 sockets/juggernaut & A-210 monotonic melee ladder verified!")


if __name__ == "__main__":
    main()
