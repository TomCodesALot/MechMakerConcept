"""Verification suite for A-245 (Stratos Vector Wave 6 SD barrel sockets) and A-246 (E GM1019 get_unit_sprite arity + 10 W GM2044 duplicate var fixes)."""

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


def count_var_decls(text: str, var_name: str) -> int:
    cleaned = re.sub(r"//.*", "", text)
    return len(re.findall(rf"\bvar\s+{re.escape(var_name)}\b", cleaned))


def main() -> None:
    ms_rel = "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml"
    bm_c_rel = "objects/obj_BattleManager/Create_0.gml"
    bm_d_rel = "objects/obj_BattleManager/Draw_64.gml"
    hq_d_rel = "objects/obj_HQTerminal/Draw_64.gml"

    for rel in (ms_rel, bm_c_rel, bm_d_rel, hq_d_rel):
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / ms_rel).read_text(encoding="latin-1")
    bm_c = (ROOT / bm_c_rel).read_text(encoding="latin-1")
    bm_d = (ROOT / bm_d_rel).read_text(encoding="latin-1")
    hq_d = (ROOT / hq_d_rel).read_text(encoding="latin-1")

    # --- A-245: Stratos Vector Wave 6 SD barrel sockets ---
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_str = bs_blk.index('string_pos("stratos", _sid)')

    w6_sockets = {
        "stratos_mk1_trench_sweeper": (12, -18, -4, -32),
        "stratos_mk2_riot_enforcer": (-1, -13, -12, -31),
        "stratos_mk3_storm_breacher": (10, -19, -6, -33),
        "stratos_mk4_scatter_lord": (6, -19, -9, -33),
    }
    for key, expected_vals in w6_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_str, f"A-245: {key} must precede generic stratos socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"A-245: missing socket tuple for {key}"
        got_vals = tuple(int(g) for g in m.groups())
        assert got_vals == expected_vals, f"A-245: {key} mismatch: got {got_vals}, expected {expected_vals}"

    # --- A-246: (1) Zero 3-arg get_unit_sprite() calls across all GML files ---
    for gml_path in list((ROOT / "objects").rglob("*.gml")) + list((ROOT / "scripts").rglob("*.gml")):
        txt = gml_path.read_text(encoding="latin-1")
        for m in re.finditer(r"\bget_unit_sprite\s*\(([^()]*)\)", txt):
            arg_str = m.group(1).strip()
            assert arg_str.count(",") <= 1, (
                f"A-246: get_unit_sprite() takes <= 2 args, found in {gml_path.relative_to(ROOT)}: {m.group(0)}"
            )
    assert 'get_unit_sprite(battle_cinematic.attacker, "fire_signature")' in bm_c, (
        "A-246: step_battle_cinematic_tick must call get_unit_sprite with 2 args"
    )

    # --- A-246: (2) No duplicate var declarations for the 10 flagged W GM2044 symbols ---
    assert count_var_decls(bm_c, "_is_hq_strike_ctx") == 1, "A-246: duplicate var _is_hq_strike_ctx in BM/Create_0"
    imp_start = bm_c.index("resolve_combat_impact = function(")
    imp_end = bm_c.index("\n};", imp_start)
    assert count_var_decls(bm_c[imp_start:imp_end], "_r_dist") == 1, "A-246: duplicate var _r_dist in resolve_combat_impact"

    for v in ("_en_x", "_act_y", "_act_h", "_act_w"):
        assert count_var_decls(bm_d, v) == 1, f"A-246: duplicate var {v} in BM/Draw_64"

    for v in ("_mm_h", "_mm_y"):
        assert count_var_decls(hq_d, v) == 1, f"A-246: duplicate var {v} in HQ/Draw_64"

    cantina_start = hq_d.index("== MERCENARY CANTINA REGISTRY")
    cantina_end = hq_d.index("var _cb2_x =", cantina_start)
    cantina_blk = hq_d[cantina_start:cantina_end]
    assert count_var_decls(cantina_blk, "_cb1_x") == 1, "A-246: duplicate var _cb1_x in HQ/Draw_64 Cantina"
    assert count_var_decls(cantina_blk, "_cb1_y") == 1, "A-246: duplicate var _cb1_y in HQ/Draw_64 Cantina"

    print("PASS: A-245 (Wave 6 Stratos sockets) & A-246 (E GM1019 + 10 W GM2044 fixes) verified!")


if __name__ == "__main__":
    main()
