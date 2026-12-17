#!/usr/bin/env python3
"""
Batch 3 Importer for PMC Foundry Lineage Combat Animations:
Imports approved 4-frame horizontal #FF00FF magenta strips into 160x160 GameMaker v2 sprites
anchored at (80, 145), registers them in MechMakerConcept.yyp, and passes tools/audit_sprites.py.
"""
import json
import os
import re
import uuid
from collections import deque
from PIL import Image

PROJECT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BRAIN_DIR = "/home/tom/.gemini/antigravity/brain/e8ad7f5f-e9da-49e2-b06a-c225ea63e0a7"
YYP_PATH = os.path.join(PROJECT_DIR, "MechMakerConcept.yyp")

ASSETS = [
    ("spr_ms_pmc_aegis_visor_boost", "pmc_aegis_visor_boost_strip4_1795068017686.jpg", 12.0, False),
    ("spr_ms_pmc_aegis_visor_hit_kinetic", "pmc_aegis_visor_hit_strip4_1795068024477.jpg", 10.0, False),
    ("spr_ms_pmc_aegis_visor_destroyed", "pmc_aegis_visor_destroyed_strip4_1795068030096.jpg", 8.0, False),
    ("spr_ms_pmc_colossus_forge_boost", "pmc_colossus_forge_boost_strip4_1795068017780.jpg", 12.0, False),
    ("spr_ms_pmc_colossus_forge_hit_kinetic", "pmc_colossus_forge_hit_strip4_1795068023641.jpg", 10.0, True),
    ("spr_ms_pmc_stratos_vector_boost", "pmc_stratos_vector_boost_strip4_1795068022719.jpg", 12.0, False),
]


def remove_magenta_bg(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()

    def is_magenta(r, g, b):
        return (r > 150 and b > 140 and g < 110 and (r - g) > 70 and (b - g) > 60)

    visited = set()
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_magenta(r, g, b):
                visited.add((x, y))
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if (x, y) not in visited:
                r, g, b, _ = px[x, y]
                if is_magenta(r, g, b):
                    visited.add((x, y))
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in visited:
                r, g, b, _ = px[nx, ny]
                if is_magenta(r, g, b):
                    visited.add((nx, ny))
                    q.append((nx, ny))

    # Edge magenta despill
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a > 0 and r > 120 and b > 110 and g < 95 and (r - g) > 45 and (b - g) > 40:
                if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    px[x, y] = (0, 0, 0, 0)
    return im


def fit_to_160(im: Image.Image, target_h=126, origin_x=80, origin_y=145) -> Image.Image:
    bbox = im.getbbox()
    if not bbox:
        return Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    crop = im.crop(bbox)
    cw, ch = crop.size
    scale = min(142.0 / max(1, cw), float(target_h) / max(1, ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.NEAREST)

    canvas = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    px_x = origin_x - (nw // 2)
    px_y = max(4, origin_y - nh)
    canvas.paste(resized, (px_x, px_y), resized)

    # Fill 1px interior pinholes
    px = canvas.load()
    for _ in range(2):
        fills = []
        for y in range(1, 159):
            for x in range(1, 159):
                if px[x, y][3] == 0:
                    ns = [px[x + dx, y + dy] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))]
                    if all(n[3] > 0 for n in ns):
                        fills.append((x, y, (sum(n[0] for n in ns)//4, sum(n[1] for n in ns)//4, sum(n[2] for n in ns)//4, 255)))
        for x, y, col in fills:
            px[x, y] = col
    return canvas


def write_gm_sprite(sname: str, frames_imgs, fps: float):
    sdir = os.path.join(PROJECT_DIR, "sprites", sname)
    os.makedirs(sdir, exist_ok=True)
    layer_id = str(uuid.uuid4())
    frame_ids = [str(uuid.uuid4()) for _ in frames_imgs]

    strip = Image.new("RGBA", (160 * len(frames_imgs), 160), (0, 0, 0, 0))
    for i, (fid, fim) in enumerate(zip(frame_ids, frames_imgs)):
        fim.save(os.path.join(sdir, f"{fid}.png"))
        ldir = os.path.join(sdir, "layers", fid)
        os.makedirs(ldir, exist_ok=True)
        fim.save(os.path.join(ldir, f"{layer_id}.png"))
        strip.paste(fim, (i * 160, 0))
    frames_imgs[0].save(os.path.join(sdir, f"{sname}.png"))
    strip.save(os.path.join(sdir, f"{sname}_strip{len(frames_imgs)}.png"))

    yy = {
        "$GMSprite": "v2",
        "%Name": sname,
        "bboxMode": 0,
        "bbox_bottom": 159,
        "bbox_left": 0,
        "bbox_right": 159,
        "bbox_top": 0,
        "collisionKind": 1,
        "collisionTolerance": 0,
        "DynamicTexturePage": False,
        "edgeFiltering": False,
        "For3D": False,
        "frames": [
            {"$GMSpriteFrame": "v1", "%Name": fid, "name": fid, "resourceType": "GMSpriteFrame", "resourceVersion": "2.0"}
            for fid in frame_ids
        ],
        "gridX": 0,
        "gridY": 0,
        "height": 160,
        "HTile": False,
        "layers": [
            {"$GMImageLayer": "", "%Name": layer_id, "blendMode": 0, "displayName": "default", "isLocked": False, "name": layer_id, "opacity": 100.0, "resourceType": "GMImageLayer", "resourceVersion": "2.0", "visible": True}
        ],
        "name": sname,
        "nineSlice": None,
        "origin": 9,
        "parent": {"name": "MechMakerConcept", "path": "MechMakerConcept.yyp"},
        "preMultiplyAlpha": False,
        "resourceType": "GMSprite",
        "resourceVersion": "2.0",
        "sequence": {
            "$GMSequence": "v1",
            "%Name": sname,
            "autoRecord": True,
            "backdropHeight": 768,
            "backdropImageOpacity": 0.5,
            "backdropImagePath": "",
            "backdropWidth": 1366,
            "backdropXOffset": 0.0,
            "backdropYOffset": 0.0,
            "events": {"$KeyframeStore<MessageEventKeyframe>": "", "Keyframes": [], "resourceType": "KeyframeStore<MessageEventKeyframe>", "resourceVersion": "2.0"},
            "eventStubScript": None,
            "eventToFunction": {},
            "length": float(len(frames_imgs)),
            "lockOrigin": False,
            "moments": {"$KeyframeStore<MomentsEventKeyframe>": "", "Keyframes": [], "resourceType": "KeyframeStore<MomentsEventKeyframe>", "resourceVersion": "2.0"},
            "name": sname,
            "playback": 1,
            "playbackSpeed": fps,
            "playbackSpeedType": 0,
            "resourceType": "GMSequence",
            "resourceVersion": "2.0",
            "showBackdrop": True,
            "showBackdropImage": False,
            "timeUnits": 1,
            "tracks": [
                {
                    "$GMSpriteFramesTrack": "",
                    "builtinName": 0,
                    "events": [],
                    "inheritsTrackColour": True,
                    "interpolation": 1,
                    "isCreationTrack": False,
                    "keyframes": {
                        "$KeyframeStore<SpriteFrameKeyframe>": "",
                        "Keyframes": [
                            {
                                "$Keyframe<SpriteFrameKeyframe>": "",
                                "Channels": {"0": {"$SpriteFrameKeyframe": "", "Id": {"name": fid, "path": f"sprites/{sname}/{sname}.yy"}, "resourceType": "SpriteFrameKeyframe", "resourceVersion": "2.0"}},
                                "Disabled": False,
                                "id": str(uuid.uuid4()),
                                "IsCreationKey": False,
                                "Key": float(i),
                                "Length": 1.0,
                                "resourceType": "Keyframe<SpriteFrameKeyframe>",
                                "resourceVersion": "2.0",
                                "Stretch": False,
                            }
                            for i, fid in enumerate(frame_ids)
                        ],
                        "resourceType": "KeyframeStore<SpriteFrameKeyframe>",
                        "resourceVersion": "2.0",
                    },
                    "modifiers": [],
                    "name": "frames",
                    "resourceType": "GMSpriteFramesTrack",
                    "resourceVersion": "2.0",
                    "spriteId": None,
                    "trackColour": 0,
                    "tracks": [],
                    "traits": 0,
                }
            ],
            "visibleRange": None,
            "volume": 1.0,
            "xorigin": 80,
            "yorigin": 145,
        },
        "swatchColours": None,
        "swfPrecision": 0.5,
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "type": 0,
        "VTile": False,
        "width": 160,
    }
    with open(os.path.join(sdir, f"{sname}.yy"), "w", encoding="utf-8") as f:
        json.dump(yy, f, indent=2)


def register_in_yyp(snames):
    if isinstance(snames, str):
        snames = [snames]
    raw = open(YYP_PATH, encoding="utf-8").read()
    data = json.loads(re.sub(r",(\s*[}\]])", r"\1", raw))
    existing = {r["id"]["name"] for r in data.get("resources", [])}
    added = 0
    for sname in snames:
        if sname not in existing:
            data["resources"].append({"id": {"name": sname, "path": f"sprites/{sname}/{sname}.yy"}})
            added += 1
    if added:
        with open(YYP_PATH, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)
    print(f"Registered {added} new sprites in MechMakerConcept.yyp.")


def main():
    imported = []
    for sname, fname, fps, top_row_only in ASSETS:
        src = os.path.join(BRAIN_DIR, fname)
        im = Image.open(src).convert("RGBA")
        w, h = im.size
        if top_row_only:
            im = im.crop((0, 0, w, h // 2))
            w, h = im.size
        fw = w // 4
        frames = []
        for i in range(4):
            sub = im.crop((i * fw, 0, (i + 1) * fw, h))
            clean = remove_magenta_bg(sub)
            frames.append(fit_to_160(clean, target_h=128 if "destroyed" not in sname else 132))
        write_gm_sprite(sname, frames, fps)
        imported.append(sname)
        print(f"  ✓ Imported {sname} (4 frames @ {fps} FPS)")
    register_in_yyp(imported)


if __name__ == "__main__":
    main()
