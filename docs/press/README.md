# Darkest Tico: press kit

Everything a store page, a journalist or a streamer needs, in one folder. Texts for the store
are in [store_page.md](store_page.md), the trailer plan in [trailer_shotlist.md](trailer_shotlist.md).
Placeholders in `<angle brackets>` are for the owner to fill.

## Fact sheet

| | |
|---|---|
| Title | **Darkest Tico** |
| Developer | `<propietario>` |
| Publisher | Self-published (`<propietario>`) |
| Based in | Costa Rica |
| Release date | `<por definir>` (current build: beta) |
| Version | 0.8.1-beta (`application/config/version` in `project.godot`) |
| Platforms | Windows 10/11 (64-bit), Linux (x86_64), macOS 11 or later (Apple chip or Intel) |
| Engine | Godot 4.7 |
| Price | `<por definir>` |
| Languages | Español (Costa Rica). English is partial for now (see store_page.md) |
| Players | Single-player |
| Website | `<por definir>` |
| Contact | `<correo de prensa>` |
| Press / key requests | `<correo o formulario>` |
| Bug reports | In game: Ajustes → *Reportar problema* (doc 15) |

## Description

**Short.** You inherited Grandpa's hacienda, his debts and a contract signed with something
not of this world. Lead a crew of farmhands, cowboys and healers into Costa Rica's haunted
countryside and face its folklore before the stress breaks them.

**Español.** Heredó la hacienda del abuelo, sus deudas y un contrato firmado con algo que no
es de este mundo. Arme una cuadrilla de campesinos, sabaneros y curanderos, baje a los sótanos
y enfrente a los espantos del folclor tico antes de que el estrés los quiebre.

**Longer.** *Darkest Tico* is a dark, wry turn-based roguelike RPG in the vein of *Darkest
Dungeon*, set in rural Costa Rica. Hire a crew at the bus terminal, equip them in a town that
grows week by week, and lead them through cellars, cloud forest, burnt cane fields, a ghost town
and volcanic ruins, by candlelight. Stress matters as much as wounds: heroes break down, find
virtues, pick up quirks and die for good. Behind it all sits Grandpa's pact, three notaries who
still keep the accounts, and three endings. The full store texts in both languages are in
[store_page.md](store_page.md).

## Features

- 16 Costa Rican callings (8 open from the start), each with its own basic attack and 7 skills;
  men and women for every class.
- Turn-based fights on four positions a side, 21 status effects, 8 elements, guards and shoves.
- Stress, breakdowns (*Quebrantos*) and virtues; death's door (*Al Borde*) and permadeath.
- 64 enemies from Costa Rican folklore and history in 5 families: the Cadejo, the Segua, La
  Llorona, the Tulevieja, the Ox-less Cart, the Headless Priest; bosses with phases and
  Veteran / Champion tiers.
- 5 regions plus the final Gate of the Pact (*El Portón del Pacto*), generated maps, 87 curios,
  traps, hunger and five tiers of candlelight.
- A town of 9 buildings with upgrades; weekly town events and a night fair with cursed trinkets.
- Grandpa's story told through found notebooks and boss memories, with three endings.
- *Pura Vida* mode, full keyboard play, text size and reduced-motion settings.

## Screenshots

1920×1080 PNG in [screenshots/](screenshots/), taken in-game by
`tools/screens/store_shots.gd` (see "Retaking" below). Each has a `.metadata.json` with the
tool and the commit.

| File | Shows |
|---|---|
| `01-town.png` | The town: the hacienda's village at night, the crew and the alforja |
| `02-hero-sheet.png` | A hero's sheet: stats, resistances, equipment |
| `03-map.png` | Exploring the cloud forest, the room map and the expedition log |
| `04-fight.png` | A fight against La Llorona, the Viejo del Monte and a fog wraith, statuses on both sides |
| `05-boss.png` | The Pueblo Fantasma's boss, La Campanera Sin Rostro |
| `06-curio.png` | A curio in the ghost town and its choices |
| `07-feria.png` | The Feria Nocturna's stall and a hero's equipment |
| `08-porton.png` | The final arc: a fight at the Gate of the Pact |

## Key art and logos

Made with Stable Diffusion on the developer's machine (manifest entries `press_key_art` and
`press_capsule_tall` in `tools/art_manifest.json`, doc 11), then cut into the store sizes by
`tools/press_capsules.py`. Status 2026-12-19: **the key art is still being generated and picked**,
so `capsules/` is empty until then.

| File | Size | Use |
|---|---|---|
| `assets/press/key_art.png` | 768×432 | Source painting (not exported with the game) |
| `assets/press/capsule_tall.png` | 512×768 | Source for the vertical capsule |
| `capsules/header_capsule.png` | 920×430 | Steam header capsule, with the title |
| `capsules/small_capsule.png` | 462×174 | Steam small capsule, with the title |
| `capsules/main_capsule.png` | 1232×706 | Steam main capsule, with the title |
| `capsules/vertical_capsule.png` | 600×900 | Steam library capsule, with the title |
| `capsules/library_hero.png` | 3840×1240 | Steam library hero, no text (5× upscale: see below) |
| `capsules/library_logo.png` | ≤1280×720 | The title on transparency, for the library hero |
| `assets/icon.png` / `assets/icon.ico` | 256 / 16–256 | Game and Windows exe icon (the Cadejo negro's head) |

**Quality caveat:** the sources are small CPU renders, so every capsule except the small one is
an upscale (1.2× to 5×). Good enough for review; before the page goes public, render the key art
bigger (or run an upscaler) and run `tools/press_capsules.py` again. The title uses the first
font found (a font in `assets/fonts/` if one is added, else a system serif bold); pick a licensed
display font and pass `--font`.

## Retaking the material

```sh
# Screenshots (about 30 s; software rendering is fine)
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 \
  -s tools/screens/store_shots.gd
# Capsules, once assets/press/key_art.png and capsule_tall.png exist
python3 tools/press_capsules.py [--font path/to/Font.ttf]
# The exe icon from another picture or crop
python3 tools/press_capsules.py --icon [--icon-src PNG --icon-box x0,y0,x1,y1]
```

Look at every picture before committing it: the fights and maps come from a fixed seed, and a
content change can move what a shot shows. `docs/press/` has a `.gdignore`, so Godot never
imports these files, and the export filters leave `docs/*` out of the game.
`tools/validate_data.py` fails if a PNG here has no `.metadata.json`.

## Credits

- Game design, code, texts and art direction: `<propietario>`.
- Art: Stable Diffusion renders made for this game (doc 11; every picture has a
  `.metadata.json` with its prompt and seed).
- Sound effects: CC0 packs on OpenGameArt by Kenney, artisticdude and rubberduck, listed in
  [assets/audio/CREDITS.md](../../assets/audio/CREDITS.md) (also shown in the game's *Créditos*).
- Engine: [Godot Engine](https://godotengine.org) (MIT).

## Contact

`<correo de prensa>` · `<sitio web>` · `<redes>`

Streaming and video: allowed and welcome, including monetized videos. `<confirmar con el
propietario>`
