import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="latin-1")


def check_latin1_and_balance(rel: str):
    txt = read_text(rel)
    non_l1 = [(i + 1, ord(c)) for i, c in enumerate(txt) if ord(c) > 255]
    assert not non_l1, f"{rel}: non-Latin-1 codepoints found: {non_l1[:5]}"
    # Simple structural check for braces/parens outside strings/comments
    in_str = False
    in_line_cmt = False
    in_blk_cmt = False
    esc = False
    braces = 0
    parens = 0
    i = 0
    n = len(txt)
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
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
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
                braces += 1
            elif ch == "}":
                braces -= 1
            elif ch == "(":
                parens += 1
            elif ch == ")":
                parens -= 1
        assert braces >= 0, f"{rel}: negative brace balance at offset {i}"
        assert parens >= 0, f"{rel}: negative paren balance at offset {i}"
        i += 1
    assert braces == 0, f"{rel}: unbalanced braces ({braces})"
    assert parens == 0, f"{rel}: unbalanced parens ({parens})"


def main():
    for rel in (
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
    ):
        check_latin1_and_balance(rel)

    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")

    # --- A-124: Stage 2 Hydraulic Crusher + Cryo-Thermal Stress & Nameplate Clearance ---
    for fld in ("crusher_press_frac:", "crusher_shattered:", "thermal_cycle_temp:"):
        assert fld in hq_c, f"A-124: trial_showcase missing {fld}"
    assert "trial_showcase.crusher_shattered = false;" in hq_c

    m_s2 = re.search(r"else if \(_ts\.stage == 2\) \{(.*?)\n    \}\n    // STAGE 3:", hq_c, re.S)
    assert m_s2 is not None, "A-124: Stage 2 block missing in update_military_trial_showcase()"
    s2_blk = m_s2.group(1)
    assert "array_push(_ts.shells" not in s2_blk, "A-124: Stage 2 must not shoot shells like Stage 0"
    for tok in (
        '(_ts.mech_grade == "S" || _ts.mech_grade == "X")',
        "_ts.crusher_shattered = true;",
        "HYDRAULIC PISTON SHATTERED",
        "CRYO FLASH SHOCK: -180C",
        "_ts.thermal_cycle_temp",
    ):
        assert tok in s2_blk, f"A-124: Stage 2 Create_0 missing {tok}"

    assert "_mech_y = _vy + 244 + sin(_ts.timer * 0.35) * 4;" in hq_d, (
        "A-124: Stage 1 _mech_y must stay above bottom-left DESIGNER badge"
    )
    assert "var _np_y = min(_mech_y + 4, _vy + _vh - 54);" in hq_d, (
        "A-124: trial_showcase nameplate must clamp cleanly above DESIGNER badge"
    )
    for tok in (
        "650T HYDRAULIC PRESS",
        "PISTON SHATTERED!",
        "HYDRAULIC CRUSHER & CRYO-THERMAL TELEMETRY:",
        "THERMAL-CRYO CYCLE:",
    ):
        assert tok in hq_d, f"A-124: Draw_64 missing Stage 2 visual/telemetry {tok}"

    # --- A-071: Post-prune sortie fatigue & _is_back destroyed fallback ---
    assert "// A-068/A-071: Defer sortie fatigue until post-prune deployed units loop" in bm_c
    m_gus = re.search(r"get_unit_sprite = function\(.*?\n\};", bm_c, re.S)
    assert m_gus is not None, "A-071: get_unit_sprite missing"
    gus_blk = m_gus.group(0)
    for tok in (
        'var _dest_persp = _is_back ? "back" : "front";',
        'scr_ms_db_get_unit_sprite(_u, "destroyed", _dest_persp)',
        'scr_ms_db_get_unit_sprite(_u, "idle", "back")',
        'asset_get_index("spr_ms_" + _type_l + "_back_idle")',
    ):
        assert tok in gus_blk, f"A-071: get_unit_sprite missing {tok}"

    print("[PASS] A-124 & A-071 regression checks verified (100% PASS).")


if __name__ == "__main__":
    main()
