#!/usr/bin/env python3
"""
Headless Railroad Tycoon Competitor AI Antagonist Simulation for MechMakerConcept.

Simulates and verifies all 4 Pillars of the Competitor AI Antagonist System:
  1. Per-turn Corporate AI decision loop across 5 stances:
     CLAIM_NODE, UNDERCUT_TENDER, STEAL_TECH, ROLLOUT_MS, SABOTAGE_RIVAL
     with difficulty-scaled player-targeting weight alpha_player(t, D) and
     early-game rival-vs-rival priority bias on easier modes.
  2. Solar Mining nodes[] race & resource denial across all 20 deposits
     (4 core nodes + 16 bundled nodes in datafiles/solar_mining_nodes.json),
     preserving status == "ACTIVE_MINING" for player mining, scarcity surcharges,
     and node destruction.
  3. 3-way non-destructive tech espionage (Rival -> Player, Player -> Rival,
     Rival <-> Rival) covering both blueprint leaks and alloy leaks, temporary
     R&D/royalty setbacks, market_edge_vs, and player SIGINT counter-raid.
  4. Market undercutting, 100% zero-sum Sol market share conservation,
     Path A (51% majority -> 100% Economic Takeover), Path B (Node collapse +
     Corporate HQ Strike Military Destruction with 60%/40% redistribution), and
     Rival-vs-Player non-game-over pressure.
"""

import argparse
import json
import math
import os
import random
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

CORP_IDS = ("corp_vhi", "corp_aod", "corp_rust", "corp_hats")
STANCES = ("CLAIM_NODE", "UNDERCUT_TENDER", "STEAL_TECH", "ROLLOUT_MS", "SABOTAGE_RIVAL")
RESOURCE_CLASSES = ("Tungsten", "Tritium", "Silica", "Flux")
DEFAULT_SEEDS = [101, 202, 303, 404, 505]

CORP_PROFILES = {
    "corp_vhi": {
        "name": "Valkyrie Heavy Industries",
        "ticker": "VHI",
        "faction_id": "faction_a",
        "init_share": 32.0,
        "hostility": 15,
        "base_share_price": 120,
        "cash_cr": 420000,
        "hq_max_hp": 1400,
        "hq_defense": 82,
        "security_tier": 3,
        "init_rd": 45.0,
        "bias": {"CLAIM_NODE": 18.0, "ROLLOUT_MS": 18.0, "UNDERCUT_TENDER": 4.0, "STEAL_TECH": -4.0, "SABOTAGE_RIVAL": -2.0},
        "blueprints": ["bp_vhi_ironclad_mk1", "bp_vhi_paladin_mk2"],
        "alloys": ["alloy_vhi_tungsten_glacis", "alloy_vhi_chobham_slab"],
        "preferred_resources": ("Tungsten", "Silica"),
    },
    "corp_aod": {
        "name": "Astraea Orbital Dynamics",
        "ticker": "AOD",
        "faction_id": "faction_b",
        "init_share": 27.0,
        "hostility": 20,
        "base_share_price": 135,
        "cash_cr": 380000,
        "hq_max_hp": 1200,
        "hq_defense": 76,
        "security_tier": 3,
        "init_rd": 50.0,
        "bias": {"STEAL_TECH": 18.0, "ROLLOUT_MS": 18.0, "CLAIM_NODE": 4.0, "UNDERCUT_TENDER": 2.0, "SABOTAGE_RIVAL": -6.0},
        "blueprints": ["bp_aod_aether_mk1", "bp_aod_valkyr_beam"],
        "alloys": ["alloy_aod_aerosteel_vernier", "alloy_aod_lunar_aerogel"],
        "preferred_resources": ("Tritium", "Flux"),
    },
    "corp_rust": {
        "name": "Rustworks Salvage Cartel",
        "ticker": "RUST",
        "faction_id": "faction_c",
        "init_share": 17.0,
        "hostility": 35,
        "base_share_price": 45,
        "cash_cr": 220000,
        "hq_max_hp": 1000,
        "hq_defense": 68,
        "security_tier": 2,
        "init_rd": 38.0,
        "bias": {"SABOTAGE_RIVAL": 22.0, "CLAIM_NODE": 15.0, "UNDERCUT_TENDER": 8.0, "STEAL_TECH": 4.0, "ROLLOUT_MS": 0.0},
        "blueprints": ["bp_rust_hyena_mk1", "bp_rust_shredder_mk2"],
        "alloys": ["alloy_rust_slag_composite", "alloy_rust_carbide_plate"],
        "preferred_resources": ("Tungsten", "Flux"),
    },
    "corp_hats": {
        "name": "Hyperion Advanced Tactical Systems",
        "ticker": "HATS",
        "faction_id": "faction_d",
        "init_share": 19.0,
        "hostility": 25,
        "base_share_price": 95,
        "cash_cr": 350000,
        "hq_max_hp": 1300,
        "hq_defense": 80,
        "security_tier": 4,
        "init_rd": 52.0,
        "bias": {"STEAL_TECH": 18.0, "UNDERCUT_TENDER": 18.0, "ROLLOUT_MS": 6.0, "CLAIM_NODE": 2.0, "SABOTAGE_RIVAL": 4.0},
        "blueprints": ["bp_hats_muramasa_mk1", "bp_hats_synapse_mk2"],
        "alloys": ["alloy_hats_hyperion_matrix", "alloy_hats_tachyon_superalloy"],
        "preferred_resources": ("Flux", "Silica"),
    },
}

DIFFICULTY_BASELINES = {
    "STORY": {"start_credits": 175000, "payout_mult": 1.35, "upkeep_mult": 0.75, "rival_early_bias": 20.0},
    "STANDARD": {"start_credits": 100000, "payout_mult": 1.00, "upkeep_mult": 1.00, "rival_early_bias": 10.0},
    "IRONMAN": {"start_credits": 75000, "payout_mult": 0.80, "upkeep_mult": 1.20, "rival_early_bias": 0.0},
}

CORE_NODES_SPEC = [
    {
        "id": "node_asteroid_c14",
        "name": "Asteroid Belt C-14",
        "sphere": "Asteroid Belt",
        "primary_resources": {"mat_tungsten": 4, "mat_silica_carb": 3},
        "yield_rate_primary": 4,
        "yield_rate_secondary": 3,
        "threat_level_pct": 20,
    },
    {
        "id": "node_moon_io4",
        "name": "Volcanic Moon Io-IV",
        "sphere": "Jovian Outer Sphere",
        "primary_resources": {"mat_silica_carb": 6, "mat_tungsten": 2},
        "yield_rate_primary": 6,
        "yield_rate_secondary": 2,
        "threat_level_pct": 35,
    },
    {
        "id": "node_gas_giant",
        "name": "Gas Giant Orbital Ring",
        "sphere": "Saturnian Outer Sphere",
        "primary_resources": {"mat_tritium": 3},
        "yield_rate_primary": 3,
        "yield_rate_secondary": 0,
        "threat_level_pct": 50,
    },
    {
        "id": "node_shipyard_omega",
        "name": "Derelict Shipyard Omega",
        "sphere": "Asteroid Belt",
        "primary_resources": {"mat_syn_flux": 3, "item_slag": 2},
        "yield_rate_primary": 3,
        "yield_rate_secondary": 2,
        "threat_level_pct": 65,
    },
]

TUNGSTEN_KEYS = {"mat_tungsten", "mat_074_w", "mat_026_fe", "mat_025_mn", "mat_023_v", "mat_072_hf", "mat_022_ti", "mat_024_cr"}
TRITIUM_KEYS = {"mat_tritium", "mat_002_he", "mat_001_h"}
SILICA_KEYS = {"mat_silica_carb", "mat_014_si", "mat_006_c", "mat_016_s", "mat_005_b"}
FLUX_KEYS = {"mat_syn_flux", "mat_039_y", "mat_060_nd", "mat_076_os", "mat_077_ir", "mat_011_na", "mat_003_li", "mat_090_th", "mat_114_fl", "mat_118_og"}


def classify_node_resources(primary_resources):
    """Map a node's raw resource dict to canonical resource pillars (Tungsten, Tritium, Silica, Flux)."""
    scores = {"Tungsten": 0.0, "Tritium": 0.0, "Silica": 0.0, "Flux": 0.0}
    for k, amt in primary_resources.items():
        val = float(amt)
        if k in TRITIUM_KEYS:
            # Weight He-3 / H isotopes higher due to low numeric kg density
            scores["Tritium"] += val * (6.0 if k == "mat_002_he" else 1.2)
        elif k in FLUX_KEYS:
            scores["Flux"] += val * 3.0
        elif k in SILICA_KEYS:
            scores["Silica"] += val * 1.4
        elif k in TUNGSTEN_KEYS:
            scores["Tungsten"] += val * (2.5 if k in ("mat_tungsten", "mat_074_w") else 1.0)
    ordered = [r for r, sc in sorted(scores.items(), key=lambda x: (-x[1], x[0])) if sc > 0.0]
    if not ordered:
        ordered = ["Tungsten"]
    primary = ordered[0]
    secondary = ordered[1] if len(ordered) > 1 else None
    return primary, secondary, set(ordered)


def verify_repo_baselines():
    """Read-only check confirming GML baseline constants and 16-node JSON presence."""
    gm_path = os.path.join(ROOT, "objects", "obj_GameManager", "Create_0.gml")
    nodes_path = os.path.join(ROOT, "datafiles", "solar_mining_nodes.json")
    assert os.path.isfile(gm_path), f"Missing {gm_path}"
    assert os.path.isfile(nodes_path), f"Missing {nodes_path}"

    with open(gm_path, "r", encoding="utf-8", errors="ignore") as f:
        gm_src = f.read()
    for cid in CORP_IDS:
        assert cid in gm_src, f"Missing {cid} in obj_GameManager/Create_0.gml"
    for preset in ("STORY", "IRONMAN"):
        assert preset in gm_src, f"Missing {preset} profile in obj_GameManager/Create_0.gml"

    with open(nodes_path, "r", encoding="utf-8") as f:
        data = json.load(f)
    bundled = data.get("mining_nodes", [])
    assert len(bundled) == 16, f"Expected 16 nodes in solar_mining_nodes.json, got {len(bundled)}"
    return bundled


def build_initial_nodes(bundled_nodes):
    """Build the 20-node Solar System deposit network preserving ACTIVE_MINING on C-14."""
    nodes = []
    for cn in CORE_NODES_SPEC:
        prim, sec, res_set = classify_node_resources(cn["primary_resources"])
        is_c14 = cn["id"] == "node_asteroid_c14"
        nodes.append({
            "id": cn["id"],
            "name": cn["name"],
            "sphere": cn["sphere"],
            "primary_resource": prim,
            "secondary_resource": sec,
            "resource_set": res_set,
            "yield_rate_primary": cn["yield_rate_primary"],
            "yield_rate_secondary": cn["yield_rate_secondary"],
            "threat_level_pct": cn["threat_level_pct"],
            "owner_id": "player" if is_c14 else "unclaimed",
            "status": "ACTIVE_MINING" if is_c14 else "UNCLAIMED",
            "fortification_tier": 1 if is_c14 else 0,
            "node_hp": 140 if is_c14 else 100,
            "node_max_hp": 140 if is_c14 else 100,
            "garrison_cr": 95 if is_c14 else 80,
            "disrupted_turns": 0,
        })

    for bn in bundled_nodes:
        prim_res = bn.get("primary_resources", {})
        prim, sec, res_set = classify_node_resources(prim_res)
        base_kg = bn.get("base_daily_yield_kg", 4000)
        nodes.append({
            "id": bn["id"],
            "name": bn["name"],
            "sphere": bn.get("sphere", "Asteroid Belt"),
            "primary_resource": prim,
            "secondary_resource": sec,
            "resource_set": res_set,
            "yield_rate_primary": max(2, int(base_kg // 1000)),
            "yield_rate_secondary": max(1, int(base_kg // 2000)),
            "threat_level_pct": 25 + int(bn.get("required_tech_tier", 1)) * 6,
            "owner_id": "unclaimed",
            "status": "UNCLAIMED",
            "fortification_tier": 0,
            "node_hp": 100,
            "node_max_hp": 100,
            "garrison_cr": 25,
            "disrupted_turns": 0,
        })
    assert len(nodes) == 20, f"Expected 20 total nodes, got {len(nodes)}"
    return nodes


class CompetitorAISimulator:
    """Deterministic simulation of the Competitor AI Antagonist System."""

    def __init__(self, difficulty="STANDARD", seed=101, max_turns=30, bundled_nodes=None):
        assert difficulty in DIFFICULTY_BASELINES
        self.difficulty = difficulty
        self.prof = DIFFICULTY_BASELINES[difficulty]
        self.rng = random.Random(seed)
        self.max_turns = max_turns
        self.current_turn = 0
        self.timeline_era = 1

        if bundled_nodes is None:
            bundled_nodes = verify_repo_baselines()
        self.nodes = build_initial_nodes(bundled_nodes)
        # Initial corporate territorial footprints (docs/75 Section 3.2)
        seed_ownership = {
            "node_earth_baikal": "corp_vhi",
            "node_luna_shackleton": "corp_aod",
            "node_mars_marineris": "corp_rust",
            "node_jov_callisto_foundry": "corp_hats",
        }
        for n in self.nodes:
            if n["id"] in seed_ownership:
                n["owner_id"] = seed_ownership[n["id"]]
                n["status"] = "CORP_CONTROLLED"
                n["fortification_tier"] = 1
                n["node_hp"] = 140
                n["node_max_hp"] = 140
                n["garrison_cr"] = 100

        # Player state
        self.player_treasury = float(self.prof["start_credits"])
        self.pmc_market_share_pct = 5.0
        self.sol_monopoly_achieved = False
        self.assembly_lines = 1
        self.flagship_mining_tier = 1
        self.flagship_sigint_tier = 1
        self.player_rd_progress = 20.0
        self.player_owned_blueprints = ["bp_pmc_ironclad_01", "bp_pmc_aegis_02"]
        self.player_owned_alloys = ["alloy_vanguard_comp", "alloy_adamantine_carbide"]
        self.player_alloy_stock = {"alloy_vanguard_comp": 12}
        self.player_raw_materials = {"Tungsten": 30, "Tritium": 12, "Silica": 40, "Flux": 12}
        self.player_stolen_blueprints = []
        self.player_leaked_alloys = []
        self.player_royalty_setback_turns = 0
        self.player_rd_freeze_turns = 0
        self.player_market_edge_vs = {}
        self.player_hq_raids_survived = 0
        self.player_contract_undercut_penalty_turns = 0
        self.player_instant_buyout_gameover = False

        # Resource denial surcharges per canonical resource
        self.scarcity_surcharge_pct = {r: 0.0 for r in RESOURCE_CLASSES}
        self.scarcity_ever_activated = {r: False for r in RESOURCE_CLASSES}
        self.scarcity_ever_cleared = {r: False for r in RESOURCE_CLASSES}
        self.resources_contested_by_player = {"Tungsten"}
        self.resources_contested_by_rivals = set()

        # Rival Corporations
        self.corps = {}
        for cid in CORP_IDS:
            cp = CORP_PROFILES[cid]
            hostility_mat = {"player": cp["hostility"]}
            for other in CORP_IDS:
                if other != cid:
                    hostility_mat[other] = 22
            self.corps[cid] = {
                "id": cid,
                "name": cp["name"],
                "ticker": cp["ticker"],
                "faction_id": cp["faction_id"],
                "market_share_pct": float(cp["init_share"]),
                "hostility_pct": cp["hostility"],
                "hostility_matrix": hostility_mat,
                "base_share_price": cp["base_share_price"],
                "share_price_cr": cp["base_share_price"],
                "total_shares": 100000,
                "player_shares": 0,
                "player_equity_pct": 0.0,
                "controlling_interest": False,
                "dividend_per_turn": 0,
                "cash_cr": float(cp["cash_cr"]),
                "mineral_stock": {"Tungsten": 10, "Tritium": 6, "Silica": 10, "Flux": 5},
                "controlled_node_ids": [],
                "peak_node_count": 0,
                "destroyed_nodes_count": 0,
                "hq_hp": cp["hq_max_hp"],
                "hq_max_hp": cp["hq_max_hp"],
                "hq_defense_rating": cp["hq_defense"],
                "security_tier": cp["security_tier"],
                "ms_era": 1,
                "reverse_engineering_progress": float(cp["init_rd"]),
                "rollout_momentum_turns": 0,
                "undercut_active_turns": 0,
                "undercut_target_id": "",
                "scandal_turns": 0,
                "royalty_setback_turns": 0,
                "rd_freeze_turns": 0,
                "is_acquired": False,
                "is_destroyed": False,
                "is_eliminated": False,
                "elimination_path": "",
                "last_stance": "",
                "stance_history": [],
                "owned_blueprints": list(cp["blueprints"]),
                "owned_alloys": list(cp["alloys"]),
                "stolen_blueprints": [],
                "leaked_alloys": [],
                "market_edge_vs": {},
            }
            self.calculate_share_price(cid)

        # Telemetry & verification counters
        self.stance_counts = {s: 0 for s in STANCES}
        self.early_actions_total = 0
        self.early_actions_player = 0
        self.late_actions_total = 0
        self.late_actions_player = 0
        self.espionage_events = []  # {direction, leak_type, attacker, victim, ...}
        self.counter_raids_executed = 0
        self.max_zero_sum_error = 0.0
        self.max_treasury_seen = self.player_treasury
        self.min_treasury_seen = self.player_treasury
        self.min_pmc_share_seen = self.pmc_market_share_pct
        self.active_mining_preserved = True

        self.sync_corp_nodes()
        self.recompute_scarcity_penalties()
        self.assert_zero_sum()

    def active_corps(self):
        return [c for c in self.corps.values() if not (c["is_acquired"] or c["is_destroyed"])]

    def active_corp_ids(self):
        return [cid for cid in CORP_IDS if not (self.corps[cid]["is_acquired"] or self.corps[cid]["is_destroyed"])]

    def assert_zero_sum(self):
        total = self.pmc_market_share_pct + sum(c["market_share_pct"] for c in self.active_corps())
        err = abs(total - 100.0)
        if err > self.max_zero_sum_error:
            self.max_zero_sum_error = err
        assert err <= 1e-6, f"Zero-sum share violation: total={total} (err={err})"
        for cid, c in self.corps.items():
            if c["is_acquired"] or c["is_destroyed"]:
                assert abs(c["market_share_pct"]) <= 1e-6, f"Eliminated corp {cid} retained share {c['market_share_pct']}"
        assert not math.isnan(self.player_treasury), "NaN in player_treasury"

    def alpha_player(self, turn):
        pmc = self.pmc_market_share_pct
        if self.difficulty == "STORY":
            val = 0.20 + 0.018 * (turn - 1) + (0.15 if pmc >= 25.0 else 0.0)
            return max(0.20, min(0.75, val))
        if self.difficulty == "IRONMAN":
            val = 0.65 + 0.025 * (turn - 1) + (0.25 if pmc >= 15.0 else 0.0)
            return max(0.65, min(1.35, val))
        val = 0.40 + 0.022 * (turn - 1) + (0.20 if pmc >= 20.0 else 0.0)
        return max(0.40, min(1.05, val))

    def transfer_share(self, from_id, to_id, requested_amt):
        """Zero-sum transfer of market share respecting PMC 5% floor and active rival 1% floor."""
        if requested_amt <= 0.0 or from_id == to_id:
            return 0.0
        if from_id == "player":
            avail = max(0.0, self.pmc_market_share_pct - 5.0)
        else:
            fc = self.corps[from_id]
            if fc["is_acquired"] or fc["is_destroyed"]:
                return 0.0
            avail = max(0.0, fc["market_share_pct"] - 1.0)
        amt = round(min(float(requested_amt), avail), 4)
        if amt <= 0.0:
            return 0.0

        if from_id == "player":
            self.pmc_market_share_pct = round(self.pmc_market_share_pct - amt, 4)
        else:
            self.corps[from_id]["market_share_pct"] = round(self.corps[from_id]["market_share_pct"] - amt, 4)

        if to_id == "player":
            self.pmc_market_share_pct = round(self.pmc_market_share_pct + amt, 4)
        else:
            self.corps[to_id]["market_share_pct"] = round(self.corps[to_id]["market_share_pct"] + amt, 4)

        # Snap tiny floating drift onto recipient so sum is exact 100.0
        drift = round(100.0 - (self.pmc_market_share_pct + sum(c["market_share_pct"] for c in self.active_corps())), 6)
        if abs(drift) > 0:
            if to_id == "player":
                self.pmc_market_share_pct += drift
            else:
                self.corps[to_id]["market_share_pct"] += drift
        self.assert_zero_sum()
        return amt

    def redistribute_gain_zero_sum(self, recipient_id, target_gain):
        """Give recipient_id +target_gain% momentum while drawing proportionally from other entities above floors."""
        donors = []
        if recipient_id != "player" and self.pmc_market_share_pct > 5.0:
            donors.append(("player", self.pmc_market_share_pct - 5.0))
        for cid in self.active_corp_ids():
            if cid != recipient_id and self.corps[cid]["market_share_pct"] > 1.0:
                donors.append((cid, self.corps[cid]["market_share_pct"] - 1.0))
        total_avail = sum(av for _, av in donors)
        if total_avail <= 0.0:
            return 0.0
        gain = min(float(target_gain), total_avail)
        moved = 0.0
        for did, av in donors:
            share_take = round(gain * (av / total_avail), 4)
            if share_take > 0:
                moved += self.transfer_share(did, recipient_id, share_take)
        return moved

    def calculate_share_price(self, corp_id):
        c = self.corps[corp_id]
        if c["is_acquired"] or c["is_destroyed"]:
            c["share_price_cr"] = 0
            c["dividend_per_turn"] = 0
            return 0
        era_mult = 1.0 + max(0, self.timeline_era - 1) * 0.35
        share_mult = c["market_share_pct"] / 25.0
        scandal_mult = 0.75 if c["hostility_pct"] > 60 else (0.85 if c["scandal_turns"] > 0 else 1.0)
        distress = max(0.55, 1.0 - 0.12 * c["destroyed_nodes_count"] - (0.10 if c["undercut_active_turns"] > 0 else 0.0))
        momentum = 1.15 if c["rollout_momentum_turns"] > 0 else 1.0
        raw = round(c["base_share_price"] * share_mult * era_mult * scandal_mult * distress * momentum)
        c["share_price_cr"] = max(15, min(650, int(raw)))
        c["dividend_per_turn"] = int(c["player_shares"] * (c["share_price_cr"] * 0.002))
        return c["share_price_cr"]

    def sync_corp_nodes(self):
        for cid in CORP_IDS:
            owned = [n["id"] for n in self.nodes if n["owner_id"] == cid and n["status"] == "CORP_CONTROLLED"]
            self.corps[cid]["controlled_node_ids"] = owned
            if len(owned) > self.corps[cid]["peak_node_count"]:
                self.corps[cid]["peak_node_count"] = len(owned)

    def recompute_scarcity_penalties(self):
        """Compute rival resource denial across all 4 canonical resource classes (docs/75 Section 3.4)."""
        for r in RESOURCE_CLASSES:
            active_r_nodes = [n for n in self.nodes if n["status"] != "DESTROYED" and n["primary_resource"] == r]
            if not active_r_nodes:
                self.scarcity_surcharge_pct[r] = 0.0
                continue
            rival_cnt = sum(1 for n in active_r_nodes if n["owner_id"] in CORP_IDS)
            player_cnt = sum(1 for n in active_r_nodes if n["owner_id"] == "player" and n["status"] == "ACTIVE_MINING")
            if player_cnt > 0:
                self.resources_contested_by_player.add(r)
            if rival_cnt > 0:
                self.resources_contested_by_rivals.add(r)
            rival_ratio = rival_cnt / len(active_r_nodes)
            was_active = self.scarcity_surcharge_pct[r] > 0.0
            if rival_ratio >= 0.60 and player_cnt == 0 and self.flagship_mining_tier < 3:
                # 20% to 35% import surcharge capped to prevent softlock
                self.scarcity_surcharge_pct[r] = round(min(35.0, 20.0 + (rival_ratio - 0.60) * 37.5), 1)
                self.scarcity_ever_activated[r] = True
            else:
                self.scarcity_surcharge_pct[r] = 0.0
                if was_active:
                    self.scarcity_ever_cleared[r] = True

    def verify_active_mining_invariant(self):
        for n in self.nodes:
            if n["owner_id"] == "player":
                if n["status"] != "ACTIVE_MINING":
                    self.active_mining_preserved = False
                    raise AssertionError(f"Player node {n['id']} lost ACTIVE_MINING status: {n['status']}")

    def resolve_espionage(self, attacker_id, victim_id, force_leak_type=None, force_success=False):
        """Execute 3-way non-destructive espionage (Rival->Player, Player->Rival, Rival<->Rival)."""
        if attacker_id == victim_id:
            return False
        if attacker_id != "player" and (self.corps[attacker_id]["is_acquired"] or self.corps[attacker_id]["is_destroyed"]):
            return False
        if victim_id != "player" and (self.corps[victim_id]["is_acquired"] or self.corps[victim_id]["is_destroyed"]):
            return False

        victim_bps = self.player_owned_blueprints if victim_id == "player" else self.corps[victim_id]["owned_blueprints"]
        victim_als = self.player_owned_alloys if victim_id == "player" else self.corps[victim_id]["owned_alloys"]
        if not victim_bps and not victim_als:
            return False

        # Determine direction
        if attacker_id == "player":
            direction = "Player -> Rival"
            atk_tech = 2 + self.flagship_sigint_tier * 2
        elif victim_id == "player":
            direction = "Rival -> Player"
            atk_tech = self.corps[attacker_id]["ms_era"] * 3
        else:
            direction = "Rival <-> Rival"
            atk_tech = self.corps[attacker_id]["ms_era"] * 3

        if victim_id == "player":
            defense = self.flagship_sigint_tier * 10
        else:
            defense = self.corps[victim_id]["security_tier"] * 8

        prob = max(15, min(88, 52 + atk_tech - defense))
        if force_success:
            success = True
        else:
            success = (self.rng.random() * 100.0) < prob

        if not success:
            return False

        # Choose blueprint or alloy leak safely respecting empty catalogs
        if force_leak_type in ("BLUEPRINT", "ALLOY"):
            leak_type = force_leak_type
        else:
            bp_cnt = sum(1 for e in self.espionage_events if e["leak_type"] == "BLUEPRINT")
            al_cnt = sum(1 for e in self.espionage_events if e["leak_type"] == "ALLOY")
            leak_type = "ALLOY" if al_cnt < bp_cnt else ("BLUEPRINT" if self.rng.random() < 0.5 else "ALLOY")

        if leak_type == "BLUEPRINT" and not victim_bps:
            leak_type = "ALLOY"
        elif leak_type == "ALLOY" and not victim_als:
            leak_type = "BLUEPRINT"

        bp_before = list(victim_bps)
        al_before = list(victim_als)

        leaked_item = ""
        if leak_type == "BLUEPRINT":
            src_id = self.rng.choice(victim_bps)
            leaked_item = f"{src_id}_LEAK"
            if attacker_id == "player":
                self.player_stolen_blueprints.append({
                    "blueprint_id": leaked_item, "source_corp_id": victim_id, "turn": self.current_turn
                })
                self.player_rd_progress = min(100.0, self.player_rd_progress + 14.0)
            else:
                self.corps[attacker_id]["stolen_blueprints"].append({
                    "blueprint_id": leaked_item, "source_id": victim_id, "turn": self.current_turn
                })
                self.corps[attacker_id]["reverse_engineering_progress"] = min(
                    100.0, self.corps[attacker_id]["reverse_engineering_progress"] + 14.0
                )
        else:
            src_id = self.rng.choice(victim_als)
            leaked_item = f"{src_id}_LEAK"
            if attacker_id == "player":
                self.player_leaked_alloys.append({
                    "alloy_id": leaked_item, "trait": "LEAKED_SPEC", "source_corp_id": victim_id, "turn": self.current_turn
                })
                self.player_alloy_stock[src_id] = self.player_alloy_stock.get(src_id, 0) + 2
                self.player_rd_progress = min(100.0, self.player_rd_progress + 14.0)
            else:
                self.corps[attacker_id]["leaked_alloys"].append({
                    "alloy_id": leaked_item, "source_id": victim_id, "turn": self.current_turn
                })
                self.corps[attacker_id]["reverse_engineering_progress"] = min(
                    100.0, self.corps[attacker_id]["reverse_engineering_progress"] + 14.0
                )

        # Grant market_edge_vs[victim]
        edge = {"bonus_pts": 8, "turns_left": 4}
        if attacker_id == "player":
            self.player_market_edge_vs[victim_id] = edge
        else:
            self.corps[attacker_id]["market_edge_vs"][victim_id] = edge

        # Apply temporary R&D/royalty setback on victim (NEVER deleting owned blueprints or alloys)
        if victim_id == "player":
            self.player_rd_freeze_turns = 2
            self.player_royalty_setback_turns = 3
            self.player_rd_progress = max(0.0, self.player_rd_progress - 12.0)
        else:
            vc = self.corps[victim_id]
            vc["rd_freeze_turns"] = 2
            vc["royalty_setback_turns"] = 3
            vc["reverse_engineering_progress"] = max(0.0, vc["reverse_engineering_progress"] - 12.0)
            vc["hostility_matrix"][attacker_id] = min(100, vc["hostility_matrix"].get(attacker_id, 20) + 15)

        # Hard invariant check: victim owned blueprints & alloys NEVER deleted
        assert victim_bps == bp_before, "Espionage deleted victim owned blueprints!"
        assert victim_als == al_before, "Espionage deleted victim owned alloys!"

        self.espionage_events.append({
            "turn": self.current_turn,
            "direction": direction,
            "leak_type": leak_type,
            "attacker": attacker_id,
            "victim": victim_id,
            "leaked_item": leaked_item,
            "victim_blueprints_preserved": (victim_bps == bp_before),
            "victim_alloys_preserved": (victim_als == al_before),
        })
        return True

    def player_counter_raid(self, thief_corp_id):
        """Player SIGINT Sweep / Counter-Raid clears thief market_edge_vs['player'] and penalizes thief."""
        tc = self.corps[thief_corp_id]
        if tc["is_acquired"] or tc["is_destroyed"]:
            return False
        if "player" in tc["market_edge_vs"]:
            del tc["market_edge_vs"]["player"]
        tc["scandal_turns"] = max(tc["scandal_turns"], 3)
        tc["hostility_pct"] = min(100, tc["hostility_pct"] + 12)
        if tc["player_shares"] + 1500 < 100000:
            tc["player_shares"] += 1500
            tc["player_equity_pct"] = (tc["player_shares"] / 100000.0) * 100.0
        else:
            self.player_treasury += 45000.0
        self.calculate_share_price(thief_corp_id)
        self.counter_raids_executed += 1
        return True

    def score_stance_and_target(self, corp_id, turn):
        """Evaluate all (stance, target) options using personality bias, alpha_player(t, D), and early rival bias."""
        c = self.corps[corp_id]
        cp = CORP_PROFILES[corp_id]
        alpha = self.alpha_player(turn)
        early_rival_boost = self.prof["rival_early_bias"] if turn <= 8 else 0.0
        active_rivals = [oid for oid in self.active_corp_ids() if oid != corp_id]
        unclaimed_nodes = [n for n in self.nodes if n["status"] == "UNCLAIMED"]
        contested_nodes = [n for n in self.nodes if n["status"] in ("ACTIVE_MINING", "CORP_CONTROLLED") and n["owner_id"] != corp_id]

        candidates = []

        # 1. CLAIM_NODE
        if unclaimed_nodes and c["cash_cr"] >= 35000:
            # Prefer nodes matching scarce or preferred resources; moderate land-rush priority
            best_n = max(
                unclaimed_nodes,
                key=lambda n: (20 if n["primary_resource"] in cp["preferred_resources"] else 8)
                + (15 if c["mineral_stock"][n["primary_resource"]] < 10 else 0)
                + n["yield_rate_primary"] * 2,
            )
            land_rush = 18.0 if len(c["controlled_node_ids"]) < 3 else 4.0
            sc = 48.0 + cp["bias"]["CLAIM_NODE"] + land_rush
            candidates.append(("CLAIM_NODE", f"node:{best_n['id']}", sc))
        elif contested_nodes and c["cash_cr"] >= 55000:
            for tgt in ["player"] + active_rivals:
                tgt_nodes = [n for n in contested_nodes if n["owner_id"] == tgt]
                if not tgt_nodes:
                    continue
                base = 34.0 + cp["bias"]["CLAIM_NODE"]
                if tgt == "player":
                    sc = base * alpha
                else:
                    sc = base + early_rival_boost
                candidates.append(("CLAIM_NODE", tgt, sc))

        # 2. UNDERCUT_TENDER
        if c["cash_cr"] >= 22000:
            for tgt in ["player"] + active_rivals:
                tgt_share = self.pmc_market_share_pct if tgt == "player" else self.corps[tgt]["market_share_pct"]
                if tgt != "player" and tgt_share <= 1.5:
                    continue
                base = 46.0 + cp["bias"]["UNDERCUT_TENDER"] + tgt_share * 0.40
                if tgt == "player":
                    sc = base * alpha
                else:
                    sc = base + early_rival_boost
                candidates.append(("UNDERCUT_TENDER", tgt, sc))

        # 3. STEAL_TECH
        if c["cash_cr"] >= 30000:
            for tgt in ["player"] + active_rivals:
                if tgt == "player" and c["controlling_interest"]:
                    continue
                base = 44.0 + cp["bias"]["STEAL_TECH"] + (10.0 if c["reverse_engineering_progress"] < 90.0 else 0.0)
                if tgt == "player":
                    sc = base * alpha
                else:
                    sc = base + early_rival_boost
                candidates.append(("STEAL_TECH", tgt, sc))

        # 4. ROLLOUT_MS
        if (
            c["reverse_engineering_progress"] >= 100.0
            and c["cash_cr"] >= 60000
            and c["mineral_stock"]["Tungsten"] >= 8
            and c["mineral_stock"]["Silica"] >= 6
        ):
            sc = 88.0 + cp["bias"]["ROLLOUT_MS"]
            candidates.append(("ROLLOUT_MS", corp_id, sc))

        # 5. SABOTAGE_RIVAL
        if c["cash_cr"] >= 45000:
            for tgt in ["player"] + active_rivals:
                if tgt == "player" and c["controlling_interest"]:
                    continue
                hosp = c["hostility_matrix"].get(tgt, 20)
                if hosp < 25 and turn <= 4:
                    continue
                base = 42.0 + cp["bias"]["SABOTAGE_RIVAL"] + hosp * 0.30
                if tgt == "player":
                    sc = base * alpha
                else:
                    sc = base + early_rival_boost
                candidates.append(("SABOTAGE_RIVAL", tgt, sc))

        if not candidates:
            return ("UNDERCUT_TENDER", active_rivals[0] if active_rivals else "player")

        # Softmax utility sampling (temperature = 26.0) so alpha_player & early rival bias
        # maintain stable 0 < STORY < STANDARD < IRONMAN targeting ratios across unseen seeds.
        temp = 26.0
        max_sc = max(val for _, _, val in candidates)
        weights = [math.exp(max(-30.0, (val - max_sc) / temp)) for _, _, val in candidates]
        total_w = sum(weights)
        pick = self.rng.random() * total_w
        acc = 0.0
        for (st, tgt, _), w in zip(candidates, weights):
            acc += w
            if pick <= acc:
                return st, tgt
        return candidates[-1][0], candidates[-1][1]

    def execute_corp_action(self, corp_id, stance, target_id, turn):
        c = self.corps[corp_id]
        c["last_stance"] = stance
        c["stance_history"].append(stance)
        self.stance_counts[stance] += 1

        # Track early/late player-targeting ratio for targeted competitive actions
        is_targeted = stance in ("UNDERCUT_TENDER", "STEAL_TECH", "SABOTAGE_RIVAL") or (
            stance == "CLAIM_NODE" and not target_id.startswith("node:")
        )
        if is_targeted:
            if 1 <= turn <= 10:
                self.early_actions_total += 1
                if target_id == "player":
                    self.early_actions_player += 1
            elif 15 <= turn <= 30:
                self.late_actions_total += 1
                if target_id == "player":
                    self.late_actions_player += 1

        if stance == "CLAIM_NODE":
            if target_id.startswith("node:"):
                nid = target_id.split(":", 1)[1]
                node = next(n for n in self.nodes if n["id"] == nid)
                c["cash_cr"] -= 35000
                node["owner_id"] = corp_id
                node["status"] = "CORP_CONTROLLED"
                node["fortification_tier"] = 1
                node["node_max_hp"] = 140
                node["node_hp"] = 140
                node["garrison_cr"] = 120
            else:
                tgt_nodes = [n for n in self.nodes if n["owner_id"] == target_id and n["status"] in ("ACTIVE_MINING", "CORP_CONTROLLED")]
                if tgt_nodes and c["cash_cr"] >= 55000:
                    c["cash_cr"] -= 55000
                    # Grounded clash per docs/75 Section 3.3: corp_attack_power vs node_defense_power
                    node = max(tgt_nodes, key=lambda n: n["yield_rate_primary"])
                    corp_attack_power = 110.0 + (self.timeline_era * 35.0) + (c["reverse_engineering_progress"] * 0.45)
                    node_defense_power = node["garrison_cr"] + (node["fortification_tier"] * 35.0) + (45.0 if node["owner_id"] == "player" else 0.0)
                    if target_id == "player":
                        self.player_hq_raids_survived += 1
                    # Keep starter node_asteroid_c14 defended during early game
                    is_protected_starter = (node["id"] == "node_asteroid_c14" and turn <= 10)
                    if corp_attack_power >= node_defense_power * 1.15 and not is_protected_starter:
                        node["owner_id"] = corp_id
                        node["status"] = "CORP_CONTROLLED"
                    elif corp_attack_power >= node_defense_power * 0.85 and not is_protected_starter:
                        node["node_hp"] = max(0, node["node_hp"] - 35)
                        if node["node_hp"] <= 0:
                            node["status"] = "DESTROYED"
                            old_owner = node["owner_id"]
                            node["owner_id"] = "unclaimed"
                            if old_owner in CORP_IDS:
                                self.corps[old_owner]["destroyed_nodes_count"] += 1
                    else:
                        c["cash_cr"] = max(0.0, c["cash_cr"] - 25000)
                    c["hostility_matrix"][target_id] = min(100, c["hostility_matrix"].get(target_id, 20) + 12)
            self.sync_corp_nodes()

        elif stance == "UNDERCUT_TENDER":
            c["cash_cr"] = max(0.0, c["cash_cr"] - 18000)
            c["undercut_active_turns"] = 2
            c["undercut_target_id"] = target_id
            shift = self.rng.choice([1.0, 2.0, 3.0])
            self.transfer_share(target_id, corp_id, shift)
            if target_id == "player":
                self.player_contract_undercut_penalty_turns = max(self.player_contract_undercut_penalty_turns, 2)
                c["hostility_pct"] = min(100, c["hostility_pct"] + 4)
            else:
                tc = self.corps[target_id]
                tc["undercut_active_turns"] = max(tc["undercut_active_turns"], 2)
                tc["hostility_matrix"][corp_id] = min(100, tc["hostility_matrix"].get(corp_id, 20) + 10)

        elif stance == "STEAL_TECH":
            c["cash_cr"] = max(0.0, c["cash_cr"] - 30000)
            self.resolve_espionage(corp_id, target_id)

        elif stance == "ROLLOUT_MS":
            c["cash_cr"] = max(0.0, c["cash_cr"] - 60000)
            c["mineral_stock"]["Tungsten"] = max(0, c["mineral_stock"]["Tungsten"] - 8)
            c["mineral_stock"]["Silica"] = max(0, c["mineral_stock"]["Silica"] - 6)
            c["reverse_engineering_progress"] = 0.0
            c["ms_era"] = min(4, c["ms_era"] + 1)
            c["rollout_momentum_turns"] = 3
            gain = self.rng.choice([3.0, 4.0, 5.0])
            self.redistribute_gain_zero_sum(corp_id, gain)
            for nid in c["controlled_node_ids"]:
                for n in self.nodes:
                    if n["id"] == nid:
                        n["garrison_cr"] += 15
            c["owned_blueprints"].append(f"{corp_id}_era{c['ms_era']}_spec")

        elif stance == "SABOTAGE_RIVAL":
            c["cash_cr"] = max(0.0, c["cash_cr"] - 45000)
            if target_id == "player":
                self.player_rd_progress = max(0.0, self.player_rd_progress - 10.0)
                self.player_hq_raids_survived += 1
                p_nodes = [n for n in self.nodes if n["owner_id"] == "player" and n["status"] == "ACTIVE_MINING"]
                if p_nodes:
                    pn = self.rng.choice(p_nodes)
                    pn["disrupted_turns"] = 1
                    pn["node_hp"] = max(30, pn["node_hp"] - 35)
                if self.rng.random() < 0.35:
                    c["scandal_turns"] = max(c["scandal_turns"], 2)
                    c["hostility_pct"] = min(100, c["hostility_pct"] + 8)
            else:
                tc = self.corps[target_id]
                tc["reverse_engineering_progress"] = max(0.0, tc["reverse_engineering_progress"] - 10.0)
                tc["hostility_matrix"][corp_id] = min(100, tc["hostility_matrix"].get(corp_id, 20) + 18)
                t_nodes = [n for n in self.nodes if n["owner_id"] == target_id and n["status"] == "CORP_CONTROLLED"]
                if t_nodes:
                    tn = self.rng.choice(t_nodes)
                    tn["disrupted_turns"] = 1
                    tn["node_hp"] = max(0, tn["node_hp"] - 50)
                    if tn["node_hp"] <= 0:
                        tn["status"] = "DESTROYED"
                        tn["owner_id"] = "unclaimed"
                        tc["destroyed_nodes_count"] += 1
                        self.transfer_share(target_id, corp_id, 2.0)
                        self.sync_corp_nodes()
                if self.rng.random() < 0.35:
                    c["scandal_turns"] = max(c["scandal_turns"], 2)

    def player_step(self, turn):
        """Simulate competent PMC player counterplay across nodes, espionage, and market."""
        # 1. Counter-raid any rival holding market_edge_vs["player"]
        for cid in self.active_corp_ids():
            if "player" in self.corps[cid]["market_edge_vs"]:
                self.player_counter_raid(cid)
                break

        # 2. Contest unclaimed or scarce-resource nodes so all 4 resource pillars are contested
        # Prioritize any resource currently under scarcity surcharge, then uncontested resources from Turn 6+
        needed_res = [r for r in RESOURCE_CLASSES if self.scarcity_surcharge_pct[r] > 0.0]
        if not needed_res and turn >= 6:
            needed_res = [r for r in RESOURCE_CLASSES if r not in self.resources_contested_by_player]
        if needed_res and self.player_treasury >= 40000:
            target_r = needed_res[0]
            cand_unclaimed = [n for n in self.nodes if n["status"] == "UNCLAIMED" and n["primary_resource"] == target_r]
            if cand_unclaimed:
                pick = cand_unclaimed[0]
                self.player_treasury -= 30000.0
                pick["owner_id"] = "player"
                pick["status"] = "ACTIVE_MINING"
                pick["fortification_tier"] = 1
                pick["node_hp"] = 140
                pick["node_max_hp"] = 140
            else:
                cand_rival = [n for n in self.nodes if n["status"] == "CORP_CONTROLLED" and n["primary_resource"] == target_r]
                if cand_rival:
                    pick = cand_rival[0]
                    old_owner = pick["owner_id"]
                    self.player_treasury -= 40000.0
                    pick["owner_id"] = "player"
                    pick["status"] = "ACTIVE_MINING"
                    pick["fortification_tier"] = 1
                    pick["node_hp"] = 140
                    self.transfer_share(old_owner, "player", 2.0)
                    self.sync_corp_nodes()

        # 3. Periodic Player -> Rival espionage & counter-undercutting
        if turn in (5, 11, 17, 23, 28) and self.active_corp_ids():
            tgt = max(self.active_corp_ids(), key=lambda cid: self.corps[cid]["market_share_pct"])
            leak_pref = "BLUEPRINT" if turn in (5, 17) else "ALLOY"
            self.resolve_espionage("player", tgt, force_leak_type=leak_pref)

        if turn in (10, 20) and self.player_treasury >= 250000 and self.flagship_mining_tier < 3:
            self.player_treasury -= 200000.0
            self.flagship_mining_tier += 1

    def step_turn(self, turn):
        self.current_turn = turn
        self.timeline_era = 1 if turn <= 10 else (2 if turn <= 20 else 3)

        # Tick player economy & status timers
        if self.player_royalty_setback_turns > 0:
            self.player_royalty_setback_turns -= 1
        if self.player_rd_freeze_turns > 0:
            self.player_rd_freeze_turns -= 1
        else:
            self.player_rd_progress = min(100.0, self.player_rd_progress + 3.0)
        if self.player_contract_undercut_penalty_turns > 0:
            self.player_contract_undercut_penalty_turns -= 1
        for k in list(self.player_market_edge_vs.keys()):
            self.player_market_edge_vs[k]["turns_left"] -= 1
            if self.player_market_edge_vs[k]["turns_left"] <= 0:
                del self.player_market_edge_vs[k]

        # Player income (retainers + royalties - undercut penalty - upkeep)
        royalty_mult = 0.80 if self.player_royalty_setback_turns > 0 else 1.0
        undercut_mult = 0.78 if self.player_contract_undercut_penalty_turns > 0 else 1.0
        retainer = (24000.0 + self.pmc_market_share_pct * 1200.0) * self.prof["payout_mult"] * undercut_mult
        sortie_rev = (42000.0 if turn % 3 == 0 else 0.0) * self.prof["payout_mult"] * royalty_mult
        upkeep = (9000.0 + len([n for n in self.nodes if n["owner_id"] == "player"]) * 1200.0) * self.prof["upkeep_mult"]
        surcharge_avg = sum(self.scarcity_surcharge_pct.values()) / 4.0
        import_cost = upkeep * (surcharge_avg / 100.0)
        self.player_treasury += (retainer + sortie_rev - upkeep - import_cost)

        # Player mining extraction
        for n in self.nodes:
            if n["owner_id"] == "player":
                assert n["status"] == "ACTIVE_MINING", f"Player node {n['id']} status broken: {n['status']}"
                if n["disrupted_turns"] > 0:
                    n["disrupted_turns"] -= 1
                else:
                    self.player_raw_materials[n["primary_resource"]] += n["yield_rate_primary"]

        # Player strategic step
        self.player_step(turn)

        # Rival AI turns (strictly gated on !(is_acquired || is_destroyed))
        for cid in self.active_corp_ids():
            c = self.corps[cid]
            if c["is_acquired"] or c["is_destroyed"]:
                continue

            # Tick timers
            if c["rollout_momentum_turns"] > 0:
                c["rollout_momentum_turns"] -= 1
            if c["undercut_active_turns"] > 0:
                c["undercut_active_turns"] -= 1
            if c["scandal_turns"] > 0:
                c["scandal_turns"] -= 1
            if c["royalty_setback_turns"] > 0:
                c["royalty_setback_turns"] -= 1
            if c["rd_freeze_turns"] > 0:
                c["rd_freeze_turns"] -= 1
            else:
                c["reverse_engineering_progress"] = min(100.0, c["reverse_engineering_progress"] + 6.5)

            for k in list(c["market_edge_vs"].keys()):
                c["market_edge_vs"][k]["turns_left"] -= 1
                if c["market_edge_vs"][k]["turns_left"] <= 0:
                    del c["market_edge_vs"][k]

            # Corp revenue & node extraction
            corp_roy_mult = 0.80 if c["royalty_setback_turns"] > 0 else 1.0
            c["cash_cr"] += (18000.0 + c["market_share_pct"] * 1100.0) * corp_roy_mult
            for n in self.nodes:
                if n["owner_id"] == cid and n["status"] == "CORP_CONTROLLED":
                    if n["disrupted_turns"] > 0:
                        n["disrupted_turns"] -= 1
                    else:
                        c["mineral_stock"][n["primary_resource"]] += n["yield_rate_primary"]
                        if n["secondary_resource"]:
                            c["mineral_stock"][n["secondary_resource"]] += n["yield_rate_secondary"]

            # Choose & execute 1 of 5 stances
            stance, target = self.score_stance_and_target(cid, turn)
            self.execute_corp_action(cid, stance, target, turn)
            self.calculate_share_price(cid)

        self.sync_corp_nodes()
        self.recompute_scarcity_penalties()
        self.verify_active_mining_invariant()
        self.assert_zero_sum()

        self.max_treasury_seen = max(self.max_treasury_seen, self.player_treasury)
        self.min_treasury_seen = min(self.min_treasury_seen, self.player_treasury)
        self.min_pmc_share_seen = min(self.min_pmc_share_seen, self.pmc_market_share_pct)

    # -------------------------------------------------------------------------
    # Stock Exchange, Path A (Economic Takeover) & Path B (Military HQ Strike)
    # -------------------------------------------------------------------------
    def buy_shares(self, corp_id, shares_count):
        c = self.corps[corp_id]
        if c["is_acquired"] or c["is_destroyed"]:
            return False
        self.calculate_share_price(corp_id)
        shares_count = min(int(shares_count), 100000 - c["player_shares"])
        if shares_count <= 0:
            return False
        cost = shares_count * c["share_price_cr"]
        if self.player_treasury < cost:
            return False
        self.player_treasury -= cost
        c["player_shares"] += shares_count
        c["player_equity_pct"] = (c["player_shares"] / 100000.0) * 100.0
        if c["player_equity_pct"] >= 51.0:
            c["controlling_interest"] = True
        if c["player_shares"] >= 100000:
            self.execute_hostile_takeover(corp_id)
        return True

    def execute_hostile_takeover(self, corp_id):
        """Path A: 51% majority -> 100% hostile takeover."""
        c = self.corps[corp_id]
        if c["is_acquired"] or c["is_destroyed"]:
            return False
        self.calculate_share_price(corp_id)
        if c["player_shares"] < 100000:
            rem = 100000 - c["player_shares"]
            tender_cost = int(rem * c["share_price_cr"] * 1.15)
            if c["player_equity_pct"] < 51.0 and self.player_treasury < tender_cost:
                return False
            if self.player_treasury < tender_cost:
                return False
            self.player_treasury -= tender_cost
            c["player_shares"] = 100000

        c["player_equity_pct"] = 100.0
        c["controlling_interest"] = True
        c["is_acquired"] = True
        c["is_eliminated"] = True
        c["elimination_path"] = "ECONOMIC_TAKEOVER"
        c["share_price_cr"] = 0
        c["dividend_per_turn"] = 0

        # Absorb market share (100% zero-sum conserved)
        absorbed_share = c["market_share_pct"]
        self.pmc_market_share_pct = round(self.pmc_market_share_pct + absorbed_share, 4)
        c["market_share_pct"] = 0.0
        self.assembly_lines = min(4, self.assembly_lines + 1)

        # Transfer corp nodes to player
        for n in self.nodes:
            if n["owner_id"] == corp_id:
                n["owner_id"] = "player"
                n["status"] = "ACTIVE_MINING"
        self.sync_corp_nodes()

        if all(self.corps[k]["is_eliminated"] for k in CORP_IDS):
            self.sol_monopoly_achieved = True
        self.sync_corp_nodes()
        self.recompute_scarcity_penalties()
        self.assert_zero_sum()
        return True

    def destroy_rival_node(self, node_id):
        """Destroy a rival-held node, reducing share price & market share."""
        node = next(n for n in self.nodes if n["id"] == node_id)
        cid = node["owner_id"]
        assert cid in CORP_IDS
        c = self.corps[cid]
        node["node_hp"] = 0
        node["status"] = "DESTROYED"
        node["owner_id"] = "unclaimed"
        c["destroyed_nodes_count"] += 1
        self.transfer_share(cid, "player", 2.0)
        self.sync_corp_nodes()
        self.calculate_share_price(cid)
        return True

    def execute_hq_strike(self, corp_id):
        """Path B: Military Destruction via Corporate HQ Strike (requires nodes collapsed or defense <= 40)."""
        c = self.corps[corp_id]
        if c["is_acquired"] or c["is_destroyed"]:
            return False
        active_nodes = len(c["controlled_node_ids"])
        peak = max(1, c["peak_node_count"])
        nodes_collapsed = (active_nodes == 0) or (c["destroyed_nodes_count"] / peak >= 0.75)
        if not (nodes_collapsed or c["hq_defense_rating"] <= 40):
            return False

        c["hq_hp"] = 0
        c["is_destroyed"] = True
        c["is_eliminated"] = True
        c["elimination_path"] = "MILITARY_DESTRUCTION"
        c["share_price_cr"] = 0
        c["dividend_per_turn"] = 0
        c["player_shares"] = 0
        c["player_equity_pct"] = 0.0
        c["controlling_interest"] = False

        # War salvage
        self.player_treasury += 180000.0
        self.player_raw_materials["Tungsten"] += 25

        # Free remaining rival nodes
        for n in self.nodes:
            if n["owner_id"] == corp_id:
                n["owner_id"] = "unclaimed"
                n["status"] = "UNCLAIMED"
        self.sync_corp_nodes()

        # 60% / 40% zero-sum share redistribution
        liq_share = c["market_share_pct"]
        c["market_share_pct"] = 0.0
        survivors = [oid for oid in self.active_corp_ids() if oid != corp_id]
        if not survivors:
            self.pmc_market_share_pct = round(self.pmc_market_share_pct + liq_share, 4)
        else:
            rival_target_40 = math.floor(liq_share * 0.40)
            surv_sum = sum(self.corps[sid]["market_share_pct"] for sid in survivors)
            distributed_to_rivals = 0
            for sid in survivors:
                portion = math.floor(rival_target_40 * (self.corps[sid]["market_share_pct"] / max(1e-6, surv_sum)))
                self.corps[sid]["market_share_pct"] = round(self.corps[sid]["market_share_pct"] + portion, 4)
                distributed_to_rivals += portion
            # Any rounding delta goes to pmc_market_share_pct
            rem = liq_share - distributed_to_rivals
            self.pmc_market_share_pct = round(self.pmc_market_share_pct + rem, 4)

        if all(self.corps[k]["is_eliminated"] for k in CORP_IDS):
            self.sol_monopoly_achieved = True
        self.sync_corp_nodes()
        self.recompute_scarcity_penalties()
        self.assert_zero_sum()
        return True


def run_dedicated_scenarios(bundled_nodes):
    """Run targeted deterministic checks for Scenario A (Takeover), Scenario B (HQ Strike), and Espionage."""
    # Scenario A: Economic Takeover (51% majority -> 100% hostile takeover)
    sim_a = CompetitorAISimulator("STANDARD", seed=777, max_turns=10, bundled_nodes=bundled_nodes)
    sim_a.player_treasury = 12000000.0
    # Give corp_rust a node and depress its share price via sabotage/undercutting
    sim_a.nodes[4]["owner_id"] = "corp_rust"
    sim_a.nodes[4]["status"] = "CORP_CONTROLLED"
    sim_a.sync_corp_nodes()
    base_price = sim_a.calculate_share_price("corp_rust")
    sim_a.corps["corp_rust"]["scandal_turns"] = 2
    sim_a.corps["corp_rust"]["undercut_active_turns"] = 2
    sim_a.corps["corp_rust"]["destroyed_nodes_count"] = 2
    depressed_price = sim_a.calculate_share_price("corp_rust")
    assert depressed_price <= base_price, "Undercutting/distress failed to depress share price"

    # Acquire 51% majority first
    assert sim_a.buy_shares("corp_rust", 51000)
    assert sim_a.corps["corp_rust"]["controlling_interest"] is True
    assert not sim_a.corps["corp_rust"]["is_acquired"]
    # Verify 51% blocks corp_rust from targeting player with STEAL_TECH/SABOTAGE_RIVAL
    st_blk, tgt_blk = sim_a.score_stance_and_target("corp_rust", 5)
    assert not (st_blk in ("STEAL_TECH", "SABOTAGE_RIVAL") and tgt_blk == "player")
    # Complete 100% takeover
    pre_pmc = sim_a.pmc_market_share_pct
    rust_share = sim_a.corps["corp_rust"]["market_share_pct"]
    assert sim_a.execute_hostile_takeover("corp_rust")
    assert sim_a.corps["corp_rust"]["is_acquired"] is True
    assert sim_a.corps["corp_rust"]["is_eliminated"] is True
    assert abs(sim_a.pmc_market_share_pct - (pre_pmc + rust_share)) <= 1e-6
    assert sim_a.nodes[4]["owner_id"] == "player" and sim_a.nodes[4]["status"] == "ACTIVE_MINING"
    assert not sim_a.buy_shares("corp_rust", 100), "Acquired corp should reject stock trades"

    # Scenario B: Military Destruction (Node collapse + Corporate HQ Strike + 60%/40% redistribution)
    sim_b = CompetitorAISimulator("STANDARD", seed=888, max_turns=10, bundled_nodes=bundled_nodes)
    sim_b.nodes[5]["owner_id"] = "corp_vhi"
    sim_b.nodes[5]["status"] = "CORP_CONTROLLED"
    sim_b.nodes[6]["owner_id"] = "corp_vhi"
    sim_b.nodes[6]["status"] = "CORP_CONTROLLED"
    sim_b.sync_corp_nodes()
    for vhi_nid in list(sim_b.corps["corp_vhi"]["controlled_node_ids"]):
        sim_b.destroy_rival_node(vhi_nid)
    assert len(sim_b.corps["corp_vhi"]["controlled_node_ids"]) == 0
    vhi_share_before = sim_b.corps["corp_vhi"]["market_share_pct"]
    pmc_before = sim_b.pmc_market_share_pct
    surv_before = sum(sim_b.corps[k]["market_share_pct"] for k in ("corp_aod", "corp_rust", "corp_hats"))
    assert sim_b.execute_hq_strike("corp_vhi")
    assert sim_b.corps["corp_vhi"]["hq_hp"] == 0
    assert sim_b.corps["corp_vhi"]["is_destroyed"] is True
    assert sim_b.corps["corp_vhi"]["is_eliminated"] is True
    assert sim_b.corps["corp_vhi"]["share_price_cr"] == 0
    assert sim_b.pmc_market_share_pct >= pmc_before + math.floor(vhi_share_before * 0.60)
    surv_after = sum(sim_b.corps[k]["market_share_pct"] for k in ("corp_aod", "corp_rust", "corp_hats"))
    assert surv_after > surv_before
    sim_b.assert_zero_sum()

    # Mixed Path A + Path B -> Sol Industrial Monopoly check
    for k in ("corp_aod", "corp_rust", "corp_hats"):
        sim_b.corps[k]["hq_defense_rating"] = 30
    sim_b.player_treasury = 50000000.0
    sim_b.buy_shares("corp_aod", 100000)  # Path A
    sim_b.execute_hq_strike("corp_rust")  # Path B
    sim_b.execute_hq_strike("corp_hats")  # Path B
    assert sim_b.sol_monopoly_achieved is True
    assert abs(sim_b.pmc_market_share_pct - 100.0) <= 1e-6

    # Scenario C: Explicit 3-way Tech Espionage (Blueprint + Alloy) & Counterplay
    sim_c = CompetitorAISimulator("STANDARD", seed=999, max_turns=10, bundled_nodes=bundled_nodes)
    p_bp_n = len(sim_c.player_owned_blueprints)
    p_al_n = len(sim_c.player_owned_alloys)
    h_bp_n = len(sim_c.corps["corp_hats"]["owned_blueprints"])
    h_al_n = len(sim_c.corps["corp_hats"]["owned_alloys"])
    a_bp_n = len(sim_c.corps["corp_aod"]["owned_blueprints"])
    a_al_n = len(sim_c.corps["corp_aod"]["owned_alloys"])

    assert sim_c.resolve_espionage("corp_hats", "player", force_leak_type="BLUEPRINT", force_success=True)
    assert sim_c.resolve_espionage("corp_hats", "player", force_leak_type="ALLOY", force_success=True)
    assert len(sim_c.player_owned_blueprints) == p_bp_n and len(sim_c.player_owned_alloys) == p_al_n
    assert sim_c.player_royalty_setback_turns > 0 and sim_c.player_rd_freeze_turns > 0
    assert sim_c.corps["corp_hats"]["market_edge_vs"]["player"]["bonus_pts"] > 0

    assert sim_c.resolve_espionage("player", "corp_aod", force_leak_type="BLUEPRINT", force_success=True)
    assert sim_c.resolve_espionage("player", "corp_aod", force_leak_type="ALLOY", force_success=True)
    assert len(sim_c.corps["corp_aod"]["owned_blueprints"]) == a_bp_n and len(sim_c.corps["corp_aod"]["owned_alloys"]) == a_al_n
    assert sim_c.corps["corp_aod"]["royalty_setback_turns"] > 0

    assert sim_c.resolve_espionage("corp_aod", "corp_hats", force_leak_type="ALLOY", force_success=True)
    assert len(sim_c.corps["corp_hats"]["owned_blueprints"]) == h_bp_n and len(sim_c.corps["corp_hats"]["owned_alloys"]) == h_al_n

    # Player counter-raid clears thief's market_edge_vs["player"]
    assert sim_c.player_counter_raid("corp_hats")
    assert "player" not in sim_c.corps["corp_hats"]["market_edge_vs"]

    return {
        "takeover_pmc_share": sim_a.pmc_market_share_pct,
        "hq_strike_pmc_share": sim_b.pmc_market_share_pct,
        "monopoly_achieved": sim_b.sol_monopoly_achieved,
        "espionage_checked": len(sim_c.espionage_events),
    }


def run_verification_suite(turns=30, seeds=None, quiet=False, require_m2=True):
    if seeds is None:
        seeds = list(DEFAULT_SEEDS)
    bundled_nodes = verify_repo_baselines()

    all_stance_counts = {s: 0 for s in STANCES}
    diff_summary = {}
    all_espionage = []
    all_rivals_resources = set()
    all_player_resources = set()
    scarcity_activated_any = False
    scarcity_cleared_any = False
    max_zero_sum_err = 0.0
    counter_raids_total = 0

    for diff in ("STORY", "STANDARD", "IRONMAN"):
        early_tot = 0
        early_ply = 0
        late_tot = 0
        late_ply = 0
        min_end_pmc = 100.0
        max_treasury = 0.0
        min_treasury = float("inf")
        ironman_survived = True

        for sd in seeds:
            sim = CompetitorAISimulator(difficulty=diff, seed=sd, max_turns=turns, bundled_nodes=bundled_nodes)
            for t in range(1, turns + 1):
                sim.step_turn(t)

            for s, cnt in sim.stance_counts.items():
                all_stance_counts[s] += cnt
            early_tot += sim.early_actions_total
            early_ply += sim.early_actions_player
            late_tot += sim.late_actions_total
            late_ply += sim.late_actions_player
            all_espionage.extend(sim.espionage_events)
            all_rivals_resources.update(sim.resources_contested_by_rivals)
            all_player_resources.update(sim.resources_contested_by_player)
            scarcity_activated_any = scarcity_activated_any or any(sim.scarcity_ever_activated.values())
            scarcity_cleared_any = scarcity_cleared_any or any(sim.scarcity_ever_cleared.values())
            max_zero_sum_err = max(max_zero_sum_err, sim.max_zero_sum_error)
            counter_raids_total += sim.counter_raids_executed

            min_end_pmc = min(min_end_pmc, sim.min_pmc_share_seen)
            max_treasury = max(max_treasury, sim.max_treasury_seen)
            min_treasury = min(min_treasury, sim.min_treasury_seen)
            if sim.player_instant_buyout_gameover or sim.min_pmc_share_seen < 5.0 or sim.max_treasury_seen > 1e9:
                ironman_survived = False
            assert sim.active_mining_preserved

        early_ratio = early_ply / max(1, early_tot)
        late_ratio = late_ply / max(1, late_tot)
        diff_summary[diff] = {
            "early_ratio": early_ratio,
            "late_ratio": late_ratio,
            "min_pmc_share": min_end_pmc,
            "min_treasury": min_treasury,
            "max_treasury": max_treasury,
            "survived": ironman_survived,
        }

    scenarios = run_dedicated_scenarios(bundled_nodes)

    # -------------------------------------------------------------------------
    # Hard Verification Gates (SPEC.md Section 4.3)
    # -------------------------------------------------------------------------
    # Gate 1: All 5 stances exercised
    gate1 = all(cnt > 0 for cnt in all_stance_counts.values())

    # Gate 2: Difficulty-scaled early-game pacing & late-game escalation
    r_story = diff_summary["STORY"]["early_ratio"]
    r_std = diff_summary["STANDARD"]["early_ratio"]
    r_iron = diff_summary["IRONMAN"]["early_ratio"]
    gate2 = (
        (r_story < r_std < r_iron)
        and (diff_summary["STORY"]["late_ratio"] > r_story)
        and (diff_summary["STANDARD"]["late_ratio"] > r_std)
    )

    # Gate 3: Node race & resource denial across all 4 resource classes
    gate3 = (
        set(RESOURCE_CLASSES).issubset(all_rivals_resources)
        and set(RESOURCE_CLASSES).issubset(all_player_resources)
        and scarcity_activated_any
        and scarcity_cleared_any
    )

    # Gate 4: 3-way espionage (blueprint + alloy) & counterplay
    dirs_seen = {e["direction"] for e in all_espionage}
    leaks_seen = {e["leak_type"] for e in all_espionage}
    preserved_all = all(e["victim_blueprints_preserved"] and e["victim_alloys_preserved"] for e in all_espionage)
    gate4 = (
        {"Rival -> Player", "Player -> Rival", "Rival <-> Rival"}.issubset(dirs_seen)
        and {"BLUEPRINT", "ALLOY"}.issubset(leaks_seen)
        and preserved_all
        and counter_raids_total > 0
        and scenarios["espionage_checked"] >= 5
    )

    # Gate 5: Zero-sum, Path A, Path B, IRONMAN survival & bounded treasury
    gate5 = (
        max_zero_sum_err <= 1e-6
        and scenarios["monopoly_achieved"]
        and diff_summary["IRONMAN"]["survived"]
        and diff_summary["IRONMAN"]["min_pmc_share"] >= 5.0
        and all(diff_summary[d]["max_treasury"] < 1e9 for d in ("STORY", "STANDARD", "IRONMAN"))
    )

    all_passed = gate1 and gate2 and gate3 and gate4 and gate5

    if not quiet:
        print("=== COMPETITOR AI ECONOMY & ANTAGONIST SIMULATION ===")
        print(f"Seeds: {seeds} | Turns: {turns} | Nodes: 20 (16 bundled + 4 core)")
        print("\n[Pillar 1] Stance Counts Across Sweep:")
        print("  " + " | ".join(f"{s}={all_stance_counts[s]}" for s in STANCES))
        print("\n[Pillar 1 & 4] Per-Difficulty Pacing & Treasury:")
        for d in ("STORY", "STANDARD", "IRONMAN"):
            ds = diff_summary[d]
            print(
                f"  [{d:<8}] EarlyPlayerTarget={ds['early_ratio']:.3f} -> LatePlayerTarget={ds['late_ratio']:.3f} | "
                f"MinPMC={ds['min_pmc_share']:.1f}% | Treasury=[{ds['min_treasury']:,.0f} .. {ds['max_treasury']:,.0f}] Cr"
            )
        print("\n[Pillar 2] Resource Contestation & Denial:")
        print(f"  Rival Contested={sorted(all_rivals_resources)} | Player Contested={sorted(all_player_resources)}")
        print(f"  Scarcity Activated={scarcity_activated_any} | Scarcity Cleared={scarcity_cleared_any}")
        print("\n[Pillar 3] 3-Way Tech Espionage & Counterplay:")
        print(f"  Events={len(all_espionage)} | Directions={sorted(dirs_seen)} | Leaks={sorted(leaks_seen)} | CounterRaids={counter_raids_total}")
        print("\n[Pillar 4] Dedicated Elimination & Monopoly Scenarios:")
        print(
            f"  Path A Takeover PMC Share={scenarios['takeover_pmc_share']:.1f}% | "
            f"Path B + Monopoly PMC Share={scenarios['hq_strike_pmc_share']:.1f}% | ZeroSumMaxErr={max_zero_sum_err:.2e}"
        )

    print("\n=== VERIFICATION GATES ===")
    print(f"  Gate 1 (All 5 Stances Exercised):            {'PASS' if gate1 else 'FAIL'}")
    print(f"  Gate 2 (Difficulty & Late-Game Ramp-Up):     {'PASS' if gate2 else 'FAIL'}")
    print(f"  Gate 3 (4-Resource Node Race & Denial):      {'PASS' if gate3 else 'FAIL'}")
    print(f"  Gate 4 (3-Way Espionage & Counterplay):      {'PASS' if gate4 else 'FAIL'}")
    print(f"  Gate 5 (Zero-Sum, Path A/B & IRONMAN Safe):  {'PASS' if gate5 else 'FAIL'}")
    live_contracts = verify_live_gml_competitor_contracts(require_m2=require_m2)
    gate6 = all(live_contracts["m1_checks"].values()) and (
        not require_m2 or all(live_contracts["m2_checks"].values())
    )
    print(f"  Gate 6 (Live GML C-005 Contracts):           {'PASS' if gate6 else 'FAIL'}")
    if not quiet:
        print("\n[C-005] Live GML Competitor AI Contracts:")
        for ck, cv in live_contracts["m1_checks"].items():
            print(f"  [M1] {ck}: {cv}")
        for ck, cv in live_contracts["m2_checks"].items():
            print(f"  [M2] {ck}: {cv}")
    all_passed = all_passed and gate6
    print(f"OVERALL RESULT: {'PASS' if all_passed else 'FAIL'}")
    return 0 if all_passed else 1


def _read_rel_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8", errors="ignore") as f:
        return f.read()


def verify_live_gml_competitor_contracts(require_m2=True):
    """Verify live GML implementation contracts for A-029..A-033 under C-005."""
    gm = _read_rel_text("objects/obj_GameManager/Create_0.gml")
    nm = _read_rel_text("objects/obj_NemesisManager/Create_0.gml")
    fm = _read_rel_text("objects/obj_FactionManager/Create_0.gml")
    bm_c = _read_rel_text("objects/obj_BattleManager/Create_0.gml")
    bm_d = _read_rel_text("objects/obj_BattleManager/Draw_64.gml")
    rs = _read_rel_text("scripts/scr_research_tree_system/scr_research_tree_system.gml")
    ss = _read_rel_text("scripts/scr_save_system/scr_save_system.gml")
    yyp = _read_rel_text("MechMakerConcept.yyp")

    # A-029: Normalized 100% pool, 5 stances, alpha_player, 51% veto, end_turn, reset, save/load
    shares = [int(m.group(1)) for m in re.finditer(r"corp_(?:vhi|aod|rust|hats):\s*\{[\s\S]{0,350}?market_share_pct:\s*(\d+)", gm)]
    m_pmc = re.search(r"\bpmc_market_share_pct\s*=\s*(\d+)", gm)
    init_sum_100 = (len(shares) == 4 and m_pmc is not None and (sum(shares) + int(m_pmc.group(1)) == 100))

    m_eval = re.search(r"evaluate_rival_corporations_turn\s*=\s*function\(\)\s*\{([\s\S]*?)\n\};", gm)
    eval_body = m_eval.group(1) if m_eval else ""
    a029_stances = all(s in eval_body for s in STANCES)
    a029_alpha = ("get_corp_alpha_player" in gm) and ("0.20" in gm) and ("0.40" in gm) and ("0.65" in gm)
    a029_veto = ("controlling_interest" in eval_body) and ("STEAL_TECH" in eval_body) and ("SABOTAGE_RIVAL" in eval_body)
    a029_end_turn = ("evaluate_rival_corporations_turn()" in gm) and ("recompute_resource_scarcity()" in gm)
    a029_reset = ("reset_campaign_state" in gm) and ("elimination_path" in gm) and ("player_stolen_blueprints" in gm)
    a029_save = (
        ("rival_corporations" in ss)
        and ("pmc_market_share_pct" in ss)
        and ("sol_monopoly_achieved" in ss)
        and ("player_rd_freeze_turns" in ss)
        and ("ensure_rival_tycoon_state" in ss)
    )

    # A-030: 20 nodes, ACTIVE_MINING preserved, deploy_to_node guard, assault_mining_node, scarcity
    a030_nodes = (
        ("resource_group" in gm)
        and ("owner_id" in gm)
        and ("CORP_CONTROLLED" in gm)
        and ("DESTROYED" in gm)
        and ("assault_mining_node" in gm)
        and ("recompute_resource_scarcity" in gm)
        and ("get_scarcity_surcharge_mult" in gm)
    )
    m_dep = re.search(r"deploy_to_node\s*=\s*function\([^)]*\)\s*\{([\s\S]*?)\n\};", gm)
    dep_body = m_dep.group(1) if m_dep else ""
    a030_deploy_guard = ("CORP_CONTROLLED" in dep_body) and ("DESTROYED" in dep_body) and ("ACTIVE_MINING" in dep_body)

    # A-031: 3-way espionage, non-destructive leaks, R&D freeze (no obj_GameManager[$), Nemesis mapping
    m_esp = re.search(r"resolve_corporate_espionage\s*=\s*function\([^)]*\)\s*\{([\s\S]*?)\n\};", gm)
    esp_body = m_esp.group(1) if m_esp else ""
    a031_espionage = (
        ("player_to_rival" in esp_body)
        and ("rival_to_player" in esp_body)
        and ("rival_to_rival" in esp_body)
        and ("BLUEPRINT" in esp_body)
        and ("ALLOY" in esp_body)
        and ("_LEAK" in esp_body)
        and ("launch_player_espionage" in gm)
        and ("execute_counter_espionage_raid" in gm)
    )
    m_radv = re.search(r"function\s+scr_research_advance_turn\(\)\s*\{([\s\S]*?)\n\}", rs)
    radv_body = m_radv.group(1) if m_radv else ""
    a031_rd_freeze = ("player_rd_freeze_turns" in radv_body) and ("obj_GameManager[$" not in rs)
    a031_nemesis = (
        ("contract_faction" in nm)
        and ("_corp.contract_faction" in nm)
        and ('"is_destroyed"' in nm)
    )

    # A-032: node_distress_mult, zero-sum transfer, Path A/B, HQ Strike, flyoff mods, unified !is_eliminated
    a032_share_math = (
        ("_node_distress_mult" in gm)
        and ("transfer_market_share" in gm)
        and ("reconcile_market_share_pool" in gm)
        and ("min(60," not in gm)
        and ("min(75," not in gm)
        and ("min(80," not in gm)
    )
    a032_hq_strike = (
        ("can_launch_hq_strike" in gm)
        and ("launch_hq_strike_battle" in gm)
        and ("execute_corporate_hq_strike" in gm)
        and ("MILITARY_DESTRUCTION" in gm)
        and ("is_hq_strike" in bm_c)
        and ("is_hq_strike" in bm_d)
        and ("is_eliminated" in bm_c)
    )
    a032_flyoff = (
        ("get_trial_corporate_modifiers" in fm)
        and ("player_edge_pts" in fm)
        and ("board_veto_pts" in fm)
        and ("rival_edge_pts" in fm)
    )

    # A-033: competitor_ai_lore.json registration & loader + pure ASCII
    lore_path = os.path.join(ROOT, "datafiles", "competitor_ai_lore.json")
    lore_ascii_ok = False
    if os.path.isfile(lore_path):
        with open(lore_path, "r", encoding="utf-8") as lf:
            lore_raw = lf.read()
        lore_data = json.loads(lore_raw)
        lore_ascii_ok = (
            all(ord(ch) <= 127 for ch in lore_raw)
            and all(k in lore_data for k in ("corporations", "corporate_hq_targets", "stance_comms_barks", "espionage_leak_templates", "elimination_chronicles"))
        )
    a033_lore = (
        lore_ascii_ok
        and ('"competitor_ai_lore.json"' in yyp)
        and ("load_competitor_ai_lore" in gm)
        and ("get_corp_stance_bark" in gm)
    )

    m1_checks = {
        "a029_init_pool_100": init_sum_100,
        "a029_five_stances": a029_stances,
        "a029_alpha_player_scaling": a029_alpha,
        "a029_51pct_board_veto": a029_veto,
        "a029_end_turn_wired": a029_end_turn,
        "a029_reset_campaign_complete": a029_reset,
        "a029_save_load_persisted": a029_save,
        "a030_nodes_and_scarcity": a030_nodes,
        "a030_deploy_to_node_guarded": a030_deploy_guard,
        "a031_three_way_espionage": a031_espionage,
        "a031_rd_freeze_safe": a031_rd_freeze,
        "a031_nemesis_contract_faction": a031_nemesis,
        "a032_distress_and_zero_sum": a032_share_math,
        "a032_hq_strike_and_xspec_gate": a032_hq_strike,
        "a032_flyoff_corporate_modifiers": a032_flyoff,
        "a033_lore_json_yyp_loader": a033_lore,
    }

    hq_c = _read_rel_text("objects/obj_HQTerminal/Create_0.gml")
    hq_s = _read_rel_text("objects/obj_HQTerminal/Step_0.gml")
    hq_d = _read_rel_text("objects/obj_HQTerminal/Draw_64.gml")
    m2_checks = {
        "m2_hq_mining_ui_20_nodes": ("war_map_mode == 1" in hq_d) and ("assault_mining_node" in hq_d) and ("[MINING (20)]" in hq_d),
        "m2_hq_stock_exchange_actions": ("launch_player_espionage" in hq_d) and ("execute_counter_espionage_raid" in hq_d) and ("[LIQUIDATED // HQ DESTROYED]" in hq_d) and ("[INTEL HEIST -35k]" in hq_d) and ("[COUNTER-RAID -35k]" in hq_d),
        "m2_hq_strike_modal_and_esc": ("hq_strike_modal_corp_id" in hq_c) and ("hq_strike_modal_corp_id" in hq_s) and ("hq_strike_modal_corp_id" in hq_d) and ("launch_hq_strike_battle" in hq_d) and ("execute_corporate_hq_strike" in hq_d),
        "m2_hq_flyoff_corporate_edge": ("get_trial_corporate_modifiers" in hq_c) and ("get_trial_corporate_modifiers" in hq_d),
        "m2_hq_lore_alerts_wired": ("competitor_ai_lore" in hq_d) and ("sync_corp_intel_to_alerts_feed" in hq_c) and ("sync_corp_intel_to_alerts_feed" in hq_s) and ("is_node_raid: true" in hq_d),
    }

    return {"m1_checks": m1_checks, "m2_checks": m2_checks}


def main():
    parser = argparse.ArgumentParser(description="Headless Competitor AI Antagonist Simulation")
    parser.add_argument("--turns", type=int, default=30, help="Turns per simulation run (default: 30)")
    parser.add_argument("--seed", type=int, default=None, help="Single deterministic seed override")
    parser.add_argument("--seeds", type=str, default=None, help="Comma-separated seed list (default: 101,202,303,404,505)")
    parser.add_argument("--quiet", action="store_true", help="Print only gate verdict summary")
    parser.add_argument("--skip-m2", action="store_true", help="Skip enforcing Milestone 2 obj_HQTerminal contracts")
    args = parser.parse_args()

    if args.seed is not None:
        seeds = [args.seed]
    elif args.seeds:
        seeds = [int(x.strip()) for x in args.seeds.split(",") if x.strip()]
    else:
        seeds = list(DEFAULT_SEEDS)

    sys.exit(run_verification_suite(turns=args.turns, seeds=seeds, quiet=args.quiet, require_m2=not args.skip_m2))


if __name__ == "__main__":
    main()
