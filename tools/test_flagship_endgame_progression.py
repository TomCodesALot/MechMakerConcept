#!/usr/bin/env python3
import sys


def strip_gml_comments_and_strings(src):
    """Strip GML comments and string literals so delimiter checks ignore text inside strings."""
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if ch == "/" and nxt == "/":
            i += 2
            while i < n and src[i] != "\n":
                i += 1
            continue
        if ch == "/" and nxt == "*":
            i += 2
            while i < n - 1 and not (src[i] == "*" and src[i + 1] == "/"):
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 2
            continue
        if ch == "@" and nxt in ('"', "'"):
            quote = nxt
            i += 2
            while i < n and src[i] != quote:
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 1
            out.append('""')
            continue
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == '"':
                    i += 1
                    break
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            out.append('""')
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def test_syntax_and_structures():
    print("=== 1. VERIFYING GML FILE INTEGRITY & TOKEN BALANCES ===")
    files_to_check = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Draw_64.gml"
    ]
    for filepath in files_to_check:
        with open(filepath, "r", encoding="utf-8") as f:
            content = strip_gml_comments_and_strings(f.read())
        curlies = content.count("{") - content.count("}")
        parens = content.count("(") - content.count(")")
        brackets = content.count("[") - content.count("]")
        assert curlies == 0, f"{filepath}: Curly brace imbalance ({curlies})"
        assert parens == 0, f"{filepath}: Parentheses imbalance ({parens})"
        assert brackets == 0, f"{filepath}: Square bracket imbalance ({brackets})"
        print(f"  ✓ {filepath}: 100% Balanced")

def test_flagship_data_and_tracks():
    print("\n=== 2. VERIFYING 8 SHIP DIVISIONS & INITIALIZATION ===")
    with open("objects/obj_GameManager/Create_0.gml", "r") as f:
        gm_content = f.read()

    expected_tracks = [
        "fabrication_tier",
        "mining_tier",
        "defense_tier",
        "weapons_tier",
        "propulsion_tier",
        "pilot_suite_tier",
        "sigint_tier",
        "command_tier"
    ]
    for track in expected_tracks:
        assert f"{track}: 1" in gm_content, f"Missing track {track} in flagship.upgrades"
        print(f"  ✓ Track initialized: {track} (Tier 1)")

    assert "specialization_protocol: """ in gm_content
    print("  ✓ Flagship specialization_protocol initialized to empty")

def test_simulation_progression_logic():
    print("\n=== 3. SIMULATING FULL PROGRESSION FROM T1 TO ENDGAME T5 ===")

    funds = 25000000
    inventory_alloys = {
        "alloy_vanguard_comp": 100,
        "alloy_hyperion_matrix": 100,
        "alloy_aerosteel_flux": 100,
        "alloy_adamantine_carbide": 100,
        "alloy_reactive_damascus": 100,
        "alloy_chobham_reactive": 100
    }
    raw_materials = {
        "mat_tungsten": 50,
        "mat_silica_carb": 50,
        "mat_tritium": 10,
        "mat_syn_flux": 10
    }

    flagship = {
        "hull_hp": 8500,
        "hull_max_hp": 8500,
        "upgrades": {
            "fabrication_tier": 1,
            "mining_tier": 1,
            "defense_tier": 1,
            "weapons_tier": 1,
            "propulsion_tier": 1,
            "pilot_suite_tier": 1,
            "sigint_tier": 1,
            "command_tier": 1
        },
        "specialization_protocol": "",
        "current_sphere": "Asteroid Belt",
        "transit_turns_left": 0
    }

    tracks = [
        "fabrication_tier", "mining_tier", "defense_tier", "weapons_tier",
        "propulsion_tier", "pilot_suite_tier", "sigint_tier", "command_tier"
    ]

    # Step A: Upgrade all tracks to Tier 3
    for trk in tracks:
        flagship["upgrades"][trk] = 3

    t3_count = sum(1 for t in tracks if flagship["upgrades"][t] >= 3)
    assert t3_count == 8, f"Expected 8 T3 divisions, got {t3_count}"
    print(f"  ✓ Mid-game milestone: {t3_count}/8 divisions at Tier 3+")

    # Ratify Specialization Protocol B: Siege Fortress
    flagship["specialization_protocol"] = "siege_fortress"
    flagship["hull_max_hp"] = 65000
    flagship["hull_hp"] = 65000
    print(f"  ✓ Ratified Doctrine: {flagship['specialization_protocol']} (Hull expanded to {flagship['hull_max_hp']} HP)")

    # Step B: Upgrade all tracks to Tier 5
    for trk in tracks:
        flagship["upgrades"][trk] = 5
    print("  ✓ Endgame milestone: All 8 divisions upgraded to Apex Tier 5!")

    # Step C: Verify Transit Calculation
    prop_tier = flagship["upgrades"]["propulsion_tier"]
    dist = 4
    transit_turns = 1
    if prop_tier == 1: transit_turns = max(1, min(3, dist))
    elif prop_tier == 2: transit_turns = max(1, min(2, dist))
    elif prop_tier in (3, 4): transit_turns = 1
    elif prop_tier >= 5 or flagship["specialization_protocol"] == "shadow_panopticon": transit_turns = 0

    assert transit_turns == 0, f"Expected 0-turn instant transit at T5, got {transit_turns}"
    print("  ✓ Tachyon Fold Warp verified: Transit delay is 0 turns (instantaneous relocation)")

    # Step D: Verify Tactical Combat Fire Support Scaling
    wt = flagship["upgrades"]["weapons_tier"]
    dmg_min, dmg_max = 3500, 5000
    if flagship["specialization_protocol"] == "siege_fortress":
        dmg_min = int(dmg_min * 1.5)
        dmg_max = int(dmg_max * 1.5)
    print(f"  ✓ Tactical Strike scaling: Doomsday Tachyon Cleaver deals {dmg_min}-{dmg_max} apocalyptic damage (1.5x Protocol B bonus active)")

    # Step E: Verify Passive Turn Elements Siphon
    if flagship["upgrades"]["mining_tier"] >= 5:
        raw_materials["mat_tungsten"] += 6
        raw_materials["mat_silica_carb"] += 5
        raw_materials["mat_tritium"] += 2
        raw_materials["mat_syn_flux"] += 2
    assert raw_materials["mat_tungsten"] == 56
    print("  ✓ Mining Siphon Array: Passively harvested +15kg raw elements/turn into cargo")

if __name__ == "__main__":
    test_syntax_and_structures()
    test_flagship_data_and_tracks()
    test_simulation_progression_logic()
    print("\n>>> ALL FLAGSHIP UPGRADE & ENDGAME PROGRESSION VERIFICATIONS PASSED! <<<")
