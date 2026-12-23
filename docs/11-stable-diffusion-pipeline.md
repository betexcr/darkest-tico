# Stable Diffusion art pipeline (local)

Target generator: **http://127.0.0.1:7860/** (typical **Automatic1111 Web UI** default port).

## 1) Confirm API mode

- **Automatic1111:** enable the API (often launch with `--api` or enable in settings). The REST endpoint is usually:
  - `POST http://127.0.0.1:7860/sdapi/v1/txt2img`
- **ComfyUI** and other UIs use **different** URLs and payloads. This repo’s `tools/sd_export.py` is written for the A1111-style JSON body.

## 2) Folder layout in the game repo

| Folder | Use |
|--------|-----|
| `assets/portraits/` | Hero / NPC busts (~512–768 square PNG) |
| `assets/enemies/` | Enemy sprites or portraits |
| `assets/ui_bg/` | Hub / combat backgrounds (e.g. 1280×720 or 1920×1080) |
| `assets/map_nodes/` | Optional icons for map nodes |

Naming examples: `hero_campesino_portrait.png`, `enemy_espanto_01.png`, `hub_bg.png`.

The hub scene references `res://assets/ui_bg/hub_bg.png`. Replace that file with your SD output and re-run Godot (or reimport).

## 3) Style line (prompt bible)

The style is defined once in [tools/art_manifest.json](../tools/art_manifest.json) (`prompt_template`, `style_suffix`, `negative_prompt`) and used by both generators. Every asset in the game is listed there with its subject and fixed seed, so any image can be regenerated exactly.

Look: dark gothic folk-horror oil painting, candlelight, deep shadows, muted earthy colors. Prompts never name existing games or artists. Keep tone aligned with [08-content-standards-satire.md](08-content-standards-satire.md): avoid harmful caricature in prompts.

## 4) Suggested sizes

- Portraits / icons: **512×512** or **768×768**
- Hub background: **1920×1080** or **1280×720** (match or exceed window size; TextureRect can scale)

Export **PNG**; power-of-two dimensions are convenient for GPUs.

## 5) Automation

**Default:** [tools/sd_local.py](../tools/sd_local.py) generates every manifest entry with a local diffusers pipeline (no server; CPU works at ~95 s per 512² image, so a cloud agent can do it). `python tools/sd_local.py` fills in anything missing; `--only <id>` regenerates one asset. Setup is in the script header.

**With A1111 running:** see [tools/sd_export.py](../tools/sd_export.py): optional stdlib-only `urllib` call to `txt2img`, decode base64, write into `assets/`. Requires Python 3 and a running API-enabled UI.

## 6) Placeholder without SD

The hub loads `assets/ui_bg/hub_bg.png` with `Image.load()` if present; otherwise it uses a **procedural** dark texture in code. A stdlib PNG writer in `tools/make_placeholder_png.py` may not match Godot’s importer; prefer exporting PNG from SD or from an image editor, or rely on the built-in procedural fallback.

## Battle sprites (`tools/sd_sprites.py`)

- Six poses per character (idle, attack, cast, hurt, ailment, dead) under `assets/sprites/<id>/`.
- Humanoids: all six poses are drawn in **one character-sheet image** (OpenPose skeleton per cell), then cut into six sprites, so outfit and weapon stay the same. Beasts: img2img from the idle image.
- Every call gets the character's **portrait** (`assets/portraits/<id>.png` or `assets/enemies/<id>.png`) as an IP-Adapter image prompt (`h94/IP-Adapter`, `ip-adapter-plus_sd15`, Apache-2.0) so the sprite looks like the portrait. Strength: `sprites.reference.scale` in the manifest.
- To compare variants before committing: `python tools/sd_sprites.py --only <id> --try-seeds 2 --ref-scales 0.6 0.8 --preview-dir <dir>`, then set the chosen `seed` / `scale` in the manifest and run `--only <id> --force`.

## The town and its states (P9-42)

`tools/town_paint.py` makes everything in `assets/town/painted/` and `assets/town/people/`:

| Command | What it does | Time on a cloud CPU |
|---|---|---|
| `python tools/town_paint.py` | the whole town from `data/town.json`: layout, img2img + ControlNet canny, then the states | about an hour |
| `python tools/town_paint.py --states` | keeps `town_painted.png`; redoes every crop (repaired, run-down, thriving) and the neighbours | under a minute, no Stable Diffusion |
| `python tools/town_paint.py --cementerio` | paints the graveyard into today's painting, then `--states` | about 5 minutes |

- **The states are edits of the painting, not new paintings** (`tools/town_states.py`): lamps out or brighter, stains, fallen plaster, boards, moss and weeds, or fresh paint, lit windows and flowers. Where each building has its windows, lamps, walls and roof is in `tools/town_states.json` (design pixels). The composition never moves, so a thriving building fits beside a run-down one. After a full repaint, check those positions against the new painting.
- Behind a nearer building nothing is changed, and each state's edge runs about 3 px past the cut-out and fades, so no rim of the old light shows.
- **Small things that must read at once** (the graveyard is 80 px tall) come out wrong from text alone. Draw them by hand on a 3x tile of the painting and let img2img at about 0.4–0.45 paint over the drawing (`tools/town_cementerio.py`).
- `tools/sd_local.py --bf16` and `tools/town_paint.py` run in bfloat16 on the CPU: about 3 GB instead of 5, and faster on CPUs with AMX (`lscpu | grep amx_bf16`).
