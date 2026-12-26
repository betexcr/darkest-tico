#!/usr/bin/env python3
"""
Batch-generate game art from tools/art_manifest.json with a local diffusers pipeline.

No A1111 server needed; runs on CPU (slow but works) or CUDA if available.
Every PNG gets a sibling .metadata.json (see .cursor/rules/stable-diffusion-assets.mdc).

Setup (one time, outside the repo, e.g. a venv):
  pip install --index-url https://download.pytorch.org/whl/cpu torch   # or the CUDA build
  pip install diffusers transformers accelerate safetensors pillow opencv-python-headless

Usage (from repo root):
  python tools/sd_local.py                      # generate everything missing
  python tools/sd_local.py --force              # regenerate all
  python tools/sd_local.py --only enemy_espanto portrait_abuela
  python tools/sd_local.py --steps 12           # quick draft pass
  python tools/sd_local.py --only enemy_espanto --try-seeds 3 --preview-dir /tmp/previews
      # 3 candidates (seed, seed+1, seed+2), also at full size in <preview-dir>/full; copy the best PNG + .metadata.json into
      # assets/ and set that seed in the manifest so it stays reproducible

Game code never calls this; it only writes files under assets/.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "tools" / "art_manifest.json"
SCRIBBLE = "lllyasviel/control_v11p_sd15_scribble"


def load_pipeline(model: str, bf16: bool = False):
    import torch
    from diffusers import DPMSolverMultistepScheduler, StableDiffusionPipeline

    device = "cuda" if torch.cuda.is_available() else "cpu"
    if device == "cuda" and "GTX 16" in torch.cuda.get_device_name(0):
        torch.backends.cudnn.enabled = False  # half precision gives NaN (black pictures) with cuDNN on these cards
    dtype = torch.float16 if device == "cuda" else (torch.bfloat16 if bf16 else torch.float32)
    kwargs = {"torch_dtype": dtype, "safety_checker": None, "requires_safety_checker": False}
    try:
        pipe = StableDiffusionPipeline.from_pretrained(model, variant="fp16", **kwargs)
    except (OSError, ValueError):
        pipe = StableDiffusionPipeline.from_pretrained(model, **kwargs)
    # "DPM++ 2M Karras" in A1111 terms.
    pipe.scheduler = DPMSolverMultistepScheduler.from_config(
        pipe.scheduler.config, use_karras_sigmas=True, algorithm_type="dpmsolver++"
    )
    pipe = pipe.to(device)
    pipe.set_progress_bar_config(disable=True)
    if device == "cpu":
        torch.set_num_threads(max(1, torch.get_num_threads()))
    return pipe, device, torch


def weighted_prompt(pipe, prompt, negative, weight):
    """Prompt embeddings with the first clause (up to the first comma) `weight` times stronger, so the scene does not swallow the subject."""
    import torch

    def ids(text):
        return pipe.tokenizer(text, padding="max_length", max_length=77, truncation=True, return_tensors="pt").input_ids.to(pipe.device)

    with torch.no_grad():
        words, other = pipe.text_encoder(ids(prompt))[0], pipe.text_encoder(ids(negative))[0]
    count = len(pipe.tokenizer(prompt.split(",")[0]).input_ids) - 2
    scaled = words.clone()
    scaled[:, 1 : 1 + count] *= weight
    return dict(prompt_embeds=scaled * (words.mean() / scaled.mean()), negative_prompt_embeds=other)


def outline(image, size):
    """White contours of a rough drawing on black, for ControlNet scribble. Brick, grain and other small marks are left out."""
    import cv2
    import numpy as np
    from PIL import Image

    a = np.asarray(image.resize(size).convert("RGB")).astype(np.float32) / 255
    a = (cv2.GaussianBlur(a**0.5, (0, 0), 1.8) * 255).astype(np.uint8)  # the drawings are dark: lift the shadows first
    edges = np.max([cv2.Canny(a[:, :, c], 24, 80) for c in range(3)], axis=0)
    count, labels, stats, _ = cv2.connectedComponentsWithStats(edges, connectivity=8)
    for k in range(1, count):
        if stats[k, cv2.CC_STAT_WIDTH] + stats[k, cv2.CC_STAT_HEIGHT] < 70:
            edges[labels == k] = 0
    return Image.fromarray(cv2.dilate(edges, np.ones((3, 3), np.uint8))).convert("RGB")


def load_outline_pipeline(pipe):
    """The same model plus ControlNet scribble. Steps past `guidance_end` skip the ControlNet, which saves a fifth of the time."""
    from diffusers import ControlNetModel, StableDiffusionControlNetImg2ImgPipeline, StableDiffusionControlNetPipeline

    net = ControlNetModel.from_pretrained(SCRIBBLE, variant="fp16", torch_dtype=pipe.unet.dtype).to(pipe.device)
    run, last = net.forward, {}

    def forward(*a, conditioning_scale=1.0, **k):
        if conditioning_scale == 0 and last:
            return last["down"], last["mid"]
        down, mid = run(*a, conditioning_scale=conditioning_scale, **k)
        last.update(down=[d * 0 for d in down], mid=mid * 0)
        return down, mid

    net.forward = forward
    kinds = (StableDiffusionControlNetPipeline, StableDiffusionControlNetImg2ImgPipeline)
    pair = [kind(**pipe.components, controlnet=net, requires_safety_checker=False) for kind in kinds]
    for guided in pair:
        guided.set_progress_bar_config(disable=True)
    return pair


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", help="asset ids to generate")
    ap.add_argument("--force", action="store_true", help="overwrite existing PNGs that have metadata")
    ap.add_argument("--steps", type=int, default=None, help="override manifest steps")
    ap.add_argument(
        "--try-seeds",
        type=int,
        default=0,
        metavar="N",
        help="write N candidates per asset (manifest seed, seed+1, ...) to --preview-dir instead of assets/",
    )
    ap.add_argument("--preview-dir", default=None, help="where --try-seeds writes candidates")
    ap.add_argument("--bf16", action="store_true", help="bfloat16 on the CPU: half the memory, and faster where the CPU has AMX (lscpu: amx_bf16)")
    args = ap.parse_args()
    if args.try_seeds and not args.preview_dir:
        ap.error("--try-seeds needs --preview-dir (keep previews out of assets/)")

    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    assets = manifest["assets"]
    if args.only:
        wanted = set(args.only)
        unknown = wanted - {a["id"] for a in assets}
        if unknown:
            print(f"Unknown ids: {', '.join(sorted(unknown))}", file=sys.stderr)
            return 2
        assets = [a for a in assets if a["id"] in wanted]

    todo = []
    for a in assets:
        out = ROOT / a["out"]
        meta = out.with_suffix(".metadata.json")
        if out.exists() and meta.exists() and not args.force and not args.only:
            continue
        todo.append(a)
    if not todo:
        print("Nothing to generate (all assets have metadata). Use --force or --only.")
        return 0

    pipe, device, torch = load_pipeline(manifest["model"], args.bf16)
    steps = args.steps or int(manifest["steps"])
    cfg = float(manifest["cfg_scale"])
    base_negative = manifest["negative_prompt"]
    print(f"Generating {len(todo)} asset(s) on {device}, {steps} steps")

    jobs = []
    for a in todo:
        if args.try_seeds:
            for k in range(args.try_seeds):
                seed = int(a["seed"]) + k
                jobs.append((a, seed, Path(args.preview_dir) / f'{a["id"]}_{seed}.png'))
        else:
            jobs.append((a, int(a["seed"]), ROOT / a["out"]))

    guided = None
    for i, (a, seed, out) in enumerate(jobs, 1):
        template = manifest.get("prompt_template", "{subject}, {style}")
        prompt = template.format(subject=a["subject"], style=a.get("style", manifest["style_suffix"]))
        negative = (a["negative_extra"] + ", " + base_negative) if a.get("negative_extra") else base_negative
        w, h = a["size"]
        t0 = time.time()
        gen = torch.Generator(device="cpu").manual_seed(seed)
        weight = float(a.get("subject_weight", 1))
        words = dict(prompt=prompt, negative_prompt=negative) if weight == 1 else weighted_prompt(pipe, prompt, negative, weight)
        common = dict(**words, num_inference_steps=steps, guidance_scale=cfg, generator=gen)
        outlined = bool(a.get("sketch") and a.get("outline"))
        if outlined:
            # Paint a whole scene from the words; the rough drawing only says where its main shapes go.
            from item_sketches import all_sketches

            guided = guided or load_outline_pipeline(pipe)
            start = all_sketches()[a["sketch"]]().resize((w, h)).convert("RGB")
            shape = outline(start, (w, h))
            hold = dict(controlnet_conditioning_scale=float(a["outline"]), control_guidance_end=float(a.get("outline_end", 0.6)), **common)
            if a.get("sketch_strength"):  # its colours too, for subjects the words lose
                image = guided[1](image=start, control_image=shape, strength=float(a["sketch_strength"]), **hold).images[0]
            else:
                image = guided[0](image=shape, width=w, height=h, **hold).images[0]
        elif a.get("sketch"):
            # Paint over a rough drawing (tools/item_sketches.py, weapon_, accessory_, consumable_, scene_sketches.py) instead of starting from noise.
            from diffusers import StableDiffusionImg2ImgPipeline
            from item_sketches import all_sketches

            painter = StableDiffusionImg2ImgPipeline(**pipe.components, requires_safety_checker=False)
            painter.set_progress_bar_config(disable=True)
            start = all_sketches()[a["sketch"]]().resize((w, h))
            image = painter(image=start, strength=float(a.get("sketch_strength", 0.55)), **common).images[0]
        else:
            image = pipe(width=w, height=h, **common).images[0]
        from PIL import Image, ImageEnhance

        full = image
        out_size = a.get("out_size")
        if out_size and tuple(out_size) != (w, h):
            image = image.resize(tuple(out_size), Image.LANCZOS)
        # Optional deterministic post-processing, e.g. "post": {"brightness": 1.4, "contrast": 1.2}
        post = a.get("post", {})
        if "brightness" in post:
            image = ImageEnhance.Brightness(image).enhance(float(post["brightness"]))
        if "contrast" in post:
            image = ImageEnhance.Contrast(image).enhance(float(post["contrast"]))
        out.parent.mkdir(parents=True, exist_ok=True)
        image.save(out, format="PNG")
        if args.try_seeds and full.size != image.size:  # to judge the details; never copied into assets/
            (out.parent / "full").mkdir(exist_ok=True)
            full.save(out.parent / "full" / out.name)
        meta = {
            "id": a["id"],
            "prompt": prompt,
            "negative_prompt": negative,
            "seed": seed,
            "steps": steps,
            "cfg_scale": cfg,
            "sampler": manifest["sampler"],
            "resolution": f"{w}x{h}",
            "output_resolution": f"{image.width}x{image.height}",
            "post": post or None,
            **({"sketch": a["sketch"], "sketch_strength": float(a.get("sketch_strength", 0.55))} if a.get("sketch") and not outlined else {}),
            **({"sketch": a["sketch"], "outline": float(a["outline"]), "outline_end": float(a.get("outline_end", 0.6)), "controlnet": SCRIBBLE} if outlined else {}),
            **({"sketch_strength": float(a["sketch_strength"])} if outlined and a.get("sketch_strength") else {}),
            **({"subject_weight": weight} if weight != 1 else {}),
            **({"precision": "bfloat16 (--bf16)"} if args.bf16 and device == "cpu" else {}),
            "model": manifest["model"],
            "generator": "tools/sd_local.py (diffusers)",
            "timestamp": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        }
        out.with_suffix(".metadata.json").write_text(
            json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
        print(f"[{i}/{len(jobs)}] {out} ({time.time() - t0:.0f}s)", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
