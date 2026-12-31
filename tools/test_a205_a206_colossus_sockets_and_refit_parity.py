"""Verification suite for A-205 (Colossus Wave 4 barrel sockets & Era-4 beam lance fallback) and A-206 (Hangar WPN:/MEL: upgrade-delta pricing & scr_resolve_refit_weapon_part parity with Mech Builder)."""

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
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / edited_gml[0]).read_text(encoding="latin-1")
    hq_d = (ROOT / edited_gml[1]).read_text(encoding="latin-1")
    gm_c = (ROOT / "objects/obj_GameManager/Create_0.gml").read_text(encoding="latin-1")

    # A-205 (1): 4 new fb386ebc Colossus SD sprites in _col_socks before generic colossus
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_col = bs_blk.index('string_pos("colossus", _sid)')
    expected_sockets = {
        "colossus_mk4_sovereign": (12, -7),
        "colossus_mk4_scatter_lord": (-6, -10),
        "colossus_mk3_tactical_ace": (5, -13),
        "colossus_volt": (0, -14),
    }
    for key, (mx, my) in expected_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_col, f"{key} must precede generic colossus socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"Missing tuple for {key}"
        assert (int(m.group(1)), int(m.group(2))) == (mx, my), f"{key} muzzle mismatch: {m.groups()}"

    # A-205 (2): wp_beam_lance prioritizes _gen >= 4 mk4_sovereign before mk2_beam_lancer
    sd_start = ms_gml.index("function scr_resolve_sd_variant_sprite(")
    sd_end = ms_gml.index("function scr_sync_mech_sd_sprite(", sd_start)
    sd_blk = ms_gml[sd_start:sd_end]
    lance_idx = sd_blk.index('string_pos("lance", _mel)')
    lance_blk = sd_blk[lance_idx:lance_idx + 600]
    pos_sov = lance_blk.index('_gen >= 4) ? asset_get_index("spr_ms_" + _slug + "_mk4_sovereign")')
    pos_if_sov = lance_blk.index("if (_lsov != -1 && sprite_exists(_lsov))")
    pos_if_lin = lance_blk.index("else if (_llin != -1 && sprite_exists(_llin))")
    pos_col_mk2 = lance_blk.index("spr_ms_colossus_mk2_beam_lancer")
    pos_pick = lance_blk.index("_pick_sd(_slug,")
    assert pos_sov < pos_if_sov < pos_if_lin < pos_col_mk2 < pos_pick, "Era-4 mk4_sovereign must precede mk2_beam_lancer"

    # A-206 (1): Hangar Refit 1 uses scr_resolve_refit_weapon_part() delta pricing (not flat 5000)
    rf1_start = hq_d.index("// Refit 1: Primary Weapon")
    rf1_end = hq_d.index("// Refit 2: Melee Weapon", rf1_start)
    rf1_blk = hq_d[rf1_start:rf1_end]
    assert "var _rf1_cost = (!_prim_custom && !_prim_at_max) ? 5000 : 0;" not in rf1_blk
    assert "(-5,000 Cr)" not in rf1_blk and "NEED 5,000 Cr" not in rf1_blk and '" (+5k)"' not in rf1_blk
    for req in (
        "scr_resolve_refit_weapon_part(_rf_prim_ids[_cur_pi])",
        "scr_resolve_refit_weapon_part(_rf_prim_ids[_rf1_nxt])",
        "max(4000, _rf1_nxt_c - _rf1_cur_c)",
        "_rf1_k_tag",
    ):
        assert req in rf1_blk, f"Refit 1 missing {req}"

    # A-206 (2): scr_resolve_refit_weapon_part() queries get_builder_primary_weapons() and matches all 8 SD weapons
    rw_start = ms_gml.index("function scr_resolve_refit_weapon_part(")
    rw_end = ms_gml.index("function scr_resolve_refit_melee_part(", rw_start)
    rw_blk = ms_gml[rw_start:rw_end]
    assert "get_builder_primary_weapons" in rw_blk, "scr_resolve_refit_weapon_part must check get_builder_primary_weapons()"

    bpw_start = gm_c.index("get_builder_primary_weapons = function()")
    bpw_end = gm_c.index("get_builder_melee_weapons = function()", bpw_start)
    bpw_blk = gm_c[bpw_start:bpw_end]
    sd_entries = re.findall(r'entry:\s*\{([^}]+)\}', bpw_blk)
    assert len(sd_entries) == 8, f"Expected 8 SD weapons in get_builder_primary_weapons, found {len(sd_entries)}"
    for entry in sd_entries:
        wid = re.search(r'id:\s*"([^"]+)"', entry).group(1)
        m_fb = re.search(rf'"{wid}"[^;\n]*\{{([^}}]+)\}}', rw_blk)
        if not m_fb:
            # multi-line branch (railgun / tachyon)
            m_fb = re.search(rf'"{wid}"[^}}]*return\s*\{{([^}}]+)\}}', rw_blk)
        assert m_fb, f"Missing fallback for {wid} in scr_resolve_refit_weapon_part"
        fb = m_fb.group(1)
        for fld in ("armor", "mass", "power_draw", "damage", "cost_cr"):
            assert parse_int_field(fb, fld) == parse_int_field(entry, fld), (
                f"{wid} {fld} drift: refit={parse_int_field(fb, fld)} vs builder={parse_int_field(entry, fld)}"
            )

    # A-206 (3): Refit 2 uses upgrade delta max(4000, _rf2_nxt_c - _rf2_cur_c) without _rf2_is_spec overcharge
    rf2_start = hq_d.index("// Refit 2: Melee Weapon")
    rf2_end = hq_d.index("// Refit 3:", rf2_start)
    rf2_blk = hq_d[rf2_start:rf2_end]
    assert "_rf2_is_spec" not in rf2_blk, "Refit 2 must not use _rf2_is_spec sequential full-cost overcharge"
    assert "max(4000, _rf2_nxt_c - _rf2_cur_c)" in rf2_blk

    print("PASS: A-205 Colossus Wave 4 sockets/Era-4 beam lance & A-206 Hangar WPN/MEL delta pricing/Builder parity verified!")


if __name__ == "__main__":
    main()
