#!/usr/bin/env python3
"""
Static GML UI-Overlap & Crash Linter (Machine-C Lane).
Catches:
1. Undefined method calls on obj_GameManager / _gm aliases (e.g. A-089 repair_mech).
2. Unscoped bare show_toast(...) calls inside global scripts that belong to obj_HQTerminal (e.g. A-054).
3. Debug room jumps / sandbox buttons inside player-facing HQ tabs (e.g. A-091 Room1/rm_combat).
4. Horizontal tab/filter bar width overflows in obj_HQTerminal/Draw_64.gml (e.g. A-091).

Usage:
    python tools/sim_ui_layout_audit.py
    python tools/sim_ui_layout_audit.py --strict   # Exit non-zero if any findings remain
"""

import argparse
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GM_CREATE = ROOT / "objects" / "obj_GameManager" / "Create_0.gml"
HQ_DRAW64 = ROOT / "objects" / "obj_HQTerminal" / "Draw_64.gml"


def collect_defined_gm_methods() -> set[str]:
    methods: set[str] = set()
    if not GM_CREATE.exists():
        return methods
    text = GM_CREATE.read_text(encoding="utf-8", errors="replace")
    for m in re.finditer(r"^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*function\s*\(", text, re.MULTILINE):
        methods.add(m.group(1))
    for m in re.finditer(r"^\s*function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", text, re.MULTILINE):
        methods.add(m.group(1))
    return methods


def audit_gm_method_calls(defined_methods: set[str]) -> list[str]:
    findings: list[str] = []
    # Match obj_GameManager.foo( or _gm.foo( or _gm_cf.foo( (skip comments)
    call_re = re.compile(r"\b(obj_GameManager|_gm(?:_[A-Za-z0-9]+)?)\.([A-Za-z_][A-Za-z0-9_]*)\s*\(")
    for folder in ("objects", "scripts"):
        base = ROOT / folder
        if not base.exists():
            continue
        for gml_path in sorted(base.rglob("*.gml")):
            rel = gml_path.relative_to(ROOT).as_posix()
            lines = gml_path.read_text(encoding="utf-8", errors="replace").splitlines()
            for idx, line in enumerate(lines, 1):
                stripped = line.split("//", 1)[0]
                for m in call_re.finditer(stripped):
                    receiver, method_name = m.group(1), m.group(2)
                    if method_name not in defined_methods:
                        findings.append(
                            f"[UNDEFINED_GM_METHOD] {rel}:{idx} calls {receiver}.{method_name}() "
                            f"(not defined in obj_GameManager/Create_0.gml)"
                        )
    return findings


def audit_bare_show_toast_in_scripts() -> list[str]:
    findings: list[str] = []
    scripts_dir = ROOT / "scripts"
    if not scripts_dir.exists():
        return findings
    # show_toast is an instance method on obj_HQTerminal; global scripts called by obj_GameManager
    # crash if they call bare show_toast(...) without instance_exists(obj_HQTerminal).
    bare_re = re.compile(r"(?<![.\w])show_toast\s*\(")
    for gml_path in sorted(scripts_dir.rglob("*.gml")):
        rel = gml_path.relative_to(ROOT).as_posix()
        lines = gml_path.read_text(encoding="utf-8", errors="replace").splitlines()
        for idx, line in enumerate(lines, 1):
            stripped = line.split("//", 1)[0]
            if bare_re.search(stripped) and "obj_HQTerminal" not in stripped:
                findings.append(
                    f"[UNSCOPED_SHOW_TOAST] {rel}:{idx} calls bare show_toast() inside global script"
                )
    return findings


def audit_blueprint_archive_ui() -> list[str]:
    findings: list[str] = []
    if not HQ_DRAW64.exists():
        return findings
    lines = HQ_DRAW64.read_text(encoding="utf-8", errors="replace").splitlines()

    # Locate rd_subtab == 1 (Blueprint Archive) bounds roughly up to rd_subtab == 3
    start_line = None
    end_line = None
    for idx, line in enumerate(lines, 1):
        if "else if (rd_subtab == 1)" in line or (start_line is None and "[1. PMC FLEET INVENTORY]" in line):
            start_line = idx if start_line is None else start_line
        if start_line and "else if (rd_subtab == 3)" in line:
            end_line = idx
            break
    if start_line is None:
        return findings
    if end_line is None:
        end_line = len(lines)

    block = lines[start_line - 1 : end_line]

    # 1. Flag debug room jumps inside player Blueprint Archive
    for offset, line in enumerate(block):
        lno = start_line + offset
        stripped = line.split("//", 1)[0]
        if "room_goto(Room1)" in stripped or "LIVE ANIMATION SANDBOX" in stripped:
            findings.append(
                f"[DEBUG_BUTTON_IN_PLAYER_UI] objects/obj_HQTerminal/Draw_64.gml:{lno} exposes Room1/Sandbox in Blueprint Archive"
            )
        if "room_goto(rm_combat)" in stripped and "DEPLOY TO TACTICAL COMBAT" in "\n".join(block[max(0, offset - 5) : offset + 8]):
            findings.append(
                f"[DEBUG_BUTTON_IN_PLAYER_UI] objects/obj_HQTerminal/Draw_64.gml:{lno} exposes raw rm_combat button in Blueprint Archive"
            )

    # 2. Check horizontal right-edge overflow of top filter bar in Blueprint Archive
    text_block = "\n".join(block)
    m_src = re.search(r"var\s+_src_w\s*=\s*(\d+)\s*;", text_block)
    m_ff = re.search(r"var\s+_ff_w\s*=\s*(\d+)\s*;", text_block)
    if m_src and m_ff:
        src_w = int(m_src.group(1))
        ff_w = int(m_ff.group(1))
        # _s_x is typically >= 36, 2 source tabs + 6 faction filters
        est_right = 36 + 2 * (src_w + 10) + 12 + 6 * (ff_w + 6)
        if est_right > 1260:
            findings.append(
                f"[UI_HORIZONTAL_OVERFLOW] Blueprint Archive top source/filter bar est_right={est_right}px (>1260px GUI width)"
            )

    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Static GML UI-Overlap & Crash Linter")
    parser.add_argument("--strict", action="store_true", help="Exit 1 if any findings are detected")
    args = parser.parse_args()

    defined_methods = collect_defined_gm_methods()
    print(f"Loaded {len(defined_methods)} obj_GameManager methods from {GM_CREATE.name}.")

    findings: list[str] = []
    findings.extend(audit_gm_method_calls(defined_methods))
    findings.extend(audit_bare_show_toast_in_scripts())
    findings.extend(audit_blueprint_archive_ui())

    if not findings:
        print("PASS: Zero static GML UI-overlap or undefined-method findings.")
        return 0

    print(f"FOUND {len(findings)} static issue(s):")
    for f in findings:
        print("  -", f)
    return 1 if args.strict else 0


if __name__ == "__main__":
    sys.exit(main())
