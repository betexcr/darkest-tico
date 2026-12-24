#!/usr/bin/env python3
"""Face pass for hero battle sprites (ADetailer-style).

A sprite is a full figure at 512x768, so its face is only ~50 px tall and Stable Diffusion
draws it soft or warped. This pass finds the face (YuNet), crops the head, enlarges it to
512x512, redraws it at low img2img strength with the character's portrait face as the
IP-Adapter reference, shrinks it back and blends it in under a feathered oval. Pose, outfit,
silhouette and alpha stay as they were; only the face changes.

  python tools/sd_faces.py --only abuela campesino_f --preview-dir /tmp/faces   # before/after sheets, assets untouched
  python tools/sd_faces.py --only abuela campesino_f                            # write assets + metadata
  python tools/sd_faces.py --asset enemy_x --face 213 148 62 64 --look "..." --preview-dir /tmp/f   # portrait: 4 tries
  python tools/sd_faces.py --asset enemy_x --face 213 148 62 64 --look "..." --seed 7302           # write the pick

Per character in tools/art_manifest.json sprites.characters (optional):
  "face_pass": {"strength": 0.5, "skip": ["dead"], "look": "text used instead of look"}
Never called from game code (.cursor/rules/stable-diffusion-assets.mdc).
"""
from __future__ import annotations

import argparse
import json
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "tools" / "art_manifest.json"
STATES = ["idle", "attack", "cast", "hurt", "ailment", "dead"]
DETECTOR = ("opencv/face_detection_yunet", "face_detection_yunet_2023mar.onnx")
PROMPT = "close-up of the face of {look}, detailed face, clear eyes, {style}"
NEGATIVE = ("deformed face, asymmetric eyes, extra eyes, melted face, blurry, lowres, bad anatomy, "
            "text, watermark, signature, photo, 3d render, anime, mask")
DEFAULTS = {"strength": 0.5, "steps": 30, "guidance": 6.0, "seed": 7100, "ref_scale": 0.5,
            "box": 2.1, "oval": 1.25, "feather": 0.18}


def detector():
    import cv2
    from huggingface_hub import hf_hub_download

    return cv2, hf_hub_download(*DETECTOR)


def find_face(img_rgb, cv2, model):
    """Best face box (x, y, w, h) in a PIL RGB image, or None."""
    import numpy as np

    a = cv2.cvtColor(np.array(img_rgb), cv2.COLOR_RGB2BGR)
    h, w = a.shape[:2]
    det = cv2.FaceDetectorYN.create(model, "", (w, h), 0.5, 0.3, 50)
    _, faces = det.detect(a)
    if faces is None or len(faces) == 0:
        return None
    best = max(faces, key=lambda f: f[14] * f[2] * f[3])  # score x area
    return tuple(int(v) for v in best[:4])


def on_grey(im):
    from PIL import Image

    bg = Image.new("RGBA", im.size, (128, 128, 128, 255))
    bg.alpha_composite(im.convert("RGBA"))
    return bg.convert("RGB")


def head_box(face, size, k):
    x, y, w, h = face
    side = int(max(w, h) * k)
    cx, cy = x + w // 2, y + h // 2 - int(h * 0.1)
    x0 = max(0, min(size[0] - side, cx - side // 2))
    y0 = max(0, min(size[1] - side, cy - side // 2))
    return (x0, y0, x0 + side, y0 + side)


def oval_mask(size, face, box, oval, feather):
    """Feathered oval over the face, in the head box's coordinates."""
    from PIL import Image, ImageDraw, ImageFilter

    m = Image.new("L", size, 0)
    x, y, w, h = face
    cx, cy = x + w / 2 - box[0], y + h / 2 - box[1]
    rx, ry = w * oval / 2, h * oval * 1.15 / 2
    ImageDraw.Draw(m).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    return m.filter(ImageFilter.GaussianBlur(max(1.0, w * feather)))


def portrait_face(cfg, c, cv2, model):
    """The portrait's face (with hair) on grey: the IP-Adapter reference."""
    from PIL import Image

    name = c.get("portrait", c["id"])
    for d in cfg["reference"]["dirs"]:
        p = ROOT / d / f"{name}.png"
        if p.exists():
            im = Image.open(p).convert("RGB")
            f = find_face(im, cv2, model)
            if f is None:
                return im, str(p.relative_to(ROOT)) + " (whole)"
            return im.crop(head_box(f, im.size, 2.4)), str(p.relative_to(ROOT)) + " (face crop)"
    return None, None


def load_pipe(manifest, cfg, torch):
    from diffusers import StableDiffusionImg2ImgPipeline

    ref = cfg["reference"]
    kw = {"torch_dtype": torch.float32, "safety_checker": None, "requires_safety_checker": False}
    try:  # the half-precision files are the ones sd_local.py and sd_sprites.py download
        pipe = StableDiffusionImg2ImgPipeline.from_pretrained(manifest["model"], variant="fp16", **kw)
    except (OSError, ValueError):
        pipe = StableDiffusionImg2ImgPipeline.from_pretrained(manifest["model"], **kw)
    pipe.load_ip_adapter(ref["repo"], subfolder=ref["subfolder"], weight_name=ref["weight"])
    pipe.set_progress_bar_config(disable=True)
    return pipe


def fix_face(pipe, torch, sprite, face, ref_img, look, style, opt, seed):
    """Returns (new RGBA sprite, debug crops)."""
    from PIL import Image

    rgb = on_grey(sprite)
    box = head_box(face, sprite.size, opt["box"])
    crop = rgb.crop(box)
    big = crop.resize((512, 512), Image.LANCZOS)
    pipe.set_ip_adapter_scale(float(opt["ref_scale"]))
    out = pipe(
        prompt=PROMPT.format(look=look, style=style), negative_prompt=NEGATIVE, image=big,
        strength=float(opt["strength"]), num_inference_steps=int(opt["steps"]),
        guidance_scale=float(opt["guidance"]), ip_adapter_image=ref_img,
        generator=torch.Generator(device="cpu").manual_seed(seed),
    ).images[0]
    small = out.resize(crop.size, Image.LANCZOS)
    mask = oval_mask(crop.size, face, box, opt["oval"], opt["feather"])
    merged = Image.composite(small, crop, mask)
    res = sprite.convert("RGBA").copy()
    alpha = res.getchannel("A").crop(box)
    patch = merged.convert("RGBA")
    patch.putalpha(alpha)
    # Only pixels under the oval change; the alpha (silhouette) is the original's.
    base = res.crop(box)
    res.paste(Image.composite(patch, base, mask), box[:2])
    return res, (crop, merged)


def repair_asset(args, manifest, cfg, torch) -> int:
    """Redraw only the face of one manifest image (an enemy or hero portrait).

    Without --seed: --tries variants (seed 7300, 7301, ...) go to --preview-dir for the owner.
    With --seed: that variant is written into the asset and its metadata gets a face_pass entry.
    No IP-Adapter reference (scale 0): the face is new, the rest of the picture stays.
    """
    from PIL import Image

    a = next(x for x in manifest["assets"] if x["id"] == args.asset)
    p = ROOT / a["out"]
    img = Image.open(p).convert("RGBA")
    if args.face:
        face = tuple(args.face)
    else:
        cv2, model = detector()
        face = find_face(img.convert("RGB"), cv2, model)
        if face is None:
            print("no face found: pass --face X Y W H")
            return 1
    style = a.get("style", manifest["style_suffix"])
    look = args.look or a["subject"]
    opt = dict(DEFAULTS, ref_scale=0.0, box=3.0, oval=1.3, **({"strength": args.strength[0]} if args.strength else {}))
    pipe = load_pipe(manifest, cfg, torch)
    seeds = [args.seed] if args.seed else [7300 + k for k in range(args.tries)]
    for seed in seeds:
        new, _ = fix_face(pipe, torch, img, face, img.convert("RGB"), look, style, opt, seed)
        if not args.seed:
            out = Path(args.preview_dir or ".") / f"{args.asset}_face_{seed}.png"
            out.parent.mkdir(parents=True, exist_ok=True)
            new.convert("RGB").save(out)
            print(f"[{args.asset}] seed {seed} -> {out}", flush=True)
            continue
        new.convert("RGB").save(p)
        mp = p.with_suffix(".metadata.json")
        meta = json.loads(mp.read_text(encoding="utf-8"))
        meta["face_pass"] = {
            "tool": "tools/sd_faces.py --asset", "face_box": list(face),
            "prompt": PROMPT.format(look=look, style=style), "negative_prompt": NEGATIVE, "seed": seed,
            "strength": opt["strength"], "steps": opt["steps"], "cfg_scale": opt["guidance"], "model": manifest["model"],
        }
        mp.write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"[{args.asset}] seed {seed} written to {a['out']}", flush=True)
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", help="sprite character ids (default: every humanoid hero)")
    ap.add_argument("--states", nargs="*", default=STATES)
    ap.add_argument("--preview-dir", default="", help="write before/after sheets here instead of assets")
    ap.add_argument("--strength", type=float, nargs="*", help="override strength (several = compare in preview)")
    ap.add_argument("--asset", default="", help="portrait mode: a tools/art_manifest.json asset id (its `out` image)")
    ap.add_argument("--face", type=int, nargs=4, metavar=("X", "Y", "W", "H"),
                    help="portrait mode: the face box, when the detector can't find a broken face")
    ap.add_argument("--look", default="", help="portrait mode: what the face should look like")
    ap.add_argument("--tries", type=int, default=4, help="portrait mode: seeds to render into --preview-dir")
    ap.add_argument("--seed", type=int, default=0, help="portrait mode: write this seed's result into the asset")
    args = ap.parse_args()

    import torch
    from PIL import Image, ImageDraw

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    cfg = manifest["sprites"]
    style = cfg.get("style", manifest["style_suffix"])
    chars = [c for c in cfg["characters"]
             if (args.only and c["id"] in args.only)
             or (not args.only and (ROOT / "assets" / "portraits" / f'{c.get("portrait", c["id"])}.png').exists())]
    if args.asset:
        return repair_asset(args, manifest, cfg, torch)
    cv2, model = detector()
    pipe = load_pipe(manifest, cfg, torch)
    prev = Path(args.preview_dir) if args.preview_dir else None
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
    print(f"Face pass on {len(chars)} character(s)", flush=True)

    for c in chars:
        t0 = time.time()
        fp = c.get("face_pass", {})
        opt = dict(DEFAULTS, **{k: v for k, v in fp.items() if k in DEFAULTS})
        ref_img, ref_note = portrait_face(cfg, c, cv2, model)
        look = fp.get("look", c["look"])
        rows = []
        for k, sid in enumerate(args.states):
            if sid in fp.get("skip", []):
                continue
            p = ROOT / cfg["out_dir"] / c["id"] / f"{sid}.png"
            if not p.exists():
                continue
            sprite = Image.open(p).convert("RGBA")
            face = find_face(on_grey(sprite), cv2, model)
            if face is None:
                print(f"  {c['id']}/{sid}: no face found, left as is", flush=True)
                continue
            seed = int(fp.get("seed", opt["seed"])) + k
            strengths = args.strength or [opt["strength"]]
            outs = []
            for s in strengths:
                o = dict(opt, strength=s)
                new, (before, after) = fix_face(pipe, torch, sprite, face, ref_img, look, style, o, seed)
                outs.append((s, new, after))
            if prev:
                rows.append((sid, before, outs))
                continue
            s, new, _ = outs[0]
            new.save(p)
            mp = p.with_suffix(".metadata.json")
            meta = json.loads(mp.read_text(encoding="utf-8")) if mp.exists() else {"id": f"sprite_{c['id']}_{sid}"}
            meta["face_pass"] = {
                "tool": "tools/sd_faces.py", "detector": "/".join(DETECTOR), "face_box": list(face),
                "prompt": PROMPT.format(look=look, style=style), "negative_prompt": NEGATIVE,
                "seed": seed, "strength": s, "steps": opt["steps"], "cfg_scale": opt["guidance"],
                "reference": ref_note, "ref_scale": opt["ref_scale"], "model": manifest["model"],
            }
            mp.write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        if prev and rows:
            cell = 220
            cols = 1 + len(rows[0][2])
            g = Image.new("RGB", (cols * cell, len(rows) * (cell + 16)), (40, 40, 40))
            d = ImageDraw.Draw(g)
            for r, (sid, before, outs) in enumerate(rows):
                y = r * (cell + 16)
                d.text((4, y + 2), f"{c['id']}/{sid} before", fill=(230, 230, 230))
                g.paste(before.resize((cell, cell)), (0, y + 16))
                for j, (s, _, after) in enumerate(outs, 1):
                    d.text((j * cell + 4, y + 2), f"strength {s}", fill=(230, 230, 230))
                    g.paste(after.resize((cell, cell)), (j * cell, y + 16))
            g.save(prev / f"{c['id']}.png")
        print(f"[{c['id']}] {len(args.states)} states ({time.time() - t0:.0f}s)", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
