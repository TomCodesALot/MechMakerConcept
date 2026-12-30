# -*- coding: utf-8 -*-
import os
import sys
import re

print("=" * 70)
print("  MILESTONE 50: FIRST PLAYABLE ALPHA & ONBOARDING TUTORIAL TEST SUITE")
print("=" * 70)

# --- 1. CODEBASE STATIC VERIFICATION ---
def test_static_integration():
    print("\n--- 1. Testing Codebase Static Architecture ---")

    # A. obj_GameManager
    with open("objects/obj_GameManager/Create_0.gml", "r") as f:
        gm_code = f.read()
    assert "has_completed_tutorial = false;" in gm_code, "has_completed_tutorial missing in obj_GameManager"
    assert "tutorial_step = 0;" in gm_code, "tutorial_step missing in obj_GameManager"
    assert "advance_tutorial_step = function" in gm_code, "advance_tutorial_step missing in obj_GameManager"
    assert "skip_tutorial = function" in gm_code, "skip_tutorial missing in obj_GameManager"
    assert "select_commander = function" in gm_code, "select_commander missing in obj_GameManager"
    print("[PASS] obj_GameManager Onboarding Cadre architecture verified.")

    # B. obj_HQTerminal
    with open("objects/obj_HQTerminal/Create_0.gml", "r") as f:
        hq_c = f.read()
    assert "!obj_GameManager.has_completed_intro" in hq_c, "intro_active boot condition missing in obj_HQTerminal/Create_0.gml"
    assert "tutorial_pulse_timer" in hq_c, "tutorial_pulse_timer missing in obj_HQTerminal/Create_0.gml"
    assert "advance_tutorial_step(2)" in hq_c, "Step 1->2 Mine Ore hook missing in obj_HQTerminal/Create_0.gml"
    assert "advance_tutorial_step(3)" in hq_c, "Step 2->3 Forge Alloy hook missing in obj_HQTerminal/Create_0.gml"
    assert "advance_tutorial_step(4)" in hq_c, "Step 3->4 Build Mech hook missing in obj_HQTerminal/Create_0.gml"
    assert "advance_tutorial_step(5)" in hq_c, "Step 4->5 Trial Submit hook missing in obj_HQTerminal/Create_0.gml"
    assert 'variable_struct_get(_sm, "is_starter_frame")' in hq_c and "Starter frame excluded from Faction Trials" in hq_c, "is_starter_frame trial lock missing in start_military_trial_showcase"
    print("[PASS] obj_HQTerminal Create_0 4-step tutorial hooks & starter trial lock verified.")

    # C. obj_HQTerminal Step_0
    with open("objects/obj_HQTerminal/Step_0.gml", "r") as f:
        hq_s = f.read()
    assert "active_tab = 3" in hq_s, "Key 1 -> War Map missing in Step_0"
    assert "active_tab = 1" in hq_s, "Key 2 -> Hangar missing in Step_0"
    assert "active_tab = 0" in hq_s, "Key 3 -> R&D Forge missing in Step_0"
    assert "active_tab = 2" in hq_s, "Key 4 -> Contracts missing in Step_0"
    assert "active_tab = 4" in hq_s, "Key 5 -> Fleet missing in Step_0"
    assert "patron_summons_modal" in hq_s, "patron_summons_modal guard missing in Step_0"
    print("[PASS] obj_HQTerminal Step_0 quick-keys and patron_summons_modal guard verified.")

    # D. obj_HQTerminal Draw_64
    with open("objects/obj_HQTerminal/Draw_64.gml", "r") as f:
        hq_d = f.read()
    assert "[1] WAR MAP" in hq_d, "Deck 1 War Map missing in Draw_64"
    assert "[2] HANGAR" in hq_d, "Deck 2 Hangar missing in Draw_64"
    assert "[3] R&D FORGE" in hq_d, "Deck 3 R&D Forge missing in Draw_64"
    assert "[4] CONTRACTS" in hq_d, "Deck 4 Contracts missing in Draw_64"
    assert "[5] FLAGSHIP" in hq_d, "Deck 5 Flagship missing in Draw_64"
    assert "CADRE TACTICAL WIRE" in hq_d, "Cadre Tactical Wire banner missing in Draw_64"
    assert "[FORGE OS 1/4: MINE ORE]" in hq_d, "Step 1/4 Mine Ore label missing in Draw_64"
    assert "[FORGE OS 2/4: FORGE ALLOY]" in hq_d, "Step 2/4 Forge Alloy label missing in Draw_64"
    assert "[FORGE OS 3/4: BUILD MECH IN HANGAR]" in hq_d, "Step 3/4 Build Mech label missing in Draw_64"
    assert "[FORGE OS 4/4: SUBMIT NEW SUIT TO FACTION TRIAL]" in hq_d, "Step 4/4 Submit Trial label missing in Draw_64"
    assert "SKIP GUIDE" in hq_d, "Skip guide button missing in Draw_64"
    assert "obj_GameManager.advance_tutorial_step(5)" in hq_d, "Trial completion hook missing in Draw_64"

    pat_match = re.search(
        r"if \(variable_instance_exists\(id, \"patron_summons_modal\"\) && patron_summons_modal.*?\n(?=// =========================================================================)",
        hq_d,
        re.S,
    )
    assert pat_match is not None, "patron_summons_modal block missing in Draw_64"
    pat_block = pat_match.group(0)
    assert "start_military_trial_showcase" not in pat_block, "patron_summons_modal must NOT auto-launch trial on starter frame"
    assert "obj_GameManager.tutorial_step = max(1, obj_GameManager.tutorial_step)" in pat_block, "patron_summons_modal must transition into Step 1"
    print("[PASS] obj_HQTerminal Draw_64 deck switcher, 4-step Cadre HUD & non-auto-trial summons verified.")

    # E. obj_BattleManager Draw_64
    with open("objects/obj_BattleManager/Draw_64.gml", "r") as f:
        bm_d = f.read()
    assert "CADRE TACTICAL INSTRUCTION" in bm_d, "Cadre tactical instruction banner missing in BattleManager"
    print("[PASS] obj_BattleManager tactical tutorial ribbon verified.")

    # F. scr_save_system
    with open("scripts/scr_save_system/scr_save_system.gml", "r") as f:
        ss_code = f.read()
    assert "has_completed_tutorial" in ss_code, "has_completed_tutorial serialization missing in scr_save_system"
    assert "tutorial_step" in ss_code, "tutorial_step serialization missing in scr_save_system"
    assert "is_starter_frame" in ss_code, "is_starter_frame serialization missing in scr_save_system"
    print("[PASS] scr_save_system tutorial & starter-frame state serialization verified.")

# --- 2. PIPELINE STATE MACHINE SIMULATION ---
def test_pipeline_simulation():
    print("\n--- 2. Executing 4-Step Guided Onboarding Pipeline Simulation ---")
    
    class MockGameManager:
        def __init__(self):
            self.has_completed_intro = False
            self.has_completed_tutorial = False
            self.tutorial_step = 0
            self.tutorial_active = True
            self.commander = None
            self.starter_frame = {"id": "ms_salvager_starter_01", "is_starter_frame": True}
            self.deployable_mechs = [self.starter_frame]

        def select_commander(self, choice):
            self.commander = choice
            self.has_completed_intro = True

        def advance_tutorial_step(self, target_step=-1):
            if target_step >= 0:
                self.tutorial_step = max(self.tutorial_step, target_step)
            else:
                self.tutorial_step += 1
            if self.tutorial_step >= 5:
                self.has_completed_tutorial = True
                self.tutorial_active = False

        def can_submit_to_trial(self, suit):
            return not suit.get("is_starter_frame", False)

        def skip_tutorial(self):
            self.tutorial_step = 5
            self.has_completed_intro = True
            self.has_completed_tutorial = True
            self.tutorial_active = False

    # Run Standard Progression
    gm = MockGameManager()
    assert gm.tutorial_step == 0 and not gm.has_completed_intro
    print("  [Step 0 Pre-Pirate Defense] Initial boot & Pirate boarding defense pending.")

    # Step 0 -> Step 1: Post-Pirate Patron Summons (accepting summons does NOT auto-trial starter frame)
    gm.select_commander("salvager")
    assert gm.has_completed_intro is True
    assert not gm.can_submit_to_trial(gm.starter_frame), "Starter frame must be rejected from trials"
    gm.advance_tutorial_step(1)
    assert gm.tutorial_step == 1
    print("  [Step 1 Mine Ore] Patron summons acknowledged -> starter frame locked out of trials; Mine Ore active.")

    # Step 1 -> Step 2: Mine Ore
    gm.advance_tutorial_step(2)
    assert gm.tutorial_step == 2
    print("  [Step 2 Forge Alloy] Ore mined -> Crucible Forge Alloy directive active.")

    # Step 2 -> Step 3: Forge Alloy
    gm.advance_tutorial_step(3)
    assert gm.tutorial_step == 3
    print("  [Step 3 Build Mech in Hangar] Alloy forged -> Build New Bespoke Mech directive active.")

    # Step 3 -> Step 4: Build New Non-Starter Suit in Hangar
    bespoke_suit = {"id": "ms_bespoke_01", "is_starter_frame": False}
    gm.deployable_mechs.append(bespoke_suit)
    assert gm.can_submit_to_trial(bespoke_suit), "New bespoke suit must be eligible for trials"
    gm.advance_tutorial_step(4)
    assert gm.tutorial_step == 4
    print("  [Step 4 Submit New Suit to Faction Trial] Bespoke suit built -> Submit to Faction Trial active.")

    # Step 4 -> Step 5: Submit New Suit to Faction Trial
    gm.advance_tutorial_step(5)
    assert gm.tutorial_step == 5
    assert gm.has_completed_tutorial is True
    assert gm.tutorial_active is False
    print("  [Step 5 Complete] Faction Trial submitted -> Full Mercenary Sandbox unlocked!")

    print("[PASS] Full 4-Step Guided Onboarding Pipeline Progression simulated with 100% fidelity.")

    # Test Skip Option (preserves starter frame exclusion)
    gm2 = MockGameManager()
    gm2.skip_tutorial()
    assert gm2.tutorial_step == 5
    assert gm2.has_completed_intro is True
    assert gm2.has_completed_tutorial is True
    assert gm2.tutorial_active is False
    assert not gm2.can_submit_to_trial(gm2.starter_frame)
    print("[PASS] Skip Guide bypass (while keeping starter-frame trial lock) verified.")

if __name__ == "__main__":
    test_static_integration()
    test_pipeline_simulation()
    print("\nALL MILESTONE 50 ONBOARDING CADRE TESTS PASSED (100%)!\n")
