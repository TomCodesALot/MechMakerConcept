#!/usr/bin/env python3
"""
Black-Box Validation & Headless Simulation Suite for Ticket A-060:
1 Starter Part Set, Alloy-Driven Part Fabrication & Stat-Based Faction Roles.

Grounds all checks directly against live GML sources:
  - datafiles/parts_fabrication.json
  - objects/obj_GameManager/Create_0.gml
  - objects/obj_HQTerminal/Create_0.gml
  - objects/obj_FactionManager/Create_0.gml
  - scripts/scr_research_tree_system/scr_research_tree_system.gml

Verifies:
  1. Valid JSON parsing, pure ASCII (ord <= 127), and zero \\uXXXX escapes.
  2. starter_parts schema, GML inventory.parts parity, +18 MW net power, and
     skip_tutorial() alignment.
  3. fabrication_catalog GML grounding cross-check (30 modular_crafting_catalog
     + 7 non-starter legacy inventory.parts = 37 recipes, alloy_catalog, tech DB,
     6 fork parts with len(req_tech_ids)==2, excluded am_sabot_04/wp_beam_mg_04,
     and valid salvage_inputs).
  4. 1-Stage CNC machining simulation (boundary zones, assembly_cost_cr formula,
     fail refund + 25% setup fee + 1 slag, ESC abort no-op, A/S stat scaling,
     power_draw >= 1 clamp).
  5. Stat-based faction roles & procurement scoring simulation (starter suit ->
     MULTI_ROLE_MAINSTAY, all 6 chassis_roles reachable via valid positive-power
     6-part builds, weights_5stat sum == 1.00, legacy_4stat_weights parity with
     incumbent_doctrines, hard gates & faction differentiation).
"""

import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SLOTS = ("heads", "torsos", "arms", "legs", "backpacks", "weapons")
FACTIONS = ("faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f")


def read_text(rel_path):
    path = os.path.join(ROOT, rel_path)
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def gml_round(val):
    """Match GML round() round-half-to-even semantics for positive numbers."""
    return int(round(val))


def extract_braced_block(src, start_idx):
    """Given index of opening '{' or '[', return substring inside matching delimiter."""
    open_ch = src[start_idx]
    close_ch = "}" if open_ch == "{" else "]"
    depth = 1
    i = start_idx + 1
    in_str = False
    escape = False
    while i < len(src) and depth > 0:
        ch = src[i]
        if in_str:
            if escape:
                escape = False
            elif ch == "\\":
                escape = True
            elif ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == "/" and i + 1 < len(src) and src[i + 1] == "/":
                nl = src.find("\n", i)
                if nl == -1:
                    break
                i = nl
            elif ch == open_ch:
                depth += 1
            elif ch == close_ch:
                depth -= 1
        i += 1
    assert depth == 0, f"Unclosed delimiter {open_ch} starting at {start_idx}"
    return src[start_idx + 1:i - 1]


def extract_named_block(src, pattern, open_char="{"):
    m = re.search(pattern, src)
    assert m is not None, f"Could not locate pattern: {pattern}"
    idx = src.find(open_char, m.start())
    assert idx != -1, f"Could not find {open_char} after {pattern}"
    return extract_braced_block(src, idx)


def parse_gml_struct_literal(blk):
    """Parse a flat GML struct literal `{ k: v, ... }` with strings, ints, floats, arrays."""
    out = {}
    # Tokenize key: value pairs respecting strings and [...] arrays
    i = 0
    n = len(blk)
    while i < n:
        while i < n and blk[i] in " \t\r\n,":
            i += 1
        if i >= n:
            break
        if blk[i:i + 2] == "//":
            nl = blk.find("\n", i)
            i = n if nl == -1 else nl + 1
            continue
        km = re.match(r'([A-Za-z_][A-Za-z0-9_]*)\s*:\s*', blk[i:])
        assert km is not None, f"Failed parsing GML struct near: {blk[i:i+60]}"
        key = km.group(1)
        i += km.end()
        while i < n and blk[i] in " \t\r\n":
            i += 1
        if blk[i] == '"':
            j = i + 1
            esc = False
            while j < n:
                if esc:
                    esc = False
                elif blk[j] == "\\":
                    esc = True
                elif blk[j] == '"':
                    break
                j += 1
            out[key] = blk[i + 1:j]
            i = j + 1
        elif blk[i] == "[":
            arr_blk = extract_braced_block(blk, i)
            i += len(arr_blk) + 2
            items = []
            for m_str in re.finditer(r'"([^"]*)"|(-?\d+(?:\.\d+)?)', arr_blk):
                if m_str.group(1) is not None:
                    items.append(m_str.group(1))
                else:
                    num_s = m_str.group(2)
                    items.append(float(num_s) if "." in num_s else int(num_s))
            out[key] = items
        else:
            vm = re.match(r'(-?\d+(?:\.\d+)?)', blk[i:])
            if vm:
                num_s = vm.group(1)
                out[key] = float(num_s) if "." in num_s else int(num_s)
                i += vm.end()
            else:
                # Identifier / boolean
                im = re.match(r'([A-Za-z_][A-Za-z0-9_]*)', blk[i:])
                assert im is not None, f"Unexpected GML value near: {blk[i:i+40]}"
                val_s = im.group(1)
                if val_s == "true":
                    out[key] = True
                elif val_s == "false":
                    out[key] = False
                else:
                    out[key] = val_s
                i += im.end()
    return out


def split_top_level_structs(arr_blk):
    """Extract top-level `{ ... }` blocks from a GML array body."""
    structs = []
    i = 0
    n = len(arr_blk)
    while i < n:
        ch = arr_blk[i]
        if ch == '"':
            j = i + 1
            while j < n and (arr_blk[j] != '"' or arr_blk[j - 1] == "\\"):
                j += 1
            i = j + 1
        elif ch == "/" and i + 1 < n and arr_blk[i + 1] == "/":
            nl = arr_blk.find("\n", i)
            i = n if nl == -1 else nl + 1
        elif ch == "{":
            inner = extract_braced_block(arr_blk, i)
            structs.append(parse_gml_struct_literal(inner))
            i += len(inner) + 2
        else:
            i += 1
    return structs


def parse_gml_sources():
    gm_src = read_text("objects/obj_GameManager/Create_0.gml")
    hq_src = read_text("objects/obj_HQTerminal/Create_0.gml")
    fm_src = read_text("objects/obj_FactionManager/Create_0.gml")
    rt_src = read_text("scripts/scr_research_tree_system/scr_research_tree_system.gml")

    # 1. inventory.raw_materials & inventory.alloys & get_starter_parts_struct()
    inv_blk = extract_named_block(gm_src, r'\binventory\s*=\s*\{', "{")
    raw_blk = extract_named_block(inv_blk, r'\braw_materials\s*:\s*\{', "{")
    alloys_blk = extract_named_block(inv_blk, r'\balloys\s*:\s*\{', "{")
    assert re.search(r'\bparts\s*:\s*get_starter_parts_struct\s*\(\s*\)', inv_blk), (
        "inventory.parts must initialize from get_starter_parts_struct()"
    )
    starter_fn_blk = extract_named_block(gm_src, r'\bget_starter_parts_struct\s*=\s*function\s*\(\s*\)', "{")
    parts_blk = extract_named_block(starter_fn_blk, r'\breturn\s*\{', "{")

    raw_materials = parse_gml_struct_literal(raw_blk)
    inventory_alloys = parse_gml_struct_literal(alloys_blk)
    inventory_parts = {}
    for slot in SLOTS:
        slot_arr_blk = extract_named_block(parts_blk, rf'\b{slot}\s*:\s*\[', "[")
        inventory_parts[slot] = split_top_level_structs(slot_arr_blk)
        assert len(inventory_parts[slot]) == 1, f"Expected 1 starter part in {slot}, got {len(inventory_parts[slot])}"

    # 2. skip_tutorial() starter part_composition
    skip_blk = extract_named_block(gm_src, r'\bskip_tutorial\s*=\s*function\s*\([^)]*\)', "{")
    pcomp_blk = extract_named_block(skip_blk, r'\bpart_composition\s*:\s*\{', "{")
    skip_head = parse_gml_struct_literal(extract_named_block(pcomp_blk, r'\bhead\s*:\s*\{', "{"))
    skip_core = parse_gml_struct_literal(extract_named_block(pcomp_blk, r'\bcore\s*:\s*\{', "{"))
    skip_wpn = parse_gml_struct_literal(extract_named_block(pcomp_blk, r'\bweapon\s*:\s*\{', "{"))

    # 3. alloy_catalog & is_alloy_unlocked tier map
    alloy_cat_blk = extract_named_block(gm_src, r'\balloy_catalog\s*=\s*\{', "{")
    alloy_catalog = set(re.findall(r'\b(alloy_[a-z0-9_]+)\s*:', alloy_cat_blk))

    unlock_blk = extract_named_block(gm_src, r'\bis_alloy_unlocked\s*=\s*function\s*\([^)]*\)', "{")
    tier1_line_m = re.search(r'//\s*Tier 1:[^\n]*\n\s*if\s*\(([^)]+)\)\s*return\s+true;', unlock_blk)
    tier2_blk_m = re.search(r'//\s*Tier 2:[^\n]*\n\s*if\s*\(([^)]+)\)\s*\{\s*return\s*\(_ctier\s*>=\s*2\);', unlock_blk)
    assert tier1_line_m and tier2_blk_m, "Could not parse Tier 1 / Tier 2 alloy unlock gates from is_alloy_unlocked()"
    tier1_alloys = set(re.findall(r'"(alloy_[a-z0-9_]+)"', tier1_line_m.group(1)))
    tier2_alloys = set(re.findall(r'"(alloy_[a-z0-9_]+)"', tier2_blk_m.group(1)))
    alloy_tier_map = {}
    for aid in alloy_catalog:
        if aid in tier1_alloys:
            alloy_tier_map[aid] = 1
        elif aid in tier2_alloys:
            alloy_tier_map[aid] = 2
        else:
            alloy_tier_map[aid] = 3

    # 4. modular_crafting_catalog (6 arrays in order of SLOTS)
    mcc_blk = extract_named_block(hq_src, r'\bmodular_crafting_catalog\s*=\s*\[', "[")
    modular_catalog = {}
    slot_idx = 0
    i = 0
    while i < len(mcc_blk) and slot_idx < len(SLOTS):
        if mcc_blk[i] == "/" and i + 1 < len(mcc_blk) and mcc_blk[i + 1] == "/":
            nl = mcc_blk.find("\n", i)
            i = len(mcc_blk) if nl == -1 else nl + 1
            continue
        if mcc_blk[i] == "[":
            arr_blk = extract_braced_block(mcc_blk, i)
            modular_catalog[SLOTS[slot_idx]] = split_top_level_structs(arr_blk)
            slot_idx += 1
            i += len(arr_blk) + 2
        else:
            i += 1
    assert slot_idx == 6, f"Expected 6 slot arrays in modular_crafting_catalog, got {slot_idx}"

    # 5. scr_research_get_tech_db()
    tech_fn_blk = extract_named_block(rt_src, r'function\s+scr_research_get_tech_db\s*\(\)', "{")
    tech_db = {}
    for m_tid in re.finditer(r'_db\[\$\s*"([^"]+)"\]\s*=\s*\{', tech_fn_blk):
        tid = m_tid.group(1)
        brace_pos = tech_fn_blk.find("{", m_tid.start())
        t_blk = extract_braced_block(tech_fn_blk, brace_pos)
        tech_db[tid] = parse_gml_struct_literal(t_blk)

    # 6. incumbent_doctrines & mass_production_contracts
    inc_blk = extract_named_block(fm_src, r'\bincumbent_doctrines\s*=\s*\{', "{")
    incumbent_doctrines = {}
    for fid in ("faction_a", "faction_b", "faction_c", "faction_d"):
        f_blk = extract_named_block(inc_blk, rf'\b{fid}\s*:\s*\{{', "{")
        incumbent_doctrines[fid] = parse_gml_struct_literal(f_blk)

    mpc_blk = extract_named_block(fm_src, r'\bmass_production_contracts\s*=\s*\{', "{")
    mp_contracts = {}
    for fid in FACTIONS:
        f_blk = extract_named_block(mpc_blk, rf'\b{fid}\s*:\s*\{{', "{")
        mp_contracts[fid] = parse_gml_struct_literal(f_blk)

    return {
        "raw_materials": raw_materials,
        "inventory_alloys": inventory_alloys,
        "inventory_parts": inventory_parts,
        "skip_tutorial_parts": {"head": skip_head, "core": skip_core, "weapon": skip_wpn},
        "alloy_catalog": alloy_catalog,
        "alloy_tier_map": alloy_tier_map,
        "modular_catalog": modular_catalog,
        "tech_db": tech_db,
        "incumbent_doctrines": incumbent_doctrines,
        "mp_contracts": mp_contracts,
    }


def check_1_json_and_ascii():
    raw_bytes = open(os.path.join(ROOT, "datafiles/parts_fabrication.json"), "rb").read()
    raw_text = raw_bytes.decode("ascii")  # enforces pure ASCII (ord <= 127)
    non_ascii = [(idx, ch) for idx, ch in enumerate(raw_text) if ord(ch) > 127]
    assert not non_ascii, f"Non-ASCII characters found: {non_ascii[:5]}"
    assert "\\u" not in raw_text and "\\U" not in raw_text, "Found \\uXXXX escape in parts_fabrication.json"
    data = json.loads(raw_text)
    assert data.get("schema_version") == "1.0.0", f"Unexpected schema_version: {data.get('schema_version')}"
    assert data.get("ticket_id") == "A-060", f"Unexpected ticket_id: {data.get('ticket_id')}"
    print("[PASS] Check 1: Valid JSON, pure ASCII (ord <= 127), zero \\uXXXX escapes.")
    return data


def compute_mech_stats(build):
    hd, tr, am, lg, bp, wp = (
        build["heads"], build["torsos"], build["arms"],
        build["legs"], build["backpacks"], build["weapons"],
    )
    total_armor = hd["armor"] + tr["armor"] + am["armor"] + lg["armor"] + bp["armor"] + wp["armor"]
    total_mass = hd["mass"] + tr["mass"] + am["mass"] + lg["mass"] + bp["mass"] + wp["mass"]
    power_draw = hd["power_draw"] + am["power_draw"] + lg["power_draw"] + bp["power_draw"] + wp["power_draw"]
    net_power = tr["power_output"] - power_draw
    walk_speed = max(20, math.floor(lg["base_speed"] * (1.0 - (total_mass / 220.0))))
    boost_speed = walk_speed + bp["boost_bonus"]
    combat_rating = math.floor((total_armor / 5.0) + wp["damage"] + (boost_speed / 2.0) + (net_power * 3.0))
    return {
        "armor_rating": total_armor,
        "total_mass": total_mass,
        "power_draw": power_draw,
        "net_power": net_power,
        "walk_speed": walk_speed,
        "boost_speed": boost_speed,
        "weapon_damage": wp["damage"],
        "combat_rating": combat_rating,
    }


def check_2_starter_parts(data, gml):
    sp = data["starter_parts"]
    assert tuple(sp.keys()) == SLOTS or set(sp.keys()) == set(SLOTS), f"Unexpected starter_parts keys: {list(sp.keys())}"
    assert len(sp) == 6

    inv_by_slot_id = {
        slot: {p["id"]: p for p in gml["inventory_parts"][slot]}
        for slot in SLOTS
    }

    required_common = ("id", "name", "slot", "armor", "mass", "bonus", "cost_cr")
    starter_build = {}
    for slot in SLOTS:
        arr = sp[slot]
        assert isinstance(arr, list) and len(arr) == 1, f"starter_parts[{slot}] must have length 1, got {len(arr)}"
        part = arr[0]
        for k in required_common:
            assert k in part, f"starter_parts[{slot}][0] missing field '{k}'"
        assert part["slot"] == slot

        if slot == "torsos":
            assert "power_output" in part and "power_draw" not in part
        else:
            assert "power_draw" in part and "power_output" not in part
        if slot == "legs":
            assert "base_speed" in part
        if slot == "backpacks":
            assert "boost_bonus" in part
        if slot == "weapons":
            assert "damage" in part

        # Exact match against GML inventory.parts
        assert part["id"] in inv_by_slot_id[slot], f"Starter part {part['id']} missing from GML inventory.parts.{slot}"
        gml_part = inv_by_slot_id[slot][part["id"]]
        for k, v in part.items():
            assert gml_part.get(k) == v, f"Starter part {part['id']} field {k}: JSON={v!r} vs GML={gml_part.get(k)!r}"
        starter_build[slot] = part

    # skip_tutorial() alignment
    sk = gml["skip_tutorial_parts"]
    assert sp["heads"][0]["id"] == sk["head"]["id"] == "hd_vanguard_01"
    assert sp["torsos"][0]["id"] == sk["core"]["id"] == "tr_aegis_03"
    assert sp["weapons"][0]["id"] == sk["weapon"]["id"] == "wp_starter_mg_90"

    stats = compute_mech_stats(starter_build)
    assert stats["net_power"] == 18, f"Expected starter net_power == +18 MW, got {stats['net_power']}"
    assert stats["armor_rating"] == 1340
    assert stats["total_mass"] == 86
    assert stats["walk_speed"] == 29
    assert stats["boost_speed"] == 64
    assert stats["combat_rating"] == 464
    print(
        "[PASS] Check 2: starter_parts (6x1), GML inventory.parts & skip_tutorial() alignment, "
        f"net_power=+{stats['net_power']} MW, armor={stats['armor_rating']}, mass={stats['total_mass']}t, boost={stats['boost_speed']}."
    )
    return starter_build, stats


def check_3_fabrication_catalog_grounding(data, gml):
    fab = data["fabrication_catalog"]
    assert set(fab.keys()) == set(SLOTS)

    # Index GML sources
    mcc_by_id = {}
    for slot, arr in gml["modular_catalog"].items():
        for p in arr:
            mcc_by_id[p["id"]] = (slot, p)
    assert len(mcc_by_id) == 30, f"Expected 30 modular_crafting_catalog IDs, found {len(mcc_by_id)}"

    inv_by_id = {}
    for slot, arr in gml["inventory_parts"].items():
        for p in arr:
            inv_by_id[p["id"]] = (slot, p)

    expected_starter_ids = {
        "hd_vanguard_01", "tr_aegis_03", "am_colossus_01",
        "lg_vanguard_01", "bp_heavy_01", "wp_starter_mg_90",
    }
    assert set(inv_by_id.keys()) == expected_starter_ids, (
        f"Starter inventory.parts must contain ONLY the 6 starter parts, got {set(inv_by_id.keys())}"
    )

    non_starter_legacy_ids = {
        "hd_sniper_03", "am_brawler_03", "lg_fortress_03", "bp_coolant_03",
        "wp_kinetic_rifle", "wp_heavy_autocannon", "wp_beam_carbine",
    }

    fab_by_id = {}
    for slot in SLOTS:
        for entry in fab[slot]:
            pid = entry["id"]
            assert pid not in fab_by_id, f"Duplicate recipe id {pid}"
            assert entry["slot"] == slot
            fab_by_id[pid] = entry

    expected_ids = set(mcc_by_id.keys()) | non_starter_legacy_ids
    assert len(fab_by_id) == 37, f"Expected 37 fabrication recipes, got {len(fab_by_id)}"
    assert set(fab_by_id.keys()) == expected_ids, (
        f"ID mismatch! Missing={expected_ids - set(fab_by_id.keys())}, "
        f"Extra={set(fab_by_id.keys()) - expected_ids}"
    )
    assert "am_sabot_04" not in fab_by_id and "wp_beam_mg_04" not in fab_by_id

    stat_fields_by_slot = {
        "heads": ("armor", "mass", "power_draw"),
        "torsos": ("armor", "mass", "power_output"),
        "arms": ("armor", "mass", "power_draw"),
        "legs": ("armor", "mass", "power_draw", "base_speed"),
        "backpacks": ("armor", "mass", "power_draw", "boost_bonus"),
        "weapons": ("armor", "mass", "power_draw", "damage"),
    }

    fork_parts = {
        "tr_sol_05", "bp_tachyon_05",
        "am_aerogel_04", "lg_aerogel_04", "bp_aerogel_04",
        "lg_damascus_05",
    }

    for pid, entry in fab_by_id.items():
        slot = entry["slot"]
        if pid in mcc_by_id:
            gml_slot, gml_p = mcc_by_id[pid]
            assert gml_slot == slot
            # Verify modular_crafting_catalog alloy, qty, cost_cr, req_tech_id match
            rec = entry["recipe"]
            assert rec["req_alloy"] == gml_p["req_alloy"], f"{pid} req_alloy mismatch"
            assert rec["req_alloy_qty"] == gml_p["req_alloy_amount"], f"{pid} req_alloy_qty mismatch"
            assert rec["cost_cr"] == gml_p["cost_cr"], f"{pid} cost_cr mismatch"
            gml_tids = gml_p["req_tech_id"] if isinstance(gml_p["req_tech_id"], list) else [gml_p["req_tech_id"]]
            assert rec["req_tech_ids"] == gml_tids, f"{pid} req_tech_ids {rec['req_tech_ids']} vs GML {gml_tids}"
            for f in stat_fields_by_slot[slot]:
                assert entry[f] == gml_p[f], f"{pid}.{f}: JSON={entry[f]} vs GML={gml_p[f]}"

        rec = entry["recipe"]
        assert rec["req_alloy"] in gml["alloy_catalog"], f"{pid} invalid req_alloy {rec['req_alloy']}"
        expected_crucible_tier = gml["alloy_tier_map"][rec["req_alloy"]]
        assert rec["req_crucible_tier"] == expected_crucible_tier, (
            f"{pid} req_crucible_tier={rec['req_crucible_tier']} != is_alloy_unlocked({rec['req_alloy']}) tier {expected_crucible_tier}"
        )
        assert isinstance(rec["req_tech_ids"], list) and len(rec["req_tech_ids"]) >= 1, f"{pid} empty req_tech_ids"
        for tid in rec["req_tech_ids"]:
            assert tid in gml["tech_db"], f"{pid} unknown tech_id {tid}"
        expected_tech_tier = max((gml["tech_db"][tid]["tier"] for tid in rec["req_tech_ids"]), default=0)
        assert rec["req_tech_tier"] == expected_tech_tier, (
            f"{pid} req_tech_tier={rec['req_tech_tier']} != max(tech_db.tier)={expected_tech_tier}"
        )

        if pid in fork_parts:
            assert len(rec["req_tech_ids"]) == 2, f"Fork part {pid} must have 2 OR tech_ids, got {rec['req_tech_ids']}"
            # Verify tech DB actually declares them mutually exclusive
            t0, t1 = rec["req_tech_ids"]
            assert t1 in gml["tech_db"][t0].get("mutually_exclusive_with", []), f"{pid} fork techs {t0}/{t1} not mutually exclusive"
        else:
            assert len(rec["req_tech_ids"]) == 1, f"Non-fork part {pid} should have 1 tech_id"

        # Verify salvage_inputs point to real inventory.alloys or inventory.raw_materials fields
        assert isinstance(rec["salvage_inputs"], list) and len(rec["salvage_inputs"]) >= 1
        for sv in rec["salvage_inputs"]:
            if sv["pool"] == "inventory.alloys":
                assert sv["id"] in gml["inventory_alloys"], f"{pid} invalid salvage alloy {sv['id']}"
            elif sv["pool"] == "inventory.raw_materials":
                assert sv["id"] in gml["raw_materials"], f"{pid} invalid salvage raw_material {sv['id']}"
            else:
                raise AssertionError(f"{pid} invalid salvage pool {sv['pool']}")
            assert sv["qty"] > 0

    print("[PASS] Check 3: fabrication_catalog GML grounding (30 MCC + 7 legacy = 37 recipes, 6 fork OR-techs, req_tech_tier/req_crucible_tier, alloys/techs/salvage).")
    return fab_by_id


def resolve_machining_zone(zones, cursor_pos):
    for zone_name, z in zones.items():
        for iv in z["intervals"]:
            lo_ok = (cursor_pos >= iv["min"]) if iv["min_inclusive"] else (cursor_pos > iv["min"])
            hi_ok = (cursor_pos <= iv["max"]) if iv["max_inclusive"] else (cursor_pos < iv["max"])
            if lo_ok and hi_ok:
                return zone_name, z
    raise AssertionError(f"Cursor position {cursor_pos} fell into no zone!")


def simulate_machining_step(part_def, zones, scaling_cfg, cursor_pos, scarcity_mult=1.0, abort=False):
    """Simulate a single-stage CNC machining attempt on an isolated state snapshot."""
    recipe = part_def["recipe"]
    eff_cr = gml_round(recipe["cost_cr"] * scarcity_mult)
    state = {
        "funds": 500000,
        "alloy": 10,
        "salvage": {sv["id"]: 200 for sv in recipe["salvage_inputs"]},
        "item_slag": 0,
        "crafted_part": None,
    }
    if abort:
        return {"aborted": True, "state": state, "delta_funds": 0, "delta_alloy": 0, "delta_slag": 0}

    zname, z = resolve_machining_zone(zones, cursor_pos)
    if not z["passed"]:
        setup_fee = math.floor(eff_cr * z["setup_fee_pct"])
        state["funds"] -= setup_fee
        # 100% alloy & salvage refund (not consumed)
        state["item_slag"] += z["award_slag"]
        return {
            "aborted": False,
            "zone": zname,
            "grade": z["grade"],
            "passed": False,
            "state": state,
            "delta_funds": -setup_fee,
            "delta_alloy": 0,
            "delta_slag": z["award_slag"],
        }

    # Passed: consume credits, alloy, salvage
    state["funds"] -= eff_cr
    state["alloy"] -= recipe["req_alloy_qty"]
    for sv in recipe["salvage_inputs"]:
        state["salvage"][sv["id"]] -= sv["qty"]

    slot = part_def["slot"]
    sc = scaling_cfg[slot]
    grade = z["grade"]
    mult = z["primary_stat_mult"]
    built = {
        "id": part_def["id"],
        "name": part_def["name"] if grade == "B" else f"{part_def['name']} [{grade}]",
        "slot": slot,
        "quality_grade": grade,
        "bonus": part_def["bonus"],
        "mass": max(sc["mass_min"], math.floor(part_def["mass"] * z["mass_mult"])),
        "cost_cr": max(2000, min(15000, math.floor(recipe["cost_cr"] * 0.25))),
    }
    for tgt in sc["primary_stat_targets"]:
        val = gml_round(part_def[tgt] * mult)
        if tgt == "power_output" and sc.get("apply_power_output_delta"):
            val += z["power_output_delta"]
        built[tgt] = val

    if slot != "torsos":
        built["power_draw"] = max(sc["power_draw_min"], part_def["power_draw"] + z["power_draw_delta"])

    state["crafted_part"] = built
    return {
        "aborted": False,
        "zone": zname,
        "grade": grade,
        "passed": True,
        "state": state,
        "delta_funds": -eff_cr,
        "delta_alloy": -recipe["req_alloy_qty"],
        "delta_slag": 0,
    }


def check_4_machining_simulation(data, fab_by_id):
    mm = data["machining_minigame"]
    zones = mm["zones"]
    scaling_cfg = mm["stat_scaling_by_slot"]

    # Boundary coverage over [0.0, 1.0]
    boundary_cases = [
        (0.00, "FAIL_LOW", "F", False),
        (0.1999, "FAIL_LOW", "F", False),
        (0.20, "PASS_STANDARD", "B", True),
        (0.3399, "PASS_STANDARD", "B", True),
        (0.34, "BONUS_PRECISION", "A", True),
        (0.4399, "BONUS_PRECISION", "A", True),
        (0.44, "BONUS_MASTERWORK", "S", True),
        (0.50, "BONUS_MASTERWORK", "S", True),
        (0.56, "BONUS_MASTERWORK", "S", True),
        (0.5601, "BONUS_PRECISION", "A", True),
        (0.66, "BONUS_PRECISION", "A", True),
        (0.6601, "PASS_STANDARD", "B", True),
        (0.80, "PASS_STANDARD", "B", True),
        (0.8001, "FAIL_HIGH", "F", False),
        (1.00, "FAIL_HIGH", "F", False),
    ]
    for pos, exp_zone, exp_grade, exp_pass in boundary_cases:
        zn, zv = resolve_machining_zone(zones, pos)
        assert zn == exp_zone and zv["grade"] == exp_grade and zv["passed"] is exp_pass, (
            f"Zone mismatch at {pos}: got {(zn, zv['grade'], zv['passed'])}"
        )

    # Verify assembly_cost_cr across all 37 catalog recipes
    for pid, p in fab_by_id.items():
        expected_asm = max(2000, min(15000, math.floor(p["recipe"]["cost_cr"] * 0.25)))
        assert p["assembly_cost_cr"] == expected_asm, (
            f"{pid} assembly_cost_cr={p['assembly_cost_cr']} != expected {expected_asm}"
        )

    # Verify FAIL_LOW & FAIL_HIGH refunds, 25% setup fee, +1 slag, and ESC abort
    sample_wp = fab_by_id["wp_rail_03"]  # cost_cr = 85000
    res_abort = simulate_machining_step(sample_wp, zones, scaling_cfg, 0.50, scarcity_mult=1.2, abort=True)
    assert res_abort["delta_funds"] == 0 and res_abort["delta_alloy"] == 0 and res_abort["delta_slag"] == 0
    assert all(v == 200 for v in res_abort["state"]["salvage"].values())

    for fail_pos in (0.10, 0.90):
        res_fail = simulate_machining_step(sample_wp, zones, scaling_cfg, fail_pos, scarcity_mult=1.2, abort=False)
        assert not res_fail["passed"]
        assert res_fail["delta_alloy"] == 0
        assert all(v == 200 for v in res_fail["state"]["salvage"].values())
        assert res_fail["delta_funds"] == -math.floor(gml_round(85000 * 1.2) * 0.25)
        assert res_fail["delta_slag"] == 1

    # Verify S-grade power_draw >= 1 clamp on a power_draw==1 part (and also power_draw==2 part -> 1)
    hd_low_draw = dict(fab_by_id["hd_vanguard_01"])  # power_draw = 2 -> S gives 1
    res_s_hd = simulate_machining_step(hd_low_draw, zones, scaling_cfg, 0.50)
    assert res_s_hd["state"]["crafted_part"]["power_draw"] == 1
    hd_min_draw = dict(hd_low_draw, power_draw=1)
    res_s_clamp = simulate_machining_step(hd_min_draw, zones, scaling_cfg, 0.50)
    assert res_s_clamp["state"]["crafted_part"]["power_draw"] == 1, "S-grade power_draw must clamp >= 1"

    # Verify A & S scaling across all 6 slot types
    test_parts = [
        ("heads", fab_by_id["hd_cyclops_03"]),
        ("torsos", fab_by_id["tr_sol_05"]),
        ("arms", fab_by_id["am_adamant_03"]),
        ("legs", fab_by_id["lg_aerogel_04"]),
        ("backpacks", fab_by_id["bp_tachyon_05"]),
        ("weapons", fab_by_id["wp_tachyon_05"]),
    ]
    for slot, pdef in test_parts:
        res_b = simulate_machining_step(pdef, zones, scaling_cfg, 0.25)["state"]["crafted_part"]
        res_a = simulate_machining_step(pdef, zones, scaling_cfg, 0.38)["state"]["crafted_part"]
        res_s = simulate_machining_step(pdef, zones, scaling_cfg, 0.50)["state"]["crafted_part"]
        assert res_b["name"] == pdef["name"]
        assert res_a["name"] == f"{pdef['name']} [A]"
        assert res_s["name"] == f"{pdef['name']} [S]"
        assert res_s["armor"] > res_a["armor"] > res_b["armor"]
        assert res_s["mass"] <= res_a["mass"] <= res_b["mass"]
        assert res_b["cost_cr"] == pdef["assembly_cost_cr"]
        if slot == "torsos":
            assert res_s["power_output"] == gml_round(pdef["power_output"] * 1.15) + 2
            assert res_a["power_output"] == gml_round(pdef["power_output"] * 1.08) + 1
        elif slot == "legs":
            assert res_s["base_speed"] == gml_round(pdef["base_speed"] * 1.15)
        elif slot == "backpacks":
            assert res_s["boost_bonus"] == gml_round(pdef["boost_bonus"] * 1.15)
        elif slot == "weapons":
            assert res_s["damage"] == gml_round(pdef["damage"] * 1.15)

    print("[PASS] Check 4: 1-stage machining simulation (all 15 zone boundaries, 37 assembly_cost_cr, fail refund/fee/slag, ESC abort, A/S scaling & clamp).")


def eval_role_clause(stats, clause):
    for key, threshold in clause.items():
        if key.startswith("min_"):
            stat_name = key[len("min_"):]
            if stats[stat_name] < threshold:
                return False
        elif key.startswith("max_") and key.endswith("_exclusive"):
            stat_name = key[len("max_"):-len("_exclusive")]
            if not (stats[stat_name] < threshold):
                return False
        elif key.startswith("max_"):
            stat_name = key[len("max_"):]
            if stats[stat_name] > threshold:
                return False
        else:
            raise AssertionError(f"Unsupported chassis_roles clause key: {key}")
    return True


def classify_mech_role_from_json(stats, chassis_roles):
    for role_def in sorted(chassis_roles, key=lambda r: r["priority"]):
        rules = role_def["rules"]
        if rules.get("default"):
            return role_def["id"]
        if "any_of" in rules:
            if any(eval_role_clause(stats, cl) for cl in rules["any_of"]):
                return role_def["id"]
        elif "all_of" in rules:
            if all(eval_role_clause(stats, cl) for cl in rules["all_of"]):
                return role_def["id"]
        else:
            raise AssertionError(f"Unsupported rules structure in {role_def['id']}: {rules}")
    raise AssertionError("No chassis_roles rule matched!")


def classify_mech_role(stats):
    ar = stats["armor_rating"]
    tm = stats["total_mass"]
    np = stats["net_power"]
    bs = stats["boost_speed"]
    wd = stats["weapon_damage"]

    if (ar >= 1480 and tm >= 95) or ar >= 1620:
        return "HEAVY_SIEGE_WALL"
    if bs >= 100 and tm <= 68 and ar < 1180:
        return "INTERCEPTOR_SKIRMISHER"
    if np >= 20 and bs >= 90 and ar >= 1100:
        return "DEEP_VOID_VANGUARD"
    if wd >= 240 and np >= 12:
        return "PRECISION_STRIKER"
    if (wd >= 150 and bs >= 70 and ar >= 1150) or (ar >= 1360 and wd >= 150):
        return "RAIDER_BRAWLER"
    return "MULTI_ROLE_MAINSTAY"


def score_mech_for_faction(stats, role, profile, data):
    # Hard gates
    hg = profile["hard_gates"]
    gates_ok = (stats["net_power"] >= hg["min_net_power"]) and (stats["armor_rating"] >= hg["min_armor_rating"])

    # Normalized sub-scores around baseline references (100 = baseline_ref)
    refs = data["stat_based_faction_roles"]["engineered_stat_inputs"]
    s_armor = 100.0 * (stats["armor_rating"] / refs["Armor"]["baseline_ref"])
    s_speed = 100.0 * (stats["boost_speed"] / refs["Speed"]["baseline_ref"])
    s_power = 100.0 * (max(1.0, stats["net_power"]) / refs["Power"]["baseline_ref"])
    s_wpn = 100.0 * (stats["weapon_damage"] / refs["Weaponry"]["baseline_ref_weapon_damage"])

    mode = profile["mass_mode"]
    tm = stats["total_mass"]
    if mode == "LIGHT":
        s_mass = max(40.0, min(150.0, gml_round(100.0 * (75.0 / max(40.0, tm)))))
    elif mode == "HEAVY":
        s_mass = max(60.0, min(130.0, gml_round(100.0 * (tm / 95.0))))
    else:
        s_mass = max(60.0, min(125.0, gml_round(100.0 * (85.0 / max(45.0, tm)))))

    w = profile["weights_5stat"]
    base_5stat = (
        s_armor * w["armor"]
        + s_speed * w["speed"]
        + s_power * w["power"]
        + s_mass * w["mass_efficiency"]
        + s_wpn * w["weaponry"]
    )
    mass_delta = max(-8.0, min(8.0, (s_mass - 100.0) * w["mass_efficiency"]))
    bonuses = data["stat_based_faction_roles"]["role_synergy_bonuses"]
    if role in profile["preferred_roles"]:
        role_bonus = bonuses["preferred_role_pts"]
    elif role in profile["secondary_roles"]:
        role_bonus = bonuses["secondary_role_pts"]
    else:
        role_bonus = bonuses["other_role_pts"]

    return {
        "gates_ok": gates_ok,
        "base_5stat": base_5stat,
        "mass_score": s_mass,
        "mass_delta": mass_delta,
        "role_bonus": role_bonus,
        "total_score": (base_5stat + role_bonus) if gates_ok else -1.0,
    }


def check_5_roles_and_procurement(data, gml, starter_build, starter_stats, fab_by_id):
    sfr = data["stat_based_faction_roles"]
    assert "final_hull" not in sfr["engineered_stat_inputs"]["Armor"]["gml_fields"], (
        "final_hull (0.55x scaled HP) must NOT appear in Armor.gml_fields"
    )

    # 5a. Starter suit -> MULTI_ROLE_MAINSTAY (verified via JSON rules + reference helper)
    starter_role = classify_mech_role_from_json(starter_stats, sfr["chassis_roles"])
    assert starter_role == classify_mech_role(starter_stats) == "MULTI_ROLE_MAINSTAY", (
        f"Starter suit classified as {starter_role}, expected MULTI_ROLE_MAINSTAY"
    )

    # 5b. Construct valid positive-power 6-part builds from starter_parts + fabrication_catalog
    # verifying all 6 chassis_roles are reachable
    sp = data["starter_parts"]
    pool = {slot: [sp[slot][0]] + list(data["fabrication_catalog"][slot]) for slot in SLOTS}
    by_id = {slot: {p["id"]: p for p in pool[slot]} for slot in SLOTS}

    archetype_specs = {
        "HEAVY_SIEGE_WALL": ("hd_damascus_04", "tr_damascus_04", "am_adamant_03", "lg_damascus_05", "bp_heavy_01", "wp_rail_03"),
        "INTERCEPTOR_SKIRMISHER": ("hd_aether_02", "tr_phantom_03", "am_aerogel_04", "lg_aerogel_04", "bp_vernier_02", "wp_beam_carbine"),
        "DEEP_VOID_VANGUARD": ("hd_tachyon_05", "tr_sol_05", "am_aerogel_04", "lg_aerogel_04", "bp_tachyon_05", "wp_vulcan_01"),
        "PRECISION_STRIKER": ("hd_sniper_03", "tr_hyperion_02", "am_vernier_02", "lg_vanguard_01", "bp_coolant_03", "wp_sol_04"),
        "RAIDER_BRAWLER": ("hd_vanguard_01", "tr_aegis_03", "am_brawler_03", "lg_stratos_02", "bp_vernier_02", "wp_heavy_autocannon"),
        "MULTI_ROLE_MAINSTAY": ("hd_vanguard_01", "tr_aegis_03", "am_colossus_01", "lg_vanguard_01", "bp_heavy_01", "wp_starter_mg_90"),
    }

    archetype_stats = {}
    for expected_role, ids in archetype_specs.items():
        build = {slot: by_id[slot][pid] for slot, pid in zip(SLOTS, ids)}
        st = compute_mech_stats(build)
        assert st["net_power"] >= 0, f"Build for {expected_role} has negative net_power {st['net_power']}"
        derived_json = classify_mech_role_from_json(st, sfr["chassis_roles"])
        derived = classify_mech_role(st)
        assert derived_json == derived == expected_role, (
            f"Build {ids} derived_json={derived_json}, derived={derived}, expected {expected_role}; stats={st}"
        )
        archetype_stats[expected_role] = st

    # Verify JSON rule definitions match our classify_mech_role order & count
    json_role_ids = [r["id"] for r in sfr["chassis_roles"]]
    assert json_role_ids == [
        "HEAVY_SIEGE_WALL",
        "INTERCEPTOR_SKIRMISHER",
        "DEEP_VOID_VANGUARD",
        "PRECISION_STRIKER",
        "RAIDER_BRAWLER",
        "MULTI_ROLE_MAINSTAY",
    ]

    # 5c. Faction procurement profiles: weights_5stat == 1.00, legacy_4stat_weights, hard_gates
    profiles = sfr["faction_procurement_profiles"]
    assert set(profiles.keys()) == set(FACTIONS)
    for fid in FACTIONS:
        prof = profiles[fid]
        w5 = prof["weights_5stat"]
        w_sum = sum(w5.values())
        assert abs(w_sum - 1.0) < 1e-6, f"{fid} weights_5stat sum={w_sum}"
        if fid in gml["incumbent_doctrines"]:
            assert prof["legacy_4stat_weights"] == gml["incumbent_doctrines"][fid]["weights"], (
                f"{fid} legacy_4stat_weights mismatch vs GML incumbent_doctrines"
            )
        mpc = gml["mp_contracts"][fid]
        hg = prof["hard_gates"]
        assert hg["req_armor_base"] == mpc["req_armor"]
        assert hg["req_armor_mult"] == 4.5
        assert hg["min_armor_rating"] == gml_round(mpc["req_armor"] * 4.5), (
            f"{fid} min_armor_rating={hg['min_armor_rating']} vs round({mpc['req_armor']}*4.5)={gml_round(mpc['req_armor']*4.5)}"
        )

    # 5d. Verify procurement scoring differentiates faction preferences sensibly
    # Terran Coalition (faction_a) prefers HEAVY_SIEGE_WALL over INTERCEPTOR_SKIRMISHER
    fa_heavy = score_mech_for_faction(archetype_stats["HEAVY_SIEGE_WALL"], "HEAVY_SIEGE_WALL", profiles["faction_a"], data)
    fa_light = score_mech_for_faction(archetype_stats["INTERCEPTOR_SKIRMISHER"], "INTERCEPTOR_SKIRMISHER", profiles["faction_a"], data)
    assert fa_heavy["gates_ok"] and fa_light["gates_ok"]
    assert fa_heavy["total_score"] > fa_light["total_score"], (
        f"Terran should score Heavy ({fa_heavy['total_score']:.1f}) > Interceptor ({fa_light['total_score']:.1f})"
    )

    # Outer Colonies (faction_b) prefers INTERCEPTOR_SKIRMISHER / DEEP_VOID_VANGUARD over HEAVY_SIEGE_WALL
    fb_heavy = score_mech_for_faction(archetype_stats["HEAVY_SIEGE_WALL"], "HEAVY_SIEGE_WALL", profiles["faction_b"], data)
    fb_light = score_mech_for_faction(archetype_stats["INTERCEPTOR_SKIRMISHER"], "INTERCEPTOR_SKIRMISHER", profiles["faction_b"], data)
    fb_void = score_mech_for_faction(archetype_stats["DEEP_VOID_VANGUARD"], "DEEP_VOID_VANGUARD", profiles["faction_b"], data)
    assert fb_light["total_score"] > fb_heavy["total_score"], (
        f"Colonies should score Interceptor ({fb_light['total_score']:.1f}) > Heavy ({fb_heavy['total_score']:.1f})"
    )
    assert fb_void["total_score"] > fb_heavy["total_score"]

    # Hard-gate rejection checks: negative net_power & under-armored vs faction_a (810 min_armor)
    bad_power = dict(starter_stats, net_power=-1)
    assert not score_mech_for_faction(bad_power, "MULTI_ROLE_MAINSTAY", profiles["faction_a"], data)["gates_ok"]
    low_armor = dict(starter_stats, armor_rating=800)
    assert not score_mech_for_faction(low_armor, "MULTI_ROLE_MAINSTAY", profiles["faction_a"], data)["gates_ok"]
    assert score_mech_for_faction(low_armor, "MULTI_ROLE_MAINSTAY", profiles["faction_b"], data)["gates_ok"]

    print(
        "[PASS] Check 5: All 6 chassis_roles reachable via JSON rules (starter=MULTI_ROLE_MAINSTAY, no final_hull in Armor.gml_fields), "
        "6-faction weights_5stat==1.00, incumbent parity, hard gates & role/mass scoring differentiation."
    )


def check_6_docs_78_spec_invariants():
    doc_rel = "docs/78_part_fabrication_and_stat_roles_spec.md"
    raw_bytes = open(os.path.join(ROOT, doc_rel), "rb").read()
    doc_text = raw_bytes.decode("ascii")
    non_ascii = [(idx, ch) for idx, ch in enumerate(doc_text) if ord(ch) > 127]
    assert not non_ascii, f"Non-ASCII characters found in {doc_rel}: {non_ascii[:5]}"

    # Verify load_parts_fabrication_data(); is defined and immediately invoked
    assert "load_parts_fabrication_data = function()" in doc_text
    assert re.search(r'\};\s*\n\s*load_parts_fabrication_data\(\);', doc_text), (
        f"{doc_rel} must invoke load_parts_fabrication_data(); right after definition"
    )

    # Verify incumbent_doctrines.faction_e & faction_f specify speed, mass, and combat_rating
    for fid in ("faction_e", "faction_f"):
        m_inc = re.search(rf'\b{fid}\s*:\s*\{{([^}}]+)\}}', doc_text)
        assert m_inc is not None, f"{doc_rel} missing incumbent_doctrines.{fid} snippet"
        blk = m_inc.group(1)
        for fld in ("armor", "power", "speed", "mass", "combat_rating", "weights"):
            assert re.search(rf'\b{fld}\s*:', blk), f"{doc_rel} {fid} missing field '{fld}'"

    # Verify final_hull is NOT passed raw as armor_rating; round(_fh / 0.55) fallback + 4 call sites forwarded
    assert "round(_fh / 0.55)" in doc_text, f"{doc_rel} missing round(_fh / 0.55) fallback"
    assert "NEVER pass `_fh`" in doc_text
    for line_ref in ("Draw_64.gml:6507", "Draw_64.gml:7544", "Draw_64.gml:13732", "Draw_64.gml:16649"):
        assert line_ref in doc_text, f"{doc_rel} missing start_military_trial_showcase call site {line_ref}"
    assert doc_text.count("armor_rating") >= 10

    # Verify .yyp IncludedFiles[] JSON snippet has zero trailing commas inside objects
    m_yyp = re.search(r'## 1\. `MechMakerConcept\.yyp`[\s\S]*?```json\s*([\s\S]*?)```', doc_text)
    assert m_yyp is not None, f"{doc_rel} missing .yyp JSON snippet in Section 1"
    snippet = m_yyp.group(1).strip()
    assert not re.search(r',\s*\}', snippet), f"{doc_rel} .yyp JSON snippet contains invalid ',}}' trailing comma"
    parsed_entry = json.loads(snippet.rstrip(","))
    assert parsed_entry.get("name") == "parts_fabrication.json"
    assert parsed_entry.get("filePath") == "datafiles"

    print(f"[PASS] Check 6: {doc_rel} invariants (pure ASCII, loader call, faction_e/f fields, 0.55x hull guard, .yyp JSON).")


def check_7_a060_gml_wiring():
    gm_src = read_text("objects/obj_GameManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read_text("objects/obj_HQTerminal/Step_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    fm_src = read_text("objects/obj_FactionManager/Create_0.gml")
    rt_src = read_text("scripts/scr_research_tree_system/scr_research_tree_system.gml")
    sv_src = read_text("scripts/scr_save_system/scr_save_system.gml")

    for tok in ("get_starter_parts_struct =", "load_parts_fabrication_data =", "load_parts_fabrication_data();", "is_part_recipe_unlocked =", "can_start_part_machining =", "fabricate_part_with_machining ="):
        assert tok in gm_src, f"GameManager missing {tok}"
    assert "inventory.parts = get_starter_parts_struct();" in gm_src, "reset_campaign_state missing starter parts lock"
    assert "craft_modular_part =" in gm_src and "get_scarcity_surcharge_mult" in gm_src
    assert "function scr_classify_mech_role(" in rt_src and "function scr_score_mech_for_faction(" in rt_src
    assert "faction_e:" in fm_src and "faction_f:" in fm_src and "scr_score_mech_for_faction(" in fm_src
    assert "part_fab_drawer_open = false;" in hq_c and "part_machining_active = false;" in hq_c
    assert "part_machining_active" in hq_s and "part_fab_drawer_open" in hq_s
    assert "var _ql_lbls" not in hq_d, "Manual role preset buttons _ql_lbls must be removed"
    assert "[+ FABRICATE PART]" in hq_d and "CNC PRECISION MACHINING" in hq_d
    assert 'array_push(_rf_prim_ids, "wp_kinetic_rifle")' not in hq_d and '"wp_kinetic_rifle", "wp_heavy_autocannon"' not in hq_d, "1. MY FLEET & REFIT must gate primary weapons on inventory.parts.weapons"
    assert "get_starter_parts_struct()" in sv_src, "scr_load_game() must normalize inventory.parts"
    print("[PASS] Check 7: A-060 GML wiring, role classifier, CNC machining modals, Hangar refit gate & save normalization.")


def main():
    gml = parse_gml_sources()
    data = check_1_json_and_ascii()
    starter_build, starter_stats = check_2_starter_parts(data, gml)
    fab_by_id = check_3_fabrication_catalog_grounding(data, gml)
    check_4_machining_simulation(data, fab_by_id)
    check_5_roles_and_procurement(data, gml, starter_build, starter_stats, fab_by_id)
    check_6_docs_78_spec_invariants()
    check_7_a060_gml_wiring()
    print("\nALL A-060 HEADLESS VALIDATION & SIMULATION CHECKS PASSED (EXIT 0).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
