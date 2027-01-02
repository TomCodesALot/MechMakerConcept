"""Verification suite for A-236 (Stratos Vector Wave 1-5 SD barrel sockets) and A-237 (Blueprint Archive [1. PMC FLEET] & [4. MODULES] layout and modal guards)."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def check_latin1_and_delimiters(rel_path: str) -> None:
    text = (ROOT / rel_path).read_text(encoding="latin-1")
    for i, ch in enumerate(text):
        assert ord(ch) <= 255, f"{rel_path}: non-Latin-1 char at offset {i}: U+{ord(ch):04X}"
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
    ms_rel = "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml"
    hq_rel = "objects/obj_HQTerminal/Draw_64.gml"
    check_latin1_and_delimiters(ms_rel)
    check_latin1_and_delimiters(hq_rel)

    ms_gml = (ROOT / ms_rel).read_text(encoding="latin-1")
    hq_d = (ROOT / hq_rel).read_text(encoding="latin-1")

    # --- A-236: Stratos Vector Wave 1-5 SD barrel sockets ---
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]

    pos_str_sd = bs_blk.index('string_pos("stratos_", _sid)')
    pos_gen_str = bs_blk.index('string_pos("stratos", _sid)')
    assert pos_str_sd < pos_gen_str, "stratos_* SD socket table must precede generic stratos socket"

    expected_stratos_sockets = {
        # Wave 1-4 (A-236)
        "stratos_mk3_high_mobility": (-59, -17, -46, -29),
        "stratos_aero": (-8, -18, -16, -29),
        "stratos_striker": (-10, -21, -17, -29),
        "stratos_commander": (2, -11, -7, -24),
        "stratos_mk2_interceptor": (2, -14, -6, -25),
        "stratos_mk4_sovereign": (29, -8, 16, -24),
        "stratos_volt": (34, -13, 14, -26),
        "stratos_recon": (30, -11, 12, -26),
        "stratos_ghost": (32, -16, 15, -30),
        "stratos_mk4_phantom_aero": (37, -11, 21, -26),
        "stratos_sniper": (37, -11, 26, -28),
        # Wave 5 (15a9ceb8)
        "stratos_mk2_assault": (2, -18, -10, -31),
        "stratos_mk3_tactical_ace": (17, -20, 0, -35),
        "stratos_mk4_spec_ops": (52, -22, 16, -35),
        "stratos_orbital": (11, -19, -8, -34),
    }
    for key, expected_vals in expected_stratos_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_str, f"{key} must precede generic stratos socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"Missing socket tuple for {key}"
        got_vals = tuple(int(g) for g in m.groups())
        assert got_vals == expected_vals, f"{key} socket mismatch: got {got_vals}, expected {expected_vals}"

    # --- A-237: Blueprint Archive [1. PMC FLEET] & [4. MODULES] ---
    arch_start = hq_d.index("else if (rd_subtab == 2) {")
    arch_end = hq_d.index("// SUB-TAB 3:", arch_start)
    arch_blk = hq_d[arch_start:arch_end]

    # (1) Zero raw mouse_check_button_pressed inside Blueprint Archive
    assert "mouse_check_button_pressed" not in arch_blk, (
        "Blueprint Archive must use _click instead of raw mouse_check_button_pressed(mb_left)"
    )

    # (2) Column 3 vertical bounds at 1366x768
    col3_start = arch_blk.index("COLUMN 3: RIGHT PANEL")
    col3_end = arch_blk.index("// Salvage Blueprint Reverse-Engineering Panel", col3_start)
    col3_blk = arch_blk[col3_start:col3_end]
    assert "_sq_y = min(_sq_y, _col3_y + _col3_h - 40);" in col3_blk, (
        "ACTIVE SORTIE SQUADRON strip must be clamped inside Column 3 bottom"
    )
    assert "var _rep_y = _var_y + 100;" in col3_blk
    assert "var _arms_y = _content_y + 132;" in col3_blk

    # (3) [4. MODULES] 3x2 grid & wrapped card clamped to _cmp_w
    mod_start = arch_blk.index("// Sub-Mode 3: Modular Components Inspector")
    mod_end = arch_blk.index("COLUMN 3: RIGHT PANEL", mod_start)
    mod_blk = arch_blk[mod_start:mod_end]
    assert "var _cmp_w = _col2_w - 48;" in mod_blk
    assert "var _cb_cols = 3;" in mod_blk
    assert "var _cbw = floor((_cmp_w - (_cb_cols - 1) * _cb_gap) / _cb_cols);" in mod_blk
    assert "var _cdx = _cmp_x;" in mod_blk
    assert "draw_text_ext_transformed(_cdx, _cdy + 104, _sel.desc, 18, floor(_cmp_w / 0.84), 0.84, 0.84, 0);" in mod_blk
    assert "_cmp_x + 280" not in mod_blk, "[4. MODULES] must not overflow Column 2 right edge"

    print("PASS: A-236 (15 Stratos SD barrel sockets) & A-237 (Blueprint Archive modal/overflow fixes) verified!")


if __name__ == "__main__":
    main()
