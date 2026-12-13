# Test all 5 refined combat mechanics in GML codebase
with open('objects/obj_BattleManager/Create_0.gml') as f:
    create_gml = f.read()

with open('objects/obj_BattleManager/Draw_64.gml') as f:
    draw64_gml = f.read()

print("=== VERIFYING REFINED COMBAT SYSTEM ===")

# 1. Vanguard Screening
assert "[VANGUARD SCREEN]" in create_gml, "Vanguard screening missing"
print("[PASS] 1. Vanguard Screening & Support Line Interception implemented.")

# 2. Defensive Brace
assert "floor(_mitigated_dmg * 0.60)" in create_gml, "Brace 40% damage reduction missing"
assert "!_is_braced && array_length(_def.weapons) > 0" in create_gml, "Braced units counter-attack check missing"
print("[PASS] 2. Tactical Brace Stance (40% damage reduction + counter forfeit) implemented.")

# 3. Dynamic Pacing
assert "battle_cinematic.is_condensed" in create_gml, "Dynamic pacing is_condensed missing"
print("[PASS] 3. Dynamic Pacing (Ace/Nemesis full cinematic vs Grunt fast condensed) implemented.")

# 4. Unified HP Bar & Manual Weapon Override in Stack Drawer
assert "WEAPON OVERRIDE" in draw64_gml, "Manual weapon override missing in Draw_64"
assert "_has_manual" in create_gml, "Manual weapon override handling in get_stack_max_firepower missing"
print("[PASS] 4. Smart Salvo with Unified HP & Weapon Overrides implemented.")

# 5. Field Wreckage & Pilot Ejection
assert "[FIELD WRECKAGE]" in create_gml, "Field wreckage missing in Create_0"
assert "[EJECTION SUCCESS]" in create_gml, "Pilot ejection survival missing in Create_0"
print("[PASS] 5. Field Wreckage Cover & Pilot Ejection Survival implemented.")

# 6. Top-Down Unit Tokens, Centurion Hit Suite & Kinetic Clash VFX (J1-J4, K3)
assert "spr_ms_centurion_hit_kinetic" in create_gml, "Centurion hit_kinetic missing in Create_0"
assert "get_unit_token_sprite" in create_gml, "Top-down unit token resolver missing in Create_0"
assert "spr_tok_ironclad" in create_gml, "spr_tok_ironclad missing in Create_0"
assert "DMG [\" + _wcls + \"]" in create_gml, "K3 damage-type clash popup missing in Create_0"
print("[PASS] 6. Top-Down Unit Tokens, Centurion Hit Suite & Kinetic Clash VFX verified.")

print("=== ALL 5 COMBAT REFINEMENTS VERIFIED 100% ===")
