#!/usr/bin/env python3
"""
Black-box acceptance & regression test suite for tools/import_srw_sprint_assets.py.

Validates docs/art_manifests/raster_generation_manifest.md Sec 0.2 and SPEC.md M1
in isolated temporary GameMaker workspaces (never mutating the real repository),
plus read-only --check-yyp and --dry-run smoke checks against the project root.

Run:
    /usr/bin/python3 tools/test_sprint_importer_pipeline.py
"""

from __future__ import annotations

import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import uuid

from PIL import Image

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(TOOLS_DIR)
IMPORTER_PATH = os.path.join(TOOLS_DIR, "import_srw_sprint_assets.py")

if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import import_srw_sprint_assets as imp  # noqa: E402


# ---------------------------------------------------------------------------
# Synthetic Sprite & Workspace Builders
# ---------------------------------------------------------------------------

def _solid_rgba(w: int, h: int, color: tuple[int, int, int, int]) -> Image.Image:
    return Image.new("RGBA", (w, h), color)


def _draw_rect(
    im: Image.Image,
    box: tuple[int, int, int, int],
    color: tuple[int, int, int, int],
) -> None:
    px = im.load()
    x0, y0, x1, y1 = box
    for y in range(max(0, y0), min(im.height, y1)):
        for x in range(max(0, x0), min(im.width, x1)):
            px[x, y] = color


def _make_mech_cell(
    w: int = 160,
    h: int = 160,
    *,
    bg: tuple[int, int, int, int] = (255, 0, 255, 255),
    body_color: tuple[int, int, int, int] = (92, 102, 72, 255),
    offset_x: int = 0,
    offset_y: int = 0,
    with_pocket: bool = False,
) -> Image.Image:
    """Create a synthetic 160x160 cel mecha silhouette on #FF00FF with optional interior pocket."""
    im = _solid_rgba(w, h, bg)
    cx = (w // 2) + offset_x
    cy = (h // 2) + offset_y
    # Outer charcoal outline + body armor + warm red/pink/violet interior details
    _draw_rect(im, (cx - 20, cy - 30, cx + 20, cy + 30), (28, 24, 26, 255))
    _draw_rect(im, (cx - 19, cy - 29, cx + 19, cy + 29), body_color)
    # Valid warm red shoulder mark, soft pink indicator, muted violet sensor
    _draw_rect(im, (cx - 14, cy - 22, cx - 4, cy - 12), (200, 42, 46, 255))
    _draw_rect(im, (cx + 4, cy - 22, cx + 14, cy - 12), (235, 145, 185, 255))
    _draw_rect(im, (cx - 8, cy - 6, cx + 8, cy + 2), (165, 115, 245, 255))
    if with_pocket:
        # Enclosed #FF00FF gap inside arm/chassis loop
        _draw_rect(im, (cx - 10, cy + 6, cx + 10, cy + 22), (28, 24, 26, 255))
        _draw_rect(im, (cx - 7, cy + 9, cx + 7, cy + 19), (255, 0, 255, 255))
    return im


def _make_strip(frames: list[Image.Image]) -> Image.Image:
    assert frames
    w, h = frames[0].size
    strip = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * w, 0))
    return strip


def _write_minimal_yyp(project_dir: str, sprite_names: list[str] | None = None) -> str:
    resources = [
        {"id": {"name": s, "path": f"sprites/{s}/{s}.yy"}}
        for s in sorted(sprite_names or [])
    ]
    yyp = {
        "$GMProject": "v1",
        "%Name": "MechMakerConcept",
        "name": "MechMakerConcept",
        "resources": resources,
        "resourceType": "GMProject",
        "resourceVersion": "2.0",
    }
    yyp_path = os.path.join(project_dir, "MechMakerConcept.yyp")
    with open(yyp_path, "w", encoding="utf-8") as f:
        f.write(json.dumps(yyp, indent=2))
    return yyp_path


def _seed_existing_sprite(
    project_dir: str,
    sprite_name: str,
    *,
    width: int,
    height: int,
    num_frames: int,
    origin_index: int = 9,
    xorigin: int = 80,
    yorigin: int = 145,
    fps: float = 8.0,
    with_strip_sidecar: bool = False,
    register: bool = True,
) -> dict[str, object]:
    """Create a complete existing GameMaker sprite directory with lockstep PNGs and .yy."""
    sdir = os.path.join(project_dir, "sprites", sprite_name)
    os.makedirs(sdir, exist_ok=True)
    fids = [str(uuid.uuid4()) for _ in range(num_frames)]
    lid = str(uuid.uuid4())
    yy = imp.build_sprite_yy(
        sprite_name,
        width=width,
        height=height,
        frame_ids=fids,
        layer_id=lid,
        origin_index=origin_index,
        xorigin=xorigin,
        yorigin=yorigin,
        fps=fps,
    )
    yy_path = os.path.join(sdir, f"{sprite_name}.yy")
    with open(yy_path, "w", encoding="utf-8") as f:
        f.write(json.dumps(yy, indent=2))

    frames = [
        _solid_rgba(width, height, (30 + i * 20, 60, 90, 255))
        for i in range(num_frames)
    ]
    for idx, (fid, fr) in enumerate(zip(fids, frames)):
        if idx == 0:
            fr.save(os.path.join(sdir, f"{sprite_name}.png"))
        fr.save(os.path.join(sdir, f"{fid}.png"))
        ldir = os.path.join(sdir, "layers", fid)
        os.makedirs(ldir, exist_ok=True)
        fr.save(os.path.join(ldir, f"{lid}.png"))

    if with_strip_sidecar:
        _make_strip(frames).save(os.path.join(sdir, f"{sprite_name}_strip{num_frames}.png"))

    if register:
        yyp_path = os.path.join(project_dir, "MechMakerConcept.yyp")
        if not os.path.exists(yyp_path):
            _write_minimal_yyp(project_dir, [sprite_name])
        else:
            imp.register_in_yyp(project_dir, [sprite_name])

    return {
        "dir": sdir,
        "yy_path": yy_path,
        "frame_ids": fids,
        "layer_id": lid,
    }


def _read_bytes(path: str) -> bytes:
    with open(path, "rb") as f:
        return f.read()


def _snapshot_tree(root: str) -> dict[str, bytes]:
    snap: dict[str, bytes] = {}
    for base, _, files in os.walk(root):
        for fn in sorted(files):
            full = os.path.join(base, fn)
            rel = os.path.relpath(full, root)
            snap[rel] = _read_bytes(full)
    return snap


# ---------------------------------------------------------------------------
# Test Cases
# ---------------------------------------------------------------------------

class TestSprintImporterPipeline(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory(prefix="iv_importer_test_")
        self.tmp_dir = self._tmp.name
        self.proj_dir = os.path.join(self.tmp_dir, "repo")
        os.makedirs(os.path.join(self.proj_dir, "sprites"), exist_ok=True)
        _write_minimal_yyp(self.proj_dir, [])

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _run_cli(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, IMPORTER_PATH, *args],
            capture_output=True,
            text=True,
            check=False,
        )

    # 1 & 2. Chroma-keying, JPEG fringe, 1px despill, pocket cleanup, artwork preservation & zero-magenta gate
    def test_chroma_key_bfs_despill_pockets_and_artwork_preservation(self) -> None:
        src = _make_mech_cell(160, 160, with_pocket=True)
        px = src.load()
        # Inject JPEG-like noisy magenta border & corner pixels within tolerance=32
        for x in range(0, 160, 3):
            px[x, 0] = (242, 14, 238, 255)
            px[x, 159] = (228, 22, 224, 255)
        px[60, 50] = (248, 8, 245, 255)  # noisy magenta outside silhouette
        # Inject 1px soft magenta fringe right on the outer edge of the armor
        px[59, 60] = (175, 75, 170, 255)  # soft fringe -> cleared
        px[60, 62] = (132, 92, 130, 255)  # contaminated outline -> despilled, stays opaque

        cleaned = imp.chroma_key_magenta(src, tolerance=32, clean_pockets=True, despill=True)
        self.assertEqual(imp.count_magenta_pixels(cleaned), 0)

        cpx = cleaned.load()
        # Outer corners and noisy border cleared
        self.assertEqual(cpx[0, 0][3], 0)
        self.assertEqual(cpx[159, 159][3], 0)
        self.assertEqual(cpx[60, 50][3], 0)
        # Soft magenta 1px fringe cleared; contaminated dark outline neutralized (r,b <= g+12) and opaque
        self.assertEqual(cpx[59, 60][3], 0)
        r_d, g_d, b_d, a_d = cpx[60, 62]
        self.assertEqual(a_d, 255)
        self.assertLessEqual(r_d - g_d, 12)
        self.assertLessEqual(b_d - g_d, 12)
        # Enclosed #FF00FF pocket inside lower loop cleared
        self.assertEqual(cpx[80, 94][3], 0)
        # Valid interior warm red, soft pink, and muted violet preserved untouched
        self.assertEqual(cpx[71, 63], (200, 42, 46, 255))
        self.assertEqual(cpx[89, 63], (235, 145, 185, 255))
        self.assertEqual(cpx[80, 78], (165, 115, 245, 255))

        # Post-keying count_magenta_pixels == 0 enforcement
        with self.assertRaises(ValueError):
            imp.chroma_key_magenta(
                _make_mech_cell(160, 160, with_pocket=True),
                tolerance=0,
                clean_pockets=False,
                assert_zero_magenta=True,
            )

        # --no-chroma-key must fail loudly if strict magenta is present
        bad_path = os.path.join(self.tmp_dir, "magenta_present.png")
        _make_mech_cell(160, 160).save(bad_path)
        with self.assertRaises(ValueError):
            imp.import_sprite_asset(
                "spr_cutin_bad",
                bad_path,
                project_root=self.proj_dir,
                size=(160, 160),
                chroma_key=False,
            )

    # 3. Horizontal strip slicing & ground_anchor vs exact fit modes
    def test_horizontal_strip_slicing_and_fit_modes(self) -> None:
        strip_4x160 = _make_strip([_make_mech_cell(160, 160, offset_x=i) for i in range(4)])
        slices_160 = imp.slice_horizontal_strip(strip_4x160, frame_size=(160, 160))
        self.assertEqual(len(slices_160), 4)
        self.assertTrue(all(fr.size == (160, 160) for fr in slices_160))

        strip_4x200 = _make_strip([_solid_rgba(200, 200, (50 + i * 10, 80, 110, 255)) for i in range(4)])
        slices_200 = imp.slice_horizontal_strip(strip_4x200, frame_size=(200, 200))
        self.assertEqual(len(slices_200), 4)
        self.assertTrue(all(fr.size == (200, 200) for fr in slices_200))

        cutin = _solid_rgba(384, 128, (20, 40, 80, 255))
        slices_cutin = imp.slice_horizontal_strip(cutin, frame_size=(384, 128))
        self.assertEqual(len(slices_cutin), 1)
        self.assertEqual(slices_cutin[0].size, (384, 128))

        # ground_anchor vs exact fit modes
        offcenter = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
        _draw_rect(offcenter, (10, 10, 50, 70), (180, 190, 200, 255))  # 40x60 off-center subject

        exact_im = imp.fit_frame_to_canvas(offcenter, (160, 160), fit_mode="exact")
        self.assertEqual(exact_im.getbbox(), (10, 10, 50, 70))

        anchored_im = imp.fit_frame_to_canvas(
            offcenter, (160, 160), fit_mode="ground_anchor", origin=(80, 145)
        )
        bb = anchored_im.getbbox()
        self.assertIsNotNone(bb)
        assert bb is not None
        self.assertEqual(bb[3], 145)  # bottom anchored at yorigin=145
        center_x = (bb[0] + bb[2]) / 2.0
        self.assertAlmostEqual(center_x, 80.0, delta=2.0)

        # exact resize from 320x320 -> 160x160
        large = _solid_rgba(320, 320, (40, 80, 120, 255))
        exact_resized = imp.fit_frame_to_canvas(large, (160, 160), fit_mode="exact")
        self.assertEqual(exact_resized.size, (160, 160))

    # 4. Existing sprite UUID preservation & lockstep byte-identical PNG sync
    def test_uuid_preservation_and_lockstep_png_sync(self) -> None:
        meta = _seed_existing_sprite(
            self.proj_dir,
            "spr_inf_terran_squad_fire",
            width=160,
            height=160,
            num_frames=4,
            origin_index=9,
            xorigin=80,
            yorigin=145,
            fps=6.0,
            with_strip_sidecar=False,
        )
        before_yy = _read_bytes(str(meta["yy_path"]))

        strip_path = os.path.join(self.tmp_dir, "terran_fire_strip4.png")
        frames = [
            _make_mech_cell(160, 160, body_color=(80 + i * 25, 110, 70, 255), offset_x=i * 2)
            for i in range(4)
        ]
        _make_strip(frames).save(strip_path)

        res = imp.import_sprite_asset(
            "spr_inf_terran_squad_fire",
            strip_path,
            project_root=self.proj_dir,
        )
        self.assertFalse(res.wrote_yy)
        self.assertFalse(res.wrote_strip)
        self.assertEqual(_read_bytes(str(meta["yy_path"])), before_yy)

        sdir = str(meta["dir"])
        fids = list(meta["frame_ids"])  # type: ignore[arg-type]
        lid = str(meta["layer_id"])
        root_bytes = _read_bytes(os.path.join(sdir, "spr_inf_terran_squad_fire.png"))
        self.assertEqual(root_bytes, _read_bytes(os.path.join(sdir, f"{fids[0]}.png")))
        frame_blobs = []
        for fid in fids:
            fb = _read_bytes(os.path.join(sdir, f"{fid}.png"))
            lb = _read_bytes(os.path.join(sdir, "layers", fid, f"{lid}.png"))
            self.assertEqual(fb, lb)
            frame_blobs.append(fb)
        self.assertEqual(len(set(frame_blobs)), 4)

    # 5. Conditional _strip<N>.png sidecar rules
    def test_conditional_strip_sidecar_rules(self) -> None:
        # Single-frame non-portrait -> no _strip1.png unless --write-strip
        cutin_path = os.path.join(self.tmp_dir, "cutin.png")
        _make_mech_cell(384, 128).save(cutin_path)
        res_cutin = imp.import_sprite_asset(
            "spr_cutin_cole", cutin_path, project_root=self.proj_dir
        )
        self.assertFalse(res_cutin.wrote_strip)
        self.assertEqual(
            glob.glob(os.path.join(self.proj_dir, "sprites", "spr_cutin_cole", "*_strip*.png")),
            [],
        )

        # Multi-frame non-portrait without existing _strip* -> no _strip4.png by default
        veh_path = os.path.join(self.tmp_dir, "veh_4f.png")
        _make_strip([_make_mech_cell(160, 160, offset_x=i) for i in range(4)]).save(veh_path)
        res_veh = imp.import_sprite_asset(
            "spr_veh_wreckage_plane", veh_path, project_root=self.proj_dir
        )
        self.assertFalse(res_veh.wrote_strip)
        self.assertEqual(
            glob.glob(os.path.join(self.proj_dir, "sprites", "spr_veh_wreckage_plane", "*_strip*.png")),
            [],
        )

        # With write_strip=True -> _strip4.png is written with 640x160 size
        res_veh_strip = imp.import_sprite_asset(
            "spr_veh_wreckage_plane", veh_path, project_root=self.proj_dir, write_strip=True
        )
        self.assertTrue(res_veh_strip.wrote_strip)
        sp = os.path.join(self.proj_dir, "sprites", "spr_veh_wreckage_plane", "spr_veh_wreckage_plane_strip4.png")
        self.assertTrue(os.path.exists(sp))
        with Image.open(sp) as im:
            self.assertEqual(im.size, (640, 160))

        # Multi-frame portrait without prior _strip* -> _strip4.png IS created
        p4_path = os.path.join(self.tmp_dir, "portrait_4f.png")
        _make_strip([_solid_rgba(200, 200, (40 + i * 20, 60, 80, 255)) for i in range(4)]).save(p4_path)
        res_p4 = imp.import_sprite_asset(
            "spr_portrait_selene_astran", p4_path, project_root=self.proj_dir
        )
        self.assertTrue(res_p4.wrote_strip)
        psp = os.path.join(self.proj_dir, "sprites", "spr_portrait_selene_astran", "spr_portrait_selene_astran_strip4.png")
        self.assertTrue(os.path.exists(psp))
        with Image.open(psp) as im:
            self.assertEqual(im.size, (800, 200))

        # Non-portrait sprite WITH an existing _strip4.png keeps it synced even without --write-strip
        _seed_existing_sprite(
            self.proj_dir,
            "spr_tok_ironclad",
            width=48,
            height=48,
            num_frames=1,
            origin_index=9,
            xorigin=24,
            yorigin=24,
            fps=1.0,
            with_strip_sidecar=True,
        )
        tok_path = os.path.join(self.tmp_dir, "tok_ironclad.png")
        _make_mech_cell(48, 48).save(tok_path)
        res_tok = imp.import_sprite_asset("spr_tok_ironclad", tok_path, project_root=self.proj_dir)
        self.assertTrue(res_tok.wrote_strip)
        self.assertTrue(
            os.path.exists(os.path.join(self.proj_dir, "sprites", "spr_tok_ironclad", "spr_tok_ironclad_strip1.png"))
        )

    # 6. Hard-refusal safety guards & non-spr_ms_* frame expansion
    def test_hard_refusal_guards_and_portrait_frame_expansion(self) -> None:
        # 6a. spr_fx_explosion hard refusal (write & dry-run, API, register_in_yyp & CLI)
        _seed_existing_sprite(
            self.proj_dir,
            "spr_fx_explosion",
            width=160,
            height=160,
            num_frames=1,
            origin_index=9,
            xorigin=80,
            yorigin=80,
            fps=12.0,
            register=False,
        )
        with self.assertRaises(RuntimeError):
            imp.register_in_yyp(self.proj_dir, ["spr_fx_explosion"])
        in_160 = os.path.join(self.tmp_dir, "in_160.png")
        _make_mech_cell(160, 160).save(in_160)

        for dry in (False, True):
            with self.assertRaises(RuntimeError):
                imp.import_sprite_asset(
                    "spr_fx_explosion", in_160, project_root=self.proj_dir, dry_run=dry
                )
            proc = self._run_cli(
                "--project-root", self.proj_dir,
                "--sprite", "spr_fx_explosion",
                "--input", in_160,
                *(["--dry-run"] if dry else []),
            )
            self.assertNotEqual(proc.returncode, 0)

        # 6b. Existing spr_ms_*/*.yy hard refusal on frame count or dimension mismatch (even with --expand-frames)
        ms_meta = _seed_existing_sprite(
            self.proj_dir,
            "spr_ms_centurion_destroyed",
            width=160,
            height=160,
            num_frames=1,
            origin_index=9,
            xorigin=80,
            yorigin=145,
            fps=8.0,
        )
        ms_yy_before = _read_bytes(str(ms_meta["yy_path"]))
        in_4f = os.path.join(self.tmp_dir, "ms_4f.png")
        _make_strip([_make_mech_cell(160, 160, offset_x=i) for i in range(4)]).save(in_4f)

        proc_ms_expand = self._run_cli(
            "--project-root", self.proj_dir,
            "--sprite", "spr_ms_centurion_destroyed",
            "--input", in_4f,
            "--expand-frames",
        )
        self.assertNotEqual(proc_ms_expand.returncode, 0)
        self.assertEqual(_read_bytes(str(ms_meta["yy_path"])), ms_yy_before)

        proc_ms_dim = self._run_cli(
            "--project-root", self.proj_dir,
            "--sprite", "spr_ms_centurion_destroyed",
            "--input", in_160,
            "--size", "200x200",
        )
        self.assertNotEqual(proc_ms_dim.returncode, 0)
        self.assertEqual(_read_bytes(str(ms_meta["yy_path"])), ms_yy_before)

        # Matching frame count & dimension on existing spr_ms_* succeeds without rewriting .yy
        res_ms_ok = imp.import_sprite_asset(
            "spr_ms_centurion_destroyed",
            in_160,
            project_root=self.proj_dir,
        )
        self.assertFalse(res_ms_ok.wrote_yy)
        self.assertEqual(_read_bytes(str(ms_meta["yy_path"])), ms_yy_before)

        # 6c. Non-spr_ms_* 1f -> 4f portrait expansion: requires --expand-frames, preserves Frame 0/layer UUIDs & 8.0 FPS, replaces _strip1.png -> _strip4.png
        p_meta = _seed_existing_sprite(
            self.proj_dir,
            "spr_portrait_briggs",
            width=200,
            height=200,
            num_frames=1,
            origin_index=0,
            xorigin=0,
            yorigin=0,
            fps=8.0,
            with_strip_sidecar=True,
        )
        p_f0 = list(p_meta["frame_ids"])[0]  # type: ignore[index]
        p_lid = str(p_meta["layer_id"])
        p4_path = os.path.join(self.tmp_dir, "briggs_4f.png")
        _make_strip([_solid_rgba(200, 200, (50 + i * 30, 70, 90, 255)) for i in range(4)]).save(p4_path)

        # Must refuse without --expand-frames
        with self.assertRaises(RuntimeError):
            imp.import_sprite_asset("spr_portrait_briggs", p4_path, project_root=self.proj_dir)

        res_exp = imp.import_sprite_asset(
            "spr_portrait_briggs",
            p4_path,
            project_root=self.proj_dir,
            expand_frames=True,
        )
        self.assertTrue(res_exp.wrote_yy)
        self.assertTrue(res_exp.wrote_strip)
        self.assertEqual(res_exp.frames_count, 4)

        with open(p_meta["yy_path"], "r", encoding="utf-8") as f:
            updated_yy = json.loads(f.read())  # strict valid JSON
        imp.validate_yy_schema(updated_yy, "spr_portrait_briggs")
        self.assertEqual(updated_yy["frames"][0]["name"], p_f0)
        self.assertEqual(updated_yy["layers"][0]["name"], p_lid)
        self.assertEqual(len(updated_yy["frames"]), 4)
        self.assertEqual(updated_yy["sequence"]["length"], 4.0)
        self.assertEqual(updated_yy["sequence"]["playbackSpeed"], 8.0)

        pdir = str(p_meta["dir"])
        self.assertFalse(os.path.exists(os.path.join(pdir, "spr_portrait_briggs_strip1.png")))
        self.assertTrue(os.path.exists(os.path.join(pdir, "spr_portrait_briggs_strip4.png")))
        with Image.open(os.path.join(pdir, "spr_portrait_briggs_strip4.png")) as strip_im:
            self.assertEqual(strip_im.size, (800, 200))

    # 7. Brand-new sprite .yy schema, idempotent .yyp registration & --check-yyp failure detection
    def test_new_sprite_yy_schema_yyp_registration_and_check_yyp(self) -> None:
        alloy_path = os.path.join(self.tmp_dir, "alloy_accents_10f.png")
        _make_strip([_make_mech_cell(160, 160, offset_x=i % 3) for i in range(10)]).save(alloy_path)

        res = imp.import_sprite_asset(
            "spr_alloy_accents",
            alloy_path,
            project_root=self.proj_dir,
            fps=0.0,
        )
        self.assertTrue(res.wrote_yy)
        self.assertTrue(res.registered_in_yyp)
        self.assertEqual(res.frames_count, 10)

        yy_path = os.path.join(self.proj_dir, "sprites", "spr_alloy_accents", "spr_alloy_accents.yy")
        with open(yy_path, "r", encoding="utf-8") as f:
            yy = json.loads(f.read())  # strict valid JSON

        self.assertEqual(yy["$GMSprite"], "v2")
        self.assertEqual(yy["layers"][0]["$GMImageLayer"], "")
        self.assertEqual(yy["sequence"]["$GMSequence"], "v1")
        self.assertEqual(yy["sequence"]["tracks"][0]["$GMSpriteFramesTrack"], "")
        kf_store = yy["sequence"]["tracks"][0]["keyframes"]
        self.assertEqual(kf_store["$KeyframeStore<SpriteFrameKeyframe>"], "")
        self.assertEqual(kf_store["Keyframes"][0]["$Keyframe<SpriteFrameKeyframe>"], "")
        self.assertEqual(kf_store["Keyframes"][0]["Channels"]["0"]["$SpriteFrameKeyframe"], "")
        self.assertIn("swfPrecision", yy)
        self.assertEqual((yy["origin"], yy["sequence"]["xorigin"], yy["sequence"]["yorigin"]), (9, 80, 145))

        # Strict JSON .yyp check & idempotent re-registration
        with open(os.path.join(self.proj_dir, "MechMakerConcept.yyp"), "r", encoding="utf-8") as f:
            yyp_data = json.loads(f.read())
        self.assertEqual(
            [r["id"]["name"] for r in yyp_data["resources"]].count("spr_alloy_accents"), 1
        )
        self.assertEqual(imp.register_in_yyp(self.proj_dir, ["spr_alloy_accents"]), [])

        proc_ok = self._run_cli("--check-yyp", "--project-root", self.proj_dir)
        self.assertEqual(proc_ok.returncode, 0, proc_ok.stderr)

        # Unregistered sprite on disk -> --check-yyp must fail
        _seed_existing_sprite(
            self.proj_dir,
            "spr_unregistered_test",
            width=48,
            height=48,
            num_frames=1,
            register=False,
        )
        proc_missing = self._run_cli("--check-yyp", "--project-root", self.proj_dir)
        self.assertNotEqual(proc_missing.returncode, 0)
        self.assertIn("spr_unregistered_test", proc_missing.stderr)

        # Dangling .yyp entry -> --check-yyp must fail
        imp.register_in_yyp(self.proj_dir, ["spr_unregistered_test"])
        shutil.rmtree(os.path.join(self.proj_dir, "sprites", "spr_unregistered_test"))
        proc_dangling = self._run_cli("--check-yyp", "--project-root", self.proj_dir)
        self.assertNotEqual(proc_dangling.returncode, 0)
        self.assertIn("spr_unregistered_test", proc_dangling.stderr)

        # Trailing comma in .yyp -> --check-yyp must fail strict_json
        yyp_path = os.path.join(self.proj_dir, "MechMakerConcept.yyp")
        yyp_data["resources"] = [{"id": {"name": "spr_alloy_accents", "path": "sprites/spr_alloy_accents/spr_alloy_accents.yy"}}]
        with open(yyp_path, "w", encoding="utf-8") as f:
            f.write(json.dumps(yyp_data, indent=2).replace("\n  ]", ",\n  ]"))
        proc_trailing = self._run_cli("--check-yyp", "--project-root", self.proj_dir)
        self.assertNotEqual(proc_trailing.returncode, 0)
        self.assertIn("strict valid JSON", proc_trailing.stderr)

    # 8. CLI --dry-run, --batch manifest, and read-only real-repo smoke check
    def test_cli_dry_run_and_batch_manifest(self) -> None:
        _seed_existing_sprite(
            self.proj_dir,
            "spr_tok_test",
            width=48,
            height=48,
            num_frames=1,
            origin_index=9,
            xorigin=24,
            yorigin=24,
            fps=1.0,
            with_strip_sidecar=True,
        )
        snap_before = _snapshot_tree(self.proj_dir)

        cutin_in = os.path.join(self.tmp_dir, "dry_cutin.png")
        _make_mech_cell(384, 128).save(cutin_in)
        tok_in = os.path.join(self.tmp_dir, "batch_tok.png")
        _make_mech_cell(48, 48).save(tok_in)

        # --dry-run must write zero files and modify nothing
        proc_dry = self._run_cli(
            "--project-root", self.proj_dir,
            "--sprite", "spr_cutin_dry_only",
            "--input", cutin_in,
            "--dry-run",
        )
        self.assertEqual(proc_dry.returncode, 0, proc_dry.stderr)
        self.assertIn("[DRY-RUN]", proc_dry.stdout)
        self.assertEqual(_snapshot_tree(self.proj_dir), snap_before)

        # --batch manifest imports multiple sprites cleanly
        manifest_path = os.path.join(self.tmp_dir, "batch_manifest.json")
        with open(manifest_path, "w", encoding="utf-8") as f:
            json.dump(
                {
                    "assets": [
                        {
                            "sprite": "spr_cutin_batch_ace",
                            "input": cutin_in,
                            "fps": 0.0,
                        },
                        {
                            "sprite": "spr_tok_test",
                            "input": tok_in,
                        },
                    ]
                },
                f,
                indent=2,
            )

        proc_batch_dry = self._run_cli(
            "--project-root", self.proj_dir,
            "--batch", manifest_path,
            "--dry-run",
        )
        self.assertEqual(proc_batch_dry.returncode, 0, proc_batch_dry.stderr)
        self.assertEqual(_snapshot_tree(self.proj_dir), snap_before)

        proc_batch = self._run_cli(
            "--project-root", self.proj_dir,
            "--batch", manifest_path,
        )
        self.assertEqual(proc_batch.returncode, 0, proc_batch.stderr)
        self.assertEqual(self._run_cli("--check-yyp", "--project-root", self.proj_dir).returncode, 0)
        self.assertTrue(
            os.path.exists(os.path.join(self.proj_dir, "sprites", "spr_cutin_batch_ace", "spr_cutin_batch_ace.yy"))
        )
        self.assertTrue(
            os.path.exists(os.path.join(self.proj_dir, "sprites", "spr_tok_test", "spr_tok_test_strip1.png"))
        )

    def test_real_repo_readonly_smoke_check(self) -> None:
        # 1. Read-only --check-yyp against real project root
        proc_yyp = self._run_cli("--check-yyp", "--project-root", PROJECT_ROOT)
        self.assertEqual(proc_yyp.returncode, 0, proc_yyp.stdout + "\n" + proc_yyp.stderr)

        # 2. Read-only --dry-run on a brand-new sprite name against real project root
        smoke_cutin = os.path.join(self.tmp_dir, "smoke_cutin.png")
        _make_mech_cell(384, 128).save(smoke_cutin)
        smoke_name = "spr_cutin_smoke_readonly_test"
        proc_new_dry = self._run_cli(
            "--project-root", PROJECT_ROOT,
            "--sprite", smoke_name,
            "--input", smoke_cutin,
            "--dry-run",
        )
        self.assertEqual(proc_new_dry.returncode, 0, proc_new_dry.stderr)
        self.assertIn("[DRY-RUN]", proc_new_dry.stdout)
        self.assertFalse(os.path.exists(os.path.join(PROJECT_ROOT, "sprites", smoke_name)))

        # 3. Read-only --dry-run against an existing real sprite (spr_portrait_node0 4f 200x200)
        node0_yy = os.path.join(PROJECT_ROOT, "sprites", "spr_portrait_node0", "spr_portrait_node0.yy")
        node0_before = _read_bytes(node0_yy)
        smoke_p4 = os.path.join(self.tmp_dir, "smoke_node0_4f.png")
        _make_strip([_solid_rgba(200, 200, (30 + i * 20, 40, 60, 255)) for i in range(4)]).save(smoke_p4)
        proc_existing_dry = self._run_cli(
            "--project-root", PROJECT_ROOT,
            "--sprite", "spr_portrait_node0",
            "--input", smoke_p4,
            "--dry-run",
        )
        self.assertEqual(proc_existing_dry.returncode, 0, proc_existing_dry.stderr)
        self.assertEqual(_read_bytes(node0_yy), node0_before)

        # 4. Read-only --dry-run hard-refusal on real frozen spr_fx_explosion
        smoke_160 = os.path.join(self.tmp_dir, "smoke_160.png")
        _make_mech_cell(160, 160).save(smoke_160)
        proc_frozen = self._run_cli(
            "--project-root", PROJECT_ROOT,
            "--sprite", "spr_fx_explosion",
            "--input", smoke_160,
            "--dry-run",
        )
        self.assertNotEqual(proc_frozen.returncode, 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
