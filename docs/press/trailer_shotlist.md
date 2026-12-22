# Trailer shot list (P8-04)

A 45–55 second store trailer, 1920×1080 at 60 fps, Spanish UI with English subtitles burned in
for the store's English page (or two cuts). Twelve shots in four beats: the letter, the town, the
dark, the pact. The owner records it; nothing here is recorded yet.

## How to capture

- **Recommended: OBS on the owner's Windows machine** (real GPU, smooth 60 fps). Window mode
  1920×1080, *Ajustes*: combat speed ×1 (×0.75 for the hits in shots 7–9), *Mostrar consejos*
  off, text size 1.0, screen shake on. Start from a dedicated save (copy `user://save_1.json`
  aside first and put it back after: Windows `%APPDATA%\Godot\app_userdata\Darkest Tico\`).
- **Deterministic alternative: Godot's Movie Maker mode.** Any scene or `-s` script can be
  recorded frame by frame at a fixed rate, even on a slow machine:
  `godot --path . --write-movie build/trailer/shot04.avi --fixed-fps 60 --resolution 1920x1080 -s tools/screens/store_shots.gd -- --only 04`
  (MJPEG `.avi`; or `.png` for a numbered sequence). It records everything until the script
  quits, so add a short wait before `_shot` when using it. `build/` is never committed.
- **Dev menu** (debug builds, the DEV button or F12 in the town): *Plata infinita*, the next week,
  +1 resolución, to set up a mid-campaign town quickly. Hide the DEV button in the shot (a release
  build has none; `store_shots.gd` hides it).
- **Sound:** record the game's sounds on their own track. There is no music in the game yet: use a
  licensed or CC0 track (marimba or guitar, slow, minor key) and credit it in the description.
- Cut on actions (a hit landing, a door opening), never mid-word in the log.

## Shots

| # | Time | Scene | What to capture | Setup / how | Text on screen |
|---|---|---|---|---|---|
| 1 | 0:00–0:04 | Title screen | Slow push-in (in the edit) on the title art, the menu fading in | Start the game fresh; the title screen as it opens | — |
| 2 | 0:04–0:09 | *Diario del abuelo* (the grandfather's letter) | The letter's first lines, read slowly | Town → *Diario*, open *Carta del abuelo* | ES: «En la bodega hay cosas que no se venden y puertas que no se abren.» / EN subtitle |
| 3 | 0:09–0:13 | The town at night | Pan across the buildings; hover the Feria's cart and the bus so they light up | Week 5+, 4+ heroes; mouse over `feria`, then `terminal` | "Herede la hacienda." / "Inherit the hacienda." |
| 4 | 0:13–0:17 | Terminal de Buses | Hiring two recruits, their portraits sliding into the roster | Terminal page with a full recruit list | "Arme su cuadrilla." / "Hire your crew." |
| 5 | 0:17–0:20 | Taller or Feria Nocturna | Dragging a machete onto a hero; a cursed trinket's card on hover | Feria page with the cursed trinket on the stall (`store_shots.gd` 07 state) | — |
| 6 | 0:20–0:24 | Expedition map, Bosque Nuboso | The party walking two rooms; the candle bar dropping a tier | Start Bosque; walk two rooms, *Apagar la candela* once | "Baje con una candela." / "Go down with a candle." |
| 7 | 0:24–0:29 | A full fight (4 vs 4) | A skill landing with a crit, damage numbers, a status icon appearing | Bosque fight with La Llorona / Viejo del Monte (shot 04's room); combat speed ×0.75 | — |
| 8 | 0:29–0:33 | Stress | A hero hitting 100 stress: the Quebranto banner (*Paranoia*) or a Virtud | Raise one hero's stress near 100 with the dev menu or darkness; take a crit | "El estrés pesa." / "Stress weighs." |
| 9 | 0:33–0:37 | Al Borde | A hero at 0 PV surviving a death roll; then a heal | Low-HP hero in front against a boss | — |
| 10 | 0:37–0:41 | Curio / trap | *Ropero del luto* (or *Árbol de los zapatos*): pressing *Examinar*, the result card | Pueblo Fantasma or Bosque curio room | — |
| 11 | 0:41–0:47 | Bosses montage | Three 1.5 s cuts: La Campanera Sin Rostro, El Capataz de Ceniza, El Herrero del Cráter, each on their first turn | Start each region's boss room (dev save with regions open) | "Cinco regiones. Un pacto." / "Five regions. One pact." |
| 12 | 0:47–0:53 | El Portón del Pacto + logo | The Portón fight (shot 08), cut to black, then the logo and *Wishlist* | Portón run (final arc open); end card = `capsules/library_logo.png` over black | **Darkest Tico** · "Agréguelo a su lista de deseos" / "Wishlist now" |

Total: about 53 s. For a 30 s cut keep shots 1, 3, 6, 7, 8, 11 and 12.

## Notes

- Do not show the ending screen or the final boss's name (*El Pacto del Abuelo*): spoilers.
- Keep the log text readable when it is on screen (≥ 1.5 s) or cut it out of the frame.
- Tone (doc 08): the narration jokes at the pact and the paperwork, never at the heroes.
- Store rules: the first seconds must show gameplay or the title, no long logos; Steam takes the
  first frame as a thumbnail if none is set, so export one from shot 7.
