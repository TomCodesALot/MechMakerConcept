#!/usr/bin/env python3
"""
tools/qa_live_proton_flagship_siege_and_horizon.py
Live Proton (DISPLAY=:0) end-to-end verification harness for commit 5a89060+:
  - Full backup/restore of %LOCALAPPDATA%/MechMakerConcept/ in try/finally
  - Scenario A: Save Load -> War-Map Rollouts (deployable_mechs[0] + superpower MP rollout)
                -> Dossier PHASE X/3 badge -> [CAMPAIGN HORIZON] <-> [FACTION LEDGER] toggle
  - Scenario B: Map 24 Flagship Siege Victory Path (Red Alert modal ESC/click block ->
                [DEPLOY TO EXTERIOR HULL] -> Map 24 [SIEGE: NO RETREAT] ESC/button lock ->
                [C] duels off + [U] AUTO_SIM -> 3 waves + PD Flak -> Victory AAR ->
                HQ debrief_modal_open dismissal -> F5 save verify offensive_broken_turns == 20)
  - Scenario C: Map 24 Flagship Siege Defeat Path (1-HP / damaged hull fixture -> Map 24 AUTO_SIM ->
                Defeat AAR -> debrief suppression -> FOUNDRY CAPTURED // GAME OVER modal ->
                ESC block -> [LOAD CAMPAIGN SLOT] recovery)
  - Scenario D: Unified Campaign Victory Save/Load Round-Trip (pending_victory_modal +
                campaign_victory_data -> Load -> Victory Modal renders -> [ENDLESS SANDBOX])
  - Zero Code Error windows via wmctrl -l & zero GML runtime errors in boot_log.txt.
"""

import argparse
import copy
import fcntl
import glob
import json
import os
import re
import shutil
import signal
import struct
import subprocess
import sys
import time
from PIL import Image, ImageChops

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PROTON_BIN = "/home/tom/.local/share/Steam/steamapps/common/Proton - Experimental/proton"
STEAM_COMPAT_CLIENT = "/home/tom/.local/share/Steam"
STEAM_COMPAT_DATA = "/home/tom/.local/share/Steam/steamapps/compatdata/1670460"
RUNNER_EXE = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "ProgramData/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30/"
    "windows/x64/Runner.exe"
)
GAME_WIN_WINPATH = (
    r"C:\users\steamuser\AppData\Local\GameMakerStudio2-LTS2026\GMS2TEMP"
    r"\MechMakerConcept_5BF1DAE_VM\MechMakerConcept.win"
)
GAME_WIN_LINUXPATH = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "users/steamuser/AppData/Local/GameMakerStudio2-LTS2026/GMS2TEMP/"
    "MechMakerConcept_5BF1DAE_VM/MechMakerConcept.win"
)
APPDATA_DIR = (
    "/home/tom/.local/share/Steam/steamapps/compatdata/1670460/pfx/drive_c/"
    "users/steamuser/AppData/Local/MechMakerConcept"
)
SCRATCH_DIR = "/home/tom/.gemini/antigravity/scratch/teamwork_tmp/qa_flagship_siege"
BACKUP_DIR = os.path.join(SCRATCH_DIR, "appdata_backup")
SHOTS_DIR = os.path.join(SCRATCH_DIR, "screenshots")
RUNNER_LOG_PATH = os.path.join(SCRATCH_DIR, "runner_stdout.log")

GUI_W = 1366
GUI_H = 768

FATAL_LOG_PATTERNS = [
    r"FATAL ERROR",
    r"ERROR in action number",
    r"#{10,}",
    r"Unhandled exception",
    r"Variable .* not set before reading",
    r"Trying to index a variable which is not an array",
    r"unable to convert .* to number",
    r"\bDoAdd\b.*\bExecution Error\b",
    r"\bDoSet\b.*\bExecution Error\b",
    r"\bDoConv\b.*\bExecution Error\b",
]


def resolve_xauthority():
    if os.environ.get("XAUTHORITY") and os.path.exists(os.environ["XAUTHORITY"]):
        return os.environ["XAUTHORITY"]
    xauth_files = glob.glob("/run/user/1000/xauth*")
    if xauth_files:
        return max(xauth_files, key=os.path.getmtime)
    home_xauth = os.path.expanduser("~/.Xauthority")
    if os.path.exists(home_xauth):
        return home_xauth
    return ""


def build_x11_env():
    env = dict(os.environ)
    env["STEAM_COMPAT_CLIENT_INSTALL_PATH"] = STEAM_COMPAT_CLIENT
    env["STEAM_COMPAT_DATA_PATH"] = STEAM_COMPAT_DATA
    env["DISPLAY"] = ":0"
    xauth = resolve_xauthority()
    if xauth:
        env["XAUTHORITY"] = xauth
    return env


def run_cmd(cmd, env=None):
    res = subprocess.run(cmd, shell=True, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    return res.stdout.strip()


def kill_lingering_runner():
    self_pid = os.getpid()
    parent_pid = os.getppid()
    killed = False
    for pid_str in os.listdir("/proc"):
        if not pid_str.isdigit():
            continue
        pid = int(pid_str)
        if pid in (self_pid, parent_pid):
            continue
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                raw = f.read()
            with open(f"/proc/{pid}/comm", "r", encoding="utf-8", errors="ignore") as f:
                comm = f.read().strip()
        except OSError:
            continue
        args = [a for a in raw.decode("utf-8", errors="ignore").split("\0") if a]
        if not args and comm.lower() != "runner.exe":
            continue
        exe_base = args[0].replace("\\", "/").rsplit("/", 1)[-1].lower() if args else ""
        is_runner = (
            comm.lower() == "runner.exe"
            or exe_base == "runner.exe"
            or (
                "preloader" in exe_base
                and any(a.replace("\\", "/").rsplit("/", 1)[-1].lower() == "runner.exe" for a in args)
            )
        )
        if is_runner:
            try:
                os.kill(pid, signal.SIGKILL)
                killed = True
            except OSError:
                pass
    if killed:
        time.sleep(0.8)


def backup_appdata():
    os.makedirs(SCRATCH_DIR, exist_ok=True)
    os.makedirs(SHOTS_DIR, exist_ok=True)
    if os.path.exists(BACKUP_DIR):
        shutil.rmtree(BACKUP_DIR)
    os.makedirs(APPDATA_DIR, exist_ok=True)
    shutil.copytree(APPDATA_DIR, BACKUP_DIR)
    print(f"[BACKUP] Saved full AppData state to {BACKUP_DIR}")


def restore_appdata():
    kill_lingering_runner()
    if not os.path.exists(BACKUP_DIR):
        return
    os.makedirs(APPDATA_DIR, exist_ok=True)
    for entry in os.listdir(APPDATA_DIR):
        p = os.path.join(APPDATA_DIR, entry)
        if os.path.isdir(p):
            shutil.rmtree(p)
        else:
            os.remove(p)
    for entry in os.listdir(BACKUP_DIR):
        src = os.path.join(BACKUP_DIR, entry)
        dst = os.path.join(APPDATA_DIR, entry)
        if os.path.isdir(src):
            shutil.copytree(src, dst)
        else:
            shutil.copy2(src, dst)
    print(f"[RESTORE] Restored original AppData state from {BACKUP_DIR}")


def _minimal_base_save():
    factions = {}
    for fk, nm, snm in [
        ("faction_a", "The Terran Coalition", "TERRAN"),
        ("faction_b", "The Outer Colonies", "COLONY"),
        ("faction_c", "Rogue Mercenary Syndicates", "SYNDICATE"),
        ("faction_d", "Apex Bio-Cybernetics Zaibatsu", "ZAIBATSU"),
        ("faction_e", "The Sidereal Sovereign League", "SIDEREAL"),
        ("faction_f", "The Tharsis Machine Consensus", "THARSIS"),
    ]:
        factions[fk] = {
            "id": fk,
            "name": nm,
            "short_name": snm,
            "standing": -20.0,
            "military_strength_score": 55.0,
            "offensive_broken_turns": 0,
            "siege_cooldown": 0,
            "is_dormant": False,
            "capitulated": False,
        }
    mp_contracts = {}
    for fk, nm in [
        ("faction_a", "The Terran Coalition"),
        ("faction_b", "The Outer Colonies"),
        ("faction_c", "Rogue Mercenary Syndicates"),
        ("faction_d", "Apex Bio-Cybernetics Zaibatsu"),
        ("faction_e", "The Sidereal Sovereign League"),
        ("faction_f", "The Tharsis Machine Consensus"),
    ]:
        mp_contracts[fk] = {
            "faction_id": fk,
            "faction_name": nm,
            "replaced": False,
            "adoption_stage": "UNADOPTED",
            "replacement_name": "None",
            "exported_grade": "C",
            "royalty_per_turn": 0,
            "tooling_turns_remaining": 0,
        }
    return {
        "version": "1.0.0",
        "timestamp": "2026-12-28",
        "game_state": {
            "funds": 500000,
            "escrow_funds": 0,
            "rd_points": 50,
            "current_turn": 24,
            "current_cycle_year": 215,
            "current_cycle_day": 3,
            "timeline_era": 2,
            "campaign_difficulty": "STANDARD",
            "difficulty_starter_bonus_applied": True,
            "total_sorties_won": 4,
            "supply_starvation": False,
            "time_speed": 0,
            "pmc_profile": {"commander_name": "Commander Vance", "pmc_name": "Iron Ridge PMC"},
            "inventory": {
                "raw_materials": {"mat_tungsten": 40, "mat_silica_carb": 30, "mat_tritium": 25, "mat_syn_flux": 10},
                "alloys": {"alloy_vanguard_comp": 20, "alloy_hyperion_matrix": 10},
                "deployable_mechs": [],
            },
            "facilities": {"roster_pilots": [], "pmc_memorial_wall": []},
            "nodes": [],
            "flagship": {
                "name": "USN-X Hephaestus",
                "class": "Pre-War Foundry Dreadnought",
                "hull_hp": 8500,
                "hull_max_hp": 8500,
                "current_sphere": "Earth Sphere",
                "current_sector_id": "earth_granite_redoubt",
                "destination_sphere": "",
                "transit_turns_left": 0,
                "moved_this_turn": False,
                "interception_threat": 0,
                "boarding_alert": False,
                "orbital_strike_available": True,
                "orbital_strike_cooldown": 0,
                "under_siege": False,
                "siege_attacker": "",
                "siege_attacker_name": "",
                "specialization_protocol": "",
                "upgrades": {
                    "fabrication_tier": 1, "mining_tier": 1, "defense_tier": 1, "weapons_tier": 1,
                    "propulsion_tier": 1, "pilot_suite_tier": 1, "sigint_tier": 1, "command_tier": 1,
                },
            },
            "research_system": {
                "unlocked_techs": {},
                "abandoned_techs": {},
                "eureka_boosts": {},
                "slots": [],
                "max_slots": 2,
                "selected_tech_id": "",
                "dossier_tech_id": "",
                "total_techs_researched": 0,
                "scroll_x": 0,
                "scroll_y": 0,
                "active_category": "WEAPONS",
            },
            "has_completed_intro": True,
            "has_completed_prologue": True,
            "has_completed_dossier": True,
            "has_dismissed_title_screen": True,
            "has_calibrated_foundry": True,
            "has_seen_syndicate_standdown": True,
            "has_completed_tutorial": True,
            "tutorial_step": 5,
            "tutorial_active": False,
            "selected_sortie_indices": [0, 1, 2, 3],
            "active_sortie_ids": [],
            "campaign_won": False,
            "campaign_victory_claimed": False,
            "campaign_victory_path": "",
            "pending_victory_modal": False,
            "campaign_victory_shown": False,
            "campaign_endless_mode": False,
            "flagship_captured_game_over": False,
        },
        "faction_state": {
            "faction_standing": {
                "faction_a": -20, "faction_b": 10, "faction_c": -30,
                "faction_d": 0, "faction_e": 0, "faction_f": -20,
            },
            "factions": factions,
            "active_contracts": [],
            "available_contracts": [],
            "mass_production_contracts": mp_contracts,
            "territory_database": {
                "earth_granite_redoubt": {
                    "id": "earth_granite_redoubt", "name": "Granite Deep Command",
                    "region": "EARTH", "subregion": "North America", "controlling_faction": "pmc",
                    "defense_rating": 80, "garrison_unit": "Ironclad Lance", "is_unlocked": True,
                    "daily_credits": 12000, "daily_materials": 5, "connected_ids": ["earth_cascadia_driver"],
                    "map_x": 160, "map_y": 140, "global_map_x": 320, "global_map_y": 240,
                },
                "earth_cascadia_driver": {
                    "id": "earth_cascadia_driver", "name": "Cascadia Mass-Driver Complex",
                    "region": "EARTH", "subregion": "Pacific Northwest", "controlling_faction": "faction_a",
                    "defense_rating": 75, "garrison_unit": "Terran Guard", "is_unlocked": True,
                    "daily_credits": 10000, "daily_materials": 4, "connected_ids": ["earth_granite_redoubt"],
                    "map_x": 120, "map_y": 130, "global_map_x": 270, "global_map_y": 240,
                },
            },
            "war_demographics": {
                "faction_a": {"name": "Terran Coalition", "pop_m": 4200, "mp_m": 120, "mp_max_m": 180, "conscription_lvl": 1, "war_score": 25, "war_exhaustion": 12, "capitulated": False},
                "faction_b": {"name": "Outer Colonies", "pop_m": 1800, "mp_m": 60, "mp_max_m": 90, "conscription_lvl": 1, "war_score": 22, "war_exhaustion": 14, "capitulated": False},
                "faction_c": {"name": "Rogue Syndicates", "pop_m": 650, "mp_m": 25, "mp_max_m": 40, "conscription_lvl": 2, "war_score": 10, "war_exhaustion": 20, "capitulated": False},
                "faction_d": {"name": "Apex Zaibatsu", "pop_m": 1400, "mp_m": 45, "mp_max_m": 70, "conscription_lvl": 1, "war_score": 18, "war_exhaustion": 11, "capitulated": False},
                "faction_e": {"name": "Sidereal League", "pop_m": 900, "mp_m": 35, "mp_max_m": 55, "conscription_lvl": 1, "war_score": 15, "war_exhaustion": 8, "capitulated": False},
                "faction_f": {"name": "Tharsis Consensus", "pop_m": 750, "mp_m": 40, "mp_max_m": 60, "conscription_lvl": 2, "war_score": 10, "war_exhaustion": 15, "capitulated": False},
            },
            "arms_race_state": {
                "faction_a": {"index": 45, "embargo": False},
                "faction_b": {"index": 40, "embargo": False},
                "faction_c": {"index": 60, "embargo": False},
                "faction_d": {"index": 35, "embargo": False},
                "faction_e": {"index": 30, "embargo": False},
                "faction_f": {"index": 55, "embargo": False},
            },
            "pmc_war_contribution": 18,
            "global_casualties_m": 12.4,
            "counter_hegemony_bloc": {"active": False, "cohesion": 15, "member_factions": [], "peace_truce_turns_left": 0, "summit_resolved": False},
            "pending_sol_peace_conference": False,
            "peace_annex_only": False,
            "salvage_double_active": False,
        },
        "blueprint_state": {
            "unlocked_blueprints": {},
            "unlocked_components": {},
            "unlocked_recipes": {},
            "masterwork_inventory": [],
            "discovered_alloy_codex": [],
        },
        "hq_state": {
            "refinery_method_idx": 0,
            "refinery_purity_mult": 1.0,
            "crucible_process_method": "ARC_SMELT",
            "discovered_master_alloys": {},
            "squad_slot_roles": ["VANGUARD", "STRIKER", "ARTILLERY", "SUPPORT"],
            "campaign_victory_shown": False,
            "campaign_endless_mode": False,
        },
    }


def load_base_save():
    for fname in ["pmc_autosave.json", "pmc_save_slot_1.json"]:
        cand = os.path.join(BACKUP_DIR, fname)
        if os.path.exists(cand):
            with open(cand, "r", encoding="utf-8") as f:
                data = json.load(f)
            if isinstance(data, dict) and "game_state" in data and "faction_state" in data:
                return data
    return _minimal_base_save()


def normalize_fixture_base(save_data):
    d = copy.deepcopy(save_data)
    gs = d["game_state"]
    fs = d["faction_state"]
    gs["has_completed_intro"] = True
    gs["has_completed_dossier"] = True
    gs["has_dismissed_title_screen"] = True
    gs["has_calibrated_foundry"] = True
    gs["has_seen_syndicate_standdown"] = True
    gs["has_completed_tutorial"] = True
    gs["tutorial_step"] = 5
    gs["tutorial_active"] = False
    gs["campaign_won"] = False
    gs["campaign_victory_claimed"] = False
    gs["campaign_victory_path"] = ""
    gs["pending_victory_modal"] = False
    gs["campaign_victory_shown"] = False
    gs["campaign_endless_mode"] = False
    gs["flagship_captured_game_over"] = False
    gs["active_faction_crisis"] = None
    gs["pending_foundry_audit"] = None
    gs["supply_starvation"] = False
    gs["antitrust_threat_pending"] = False
    gs["inventory"]["raw_materials"]["mat_tritium"] = max(25, int(gs["inventory"]["raw_materials"].get("mat_tritium", 25)))
    gs["flagship"]["under_siege"] = False
    gs["flagship"]["siege_attacker"] = ""
    gs["flagship"]["siege_attacker_name"] = ""
    gs["flagship"]["boarding_alert"] = False
    gs["flagship"]["interception_threat"] = 0
    gs["flagship"]["current_sphere"] = "Earth Sphere"
    gs["flagship"]["current_sector_id"] = "earth_granite_redoubt"
    gs["flagship"]["moved_this_turn"] = False

    fs["pending_sol_peace_conference"] = False
    fs["pending_peace_settlement"] = None
    if "counter_hegemony_bloc" in fs and isinstance(fs["counter_hegemony_bloc"], dict):
        fs["counter_hegemony_bloc"]["peace_truce_turns_left"] = 0
    for fk, fac in fs["factions"].items():
        fac["offensive_broken_turns"] = 0
        fac["siege_cooldown"] = 0
        fac["is_dormant"] = False
        fac["capitulated"] = False

    if "hq_state" in d and isinstance(d["hq_state"], dict):
        d["hq_state"]["campaign_victory_shown"] = False
        d["hq_state"]["campaign_endless_mode"] = False
    return d


def build_all_fixtures():
    base = normalize_fixture_base(load_base_save())

    # ------------------------------------------------------------------
    # Scenario A (Slot 1): War-Map Rollouts + Campaign Horizon (Phase 2)
    # ------------------------------------------------------------------
    scen_a = copy.deepcopy(base)
    gs_a = scen_a["game_state"]
    fs_a = scen_a["faction_state"]
    gs_a["current_turn"] = 25
    gs_a["timeline_era"] = 2
    gs_a["inventory"]["deployable_mechs"] = [
        {
            "id": "qa_unit_rollout_01",
            "name": "IR-V02 Stratos Valkyrie",
            "callsign": "STRATOS-01",
            "lineage_idx": 2,
            "class": "LIGHT RECON",
            "weight_class": "LIGHT RECON",
            "armor_rating": 1450,
            "power_output": 18,
            "speed": 88,
            "current_condition_pct": 1.0,
            "status": "READY",
            "weapons": ["wp_beam_carbine", "wp_beam_saber"],
            "is_masterwork": True,
        }
    ]
    if "earth_granite_redoubt" in fs_a.get("territory_database", {}):
        fs_a["territory_database"]["earth_granite_redoubt"]["controlling_faction"] = "pmc"
    if "earth_cascadia_driver" in fs_a.get("territory_database", {}):
        fs_a["territory_database"]["earth_cascadia_driver"]["controlling_faction"] = "faction_a"
    fs_a["mass_production_contracts"]["faction_a"]["replaced"] = True
    fs_a["mass_production_contracts"]["faction_a"]["adoption_stage"] = "ROLLOUT"
    fs_a["mass_production_contracts"]["faction_a"]["replacement_name"] = "TH-X99 IRON VALKYRIE"
    fs_a["mass_production_contracts"]["faction_a"]["exported_grade"] = "A"
    fs_a["mass_production_contracts"]["faction_a"]["royalty_per_turn"] = 48000

    # ------------------------------------------------------------------
    # Scenario B (Slot 2): Map 24 Flagship Siege Victory Path (Deterministic)
    # ------------------------------------------------------------------
    scen_b = copy.deepcopy(base)
    gs_b = scen_b["game_state"]
    fs_b = scen_b["faction_state"]
    gs_b["campaign_difficulty"] = "STORY"
    gs_b["timeline_era"] = 1
    gs_b["current_turn"] = 18
    gs_b["funds"] = 400000
    gs_b["flagship"]["under_siege"] = True
    gs_b["flagship"]["siege_attacker"] = "faction_a"
    gs_b["flagship"]["siege_attacker_name"] = "The Terran Coalition"
    gs_b["flagship"]["specialization_protocol"] = "siege_fortress"
    gs_b["flagship"]["upgrades"]["defense_tier"] = 5
    gs_b["flagship"]["upgrades"]["command_tier"] = 5
    gs_b["flagship"]["upgrades"]["weapons_tier"] = 5
    gs_b["inventory"]["deployable_mechs"] = [
        {
            "id": f"qa_siege_win_{i}",
            "name": f"Vanguard Siege Ace-{i+1}",
            "callsign": f"ACE-{i+1}",
            "lineage_idx": 1,
            "class": "HEAVY ASSAULT",
            "armor_rating": 2800,
            "power_output": 24,
            "speed": 90,
            "current_condition_pct": 1.0,
            "status": "READY",
            "is_masterwork": True,
            "weapons": ["wp_beam_carbine", "wp_beam_saber"],
        }
        for i in range(4)
    ]
    gs_b["selected_sortie_indices"] = [0, 1, 2, 3]
    fs_b["faction_standing"]["faction_a"] = -92
    fs_b["factions"]["faction_a"]["standing"] = -92

    # ------------------------------------------------------------------
    # Scenario C (Slot 3): Map 24 Flagship Siege Defeat Path (1-HP / Damaged Fixture)
    # ------------------------------------------------------------------
    scen_c = copy.deepcopy(base)
    gs_c = scen_c["game_state"]
    fs_c = scen_c["faction_state"]
    gs_c["campaign_difficulty"] = "IRONMAN"
    gs_c["timeline_era"] = 4
    gs_c["current_turn"] = 90
    gs_c["supply_starvation"] = True
    if isinstance(gs_c.get("research_system"), dict):
        gs_c["research_system"]["unlocked_techs"] = {}
    gs_c["flagship"]["under_siege"] = True
    gs_c["flagship"]["siege_attacker"] = "faction_f"
    gs_c["flagship"]["siege_attacker_name"] = "The Tharsis Machine Consensus"
    gs_c["flagship"]["hull_hp"] = 1
    gs_c["flagship"]["hull_max_hp"] = 8500
    gs_c["flagship"]["specialization_protocol"] = ""
    for k in gs_c["flagship"]["upgrades"]:
        gs_c["flagship"]["upgrades"][k] = 1
    gs_c["inventory"]["deployable_mechs"] = [
        {
            "id": f"qa_siege_loss_{i}",
            "name": f"Crippled Frame-{i+1}",
            "callsign": f"CRIP-{i+1}",
            "lineage_idx": 0,
            "class": "LIGHT",
            "armor_rating": 1,
            "power_output": 4,
            "speed": 10,
            "current_condition_pct": 0.001,
            "status": "DAMAGED",
            "is_masterwork": False,
            "weapons": ["wp_starter_mg_90"],
        }
        for i in range(4)
    ]
    gs_c["selected_sortie_indices"] = [0, 1, 2, 3]
    for fk in ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"]:
        fs_c["faction_standing"][fk] = -95
        if fk in fs_c["factions"]:
            fs_c["factions"][fk]["standing"] = -95

    # ------------------------------------------------------------------
    # Scenario D (Autosave): Unified Campaign Victory Save/Load Round-Trip
    # ------------------------------------------------------------------
    scen_d = copy.deepcopy(base)
    gs_d = scen_d["game_state"]
    gs_d["current_turn"] = 95
    gs_d["timeline_era"] = 4
    gs_d["campaign_won"] = True
    gs_d["campaign_victory_claimed"] = True
    gs_d["campaign_victory_path"] = "WARLORD"
    gs_d["pending_victory_modal"] = True
    gs_d["campaign_victory_shown"] = False
    gs_d["campaign_endless_mode"] = False
    gs_d["campaign_victory_data"] = {
        "path": "WARLORD",
        "victory_path": "WARLORD",
        "title": "SOL HEGEMON SUPREME",
        "subtitle": "SOVEREIGN MILITARY DOMINANCE // WARLORD PATH",
        "badge": "* UNRIVALED SOL HEGEMONY *",
        "quote": "\"Steel forged in the belt now commands the stars.\"",
        "chronicle": (
            "Iron Ridge PMC achieved decisive orbital and terrestrial supremacy across the Sol System, "
            "compelling every rival power to ratify your sovereign charter."
        ),
        "stat_highlights": [
            "Theater Control: 68% of Sol System",
            "Flagship Defense: Hephaestus Unbroken",
            "Total Sorties Won: 18 Operations",
            "Fleet Strength: 4 Masterwork Mobile Suits",
        ],
        "turn": 95,
        "year": 217,
        "day": 14,
    }
    if "hq_state" in scen_d and isinstance(scen_d["hq_state"], dict):
        scen_d["hq_state"]["campaign_victory_shown"] = False
        scen_d["hq_state"]["campaign_endless_mode"] = False

    # Write clean AppData test state
    legacy_path = os.path.join(APPDATA_DIR, "legacy_vault.json")
    if os.path.exists(legacy_path):
        os.remove(legacy_path)

    settings_path = os.path.join(APPDATA_DIR, "settings.json")
    settings_data = {
        "master_volume": 1.0,
        "bgm_volume": 0.48,
        "sfx_volume": 0.85,
        "master_muted": True,
        "bgm_muted": False,
        "sfx_muted": False,
        "fullscreen": False,
        "combat_speed": 2.0,
        "duels_enabled": False,
    }
    with open(settings_path, "w", encoding="utf-8") as f:
        json.dump(settings_data, f, indent=2)

    # Clear boot_log.txt so only events from this run are audited
    boot_log_path = os.path.join(APPDATA_DIR, "boot_log.txt")
    if os.path.exists(boot_log_path):
        os.remove(boot_log_path)

    slot_map = {
        "pmc_save_slot_1.json": scen_a,
        "pmc_save_slot_2.json": scen_b,
        "pmc_save_slot_3.json": scen_c,
        "pmc_autosave.json": scen_d,
    }
    for fname, payload in slot_map.items():
        with open(os.path.join(APPDATA_DIR, fname), "w", encoding="utf-8") as f:
            json.dump(payload, f)
    print("[FIXTURES] Wrote Scenarios A/B/C/D fixtures into AppData.")


def check_code_error_windows(env):
    out = run_cmd("wmctrl -l", env=env)
    for line in out.splitlines():
        low = line.lower()
        if "code error" in low or ("gamemaker" in low and "error" in low):
            err_wid = line.split()[0]
            err_shot = os.path.join(SHOTS_DIR, "FATAL_CODE_ERROR.png")
            run_cmd(f"import -window {err_wid} {err_shot}", env=env)
            print(f"[FATAL] Captured Code Error dialog to {err_shot}")
            raise AssertionError(f"GameMaker Code Error window detected: {line} (screenshot: {err_shot})")


def find_game_window(env, timeout=45):
    t0 = time.time()
    while time.time() - t0 < timeout:
        check_code_error_windows(env)
        out = run_cmd("wmctrl -l -p", env=env)
        for line in out.splitlines():
            if ("Iron Vanguard" in line or "MechMakerConcept" in line) and "GameMaker-LTS" not in line and "Code Error" not in line:
                parts = line.split()
                if len(parts) >= 4:
                    return parts[0]
        time.sleep(0.5)
    raise TimeoutError("Iron Vanguard / MechMakerConcept Runner window did not appear within timeout.")


def get_window_geometry(win_id, env):
    info = run_cmd(f"xwininfo -id {win_id}", env=env)
    geom = {"x": 0, "y": 0, "w": GUI_W, "h": GUI_H}
    for line in info.splitlines():
        if "Absolute upper-left X:" in line:
            geom["x"] = int(line.split(":")[1].strip())
        elif "Absolute upper-left Y:" in line:
            geom["y"] = int(line.split(":")[1].strip())
        elif "Width:" in line:
            geom["w"] = int(line.split(":")[1].strip())
        elif "Height:" in line:
            geom["h"] = int(line.split(":")[1].strip())
    return geom


def gui_to_win(gx, gy, geom):
    wx = int(round(gx * (geom["w"] / float(GUI_W))))
    wy = int(round(gy * (geom["h"] / float(GUI_H))))
    return wx, wy


def get_screen_size(env):
    out = run_cmd("xrandr | grep '*'", env=env)
    m = re.search(r"(\d+)x(\d+)", out)
    if m:
        return int(m.group(1)), int(m.group(2))
    out2 = run_cmd("xrandr | head -n 3", env=env)
    m2 = re.search(r"current\s+(\d+)\s*x\s*(\d+)", out2)
    if m2:
        return int(m2.group(1)), int(m2.group(2))
    return 2560, 1600


class UInputController:
    """Kernel-level uinput absolute pointer + keyboard controller (works reliably on Wayland/XWayland)."""
    UI_SET_EVBIT = 0x40045564
    UI_SET_KEYBIT = 0x40045565
    UI_SET_ABSBIT = 0x40045567
    UI_SET_PROPBIT = 0x4004556e
    UI_DEV_SETUP = 0x405c5503
    UI_ABS_SETUP = 0x401c5504
    UI_DEV_CREATE = 0x5501
    UI_DEV_DESTROY = 0x5502

    EV_SYN = 0x00
    EV_KEY = 0x01
    EV_ABS = 0x03
    SYN_REPORT = 0x00
    ABS_X = 0x00
    ABS_Y = 0x01
    BTN_LEFT = 0x110
    INPUT_PROP_DIRECT = 0x01

    KEY_MAP = {
        "Escape": 1,
        "u": 22,
        "c": 46,
        "F5": 63,
    }

    def __init__(self, screen_w, screen_h):
        self.fd = None
        self.screen_w = screen_w
        self.screen_h = screen_h
        try:
            fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
            fcntl.ioctl(fd, self.UI_SET_EVBIT, self.EV_KEY)
            fcntl.ioctl(fd, self.UI_SET_KEYBIT, self.BTN_LEFT)
            for kc in self.KEY_MAP.values():
                fcntl.ioctl(fd, self.UI_SET_KEYBIT, kc)
            fcntl.ioctl(fd, self.UI_SET_EVBIT, self.EV_ABS)
            fcntl.ioctl(fd, self.UI_SET_ABSBIT, self.ABS_X)
            fcntl.ioctl(fd, self.UI_SET_ABSBIT, self.ABS_Y)
            fcntl.ioctl(fd, self.UI_SET_PROPBIT, self.INPUT_PROP_DIRECT)
            fcntl.ioctl(fd, self.UI_ABS_SETUP, struct.pack("<HHiiiiii", self.ABS_X, 0, 0, 0, max(1, screen_w - 1), 0, 0, 0))
            fcntl.ioctl(fd, self.UI_ABS_SETUP, struct.pack("<HHiiiiii", self.ABS_Y, 0, 0, 0, max(1, screen_h - 1), 0, 0, 0))
            setup = struct.pack("<HHHH80sI", 0x03, 0x1234, 0x567a, 1, b"qa-proton-input", 0)
            fcntl.ioctl(fd, self.UI_DEV_SETUP, setup)
            fcntl.ioctl(fd, self.UI_DEV_CREATE)
            time.sleep(0.6)
            self.fd = fd
            print(f"[INPUT] Initialized uinput absolute controller ({screen_w}x{screen_h})")
        except Exception as ex:
            print(f"[INPUT] uinput unavailable ({ex}); falling back to xdotool")
            self.fd = None

    def _emit(self, etype, code, val):
        os.write(self.fd, struct.pack("<qqHHi", 0, 0, etype, code, val))

    def move_and_click(self, abs_x, abs_y):
        if self.fd is not None:
            cx = max(0, min(self.screen_w - 1, int(abs_x)))
            cy = max(0, min(self.screen_h - 1, int(abs_y)))
            self._emit(self.EV_ABS, self.ABS_X, cx)
            self._emit(self.EV_ABS, self.ABS_Y, cy)
            self._emit(self.EV_SYN, self.SYN_REPORT, 0)
            time.sleep(0.10)
            self._emit(self.EV_KEY, self.BTN_LEFT, 1)
            self._emit(self.EV_SYN, self.SYN_REPORT, 0)
            time.sleep(0.09)
            self._emit(self.EV_KEY, self.BTN_LEFT, 0)
            self._emit(self.EV_SYN, self.SYN_REPORT, 0)
            return True
        return False

    def send_key(self, key_name):
        if self.fd is not None and key_name in self.KEY_MAP:
            kc = self.KEY_MAP[key_name]
            self._emit(self.EV_KEY, kc, 1)
            self._emit(self.EV_SYN, self.SYN_REPORT, 0)
            time.sleep(0.07)
            self._emit(self.EV_KEY, kc, 0)
            self._emit(self.EV_SYN, self.SYN_REPORT, 0)
            return True
        return False

    def close(self):
        if self.fd is not None:
            try:
                fcntl.ioctl(self.fd, self.UI_DEV_DESTROY)
            except Exception:
                pass
            try:
                os.close(self.fd)
            except Exception:
                pass
            self.fd = None


_UINPUT = None


def click_gui(win_id, geom, gx, gy, label, env, post_delay=0.55):
    check_code_error_windows(env)
    wx, wy = gui_to_win(gx, gy, geom)
    abs_x = geom["x"] + wx
    abs_y = geom["y"] + wy
    print(f"  [CLICK] {label} | GUI({gx},{gy}) -> Screen({abs_x},{abs_y})")
    run_cmd(f"xdotool windowactivate --sync {win_id} windowraise {win_id}", env=env)
    if _UINPUT is not None and _UINPUT.move_and_click(abs_x, abs_y):
        pass
    else:
        run_cmd(f"xdotool mousemove {abs_x} {abs_y}", env=env)
        time.sleep(0.10)
        run_cmd("xdotool mousedown 1", env=env)
        time.sleep(0.09)
        run_cmd("xdotool mouseup 1", env=env)
    time.sleep(post_delay)
    check_code_error_windows(env)


def press_key(win_id, key_name, label, env, post_delay=0.45):
    check_code_error_windows(env)
    print(f"  [KEY] {label} ({key_name})")
    run_cmd(f"xdotool windowactivate --sync {win_id} windowraise {win_id}", env=env)
    if _UINPUT is not None and _UINPUT.send_key(key_name):
        pass
    else:
        run_cmd(f"xdotool windowactivate --sync {win_id} key {key_name}", env=env)
    time.sleep(post_delay)
    check_code_error_windows(env)


def capture_screenshot(win_id, name, env):
    check_code_error_windows(env)
    path = os.path.join(SHOTS_DIR, f"{name}.png")
    run_cmd(f"import -window {win_id} {path}", env=env)
    assert os.path.exists(path), f"Screenshot capture failed: {path}"
    im = Image.open(path).convert("RGB")
    assert im.width >= 640 and im.height >= 480, f"Unexpected screenshot size: {im.size}"
    print(f"  [SHOT] {path} ({im.width}x{im.height})")
    return im


def sample_gui_pixel(im, geom, gx, gy):
    px = min(im.width - 1, max(0, int(round(gx * (im.width / float(GUI_W))))))
    py = min(im.height - 1, max(0, int(round(gy * (im.height / float(GUI_H))))))
    return im.getpixel((px, py))


def color_close(c1, c2, tol=35):
    return abs(c1[0] - c2[0]) <= tol and abs(c1[1] - c2[1]) <= tol and abs(c1[2] - c2[2]) <= tol


def box_diff_mean(im1, im2, geom, gx0, gy0, gx1, gy1):
    x0 = max(0, int(gx0 * (im1.width / float(GUI_W))))
    y0 = max(0, int(gy0 * (im1.height / float(GUI_H))))
    x1 = min(im1.width, int(gx1 * (im1.width / float(GUI_W))))
    y1 = min(im1.height, int(gy1 * (im1.height / float(GUI_H))))
    c1 = im1.crop((x0, y0, x1, y1))
    c2 = im2.crop((x0, y0, x1, y1))
    diff = ImageChops.difference(c1, c2)
    pixels = list(diff.get_flattened_data()) if hasattr(diff, "get_flattened_data") else list(diff.getdata())
    if not pixels:
        return 0.0
    return sum((p[0] + p[1] + p[2]) / 3.0 for p in pixels) / len(pixels)


def check_edge_hits(im, geom, gx_list, gy, pred):
    hits = 0
    for gx in gx_list:
        for dy in (-1, 0, 1):
            c = sample_gui_pixel(im, geom, gx, gy + dy)
            if pred(c):
                hits += 1
                break
    return hits


def check_vert_edge_hits(im, geom, gx, gy_list, pred):
    hits = 0
    for gy in gy_list:
        for dx in (-1, 0, 1):
            c = sample_gui_pixel(im, geom, gx + dx, gy)
            if pred(c):
                hits += 1
                break
    return hits


def detect_aar_geometry(im, geom):
    xs = list(range(380, 990, 40))
    side_ys = list(range(260, 541, 20))
    is_green = lambda c: c[1] >= 180 and c[0] <= 75 and c[2] <= 75
    is_red = lambda c: c[0] >= 180 and c[1] <= 75 and c[2] <= 75

    # Evaluate bottom border (y=600..668) + left/right borders (x=343, x=1023 across y=260..540)
    # so a top-edge [LIVE COMMS] red radio banner (~y=153) cannot misclassify VICTORY_AAR as DEFEAT_AAR.
    g_left = check_vert_edge_hits(im, geom, 343, side_ys, is_green)
    g_right = check_vert_edge_hits(im, geom, 1023, side_ys, is_green)
    r_left = check_vert_edge_hits(im, geom, 343, side_ys, is_red)
    r_right = check_vert_edge_hits(im, geom, 1023, side_ys, is_red)

    candidate_bot_ys = [604, 614, 615] + [y for y in range(598, 668, 2) if y not in (604, 614, 615)]
    for bot_y in candidate_bot_ys:
        g_bot = check_edge_hits(im, geom, xs, bot_y, is_green)
        r_bot = check_edge_hits(im, geom, xs, bot_y, is_red)
        g_ok = g_bot >= len(xs) // 2 and (g_left >= len(side_ys) // 2 or g_right >= len(side_ys) // 2)
        r_ok = r_bot >= len(xs) // 2 and (r_left >= len(side_ys) // 2 or r_right >= len(side_ys) // 2)
        if not g_ok and not r_ok:
            continue

        top_y = max(80, GUI_H - bot_y)
        btn_y_min = max(510, top_y + 350)
        btn_y_max = min(GUI_H - 44, bot_y - 44)
        for by in range(btn_y_min, btn_y_max + 1, 2):
            btn_green = check_edge_hits(im, geom, [560, 620, 683, 740, 800], by, lambda c: c[1] >= 170 and c[0] <= 120)
            if btn_green >= 3:
                g_score = g_bot + g_left + g_right
                r_score = r_bot + r_left + r_right
                state = "VICTORY_AAR" if (g_ok and g_score >= r_score) else "DEFEAT_AAR"
                return state, min(GUI_H - 24, by + 22)
    return None, None


def detect_aar_state(im, geom):
    state, _ = detect_aar_geometry(im, geom)
    return state


def find_aar_proceed_y(im, geom, default_y=546):
    _, btn_cy = detect_aar_geometry(im, geom)
    return btn_cy if btn_cy is not None else default_y


def has_red_alert_modal(im, geom):
    xs = list(range(360, 1000, 60))
    # Red Alert modal (293,179,780,410): inner crimson banner at x=315..1051, y=225..293
    # Top edge y=225 is _sg_crim (255, 45..80, 45..80), interior y=255 is (56, 12, 16)
    banner_top = check_edge_hits(im, geom, xs, 225, lambda c: c[0] >= 200 and c[1] <= 110 and c[2] <= 110)
    banner_fill = check_edge_hits(im, geom, xs, 255, lambda c: 35 <= c[0] <= 85 and c[1] <= 35 and c[2] <= 35)
    notch = sample_gui_pixel(im, geom, 307, 196)
    return banner_top >= len(xs) // 2 and banner_fill >= len(xs) // 2 and notch[0] >= 200 and notch[1] <= 110


def has_game_over_modal(im, geom):
    xs = list(range(360, 1000, 60))
    # Game Over modal (303,189,760,390): inner crimson banner at x=327..1039, y=237..303
    # Top edge y=237 is (255, 70, 70), interior y=255 is (48, 12, 16), y=225 is dark slate (20,27,36)
    banner_top = check_edge_hits(im, geom, xs, 237, lambda c: c[0] >= 200 and c[1] <= 100 and c[2] <= 100)
    above_slate = check_edge_hits(im, geom, xs, 225, lambda c: c[0] <= 45 and c[1] <= 55 and c[2] <= 65)
    notch = sample_gui_pixel(im, geom, 317, 206)
    return banner_top >= len(xs) // 2 and above_slate >= len(xs) // 2 and notch[0] >= 200 and notch[1] <= 90


def has_victory_modal(im, geom):
    xs = list(range(140, 1220, 80))
    # Grand Victory modal 1200x700 -> x: 83..1283, y: 34..734
    border_hits = check_edge_hits(
        im, geom, xs, 34,
        lambda c: (c[0] >= 180 and c[1] >= 80) or (c[2] >= 180 and c[1] >= 160),
    )
    # [CONTINUE ENDLESS SANDBOX] button at x: 163..643, y: 652..704
    btn_hits = check_edge_hits(im, geom, [200, 300, 403, 500, 600], 652, lambda c: c[1] >= 180 and c[0] <= 120)
    return border_hits >= len(xs) // 2 and btn_hits >= 3


def has_war_ledger_modal(im, geom):
    xs = list(range(220, 1140, 80))
    # War Ledger panel (163,42,1040,684): steel top bevel at y=43 (122,144,168), gold notch at (177,58),
    # and gold PHASE X/3 badge border at x=671..769, y=80..106 (255,215,75)
    bevel_hits = check_edge_hits(im, geom, xs, 43, lambda c: 95 <= c[0] <= 155 and 115 <= c[1] <= 175 and 140 <= c[2] <= 200)
    phase_gold = check_edge_hits(im, geom, [680, 700, 720, 740, 760], 80, lambda c: c[0] >= 200 and c[1] >= 170 and c[2] <= 110)
    notch = sample_gui_pixel(im, geom, 177, 59)
    return bevel_hits >= len(xs) // 2 and phase_gold >= 3 and notch[0] >= 200 and notch[1] >= 160


def has_debrief_modal(im, geom):
    xs = list(range(430, 930, 50))
    # Debrief panel (_dbw=580, centered _dbx0=393; _dby0 varies ~204..232 dynamically with banter height)
    for dy0 in range(198, 240):
        bevel_hits = check_edge_hits(im, geom, xs, dy0 + 1, lambda c: 95 <= c[0] <= 155 and 115 <= c[1] <= 175 and 140 <= c[2] <= 200)
        if bevel_hits >= len(xs) // 2:
            notch = sample_gui_pixel(im, geom, 407, dy0 + 18)
            if notch[0] >= 200 and notch[1] >= 80:
                return True
    return False


def verify_logs():
    boot_log = os.path.join(APPDATA_DIR, "boot_log.txt")
    assert os.path.exists(boot_log), f"Expected boot_log.txt at {boot_log}"
    with open(boot_log, "r", encoding="utf-8", errors="ignore") as f:
        boot_txt = f.read()

    stdout_txt = ""
    if os.path.exists(RUNNER_LOG_PATH):
        with open(RUNNER_LOG_PATH, "r", encoding="utf-8", errors="ignore") as f:
            stdout_txt = f.read()

    combined = f"=== boot_log.txt ===\n{boot_txt}\n=== runner_stdout.log ===\n{stdout_txt}"
    for pat in FATAL_LOG_PATTERNS:
        m = re.search(pat, combined, flags=re.IGNORECASE)
        assert not m, f"Runtime exception pattern '{pat}' found in logs: {m.group(0)}"
    assert "[BOOT] obj_HQTerminal Create event finished successfully!" in boot_txt, (
        "boot_log.txt missing successful obj_HQTerminal boot marker"
    )
    print("[LOGS] boot_log.txt and runner_stdout.log clean (0 runtime exceptions).")


def run_live_suite():
    assert os.path.exists(GAME_WIN_LINUXPATH), (
        f"Compiled MechMakerConcept.win not found at {GAME_WIN_LINUXPATH}. Run Igor.exe build first!"
    )
    assert os.path.exists(RUNNER_EXE), f"Runner.exe not found at {RUNNER_EXE}"
    assert os.path.exists(PROTON_BIN), f"Proton binary not found at {PROTON_BIN}"

    env = build_x11_env()
    kill_lingering_runner()
    backup_appdata()

    global _UINPUT
    proc = None
    try:
        build_all_fixtures()
        sw, sh = get_screen_size(env)
        _UINPUT = UInputController(sw, sh)

        cmd = [PROTON_BIN, "run", RUNNER_EXE, "-game", GAME_WIN_WINPATH]
        print("[LAUNCH] Starting Runner.exe via Proton on DISPLAY=:0 ...")
        with open(RUNNER_LOG_PATH, "w", encoding="utf-8") as log_f:
            proc = subprocess.Popen(cmd, env=env, stdout=log_f, stderr=subprocess.STDOUT, text=True)

            win_id = find_game_window(env, timeout=45)
            time.sleep(2.5)
            geom = get_window_geometry(win_id, env)
            print(f"[WINDOW] id={win_id} geom={geom}")

            # -----------------------------------------------------------------
            # SCENARIO A: Save Load -> War-Map Rollouts & Campaign Horizon
            # -----------------------------------------------------------------
            print("\n=== SCENARIO A: Save Load, War-Map Rollouts & Campaign Horizon ===")
            im_title = capture_screenshot(win_id, "01_title_screen", env)
            # Title Screen -> >> CONTINUE / LOAD CAMPAIGN SLOT << (no legacy_vault -> _btn_y0=270, bi=1 -> y=349)
            click_gui(win_id, geom, 683, 349, "Title: CONTINUE / LOAD CAMPAIGN SLOT", env, post_delay=0.6)
            capture_screenshot(win_id, "02_title_load_modal", env)
            # Load Manual Slot 1 (Scenario A)
            click_gui(win_id, geom, 683, 327, "Load Modal: MANUAL SLOT 1 (Scenario A)", env, post_delay=1.0)
            im_warmap = capture_screenshot(win_id, "03_scen_a_warmap_pmc_rollout", env)

            # Click Cascadia Mass-Driver (faction_a rollout sector) on Earth War Map -> (210, 275)
            click_gui(win_id, geom, 210, 275, "War Map: Cascadia (Faction A MP Rollout)", env, post_delay=0.5)
            capture_screenshot(win_id, "04_scen_a_faction_rollout_dossier", env)

            # Click Dossier PHASE X/3 badge -> (1286, 153)
            click_gui(win_id, geom, 1286, 153, "Dossier: PHASE X/3 Horizon Badge", env, post_delay=0.6)
            im_horizon = capture_screenshot(win_id, "05_scen_a_campaign_horizon", env)
            assert has_war_ledger_modal(im_horizon, geom), "War Ledger modal did not open on PHASE X/3 badge click!"

            # Toggle [FACTION LEDGER] <-> [CAMPAIGN HORIZON]
            click_gui(win_id, geom, 851, 93, "War Ledger: [FACTION LEDGER] tab", env, post_delay=0.5)
            im_ledger = capture_screenshot(win_id, "06_scen_a_faction_ledger", env)
            diff_lh = box_diff_mean(im_horizon, im_ledger, geom, 180, 115, 1180, 670)
            assert diff_lh > 3.0, f"Toggling [FACTION LEDGER] did not visibly update War Ledger body (diff={diff_lh:.2f})"

            click_gui(win_id, geom, 1005, 93, "War Ledger: [CAMPAIGN HORIZON] tab", env, post_delay=0.5)
            im_horizon2 = capture_screenshot(win_id, "07_scen_a_horizon_toggled_back", env)
            diff_hl = box_diff_mean(im_ledger, im_horizon2, geom, 180, 115, 1180, 670)
            assert diff_hl > 3.0, f"Toggling back to [CAMPAIGN HORIZON] did not update body (diff={diff_hl:.2f})"

            click_gui(win_id, geom, 1136, 93, "War Ledger: [CLOSE]", env, post_delay=0.5)
            im_after_wl = capture_screenshot(win_id, "08_scen_a_closed", env)
            assert not has_war_ledger_modal(im_after_wl, geom), "War Ledger modal remained open after [CLOSE]!"
            print("  [PASS] Scenario A verified.")

            # -----------------------------------------------------------------
            # SCENARIO B: Map 24 Flagship Siege Victory Path
            # -----------------------------------------------------------------
            print("\n=== SCENARIO B: Map 24 Flagship Siege Victory Path ===")
            click_gui(win_id, geom, 1201, 30, "Top HUD: LOAD", env, post_delay=0.6)
            click_gui(win_id, geom, 683, 403, "Load Modal: MANUAL SLOT 2 (Scenario B)", env, post_delay=1.0)
            im_red = capture_screenshot(win_id, "09_scen_b_red_alert_modal", env)
            assert has_red_alert_modal(im_red, geom), "Red Alert OPERATION FORGE BREACH modal did not appear!"

            # Guard check: ESC & background click must NOT dismiss Red Alert modal
            press_key(win_id, "Escape", "ESC while Red Alert active (must block)", env, post_delay=0.4)
            click_gui(win_id, geom, 980, 30, "Background click while Red Alert active (must block)", env, post_delay=0.4)
            im_red_chk = capture_screenshot(win_id, "10_scen_b_red_alert_guarded", env)
            assert has_red_alert_modal(im_red_chk, geom), "Red Alert modal was dismissed by ESC or background click!"

            # Deploy to Map 24
            click_gui(win_id, geom, 683, 537, "Red Alert: [DEPLOY TO EXTERIOR HULL]", env, post_delay=2.0)
            im_map24 = capture_screenshot(win_id, "11_scen_b_map24_initial", env)

            # Verify Battle [MENU] via ESC + retreat lock on Map 24 (close [MENU] with 2nd ESC, then click [SIEGE: NO RETREAT])
            press_key(win_id, "Escape", "Map 24 ESC opens Battle [MENU]", env, post_delay=0.4)
            press_key(win_id, "Escape", "Map 24 2nd ESC closes Battle [MENU]", env, post_delay=0.4)
            click_gui(win_id, geom, 1157, 24, "Map 24 [SIEGE: NO RETREAT] button", env, post_delay=0.5)
            im_lock = capture_screenshot(win_id, "12_scen_b_map24_retreat_locked", env)
            assert not has_red_alert_modal(im_lock, geom), "Map 24 incorrectly retreated back to HQ!"

            # Disable 2D duels [C] and start AUTO_SIM [U]
            press_key(win_id, "c", "Toggle 2D Duels OFF [C]", env, post_delay=0.3)
            press_key(win_id, "u", "Engage AUTO_SIM [U]", env, post_delay=0.5)

            aar_state = None
            im_aar_b = None
            t_start = time.time()
            poll_idx = 0
            while time.time() - t_start < 90:
                time.sleep(1.8)
                poll_idx += 1
                im_poll = capture_screenshot(win_id, f"13_scen_b_autosim_poll_{poll_idx:02d}", env)
                aar_state = detect_aar_state(im_poll, geom)
                if aar_state is not None:
                    im_aar_b = im_poll
                    break
            assert aar_state == "VICTORY_AAR", f"Scenario B expected VICTORY_AAR, got {aar_state}"
            im_aar_b = capture_screenshot(win_id, "14_scen_b_victory_aar", env)

            # Dismiss Victory AAR -> return to HQ (supports 440px & dynamic >=460px Siege AAR)
            aar_b_y = find_aar_proceed_y(im_aar_b, geom, default_y=566)
            click_gui(win_id, geom, 683, aar_b_y, "Victory AAR: Return to HQ", env, post_delay=2.0)
            im_ret_hq = capture_screenshot(win_id, "15_scen_b_return_hq", env)
            assert has_debrief_modal(im_ret_hq, geom), "Expected debrief_modal_open on HQ return after Victory AAR!"

            # Dismiss debrief_modal_open cleanly via ESC (handles dynamic banter height reliably)
            press_key(win_id, "Escape", "Dismiss debrief_modal_open via ESC", env, post_delay=0.6)
            im_post_debrief = capture_screenshot(win_id, "16_scen_b_post_debrief_hq", env)
            assert not has_debrief_modal(im_post_debrief, geom), "debrief_modal_open failed to dismiss!"
            assert not has_red_alert_modal(im_post_debrief, geom), "Flagship still under_siege after Siege Victory!"

            # Quick-save with F5 and verify persisted state on disk
            press_key(win_id, "F5", "QuickSave F5 post-siege victory", env, post_delay=1.0)
            slot1_path = os.path.join(APPDATA_DIR, "pmc_save_slot_1.json")
            with open(slot1_path, "r", encoding="utf-8") as f:
                saved_b = json.load(f)
            assert not saved_b["game_state"]["flagship"]["under_siege"], "Saved flagship.under_siege should be False!"
            assert not saved_b["game_state"]["flagship_captured_game_over"], "flagship_captured_game_over should be False!"
            brk_turns = saved_b["faction_state"]["factions"]["faction_a"]["offensive_broken_turns"]
            assert brk_turns == 20, f"Expected faction_a offensive_broken_turns == 20, got {brk_turns}"
            print(f"  [PASS] Scenario B verified (offensive_broken_turns={brk_turns}, under_siege=False).")

            # -----------------------------------------------------------------
            # SCENARIO C: Map 24 Flagship Siege Defeat -> Game Over -> Load Recovery
            # -----------------------------------------------------------------
            print("\n=== SCENARIO C: Map 24 Flagship Siege Defeat -> Game Over Recovery ===")
            click_gui(win_id, geom, 1201, 30, "Top HUD: LOAD", env, post_delay=0.6)
            click_gui(win_id, geom, 683, 479, "Load Modal: MANUAL SLOT 3 (Scenario C)", env, post_delay=1.0)
            im_red_c = capture_screenshot(win_id, "17_scen_c_red_alert_modal", env)
            assert has_red_alert_modal(im_red_c, geom), "Scenario C Red Alert modal did not open!"

            click_gui(win_id, geom, 683, 537, "Red Alert: [DEPLOY TO EXTERIOR HULL]", env, post_delay=2.0)
            press_key(win_id, "c", "Toggle 2D Duels OFF [C]", env, post_delay=0.3)
            press_key(win_id, "u", "Engage AUTO_SIM [U]", env, post_delay=0.5)

            aar_c = None
            t_start_c = time.time()
            poll_c = 0
            while time.time() - t_start_c < 90:
                time.sleep(1.8)
                poll_c += 1
                im_poll_c = capture_screenshot(win_id, f"18_scen_c_autosim_poll_{poll_c:02d}", env)
                aar_c = detect_aar_state(im_poll_c, geom)
                if aar_c is not None:
                    break
            assert aar_c == "DEFEAT_AAR", f"Scenario C expected DEFEAT_AAR, got {aar_c}"
            im_aar_c = capture_screenshot(win_id, "19_scen_c_defeat_aar", env)

            aar_c_y = find_aar_proceed_y(im_aar_c, geom, default_y=546)
            click_gui(win_id, geom, 683, aar_c_y, "Defeat AAR: Return to HQ", env, post_delay=2.0)
            im_gameover = capture_screenshot(win_id, "20_scen_c_foundry_captured_gameover", env)
            assert has_game_over_modal(im_gameover, geom), "FOUNDRY CAPTURED // GAME OVER modal did not appear!"
            assert not has_debrief_modal(im_gameover, geom), "debrief_modal_open must be suppressed during Game Over!"

            # ESC must NOT dismiss Game Over modal
            press_key(win_id, "Escape", "ESC while Game Over active (must block)", env, post_delay=0.4)
            im_go_esc = capture_screenshot(win_id, "21_scen_c_gameover_esc_guarded", env)
            assert has_game_over_modal(im_go_esc, geom), "Game Over modal was dismissed by ESC!"

            # Recover via [LOAD CAMPAIGN SLOT] -> Slot 1
            click_gui(win_id, geom, 501, 527, "Game Over: [LOAD CAMPAIGN SLOT]", env, post_delay=0.6)
            capture_screenshot(win_id, "22_scen_c_recovery_load_modal", env)
            click_gui(win_id, geom, 683, 327, "Load Modal: MANUAL SLOT 1 (Recover)", env, post_delay=1.0)
            im_recovered = capture_screenshot(win_id, "23_scen_c_recovered_hq", env)
            assert not has_game_over_modal(im_recovered, geom), "Game Over modal remained active after loading clean slot!"
            print("  [PASS] Scenario C verified.")

            # -----------------------------------------------------------------
            # SCENARIO D: Unified Campaign Victory Save/Load Round-Trip
            # -----------------------------------------------------------------
            print("\n=== SCENARIO D: Unified Campaign Victory Save/Load Round-Trip ===")
            click_gui(win_id, geom, 1201, 30, "Top HUD: LOAD", env, post_delay=0.6)
            click_gui(win_id, geom, 683, 251, "Load Modal: AUTOSAVE (Scenario D)", env, post_delay=1.0)
            im_victory = capture_screenshot(win_id, "24_scen_d_unified_victory_modal", env)
            assert has_victory_modal(im_victory, geom), (
                "Unified Campaign Victory Modal did not render after loading pending_victory_modal=true save "
                "(likely campaign_victory_data softlock)!"
            )

            click_gui(win_id, geom, 403, 678, "Victory Modal: [CONTINUE ENDLESS SANDBOX]", env, post_delay=1.0)
            im_endless = capture_screenshot(win_id, "25_scen_d_endless_sandbox_hq", env)
            assert not has_victory_modal(im_endless, geom), "Victory modal failed to close into Endless Sandbox!"

            press_key(win_id, "F5", "QuickSave F5 in Endless Sandbox", env, post_delay=1.0)
            with open(slot1_path, "r", encoding="utf-8") as f:
                saved_d = json.load(f)
            assert saved_d["game_state"].get("campaign_endless_mode") is True, "campaign_endless_mode should be True!"
            assert saved_d["game_state"].get("pending_victory_modal") is False, "pending_victory_modal should be False!"
            assert saved_d["game_state"].get("campaign_victory_shown") is True, "campaign_victory_shown should be True!"
            print("  [PASS] Scenario D verified.")

        # Close Runner cleanly before reading logs
        kill_lingering_runner()
        verify_logs()
        print("\n[SUCCESS] ALL LIVE PROTON SCENARIOS (A, B, C, D) PASSED WITH 0 ERRORS!")

    finally:
        if _UINPUT is not None:
            _UINPUT.close()
            _UINPUT = None
        if proc is not None and proc.poll() is None:
            try:
                proc.terminate()
                proc.wait(timeout=3)
            except Exception:
                pass
        restore_appdata()


def configure_runtime_paths(game_win=None, runner_exe=None):
    global RUNNER_EXE, GAME_WIN_WINPATH, GAME_WIN_LINUXPATH
    if runner_exe:
        RUNNER_EXE = runner_exe
    if game_win:
        if game_win.startswith("/"):
            GAME_WIN_LINUXPATH = game_win
            if "/pfx/drive_c/" in game_win:
                rel = game_win.split("/pfx/drive_c/", 1)[1].replace("/", "\\")
                GAME_WIN_WINPATH = f"C:\\{rel}"
            else:
                GAME_WIN_WINPATH = "Z:" + game_win.replace("/", "\\")
        else:
            GAME_WIN_WINPATH = game_win
            if game_win[:3].lower() == "c:\\":
                rel = game_win[3:].replace("\\", "/")
                GAME_WIN_LINUXPATH = os.path.join(STEAM_COMPAT_DATA, "pfx/drive_c", rel)
            elif game_win[:2].lower() == "z:":
                GAME_WIN_LINUXPATH = game_win[2:].replace("\\", "/")


def main():
    parser = argparse.ArgumentParser(description="Live Proton QA harness for Map 24 Flagship Siege & Campaign Horizon.")
    parser.add_argument(
        "--smoke-fixtures",
        action="store_true",
        help="Validate fixture generation & backup/restore only without launching Runner.exe.",
    )
    parser.add_argument(
        "--game-win",
        default=None,
        help="Optional override path (Linux or Wine/Windows) to compiled MechMakerConcept.win.",
    )
    parser.add_argument(
        "--runner-exe",
        default=None,
        help="Optional override path to GameMaker Windows Runner.exe.",
    )
    args = parser.parse_args()
    configure_runtime_paths(game_win=args.game_win, runner_exe=args.runner_exe)
    if args.smoke_fixtures:
        backup_appdata()
        try:
            build_all_fixtures()
            for fn in ["pmc_save_slot_1.json", "pmc_save_slot_2.json", "pmc_save_slot_3.json", "pmc_autosave.json"]:
                p = os.path.join(APPDATA_DIR, fn)
                assert os.path.exists(p), f"Missing generated fixture {p}"
                with open(p, "r", encoding="utf-8") as f:
                    json.load(f)
            print("[SMOKE] Fixture generation & JSON validation passed!")
        finally:
            restore_appdata()
        return
    run_live_suite()


if __name__ == "__main__":
    main()
