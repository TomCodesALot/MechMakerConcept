#!/usr/bin/env python3
"""
Regression test for A-238 and A-239:
  - A-238:
      1) buy_rival_shares() clamps shares to remaining available (100000 - player_shares)
         BEFORE computing cost and checking funds, allowing exact 100% buyouts from 55%..95%+,
         and rounds player_equity_pct cleanly to 1 decimal place.
      2) Majority stake (>= 55%) blocks hostile corporate espionage/poaching/shadow raids/bounties
         and market/node attacks, triggering aligned corporate requests instead.
      3) Draw_64.gml Stock Exchange cards use local scoped `_csx` & dynamic clamped share buttons
         with click-consumption (`_click = false; _raw_click = false;`) and clean 55%+ copy.
      4) scr_draw_animated_mobile_suit maps `specter`/`infiltrator`/`shadow`/`raven`/`mirage`/
         `solarion`/`hellion`/`leviathan`/`colossus` so HATS Specter Infiltrator never hits
         `[MISSING SPRITE]`.
  - A-239:
      1) scr_hex_get_stronghold_units() sets `unit_type` on every tactical stronghold unit struct.
      2) scr_audio_play_mech_stride / scr_audio_play_skirmish_combat and Draw_64.gml guard
         missing `unit_type` safely.
      3) War Map double-click and `[+ SECTOR OPS]` gate Stronghold Hex entry strictly to
         `controlling_faction == "pmc"` (and `region == "EARTH"`), blocking direct non-invasion
         entry into rival-held sectors; Fortify Perimeter inside Stronghold Dossier is gated
         on `_cur_sn.controlling_faction == "pmc"`.
  - Also enforces pure ASCII/Latin-1 (ord <= 255) and balanced braces/parens across modified GML.
"""
import os
import sys
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_text(rel_path):
    p = os.path.join(ROOT, rel_path)
    with open(p, "r", encoding="latin-1") as f:
        return f.read()


def check_latin1_and_balance(rel_path):
    p = os.path.join(ROOT, rel_path)
    raw = open(p, "rb").read()
    text = raw.decode("utf-8", errors="strict")
    bad = [ch for ch in text if ord(ch) > 255]
    assert not bad, f"{rel_path}: non-Latin-1 characters found: {bad[:5]}"

    # Strip strings and comments before checking {} and () balance
    cleaned = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == "/" and i + 1 < n and text[i + 1] == "/":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c == "/" and i + 1 < n and text[i + 1] == "*":
            i += 2
            while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if c == '"':
            i += 1
            while i < n and text[i] != '"':
                if text[i] == "\\":
                    i += 2
                else:
                    i += 1
            i += 1
            continue
        cleaned.append(c)
        i += 1
    s = "".join(cleaned)
    assert s.count("{") == s.count("}"), f"{rel_path}: brace mismatch {s.count('{')} vs {s.count('}')}"
    assert s.count("(") == s.count(")"), f"{rel_path}: paren mismatch {s.count('(')} vs {s.count(')')}"


def main():
    modified_gml = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_NemesisManager/Create_0.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "scripts/scr_territory_war_system/scr_territory_war_system.gml",
        "scripts/scr_audio_manager/scr_audio_manager.gml",
    ]
    for gml in modified_gml:
        check_latin1_and_balance(gml)

    gm = read_text("objects/obj_GameManager/Create_0.gml")
    nem = read_text("objects/obj_NemesisManager/Create_0.gml")
    bm = read_text("objects/obj_BattleManager/Create_0.gml")
    draw64 = read_text("objects/obj_HQTerminal/Draw_64.gml")
    ms_draw = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")
    tw = read_text("scripts/scr_territory_war_system/scr_territory_war_system.gml")
    aud = read_text("scripts/scr_audio_manager/scr_audio_manager.gml")

    # A-238 checks
    buy_idx = gm.index("buy_rival_shares = function(_corp_id, _shares_count)")
    sell_idx = gm.index("sell_rival_shares = function(_corp_id, _shares_count)")
    buy_body = gm[buy_idx:sell_idx]
    assert "_shares_count = min(_shares_count, _rem_avail);" in buy_body
    assert buy_body.index("_shares_count = min(_shares_count, _rem_avail);") < buy_body.index("var _cost = floor(_shares_count * _rc.share_price_cr);"), \
        "buy_rival_shares must clamp shares BEFORE computing cost!"
    assert "round(_rc.player_shares / 100.0) / 10.0" in buy_body
    assert "_rc.player_equity_pct >= 55.0" in gm, "GameManager missing >= 55% pact check"
    assert 'if (_noid == "player" && _rc.player_equity_pct >= 55.0) continue;' in gm
    assert 'if (_tgt == "player" && _rc.player_equity_pct >= 55.0)' in gm

    esp_idx = nem.index("evaluate_corporate_espionage_turn = function()")
    esp_body = nem[esp_idx:]
    assert "if (_rc.player_equity_pct >= 55.0)" in esp_body
    assert "CORPORATE ALIGNMENT" in esp_body
    assert "active_event_popup" in esp_body

    assert "player_equity_pct" in bm[bm.index("evaluate_nemesis_incursion"):bm.index("evaluate_nemesis_incursion") + 1800]

    assert "var _csx =" in draw64, "Draw_64 must declare _csx with var"
    assert "_b1_sh = (_rem_avail > 0) ? min(5000, _rem_avail) : 5000;" in draw64
    assert "_b2_sh = (_rem_avail > 0) ? min(25000, _rem_avail) : 25000;" in draw64
    assert "Majority Control (55%+): Aligned requests active" in draw64

    for kw in ("specter", "infiltrator", "shadow", "mirage", "solarion", "hellion", "leviathan", "colossus"):
        assert f'string_pos("{kw}", _lower_id) > 0' in ms_draw, f"Missing chassis mapping for {kw}"

    # A-239 checks
    sh_idx = tw.index("function scr_hex_get_stronghold_units(_stronghold_id)")
    sh_end = tw.index("function scr_hex_get_reachable", sh_idx)
    sh_body = tw[sh_idx:sh_end]
    push_count = sh_body.count("array_push(_units, {")
    type_count = sh_body.count("unit_type:")
    assert push_count == 10 and type_count == 10, f"Expected 10 unit_type entries in scr_hex_get_stronghold_units, got {type_count}/{push_count}"

    assert 'variable_struct_get(_attacker_unit, "unit_type")' in aud
    assert 'variable_struct_get(_unit_type, "unit_type")' in aud
    assert 'variable_struct_get(_sel_unit, "unit_type")' in draw64

    assert 'if (_t.controlling_faction == "pmc" && _t.region == "EARTH")' in draw64
    assert "HOSTILE SECTOR: Launch an Invasion or Sortie to enter!" in draw64
    assert 'var _can_enter_sh = (_has_stronghold && _cur_t.controlling_faction == "pmc" && _cur_t.region == "EARTH");' in draw64
    assert 'var _can_fort_sn = (_cur_sn.controlling_faction == "pmc");' in draw64
    assert 'if (th != 0) earth_view_mode = "GLOBAL";' in draw64

    print("test_a238_a239_corp_shares_and_sector_gate: ALL CHECKS PASSED!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
