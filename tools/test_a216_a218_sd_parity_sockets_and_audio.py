"""Verification suite for A-216 (Colossus Wave 7 barrel sockets) and A-218 (SD sprite parity lock, Blueprint Archive PMC fleet layout, streamed BGM EOF-stall wraparound, and Trial BGM)."""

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
    edited_gml = [
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_audio_manager/scr_audio_manager.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_AudioManager/Create_0.gml",
        "objects/obj_AudioManager/Step_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for rel in edited_gml:
        check_latin1_and_delimiters(rel)

    ms_gml = (ROOT / edited_gml[0]).read_text(encoding="latin-1")
    aud_scr = (ROOT / edited_gml[1]).read_text(encoding="latin-1")
    bm_c = (ROOT / edited_gml[2]).read_text(encoding="latin-1")
    am_c = (ROOT / edited_gml[3]).read_text(encoding="latin-1")
    am_s = (ROOT / edited_gml[4]).read_text(encoding="latin-1")
    hq_c = (ROOT / edited_gml[5]).read_text(encoding="latin-1")
    hq_d = (ROOT / edited_gml[6]).read_text(encoding="latin-1")

    # --- A-216: Colossus Wave 7 barrel sockets ---
    bs_start = ms_gml.index("function scr_get_mech_barrel_socket(")
    bs_end = ms_gml.index("function scr_resolve_alloy_accent_index(", bs_start)
    bs_blk = ms_gml[bs_start:bs_end]
    pos_gen_col = bs_blk.index('string_pos("colossus", _sid)')
    expected_w7_sockets = {
        "colossus_cannon": (-2, -120, -24, -110),
        "colossus_orbital": (33, -30, 12, -40),
        "colossus_striker": (27, -36, 8, -44),
        "colossus_breacher": (18, -44, -4, -48),
    }
    for key, expected_vals in expected_w7_sockets.items():
        pos_k = bs_blk.index(f'"{key}"')
        assert pos_k < pos_gen_col, f"{key} must precede generic colossus socket"
        m = re.search(rf'"{key}",\s*(-?\d+),\s*(-?\d+),\s*(-?\d+),\s*(-?\d+)', bs_blk)
        assert m, f"Missing socket tuple for {key}"
        got_vals = tuple(int(g) for g in m.groups())
        assert got_vals == expected_vals, f"{key} socket mismatch: got {got_vals}, expected {expected_vals}"

    # --- A-218 (1): SD sprite parity lock across renderer, BattleManager, and Trials ---
    for fn in (
        "function scr_is_sd_variant_sprite(",
        "function scr_is_sd_pmc_lineage_sprite(",
        "function scr_get_sd_pmc_idle_base_sprite(",
        "function scr_is_b028_unupgraded_pmc_state(",
    ):
        assert fn in ms_gml, f"Missing {fn} in scr_draw_animated_mobile_suit.gml"

    draw_start = ms_gml.index("function scr_draw_animated_mobile_suit(")
    draw_blk = ms_gml[draw_start:]
    assert "var _db_spr = _has_explicit_sd ? -1 : scr_ms_db_get_unit_sprite(" in draw_blk, (
        "scr_ms_db_get_unit_sprite must never overwrite explicit SD variants"
    )
    assert "if (_state != \"idle\" && !_is_sd_pmc_hold)" in draw_blk, (
        "Step 5 must skip action swaps when holding B-027 SD idle for B-028 states"
    )
    assert "!_has_explicit_sd" in draw_blk and "scr_ms_resolve_pmc_sprite_base(" in draw_blk
    assert '_state == "hit_kinetic" && _action_spr == -1' in draw_blk, (
        "Held 1-pose SD sprites must apply engine hit-flash/recoil/sparks on hit_kinetic"
    )

    gus_start = bm_c.index("get_unit_sprite = function(")
    gus_end = bm_c.index("\n};", gus_start)
    gus_blk = bm_c[gus_start:gus_end]
    for tok in (
        "scr_is_sd_variant_sprite(",
        "scr_is_sd_pmc_lineage_sprite(",
        "scr_is_b028_unupgraded_pmc_state(",
        "scr_get_sd_pmc_idle_base_sprite(",
    ):
        assert tok in gus_blk, f"BattleManager.get_unit_sprite() missing {tok}"

    rtm_start = hq_c.index("resolve_trial_mech_sprite = function(")
    rtm_end = hq_c.index("\n};", rtm_start)
    rtm_blk = hq_c[rtm_start:rtm_end]
    assert "scr_is_sd_pmc_lineage_sprite(" in rtm_blk and "scr_get_sd_pmc_idle_base_sprite(" in rtm_blk

    # --- A-218 (2): Blueprint Archive -> [1. PMC FLEET] sprite, alloy tint & clamped controls ---
    ba_start = hq_d.index('"[1. PMC FLEET]"')
    ba_end = hq_d.index("// Salvage Blueprint Reverse-Engineering Panel", ba_start)
    ba_blk = hq_d[ba_start:ba_end]
    assert 'variable_struct_get(_active_suit, "sprite_asset")' in ba_blk
    assert "scr_resolve_sd_variant_sprite(_active_suit, _spr)" in ba_blk
    assert "_ba_draw_col" in ba_blk
    assert "_sw_txt_max" in ba_blk and "_sw_wt_sc" in ba_blk
    assert "_r_col_w" in ba_blk and "_mun_sc" in ba_blk and "_sub_sc" in ba_blk and "_rl_sc" in ba_blk
    assert "var _sq_w = floor((_c3_in_w - 18) / 4);" in ba_blk

    # --- A-218 (3): AudioManager EOF-stall wraparound for streamed looping OGGs ---
    assert "bgm_last_track_pos = -1.0;" in am_c and "bgm_stall_steps = 0;" in am_c
    assert "audio_sound_length(current_bgm_asset)" in am_s
    assert "audio_sound_get_track_position(current_bgm_inst)" in am_s
    assert "bgm_stall_steps >= 12" in am_s

    # --- A-218 (4): Trial showcase BGM crossfade ---
    assert 'asset_get_index("bgm_trial_showcase")' in aud_scr
    assert "bgm_combat_engage" in aud_scr
    st_start = hq_c.index("start_military_trial_showcase = function(")
    st_end = hq_c.index("\n};", st_start)
    st_blk = hq_c[st_start:st_end]
    assert 'scr_audio_play_location_bgm("trial")' in st_blk
    assert 'scr_audio_play_location_bgm("audience_" + _fac_id)' not in st_blk

    print("PASS: A-216 Wave 7 sockets & A-218 SD sprite parity, Blueprint Archive layout, BGM loop & Trial BGM verified!")


if __name__ == "__main__":
    main()
