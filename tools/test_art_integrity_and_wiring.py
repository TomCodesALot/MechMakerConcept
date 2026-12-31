#!/usr/bin/env python3
"""
tools/test_art_integrity_and_wiring.py
Black-box acceptance & regression suite for:
  1. Sprite .yy metadata integrity (dimensions, bbox, origin/xorigin/yorigin)
  2. Root PNG == Frame 0 == Single-Layer PNG sync + strip sidecar parity
  3. Zero #FF00FF magenta leak pixels across all sprites + mini-vehicle transparency
  4. GML wiring & UI fixes (plt_syndicate_02, builder_lineage_destroyed_sprites,
     A-034 stratos/aegis barrel sockets, get_unit_sprite destroyed/wreckage branch,
     aspect-preserving draw_sprite_part_ext crops, [F8] A-038 Art Bug Reporter)
  5. Visual Godprint v2.0 (docs/67), 5 art rule files (.agents/rules/), and docs/73 B-012..B-018
"""

import glob
import json
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FULL_BBOX_PREFIXES = (
    "spr_space_sector_map",
    "spr_bg_",
    "spr_loc_",
    "spr_map_",
    "spr_portrait_",
)

GML_HYGIENE_FILES = [
    "objects/obj_GameManager/Create_0.gml",
    "objects/obj_DebugManager/Create_0.gml",
    "objects/obj_DebugManager/Step_0.gml",
    "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
    "objects/obj_BattleManager/Create_0.gml",
    "objects/obj_BattleManager/Step_0.gml",
    "objects/obj_BattleManager/Draw_64.gml",
    "objects/obj_HQTerminal/Step_0.gml",
    "objects/obj_HQTerminal/Draw_64.gml",
]


def rel(*parts):
    return os.path.join(ROOT, *parts)


def read_text(rel_path):
    with open(rel(rel_path), "r", encoding="utf-8") as f:
        return f.read()


def load_yy(path):
    raw = open(path, "r", encoding="utf-8").read()
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    return json.loads(cleaned)


def slice_between(src, start_marker, end_marker=None):
    pos = src.find(start_marker)
    if pos == -1:
        return None
    if end_marker is None:
        return src[pos:]
    end = src.find(end_marker, pos + len(start_marker))
    return src[pos:end] if end != -1 else src[pos:]


def extract_brace_block(src, anchor_pattern):
    m = re.search(anchor_pattern, src)
    if not m:
        return None
    start = src.find("{", m.end() - 1)
    if start == -1:
        return None
    depth = 0
    i = start
    n = len(src)
    while i < n:
        if src[i] == "{":
            depth += 1
        elif src[i] == "}":
            depth -= 1
            if depth == 0:
                return src[start:i + 1]
        i += 1
    return None


def strip_gml_comments(src):
    out = []
    for line in src.splitlines():
        in_str = False
        esc = False
        cut = len(line)
        for i, ch in enumerate(line):
            if esc:
                esc = False
                continue
            if ch == "\\" and in_str:
                esc = True
                continue
            if ch == '"':
                in_str = not in_str
            elif not in_str and ch == "/" and i + 1 < len(line) and line[i + 1] == "/":
                cut = i
                break
        out.append(line[:cut])
    return "\n".join(out)


def check_sprites_metadata_sync_and_magenta(errors):
    yy_paths = sorted(glob.glob(rel("sprites", "*", "*.yy")))
    if len(yy_paths) < 378:
        errors.append(f"Expected >= 378 sprites, found {len(yy_paths)}")

    for yy_path in yy_paths:
        sdir = os.path.dirname(yy_path)
        sname = os.path.basename(sdir)
        data = load_yy(yy_path)

        w = data.get("width")
        h = data.get("height")
        bl = data.get("bbox_left")
        bt = data.get("bbox_top")
        br = data.get("bbox_right")
        bb = data.get("bbox_bottom")
        origin = data.get("origin")
        seq = data.get("sequence", {})
        xo = seq.get("xorigin")
        yo = seq.get("yorigin")
        frames = [f["name"] for f in data.get("frames", [])]
        layers = [l["name"] for l in data.get("layers", [])]

        if not isinstance(w, int) or not isinstance(h, int) or w <= 0 or h <= 0:
            errors.append(f"{sname}.yy: invalid width/height {w}x{h}")
            continue

        # BBox validity
        if None in (bl, bt, br, bb) or bl < 0 or bt < 0 or br >= w or bb >= h or bl > br or bt > bb:
            errors.append(f"{sname}.yy: invalid bbox ({bl},{bt},{br},{bb}) for {w}x{h}")
        if sname.startswith(FULL_BBOX_PREFIXES):
            if br != w - 1 or bb != h - 1:
                errors.append(f"{sname}.yy: expected full bbox_right={w-1}, bbox_bottom={h-1}, got ({br},{bb})")

        # Origin rules
        if sname.startswith(("spr_ms_", "spr_veh_", "spr_inf_")):
            if origin != 9 or (xo, yo) != (80, 145):
                errors.append(f"{sname}.yy: expected origin=9 (80,145), got origin={origin} ({xo},{yo})")
        elif sname.startswith("spr_tok_"):
            if origin != 9 or (xo, yo) != (24, 24):
                errors.append(f"{sname}.yy: expected origin=9 (24,24), got origin={origin} ({xo},{yo})")
        elif sname in ("spr_tech_icons", "spr_space_sector_map") or sname.startswith(
            ("spr_bg_", "spr_loc_", "spr_map_", "spr_portrait_")
        ):
            if origin != 0 or (xo, yo) != (0, 0):
                errors.append(f"{sname}.yy: expected origin=0 (0,0), got origin={origin} ({xo},{yo})")

        if not frames:
            errors.append(f"{sname}.yy: no frames defined")
            continue

        root_png = os.path.join(sdir, f"{sname}.png")
        root_bytes = None
        if not os.path.exists(root_png):
            errors.append(f"{sname}: missing root PNG {sname}.png")
        else:
            im_r = Image.open(root_png).convert("RGBA")
            if im_r.size != (w, h):
                errors.append(f"{sname}: root PNG size {im_r.size} != .yy {w}x{h}")
            root_bytes = im_r.tobytes()

        magenta_px = 0
        for idx, fid in enumerate(frames):
            fpng = os.path.join(sdir, f"{fid}.png")
            if not os.path.exists(fpng):
                errors.append(f"{sname}: missing frame {idx} PNG {fid}.png")
                continue
            im_f = Image.open(fpng).convert("RGBA")
            if im_f.size != (w, h):
                errors.append(f"{sname} frame {idx}: size {im_f.size} != .yy {w}x{h}")
            f_bytes = im_f.tobytes()
            if idx == 0 and root_bytes is not None and f_bytes != root_bytes:
                errors.append(f"{sname}: root {sname}.png out of sync with frame 0 ({fid}.png)")

            if len(layers) == 1:
                lpng = os.path.join(sdir, "layers", fid, f"{layers[0]}.png")
                if not os.path.exists(lpng):
                    errors.append(f"{sname} frame {idx}: missing layer PNG {layers[0]}.png")
                else:
                    im_l = Image.open(lpng).convert("RGBA")
                    if im_l.size != (w, h) or im_l.tobytes() != f_bytes:
                        errors.append(f"{sname} frame {idx}: layer PNG out of sync with frame PNG")

            for i in range(0, len(f_bytes), 4):
                r, g, b, a = f_bytes[i], f_bytes[i + 1], f_bytes[i + 2], f_bytes[i + 3]
                if a > 0 and r >= 165 and b >= 165 and g <= 80 and (r - g) >= 100 and (b - g) >= 100:
                    magenta_px += 1

        if magenta_px > 0:
            errors.append(f"{sname}: {magenta_px} #FF00FF magenta leak pixel(s) detected")

        # Validate any *_strip<N>.png sidecar files
        for sp in glob.glob(os.path.join(sdir, "*_strip*.png")):
            m = re.search(r"_strip(\d+)\.png$", sp)
            if m:
                n_strip = int(m.group(1))
                sim = Image.open(sp)
                if n_strip != len(frames) or sim.size != (w * n_strip, h):
                    errors.append(
                        f"{sname}: sidecar {os.path.basename(sp)} size {sim.size} / count {n_strip} "
                        f"mismatches {len(frames)}x({w},{h})"
                    )

    # Box-background cleanup check on mini-vehicles
    for mv in ("spr_mini_veh_dropship", "spr_mini_veh_heavy_tank"):
        mv_png = rel("sprites", mv, f"{mv}.png")
        if not os.path.exists(mv_png):
            errors.append(f"Missing {mv_png}")
            continue
        im_mv = Image.open(mv_png).convert("RGBA")
        mw, mh = im_mv.size
        corners = [(0, 0), (mw - 1, 0), (0, mh - 1), (mw - 1, mh - 1)]
        if any(im_mv.getpixel(pt)[3] != 0 for pt in corners):
            errors.append(f"{mv}: opaque corner pixel(s) indicate residual box background")


def check_gml_wiring_and_ui(errors):
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    dbg_c = read_text("objects/obj_DebugManager/Create_0.gml")
    dbg_s = read_text("objects/obj_DebugManager/Step_0.gml")
    anim = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")
    hq_s = read_text("objects/obj_HQTerminal/Step_0.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # 1. plt_syndicate_02 portrait -> spr_portrait_jackal
    m_jack = re.search(r'id:\s*"plt_syndicate_02"[^\n]*', gm)
    if not m_jack or "portrait: spr_portrait_jackal" not in m_jack.group(0):
        errors.append("obj_GameManager/Create_0.gml: plt_syndicate_02 must use portrait: spr_portrait_jackal")

    # 2. builder_lineage_destroyed_sprites
    m_bld = re.search(r'builder_lineage_destroyed_sprites\s*=\s*\[([^\]]+)\]', dbg_c)
    expected_bld = (
        "spr_ms_pmc_aegis_visor_destroyed",
        "spr_ms_pmc_colossus_forge_destroyed",
        "spr_ms_pmc_stratos_vector_destroyed",
    )
    if not m_bld or not all(s in m_bld.group(1) for s in expected_bld):
        errors.append(
            "obj_DebugManager/Create_0.gml: builder_lineage_destroyed_sprites must map "
            "[spr_ms_pmc_aegis_visor_destroyed, spr_ms_pmc_colossus_forge_destroyed, spr_ms_pmc_stratos_vector_destroyed]"
        )

    # 3. A-034 Part 1 barrel sockets for stratos & aegis
    bsock = slice_between(anim, "function scr_get_mech_barrel_socket", "\n}")
    if not bsock:
        errors.append("scr_draw_animated_mobile_suit.gml: missing scr_get_mech_barrel_socket")
    else:
        if not re.search(
            r'string_pos\(\s*"aegis"\s*,\s*_sid\s*\)[^}]*_mx_off\s*=\s*50\s*;\s*_my_off\s*=\s*-72\s*;',
            bsock,
            re.DOTALL,
        ):
            errors.append("scr_draw_animated_mobile_suit.gml: aegis barrel socket must be _mx_off = 50; _my_off = -72;")
        if not re.search(
            r'string_pos\(\s*"stratos"\s*,\s*_sid\s*\)[^}]*_mx_off\s*=\s*36\s*;\s*_my_off\s*=\s*-90\s*;',
            bsock,
            re.DOTALL,
        ):
            errors.append("scr_draw_animated_mobile_suit.gml: stratos barrel socket must be _mx_off = 36; _my_off = -90;")

    # 4. get_unit_sprite destroyed branch handles air/ground Era-0 wreckage + unit-specific destroyed sprites
    gus = slice_between(bm_c, "get_unit_sprite = function(", "\n};")
    if not gus:
        errors.append("obj_BattleManager/Create_0.gml: missing get_unit_sprite")
    else:
        dest_blk = extract_brace_block(gus, r'if\s*\(\s*_u\.is_destroyed\s*\)')
        if not dest_blk:
            errors.append("obj_BattleManager/Create_0.gml: get_unit_sprite missing if (_u.is_destroyed) block")
        else:
            for req in ("spr_veh_wreckage_plane", "spr_veh_wreckage_tank", "sprite_exists"):
                if req not in dest_blk:
                    errors.append(f"get_unit_sprite destroyed branch missing '{req}'")
            for air_tok in ("sabre", "skyhammer", "stiletto", "dart", "gunship", "chopper", "bomber", "rotor", "drone_jet"):
                if air_tok not in dest_blk:
                    errors.append(f"get_unit_sprite destroyed branch missing air vehicle token '{air_tok}'")
            if "_destroyed" not in dest_blk and "_defeat" not in dest_blk and "resolve" not in dest_blk.lower():
                errors.append("get_unit_sprite destroyed branch must resolve unit-specific _destroyed/_defeat sprites before spr_ms_ironclad_destroyed fallback")

    # 5. Stale WASD/Drag to Pan hint replaced
    if "WASD/Drag to Pan" in bm_c or "Arrow Keys/Drag to Pan" not in bm_c:
        errors.append("obj_BattleManager/Create_0.gml: expected 'Arrow Keys/Drag to Pan' (and no stale 'WASD/Drag to Pan')")

    # 6. Aspect-preserving draw_sprite_part_ext crop in obj_HQTerminal/Draw_64.gml
    if "draw_sprite_stretched(_loc_spr" in hq_d64:
        errors.append("obj_HQTerminal/Draw_64.gml: stale draw_sprite_stretched(_loc_spr, ...) still present")
    if re.search(r'draw_sprite_ext\(\s*spr_loc_war_room\s*,[^;]*1024\.0', hq_d64):
        errors.append("obj_HQTerminal/Draw_64.gml: stale squashed draw_sprite_ext(spr_loc_war_room, ... 1024.0) still present")
    if hq_d64.count("draw_sprite_part_ext(") < 2:
        errors.append("obj_HQTerminal/Draw_64.gml: expected >= 2 aspect-preserving draw_sprite_part_ext crops (2 dossier thumbs)")
    for req in ("sprite_get_width(_loc_spr)", "sprite_get_height(_loc_spr)"):
        if req not in hq_d64:
            errors.append(f"obj_HQTerminal/Draw_64.gml: missing dynamic dimension query '{req}'")

    # 7. [F8] Art Bug Reporter (A-038) wiring
    dbg_toggle = slice_between(dbg_s, "var _toggle =", ";")
    if dbg_toggle and "vk_f8" in dbg_toggle:
        errors.append("obj_DebugManager/Step_0.gml: vk_f8 must be removed from debug panel _toggle")

    rab = slice_between(gm, "report_art_bug = function(", "\n};")
    if not rab:
        errors.append("obj_GameManager/Create_0.gml: missing report_art_bug(...) helper")
    else:
        for req in ("art_bug_reports.json", "try", "catch", "!= -1", "json_parse", "json_stringify"):
            if req not in rab:
                errors.append(f"obj_GameManager.report_art_bug: missing '{req}'")

    t_abr = slice_between(bm_c, "trigger_art_bug_report = function(", "\n};")
    if not t_abr or "report_art_bug(" not in t_abr:
        errors.append("obj_BattleManager/Create_0.gml: missing trigger_art_bug_report() delegating to report_art_bug()")
    if "vk_f8" not in bm_s or "trigger_art_bug_report(" not in bm_s:
        errors.append("obj_BattleManager/Step_0.gml: missing vk_f8 -> trigger_art_bug_report() trigger")
    if "art_bug_toast_timer" not in bm_c or "art_bug_toast_timer" not in bm_s or "art_bug_toast_timer" not in bm_d64:
        errors.append("obj_BattleManager: missing art_bug_toast_timer init/decrement/Draw_64 toast banner")
    if "show_toast(" in bm_s or "show_toast(" in bm_d64:
        errors.append("obj_BattleManager must NOT call non-existent show_toast()")

    if "vk_f8" not in hq_s or "report_art_bug(" not in hq_s or "show_toast(" not in hq_s:
        errors.append("obj_HQTerminal/Step_0.gml: missing vk_f8 -> report_art_bug() + show_toast() trigger")
    f8_hq_blk = slice_between(hq_s, "vk_f8", "\n}")
    if not f8_hq_blk or "pmc_callsign_edit_active" not in hq_s[:hq_s.find("vk_f8") + 400]:
        # Verify vk_f8 appears after or guarded by !pmc_callsign_edit_active
        pos_f8 = hq_s.find("vk_f8")
        pre_f8 = hq_s[max(0, pos_f8 - 350):pos_f8 + 120]
        if "pmc_callsign_edit_active" not in pre_f8:
            errors.append("obj_HQTerminal/Step_0.gml: vk_f8 trigger must be guarded against pmc_callsign_edit_active")

    if "F8: REPORT ART BUG" not in bm_d64 or "trigger_art_bug_report(" not in bm_d64:
        errors.append("obj_BattleManager/Draw_64.gml: missing [F8: REPORT ART BUG] modal button calling trigger_art_bug_report()")
    if bm_d64.count("F8: REPORT ART BUG") < 2:
        errors.append("obj_BattleManager/Draw_64.gml: expected [F8: REPORT ART BUG] button in BOTH Settings and Help modals")
    if "F8: REPORT ART BUG" not in hq_d64 or "report_art_bug(" not in hq_d64:
        errors.append("obj_HQTerminal/Draw_64.gml: missing [F8: REPORT ART BUG] modal button calling report_art_bug()")

    # 9. A-096 PMC _evade strips, spr_portrait_hephaestus_os, and Guard/Evade overlay parity
    if not gus or any(s not in gus for s in ("spr_ms_pmc_aegis_visor", "spr_ms_pmc_colossus_forge", "spr_ms_pmc_stratos_vector", "_evade")):
        errors.append("obj_BattleManager/Create_0.gml: get_unit_sprite must resolve PMC _evade lineages alongside _guard")
    for ge_tok in ("\"guard\"", "\"evade\"", "spr_ms_pmc_aegis_visor", "spr_ms_pmc_colossus_forge", "spr_ms_pmc_stratos_vector"):
        if ge_tok not in anim:
            errors.append(f"scr_draw_animated_mobile_suit.gml: missing A-096 guard/evade token '{ge_tok}'")
    vn_src = read_text("scripts/scr_vn_engine/scr_vn_engine.gml")
    if vn_src.count("spr_portrait_hephaestus_os") < 2:
        errors.append("scr_vn_engine.gml: expected >= 2 spr_portrait_hephaestus_os speaker portrait wirings")
    if "spr_portrait_hephaestus_os" not in hq_d64:
        errors.append("obj_HQTerminal/Draw_64.gml: missing spr_portrait_hephaestus_os intro speaker portrait wiring")

    # 8. Pure ASCII & GML safety across touched GML files
    for rel_p in GML_HYGIENE_FILES:
        txt = read_text(rel_p)
        for lno, ln in enumerate(txt.splitlines(), 1):
            bad = [f"U+{ord(c):04X}" for c in ln if ord(c) > 127]
            if bad:
                errors.append(f"{rel_p}:{lno}: non-ASCII glyph(s) {bad}")
                break
        code = strip_gml_comments(txt)
        if re.search(r"\bc_cyan\b", code):
            errors.append(f"{rel_p}: forbidden c_cyan identifier")
        if re.search(r"\bobj_[A-Za-z0-9_]+\[\$", code):
            errors.append(f"{rel_p}: forbidden obj_<Asset>[$ struct accessor")


def check_docs_and_rules(errors):
    doc67 = read_text("docs/67_master_visual_godprint_mechs_and_characters.md")
    for kw in ("2.0", "1979", "Yasuhiko", "Mikimoto", "Okawara", "Nakamura", "Kobayashi", "#1C181A", "Gate 5"):
        if kw.lower() not in doc67.lower():
            errors.append(f"docs/67_master_visual_godprint_mechs_and_characters.md: missing v2.0 keyword '{kw}'")

    rule_files = [
        ".agents/rules/concept-artist.md",
        ".agents/rules/character-designer.md",
        ".agents/rules/art-generator.md",
        ".agents/rules/technical-animator.md",
        ".agents/rules/art-asset-analyst.md",
    ]
    for rf in rule_files:
        if not os.path.exists(rel(rf)):
            errors.append(f"Missing rule file: {rf}")
            continue
        rtxt = read_text(rf)
        rtxt_l = rtxt.lower()
        if "1979" not in rtxt_l and "srworiggen2" not in rtxt_l and "srw og2" not in rtxt_l:
            errors.append(f"{rf}: missing 1979-1985 Cel-Anime / SRW OG2 Visual Law alignment")
        if "gate 5" not in rtxt.lower() and "v-fin" not in rtxt.lower() and "zaku" not in rtxt.lower():
            errors.append(f"{rf}: missing Gate 5 IP Originality enforcement")

    doc73 = read_text("docs/73_autonomous_polish_backlog.md")
    for tid in ("B-012", "B-013", "B-014", "B-015", "B-016", "B-017", "B-018"):
        if tid not in doc73:
            errors.append(f"docs/73_autonomous_polish_backlog.md: missing ticket {tid}")

    m_a38 = re.search(r'\|\s*`A-038`\s*\|\s*P\d\s*\|\s*`([^`]+)`', doc73)
    if not m_a38 or "DONE" not in m_a38.group(1):
        errors.append("docs/73_autonomous_polish_backlog.md: A-038 must be marked DONE")

    m_a34 = re.search(r'\|\s*`A-034`\s*\|\s*P\d\s*\|\s*`([^`]+)`[^\n]*', doc73)
    if not m_a34 or "DONE" not in m_a34.group(1):
        errors.append("docs/73_autonomous_polish_backlog.md: A-034 row status must be marked DONE")
    elif re.search(r'Part 1[^;]*OPEN', m_a34.group(0)):
        errors.append("docs/73_autonomous_polish_backlog.md: A-034 Part 1 must not remain OPEN")


def main():
    errors = []
    check_sprites_metadata_sync_and_magenta(errors)
    check_gml_wiring_and_ui(errors)
    check_docs_and_rules(errors)

    if errors:
        print(f"ART INTEGRITY & WIRING SUITE FAILED ({len(errors)} issue(s)):")
        for e in errors[:60]:
            print("  [FAIL]", e)
        if len(errors) > 60:
            print(f"  ... and {len(errors) - 60} more")
        sys.exit(1)

    print("ART INTEGRITY & WIRING SUITE: 100% PASS (378+ sprites, 0 magenta, GML wiring, F8 telemetry, v2.0 Godprint & rules verified)")


if __name__ == "__main__":
    main()
