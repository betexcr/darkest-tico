#!/usr/bin/env python3
"""
Paints the town view as ONE picture (P4-19, owner 2026-11-17: "make the buildings make
sense together, not a collage").

  1. Lays out the scene from data/town.json in its 1280x720 design space: the backdrop,
     a dirt plaza and road, the unclickable `filler` houses, then the buildings back to
     front (cut-outs from tools/sd_cutout.py), each with a contact shadow.
  2. Repaints the whole layout with Stable Diffusion img2img (same model and style as
     tools/sd_local.py) so light, fog, perspective and brushwork are shared. `strength`
     keeps the buildings where the layout put them.
  3. Cuts each building back out of the painted town with its own cut-out's alpha:
     assets/town/painted/<id>.png. The game draws town_painted.png as the town and those
     crops on top, so hover and clicks still know exactly where each building is.
  4. P9-42: makes the run-down and thriving crops (<id>_rundown.png, <id>_thriving.png) by editing
     the painting in place (tools/town_states.py), and the plaza's neighbours (assets/town/people).

Setup: same venv as tools/sd_local.py, plus `pip install scipy opencv-python-headless`.
Usage (from repo root):
  python tools/town_paint.py                       # everything, from the layout
  python tools/town_paint.py --states              # keep today's painting, redo the crops of every state
  python tools/town_paint.py --cementerio          # paint the graveyard into today's painting, then --states
  python tools/town_paint.py --preview-dir DIR --strengths 0.6 0.7    # candidates only
  python tools/town_paint.py --from DIR/cn_0.70_5300.png              # keep a candidate (cuts the crops)
Every PNG gets a .metadata.json. Game code never calls this.
"""

from __future__ import annotations

import argparse
import json
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOWN = ROOT / "data" / "town.json"
MANIFEST = ROOT / "tools" / "art_manifest.json"
OUT = ROOT / "assets" / "town" / "town_painted.png"
CROPS = ROOT / "assets" / "town" / "painted"
PEOPLE = ROOT / "assets" / "town" / "people"
PROMPT = (
    "dark fantasy painting, Costa Rican village plaza at night, white colonial church, old painted bus, "
    "blue and yellow corner shop, adobe houses, clay tile roofs, warm lamplight, fog, volcano, "
    "dark gothic oil painting, folk horror, painterly brushstrokes, game art"
)
SEED = 5300
STRENGTH = 0.7
## ControlNet (canny edges of the layout) keeps every building where the layout put it even
## at a strength high enough to repaint the town as one scene. openrail licence, native diffusers.
CONTROLNET = "lllyasviel/sd-controlnet-canny"
CONTROL_SCALE = 1.0


def res(p: str) -> Path:
    return ROOT / p.replace("res://", "")


def place(img, x: float, bottom: float, height: float):
    """Scaled image and its top-left, the same math as hacienda_hub.gd _layout_town (k = 1)."""
    from PIL import Image

    w = height * img.width / max(img.height, 1)
    sized = img.resize((max(1, round(w)), max(1, round(height))), Image.LANCZOS)
    return sized, (round(x - w / 2.0), round(bottom - height))


def compose(town: dict):
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

    W, H = town["design_size"]
    canvas = Image.open(res(town["background"])).convert("RGBA").resize((W, H), Image.LANCZOS)
    # Earth under the town (not fog, or the buildings float), with a lighter dirt road and
    # some grain so the painter reads it as ground.
    import random

    top = int(town.get("ground_top", 330))
    ground = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(ground)
    for y in range(top, H):
        t = (y - top) / max(H - top, 1)
        gd.line([(0, y), (W, y)], fill=(40 + int(20 * t), 29 + int(12 * t), 22 + int(8 * t), int(min(1.0, t * 3.0) * 255)))
    rnd = random.Random(7)
    for _ in range(2200):
        x, y = rnd.randrange(W), rnd.randrange(top + 30, H)
        c = rnd.randrange(-14, 14)
        gd.ellipse([x, y, x + rnd.randrange(2, 7), y + rnd.randrange(1, 3)], fill=(58 + c, 43 + c, 33 + c, 200))
    road = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(road).polygon([(400, 410), (540, 410), (720, H), (210, H)], fill=(105, 82, 60, 150))
    ground.alpha_composite(road.filter(ImageFilter.GaussianBlur(14)))
    canvas.alpha_composite(ground)
    rows = []
    for f in town.get("filler", []):
        rows.append((f, False))
    for b in town["buildings"]:
        rows.append((b, True))
    rows.sort(key=lambda r: float(r[0]["bottom"]))
    order = []  # (building id or None, x, y, alpha), back to front
    for row, is_building in rows:
        if not res(row["art"]).exists():
            continue  # its picture isn't made yet: the game draws art_fallback
        img = Image.open(res(row["art"])).convert("RGBA")
        sized, (px, py) = place(img, float(row["x"]), float(row["bottom"]), float(row["height"]))
        if not is_building:
            # Fillers sit back in the dark so the eye goes to the real buildings.
            rgb = ImageEnhance.Brightness(sized.convert("RGB")).enhance(0.55)
            rgb.putalpha(sized.getchannel("A"))
            sized = rgb
        # Contact shadow so it stands on the ground.
        sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        bw = sized.width
        ImageDraw.Draw(sh).ellipse([px - bw * 0.05, py + sized.height - 14, px + bw * 1.05, py + sized.height + 14], fill=(0, 0, 0, 170))
        canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8)))
        canvas.alpha_composite(sized, (px, py))
        alpha = sized.getchannel("A")
        if "clip_right" in row:  # what is painted beyond is another building's (the shed by the Cantina)
            alpha.paste(0, (max(0, int(row["clip_right"]) - px), 0, alpha.width, alpha.height))
        order.append((row["id"] if is_building else None, px, py, alpha))
    return canvas.convert("RGB"), order


def edges(layout):
    import cv2
    import numpy as np
    from PIL import Image

    e = cv2.Canny(np.asarray(layout.convert("L")), 60, 160)
    return Image.fromarray(np.stack([e, e, e], axis=-1))


def painter(manifest: dict, control: bool):
    """The img2img pipeline, with or without ControlNet. bfloat16 on the CPU: half the memory
    (about 3 GB) and faster with AMX."""
    import torch
    from diffusers import DPMSolverMultistepScheduler

    kw = {"torch_dtype": torch.bfloat16, "safety_checker": None, "requires_safety_checker": False}
    if control:
        from diffusers import ControlNetModel, StableDiffusionControlNetImg2ImgPipeline

        cn = ControlNetModel.from_pretrained(CONTROLNET, torch_dtype=torch.bfloat16)
        pipe = StableDiffusionControlNetImg2ImgPipeline.from_pretrained(manifest["model"], controlnet=cn, **kw)
    else:
        from diffusers import StableDiffusionImg2ImgPipeline

        pipe = StableDiffusionImg2ImgPipeline.from_pretrained(manifest["model"], **kw)
    pipe.scheduler = DPMSolverMultistepScheduler.from_config(
        pipe.scheduler.config, use_karras_sigmas=True, algorithm_type="dpmsolver++"
    )
    pipe.set_progress_bar_config(disable=True)
    return pipe


def paint(pipe, picture, prompt: str, negative: str, strength: float, seed: int, manifest: dict, control: bool):
    import torch

    kw = {"control_image": edges(picture), "controlnet_conditioning_scale": CONTROL_SCALE} if control else {}
    return pipe(
        prompt=prompt,
        negative_prompt=negative,
        image=picture,
        strength=strength,
        num_inference_steps=int(manifest["steps"]) + 5,
        guidance_scale=float(manifest["cfg_scale"]),
        generator=torch.Generator(device="cpu").manual_seed(seed),
        **kw,
    ).images[0]


def meta(strength: float, seed: int, manifest: dict, extra: dict) -> dict:
    d = {
        "id": "town_painted",
        "prompt": PROMPT,
        "negative_prompt": manifest["negative_prompt"],
        "seed": seed,
        "steps": int(manifest["steps"]) + 5,
        "cfg_scale": float(manifest["cfg_scale"]),
        "sampler": "DPM++ 2M Karras",
        "mode": "img2img + ControlNet canny",
        "strength": strength,
        "controlnet": CONTROLNET,
        "controlnet_conditioning_scale": CONTROL_SCALE,
        "init": "layout from data/town.json (tools/town_paint.py compose)",
        "model": manifest["model"],
        "generator": "tools/town_paint.py (diffusers)",
        "timestamp": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    d.update(extra)
    return d


def write_png(img, path: Path, info: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    info["timestamp"] = datetime.now(timezone.utc).isoformat(timespec="seconds")
    path.with_suffix(".metadata.json").write_text(json.dumps(info, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def front_of(order: list, bid: str, size):
    """An L mask of everything that stands in front of `bid`."""
    from PIL import Image, ImageChops

    out = Image.new("L", size, 0)
    seen = False
    for row_id, x, y, alpha in order:
        if seen:
            full = Image.new("L", size, 0)
            full.paste(alpha, (x, y))
            out = ImageChops.lighter(out, full)
        seen = seen or row_id == bid
    return out


def add_cementerio(painted, order: list, manifest: dict, tile_png: str | None):
    """Draws and paints the graveyard into today's painting and saves its cut-out."""
    import town_cementerio as cem
    from PIL import Image

    drawn, alpha = cem.sketch(painted)
    if tile_png:
        tile = Image.open(tile_png).convert("RGB")
    else:
        tile = paint(painter(manifest, False), drawn, cem.PROMPT, cem.NEGATIVE + manifest["negative_prompt"], cem.STRENGTH, cem.SEED, manifest, False)
    info = dict(meta(cem.STRENGTH, cem.SEED, manifest, {}), id="town_cementerio", mode="img2img over a drawing", prompt=cem.PROMPT,
                negative_prompt=cem.NEGATIVE + manifest["negative_prompt"], init="tools/town_cementerio.py sketch()", tile=list(cem.TILE))
    info.pop("controlnet")
    info.pop("controlnet_conditioning_scale")
    cut = tile.resize(alpha.size).convert("RGBA")
    cut.putalpha(alpha)
    write_png(cut.crop([v * cem.K for v in cem.BOX]), ROOT / "assets" / "town" / "cementerio.png", info)
    return cem.patch(painted, tile, alpha, front_of(order, "cementerio", painted.size))


def write_states(painted, order: list, manifest: dict, strength: float, seed: int) -> None:
    """The crops of every building: repaired (the painting as it is), run-down and thriving."""
    import town_states as ts
    from PIL import Image

    ids = [o[0] for o in order if o[0]]
    rects = {bid: [x, y, a.width, a.height] for bid, x, y, a in order if bid}
    alphas = {bid: a for bid, x, y, a in order if bid}
    vis = ts.visible(order, painted.size)
    base = {"crop_of": "assets/town/town_painted.png", "alpha_from": "its cut-out in data/town.json"}
    for bid in ids:
        x, y, w, h = rects[bid]
        crop = painted.crop((x, y, x + w, y + h)).convert("RGBA")
        crop.putalpha(alphas[bid])
        write_png(crop, CROPS / f"{bid}.png", meta(strength, seed, manifest, dict(base, id=f"town_painted_{bid}", rect=rects[bid], state="repaired")))
    for state in ts.STATES:
        whole = ts.edit(painted, state, vis, ids)
        info = dict(base, state=state, edited_by="tools/town_states.py (tools/town_states.json)")
        for bid in ids:
            write_png(ts.crop(whole, state, rects[bid], alphas[bid], vis[bid]), CROPS / f"{bid}_{state}.png",
                      meta(strength, seed, manifest, dict(info, id=f"town_painted_{bid}_{state}", rect=rects[bid])))
    (CROPS / "layout.json").write_text(json.dumps({"_doc": "Where each crop sits in town_painted.png (design pixels), written by tools/town_paint.py. The run-down and thriving crops (<id>_rundown.png, <id>_thriving.png) use the same rects.", "rects": rects}, indent=2) + "\n", encoding="utf-8")
    for p in ts.PEOPLE:
        write_png(ts.person(p), PEOPLE / f"{p}.png", {"id": f"town_people_{p}", "derived_from": f"assets/sprites/{p}/idle.png",
                  "generator": "tools/town_states.py person() (darkened, warm rim)"})
    print(f"wrote {len(ids)} buildings in 3 states and {len(ts.PEOPLE)} neighbours")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preview-dir")
    ap.add_argument("--strengths", nargs="*", type=float)
    ap.add_argument("--seed", type=int, default=SEED)
    ap.add_argument("--strength", type=float, default=STRENGTH)
    ap.add_argument("--from", dest="from_png", help="use this already painted candidate (from --preview-dir, same seed/strength) instead of painting again")
    ap.add_argument("--states", action="store_true", help="keep town_painted.png and redo the crops of the three states (no Stable Diffusion, under a minute)")
    ap.add_argument("--cementerio", nargs="?", const="", metavar="TILE.png", help="paint the graveyard into today's town_painted.png (or use an already painted tile), then --states")
    args = ap.parse_args()
    from PIL import Image

    town = json.loads(TOWN.read_text(encoding="utf-8"))
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    layout, order = compose(town)
    if args.preview_dir:
        out = Path(args.preview_dir)
        out.mkdir(parents=True, exist_ok=True)
        layout.save(out / "layout.png")
        edges(layout).save(out / "edges.png")
        pipe = painter(manifest, True)
        for s in args.strengths or [args.strength]:
            t0 = time.time()
            paint(pipe, layout, PROMPT, manifest["negative_prompt"], s, args.seed, manifest, True).save(out / f"cn_{s:.2f}_{args.seed}.png")
            print(f"strength {s}: {time.time() - t0:.0f}s")
        return 0
    info = json.loads(OUT.with_suffix(".metadata.json").read_text(encoding="utf-8")) if OUT.exists() else {}
    if args.states or args.cementerio is not None:
        painted = Image.open(OUT).convert("RGB")
        if args.cementerio is not None:
            painted = add_cementerio(painted, order, manifest, args.cementerio or None)
            layout, order = compose(town)  # with its new cut-out
            write_png(painted, OUT, dict(info, patched="Cementerio painted in place (tools/town_cementerio.py)"))
    else:
        painted = Image.open(args.from_png).convert("RGB") if args.from_png else \
            paint(painter(manifest, True), layout, PROMPT, manifest["negative_prompt"], args.strength, args.seed, manifest, True)
        if painted.size != layout.size:
            painted = painted.resize(layout.size)
        write_png(painted, OUT, meta(args.strength, args.seed, manifest, {}))
        info = {}
    write_states(painted, order, manifest, float(info.get("strength", args.strength)), int(info.get("seed", args.seed)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
