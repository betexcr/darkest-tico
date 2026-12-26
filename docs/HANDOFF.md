# Handoff Log

Newest entry first. Every agent session ends by adding an entry here (rules: [../AGENTS.md](../AGENTS.md) §3). Backlog and task IDs: [12-phase-plan.md](12-phase-plan.md).

## Template (copy this)

```markdown
## YYYY-MM-DD — <task ID(s)> — <one-line summary>
- **Agent / branch:** <tool + model if known> / `<branch>`
- **Status after session:** <ID: done | review | in-progress | blocked — why>
- **Changed:** <files or areas, one line each>
- **Verified:** <validate_data.py result; Godot smoke/tests result, or "not run — no Godot">
- **Not verified / risks:** <what could be broken>
- **Decisions needed:** <questions for the owner, or "none">
- **Next step:** <one concrete action: task ID + first file to open + what to do>
```

---

## 2026-12-26 (141) — P10-02 to P10-07 — the Sótanos prototype: hear ghosts out and settle their accounts
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/cuentas-pendientes` (from `betomm/blissful-dijkstra-f06pdx` 57f3d40). **In no release:** it becomes 0.9.0 if the owner approves it after the playtest. Don't merge it into the beta line before that.
- **Status after session:** P10-01 to P10-04 done; P10-05, P10-06 and P10-07 review; P10-08 (the playtest, human) is next.
- **Changed:**
  - Rules: `data/accounts.json`, `scripts/domain/accounts.gd`, `listen` / `settle` in `combat_controller.gd`, people and interest in `expedition_state.gd`, save v26 (`records.accounts`, `mission_accounts`), `tools/validate_accounts.py`, fixture `save_v25.json`.
  - Screen: the tenth button (key 0), the ledger over the ghost, how it leaves, the *Cuentas* page of the Archivo, a hint, a Glosario entry, English for all of it.
  - Bots `--ghosts kill|settle|mixed` and `--killed N`; the ghosts part of `tools/telemetry_report.py`; `tools/play_prototype.cmd`; `docs/playtests/p10-playtest-kit.md` and `2026-12-26-p10-06.md`; doc 17 §3.8 (what differs from the first plan).
- **Verified:** 74 tests in seven parts, then the performance test and the smoke expedition alone: 76 of 76 pass on the final code. Validator 0 errors, 2 warnings (press pictures). UI audit at 1280×800, text sizes 1.0 and 1.3, Spanish with the gamepad's prompts and English: its one finding (a lone "0" in Controles) is fixed. Hearing and settling with the keyboard and with a gamepad alone are in `tests/test_accounts.gd`. 80 whole campaigns per bot.
- **Not verified / risks:** no person has played it. The mixed bot clears 54 ± 3% at Campeón (band 55–70). Settling is quicker than killing in single fights at Aprendiz; whether that makes people always settle is what the playtest has to show. The launcher was checked headless (it uses its own user folder), not by playing.
- **Decided for the owner:** the Mayordomo earns no interest; at Campeón every servant has to be heard; hunted prey and the enemies of class stories have no account; listening holds until the ghost is hurt (doc 17 §3.8).
- **Decisions needed:** may an agent download Godot's official export templates (`tools/build.sh` fetches them) to make a zip for testers with their own PC? Without it, testers play on the owner's PC.
- **Next step:** the owner runs `tools\play_prototype.cmd` and plays a Sótanos hunt, then P10-08 with the kit. After the answers: P10-09 on a yes, or doc 17 §7's table for what to change.

## 2026-12-26 (140) — P8-19, P8-17 — the Pulpería's 36 icons repainted; 0.8.3-beta rebuilt with everything
- **Agent / branch:** Claude Code / `betomm/blissful-dijkstra-f06pdx`, `release/0.8.3-beta` (moved up to the same commit)
- **Status after session:** P8-19 review, P8-17 done (the owner published 0.8.3-beta on 2026-12-26).
- **Changed:**
  - `assets/items/` (36 consumables), `tools/consumable_sketches.py` (new: their drawings, with light and grain so they don't come out as a cartoon), `tools/item_sketches.py`, `tools/art_manifest.json`, `.cursor/rules/stable-diffusion-assets.mdc` step 4.
  - `scripts/expedition/expedition_screen.gd` (`_focus_first_choice`): an event whose first choice can't be taken held the keyboard focus and Enter did nothing. `tests/test_keyboard.gd` checks it.
  - `tests/test_final_arc.gd`: seeds `Dice`, not the global generator.
  - `CHANGELOG.md` `[0.8.3-beta]`: also P8-29, P8-30, P8-31 and P4-04d, which the owner wanted in it.
- **Verified:** doc 14 §2 steps 3 to 6, the numbers are in the changelog's "Verified" line. The first 0.8.3-beta was published for minutes; the owner deleted the release and the tag, its only download was theirs.
- **Not verified / risks:** a person playing the builds; the Pulpería icons seen by the owner in the game.
- **Decisions needed:** the Chamán Bribri's 72 new lines have not been read by a Bribri reader (doc 08 §6). `main` was moved up to the rebuilt 0.8.3-beta (8c1ae0d) with the owner's yes.
- **Next step:** mark P8-19 done if the owner likes the icons in the game. Then P8-18 (the camp skills page focuses no choice for the keyboard).

## 2026-12-26 (139) — P10-01 — design doc: settling ghosts instead of only killing them; the ideas for later in the plan
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P10-01 review (the owner has to read it). New phase P10, all `todo`. No game code or data changed.
- **Changed:** `docs/17-cuentas-pendientes.md` (new), `docs/12-phase-plan.md` (P10-01 to P10-20), `docs/README.md` (index row).
- **Verified:** validator 0 errors, 2 warnings (press pictures). Killing against settling was measured with a throwaway script on `tools/sim_combat.gd`; the tables are in doc 17 §2 and the script is not in the repo.
- **Not verified / risks:** the interest, the list of people and the rewards are first guesses that no sim has tried. The sims use bots that settle every ghost they can. Godot tests not run: only docs changed.
- **Decided for the owner:** the defaults in doc 17 §9. The other ideas are `todo`, each waiting on the task it depends on, so nobody picks one up by accident.
- **Owner decided:** everything audio (P10-19, and with it P4-04b and P4-04c) and hiring an artist (P10-20) come at the very end, after the rest of P10. This replaces the "Then P4-04c" of entry (138).
- **Decisions needed:** the seven questions of doc 17 §9, first of all whether to build the Sótanos prototype.
- **Next step:** nothing in P10 until the owner answers P10-02. Then P10-03 on its own branch, starting with `scripts/domain/telegraph.gd` as the model for `scripts/domain/accounts.gd`. The 0.8.3-beta release goes on as entry (137) says.

## 2026-12-26 (138) — P4-04d — every class has at least 5 lines of its own for every moment
- **Agent / branch:** Claude Code (owner's Windows PC) / `claude/p4-04c-voices-deb270`, with `betomm/blissful-dijkstra-f06pdx` (fde85a0) merged in
- **Status after session:** P4-04d review. P4-04c (voices) `todo`: the owner wanted to see and extend the texts first.
- **Changed:**
  - `data/barks.json`: 1,157 new lines (72 per class, 5 shared), 1,533 in all, 87 per class. New triggers `fight_start` (two enemies or more, not a boss) and `signature` (the skill of `signatures`). `affliction` may be a list.
  - `scripts/domain/barks.gd` (`signature`, lists in `fits`), two calls in `combat_controller.gd`, `check_barks` in `tools/validate_data.py` (5 per class and trigger; `signatures`), `tests/test_barks.gd`, `locale/` (English for all), docs 03, 08, 10, `AGENTS.md`.
  - `CHANGELOG.md`: under `[0.8.3-beta]`, because the owner wants everything of this session in that release.
- **Verified:** validator 0 errors, 2 warnings (press pictures); the 74 tests and the smoke expedition pass, 75 of 75, on the merged code; every line at most 60 characters in both languages, no repeats, `{name}` in both.
- **Not verified / risks:** nobody has read the lines in the game; how often heroes talk now (fight start 40%, signature 35%) is a guess. The release checks of doc 14 §2 have to run again on the merged code.
- **Decided for the owner:** the 6 class lines for a Quebranto are 2 frightened, 2 hopeless and 2 loud, so each fits its Quebranto; nobody speaks at the start of a fight against a single enemy; one signature skill per class (doc 03).
- **Owner decided:** 0.8.3-beta ships with the text and does not wait for the voices.
- **Decisions needed:** the owner reads the lines. The Chamán Bribri has 72 new ones: a Bribri reader has to see them before release (doc 08 §6).
- **Next step:** the session that finishes P8-19 merges this branch into `betomm/blissful-dijkstra-f06pdx` (it already contains fde85a0) before the one rebuild of 0.8.3-beta, and runs doc 14 §2 on the result. Then P4-04c: propose how to make the audio and ask before any download.

## 2026-12-26 (137) — P8-29 — P8-30 and P8-31 go into 0.8.3-beta; the tracker follows a fallen carrier
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-29 done. P8-17 review: 0.8.3-beta is off GitHub (release and tag) until the cloud session rebuilds it with P8-19.
- **Changed:** `GameState.guest_changed` also when a hero falls (`combat_controller._mourn`), and the tracker redraws on the last screen (`expedition_screen._show_end`); a check in `tests/test_resume.gd`. `CHANGELOG.md`: the lines of P8-29, P8-30 and P8-31 are under `[0.8.3-beta]`.
- **Verified:** full suite with random seeds (776250, 898548, 659214, one per part): 74 of 75. `test_perf_budget` failed on a real leak of P8-30 (`detail_card.gd`: a lambda on the `Gamepad` autoload kept every button's card object); fixed, growth 189 → 45 objects of 150, with a check in `tests/test_action_cards.gd`. After that fix `test_perf_budget`, `test_action_cards`, `test_keyboard`, `test_ui` and `test_gamepad` ran again and pass. The new check fails without the fix. Validator 0 errors, 2 warnings (press pictures).
- **Not verified / risks:** performance probe, soak and screenshot diff were not run again with these changes; they belong to the rebuild (doc 14 §2). The screenshot diff will show the fight's action bar and the skill icons.
- **Decided for the owner:** one rebuild with everything, instead of one now and another after the pictures.
- **Decisions needed:** still open: is the Sabanero's tan vest fine, or should it be blue? Repaint `ofrenda_del_viejo` once more for a clear coin?
- **Next step:** finish P8-19, add its line to `[0.8.3-beta]` in the changelog, run doc 14 §2 on the head of this branch, then push it as `release/0.8.3-beta`. The owner tries the Windows zip and publishes.

## 2026-12-26 (136) — P8-30, P8-31 — short cards in a fight, two colours for skills that heal PV and stress
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-30, P8-31 review. P8-29 new (`todo`). P4-04c (voices) runs in its own session and branch, `claude/p4-04c-voices-deb270`.
- **Changed:**
  - `scripts/ui/detail_card.gd` (new): the short card under the button on hover, the whole one with a right click or T. Used by `skill_button.gd` (`set_brief`, `brief_for`) and `inventory_slot.gd` (`set_compact`); drawn with `focus_card.gd`. R3 on the gamepad: short, whole, none (`Gamepad.tips_full`).
  - `expedition_screen.gd`: every action of the bar has a short title and line; new help line; T. `expedition_pad.gd`: "R3 Detalles" in the prompts.
  - Whole skill card: one row per status, the stress a skill costs its hero, and what it does to an enemy no longer in red (`text_card(…, good)`).
  - `skill_icon.gd`: `kind_of(sk)`, half green and half blue; every caller uses it.
  - `data/glossary.json` (new entry "Colores de las habilidades", T and R3), English texts, docs 10, `AGENTS.md`, `CHANGELOG.md`, `tests/test_action_cards.gd`, `tools/screens/action_cards_screenshot.gd`.
- **Verified:** validator 0 errors, 2 warnings (press pictures). Full suite on Windows, three parts: 74 of 75; `test_resume` failed once and passed twice again with the same seed (P8-29, not from this change). The glossary was added after it: `test_action_cards`, `test_combos`, `test_contrast`, `test_glossary`, `test_symbol_font` run again, 5 of 5. Looked at on screen at text sizes 1.0 and 1.3 and at 1280x800 with the gamepad; `ui_audit` there: only the victory screen (P8-16).
- **Not verified / risks:** not looked at in English on screen; nobody played it with a real gamepad. 0.8.3-beta does not have this.
- **Decided for the owner:** the short card goes under the button, over the log; Vacuna de Refuerzo (a blue boost that also heals PV) has both colours too; the side panel's Alforja, the equipment and the status badges keep their usual cards.
- **Decisions needed:** still open: is the Sabanero's tan vest fine, or should it be blue? Repaint `ofrenda_del_viejo` once more for a clear coin?
- **Next step:** the owner tries the cards in a fight. Then P8-15's validator rule (a missing trap or curio picture is an error, `tools/validate_data.py`), P8-29, P8-16, P8-18.

## 2026-12-26 (135) — P8-17 — 0.8.3-beta, the trap and curiosity pictures for the testers
- **Agent / branch:** Claude Code (cloud) / `release/0.8.3-beta`, same commit as `main` and `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-17 review. The draft `v0.8.3-beta` is up, built from c5d66d3.
- **Changed:** version 0.8.3-beta in `project.godot`, `export_presets.cfg`, the bug report form and the press kit; `CHANGELOG.md`; plan (P8-17, P8-18 new; P8-14 notes that 0.8.2-beta was published on 2026-12-26). One bug fix in the game: `scripts/ui/pad_nav.gd`, up and down stay in a scroll box while it has a stop that way (the d-pad skipped the skills on the sheet of a hero wearing only armor; also in 0.8.2-beta). Tests: new `tests/map_walk.gd`; `test_keyboard`, `test_retreat`, `test_ui`, `test_gamepad`, `test_rename`, `test_resume` no longer fail on some random seeds.
- **Verified (doc 14 §2 steps 1–6):** validator 0 errors, 2 warnings (press pictures); 74 of 74 with the fixed seed and with six random seeds each (518 runs, no SCRIPT ERROR); performance probe PASS; soak 48 whole campaigns, 2,625 expeditions, every region at every difficulty, 48 ok; screenshot diff against 0.8.2-beta: 29 of 29 the same; a trap and a curio looked at with text 1.3 at 1280x800. After the probe, the last soak and the screenshots only two test files changed. On GitHub the Linux, Windows and both Mac builds end in `SMOKE PASS`; the Apple-chip job had to be run again twice because GitHub had no machine free (`gh api -X POST …/rerun-failed-jobs`).
- **Not verified / risks:** no real player save was loaded (the save shape is the same as in 0.8.2). `ui_audit --scale 1.3` still finds the victory screen too wide (P8-16). Nobody has played the Mac build on a real Mac.
- **Decided for the owner:** the d-pad fix goes in this release, because doc 14 §2 asks for a clean random-seed run first.
- **Decisions needed:** is the Sabanero's tan vest fine, or should it be blue? Repaint `ofrenda_del_viejo` once more for a clear coin?
- **Next step:** the owner tries the Windows zip (doc 14 §2.8) and presses Publish release. Then P8-15's validator rule, and P8-16 / P8-18.

## 2026-12-26 (134) — P8-15 — the 121 trap and curiosity pictures are painted
- **Agent / branch:** Claude Code (cloud, CPU) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-15 in-progress: every picture is in; the validator rule and the owner's look in the game are left.
- **Changed:**
  - `assets/curios/` (87) and `assets/traps/` (34): 640×360 with metadata, painted like the town events. The first 20 looked like cartoons, the owner sent them back, and all 121 were painted again in the new way.
  - `tools/scene_sketches.py` (new): one rough drawing per picture. `tools/sd_local.py`: new entry keys `outline`, `outline_end`, `subject_weight` (ControlNet scribble plus a heavier subject). `tools/art_manifest.json`: subject, seed, strength and negative of the 121.
  - `.cursor/rules/stable-diffusion-assets.mdc` step 5: how to add a scene.
- **Verified:** every picture looked at next to its Spanish text, 50 of them painted again for it and five more on the owner's word; size, seed and prompt of the 121 checked against the manifest by script; validator 0 errors, 2 warnings (press pictures). Godot 4.7.2 import without errors; full suite 74 of 74 (three parts at once, seed 1); `ui_audit` at text size 1.0, 1280x720: 0 findings, `event_curio` and `event_trap` looked at with the real pictures.
- **Not verified / risks:** on screen only two of the 121 were looked at in the game itself, the rest on contact sheets; not at text size 1.3 nor 1280x800 with the real pictures. Drawn with `--bf16`: without it the same seed gives a slightly different picture.
- **Repainted on the owner's word:** the five weakest, from new drawings: `rebozo_en_la_quebrada`, `ofrenda_del_viejo`, `relicario_poseido`, `lazo_escondido`, `pared_de_bahareque`. The full suite ran before these five; after them the import and `test_expedition_systems`, `test_ui` ran again, 2 of 2. In `ofrenda_del_viejo` the coin is only a silver glint.
- **Decided for the owner:** no picture shows a red cross or readable text; the abuelo wears the same hat and grey mustache in `retrato_del_abuelo` and `vision_del_abuelo`.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue?
- **Next step:** make a missing trap or curio picture an error in `tools/validate_data.py` (the curios and traps loops, as town events do), then the owner looks at them in the game. To repaint one: change its entry, `sd_local.py --bf16 --only curio_<id> --try-seeds 3 --preview-dir <dir>`, copy the pick with its metadata and set its `seed`. After that P8-16.

## 2026-12-25 (133) — P8-15 — the event panel shows a picture; the 121 pictures are being drawn
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-15 in-progress: the screen is done, a cloud session draws the pictures on this same branch. P8-16 new (`todo`).
- **Changed:**
  - `tools/art_manifest.json`: 121 prompts, `curio_<id>` (87) and `trap_<id>` (34).
  - `expedition_screen.tscn` / `.gd`: `_open_event(title, text, picture)`; the picture stands at the left of the text and the panel grows toward the empty side of the stage, its text column widening with the text size. No picture or no file: the plain panel, as before. Paths from `TrapRules.image_path` and `GameState.curio_image_path`.
  - The trap text used a line break inside the string, which a Windows checkout doubled; it is `\n` now, same translation key.
  - `tools/ui_audit.gd` opens the fullest curio and a trap; `tests/test_expedition_systems.gd` checks the picture; docs 07 §5.2, `AGENTS.md`, `CHANGELOG.md`, `locale/` (line references only).
- **Verified:** full suite 74 of 74 on Windows (three parts at once); validator 0 errors, 123 warnings (121 of them the pictures not drawn yet); `ui_audit` with town-event pictures as stand-ins at text sizes 1.0, 1.15 and 1.3, 1280x720 and 1280x800, Spanish and English: nothing on the event panel.
- **Not verified / risks:** the real pictures on screen.
- **Decided for the owner:** the picture is on the event panel only, not on the result card that follows.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue?
- **Next step:** when every picture is in, make a missing one an error in `tools/validate_data.py` (the curios and traps loops, as town events do), run `ui_audit.gd -- --shots <dir>` and look at `event_curio` / `event_trap`, then the owner looks at them in the game. After that P8-16.

## 2026-12-25 (132) — P8-14 — 0.8.2-beta, the new item icons for the testers
- **Agent / branch:** Claude Code (cloud) / `release/0.8.2-beta`, same commit as `main` and `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-14 review. The draft `v0.8.2-beta` is up, built from 8e369c9.
- **Changed:** version 0.8.2-beta in `project.godot`, `export_presets.cfg`, the bug report form and the press kit; `CHANGELOG.md`; plan (P8-14 new; P8-12 notes that 0.8.1-beta was published on 2026-12-25).
- **Verified (doc 14 §2 steps 1–6):** validator 0 errors, 2 warnings (press pictures); 74 of 74 with the fixed seed and 74 of 74 with random ones (308714, 205134, 432427, one per part); performance probe PASS; soak 24 whole campaigns, 1,312 expeditions, every region at every difficulty, 24 ok, no SCRIPT ERROR; screenshot diff against 0.8.1-beta: only the Taller (2.67%) and the Feria (1.57%) changed, both looked at, both are the new icons. On GitHub the Linux, Windows and both Mac builds end in `SMOKE PASS`; the Apple-chip job had to be run again because GitHub had no machine free (`gh api -X POST …/rerun-failed-jobs`).
- **Not verified / risks:** no real player save was loaded (none here; the save shape is the same as in 0.8.1). Nobody has played the Mac build on a real Mac.
- **Decided for the owner:** none. The owner asked to move `release/0.8.1-beta` to `main`; 0.8.1-beta was already published, so they agreed to a new number.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue?
- **Next step:** the owner tries the Windows zip (doc 14 §2.8) and presses Publish release. Then the press key art, as entry 127 says.

## 2026-12-25 (131) — P8-08, P8-13 — every armor, weapon and accessory icon shows the right object
- **Agent / branch:** Claude Code (cloud, CPU) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-08, P8-13 review.
- **Changed:**
  - `assets/items`: 144 icons redrawn: the 37 armors that showed people (P8-08), then 41 weapons, 63 accessories and the other 3 armors (P8-13, which the owner asked for on seeing the first ones). One whole object on the same dark wall; clothes and what has a cord hang on the iron hook.
  - Each icon is painted over its own rough drawing: 37 clothes in `tools/item_sketches.py`, 41 in the new `tools/weapon_sketches.py`, 66 in the new `tools/accessory_sketches.py`. `tools/art_manifest.json` has the drawing, strength, seed, prompt and brightness of each.
  - `tools/sd_local.py`: reads the three files; `--try-seeds` also keeps each try at 512 px; the metadata says `precision`. `.cursor/rules/stable-diffusion-assets.mdc` step 4 tells how to add an icon. `CHANGELOG.md` under `[Sin publicar]`.
- **Verified:** every pick looked at large and all of them at icon size; size, metadata, seed and prompt of the 144 checked against the manifest by script; validator 0 errors, 2 warnings (press pictures). Godot 4.7.2 import and full suite 74 of 74 (three parts at once); after that one icon changed (Expediente de don Rafael): import and `test_hub`, `test_ui`, `test_ui_audit`, `test_trinkets` run again, 4 of 4. The Taller looked at in a real screenshot (`tools/ui_audit.gd --shots`): the 12 icons on its stock read well.
- **Not verified / risks:** the accessories have not been looked at in the Feria or on a hero sheet. The icons were drawn with `--bf16`: without it the same seed gives a slightly different picture.
- **Decided for the owner:**
  - The new icons are brighter and more colourful than the old ones, so that the object reads at 128 px. Brightness is set per icon (`post`).
  - 20 accessories stay as they were (radio, keys, horseshoe, two cowbells, ace, nail, Chispa's spur, domino, chalk, school bell, bulb, cartridge, paintbrush, splinter, mint, knotted rope, marimba mallet, gourd, map): they already came from a rough drawing and show the right thing.
  - Traje de mascarada is the gown only, without the giant head: a face would read as a person. The Medallita de la Negrita shows a crowned little statue with no features.
  - Expediente de don Rafael has a blue stamp, not a red cross: that emblem is protected and games have been asked to remove it.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue? P6-25: the zompopas portrait is still the old one.
- **Merged:** into `main` on the owner's word (2026-12-25, fast-forward). `release/0.8.1-beta` was not touched, so its draft does not have these icons.
- **Next step:** the owner looks at the icons in the Taller, the Feria and a hero sheet. An icon to change: edit its drawing in the sketch file, then `sd_local.py --bf16 --only item_<id> --try-seeds 3 --preview-dir <dir>`, copy the pick with its metadata and set its `seed`. Then the press key art, as entry 127 says (`--only press_key_art press_capsule_tall --try-seeds 4`).

## 2026-12-24 (130) — P8-12 — the 0.8.1-beta draft rebuilt with the new poses and the symbol font
- **Agent / branch:** Claude Code (owner's Windows PC) / `release/0.8.1-beta` (8791730, what the draft holds); this entry is on `betomm/blissful-dijkstra-f06pdx`, because a push to the release branch rebuilds the draft.
- **Status after session:** P8-12, P8-11, P6-21, P6-22, P6-23, P6-25 review.
- **Changed:** `betomm/blissful-dijkstra-f06pdx` merged into `main` (b6b1fb4) and `release/0.8.1-beta` moved up to it, both on the owner's word. `CHANGELOG.md`: the unreleased lines went into 0.8.1-beta, dated 2026-12-24; that commit is not in `main` yet.
- **Verified:** full suite 74 of 74 on Windows (three parts at once), `test_symbol_font` included; validator 0 errors, 2 warnings (press pictures). GitHub: checks pass; the Windows, Linux and both Mac builds end in `SMOKE PASS`; the draft holds the three downloads and the new notes.
- **Not verified / risks:** nobody has looked at the symbols on Windows by eye, nor played the Mac build on a real Mac. Not run: `--long`, `--seed random`, the screenshot diff and the soak of doc 14 §2.
- **Decided for the owner:** the number stays 0.8.1-beta, since it was never published.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue? P6-25: the zompopas portrait is still the old one.
- **Next step:** the owner opens the Windows zip of the draft (doc 14 §2.8), merges this branch into `main` (changelog and this entry) and publishes. Then an agent takes P8-08's 37 armor icons and the press key art, as entry 127 says, not on the owner's PC (entry 128).

## 2026-12-24 (129) — P6-22, P6-23, P6-25 — the last five hero poses are redrawn
- **Agent / branch:** Claude Code (cloud, CPU) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-22, P6-23, P6-25 review.
- **Changed:**
  - Sprites: `cafetalera` dead (seed 5405), `artesano_sarchi_f` dead (5411), `cafetalera_m` hurt (5420) and ailment (5423), `pescador_pacifico_f` hurt (5433). Face pass on the last three; none on the dead poses.
  - By hand, alpha only, noted as `touch_up` in the metadata: a draped cloth under the Cafetalero's hands (ailment) cut out, faint background smears cleared on all but the Cafetalera's.
  - `tools/art_manifest.json`: settings and seeds of the five; own skeletons for the Artesana (dead, so the boots stay in the picture), the Cafetalero and the Pescadora.
  - `tools/sd_sprites.py`: `--cpu-bf16` (2 to 3 minutes a picture instead of 6 on a CPU with AMX; the metadata says `precision`), and `redo_reference_erase` in the manifest: boxes blanked out of the idle reference, because its props came back as a tail or a floating pan.
- **Verified:** every try looked at next to idle; faces before and after; validator 0 errors, 2 warnings (press pictures); Godot 4.7.2 import and full suite 74 of 74 (three parts at once).
- **Not verified / risks:** nobody has seen the five poses in a fight. The five were drawn with `--cpu-bf16`: without it the same seed gives a slightly different picture. The `touch_up` steps are not repeated by the tools: running `sd_sprites.py --force` on these poses brings the cloth and smears back.
- **Decided for the owner:** the Pescadora keeps the dark red leggings of her idle pose, not black trousers. The Cafetalera wears a plain closed work blouse when dead, not the off-shoulder one of idle. No basket, whisk or pan in the redrawn poses.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue? P6-25: the zompopas portrait is still the old one (no try showed ants).
- **Next step:** the owner looks at P6-22, P6-23 and P6-25 in a fight, and says whether to merge this branch into `main`. Then an agent takes P8-08's 37 armor icons and the press key art, as entry 127 says (`sd_local.py`, one process at a time).

## 2026-12-24 (128) — P6-22, P6-23 — art tools ready for the last five poses; the drawing moves to the cloud
- **Agent / branch:** Claude Code (owner's Windows PC) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-22, P6-23, P6-25 in-progress. No sprite changed in this session.
- **Changed:** `tools/sd_sprites.py`: `--states` redraws only the states asked for; a raw sheet missing from `tools/.sprite_cache/` is rebuilt from the committed poses (`sheet_from_sprites`), so the whole sheet need not be drawn again; the weapon model is not loaded when no weapon is drawn; `fit_small_gpu` keeps one model at a time on cards under 8 GB. `sd_sprites.py`, `sd_local.py`: cuDNN off on GTX 16xx cards (half precision gave black pictures). `sd_faces.py`: uses the fp16 files. `tools/art_manifest.json`: the five poses are drawn from pose + idle reference (`redo_modes: txt`), plain work clothes and `redo_ref_scale` 0.4 for the Cafetalera's dead pose.
- **Verified:** one trial of `cafetalera` dead (seed 5405) on the GPU: right style and clothes, but a second hat and a floating basket, so not kept. The rebuilt sheets are the size and layout the tool expects. Validator 0 errors, 2 warnings (press pictures).
- **Not verified / risks:** `fit_small_gpu` and the new `redo_ref_scale` have not drawn a picture yet. The owner's PC blue-screened (0x50, Ntfs.sys) as the batch started; its C: drive had logged resets for weeks. Don't draw on that PC until the owner says so. Godot tests not run: no game file changed.
- **Decided for the owner:** none.
- **Decisions needed:** still open from 127: is the Sabanero's tan vest fine, or should it be blue?
- **Next step:** in the cloud, one Stable Diffusion process at a time: `sd_sprites.py --only cafetalera artesano_sarchi_f --states dead --force --redo-tries 5 --preview-dir <dir>`, the same with `--only cafetalera_m pescador_pacifico_f --states hurt` and `--only cafetalera_m --states ailment`. Look at every try, copy each pick with its metadata, set `redo_seeds`, then `sd_faces.py --only <id> --states hurt ailment` (never `dead`). Then P8-08's armor icons and the press key art, as entry 127 says.

## 2026-12-23 (127) — P8-11, P6-21/23 — bundled symbols; Pistera and Sabanero sprites
- **Agent / branch:** Claude Code / `betomm/blissful-dijkstra-f06pdx` (sprites merged into `main` at b249b41 on the owner's word; P8-11 is not in `main` yet)
- **Status after session:** P8-11 review. P6-21, P6-22, P6-23, P6-25, P8-08 still open: the art queue is running.
- **Changed:** `assets/fonts/tico_symbols.ttf` + licence, `tools/build_symbol_font.py`, `ui_theme.gd` `add_symbols()`, `tooltip_styler.gd`, credits in `settings_card.gd`, export presets (ship the licence), `tests/test_symbol_font.gd`, English for two texts. Pistera redrawn with black hair; Sabanero redrawn without horses; face pass on both.
- **Verified:** full suite 74 of 74 (three shards); validator 0 errors, 2 warnings (press pictures). Symbols rendered on Linux with system fonts switched off.
- **Not verified / risks:** the symbols on Windows and Mac. No exported build was made. The Sabanero's vest is tan in four of his poses and blue denim in his portrait: twelve redraws all came out tan.
- **Decided for the owner:** symbols come from DejaVu Sans regular, not bold (₡ reads better at small sizes). The P7-07 retune this branch had pending is dropped: P9-98 rebalanced every tier.
- **Decisions needed:** is the Sabanero's tan vest fine, or should it be recoloured blue?
- **Next step:** art, one Stable Diffusion process at a time. For each of pistero_motocross (attack), cafetalera (attack, hurt), cafetalera_m (ailment, hurt), artesano_sarchi_f (dead), pescador_pacifico_f (hurt): `sd_sprites.py --only <id> --states <s> --force --redo-tries 3 --preview-dir <dir>` (needs the raw sheet in `tools/.sprite_cache/`; without it run `--only <id> --force` first and restore the good poses with git), copy the pick with its metadata, set `redo_seeds`, then `sd_faces.py --only <id> --states <s>` (never `dead`). Then the 37 armor icons (P8-08: manifest entries with "hanging on an iron hook", `sd_local.py --force --only …`) and the press key art (`--only press_key_art press_capsule_tall --try-seeds 4`).

## 2026-12-23 (126) — P8-12 — 0.8.1-beta, with a Mac build
- **Agent / branch:** Claude Code / `release/0.8.1-beta` (from `main` 2f2a6b3)
- **Status after session:** P8-12 review.
- **Changed:** `export_presets.cfg` (macOS preset), `tools/build.sh`, `.github/workflows/release.yml` (`macos-smoke` on an Apple-chip and an Intel machine), `tools/release_notes.py` (steps for Mac), `project.godot` (0.8.1-beta, `import_etc2_astc`), `CHANGELOG.md`, docs 10 and 14, press kit, `AGENTS.md`, comment in `campaign_save.gd`.
- **Verified:** validator 0 errors, 2 warnings (press pictures); full suite on Windows 73 of 73; `-- --smoke` in the editor. On GitHub: the Linux, Windows and Mac builds end in `SMOKE PASS`; the Mac one also in a window (Apple chip with Metal; Intel with OpenGL) and with a valid signature. Turning `import_etc2_astc` on imports no picture again.
- **Not verified / risks:** nobody has played the Mac build on a real Mac, nor Vulkan on an Intel one (GitHub's Intel machine can't run any Godot project with Vulkan, doc 10). Not run: `--long`, `--seed random`, the screenshot diff and the soak of doc 14 §2; no real 0.8.0 player save was loaded (the v24 fixture was).
- **Decided for the owner:** none. The owner chose the number 0.8.1 (doc 14 §1.1 would say 0.9.0 for this many features).
- **Save version:** v25 closes when 0.8.1-beta is published. The next new saved key makes v26, with `save_v25.json` first.
- **Merged and rebuilt:** the branch was merged into `main` on top of entry 125 (70345d0). The owner then asked for a rebuild with what `main` had gained: P9-98, P9-98b and the last pictures are in 0.8.1-beta, their changelog lines are in its section, and the note about missing pictures is gone.
- **Decisions needed:** none.
- **Next step:** the owner tries the Windows zip of the draft (doc 14 §2.8) and merges this last commit into `main` and presses Publish release. Then P9-99 and P8-11 as entry 125 says.

## 2026-12-23 (125) — P9 — every picture in; P9 is built
- **Agent / branch:** Claude Code / `betomm/kind-shannon-q7eqk0` (and `main`)
- **Status after session:** every P9 task is `done` or `review`; only P9-99 (the owner's sign-off) is `todo`. P9-41, P9-50 and P9-51 have all their portraits and icons.
- **Changed:** the last P9 pictures; `tools/item_sketches.py` (rough drawings of objects the model gets wrong) and `"sketch"` / `"sketch_strength"` in `tools/art_manifest.json`, which `tools/sd_local.py` paints over; `tools/art_queue.txt` removed (empty); the two press pictures (`press_key_art`, `press_capsule_tall`) still wait for the owner's key art pick, so the validator warns about them.
- **Verified:** suite 73 of 73 on the final code (1bfd68e; only pictures, their metadata, art tools and docs changed after it); validator 0 errors.
- **Not verified / risks:** nobody has played the new missions, class stories, Otra vuelta, El Pozo or the new difficulty by hand; effects and weather on a real graphics card; a real gamepad and a real Steam Deck (docs/playtests/2026-12-22-p9-91-steam-deck.md).
- **Decisions needed:** none to keep going. Before a release: a Bribri reader for the Chamán's story and lines; a fluent English reader (P9-90d, least sure lines in handoff 121); the owner's read of the new Spanish texts.
- **Next step:** P9-99: the owner plays; then P8-11 (bundled symbol font) is the next `todo` an agent can take.

## 2026-12-23 (124) — P9-98b — Campeón encargos
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-98b done.
- **P9-98b:**
  Changed: data/missions.json, scripts/domain/missions.gd, scripts/state/mission_state.gd, tools/validate_data.py, tests/test_missions.gd, docs 01 §5.2 and §6.1, 04 §2.1, 13 §3.9, docs/playtests/2026-12-23-p9-98.md.
  Verified:
  - ×1.2, ×1.25 and ×1.3 with the parties that arrive (table in the report). ×1.25 takes the long one to 63% and 93% of a boss hunt, so the smaller factor stays.
  - 80 whole campaigns: Aprendiz 90 ± 1, Veterano 73 ± 3, Campeón 61 ± 3 (66 before); median 45 weeks to the ending (43 in the last run, 46 in the last four together); 75 of 80 finished; deaths per expedition 0.045, as before.
  - Suite 73 of 73; validator 0 errors.
  Not verified: nobody has played it. Tired parties: the bot takes short encargos on Campeón when its party is stressed, and there it now clears 29 of 47 (28 of 29 before).
  Decided for the owner:
  - One factor for the three lengths, and the smaller of the two that fit.
  - Short encargos on Campeón are no longer a free week for a tired party. If they should be, give `corta` its own softer factor.
- **Next step:** Draw the ids of tools/art_queue.txt (look at each one before committing); then the last full suite and the owner's checks (P9-99).

## 2026-12-23 (123) — P9-98 — balance pass over all of P9
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-98 review.
- **P9-98:**
  Changed: data/progression.json, data/regions/*.json, data/enemies.json (La Campanera), data/modifiers.json, tools/playtest_campaign.gd, tools/sim_policy.gd, tools/mission_report.py, docs 01 §6.1, 04, 05 §1.5 and §4, 09 §11, 10.
  Verified:
  - Whole campaigns, before (54) and after (80): Aprendiz 90 → 88 ± 1, Veterano 96 → 75 ± 3, Campeón 92 → 66 ± 3. Weeks to the ending, median 35 → 43 (7 of 80 not finished in 90 weeks). Deaths per expedition 0.03 → 0.05. Colones in week 24, median 13,899 → 11,176.
  - Parties that arrive, boss hunts: Veterano 72 ± 2, Campeón 57 ± 3; 8 or more weeks later 75 ± 2 and 68 ± 4.
  - The four-path party that cleared Campeón 96% now clears 57–70% (94.5% in the Sótanos).
  - Pozo: median 8 floors, unchanged. Condena 0 / 10: 77 / 41% (78 / 53 on the old numbers). El Mico Malo: 98.7% won, like the other elites. Escama de don Pargo: +2 to +4.
  - Suite 73 of 73; validator 0 errors.
  Not verified: no person has played it. After the last campaign run Bosque Veterano went down 1% and Difuntos from +8% to +5%; the first was then played from checkpoints and in the 10-seed soak, the second only in the chain sim.
  Decided for the owner:
  - The band is measured on every expedition of whole campaigns, not on the old 8 and 24-week windows.
  - Longer campaigns are the price of the bands. To shorten them, ease Veterano first.
  - Encargos on Campeón were left alone: they clear 92–98% against 63% for bosses, and a long one is worth 134% of a boss hunt. Suggested new task: a difficulty factor for encargos on Campeón, or a softer Campeón boss with stronger ordinary fights.
  - Pisteros are in the weakest Campeón parties (49% of 144): not changed, small sample.
- **Next step:** P9-98b (encargos on Campeón are safer and pay better than bosses); draw the ids of tools/art_queue.txt; then the last full suite and the owner's checks (P9-99).

## 2026-12-23 (122) — P9 — everything pending written down before a usage limit
- **Agent / branch:** Claude Code (orchestrator) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** every P9 task is built and merged except P9-98 (balance, in progress). Open besides it: pictures, P9-90d and P9-99 (people).
- **Changed:** 11 pictures (four infernales, five trinket icons, Don Delfín, Nachito); six prompts rewritten in `tools/art_manifest.json`; `tools/art_queue.txt` (new): the ids still to draw, in order.
- **Verified:** every new picture looked at; validator 0 errors.
- **Not verified / risks:** the rest of the queue (about 5 minutes a picture on this CPU). Missing pictures have fallbacks, so the game runs without them.
- **Decided for the owner (all of it can be changed later):**
  - Pictures: a picture that shows the wrong thing is redrawn, never committed (the monkey as an elf woman, don Pargo as a man, a horseshoe, keys and a radio nobody would recognise, a young Doña Zobeida). One that is only plain stays until its redraw (the haunted stove, the well with castles). The Bailarín de Cascos keeps his dress shoes: the hooves are in his name and text.
  - Balance (P9-98): whole campaigns decide the owner's bands, not random parties; the enemy side goes up, no path or class skill comes down; a campaign may take about 45 weeks instead of 36–42.
  - The Pueblo's Campanera calls one Ánimas at a time, two in all, and rings every 4 rounds: that stress, not one attack, was why the Campeón boss there was cleared 2 of 26 times.
  - Long missions: +1 Reliquia and an item 75% of the time. Long scouting stays level with boss hunts (three random encargos a week, so nobody can farm it).
  - Otra vuelta gives only the record; signing no clause is allowed. A fall in El Pozo loses the bank, not what fights gave.
  - The loophole of quitting in mid-fight stays: the fight starts again with the same dice, so nobody gains by it.
- **Decisions needed:** none to go on. People have to check: the Chamán's quest and lines (a Bribri reader, before release), the English (P9-90d), a real gamepad and a real Steam Deck, the texts, the town's look, and P9-99.
- **Next step:** P9-98: finish the tuning with the steps in `docs/playtests/2026-12-23-p9-98.md` (interim work on this branch). Pictures: draw the ids of `tools/art_queue.txt`, look at each one, commit it and take its line out. Then the full suite and P9-99.

## 2026-12-23 (121) — P9-90e — English for all the new texts
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-90e done.
- **P9-90e:**
  - Changed: `locale/`, `docs/16-english-glossary.md` §12, `docs/12-phase-plan.md` (P9-90e), `scripts/domain/class_quests.gd`, `scripts/state/quest_state.gd`, `scripts/ui/quest_card.gd`, `scripts/ui/shop_slot.gd`, `tests/test_class_quests.gd`.
  - Verified: full suite 73 of 73; `check_translation.py` 0 untranslated, 0 broken; `validate_data.py` 0 errors, 64 warnings (art to come). `tools/ui_audit.gd --lang en` at 1.0 and 1.3: 84 screens, 0 findings; the same at `--size 1280x800 --pad`: 84 screens, 0 findings. Its "looks Spanish" texts are names and kept words. Screenshots looked at: mission board, resident conversations, quest cards and rooms of eight stories, path box, Archive tabs, Glossary, Controls, expedition menu, a fight with an announced attack, the clauses card, the ending, the Well (board, floor, landing, victory).
  - Not verified: no fluent human reader yet (P9-90d); no Bribri reader for the shaman's lines and story; not every quest room and resident answer was seen on screen in English.
  - Decided for the owner: Condena = "Sentence" (the notaries' word); "mae" stays only with the Techie; the Teacher's misspelled notes are misspelled in English too; statuses are lower case inside a sentence.
  - At text size 1.3 the roster's warning ("not on Apprentice") is cut, by design (the tooltip has it).
  ### For the fluent reader (P9-90d), least sure first
  - Bribri Shaman, all lines and "The Boundary Stakes": wants a Bribri reader too. Kept plain and calm, no ceremony added.
  - Rural Teacher: Cirilo's "my mama makes me muffins" (mi mamá me mima), "Mmm for mañana", the misspelled notes ("COME TEECHER", "a long reesess").
  - Wise Abuela: "One, Two, Three on Nachito" (hide and seek; calling somebody safe).
  - Techie: "Critical in production, mae!" and "mae" in general.
  - Hero lines: "Run for it! Debtors and children first!" (Sálvese quien deba); "Born to be a tamal? Heaven sends down the leaves."
  - Medic: the drugstore's "NO CREDIT, NOT EVEN TO THE DEAD", with "NOT EVEN" crossed out and "ONLY" written.
  - Danilo: radio talk ("Copy, Víquez"). Doña Zulay: her loudspeaker voice.
  - Gate epitaph: "Got as far as the Gate, and nothing got past {him|her}."
  - Names: The Underslept Colossus, The Wicked Monkey, Front Man of the Pact, Notarized Good Health, Collections from Beyond, Marked for the Machete, Dizzy Bull, Seven Seconds and Change, "I'll Walk, Thanks" (the Segua achievement).
  - Sabanero: the duel of bombas ("melody" / "smell of me").
  - Clauses and Sentence: Reduced Per Diem, Extended Validity, Notice Served by Night; "Another round" also sounds like a drink, which was kept on purpose.
- **Next step:** P9-98 (balance) is running in p9/balance; the pictures arrive from the art queue; then the last full suite and the owner's checks (P9-99).

## 2026-12-23 (120) — P9-10e — mission balance and the bot that plays missions
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-10e review.
- **P9-10e:**
  **Changed:** the files above, `tools/playtest_campaign.gd`, `scripts/state/mission_state.gd` (`prey.escapes`), `tests/test_missions.gd`, `tools/playtest_campaign.gd` now creates its mission side in `_new_campaign`, for `tools/sim_descent.gd`; `--fast` is accepted and ignored (nothing is drawn unless `--real-ui`), docs 01 §5, 04 §2.1, 09 §10, 10, `docs/playtests/2026-12-22-p9-10e.md` (one command per tier for P9-98). No combat number and no `balance.json` key changed.
  **Verified** (final data, bot merged with P7-07's rested-party and healer rules): 1,760 expeditions on the full route, 960 on the direct one. Worth against the boss hunt (Aprendiz / Veterano / Campeón): corta 57 / 55 / 72%, media 77 / 74 / 93%, larga 112 / 102 / 119%. Cleared: 100 / 100 / 97%, 99 / 99 / 92%, 97 / 96 / 78%; boss hunts 95 / 97 / 58%. The same mission every week for 24 weeks earned fewer colones than bosses in all five cases tried; counting Reliquias, long scouting comes level (7,700 ± 1,000 against 7,100 ± 1,100). 20 mixed and 20 boss-only campaigns, all finished: median 42 against 36 weeks, 5,027 ± 418 against 4,600 ± 316 ₡ a week, 0.06 against 0.02 deaths per expedition, no stuck expedition. Suite on the final merge: 73 of 73; validator 0 errors.
  **Not verified:** no human playtest. A single type × length cell has 30 runs (about ±10 points on its clear rate). How much missions delay the ending is not settled (an older bot gave 34 against 34 weeks). The bot does not play personal quests. The numbers are from before merging P9-12 and P9-30c (smoke-tested after).
  **For P9-98:** the Pueblo Fantasma's Campeón boss hunt was cleared 2 of 26 times by parties that had just reached it (50–88% in the other regions); this makes Campeón missions look better against bosses than they are. Long Campeón missions there and in the Ruinas: 50% and 53%.
  **Decided for the owner:** a long mission gives +1 Reliquia (was +2) and an item 75% of the time (was always).
- **Next step:** P9-98 (balance pass over all of P9): start from docs/playtests/2026-12-22-p9-10e.md, section For P9-98. P9-90e (English) is being finished.

## 2026-12-23 (119) — P9-30c — the last six personal quests
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-30c review.
- **P9-30c:**
  - Changed: data, manifest, docs 03 and 13 §3.10, `mission_state.gd` (`guest_picture`, `guest_walk_label`), `mission_flow.gd`, `expedition_screen.gd`, `i18n.gd` + `extract_strings.py` (`walk_label`).
  - Verified: full suite 70 of 70 on the merged branch; after it only the numbers of the Pescador's two accessories changed, checked with the related tests; `test_class_quests` (16 quests, 8 seeds, both endings, both sexes); `test_quest_resume` closes the game at the final choice of all 32 endings; every room looked at on screen at text size 1.3. Accessories: 200 chains per item and region, as in P9-30a: averages over both regions from −4.0 (Jícara para el cacao) to +5.9 points (Escama de don Pargo, two seeds) of the reference mean, about 3 points of noise each. The Pescador's two came out at +8.3 and +10.8 and were trimmed (now +5.9 and +3.0 over two seeds); the Escama still reads +9 to +12 in the bosque alone.
  - Not verified: a human playing one from start to end; the real icons and portraits; the texts are not in English yet.
  - Decided for the owner:
    - *Las estacas*: sixty years ago the hacienda moved its boundary stakes and the abuelo signed without asking (in line with his notebooks). No ceremony is shown or invented, the cacao is only a drink that is shared, and at the end the community asks the party what it will keep to. This adds a fault of the abuelo's to the story.
    - In the Cazadora's story one ending puts an old, hurt wildcat to sleep with one shot. Nothing is shown.
- **Next step:** P9-10e and P9-90e are being finished; then P9-98 (balance).

## 2026-12-23 (118) — P9-12a, P9-12b — Otra vuelta and El Pozo sin Fondo
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-12a done; P9-12b done.
- **P9-12a:**
  - Changed: new `data/clauses.json`, `scripts/domain/clauses.gd`, `scripts/ui/round_card.gd`, `tests/test_clauses.gd`, `tools/screens/after_screenshot.gd`; save key `clauses` (v25, none by default); Records keys `wins` and `round_open`; validator `check_clauses`; bot option `--clauses`.
  - Verified: whole suite 73 of 73 on the merged code (fab905c), validator 0 errors; `tests/test_clauses.gd` (every clause's effect, an older won save, three slots taken, the ending recorded, no resident, personal quest, memento or saved run left over from the old campaign). Bot, Aprendiz, 5 campaigns × 20 weeks per seed: objective reached 87% / 69% / 50% / 37% / 35% at Condena 0 / 5 / 10 / 15 / 20 (3 seeds; 2 for 10 and 20), deaths per campaign 0.9 / 2.4 / 1.9 / 3.6 / 6.3. The last step is within the noise in missions reached. `docs/playtests/2026-12-22-p9-after.md`
  - Not verified: a whole Otra vuelta to its ending under clauses (bots played 20 weeks, before the personal quests were merged); the three retuned clauses alone, after their change; the English text; a human playing it.
  - Decided for the owner: "cláusulas" and "Condena" instead of "maldiciones", which is the cursed trinkets' word; signing none is allowed; tutorial hints count as seen in an Otra vuelta; the reward is only the record.
- **P9-12b:**
  - Changed: new `data/descent.json`, `scripts/domain/descent.gd`, `scripts/state/descent_state.gd` (a GameState layer between `quest_state.gd` and `campaign_save.gd`; the chain is now nine scripts), `scripts/expedition/descent_flow.gd`, `tests/test_descent.gd`, `tools/sim_descent.gd`, `tools/sim_screen.gd`, `tools/screens/pozo_screenshot.gd`; `missions.json` has a `special` list (mission types the week never draws). `playtest_campaign.gd` has `--fast` (nothing drawn, several times faster).
  - Verified: whole suite 73 of 73 on the merged code (fab905c), validator 0 errors; screens looked at at text size 1.0 and 1.3. Bot, going down until they fall, 100 descents each: median floors finished 3 (resolve 0), 5 (resolve 3), 8 (resolve 6); best 5 / 10 / 13. Leaving when somebody is dead, badly hurt or past 100 stress (30 descents each), 10 to 14 of 30 get out with the bank; the rest fall in the middle of a floor. `docs/playtests/2026-12-22-p9-after.md`
  - Not verified: the real pictures (not generated); the English text (locale/ not committed); a human playing it.
  - Saved and resumed (P9-13): quitting on any floor, card or landing comes back to the same place; the run points are `landing` and `floor`, and all of its state is in `GameState.mission` (tested floor by floor).
  - The descent sits above the personal quests in the chain (`quest_state.gd` → `descent_state.gd` → `campaign_save.gd`): a story neither holds it back nor advances in it (tested).
  - Decided for the owner: the bank is lost on a fall, but what fights and curios gave stays, as in every expedition; no Fragmentos down there; it counts as the week's expedition; a floor counts for the mark once its stairs are reached, also if the party falls later.
  - Art queue: `node_bajada` (`assets/map_nodes/bajada.png`, fallback: the curiosity's icon) and `bg_pozo` (`assets/ui_bg/pozo_bg.png`, fallback: the Sótanos).
  - Watch out: `tests/test_gamepad.gd` stops its expedition after 200 s of real time; on a very busy machine a long fight can run past it (seen once here, passed on the rerun and in the suite).
- **Next step:** P9-30c, P9-10e and P9-90e are being finished; then P9-98 (balance).

## 2026-12-23 (117) — P9-81, P9-91 — gamepad and Steam Deck
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-81 review; P9-91 review.
- **P9-81:**
  - Changed: new files above plus pad_nav.gd, pad_glyph.gd, pad_host.gd, focus_card.gd, prompt_bar.gd, controls_card.gd; small hooks in hacienda_hub.gd / .tscn, expedition_screen.gd, archive_card.gd, glossary_card.gd, hint_card.gd, settings_card.gd, skill_button.gd, inventory_slot.gd, equip_slot.gd, town_building.gd. The d-pad code that was in expedition_screen._unhandled_input moved to the host. Doc 10 "Gamepad".
  - Verified: Full suite 71 of 71 on the merged result (personal quests included). test_gamepad plays title → town (all 10 buildings, shop, equip, rename, Archivo, Glosario, Encargos, a resident, pause card) → an expedition (map, events, a whole camp, fights, then "Abandonar expedición"; an earlier version played one to its end) → back in week 2 with joypad events only, and checks on every page that each button can be reached. Screenshots at 1280×720 and at 1280×800 with text size 1.3 looked at (tools/screens/gamepad_screenshot.gd).
  - Not verified: a real gamepad (trigger and stick feel, other brands' button order), web builds.
  - Decided for the owner: Xbox letters for every gamepad; the mouse pointer hides while the pad is in use; the first press on a screen with nothing marked only marks something; the focused control's card opens after 0.3 s and R3 turns them off; Godot has no on-screen keyboard on Windows / Linux, so names are written on a grid of letters.
  - Next step: the owner plays 10 minutes with a real gamepad; the list to try is in docs/playtests/2026-12-22-p9-91-steam-deck.md.
- **P9-91:**
  - Changed: settings.gd, gamepad.gd, map_view.gd, equip_slot.gd, mission_board.gd, tools/ui_audit.gd, tools/ui_audit_lib.gd, tests/test_gamepad.gd, doc 10, docs/playtests/2026-12-22-p9-91-steam-deck.md.
  - Verified: Full suite 71 of 71 on the merged result (personal quests included). Audits: 168 passes, no findings besides the letter heights. The Linux release build made here with the official templates (111 MB), smoke check passed; stopped for 40 s and continued on a 1280×800 window: goes on, clean quit, no lock left.
  - Not verified: anything on the device (Vulkan speed, battery, the real pad, Steam's own exit). Ending the process with SIGTERM leaves the session lock, so if Steam ends games that way the next start shows the "closed badly" card.
  - Decided for the owner: "Muy grande" as the Deck's first text size (at "Normal" most card text has capitals under 9 px).
  - Next step: somebody with a Deck goes through the 10 points of the checklist.
- **Next step:** P9-12, P9-30c, P9-10e and P9-90e are being finished; then P9-98 (balance).

## 2026-12-22 (116) — P9-30a, P9-30b — personal quests: ten of sixteen classes
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-30a review; P9-30b review.
- **P9-30a:**
  - Changed: small hooks in `mission_state.gd` / `missions.gd` (a type's own labels, flavors and notes; fights with exact enemies; `no_carry`, `chase.always`), `game_state.gd` (equip rules, tooltip), `hacienda_hub.gd`, `mission_board.gd`, `hero_card.gd`, `mission_flow.gd`, `expedition_screen.gd` (texts over 260 characters get a wider panel and a slightly smaller font), `campaign_save.gd`, `smoke_check.gd`.
  - Verified: suite 66 of 67 with the merged branch; `test_perf_budget` failed once on load time (title 3.4 s over 3.0 s, machine at load 10 with other agents) and passed on a rerun; 70 of 70 together with P9-30b; `test_class_quests` plays every quest to both endings on 8 seeds, both sexes, plus abandoning, death, dismissal and old saves; every room looked at on screen at text size 1.0 and 1.3. Accessories: 200 chains of 3 fights per item and region (bosque, pueblo fantasma; Campeón, level 6, ranks 4, gear) against reloj del abuelo / collar de lagarto / estampita de San Isidro on the same hero: averages over both regions from −1.2 to +5.4 points of the reference mean (Montador's espuela highest; the largest single reading is Tecnólogo's fusible, +10 in the bosque with seed 1, +2.7 over two seeds and both regions).
  - Not verified: a human playing one from start to end; the real icons; the texts are not in English yet.
  - Decided for the owner: the story is once per hero, not per campaign (two Campesinos may end it differently); a failed try can be repeated 3 full weeks later, as often as needed (`quests.retry_weeks`); death or dismissal ends it, a dismissed hero leaves the memento in the hacienda; if the hero dies but the others finish, they are paid and there is no memento.
- **P9-30b:**
  - Changed: data, manifest, doc 03 table, doc 13 §3.10, `QUEST_CLASSES_PENDING` in `tools/validate_data.py` (six classes left for P9-30c); `tests/test_resume.gd` `_run` split into `_run` and `_tests` so the new test can reuse its helpers and bot.
  - Verified: full suite 70 of 70 on the final merged branch (an earlier run failed only `test_perf_budget`, title load time with the machine at load 12; it passes on both this branch and the main one when rerun); `test_class_quests` (10 quests, 8 seeds, both endings, both sexes); every room looked at on screen at text size 1.3. Accessories: 200 chains per item and region, as in P9-30a: averages over both regions from −4.2 (Campana de recreo) to +6.0 points (Linterna del relevo) of the reference mean; largest single reading +9.3 (Linterna, bosque), about 3 points of noise each. Expediente de don Rafael was −5.9 and got +3 PV (now −0.9).
  - Not verified: a human playing one from start to end; the real icons; the texts are not in English yet.
  - Decided for the owner: in the Pistero's and the Curandero's stories one ending leaves someone believing a kind lie; the game doesn't say which ending is right. The Guachimán's unsigned relief is close in theme to the resident Danilo and his partner Víquez (P9-41): one is about guilt and a logbook, the other about waiting; both kept.
- **Next step:** P9-30c (the last six stories), being written on p9/quests.

## 2026-12-22 (115) — P9-42 — the town changes as you improve it
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-42 review.
- **P9-42:**
  - Changed: see BUILT. Also: the hub has four small hooks (`_look`); `town.json` `clip_right` cuts the Taller's and Cantina's crops where another building begins (the Taller's hover outline no longer has a stray blob on its right); `town_cementerio` left `tools/art_manifest.json` (its tool is `tools/town_cementerio.py`) and `assets/town/fallback/` is gone; `tools/sd_local.py --bf16`; glossary entry `aspecto_pueblo`.
  - Verified: the suite on the merged branch: 67 of 68; the one failure was a wrong pixel probe (the check, not the picture) in the new `test_town_look`, fixed and passing since (run again alone with test_hub, test_keyboard, test_residents, test_glossary). `validate_data.py` 0 errors. Imported pictures with the export settings: 38.6 MB of 60 (the 20 new state crops are 0.9 MB). Looked at every state, mixed, hover, rain and the buying moment at 1280x720 (text 1.0) and at 1920x1080 (text 1.3).
  - Not verified: a real GPU or Windows; English texts of the new strings (locale not regenerated here).
  - Decided for the owner: a new campaign starts with the whole town run-down, with one weak light in every building because all services are open from week 1. Thresholds 25% / 75%. No Stable Diffusion pass over the states: the edited painting kept the composition and looked cleaner. The filler houses never change, so the lit annex beside the Clínica stays lit when the Clínica is in ruins. The title screen keeps the repaired town.
- **Next step:** P9-12, P9-30, P9-10e and P9-81 are being finished; then P9-98 (balance) and the English of the new texts.

## 2026-12-22 (114) — P9-13 — an expedition in progress is saved and resumed
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-13 done.
- **P9-13:**
  **Changed:** above, plus about 90 rolls in the rules now go through `Dice`; `CombatController.combat_decided` signal (a defeat is saved with the last blow); the light bar in the expedition's top bar is 130 px wide instead of 200, to fit "Menú". Fixed on the way: with Despensa Central bought, loading a save dropped the stacks above the base alforja size (24 of 28 kept with the old order, 28 of 28 now).
  **Verified:** suite.sh on the merge with the main branch at 958f29b: 67 of 67 passed (`test_resume` takes 80–145 s). One check was added to `test_resume` afterwards and that test run again: 0 failures. Validator 0 errors. `test_resume` plays the five mission types and the boss hunt and closes the game at every kind of moment (15 kinds); fights replayed line by line (ordinary in a special place, boss, night ambush); curio, trap and camp results opened three times; 22 kinds of broken run. One save in the middle of a long mission: 2–7 ms (about 1 ms packing, the rest writing the file), 20–30 kB; with the machine overloaded, medians up to 32 ms. Screenshots at text size 1.0 and 1.3 reviewed. `sim_combat` and `playtest_campaign` ran.
  **Not verified:** the exported Windows / Linux builds and a real kill of the process; save time on a slow disk; the new texts in English (untranslated until the next translation pass).
  **Decided for the owner:**
  - A fight cut short starts over from round 1 with the same dice. The same decisions give the same fight, but a player who quits can decide differently, for example to save a hero who died. Stopping that would mean saving every turn.
  - A victory is saved about 1 s after the last blow, with its loot; closing the game inside that second repeats the fight.
  - After changing the language in the middle of an expedition, its room names and an open card stay in the old language.
- **Next step:** P9-12 (new game+, the descent), P9-30 and P9-81 are being finished; then P9-42 (town art) and P9-98 (balance).

## 2026-12-22 (113) — P9-41a, P9-41b — ten town residents
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-41a review; P9-41b review.
- **P9-41a:**
  - Changed: small hooks in `hacienda_state.gd` (prices, `resident_*`), `state_core.gd` (`item_price`), `campaign_save.gd`, `hacienda_hub.gd`; "Volver al pueblo" now sits in a small column with the resident's button under it; the building's title may wrap.
  - Verified: see P9-41b (one suite for both).
  - Not verified: a real portrait in the card; a human playing it.
  - Decided for the owner: two a week; closing the card without answering loses nothing; a building closed by an event has nobody to talk to.
- **P9-41b:**
  - Changed: `data/residents.json`, `tools/art_manifest.json` (10 portraits, 71–77 CLIP tokens), the validator now wants a resident for every building.
  - Verified: full suite on the clean merged head `fce9ee7`: 66 of 66 (22+22+22). `validate_data.py` 0 errors. `test_residents` plays four 120-week campaigns (first / last answers, with and without deaths): never more than 2 a week, every story ends (week 28 with a region cleared every 5 weeks), and all of it together leaves −900 to −950 ₡, 2 to 6 Reliquias and 64 to 105 stress less per hero. Cards looked at on screenshots at text size 1.3 (all seven new residents' steps, first-visit variants) and a sample at 1.0; everything fits.
  - Not verified: Nury's new fifth step on a screenshot (the tool visits her before Quincho, so it shows her idle line; the test does play it); the cards after an answer beyond a sample; the texts in English (locale/ not committed); real portraits (until then the card shows the building).
  - Known: with the new "Caminos del oficio" box the Casa Comunal's window is taller than its place even without the resident's button (619 of 570 px at text size 1.0, 700 at 1.3). It fits on a 720 px screen but covers part of the bars.
  - For New game+ (P9-12): `GameState.residents` is per campaign; a new round should reset it (`ResidentsScript.fresh()`) unless the stories are meant to carry over.
  - Decided for the owner: names and voices of the ten; the abuelo's grave (standing up) and the fire of the cañal in 1962.
- **Next step:** P9-81 (gamepad) and P9-42 (town art): the Casa Comunal window is taller than its place since the paths box (619 of 570 px); fixed in P9-81.

## 2026-12-22 (112) — P9-20, P9-21, P9-22 — combos, announced attacks, special places
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-20 done; P9-21 review; P9-22 review.
- **P9-20:**
  - Changed: also tools/sim_policy.gd (the bot uses ready combos and opens for companions). tests/test_bonds.gd got a missing stub function and a fixed chance: it only passed with a lucky roll.
  - Verified: `validate_data.py` 0 errors. Full suite on the final merge with betomm/kind-shannon-q7eqk0 (0a22700): 65/65 pass. Sims (300 chains per boss row, 200 per class cell) in docs/playtests/2026-12-21-p9-combat.md. Screenshot looked at.
  - Not verified: a human playing it. The new texts are not in English yet.
  - Decided for the owner: only another hero can finish a combo; thrown items don't open one. *Pieza Marcada* is +8% crit, down from +12%, to keep the Pistero inside ±8.
- **P9-21:**
  - Changed: also tools/sim_policy.gd (the bot guards or stuns against an announced attack) and the enemy panel.
  - Verified: `validate_data.py` 0 errors. Full suite on the final merge with betomm/kind-shannon-q7eqk0 (0a22700): 65/65 pass. Sims (300 chains per boss row, 200 per class cell) in docs/playtests/2026-12-21-p9-combat.md. Screenshots looked at (tools/screens/fight_systems_screenshot.gd).
  - Not verified: whole campaigns (soak), a human playing it, and any boss sim after the last two merges (new enemies, trinkets, class paths). El Mico Malo (P9-51) got its announced attack, *Jalón de cola*, in the merge: tested by the suite, not simmed. The new texts are not in English yet (locale/ not committed).
  - Decided for the owner: +10%, not +25% (+25% dropped Ruinas Campeón from 58% to 27%). The usual initiative stays: moving the enemy to the end of the round made bosses harder. An announced attack is never redirected to the rescued neighbour.
- **P9-22:**
  - Changed: eight older combat tests set `arenas.chance` to 0 so a drawn place can't upset their numbers.
  - Verified: `validate_data.py` 0 errors. Full suite on the final merge with betomm/kind-shannon-q7eqk0 (0a22700): 65/65 pass. Sims (300 chains per boss row, 200 per class cell) in docs/playtests/2026-12-21-p9-combat.md. Screenshot looked at.
  - Not verified: a human playing it. The bot doesn't push enemies onto the bad spot on purpose. The new texts are not in English yet.
  - Decided for the owner: a place never drops a hero below 1 PV but can kill an enemy; a hero on Guard is spared from its round damage; the Portón has none.
- **Next step:** P9-10e (mission balance and the bot), then P9-98; watch Cañaverales Campeón (54%, band 55-70) there.

## 2026-12-22 (111) — P9-32, P9-31a, P9-31b — renaming; two paths per class
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-32 done; P9-31a done; P9-31b review.
- **P9-32:**
  - Changed: the files above, `hacienda_hub.gd` (`_show_hero_sheet`, roster row), `hacienda_state.gd`, `data/balance.json`, doc 02 "Renaming heroes", `tests/test_rename.gd`, `tools/screens/heroes_p9_screenshot.gd`.
  - Verified: suite 62/62 on the merged branch; `test_rename` covers roster, party, bookings, reports, a fight, the save, and clipping at text size "Muy grande". Screenshots looked at (text 1.0 and 1.3).
  - Not verified: typing with a real keyboard or an on-screen one.
  - Decided for the owner: 16 characters at most; two heroes (or a Terminal candidate) can't share a name; renaming is free, in town only.
- **P9-31a:**
  - Changed: the files above, `state_core.gd`, `hacienda_state.gd`, `campaign_save.gd`, `game_state.gd`, `hero_card.gd`, `hacienda_hub.gd`, `validate_data.py`, `sim_combat.gd`, `sim_policy.gd`, `playtest_campaign.gd`, docs 01 §6.4, 02 §4, 10, 13, `tests/test_specializations.gd`.
  - Verified: suite 62/62 on the merged branch, validator 0 errors. Screenshots of the page, confirmation and sheet looked at (text 1.0 and 1.3, 1280x720). A bot run of 2 campaigns x 6 weeks took 8 paths without errors.
  - Not verified: English on screen; the new texts are not translated yet (`extract_strings.py` to be run at the merge; locale/ is not in this branch).
  - Decided for the owner: paths open at Resolución 4 (`specializations.min_level`), are free and permanent. `spec` is a v25 save key, "" by default, so beta saves load with no path chosen.
- **P9-31b:**
  - Changed: `data/specializations.json`, doc 03, the playtest report.
  - Verified: P7-07's parity frame at Campeón, Bosque and Pueblo, 200 chains each, seeds 1 and 2. Pooled (800 chains per path), all 32 are within ±8 of the median 76.9; the farthest is 7.6. The numbers were tuned on seed 1. On seed 2 alone three fall just outside: Monte cerrado +9.8, La palabra de los mayores +8.5, Cobros del más allá −9.5. Suite 62/62.
  - Not verified: the 32 were not re-measured one by one after the merges with P9-10, P9-40/60/82/83, P9-50/51/61 and P9-80; no campaign soak; class combos (`data/combos.json`) were not in the tree.
  - **Decision needed:** Campeón with no paths 71.5 (Bosque) / 65.0 (Pueblo); with the four heroes on the bot's paths 96.5 / 95.5; four damage paths 78.5 and four support paths 95.0 (Bosque). Support paths stack. Recommended: raise Campeón (`progression.json`) with a campaign soak once combos are in, because cutting the support paths breaks the parity.
  - The bot picks attacks by damage only, so control paths are probably better in a player's hands than the sim says.
  - Seen, not touched: `loadout_value` in `tools/sim_policy.gd` looks for status ids "atarantado" / "envenenado", but the real ids are "aturdido" / "veneno".
- **Next step:** P9-98 (balance pass over all of P9): Campeón is far too easy for a party where all four heroes have a path (96%, band 55-70%). Next task to start: P9-30a (class quests), which only needs P9-10b.

## 2026-12-22 (110) — P9-83, P9-40, P9-60, P9-82 — Archivo Familiar: Bitácora, Bestiario, Logros; Cementerio
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-83 done; P9-40 review; P9-60 done; P9-82 done.
- **P9-83:**
  **Changed:** new `scripts/domain/records.gd`, `scripts/ui/archive_card.gd` (`TABS`: a new book is one row), `archive_page.gd`, `archive_button.gd`, `archive_log_page.gd`, `tests/test_records.gd`, `tools/screens/archive_screenshot.gd`; hooks of a line or two in `log_mission_end`, `campaign_save.gd`, `ending_screen.gd`, the hub; Glosario entry; docs 02 §13, 13.
  **Verified:** full suite 60 of 60 on the merge with `41fd277` (head `3cb4d4b`); `ui_audit` (76 screens at 1.0 and 1.3) 0 findings on the merge with `8ae991b`, just before the last one; validator 0 errors; screenshots at 1.0 and 1.3 looked at.
  **Not verified:** a real long campaign; keyboard was tested with simulated keys.
  **Decided for the owner:** older saves start their Bitácora the week they are loaded, and the page says so. The keys are part of v25 (a v24 save starts them empty); no bump. A row names the mission and its length (P9-10).
  **Pending for the orchestrator:** `locale/` is not regenerated. Run `extract_strings.py`; the new texts of these four tasks have no English yet.
- **P9-40:**
  **Changed:** new `scripts/domain/epitaphs.gd`, `data/epitaphs.json`, `scripts/hacienda/cemetery_page.gd`, `assets/town/fallback/cementerio.svg`, `tools/validate_records.py`; `data/town.json` building `cementerio` (x 760, bottom 514, height 82) with a new optional `art_fallback`; `RecordsScript.blame()` calls where damage is dealt; a hint, a Glosario entry, docs 02 §14 and 13.
  **Art needed:** `town_cementerio` (entry in `tools/art_manifest.json`, cutout, seed 5210), then the town repaint. The validator warns that it isn't generated yet; that is expected.
  **Verified:** full suite 60 of 60 on the merge with `41fd277` (head `3cb4d4b`); `ui_audit` (76 screens at 1.0 and 1.3) 0 findings on the merge with `8ae991b`, just before the last one; validator 0 errors; town and page looked at in screenshots at 1.0 and 1.3, name plate clear of the roster.
  **Not verified:** whether 4 stress a week is worth the click; it was not simulated.
  **Decided for the owner:** flowers cost nothing and once a week in all, so they are a gesture, not a second Iglesia. A hero brought back by an event keeps their row marked as returned. Dead from older saves have a grave without a cause.
- **P9-60:**
  **Changed:** new `data/bestiary.json`, `scripts/domain/bestiary.gd`, `scripts/ui/archive_bestiary_page.gd`, `tests/test_bestiary.gd`; one-line hooks in `combat_controller.gd`; button and key in `expedition_screen.gd`; `tier_id` on merged bosses (`boss_tiers.gd`); Glosario entries; docs 02 §13.2, 05 §2.8, 13.
  **Verified:** full suite 60 of 60 on the merge with `41fd277` (head `3cb4d4b`); `ui_audit` (76 screens at 1.0 and 1.3) 0 findings on the merge with `8ae991b`, just before the last one; every one of the 69 pages opened and read in a test; validator 0 errors; screenshots at 1.0 and 1.3 looked at.
  **Not verified:** the pace of 3 / 5 / 8 kills in a real campaign (numbers in `data/bestiary.json`).
  **Decided for the owner:** mirror images don't count; an enemy that runs away was seen, not killed; a boss's page follows the hardest variant met.
  **For whoever adds enemies:** the 5 new infernales (P9-61) have their lore. The validator fails for any later enemy until it has a `lore` text in `data/bestiary.json` (and bosses or roaming ones a place in `rare`).
- **P9-82:**
  **Changed:** new `data/achievements.json`, `scripts/domain/achievements.gd`, autoload `Achievements`, `scripts/ui/achievement_toast.gd`, `scripts/ui/archive_achievements_page.gd`, `tests/test_achievements.gd`; one-line checks in the hub's `_refresh`, `expedition_screen.gd` (fight), `GameState.log_mission_end` (every way a mission ends) and `ending_screen.gd`; Glosario entry; docs 02 §13.3, 13.
  **Verified:** full suite 60 of 60 on the merge with `41fd277` (head `3cb4d4b`); `ui_audit` (76 screens at 1.0 and 1.3) 0 findings on the merge with `8ae991b`, just before the last one; a real boss fight through the expedition screen unlocks its Logros; saving and reading them back on a scratch records file; screenshots at 1.0 and 1.3 looked at; a check in the town takes about 1.5 ms, once per frame at most.
  **Not verified:** how long the hard ones take (all regions on Campeón, every building upgrade).
  **Decided for the owner:** a campaign from before P9 gets at once what it already earned (one notice for all). Nothing unlocks while the dev menu's endless money is on. Totals like "ten expeditions" count one campaign, not all of them.
- **Next step:** P9-42 paints town_cementerio and the town. P9-41 (town residents) can start.

## 2026-12-22 (109) — P9-50, P9-51, P9-61, P9-03 — eight trinket sets, ten cursed trinkets, five infernales, seasons on
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-50 review; P9-51 review; P9-61 review; P9-03 review.
- **P9-50:**
  - Changed: `data/items.json`, `data/item_sets.json`, `tools/art_manifest.json`, `tools/sim_combat.gd`, `tests/test_trinkets.gd`, docs 04 and 10, `docs/playtests/2026-12-21-p9-items.md`.
  - Verified: 148 sim rows of 200 chains (6 classes). A set is 5.4 points worse to 3.6 better than the better of two ordinary pairs, −1 on average.
  - Not verified: the icons (cards show no picture until the PNGs exist); sets on the other 10 classes.
  - Decided for the owner: sets are aimed at roles and are not stronger than two good single trinkets.
  - Art: item_tenis_de_romero, item_foco_de_carburo, item_radio_de_transistores, item_canasto_de_cafe, item_llavero_de_guachiman.
- **P9-51:**
  - Changed: the files above, `data/items.json`, `expedition_screen.gd` (tooltips, hunger text), `tests/test_trinkets.gd`, `docs/playtests/2026-12-21-p9-items.md`.
  - Verified: each new trinket on one suited class (4 × 200 chains). Four were retuned (Cencerro, Clavo, Trapo, Pagaré). Final means are 76.6–85.8 with one trinket, apart from the As.
  - *As del tahúr* reads 95.0 in the plain frame, outside ±8, because the sim counts a retreat as a loss and the As forbids it. With `--no-retreat` for everybody it is 98.2 against 97.9.
  - Not verified: the other classes; four of the five older cursed trinkets; what the Cuchara (food) and the Pagaré (colones) cost over a campaign.
  - Decided for the owner: a cursed trinket is a gamble about as strong as an ordinary one in fights. The Cencerro moves the wearer one position, not to the front.
  - Art: item_herradura_al_reves, item_cencerro_de_la_carreta, item_cuchara_del_duende, item_as_del_tahur, item_linterna_tragaluz, item_pagare_del_prestamista, item_trapo_de_torear, item_rencor_embotellado, item_muneca_de_la_llorona, item_clavo_de_ataud.
- **P9-61:**
  - Changed: `data/enemies.json`, `data/regions/ruinas_volcanicas.json`, `data/regions/porton.json`, `tools/art_manifest.json`, `tools/sim_combat.gd`, doc 05, `docs/playtests/2026-12-21-p9-items.md`.
  - Verified: 24 region rows of 300 chains, plus old foes against new ones at Campeón with `--reform`: Ruinas 60.3 → 64.3, Portón 72.0/58.7/72.0 → 69.0/58.0/71.3. Screenshots of three fights with the empty frame.
  - In the plain frame Portón Aprendiz acts II and III are at 84.7 and 82.0, a little under 85–90.
  - Not verified: the portraits; a human playing against heroes being moved around every other fight.
  - Decided for the owner: shuffles were made rarer after the first sims, not removed.
  - Art: enemy_fogon_endemoniado, enemy_bailarin_de_cascos, enemy_cachudo_de_la_reja, enemy_testaferro_del_pacto, enemy_mico_malo.
- **P9-03:**
  - Changed: the files above, `scripts/domain/modifiers.gd`, `hacienda_hub.gd`, `expedition_screen.gd`, `data/hints.json`, `data/glossary.json`, `docs/playtests/2026-12-21-p9-items.md`.
  - Mes de los difuntos was halved (espantos +15 → +8% PV, stress +10 → +5%): it took the Pueblo Fantasma at Campeón from 70.0 to 40.0; now 62.3 (Bosque 61.0, band 55–70; 300 chains each).
  - Verified: 2 bot campaigns of 30 weeks with seasons and 2 without, plus two cut short by a restart: no crash or stall, all 5 regions cleared in the four complete ones; 31 of 32 missions in a season cleared their objective. Hub and expedition screenshots.
  - Not verified: Temporada de lluvias at Veterano or Campeón; week 33 and after in play (the order is tested).
  - Saves: nothing new is saved. A campaign already past week 9 may load into a season.
  - Decided for the owner: first season in week 9, 4 weeks on and 4 off.
- **Next step:** Art queue: the 20 item_/enemy_ ids in this entry. Final soak: watch Ruinas Volcánicas at Campeón and the seasons at Veterano and Campeón.

## 2026-12-22 (108) — P8-10 — the three tests that failed only on Windows
- **Agent / branch:** Claude Code / `p8-10/windows-tests` (from `release/0.8.0-beta` 37473e7)
- **Status after session:** P8-10 review; P8-11 added as `todo` (bundle a font with the game's symbols).
- **Changed:** `tests/proc_runner.gd` (reads the child every 2 ms), `tests/test_sfx.gd`, `tests/test_ui.gd` (no timing), `tools/perf_probe.gd` (loads the system's symbol fonts before counting; `load_ms_windows`), `data/perf_budget.json`, docs 10 and 13. No game script changed. Causes and numbers are in the plan under P8-10.
- **Verified:** on Windows 56 of 56 pass (the performance test alone, the other 55 in four groups at once); `test_sfx` and `test_ui` still fail when the cooldown or the frame size is broken on purpose; validator 0 errors. 10 expeditions in a row: the town stays at 114–119 MB.
- **Not verified / risks:** memory was measured headless, so not video memory in a real window.
- **Decisions needed:** none.
- **Next step:** merge pull request 1 (the release) first, then this one. After that P8-11, or P9-10e as entry 107 says.

## 2026-12-22 (107) — P8-09 — 0.8.0-beta: release builds on GitHub
- **Agent / branch:** Claude Code / `release/0.8.0-beta` (from `main` b4108b3)
- **Status after session:** P8-09 review (the owner tries the build and publishes); P8-10 added as `todo`.
- **Changed:**
  - `.github/workflows/release.yml`: a push to `release/**` builds both platforms, starts them with `-- --smoke` (the `.exe` on Windows) and leaves a draft release.
  - `tools/release_notes.py`: release notes from `CHANGELOG.md`. `tools/build.sh` also runs in Git Bash on Windows; `.gitattributes` keeps `*.sh` with LF.
  - Version 0.8.0-beta (`project.godot`, `export_presets.cfg`, `CHANGELOG.md`, press texts, bug form). `test_title_settings.gd` checks the version against the changelog instead of a typed number.
  - Save v24 is closed by this release: the next change of shape bumps to v25 (AGENTS §6, `campaign_save.gd` comment, doc 14 §2).
- **Verified:** validator 0 errors; `--smoke` in the editor passes; suite on Windows 53 of 56, and the 3 failures (P8-10) also happen on unchanged `main`. `build.sh` run in Git Bash with a stand-in Godot and templates only. On GitHub (run 50977521494): both builds export (`.exe` 109 MB + `.pck` 42 MB; zip 78 MB, Linux tar.gz 68 MB), both end in `SMOKE PASS`, the `.exe` on Windows from the zip, and the draft release holds both files.
- **Not verified / risks:** the `.exe` in a real window (GitHub starts it headless); the soak, `--long`, random-seed and screenshot-diff steps of doc 14 §2 were not run for this test release. `betomm/kind-shannon-q7eqk0` still adds keys to v24: after this merges it must take `main` and move them to v25.
- **Decisions needed:** none.
- **Next step:** the owner does doc 14 §2.8–9: try the Windows zip from the draft release `v0.8.0-beta`, merge pull request 1 with a merge commit, press Publish release. Agents: take `main` into `betomm/kind-shannon-q7eqk0`, bump `SAVE_VERSION` to 25 with the v24 fixture before adding more keys (`tests/fixtures/README.md`), then P9-10e.

## 2026-12-22 (106) — P9-10a, P9-10b, P9-10c, P9-10d — five mission types (encargos)
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-10a done; P9-10b done; P9-10c done; P9-10d done.
- **P9-10a:**
  - Changed: new files above; hooks in `expedition_state.gd`, `campaign_save.gd` (`mission_offers`, `selected_mission_id`, safe defaults, SAVE_VERSION stays 24), `map_generator.gd` (`no_boss`, `mission_spots`), `expedition_screen.gd`, `map_view.gd`, `victory_screen.gd`, `hacienda_hub.gd/.tscn` (the region dropdown is gone). New tests `test_missions.gd`, `test_screens_missions.gd`; `test_screens_expedition.gd` changed because beating the boss now also opens "Encargo cumplido" with two buttons. Docs 01 §5, 04 §2.1, 07 §1–2, 13 §1.1, §2, §3.2, §3.9.
  - Verified: full suite on the branch merged with `betomm/kind-shannon-q7eqk0`: 56 of 56 pass. Validator: 0 errors. `--smoke` boot check passes. Campaign bot (1 campaign, 4 weeks) and `sim_combat` (200 chains, 95.0% cleared) still play the boss hunt with no script error. Screenshots at text size 1.0 and 1.3 looked at (`tools/screens/missions_screenshot.gd`).
  - Known: `tools/perf_probe.gd` in this worktree reports 2 budgets over, both picture-import settings (118.8 MB; `.import` files are generated per checkout, this branch adds no pictures); its other numbers are inside the budget. The heroes' speech bubbles may cover part of the tracker for a moment in fights.
  - Not verified: how hard the missions are for a careful player (the bot only plays boss hunts: P9-10e), a human playtest, an exported build, the English texts (new strings are untranslated; `locale/` not committed).
  - Decided for the owner: after a boss falls the party may also stay and explore (not in the Portón), and it is paid only on going home, so falling afterwards loses that victory. Long missions start in week 3. A reward item that does not fit the alforja is paid at the buying-back price. For P9-13: the running mission is `GameState.mission` (plain JSON) + `mission_roaming` + `mission_params`; a test sends all three through JSON and finishes the mission. For P9-30 / P9-12b: `GameState.start_offer(offer)`, doc 13 §3.9.
- **P9-10b:**
  - Changed: `data/missions.json`, `mission_state.gd` (`light_tax`, `carry_slots`, `chase`), `mission_flow.gd`, `inventory_slot.gd` (`setup_load`), docs 01 §5.1, 07 §2.1, 13 §3.9, tests.
  - Verified: full suite on the branch merged with `betomm/kind-shannon-q7eqk0`: 56 of 56 pass. Validator: 0 errors. `--smoke` boot check passes. Campaign bot (1 campaign, 4 weeks) and `sim_combat` (200 chains, 95.0% cleared) still play the boss hunt with no script error. Screenshots at text size 1.0 and 1.3 looked at (`tools/screens/missions_screenshot.gd`).
  - Not verified: how hard the missions are for a careful player (the bot only plays boss hunts: P9-10e), a human playtest, an exported build, the English texts (new strings are untranslated; `locale/` not committed).
  - Decided for the owner: the plan's "reliquias" are wooden saints, so they are not confused with the Reliquias del Abuelo. They are handed over on going home from any room; nobody has to walk back.
- **P9-10c:**
  - Changed: `data/missions.json` (`presa` rows), `mission_state.gd` overrides the roaming mini-boss's functions (`_roaming_cfg`, `_place_roaming`, `build_roaming_context`, `finish_roaming`), `expedition_state.gd` (`roaming_text`, `roaming_seen_node`), `map_view.gd`; `expedition_screen.gd` no longer re-opens a result card closed in the frame it appeared. Docs 01 §5.1, 13 §3.9, tests.
  - Verified: full suite on the branch merged with `betomm/kind-shannon-q7eqk0`: 56 of 56 pass. Validator: 0 errors. `--smoke` boot check passes. Campaign bot (1 campaign, 4 weeks) and `sim_combat` (200 chains, 95.0% cleared) still play the boss hunt with no script error. Screenshots at text size 1.0 and 1.3 looked at (`tools/screens/missions_screenshot.gd`).
  - Not verified: how hard the missions are for a careful player (the bot only plays boss hunts: P9-10e), a human playtest, an exported build, the English texts (new strings are untranslated; `locale/` not committed).
  - Decided for the owner: in a hunt the region's own roaming mini-boss stays away, and the prey gives elite pay but no Fragmentos and no bounty.
- **P9-10d:**
  - Changed: `data/missions.json` (`guest`, `vecino` rows), `mission_state.gd`, `mission_flow.gd`, `mission_tracker.gd`, a hook in `combat_controller.gd` `_enemy_turn` (`_attack_guest`; no dice are rolled without a neighbour, so sims are unchanged), `expedition_screen.gd`, docs 01 §5.1, 07 §2.1, 13 §3.9, tests.
  - Verified: full suite on the branch merged with `betomm/kind-shannon-q7eqk0`: 56 of 56 pass. Validator: 0 errors. `--smoke` boot check passes. Campaign bot (1 campaign, 4 weeks) and `sim_combat` (200 chains, 95.0% cleared) still play the boss hunt with no script error. Screenshots at text size 1.0 and 1.3 looked at (`tools/screens/missions_screenshot.gd`).
  - Not verified: how hard the missions are for a careful player (the bot only plays boss hunts: P9-10e), a human playtest, an exported build, the English texts (new strings are untranslated; `locale/` not committed). Art still to generate (the game falls back to the curio icon and shows no portrait): `node_mirador`, `node_altar`, `node_santo`, `node_rastro`, `node_cautivo`, `portrait_vecino_m`, `portrait_vecino_f`.
  - Decided for the owner: the neighbour is not on the stage in fights, only on the tracker; they never dodge.
- **Next step:** P9-10e: measure and balance the missions with the bot, then the art queue (node_mirador, node_altar, node_santo, node_rastro, node_cautivo, portrait_vecino_m, portrait_vecino_f).

## 2026-12-22 (105) — P9-11a, P9-11b, P9-11c — heroes talk; compadres and pleitos
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-11a done; P9-11b review; P9-11c done.
- **P9-11a:**
  Changed: data/barks.json, scripts/domain/barks.gd, scripts/ui/bark_layer.gd, small hooks in combat_controller.gd and expedition_screen.gd, settings.gd / settings_card.gd, validator `check_barks`, tests/test_barks.gd, test_contrast.gd, tools/screens/barks_screenshot.gd, docs 08 §2.1 and 10.
  Verified: full suite 51 of 51 on the branch merged with betomm/kind-shannon-q7eqk0; validator 0 errors; bubbles looked at in screenshots at text sizes 1.0 and 1.3. Silent in `instant` sims.
  Not verified: a real playthrough by a person (how often heroes talk, reading time). At text size 1.3 with the large fogata card open there is no room for the bubble, so the line shows only in the log.
  Decided for the owner: lines are at most 60 characters; the option is on by default.
- **P9-11b:**
  Changed: data/barks.json, validator BARK_CLASS_MIN, docs/03.
  Verified: validator 0 errors (length, sexes, gendered words, pool sizes); test_barks passes; full suite 51 of 51 on the merged branch.
  Not verified: no Costa Rican reader has checked the lines, and nobody from or close to the Bribri community has checked the Chamán's. Not translated to English.
  Decided for the owner: the voice of each class (docs/03 "Voices").
- **P9-11c:**
  Changed: scripts/domain/bonds.gd, status_effects.gd (`bond_mods`), scripts/state/*.gd (key `bonds`, v24, empty when missing), combat_controller.gd, expedition_screen.gd, hero_card.gd, hacienda_hub.gd, balance.json `bonds.*`, glossary, hints, validator, tests/test_bonds.gd, sim_combat.gd `--bonds`, hero_sheet_screenshot.gd, docs 01 §3.5, 02 §7, 10, 13.
  Verified: full suite 51 of 51 on the merged branch; validator 0 errors. Campeón boss clears (band 55–70%): no bonds 64.9%, compadres pairs 68.3%, pleito pairs 61.0%; every hero with two bonds 66.8% / 61.2%. The first numbers (±2, ±10% stress) fell outside the band, so they were cut and same-kind bonds stopped stacking. Sheet, Cantina note, hero info and result card looked at in screenshots at 1.0 and 1.3.
  Not verified: 300-chain runs are noisy (the no-bond baseline alone ran 60.0–68.0% by seed). On Aprendiz and Veterano the sim sits above the bands even without bonds, so it only shows that bonds move them little (one seed). The sim doesn't cover camp, town or the grief stress over a campaign; no campaign playtest was run. The screenshots were taken before the last number change (same layout, "+2 / -10 %" in the text).
  Decided for the owner: all the chances and effects above; the effects are small, so bonds are mostly flavour.
- **Next step:** Owner: read the class lines (data/barks.json), above all the Chamán bribri's, with a Bribri reader before release. Agents: watch bond effects in the final campaign soak.

## 2026-12-22 (104) — P9-70, P9-71, P9-72 — combat effects, camera, candlelight and weather
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-70 review; P9-71 review; P9-72 review.
- **P9-70:**
  - Changed: files above, `battle_unit.gd` (`art_rect()`, floating numbers above the effects), `tools/extract_strings.py` skips the look-only data.
  - Verified: validator 0 errors; test_combat_fx 0 failures; mid-effect screenshots of every element, hit, status and moment reviewed. Perf and suite numbers in P9-72.
  - Not verified: motion and frame time on a real GPU (only the llvmpipe software renderer here).
  - Decided for the owner: particles are painted by code instead of new art; each class hits with its own weapon mark.
- **P9-71:**
  - Changed: `combat_controller.gd` (small hooks), `battle_unit.gd` (`hold_hit()`), `expedition_screen.gd` (setup).
  - Verified: test_combat_camera 0 failures; screenshots at text size 1.0 and 1.3.
  - Not verified: the feel in real play.
  - Decided for the owner: the fighter moves with a Control offset transform instead of zooming the whole stage, so the top bar and the narration stay put. "Reducir movimiento" turns it off.
- **P9-72:**
  - Changed: small hooks in `expedition_screen.gd`, `hacienda_hub.gd`, `battle_unit.gd` (`set_ambient`); `tools/screens.gd` now runs with reduced motion so its pictures can be compared.
  - Verified: validator 0 errors; test_atmosphere 0 failures; ui_audit 68 screens, 0 findings; screenshots of every region and tier and of the town, dry and raining. suite.sh on the merged branch 52/52. Fight frame time (software renderer, shared busy machine, base and branch run alternately): base p50 104 / 105 ms, p95 178 / 167; with P9-70–72 p50 112 / 75, p95 177 / 135 (budget 250). Town in the software renderer, two runs each: dry p50 127–147 / p95 160–195 ms, raining p50 165–216 / p95 199–270 (about a third slower; no budget number covers the town's frame time). At the town 674 nodes (base 677).
  - Not verified: frame time on a real GPU.
  - Decided for the owner: the season is still `enabled: false` in the repo, so players see rain in town only once it is turned on. A new region needs its row in `data/atmosphere.json` or the validator fails.
- **Next step:** Owner: look at a fight in each region on a real GPU, and at the pauses on crits. Agents: the English top-up and the remaining P9 tasks in the plan.

## 2026-12-22 (103) — P9-90c — English: events, regions, story, hints, Glosario
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-90c done.
- **P9-90c:**
  - Changed: `locale/en.po`, `docs/16-english-glossary.md`. No code or data. Branch already merges `betomm/kind-shannon-q7eqk0` up to P9-90b.
  - Verified: `check_translation.py` 0 untranslated, 0 broken; `validate_data.py` 0 errors; test_i18n, test_glossary, test_hints and test_story pass after the merge. `tools/ui_audit.gd --lang en` at 1.0 and 1.3: 68 passes, 0 findings. A throwaway sweep opened every curio (87), trap (34) and town event (63) card in English at both sizes with the audit rules: 0 findings. The audit's 40 "looks Spanish" texts are names and kept words (Doña, pulpería, Sarchí), plus one placeholder inside the audit tool itself ("Clic: ver la ficha.").
  - Not verified: the full Godot suite (not run, as the task allowed); test_town_events passed on the half-merged tree but was not rerun after the merge; hint cards were not looked at on screen; no fluent human reader yet.
  - Decided for the owner: la Caja = "Social Security"; Mano vuelta = "A day's work for a day's work"; "patrón" and "agua de sapo" stay in Spanish; La Llorona, duendes, ánimas and the OIJ get a few words of gloss where they first matter. Two small jokes added in English (municipal funds "Yes, really."; the Tico bullring "where only the bull is safe").
- **Next step:** English top-up once the running P9 tasks have landed (the save slots texts and later ones have no English yet).

## 2026-12-22 (102) — P9-80 — three save slots, old save moved to slot 1
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-80 done.
- **P9-80:**
  **Changed:** new `scripts/data/safe_file.gd`, `scripts/autoload/records.gd`, `scripts/ui/slot_card.gd`, `tests/test_save_slots.gd`; rewritten `save_service.gd` and most of `title_screen.gd`; small changes in `main.gd`, `report_card.gd`, `bug_report.gd`, `telemetry.gd`, `game_state.gd` (`clear_campaign()` split out of `dev_reset_campaign()`), `tools/telemetry_report.py`; docs 10, 13 §2, 14 §4–5, 15, README. `campaign_save.gd` is untouched and SAVE_VERSION stays 24. `SaveService` adds two keys of its own to the file: `saved_at` and `opened` (a counter, so "last played" doesn't depend on the clock).
  **Removed API:** `SaveService.save_path`, `load_game()`, `wipe_save()`, `newer_save_version`. Use `base_dir`, `active_slot`, `open_slot`, `slot_info`. Title signals are now `continue_requested(slot)` / `new_campaign_requested(slot)`.
  **For P9-13:** put the run in `to_save_dict` / `apply_save_data`; `save_game()` writes it to the open slot. If the card should say "en expedición", add it in `SaveService.summary_of` and `slot_card.lines`.
  **For P9-12a:** `start_slot(n)` then set the maldiciones and `save_game()`; results through `Records.set_record`.
  **Verified:** full suite 49 of 49 on the merge with `c4b215f`; after merging `02f2202` (texts only) the 10 related tests pass again; validator 0 errors. `test_save_slots` cuts the disk off after every single change of the move, and again on the next start, for 8 kinds of old save (healthy, newer build, corrupt, both corrupt, only `.bak`, caught mid-write…), and of saving, deleting and writing records; it fails when the order of the steps is broken on purpose. The real game was also killed with SIGKILL 16 times during the move, at each of its four stages: both files were byte-identical in slot 1 after the next start. Title screen checked in screenshots at 1.0 and 1.3 and by keyboard (simulated keys); `ui_audit` 68 screens, 0 findings.
  **Not verified:** on Windows (a file locked by another program is played from `save.json` that session; tested on Linux with a rename that fails); a real power cut (Godot has no fsync; the `.bak` covers it); the owner's own save.
  **Decided for the owner:** the slots are called "Partida 1–3"; a newer or damaged save is moved aside when its slot is freed, never deleted; if an older build is run again, the campaign it makes goes to the next free slot, or waits with a note on the title. A build from before the slots won't see the campaigns (doc 14 §5.1). New texts use "usted", like the cards around them.
  **Pending for the orchestrator:** `locale/` is not regenerated (40 new strings, no English yet).
- **Next step:** P9-12a (new game+, records in the Records autoload) and P9-13 (resume a run) once P9-10a-d are merged; notes for both are in this entry.

## 2026-12-22 (101) — P9-90b — English: items, skills, enemies, statuses
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-90b done.
- **P9-90b:**
  - Changed: `locale/en.po`, `docs/16-english-glossary.md`. No code, no Spanish text.
  - Verified: `tools/validate_data.py` 0 errors; `test_i18n` passes; `tools/ui_audit.gd -- --lang en` at text size 1.0 and 1.3: 68 screens, 0 findings. Its 82 "looks Spanish" lines were read: none comes from these nine files (they are curios, regions, story, town events and Glosario texts, or names that stay in Spanish). Three screenshots at 1.3 looked at (Trades Hall, enemy panel, hero sheet).
  - Not verified: the full Godot suite (not needed for this task); not every ability name was seen on screen; no native reader yet (P9-90d).
  - Decided for the owner: *mandador* is "overseer" (Restless Overseer) so it differs from *capataz* "foreman" (The Ash Foreman). Enemies named in the plural became singular groups (Granary Rat Pack, Belfry Bat Swarm) so "%s uses %s." reads right. The Viejo del Monte has the article (The Old Man of the Woods), as in the glossary. *Chancletazo* is "Flying Flip-Flop".
  - Spanish source slips found, not fixed (out of scope; fixing them changes the msgid, so the English entry has to be carried over): `data/statuses.json` `quemado` description shows the task id "(P6-13)" to the player; `data/items.json` `pulsera_de_azabache` description says the same thing twice ("Contra el mal de ojo, como la de los chiquitos. La del mal de ojo, como a los chiquitos."). The English already reads clean in both.
- **Next step:** P9-90c, then the English top-up for texts other P9 tasks add.

## 2026-12-21 (100) — P9-90a — English: term glossary and every interface text
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-90a done.
- **P9-90a:**
  - **Changed:** docs 10 (Localization), 16 (new), README; `tools/check_translation.py` (new), `extract_strings.py` (`level_names`), `ui_audit.gd`, `validate_data.py`; `scripts/domain/` i18n, camping_system, gear_ranks, quirks, skill_ranks, town_events; `game_state.gd` (2 lines), `map_view.gd`, `hacienda_hub.gd` (2 lines), `skill_button.gd`; `tests/test_i18n.gd`; `locale/en.po`. `messages.pot` and `es_CR.po` need regenerating (`python3 tools/extract_strings.py`).
  - **Verified:** full suite 48 of 48 on the merged branch; validator 0 errors; UI audit in English 68 screens at 1.0 and 1.3, 0 findings; screenshots looked at: title, settings, hub, Trades Hall, workshop, map, fight, enemy panel, hero sheet, victory, ending. The checker refused all 6 deliberately broken entries and left the file unchanged.
  - **Not verified:** no fluent reader has read it (P9-90d); the rarer combat log and error lines were translated from the code, not seen on screen.
  - **Next for P9-90b/c:** the plan's split names items, skills, statuses, enemies, quirks, upgrades (b) and events, story, hints, glossary (c). Nobody is named for: curios (635), camp_skills (206), traps (106), hub_activities (43), modifiers (6), the regions (182). They need an owner. Fuzzy guesses are offered by `--todo` and must be confirmed.
  - **Decided for the owner:** Quebranto = Breakdown, Virtud = Virtue, Al Borde = On the Brink, Golpe de gracia = Last Breath, Salado = Jinxed, Embargado = Repossessed, cuadrilla = crew; folklore with its own name stays (Cadejo, Segua, Llorona, Tulevieja, duende), descriptive names are translated (The Oxless Cart); no Darkest Dungeon coinages. In Spanish one text changed: town events say the class name ("+2 candidatos de clase Campesino Machetero") instead of its id.
- **Next step:** P9-90b and P9-90c (data texts) with tools/check_translation.py --todo / --merge.

## 2026-12-21 (99) — P9-02a, P9-02b, P9-02c — game_state.gd split into layers
- **Agent / branch:** Claude Code (orchestrator + task agent) / `betomm/kind-shannon-q7eqk0`
- **Status after session:** P9-02a done; P9-02b done; P9-02c done.
- **P9-02a:**
  - Changed: Save code out of `game_state.gd` into `scripts/state/campaign_save.gd`; doc 13 §1.1 and §2, doc 14 §1. No behaviour change; functions moved whole, with their comments.
  - Verified: every function signature, variable and constant of `GameState` is the same as before (dumped and diffed at each of the three commits). All 20 save fixtures (v3–v23) load and save again to the same bytes with a fixed seed, and so do 12 seeded expeditions per fixture (fights, drops, rewards, weeks, town events). `validate_data.py` 0 errors; the extracted strings are the same set (4,124); `-- --smoke` passes; full suite: 48/48 pass (run once, on the last of the three commits).
  - Not verified: an exported build (only the boot check from the project).
  - Decided for the owner: a chain of scripts that extend each other, not separate helper objects. It keeps static typing and every call as it was, with no delegating functions. Godot refuses calls from a lower layer to a higher one.
- **P9-02b:**
  - Changed: Expedition code out to `scripts/state/expedition_state.gd`; `smoke_check.gd` looks for `DEFAULT_REGION_PATH` there. No behaviour change; functions moved whole, with their comments.
  - Verified: every function signature, variable and constant of `GameState` is the same as before (dumped and diffed at each of the three commits). All 20 save fixtures (v3–v23) load and save again to the same bytes with a fixed seed, and so do 12 seeded expeditions per fixture (fights, drops, rewards, weeks, town events). `validate_data.py` 0 errors; the extracted strings are the same set (4,124); `-- --smoke` passes; full suite: 48/48 pass (run once, on the last of the three commits).
  - Not verified: an exported build (only the boot check from the project).
  - Decided for the owner: a chain of scripts that extend each other, not separate helper objects. It keeps static typing and every call as it was, with no delegating functions. Godot refuses calls from a lower layer to a higher one.
- **P9-02c:**
  - Changed: Hacienda code out to `scripts/state/hacienda_state.gd`; doc 13 §1.1 finished. No behaviour change; functions moved whole, with their comments.
  - Verified: every function signature, variable and constant of `GameState` is the same as before (dumped and diffed at each of the three commits). All 20 save fixtures (v3–v23) load and save again to the same bytes with a fixed seed, and so do 12 seeded expeditions per fixture (fights, drops, rewards, weeks, town events). `validate_data.py` 0 errors; the extracted strings are the same set (4,124); `-- --smoke` passes; full suite: 48/48 pass (run once, on the last of the three commits).
  - Not verified: an exported build (only the boot check from the project).
  - Decided for the owner: a chain of scripts that extend each other, not separate helper objects. It keeps static typing and every call as it was, with no delegating functions. Godot refuses calls from a lower layer to a higher one.
- **Next step:** the P9 tasks that depended on the split: P9-10a (missions), P9-80 (save slots), P9-40/60/82/83 (records); new code goes where doc 13 §1.1 says.

## 2026-12-21 (98) — P1-24: a time limit per test
- **Agent / branch:** Claude Code (orchestrator) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P1-24 done.
- **Changed:**
  - `tests/proc_runner.gd`: runs one child with non-blocking `OS.execute_with_pipe`, drains stdout and stderr while polling, kills it at the limit, and writes its output to `user://qa/run_tests/<test>.log`.
  - `tests/run_tests.gd -- --timeout N`: each test gets 300 s by default and the `--long` jobs 1200 s. A hung test is reported as `TIMED OUT after N s` with its last 20 lines and a replay line.
  - `tests/test_run_timeout.gd` with the fixtures `hang_forever.gd` (killed at 4 s) and `quit_with_code.gd` (exit 3 comes back).
  - Doc 10 "QA", AGENTS §3.
- **Verified:**
  - Validator 0 errors.
  - Full `run_tests` 48/48 (with the soak and SD running alongside).
  - `--only smoke_expedition --timeout 3` fails with `TIMED OUT` and exit 1.
  - Children's output no longer leaks onto the runner's console.
- **Next step:** none for P1-24. Remaining agent work is art (P6-22/23 sprites, P6-25 faces, P8-08 armor icons, P8-04 key art) and the confirming P7-07 soak.

## 2026-12-21 (97) — P7-07: balance pass #2
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-07 review (the owner plays the new Aprendiz feel in the Pueblo / Portón and the Pistero / Artesano / Médica changes).
- **Changed:**
  - Aprendiz levels are capped at 4 and Veterano at 5 (`max_level_cap`).
  - Per-region `difficulty_mods` (enemy PV / damage / stress per tier, 0.5–2), applied in `ResolveSystem.expedition` + `GameState.region_difficulty_mods`, validated and tested:
    - Pueblo Fantasma Aprendiz ×1.2 / 1.1 / 1.1;
    - Portón Aprendiz ×1.1;
    - Portón Campeón ×0.85;
    - Bosque Veterano stress ×0.85.
  - Class parity:
    - Pistero's Derrape is nerfed: used from position 2 only, 4–8 damage.
    - The Artesano gets buffs.
    - The Médica gets buffs, and Triage now leaves the ally Sobado (+2 PV a turn for 3 turns).
  - The bot gained:
    - a reserve of 2000;
    - 8 spare heroes;
    - rotation after 2 runs;
    - de-duplicated recruits;
    - weapon and armor upgrades.

    The P6-52 bot is `--reserve 1000 --roster 6 --rotate 0`.
  - Report: `docs/playtests/2026-12-21-p7-07.md`. Docs 01 §6, 03, 04 §3.6/§9 and the CHANGELOG are updated.
- **Verified:**
  - Validator 0 errors; run_tests 47/47.
  - 10-seed soak: Aprendiz 83%, Veterano 76%, Campeón 57%, 0.082 deaths per expedition.
  - Every `--targets` metric passes: broke 0%, class_top 62.6%, class_count 15.
  - All 16 classes are inside ±8 of the median.
  - Campeón bosses 58–71% in every region.
  - The Bosque Veterano stress factor is so far only checked in a Bosque-only A/B (0/22 → 10/28 cleared); a full soak is running to confirm it.
- **Decided for the owner:**
  - The level caps.
  - Region factors instead of global ones.
  - Veterano left at ×1.2 / ×1.12.
  - The ±8 parity band.
  - Seasons and item sets left unchanged.
  - The bot fixed instead of the bands.
  - **The Médica fix (orchestrator):** option (c), Triage regen, instead of adding Suero oral to her hire loadout. It keeps her hire loadout and gives a sole healer sustain.
- **Left over:**
  - Fresh level-0 second-string parties clear the Sótanos 70% of the time (band 85–90).
  - Why Derrape was strong from position 3 is not understood; the position-2 limit fixes it.
- **Next step:** confirm Bosque Veterano lands at 70–80% with a full 10-seed soak, the commands in the report's "Commands" section. If it overshoots, raise the factor toward 0.9.

## 2026-12-21 (96) — P6-52: balance pass #1
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-52 review. The rest goes to P7-07.
- **Changed:**
  - Region scaling and difficulties:
    - Region scaling is 0.15 / 0.09, plus enemy stress +0.10 per region level.
    - Aprendiz enemy stress ×0.8.
    - Veterano ×1.2 / ×1.12 with `min_level_cap` 5.
    - Campeón has `min_enemy_region_level` 1, and the Campanera, the Segua and the Mayordomo get Campeón tiers.
  - Fragmentos are 0 / 2 / 3; the roaming mini-boss gives 2.
  - A week at home heals 50% PV (`hub.idle_hp_relief_pct`).
  - Médica Josefina's heals are raised.
  - The provisions card warns when the kit doesn't fit in the alforja.
  - The bot hires one healer per 4 heroes.
  - Docs: `docs/playtests/2026-12-19-p6-52.md`, doc 04 §1.3/§3.6, CHANGELOG.
- **Verified:**
  - Validator 0 errors; run_tests 47/47.
  - Soaks on seeds 1–3, same bot, before → after:
    - overall 86% → 96%;
    - Sótanos Aprendiz 67% → 91%;
    - weeks to the finale 91/43/48 → 35/31/38.
  - Campeón is 58–72% in the sim in every region.
  - Not verified: infernal gear purchases on the final data; the soaks use only 3 seeds.
- **Decided for the owner:**
  - Veterano's level cap is data.
  - The Aprendiz stress cut.
  - The PV recovered at home.
  - The Fragmentos numbers.
  - The Campeón Sótanos changes.
  - The Josefina numbers.
  - Not keeping the harsher Veterano (×1.3 / ×1.2) or the steeper Aprendiz scaling. They made walls, and a wall is worse for the sign-off playthrough than a game a little too easy.
- **Next step:** P7-07 works through "Left for P7-07" in the report:
  - region-specific enemy numbers for Bosque / Pueblo Aprendiz and the Portón (the bot clears 96–100%, band 85–90);
  - re-measure Veterano with ≥ 10 seeds;
  - make Campeón reachable in the Pueblo and the Ruinas;
  - class parity (Pistero high; Artesano, Cafetalera and Josefina low);
  - decide whether the bot or the targets change for `broke` / `class_top`.

## 2026-12-20 (95) — P6-53: stability soak
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-53 done.
- **Changed:**
  - `tools/soak_campaigns.gd` now counts an expedition that never ends as `stall`.
  - `tools/playtest_campaign.gd`'s `campaign_end` records `stuck`.
  - Report: `docs/playtests/2026-12-19-p6-53.md`.
- **Verified:**
  - 45 soak sessions on snapshot worktrees of 4bb98c7 and 8f3bdac. They covered full campaigns, the direct route, Veterano starts, level 3 and 5 starts, single regions, and Campeón at level 6.
  - 100% crash-free (target > 98%), no SCRIPT ERROR or softlock, and 30 of 30 full campaigns reached the finale.
  - Fixtures v19–v22 are complete and `test_save_migration` passes. The validator reports 0 errors and the full suite 47/47.
- **Decided for the owner:**
  - A "stall" is an expedition past the bot's frame limit.
  - Sessions cut off by a container restart are not counted.
  - No v23 fixture until the next save bump.
- **Found (passed to P6-52 / P7-07):**
  - The Portón is always played on Aprendiz and cleared 96% of the time, so it may be too easy.
  - The bot never reaches Campeón in the Pueblo Fantasma or the Ruinas.
  - `--targets` fails `broke` (18.6%) and `class_top` (tecnologo 77%).
- **Next step:** P6-60 (the owner's Alpha sign-off) once P6-52 is done. Rerun the soak after any big change, giving each driver its own `--out` log.

## 2026-12-19 (94) — P8-04: store and press material
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-04 review. The capsules wait for the key art, which the orchestrator generates and picks; the owner reads the texts.
- **Changed:**
  - `tools/screens/store_shots.gd` takes 8 clean 1920×1080 shots under xvfb into `docs/press/screenshots/`.
  - `tools/press_capsules.py` makes the Steam header, small, main, vertical and library-hero capsules plus a logo from `assets/press/key_art.png` and `capsule_tall.png`.
  - Game icon: `assets/icon.png` and `assets/icon.ico`, cut from the Cadejo portrait. The Windows export embeds it without rcedit.
  - `docs/press/README.md` (press kit), `store_page.md` (ES/EN texts, content notes, AI disclosure, requirements, tags) and `trailer_shotlist.md`.
  - The validator now errors on a `docs/press` PNG without metadata.
  - Docs: doc 10 "Builds" and the CHANGELOG.
- **Verified:** validator 0 errors; run_tests 46/47. `test_fragmentos` failed while P6-52 was changing the Fragmentos numbers and passes when rerun. Every screenshot checked by eye. Not checked: the icon in a real Windows window.
- **Decided for the owner:**
  - Icon: the Cadejo head in a gold frame.
  - Ratings aimed at ESRB T / PEGI 12; the store lists Spanish only until `en.po` is complete.
  - Requirements: 4 GB RAM, Vulkan, 200 MB disk.
  - The capsule font is a system serif for now.
- **Decisions needed:**
  - A licensed display font for the capsules.
  - The final AI-content disclosure wording.
  - Fill in the `<propietario>`, contact and price placeholders.
- **Found:** most armor icons in `assets/items` show a person rather than the item. A new task, P8-08, covers redrawing them.
- **Next step:** pick the key art, then run `python3 tools/press_capsules.py` and commit `docs/press/capsules/`.

## 2026-12-19 (93) — P7-09: telemetry targets
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-09 review (the owner reads the seven bands in doc 06 §4).
- **Changed:**
  - Seven Beta exit targets with bands in doc 06 §4:

    | Target | Band |
    |---|---|
    | `week2` | ≥ 75% |
    | `bank_slope` | −250 to +1 500 ₡/week |
    | `broke` | ≤ 15% |
    | `class_top` | ≤ 65% |
    | `class_count` | ≥ 8 |
    | `deaths` | 0.05–0.25 per expedition |
    | `crash_free` | ≥ 98% |

  - `tools/telemetry_report.py --targets [path] [--no-fail]` prints each target against its band.
  - New telemetry event `campaign_start`.
  - `tools/test_telemetry_report.py` is a Python unittest that keeps doc 06 and `TARGETS` in step.
  - Bot run written up in `docs/playtests/2026-12-19-p7-09.md`.
- **Verified:** validator 0 errors; Python unittest OK; full suite 47/47.
- **Bot results** (4 × 16 weeks):

  | Target | Result | Verdict |
  |---|---|---|
  | `week2` | 100% | PASS |
  | `bank_slope` | +27 ₡/week | PASS |
  | `class_count` | 10 | PASS |
  | `crash_free` | 100% | PASS |
  | `broke` | 25% (1 of 4, one-week dip) | FAIL |
  | `class_top` | 87% (montador, from the starting four) | FAIL |
  | `deaths` | 0.03 per expedition (the bot is very careful) | FAIL |

  These are inputs for P7-07.
- **Decided for the owner:**
  - Every band (sources: doc 04 §4–5, doc 06 §7).
  - "Broke" means any week ends under 500 ₡.
  - Deaths count as a failure at both ends of the band.
- **Next step:** P7-07 decides whether the three failures are bot habits or real balance problems: run more sessions, `--party` per class and a less careful bot, then tune.

## 2026-12-19 (92) — P7-08: QA regression suite
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-08 review (the screenshot diff runs against a real release baseline at the next release candidate).
- **Changed:**
  - UI smoke tests per screen, which press every button, close the screen and check for orphan nodes: `tests/test_screens_title.gd`, `_hub.gd`, `_expedition.gd`, with the helpers in `tests/screens_lib.gd`.
  - Seeded tests: `run_tests.gd -- --seed N|random` (`SaveService.seed_from_args`). A failure prints the line that replays it.
  - `run_tests.gd -- --long` adds a 2-session soak and `perf_probe`.
  - `tools/screens.gd` writes 28 deterministic screens to `build/screens` (not committed); `tools/screens_diff.py` compares two sets.
  - `ui_audit` now covers the town-event card and the ending screen.
  - The flaky `test_upgrades` was a real bug: curio gifts and the roaming bounty could hand out infernal gear. Fixed in `apply_event_outcome`.
  - The ending screen fits at text size 1.3.
  - Docs: doc 10 "QA", doc 14 §2 step 4, CHANGELOG.
- **Verified:**
  - Validator 0 errors; full suite 47/47 (213 s, seed 1).
  - The screen tests also pass on seeds 7, 99 and a random seed.
  - `--long` passes.
  - `ui_audit`: 68 screens, 2 findings. The Ajustes card is 11 px too tall at text size 1.3; that went back to the P7-10 agent to fix.
- **Decided for the owner:**
  - Screenshots stay out of git, in `build/screens`.
  - `--long` runs `perf_probe --skip-imports`.
  - The default test seed is 1.
  - The infernal-gift bug was fixed at its source.
- **Next step:** at the next release candidate, run doc 14 §2 step 4 (`screens.gd` on the last tag and on the candidate, then `screens_diff.py`), then P7-08 → done.

## 2026-12-19 (91) — P7-10: accessibility pass
- **Agent / branch:** Claude Code (orchestrated subagent) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-10 review (the owner plays a fight and the town with the keyboard only and looks at the a11y screenshots).
- **Changed:**
  - Colour-blind marks: ▲/▼ on statuses, buffs, quirks and bad bullets; room letters P/T/C/F/J on the map; skill kind marks (× + ^); ×/+/▼ over fighters you can pick; ↓/↑ price arrows; badge letters chosen by contrast.
  - `scripts/ui/contrast.gd` + `tests/test_contrast.gd`: WCAG ratios; two log reds fixed to #e06050.
  - Focus ring (3 px, `UiTheme.FOCUS`).
  - Keyboard play:
    - Town: Tab moves between buildings; Enter or Space opens one; Esc closes it.
    - Map: arrow keys move; 1–4 open the hero cards.
    - Fight: 1–9 hotkeys, shown on the buttons; ←/→ change the target; arrows or Tab move the target cursor, Enter confirms, Esc cancels or goes back.
    - Events: the first choice takes focus.
    - `tests/test_keyboard.gd` plays a whole fight with keys only.
  - Settings `reduced_motion` ("Reducir movimiento").
  - Portraits get mipmaps and are drawn small with `TooltipCard.small_picture`.
  - Expedition stat lines: PV on its own line, then Estrés · Resolución.
  - Also: the Glosario entry `teclado`, `tools/screens/a11y_screenshot.gd`, doc 10 "Accessibility", AGENTS §6, CHANGELOG.
- **Verified:** validator 0 errors; full `run_tests` 47/47; `perf_probe` PASS (`texture_import --check` 0 files differ); screenshots checked under xvfb. Not tried on real hardware.
- **Decided for the owner:**
  - Fight hotkeys are 1–9, not letters (M and I are already taken).
  - Arrow keys are read before the GUI on the map and in fights; Tab moves focus.
  - ▼ means bad, ▲ means good.
  - Reduced motion makes motions ×2 faster rather than removing them.
  - Only hero portraits get mipmaps.
- **Decisions needed:** none blocking (the enemy-portrait mipmaps can be added if they shimmer).
- **Next step:** the owner plays one fight and the town with the keyboard only and turns on Ajustes → Reducir movimiento; then P7-10 → done.

## 2026-12-19 (90) — P7-05b: data texts in the catalog, English stub
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-05b review, P7-05 review.
- **Changed:** data texts (names, descriptions, flavor in `data/*.json`) are in the catalog with msgid = Spanish and msgctxt `data:<file>:<path>:<field>`, translated where the data loads (`I18n.keep` / `I18n.localize`; `I18n.relocalize()` on a language change; `I18n.data` for one-off lookups); `tools/extract_strings.py` adds data texts and plurals and merges every `locale/*.po`; `locale/en.po` stub (38 strings: title, Ajustes, combat bar, Sótanos, Agua bendita); plural/gender suffix hacks → `I18n.tn` / `tr_n`; articles as translatable rules; `scripts/domain/result_tone.gd` tags result lines instead of keyword-matching Spanish; ClassUnlocks builds from `RegionProgress.lock_parts()`; tests extended; doc 10 "Localization" (adding a language), CHANGELOG, AGENTS.
- **Verified:** validator 0 errors; full suite 42/42; English screenshots of title, Ajustes and a fight.
- **Not verified / risks:** a human playtest in either language. **Code must never compare data text** (it is already in the shown language); copies made before a switch keep their old language until rebuilt.
- **Decided for the owner:** translation applied at load (≈20 loader changes instead of ≈300 display edits); English is a stub only, so a real translation is future work.
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (89) — P7-06: performance and memory budget
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-06 review (look at the lossy-compressed art in a real window).
- **Changed:** `tools/perf_probe.gd` (real title → town → map → 4-vs-4 fight flow, N expeditions in a row, leak growth, late-campaign save, import-setting check; exits 1 over budget); `data/perf_budget.json` (budgets + per-folder texture import rules); `tests/test_perf_budget.gd` (~25 s); `tools/texture_import.py` (`.import` files are git-ignored, so it writes the rules into them; `tools/build.sh` runs it); leak fixes: `GameState._tex_cache` no longer pins imported textures, the hub's unused `Ground` node is freed; doc 13 §7, doc 10 Builds, `docs/playtests/2026-12-19-perf.md`, `docs/playtests/2026-12-19-texture-audit.md`, CHANGELOG.
- **Results:** town texture memory flat at 33 MB over 10 expeditions (was 66 → 145 MB); orphan nodes 21 → 0; `.pck` 115 → 35 MB; late-campaign save 113 KB, ~10 ms save / ~25 ms load.
- **Verified:** validator 0 errors; full suite 41/42 (the failure was the new test's own label containing "SCRIPT ERROR", renamed and rerun alone); probe headless and under xvfb; Linux build + smoke.
- **Not verified / risks:** a real GPU; the Windows build. **After a pull, run `python3 tools/texture_import.py` then `godot --import`**, or the editor keeps the old import settings.
- **Decided for the owner:** lossy WebP 0.85 for opaque art (enemies, portraits, events, backgrounds); sprites capped at 512 px; budgets in data.
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (88) — P7-05a: UI strings through tr()
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-05a review; P7-05 in-progress (P7-05b todo).
- **Changed:** ~1,300 player-facing strings in `scripts/` go through `tr()` / `I18n.t()` (`scripts/domain/i18n.gd`) with the Spanish as the key; `# i18n` marks const label lists translated where shown; `tools/extract_strings.py` (+ `tools/gd_lex.py`) writes `locale/messages.pot` and an identity `locale/es_CR.po` (`--check` lint, `--audit`); `check_i18n` in the validator (exceptions: `# notr`, `# notr-file`, `tools/i18n_allowlist.txt`); catalog registered in project.godot (fallback es_CR) and the export; `Settings.language` + Idioma in Ajustes (only languages with a catalog); `tests/test_i18n.gd`; doc 10 "Localization", AGENTS §6, CHANGELOG.
- **Verified:** validator 0 errors; full suite passed except one flaky `test_upgrades` check ("…paid with colones and Fragmentos": failed once, passed 5/5 alone); ui_audit 0 findings on 60 screens; screenshots unchanged.
- **Not verified / risks:** a real second language (P7-05b). Spanish-only code paths (plural/gender endings built in code, article helpers, `_result_tone` keyword lists, ClassUnlocks string cutting) are listed in doc 10 for P7-05b. The flaky test_upgrades check goes to P7-08.
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (87) — P6-51: the campaign bot plays the whole campaign
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-51 review.
- **Changed:** `tools/playtest_campaign.gd` (region × difficulty choice by campaign goal: next Portón act, missing portal component, uncleared region; plays the acts and chooses an ending; learns class skills and sets loadouts each week; spends idle Reliquias before ranks and gear; sells unused loot so the kit fits; progress table and `campaign_end` telemetry; `--quiet`); `tools/sim_policy.gd` `loadout_value`; new `tools/soak_campaigns.gd` (one campaign per process, `soak_session` lines: ok / crash / timeout / script_error; `--sessions`, `--hours`); `tools/telemetry_report.py` (crash-free rate, progress, missions by region · difficulty); doc 09 §9, doc 10 "Campaign bot and crash soak"; `docs/playtests/2026-12-19-p6-51.md`.
- **Verified:** validator 0 errors; tests 40/40; 3 soak campaigns (seeds 1–3) all won, in weeks 42 / 48 / 60; crash-free 3/3.
- **Findings for P6-52:** outside the Sótanos Aprendiz clears 100% and Veterano 92% (bands 85–90 / 70–80); the Sótanos are the hardest place for fresh recruits (73%; Sótanos-only 36%); Ruinas Veterano (level-6 minimum) is a 15–36-week grind wall for the last component; colones pile up late (20–122k ₡), no infernal gear bought; Campeón is never needed; the alforja fills with loot by week ~13 (earlier long-run baselines carry this bot bug).
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (86) — P8-06: live-ops framework (seasons, trinket sets); Luz bar colour
- **Agent / branch:** Claude Code (cloud; task agent + orchestrator) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-06 review.
- **Changed:** seasons in `data/modifiers.json` (rules `scripts/domain/modifiers.gd`, `GameState.active_modifier()`; `selection` first_enabled or rotation, from `GameState.week`, no save change); 3 examples, all off (Temporada de lluvias, Feria de la calle, Mes de los difuntos); hooks on Luz drain, drops, colones found, stress, shop prices, town-event gold, Reliquias, enemy PV by family; chip + tooltip on the town banner and expedition top bar. Trinket sets in `data/item_sets.json` + `set` on accessories (`scripts/domain/item_sets.gd`), example *Atuendo de sabanero* (Faja + Pañuelo rojo de sabanero, live), shown on the item and hero cards. Validator `check_modifiers` / `check_item_sets`; `tests/test_modifiers.gd`; Glosario `temporadas` / `juegos`; doc 14 §6.1–6.2, doc 04 §9, AGENTS §4, CHANGELOG. Orchestrator: the Luz bar in the expedition top bar is styled (warm gold at 100, dull ember at 0; it was Godot's flat grey and read as empty).
- **Verified:** validator 0 errors; full suite 40/40; smoke + test_ui after the Luz bar change; screenshots.
- **Decided for the owner:** the example set ships live (a small bonus for wearing both sabanero pieces); the seasons ship off (a patch turns one on with `enabled: true`).
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (85) — P7-04: tooltip and readability audit
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-04 review (look at the hub, a fight and the victory screen at "Muy grande").
- **Changed:** one font-size path in `scripts/ui/tooltip_card.gd` (`set_font_size`, `fit_font_size`, `rescale_fonts`; 13 scripts moved onto it; Settings rescales open screens at once); `tools/ui_audit.gd` + `tools/ui_audit_lib.gd` (30 screens at text 1.0 and 1.3: icons without tooltips, clipped/off-screen text, unscaled fonts); report `docs/playtests/2026-12-19-ui-audit.md` (406 → 0); tooltips on portraits, building pictures, stats, dropdowns, victory badges; large-text layout fixes in the hub bar and banner, the expedition bottom panel (skills row is an HFlowContainer), the alforja (6 columns), stage height; the victory page scrolls (its button was off screen after a first boss); `tests/test_ui_audit.gd`; AGENTS §6, CHANGELOG.
- **Verified:** validator 0 errors; full suite 39/39; audit clean at 1.0 and 1.3; screenshots checked.
- **Not verified / risks:** the ending screen and the town-event card aren't in the audit; label-on-label overlap isn't detected.
- **Decided for the owner:** at large text the hub hides the banner title and the Región/Dificultad labels and shortens the counters ("6 R · 0 F"); floating combat numbers are an accepted exception.
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (84) — P8-02: crash and bug reports
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-02 review.
- **Changed:** `BugReport` autoload (`scripts/autoload/bug_report.gd`: `user://session.lock` unclean-exit check, `crash_detected` telemetry, the title crash card, `make_report()` zip via ZIPPacker to `user://reports/` + desktop: saves, telemetry, newest 2 logs, settings, `info.txt`); `scripts/ui/report_card.gd` (path, "Abrir carpeta", "Abrir página de reportes"); "Reportar problema" in Ajustes; file logging on in project.godot; SaveService newer-save guard (never loads or overwrites a save above SAVE_VERSION; card Salir / Empezar otra campaña → `save.newer-v<N>.json`); `tests/test_reports.gd`; docs 14 (§4, §5.1 resolved), 15 §0, CHANGELOG, AGENTS §6.
- **Verified:** validator 0 errors (11 picture warnings); full suite 39/39; screenshots of the crash, saved, newer-save and Ajustes cards.
- **Not verified / risks:** an exported Windows build (real logs, `shell_open`, a killed process → crash card). Editor runs skip the crash check (`-- --crash-card` forces it).
- **Decided for the owner:** the crash card uses usted like the rest of the game; the issues URL is `BugReport.ISSUES_URL` (doc 15's placeholder); on Linux a lock whose process is alive counts as a second copy, not a crash.
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (83) — P8-01: export builds
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-01 review (the Windows build is exported but was not run).
- **Changed:** `export_presets.cfg` (Windows Desktop + Linux, x86_64; includes `data/*.json`, `data/regions/*.json`, `assets/town/painted/layout.json`, `assets/audio/CREDITS.md`; excludes docs/tools/tests/build/.github/metadata/root `.md`); `tools/build.sh` (template cache, `build/<platform>/`, Windows version fields from project.godot, Linux smoke, sizes); `scripts/bootstrap/smoke_check.gd` (`-- --smoke`: data in the pack, title → town → one Sótanos expedition, `SMOKE ok|FAIL`, ~10 s; also works in the editor); `main.gd` hook; `SaveService.is_script_run()` covers `--smoke`; `.gitignore` `build/`; doc 10 "Builds", doc 14 links, CHANGELOG.
- **Verified:** validator 0 errors; 37/37 tests; `tools/build.sh` exit 0 with SMOKE PASS; pack contents checked (1,667 files). Windows 217 MB, Linux 183 MB.
- **Not verified / risks:** the Windows build on Windows. Any new non-resource file read at runtime must match `include_filter`.
- **Decided for the owner:** no macOS for now (the universal template needs "Import ETC2 ASTC", a full reimport; steps in doc 10); no data-only `.pck`; no exe icon yet (P8-04 makes one).
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (82) — P7-02: guided first week (tutorial hints)
- **Agent / branch:** Claude Code (cloud; task agent + orchestrator) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-02 review (a person should read the 22 texts and play a fresh campaign with hints on).
- **Changed:** `data/hints.json` (22 hints, each with a Glosario link), `scripts/domain/hints.gd`, `scripts/ui/hint_card.gd` (top-left, never blocks; "Entendido", "Ver en el Glosario"); `GameState.hints_seen` (save v23; `tests/fixtures/save_v22.json` added first); `Settings.hints_active()` (off in `-s` runs unless a test sets `hints_in_script_runs`); "Reiniciar consejos" in Ajustes; one-line `HintCard.fire(self, trigger)` hooks in the hub, expedition screen and combat controller; validator `check_hints`; `tests/test_hints.gd`; test_story accepts v22+; AGENTS §6, doc 10.
- **Verified:** validator 0 errors; full suite passed (after the test_story fix); screenshots of town, map, fight, turn and trap hints.
- **Not verified / risks:** a real windowed session. In a fight the card covers the top edge of the back-row enemy frames.
- **Decided for the owner:** top-left corner; combat never pauses for a hint; the provisions hint shows inside its dialog; the first fight is split into three hints; **a save from before v23 starts with every hint seen** (orchestrator's call: that player knows the game; Reiniciar consejos brings them back).
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (81) — P8-03, P8-05: release process, CHANGELOG, issue forms, triage
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P8-03 review, P8-05 review.
- **Changed:** `docs/14-release-process.md` (semver vs SAVE_VERSION, RC checklist, CHANGELOG conventions, 72-hour hotfix checklist, save compatibility and rollback, content-patch checklist, agent vs owner); `CHANGELOG.md` (0.7.0-beta); `.github/ISSUE_TEMPLATE/` (bug_report, balance, feedback, config); `docs/15-feedback-triage.md` (S1–S4, labels, weekly routine, issue → plan task); `docs/README.md`; AGENTS §6.
- **Verified:** validator 0 errors; docs only.
- **Not verified / risks:** issue forms render only once on `main`; doc 14 refers to `tools/build.sh` (P8-01), the report zip (P8-02) and the soak runner (P6-53), still being built. `apply_save_data` has no guard against a save from a newer version (doc 14 §5.1; for P8-02).
- **Decided for the owner:** semver rules (hotfix = patch, content/feature = minor, launch 1.0.0, `-rc.N`); tags `vX.Y.Z` pushed by the owner; issue forms in Spanish; issues URL `github.com/betexcr/darkest-tico/issues/new/choose` as a placeholder (a private repo needs a public tracker); labels to be created by the owner (`gh api` command in doc 15).
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (80) — P7-01: title screen, settings and credits
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-01 review (real fullscreen switch and combat-speed feel need a real window).
- **Changed:** title screen before the town (`scenes/bootstrap/title_screen.tscn`, `scripts/bootstrap/title_screen.gd`: Continuar / Nueva campaña with confirm / Ajustes / Créditos / Salir; `v0.7.0-beta` from `application/config/version`); `Settings` autoload (`scripts/autoload/settings.gd`, `[settings]` in `user://settings.cfg`: fullscreen, combat speed ×1–×3, text size 0.9–1.3, screen shake, show_hints; off in `-s` runs); `scripts/ui/settings_card.gd` (Ajustes / Créditos; volume slider shared with `volume_button.gd`); `SaveService.new_campaign()` (also the DEV reset); hub Esc / "Menú" pause card; visible empty check boxes in `ui_theme.gd`; `tests/test_title_settings.gd`; `tools/screens/title_screenshot.gd`; AGENTS §6, doc 10.
- **Verified:** validator 0 errors; test_title_settings 52/52; full suite passed except test_glossary while P7-03 was mid-edit (it passes now).
- **Not verified / risks:** labels that set their own font sizes outside `CardScript.label` ignore "Tamaño del texto" (P7-04); open cards don't rebuild on a size change; `assets/audio/CREDITS.md` must be in the export (P8-01).
- **Decided for the owner:** hub "Salir" became "Menú"; title subtitle "La hacienda del abuelo, los espantos de los cuentos y una deuda que no se paga sola."; a Créditos line "Programado con ayuda de Claude Code (Anthropic)".
- **Next step:** see the newest entry above this one.

---

## 2026-12-19 (79) — P7-03: in-game Glosario
- **Agent / branch:** Claude Code (cloud; task agent under the orchestrating session) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P7-03 review (a person should read the Spanish entries). Owner mandate 2026-12-19: everything pending without asking, except music and voices; P7/P8 broken down in the plan.
- **Changed:** `scripts/ui/glossary_card.gd` (searchable card: categories, entries, detail, "Ver también"; `GlossaryCard.open(host, start)`), `scripts/ui/glossary_button.gd` ("?" + F1 in the hub banner and the expedition top bar; opens on Estados in a fight), `data/glossary.json` (33 hand entries, `{balance.path}` placeholders read at runtime), generated entries for statuses, elements, families, difficulties, Luz tiers and buildings; validator `check_glossary`; `tests/test_glossary.gd`; AGENTS §6.
- **Verified:** validator 0 errors; full suite 36/36; screenshots over hub, map and combat.
- **Not verified / risks:** a test that `preload`s anything reaching `tooltip_card.gd` fails to compile (it uses the `GameState` autoload) and then hangs; load such scripts at runtime in tests.
- **Decided for the owner:** element entries don't list who is weak (the Lentes reveal that); bosses left out of family examples; numbers outside balance.json left out of hand text.
- **Next step:** see the newest entry above this one (other P7 tasks are running in parallel).

---

## 2026-12-17 (78) — P6-50: the beds start at 16
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-50 review. P6-42 review (art queued). P6-21 / 22 / 23 / 25 still on art.
- **Changed:**
  - `data/upgrades.json`: *Dormitorios de Cuadrilla* base 30 → 16, levels 22 / 30 / 40 (prices unchanged). Owner 2026-12-17: "start lower" so the upgrade matters.
  - `tests/test_upgrades.gd`, `tests/test_balance.gd`: expect 16 / 22.
  - Doc 02 §3, plan P6-50, AGENTS.md §4 (Recruits and building-upgrade lines).
- **Verified:** `validate_data.py` 0 errors (22 picture warnings). All 34 test files pass.
- **Not verified / risks:** an old save with more than 16 heroes keeps them all; it just can't hire (or take event recruits) until a bed frees up or the upgrade is bought. No migration needed.
- **Decisions needed:** infernal gear prices; *Fragua Infernal* / *Puesto de Medianoche* costs (handoff 77).
- **Next step:** P6-51 — open `tools/playtest_campaign.gd` `_hub` and find why the bot leaves Reliquias unspent (it bought ~5 upgrade levels in 32 weeks, docs/playtests/2026-12-17-p6-50.md).

---

## 2026-12-17 (77) — P6-50: full meta progression
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-50 review. P6-42 review (owner OK on the endings; art queued). P6-21 / 22 / 23 / 25 still on art.
- **Changed:**
  - `data/upgrades.json`:
    - Terminal: *Rutas Regionales*, *Dormitorios de Cuadrilla* (the beds: the owner's 30, then 35 / 40 / 45; replaces `limits.roster_cap`), *Veteranos Recomendados*.
    - Clínica: *Archivo de Costumbres*, *Equipo Médico-Ritual* (EBAIS), *Sala de Pacientes*.
    - Pulpería: *Despensa Central*, *Cuenta en la Pulpería*.
    - Fragmentos last levels on five older tracks.
    - *Fragua Infernal* (Taller) and *Puesto de Medianoche* (Feria).
  - `data/items.json`: 11 infernal pieces (`fragmentos`).
  - `data/balance.json`: `upgrades.veteran_recruit_chance`; `limits.roster_cap` removed.
  - `scripts/autoload/game_state.gd`:
    - `roster_cap` / `recruit_pool_size` / `inventory_slots` read the tracks;
    - `_season_recruit` is shared with the town event's veteran;
    - Pulpería discount, EBAIS discount, Clínica discount and extra treatments;
    - `item_fragmentos` / `is_infernal`; late gear on top of the Taller / Feria stock; buying spends Fragmentos.
  - `scripts/domain/quirks.gd`: treatments are counted (an old save's `true` counts as one).
  - `scripts/domain/building_upgrades.gd`: texts for the new effects.
  - `scripts/hacienda/hacienda_hub.gd`: Mejoras on the Terminal / Clínica / Pulpería pages; the Clínica line follows *Sala de Pacientes*.
  - `scripts/ui/shop_slot.gd`: shows "+2F" and refuses without Fragmentos.
  - `tools/validate_data.py`: new effects, whole numbers, the required roster_cap track, item `fragmentos` rules, no infernal drops.
  - `tools/playtest_campaign.gd`: the bot buys the new tracks and infernal gear; the report lists the tracks bought.
  - `tests/test_upgrades.gd`: P6-50 block. `tests/test_balance.gd`: the cap.
  - `tools/art_manifest.json`: 11 item icons, seeds 7600–7700, all under 77 tokens.
  - Docs: doc 02 §3 / §6 / §8.x / §11, doc 04 §1.3, AGENTS.md §4, `docs/playtests/2026-12-17-p6-50.md`.
- **Verified:**
  - `validate_data.py` 0 errors (22 warnings: the pictures still queued).
  - `tests/run_tests.gd` 34 of 34.
  - Screenshots of the Terminal, Clínica, Pulpería and Taller pages.
  - Bot campaigns against the commit before P6-50: 53% vs 46% cleared, inside the noise.
- **Not verified / risks:**
  - In ordinary bot campaigns the bot rarely affords any upgrade, so the new tracks were only bought in runs that started rich (see the playtest report).
  - The infernal pieces have no icons yet: the shop shows the name in their place.
- **Art chain:** `$S/chain.py` now also has a `p650_icons` step. `$S/chain_after.sh` restarts the chain once the current run ends, so the icons are made after the P6-42 grids.
- **Decisions needed:**
  - Should *Dormitorios de Cuadrilla* start lower than 30 so the track matters? I kept the owner's 30 from 2026-11-15.
  - Are the infernal gear prices OK (1400–3000 ₡ + 1–2 Fragmentos)?
  - Are *Fragua Infernal* / *Puesto de Medianoche* too dear (3 R + 2000–2500 ₡ + 2 F)?
- **Next step:**
  1. Commit face-passed sprites as they land.
  2. When `$S/p642/por` has the grids, install the P6-42 art and add the `porton.json` backgrounds.
  3. When `assets/items/` gets the 11 icons, commit them.
  4. Then P6-51 (campaign bot for the whole campaign): start in `tools/playtest_campaign.gd` `_hub`, and look at why the bot keeps 15–25 Reliquias idle.

## 2026-12-17 (76) — P6-42: final arc (El Portón del Pacto, three acts, branching finale)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-42 review (art queued). P6-30 done (owner: "Events look good"). P6-21 / 22 / 23 / 25 still on art.
- **Changed:**
  - `data/enemies.json`: 6 enemies:
    - the three Notarios (`council`);
    - the Custodio del Portón;
    - El Corazón del Portón (size 2, `ends_fight`, summons, arena phases);
    - El Pacto del Abuelo (size 2, cycle, clone).
  - `data/story.json` `finale`: 3 acts, 3 endings, epilogue.
  - `data/regions.json` + `data/regions/porton.json`: the final region (`final: true`, `unlock.story` / `closed_by`).
  - `scripts/domain/story.gd`: acts, endings, `region_for_act`; the mutations end with `pact_ended`.
  - `scripts/domain/region_progress.gd`: `story` / `closed_by` unlocks.
  - `scripts/autoload/game_state.gd`:
    - act and finale flags in `record_region_clear`;
    - `start_mission` applies the act;
    - `choose_ending`, `available_endings`, `finale_pending`, `campaign_won`.
  - `scripts/combat/combat_controller.gd`: council reactions, phase `light` / `stress_party` / `shuffle_party` / `spawn`, `ends_fight`.
  - `scripts/expedition/ending_screen.gd` (new): the finale choice and the ending page. `main.gd` opens it.
  - `victory_screen.gd` and `hacienda_hub.gd`: act lines.
  - `tools/validate_data.py`: council, ends_fight, arena phase keys, final region, finale checks.
  - `tools/sim_combat.gd`: `--act N`.
  - `tools/sim_policy.gd`: the best attack is always taken (the −1 floor left heroes idle against an immune boss).
  - `tools/art_manifest.json`: 6 enemy portraits, 2 Portón backgrounds, 3 ending pictures (not generated yet).
  - Docs: doc 05 §3.3 and AGENTS.md §4 / §6.
  - `tests/test_final_arc.gd` (new).
- **Verified:**
  - `validate_data.py` 0 errors, 11 warnings (the 11 queued pictures).
  - `tests/run_tests.gd` 34 of 34.
  - Sims (300 fights per row, `--gear`):

    | Fight | Veterano Lv4 R3 | Campeón Lv6 R4 |
    |---|---:|---:|
    | Act I | 92% | 87% |
    | Act II | 84% | 78% |
    | Act III | 80% | 70% |

    The Ruinas boss is unchanged after the policy fix (99.7%).
  - Ending screen screenshotted (choice page with *Cerrar* greyed out and its hint, and the *Romper* page). It uses the fallback background until `porton_bg` / `ending_*` exist.
- **Not verified / risks:**
  - The sim's `--gear` gives every hero the same oscuridad weapon (the dearest one), so bosses that resist oscuridad read harder than they will for a mixed party.
  - `porton.json` has no `background` / `combat_background` yet. Add them once `bg_porton_*` are picked.
- **Art chain:** `$S/chain.py`, log `$S/chain.log`. Restart it with `nohup setsid python3 $S/chain.py &`. In order:
  1. the face pass for the remaining heroes;
  2. the P6-21 sprites redone without the bike, then the P6-22 / 23 sprites, each followed by its face pass;
  3. the P6-30 retry grids (`$S/p630/por`);
  4. the P6-42 grids (`$S/p642/por`, 4 seeds each).
- **Decisions needed:**
  - ~~Are the final-arc texts and the three endings OK?~~ Owner 2026-12-17: "Endings look good" (texts, endings and the Act III weight accepted).
- **Next step:** commit face-passed sprites as they land. When `$S/p642/por` has the grids, pick a seed per entry and install it with its metadata (`assets/enemies/`, `assets/ui_bg/`). Add `"background": "res://assets/ui_bg/porton_bg.png"` and `"combat_background"` to `data/regions/porton.json`. Then P6-50 (full meta progression, `data/upgrades.json`).

## 2026-12-17 (75) — P6-30: events (counts, five boss town events); P6-23 portraits
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-30 review. P6-23 in progress (portraits are in, the sprites are queued). P6-21 / 22 / 25 are still waiting on art.
- **Changed:**
  - `data/town_events.json`: 5 boss events with `requires.cleared`:
    - *Las cajas de la bodega*;
    - *Vuelven los arrieros*;
    - *Los peones pagan la fiada*;
    - *Callan las campanas*;
    - *El yunque frío*.
  - `scripts/domain/town_events.gd`: `eligible` checks `cleared`.
  - `scripts/autoload/game_state.gd`: `draw_town_event` passes the cleared regions.
  - `tools/validate_data.py`:
    - `requires` keys;
    - one boss event per region;
    - at least 120 dungeon events, at least 25 per region pool, none left out of every pool.
  - `tests/test_town_events.gd`: boss event cases.
  - Docs: doc 02 §12.2, doc 07 §5.2, plan.
  - `assets/events/`: 5 new pictures (`tools/art_manifest.json` `event_*`, seeds 7059–7063).
  - P6-23:
    - owner-picked portraits: Pescador D 1503, Pescadora B 1511, Sabanero D 1523, Sabanera A 1530;
    - sprite looks updated to match them.
- **Verified:** `validate_data.py` 0 errors, 0 warnings; `tests/run_tests.gd` 33 of 33.
- **Not verified / risks:** two of the new pictures miss the brief. *Callan las campanas* shows a northern-European gothic town, and *El yunque frío* has no anvil. I changed both subjects in the manifest (their current `.metadata.json` still records the old prompts), and a 4-seed retry is queued after the art chain. Curios and traps still have no pictures.
- **Art chain** (the container restarted again and the old chain died). Each step leaves a `*_DONE` line in its log:
  1. `$S/fix/all3.sh`: face pass on the 12 remaining heroes. campesino_f was only missing `ailment`; that pose runs first.
  2. Same script: the P6-21 sprite redo + face pass, then the P6-22 sprites + face pass.
  3. `$S/p623/spr.sh` (waits for `P622_FACES_DONE`): the P6-23 sprites + face pass.
  4. `$S/p630/retry.sh` (waits for `P623_FACES_DONE`): the event picture grids in `$S/p630/por`.

  `$S` is the session scratchpad. If the container restarts, check which sprite folders already have `face_pass` in their metadata before rerunning `sd_faces.py`, because it does not skip characters it has already done.
- **Decisions needed:**
  - Are the five boss event texts and effects OK (all good news)?
  - Should curios and traps get pictures? That would be 121 images on CPU, about 5 hours.
- **Next step:** commit sprites as they land ("P6-25: face pass on hero sprites, in progress"). When `$S/p630/por` has the grids, pick a seed for `event_callan_las_campanas` and `event_el_yunque_frio` and copy it into `assets/events/` with its metadata. Then P6-42 (final arc): start in `data/regions.json` and doc 05 §3.3.

## 2026-12-17 (74) — P6-41: Portal preconditions (Llave del Portón)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-41 review. P6-40 / P6-24 review; P6-21 / 22 / 23 / 25 still on art (entry 71).
- **Changed:**
  - `data/story.json` `portal`: 3 components with regions and min difficulty, `clears_needed` 4, key name and text.
  - `scripts/domain/story.gd`: components, key, final-arc rules.
  - `scripts/autoload/game_state.gd`:
    - `record_region_clear` sets `comp_*`, `porton_key`, `final_arc_open`;
    - load backfills them from `regions_cleared`;
    - summary `components` / `key_done` / `final_arc_opened`;
    - `portal_components`, `portal_key_complete`, `final_arc_open`.
  - `scripts/hacienda/hacienda_hub.gd`: the Diario's *Llave del Portón* section.
  - `scripts/expedition/victory_screen.gd`: lines for components, the key and the opening.
  - `tools/validate_data.py`: portal checks.
  - `tests/test_portal_key.gd` (new); doc 05 §5; plan.
- **Verified:** `validate_data.py` 0 errors; `tests/run_tests.gd` 33 of 33; screenshot of the diary key section.
- **Not verified / risks:** nothing uses `final_arc_open()` yet; P6-42 will add the final missions behind it.
- **Decisions needed:** components only from bosses on Veterano or harder (my default, so the final arc needs harder runs)? Aprendiz would make the key come with the clears.
- **Next step:** P6-42 (final arc) needs art and three new fights. Start with `data/regions.json` (a Portal region locked on `final_arc_open`) and doc 05 §3.3.

## 2026-12-17 (73) — P6-40: narrative chapters (Diario del abuelo, mutations)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-40 review (owner to read the texts). P6-21 / 22 / 23 / 25 still on art (entry 71); P6-24 review (entry 72).
- **Changed:**
  - `data/story.json` (new): 4 chapters, the grandfather's letter, 5 memories (one per region boss), 5 mutations.
  - `scripts/domain/story.gd` (new): chapters, diary entries, mutations.
  - `scripts/autoload/game_state.gd`:
    - `story_flags` / `journal_read` (save v22, migration backfills memories from `regions_cleared`);
    - mutations in `make_enemy` for regions already cleared;
    - `complete_mission` summary `memory` / `chapter` / `mutation`;
    - diary helpers.
  - `scripts/hacienda/hacienda_hub.gd`: "Diario" banner button and dialog (scrolls).
  - `scripts/expedition/victory_screen.gd`: memory, chapter and mutation lines.
  - `scripts/expedition/expedition_screen.gd`: "mutación: …" in the enemy panel.
  - `tools/validate_data.py`: `check_story`.
  - Tests: `tests/test_story.gd` (new); `tests/fixtures/save_v21.json` (+ README row).
  - Docs: doc 05 §5, AGENTS.md §6, plan.
- **Verified:** `validate_data.py` 0 errors; `godot --import`; `tests/run_tests.gd` 32 of 32. Screenshots of the banner button and the diary dialog (xvfb).
- **Not verified / risks:**
  - The mutations make cleared regions harder; no sim was run with them. `sim_combat` starts with no clears, so its numbers are unchanged.
  - The `playtest_campaign` bot will meet them after its first boss.
- **Decisions needed:**
  - The story texts: the grandfather made a pact to save the harvests, and the three notarios hold the list. Do they fit what you want for the final arc?
  - Mutation sizes.
  - The "new hacienda event type per boss" is left to P6-30.
- **Next step:** owner reads the diary; P6-41 (portal key from 3 ritual components) can use `story_flags`.

## 2026-12-17 (72) — P6-24: class unlocks
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-24 review (owner to check the unlock list). P6-21 / P6-22 / P6-23 / P6-25 still in-progress on art (entry 71).
- **Changed:**
  - `data/heroes.json`: `unlock` on every class. 8 open: the classes from before Phase 6. Cazadora, Chamán, Pistero and Sabanero open on a region clear; the Pescador on any 3 regions; Maestra, Artesano and Cafetalera on a level-1 upgrade (Plan de Formación, Tamaño de Puestos, Marimba de Planta).
  - `scripts/domain/class_unlocks.gd` (new): rules and Spanish reasons.
  - `scripts/autoload/game_state.gd`:
    - new helpers `unlocked_class_ids`, `is_class_unlocked`, `locked_classes`;
    - recruits, the random starting party and random event heroes use only open classes;
    - `complete_mission` summary `classes_opened`; `buy_upgrade` announces arrivals.
  - `scripts/hacienda/hacienda_hub.gd` + `scenes/hacienda/hacienda_hub.tscn`: the Terminal page is now `Col/RecruitBox` + `Col/LockedBox` (the list of classes still to come).
  - `scripts/expedition/victory_screen.gd`: "Llega a la Terminal de Buses: …".
  - `tools/validate_data.py`: unlock shape, references, 8 open, starter classes open.
  - `tests/test_class_unlocks.gd` (new); docs 03, AGENTS.md §4, plan.
- **Verified:** `validate_data.py` 0 errors; `godot --import`; `tests/run_tests.gd` 31 of 31. Screenshot of the Terminal list checked (xvfb).
- **Not verified / risks:**
  - The save shape is unchanged, so there is no new fixture. A town event naming a class still brings it even if locked (today they only name open classes).
  - The bot campaigns (`playtest_campaign`) now hire only open classes; their baselines may shift a little.
- **Decisions needed:** the unlock list itself (which 8 start, and what opens each of the rest). Story-beat unlocks wait for P6-40.
- **Next step:** owner checks the list; then go on with the art queue in entry 71.

## 2026-12-17 (71) — P6-21 / P6-22 / P6-23 / P6-25: six new classes, face pass, portrait redo
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:**
  - P6-21: in-progress (data and portraits done; sprite redo queued).
  - P6-25: in-progress (face pass halfway).
  - P6-22, P6-23: in-progress (data done; art not started).
  - P6-04 was still in review when P6-21 started; P6-21–22 are its first real users.
- **Changed:**
  - `data/heroes.json`, `skills.json`, `camp_skills.json`: Pistero de Motocross, Cazadora de Cerro, Artesano de Sarchí, Cafetalera, Pescador del Pacífico, Sabanero de Guanacaste (7 skills + 6 camp skills each). Until P6-24 they join the random recruit and starter draws like any class.
  - `tools/sd_sprites.py`: per-character `ref_crop` (crops the portrait before it becomes the IP-Adapter reference; used to keep the bike out of the Pistero sprites).
  - `tools/sd_faces.py` (new): face pass on sprites (YuNet → head crop → img2img with the portrait face as reference → oval blend) and a portrait face-repair mode (`--asset --face`).
  - `tools/art_manifest.json`: redone portrait prompts and seeds, sprite looks for the new classes.
  - Portraits: `assets/portraits/campesino`, `guachiman`, `cazadora_cerro_m`, `pistero_motocross`, `pistero_motocross_f`; `assets/enemies/murcielagos_campanario`.
  - Sprites: face pass on 8 heroes so far (see plan P6-25).
  - Docs: doc 03 build notes (nos. 11–14); plan P6-21, P6-22, P6-25 (new).
- **Verified:** `validate_data.py` 0 errors (4 warnings: P6-22 portraits not made yet); `godot --import`; `tests/run_tests.gd` 30 of 30 after the P6-23 data (2026-12-17). Class sims are in the plan (each new class 97–99% at Campeón, where the base party wins 98.6%).
- **Not verified / risks:**
  - The single-ally chiva buffs (Mano de Taller) aren't measured, because the bot never casts them.
- **Decisions needed:** redo the older candle portraits? the borderline portraits (exorcista, exorcista_m, curandero_m)? pain expressions in hurt/ailment sprite faces (the face pass keeps them calm)? Canto de Arreo is a general damage buff, not beasts-only (statuses have no per-family mod): OK?
- **Next step:**
  - Let the art queue in the scratchpad finish (`fix/all.sh`: Herrero face tries → P6-22 and P6-23 portrait grids → rest of the face pass → P6-21 sprite redo + face pass). If the container is gone, rerun in this order:
    1. `tools/sd_faces.py --only <remaining heroes>`
    2. `tools/sd_faces.py --asset enemy_herrero_del_crater --face 213 148 62 64 --strength 0.6 --tries 4 --preview-dir …`
    3. `tools/sd_sprites.py --only pistero_motocross pistero_motocross_f cazadora_cerro cazadora_cerro_m --force`, then the face pass on those 4
    4. `tools/sd_local.py --only portrait_artesano_sarchi portrait_artesano_sarchi_f portrait_cafetalera portrait_cafetalera_m --try-seeds 4 --preview-dir …`, and the same for the four `portrait_pescador_pacifico*` / `portrait_sabanero_guanacaste*`
  - The owner picks the Herrero repair and the P6-22 / P6-23 portraits; then make those sprites and their face pass.

## 2026-12-02 (70) — P6-04: hero engine for the new classes
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-04 review. `main` already held P6-20 (971c4a5), so the "merge to main" had nothing new to merge.
- **Changed:**
  - `scripts/combat/combat_controller.gd`:
    - `_resolve_hero_attack` takes an Array of foes; per-target `_strike`.
    - New: `_self_move`, `_mark_moved` / `_moved` flags, `_on_kill`, `pierced_prot`, `trinket_boost_mods`, `add_expedition_buff`.
    - `vs_large_pct` in `_scaled_damage`.
  - `scripts/ui/skill_button.gd`: tooltip lines.
  - `scripts/domain/trap_rules.gd`: `party_best`, `trap_pct` in Desarmar.
  - `scripts/autoload/game_state.gd`: `drop_mult` with `loot_pct`; `scout_from` / `scout_chance` / `pending_scout_note` on entering a new room. The curio `reveal_neighbors` uses `scout_from` and now also reveals the neighbours themselves.
  - `scripts/expedition/expedition_screen.gd`: logs the scouting line.
  - `scripts/domain/camping_system.gd` / `skill_ranks.gd`: mod labels.
  - `data/balance.json`: `scouting.max_pct` 75.
  - `tools/validate_data.py`: shapes for every key; buff mods may use `trap_pct` / `loot_pct` / `scout_pct`.
  - `tools/sim_policy.gd`: multi-target sum, after-move / pierce / large / on_kill scoring, safe `self_move`, trinket boost in round 1, expedition buffs when one weak enemy is left.
  - Tests: `tests/test_hero_engine.gd` (new); `test_formation.gd` / `test_enemy_engine.gd` callers now pass an Array.
  - Docs: doc 03 note, AGENTS.md §4, plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 30 of 30; `test_hero_engine` passed 4 runs in a row. `sim_combat --runs 2000 --node all`: identical numbers to 971c4a5 (no catalog skill uses the keys). `playtest_campaign` starts.
- **Not verified / risks:**
  - No catalog skill uses the keys yet, so none of this has been played. P6-21–23 will be the first real use.
  - A multi-target skill fires at once on click (no target to pick), and the stage doesn't highlight every enemy it will hit (the tooltip says "Objetivo: todos los enemigos a su alcance").
  - The validator requires a `self_move` skill to be movable from every `use_ranks` (a lunge not from position 1, a retreat not from 4).
  - A skill's `self_stress` cost is still paid only on a hit.
  - `tools/sim_policy.gd` must not preload `combat_controller.gd`: under `-s` the GameState autoload doesn't exist at compile time. Call the controller's static helpers through `cc.` instead (this broke the sims once).
- **Decisions needed:** none new. Still open:
  - the Fragmentos economy;
  - El Herrero's and the Capataz's Campeón;
  - the unused enemy pose sprites;
  - "Chamán Bribri" naming.
- **Next step:** **P6-21**, classes Pistero de Motocross + Cazadora de Cerro (doc 03 nos. 11–12). Same recipe as P6-20 (handoff 69). Use the P6-04 keys:
  - Derrape: `self_move: -1`, `use_ranks` 2–3.
  - Patinazo: `self_move: 1`, `use_ranks` 1–2.
  - Punto Ciego: `after_move {crit}`.
  - Aceleración: a self Chiva with speed/dodge.
  - Vista de Águila: `expedition_buff {mods: {scout_pct}}`.

## 2026-12-02 (69) — P6-20: Chamán Bribri and Maestra de Escuela Rural
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-20 review (owner playtest). P6-14 merged into main before it.
- **Changed:** `data/heroes.json` (+2 classes), `data/skills.json` (+14), `data/camp_skills.json` (+12); `assets/portraits/` (chaman_bribri, chaman_bribri_f, maestra_rural, maestra_rural_m — owner picks), `assets/sprites/<those four>/` (six poses each); `tools/art_manifest.json` (portraits and sprite characters, redo settings); doc 03 notes; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 29 of 29; combat sims (Veterano level 3 and Campeón level 5) with each class in and out of the healer slot.
- **Not verified / risks:** sprites after three passes still have small inconsistencies (the Chamán carries his bag, not the staff, outside attack; the Chamana's attack staff is faint; the Maestro's ruler reads like a pointer). Not played by hand; the new classes have not been through a bot campaign. The starter party draw (2 warriors + 2 supports) now has 6 supports to draw from.
- **Decisions needed:** the in-game class name is "Chamán Bribri" / "Chamana Bribri" (doc 03 says "Shaman Bribri"; Spanish in-game) — keep? Still open: the Fragmentos economy, El Herrero's and the Capataz's Campeón, the unused enemy pose sprites.
- **Next step:** **P6-21** (classes Pistero de Motocross + Cazadora de Cerro, doc 03 nos. 11–12; depends on P6-04 — check its status first; if P6-04 is not done, take the next `todo` task whose dependencies are done). Same recipe as P6-20: a scratch `classes.py` (stats, 4 + 3 skills with Tico names, 6 camp skills, names_m/f ≥ 15 not used elsewhere), insert into `data/heroes.json` / `skills.json` / `camp_skills.json` keeping their layout, validator, viability sims with `--party`, then portraits (`tools/sd_local.py`, owner picks of 4) and sprites (`tools/sd_sprites.py`; give the weapon a raised 135° `weapon_shape` from the start — thin or forward-held weapons vanish).

## 2026-12-02 (68) — P6-14: Monje del Filo and Recolector de Diezmos (roaming mini-bosses)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-14 review (owner playtest). P6-13c merged into main before it.
- **Changed:** `data/enemies.json` (+2), `data/regions/{bosque,canaverales,pueblo_fantasma,ruinas_volcanicas}.json` (`generator.roaming`); `scripts/autoload/game_state.gd` (`roaming_enemy_name`), `scripts/expedition/map_view.gd` (tooltip names the region's mini-boss), `scripts/combat/combat_controller.gd` (generic flee line); `tools/sim_combat.gd` (`--node roaming`); `tests/test_enemies.gd` (new-roamers block); `assets/enemies/monje_del_filo.png`, `recolector_de_diezmos.png` (owner picks) + manifest; doc 05 §3.2; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 29 of 29; roaming sims in all five regions (98–100% won or fled).
- **Not verified / risks:** the sim counts a fled mini-boss as a won fight (no separate kill rate). The Monje's Bosque fight costs ~92 party stress on Campeón (the Cadejo ~44), mostly from its two Monos. Not played by hand.
- **Decisions needed:** none new. Still open: the Fragmentos economy (P6-05, they pile up in the Ruinas); El Herrero's Campeón (94.5%) and the Capataz's Campeón difficulty; delete the unused enemy pose sprites?
- **Next step:** the next `todo` P6 task whose dependencies are done is **P6-20** (classes Shaman Bribri + Maestra de Escuela Rural, doc 03 nos. 7–8, doc 08): claim it, read the class checklist at the top of P6 in `docs/12-phase-plan.md`, doc 03's entries and doc 08 (the Bribri class needs care: respectful, no caricature; ask the owner about naming and depiction before writing flavor text), then add both classes to `data/heroes.json` (7 skills each: 4 known + 3 to learn, own basic attack, an ally/party skill, names_m/names_f ≥ 15), skills, portraits and pose sprites (art on CPU, owner picks).

## 2026-12-02 (67) — P6-13c: Ruinas Volcánicas balance; the Ruinas open after the Pueblo
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-13c review (owner playtest). P6-13b merged into main before it.
- **Changed:** `data/regions.json` (Ruinas no longer `wip`); `tests/test_regions.gd` (open in release builds); `docs/playtests/2026-12-02-p6-13c.md` (new); doc 09; plan. No game-data numbers changed.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 29 of 29; 8 bot campaigns (arrival level 3 and Veterano level 6, seeds 1–4): 96% / 98%, no deaths, no script errors; El Herrero boss sim 100 / 99.3 / 94.5%.
- **Not verified / risks:** Campeón measured only by the boss sim (the bot never picks it here). Fragmentos pile up on Veterano (7–11 unspent at week 8). Not played by hand.
- **Decisions needed:** the Fragmentos economy (P6-05): add sinks or cut sources? Is El Herrero's Campeón (94.5%) too easy next to La Segua and the Capataz (~84%)? Still open: delete the unused enemy pose sprites? Make the Capataz's Campeón harder?
- **Next step:** P6-14 (two more roaming mini-bosses, doc 05 §3.2: *Monje del Filo* and *Recolector de Diezmos*): claim it in `docs/12-phase-plan.md`, read doc 05 §3.2 and how the Cadejo is built (`generator.roaming` in `data/regions/sotanos.json`, `GameState.finish_roaming`, `CombatController._boss_round_start`), then add both as enemies with a region each (the roaming block takes one `enemy_id`), drops (~45%), a Fragmento on the kill (already in `finish_roaming`), tests in the roaming test, portraits later as a separate art task.

## 2026-12-02 (66) — P6-13b: Ruinas Volcánicas art
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-13b review (owner look). P6-13a merged into main before it.
- **Changed:** `assets/enemies/` (12 Ruinas portraits), `assets/ui_bg/ruinas_bg.png` + `ruinas_combat_bg.png`, `assets/items/sabila.png`, all owner picks with metadata; `tools/art_manifest.json` (entries, seeds; the Coloso, Sábila and Herrero prompts rewritten); `data/regions/ruinas_volcanicas.json` (backgrounds); `tools/screens/ruinas_screenshot.gd` (new); plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 29 of 29; screenshots of the Ruinas map and five fights (every new enemy framed as a figure, the Toro two positions wide, El Herrero in the boss room).
- **Not verified / risks:** the combat background had two fake logos painted over by hand (noted in its metadata). A screenshot taken mid-attack shows the attacker's 45 px lunge over its neighbour for ~0.3 s — the normal attack animation, not a layout fault. Not played by hand.
- **Decisions needed:** none new. Still open: are the Fragmentos amounts right (P6-05)? Delete the unused enemy pose sprites? Make the Capataz's Campeón harder?
- **Next step:** P6-13c (Ruinas balance + opening), P6-12c method (`docs/playtests/2026-11-29-p6-12c.md`): bot parties at the region's own levels and power — arrival Aprendiz level 3 (ranks 3, 2 gear), Veterano level 6 (ranks 4, 4 gear, 9000 ₡); the bot never picks Campeón where level-6 heroes fit Veterano, so Campeón by boss sim (`tools/sim_combat.gd -- --node boss --region res://data/regions/ruinas_volcanicas.json --difficulty campeon --level 6 --ranks 4 --gear`). Run bot jobs from a frozen copy of the job script, 4 at a time, and test data changes in a scratch git worktree so running jobs never read half-edited data. Compare with the Sótanos (arrival 95.8%, Veterano 100%) and the Pueblo (98% / 81%), write the report, then remove `wip` from `data/regions.json` and add the release-visibility check in `tests/test_regions.gd`.

## 2026-11-30 (65) — P6-13a: Ruinas Volcánicas content; Quemado (burn); start_mission refusal fix
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-13a done; P6-13 split into a/b/c. P6-05 merged into main before it.
- **Changed:** `data/statuses.json` (`quemado` + *Quemaduras* resist category), `data/heroes.json` (a `quemado` resist per class), `data/items.json` (*Penca de sábila*, new Pulpería consumable; the Ungüento also cures Quemado), `assets/status/quemado.png` (+ `tools/sprite_edits/status_quemado_flame.py`), `scripts/domain/status_effects.gd` + `scripts/combat/battle_unit.gd` (Quemado ticks like Sangrado); `data/enemies.json` (+12), `data/curios.json` (+15), `data/traps.json` (+6), `data/regions/ruinas_volcanicas.json` (new, `wip`), `data/regions.json` (opens after the Pueblo); `scripts/combat/combat_controller.gd` (a phase with negative `prot` logs "pierde N% de protección"); `scripts/autoload/game_state.gd` (`start_mission(path)` checks refusals against that region; `party_refusals` / `selected_expedition` take a region path); tests (`test_status` Quemado, `test_regions` Ruinas block + refusal check); doc 05 §1.4, AGENTS.md §4, plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 29 of 29; sims (1000 fights, levels 3/6/6) regular 99.4–100%, elite 94–99.8%, boss 99.9 / 99.9 / 94.3%; bot 2 × 6 weeks at level 3: 83%, no script errors.
- **Not verified / risks:** no art yet (new enemies fall back to the default look; the Sábila has no icon). Balance is first-pass (P6-13c). The refusal fix changes behavior only when `start_mission` is given a region other than the hub's selected one (tools and tests). Not played by hand.
- **Decisions needed:** none new. Still open: are the Fragmentos amounts right (P6-05)? Delete the unused enemy pose sprites? Make the Capataz's Campeón harder?
- **Next step:** P6-13b (Ruinas art on CPU): add `enemy_<id>` portrait entries for the 12 new ids (`diablillo_del_crater` … `herrero_del_crater`; figures from the knees or waist up — put `close-up, extreme close-up, face only, cropped head` in each `negative_extra`, moonlight/ember light, no candles), `bg_ruinas_explore` / `bg_ruinas_combat` (out `assets/ui_bg/ruinas_bg.png` / `ruinas_combat_bg.png`, size like the Pueblo ones) and `item_sabila` (copy the `item_venda_manta` entry's style) to `tools/art_manifest.json`; run `tools/sd_local.py --only … --try-seeds 4 --preview-dir <scratchpad>` as ONE job at a time (never two SD processes: two OOM restarts on 2026-11-28/29); show the owner 2×2 grids (`scratchpad/grid4.py`), install picks with metadata, set `background` / `combat_background` in `ruinas_volcanicas.json`; screenshot with a copy of `tools/screens/pueblo_screenshot.gd`.

## 2026-11-29 (64) — P6-05: Fragmentos Infernales (second hacienda counter)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-05 review (owner look at the amounts). P6-12c merged into main before it.
- **Changed:** `scripts/autoload/game_state.gd` (`fragmentos`, `grant_fragmentos`, objective and roaming sources, curio outcome `fragmentos`, Taller and upgrade sinks, save v21); `scripts/domain/gear_ranks.gd` (`fragmentos_for`, was `reliquias_for`), `scripts/domain/building_upgrades.gd` (a level may list `fragmentos`); `scripts/hacienda/hacienda_hub.gd` (money line "₡ · Reliq. · Frag.", upgrade and Taller buttons), `scripts/expedition/victory_screen.gd`; `data/progression.json` (difficulties `fragmentos` 0/1/2), `data/balance.json` (`fragmentos.roaming_kill` 1, `taller.top_rank_fragmentos` 2 replaces `top_rank_reliquias`), `data/upgrades.json` (Maestría de Oficio level 2: 1 Fragmento); validator; `tools/playtest_campaign.gd` (reset, week-8 report); `tests/test_fragmentos.gd` (new), `tests/test_upgrades.gd`, `tests/test_regions.gd` (save version ≥ 20); `tests/fixtures/save_v20.json` (new); docs 02 / 04 / 05, AGENTS.md §4, plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 29 of 29; hub screenshot (money line fits); a 2 × 8-week Campeón bot run, no script errors, Fragmentos earned and kept/spent.
- **Not verified / risks:** amounts are the agent's defaults (boss 0/1/2, roaming 1, Taller rank 5 costs 2, Maestría 2 costs 1); a campaign that never plays Veterano+ can't reach rank cap 5 or Taller rank 5 any more. Not played by hand.
- **Decisions needed:** are those amounts right? (Doc 04 asked 3 for Taller rank 5; 2 chosen because sources are few until the Ruinas.) Still open: delete the unused enemy pose sprites? Make the Capataz's Campeón harder?
- **Next step:** P6-13 (Ruinas Volcánicas, region level 3; doc 05 §1.4, §3.1): claim it and split it like P6-12 into a (content), b (portraits, no extreme close-ups), c (balance). Content as P6-12a (scratch script → `data/enemies.json` via `scratchpad/p610/add_enemies.py`, region file with `wip: true`, curios/traps, `tests/test_regions.gd` block); the Ruinas are a main Fragmentos source (a curio outcome `fragmentos` and/or a higher `difficulties[].fragmentos` via the region). For balance, start bot parties at the region's own levels (Aprendiz 3, Veterano 6, Campeón 6) from the start.

## 2026-11-29 (63) — P6-12c: Pueblo Fantasma balance; the Pueblo opens after the Bosque or Cañaverales
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-12c review (owner playtest). P6-12b merged into main before it.
- **Changed:** `data/enemies.json` (La Campanera 64 PV, echo stress 3, no second echo on Veterano; Espanto / Carreta / Padre fear attacks stress 6, Santo 5); `data/regions/pueblo_fantasma.json` (fog 3% / +5 stress); `data/regions.json` (Pueblo no longer `wip`); `tests/test_regions.gd` (open in release builds); `docs/playtests/2026-11-29-p6-12c.md` (new); doc 05 §1.5 numbers; doc 09 paragraph; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 28 of 28; 40+ bot jobs across five rounds, no script errors; a confirm job on the real data (arrival seed 1: 92%, the scratch copy gave 96%).
- **Not verified / risks:** Campeón is measured only by the boss sim (93.7%): the bot never picks Campeón in the Pueblo, because level-6 heroes fit Veterano too and it takes the easier tier. Veterano tier-start campaigns clear 81% vs the Sótanos' 100% (owner accepted). Not played by hand.
- **Decisions needed:** none new (owner 2026-11-29: measure regions with bot parties at the region's own levels; keep the Pueblo at 81% Veterano). Still open: delete the unused enemy pose sprites in `assets/sprites/`? Make the Capataz's Campeón harder?
- **Next step:** P6-05 (Fragmentos Infernales; P6-13 Ruinas Volcánicas depends on it): claim it, read doc 04 §1.3 and doc 02 §11, then add the hub counter beside colones and Reliquias in `scripts/autoload/game_state.gd` (save field + `SAVE_VERSION` bump, after adding the outgoing version's fixture with `tools/dump_save.gd`), sources (roaming kills, bosses, Campeón expeditions) and sinks (gear rank 5, late upgrades) in data, the bot spending them, and tests. For P6-13 (region level 3) later: start bot parties at the region's own levels (Aprendiz 3, Veterano 6, Campeón 6) and the matching power.

## 2026-11-29 (62) — P6-12b: no extreme close-ups; Sacristán and Santo redone
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-12b review (owner look).
- **Changed:** `AGENTS.md` §4 and `.cursor/rules/stable-diffusion-assets.mdc` (owner rule: portraits show the figure from knees or waist up, never an extreme close-up; prompt recipe); `tools/art_manifest.json` (Sacristán and Santo prompts and seeds); `assets/enemies/sacristan_del_terremoto.png` (pick C, full figure with the key) and `santo_poseido.png` (pick C, carved wooden saint; the first wider set came out as demons, so horns, wings and bare chests are in its negative); plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 28 of 28; Pueblo screenshots (both figures framed).
- **Not verified / risks:** not played by hand.
- **Decisions needed:** none new. Still open: delete the unused enemy pose sprites in `assets/sprites/`? Make the Capataz's Campeón harder?
- **Next step:** P6-12c, as in entry (61): boss sims for `campanera_sin_rostro` on `res://data/regions/pueblo_fantasma.json`, then the Sótanos-matched bot runs one at a time, a report in `docs/playtests/`, then remove `wip` from `data/regions.json` and flip the release-visibility check in `tests/test_regions.gd`.

## 2026-11-28 (61) — P6-12b: Pueblo Fantasma art (11 portraits, 2 backgrounds); formation test fix
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-12b review (owner look). P6-12a merged into main before it.
- **Changed:** `assets/enemies/` (11 Pueblo Fantasma portraits, all owner picks), `assets/ui_bg/pueblo_bg.png` + `pueblo_combat_bg.png`, `data/regions/pueblo_fantasma.json` (backgrounds); `tools/art_manifest.json` (prompts rewritten for the Sacristán, bats, Carreta, Padre and Santo, seeds of the picks); `scripts/combat/battle_unit.gd` (`_fit_name`: long enemy names shrink to 10 pt instead of being cut off); `scripts/autoload/game_state.gd` + `scripts/expedition/expedition_screen.gd` (bug from P6-12a: with nobody lost in the fog, the fight again shares the party array and hero row, so "Atrás →" after a fight keeps rows in step; `test_formation` failed 5 of 6 runs before); `tools/screens/pueblo_screenshot.gd` (new); plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 28 of 28; screenshots of the Pueblo map and four fights (every new enemy framed, the Carreta two positions wide, all names readable).
- **Not verified / risks:** three portraits can't be remade from the manifest alone: La Campanera and the Padre (face / head painted out of the pick, then img2img) and the Carreta (canny from a hand-drawn line guide); the steps are in their `.metadata.json`. Two container restarts this session came from running two SD pipelines at once on 15 GB: keep ONE SD process at a time, no side experiments while a job runs. Not played by hand.
- **Decisions needed:** none new. Still open: delete the unused enemy pose sprites in `assets/sprites/`? Make the Capataz's Campeón harder?
- **Next step:** P6-12c (Pueblo Fantasma balance + opening), same method as P6-11c (`docs/playtests/2026-11-28-p6-11c.md`): boss sims (`tools/sim_combat.gd -- --runs 2000 --node boss --region res://data/regions/pueblo_fantasma.json --difficulty <tier> --level <L> --ranks <R> --gear`; region level 2, so parties 2/4/6), then the same bot runs as the Sótanos (`scratchpad/p610c/bot.sh`-style, `--campaigns 3 --weeks 8`, seeds 1–4, one job at a time) until each tier is within ~±5 points of the Sótanos, a report in `docs/playtests/`, then remove `wip` from `data/regions.json` and flip the release-visibility check in `tests/test_regions.gd`.

## 2026-11-28 (60) — P6-12a: Pueblo Fantasma content (stress-to-damage, party split, 11 enemies, 21 events)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-12a done; P6-12 split into a/b/c. P6-11c merged into main before it.
- **Changed:** `combat_controller.gd` (`vs_stress_pct` in `_scaled_damage`); `game_state.gd` (`lose_hero` outcome, `fight_party`, `rejoin_lost_heroes`, lost flags cleared at expedition start); `expedition_screen.gd` (lost hero off the stage and out of the fight, rejoins after); validator (`vs_stress_pct`, `lose_hero`); `data/enemies.json` (+11), `data/curios.json` (+15), `data/traps.json` (+6), `data/regions/pueblo_fantasma.json` (new), `data/regions.json` (`wip` row, opens after Bosque or Cañaverales); tests (`test_region_hazards` party split, `test_enemy_engine` stress-to-damage, `test_regions` Pueblo Fantasma); doc 05 §1.5; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 28 of 28; sims and two bot runs, no script errors.
- **Not verified / risks:** party split not seen on screen (headless only; the off-stage hero and the rejoin log line). New enemies have no portraits yet (P6-12b). Balance only first-pass (P6-12c). Not played by hand.
- **Decisions needed:** none.
- **Next step:** P6-12b (Pueblo Fantasma art, portraits only): add `enemy_<id>` portrait entries for the 11 ids and two backgrounds (`bg_pueblo_explore`, `bg_pueblo_combat`) to `tools/art_manifest.json` (copy the Cañaverales ones' style: moonlight, no candles), run `tools/sd_local.py --only … --try-seeds 4 --preview-dir <scratchpad>` ONE job at a time (each under the 2-hour background cap), show the owner 2×2 grids (`scratchpad/grid4.py`), install the picks with metadata, set `background` / `combat_background` in `pueblo_fantasma.json`.

## 2026-11-28 (59) — P6-11c: Cañaverales balance; the Cañaverales open after the Mayordomo
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-11c review (owner playtest). P6-11b and the enemy-portrait change merged into main before it.
- **Changed:** `data/enemies.json` (`capataz_de_ceniza`: one Quemador on every tier, no faster Veterano burn, Quema del cañal stress 3, Campeón Humo de trapiche stress 6; Rezadora's Novena 7, Tulevieja's Cascabeleo 8); `data/regions/canaverales.json` (fire hazard 5% / 1 stress); `data/regions.json` (Cañaverales no longer `wip`); `tests/test_regions.gd` (open in release builds); `docs/playtests/2026-11-28-p6-11c.md` (new); doc 09; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 28 of 28; boss sims and 56 bot runs (four rounds; one region at a time), no script errors — numbers in the report.
- **Not verified / risks:** bot results swing ±8 points between runs; Campeón is ~6 points easier than the Sótanos (like the Bosque); fresh level-0 parties clear only ~66% (they can't reach the region). Not played by hand.
- **Decisions needed:** should the Capataz's Campeón variant be harder (Campeón 78% vs the Sótanos' 72%)? Still open: delete the unused enemy pose sprites in `assets/sprites/`?
- **Next step:** with Bosque and Cañaverales open, the next region is P6-12 (Pueblo Fantasma de Cartago Viejo, region level 2): claim it, read doc 05 §1.5 and §3.1, and copy P6-11a's shape (enemies in `data/enemies.json` via a scratch script like the P6-11a one, a region file with `wip: true`, curios/traps, `test_regions` checks); art per P6-11b with portraits only (no battle sprites for enemies).

## 2026-11-28 (58) — P6-11b: Cañaverales art; enemies show their portrait only
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-11b review (owner look). P6-11a merged into main before it.
- **Changed:** `assets/enemies/` (10 Cañaverales portraits, owner picks), `assets/ui_bg/canaverales_bg.png` + `canaverales_combat_bg.png`, `data/regions/canaverales.json` (backgrounds); `tools/art_manifest.json` (portrait, background and sprite entries; `_doc` notes for the three reference-based portraits); `scripts/combat/battle_unit.gd` (owner 2026-11-28: enemies show only their framed portrait, `ENEMY_POSE_SPRITES = false`); `tools/screens/canaverales_screenshot.gd` (new); AGENTS.md §4 battle sprites; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 28 of 28; screenshots of the Cañaverales map and four fights (every new enemy as a framed portrait, the Buey two positions wide).
- **Not verified / risks:** three portraits can't be regenerated from the manifest alone (Zompopas, Buey, Tulevieja; steps and reference credits in their metadata). Enemy pose sprites already made (Sótanos, Bosque, the rats) stay in `assets/sprites/` but are unused; heroes still use pose sprites. Not played by hand.
- **Decisions needed:** delete the unused enemy sprite folders, or keep them for later?
- **Next step:** P6-11c (Cañaverales balance + opening), same method as P6-10c (`docs/playtests/2026-11-27-p6-10c.md`): boss sims (`tools/sim_combat.gd -- --runs 2000 --node boss --region res://data/regions/canaverales.json --difficulty campeon --level 6 --ranks 4 --gear`; the Capataz at 74.0% on Campeón), then the same bot runs on both regions (`--campaigns 3 --weeks 8`, seeds 1–4, ONE job at a time; each job well under the 2-hour background cap), then remove `wip` from `data/regions.json`.

## 2026-11-27 (57) — P6-11a: Cañaverales content (9 enemies, El Capataz de Ceniza, hazards, 21 events)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-11 split into a (done), b (art, todo), c (balance + open, todo). P6-10c merged into main before it.
- **Changed:** `data/enemies.json` (9 Cañaverales enemies + El Capataz de Ceniza with summon, cycle, Veterano/Campeón `tiers`); `data/curios.json` (+15, two give Reliquias), `data/traps.json` (+6); `data/regions/canaverales.json` (new: pools, elites, escort, 4 squads, 19 curios + 8 traps, 3 hazards); `data/regions.json` (Cañaverales row, `wip`, opens after the Sótanos); `tests/test_regions.gd` (Cañaverales checks); doc 05 §1.3 roster table; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 28 of 28; sims (2000 each, levels 1/4/6) regular/elite 99–100%, the Capataz 98.8 / 96.5 / 74.0%; bot `--missions 8 --start-level 1 --start-ranks 2 --region …canaverales.json` seeds 1–2: 7 of 8 each, no script errors.
- **Not verified / risks:** no art yet (new enemies fall back to the default look; the region uses the Sótanos backgrounds). Campeón boss 74% in the sim (La Segua 83.7%): P6-11c with the P6-10c method. Not played by hand.
- **Decisions needed:** none. Still open from P6-10b: redo the beasts' attack/hurt/ailment poses?
- **Next step:** P6-11b (Cañaverales art on CPU): recreate the scratchpad venv (`python3 -m venv sdenv`; `pip install --index-url https://download.pytorch.org/whl/cpu torch torchvision`; `pip install diffusers transformers accelerate safetensors pillow "rembg[cpu]" controlnet_aux opencv-python-headless`; if `torchvision::nms` errors, `pip install --force-reinstall --no-deps --index-url https://download.pytorch.org/whl/cpu torchvision`), add `enemy_<id>` portrait entries and `sprites.characters` entries for the 10 ids in `tools/art_manifest.json` (copy the Bosque ones; the Buey needs `size: [768, 512]`), run `tools/sd_local.py --only …` then `tools/sd_sprites.py --only …` in the background and show the owner each picture.

## 2026-11-27 (56) — P6-10c: Bosque balance; the Bosque opens after the Mayordomo
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-10c review (owner playtest). P6-10b merged into main before it.
- **Changed:** `data/enemies.json` (`segua_boss` phase at 60%: one mirror image, was two; her line now "¿cuál de las dos…?"); `data/regions.json` (Bosque no longer `wip`); `tests/test_regions.gd` (the Bosque shows in release builds); `docs/playtests/2026-11-27-p6-10c.md` (new); doc 09 paragraph; plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; full `tests/run_tests.gd` 28 of 28; boss sims (2000 each) and 40 bot runs (3 campaigns × 8 weeks, seeds 1–4, both regions), no script errors — numbers in the report.
- **Not verified / risks:** measured against the Sótanos with the same bot runs, not with P5-12's long 24-week campaigns (hours on CPU). Fresh level-0 parties spiral on stress in the Bosque (69.8%), but they can't get there. Aprendiz parties coming from the Sótanos clear 100%: maybe a little easy. Not played by hand.
- **Decisions needed:** none (the owner's playtest decides whether the Bosque's Aprendiz needs to be harder). Still open from P6-10b: redo the beasts' attack/hurt/ailment poses?
- **Next step:** P6-10 is done but for the owner's playtest. Next region work: P6-11 (Cañaverales Profanados): claim it in `docs/12-phase-plan.md`, read doc 05 §1.3 and §3.1, copy the Bosque's shape (`data/regions/bosque.json`, its enemies in `data/enemies.json`, a row in `data/regions.json` with `wip: true`) and follow P6-10a's checklist.

## 2026-11-27 (55) — P6-10b: Bosque art (portraits, sprites, backgrounds; CPU)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-10b review (owner look in game). P6-10a merged into main before it.
- **Changed:** `assets/enemies/` (8 Bosque portraits), `assets/sprites/<8 ids>/` (6 poses each), `assets/ui_bg/bosque_bg.png` + `bosque_combat_bg.png` (all with metadata); `data/regions/bosque.json` (`background`, `combat_background`); `tools/art_manifest.json` (portrait, sprite and background entries; notes on the hand-made steps); `tools/sd_sprites.py` (per-character `size`, `dead_rotate`, `mirror`); `tools/screens/bosque_screenshot.gd` (new); plan.
- **Verified:** `validate_data.py` 0 errors 0 warnings; `godot --import`; full `tests/run_tests.gd` 28 of 28; screenshots of the Bosque map and three fights with every new enemy (Danta two positions wide, Sapo pairs, humanoids at hero height).
- **Not verified / risks:** two portraits can't be regenerated from the manifest alone: the Danta (img2img + canny from an owner-supplied tapir photo, not in the repo) and the Leñador (axe painted in, face paled by hand, two img2img passes); their metadata lists the steps. The four beasts' battle poses barely differ from idle (the game's motion effects carry them). CPU art was set up in a scratchpad venv (torch CPU + diffusers + rembg + controlnet_aux + opencv); not in the repo.
- **Decisions needed:** redo the beasts' attack/hurt/ailment poses with stronger changes (Tigrillo, Danta, Mono, Sapo; ~25 min on CPU)?
- **Next step:** P6-10c (Bosque balance + opening): `godot --headless --path . -s tools/sim_combat.gd -- --runs 2000 --node boss --region res://data/regions/bosque.json --difficulty campeon --level 6 --ranks 3 --gear` (45.5% at P6-10a; band 55–70); tune La Segua's `tiers.campeon` in `data/enemies.json`, then Veterano (88%, band 70–80) at `--level 4`; bot check, then remove `wip` from `data/regions.json`.

## 2026-11-26 (54) — P6-10a: Bosque content (8 enemies, La Segua's phases and variants, hazards, 21 events)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-10 split into a (done), b (art, todo), c (balance + open, todo). P6-02 merged into main before it.
- **Changed:** `data/enemies.json` (8 Bosque enemies; La Segua: PV 70, phases with mirror images, Veterano/Campeón `tiers`); `data/curios.json` (+15), `data/traps.json` (+6); `data/regions/bosque.json` (pools, elites, escort, 4 squads, 19 curios + 7 traps listed, 3 hazards); `combat_controller.gd` (mirror images keep only the basic attack; `_animate_enemy_changes` no longer crashes when enemies appear mid-action); `tests/test_regions.gd` (Bosque checks); doc 05 §1.2 roster table and §2 note; plan.
- **Verified:** `validate_data.py` 0 errors; full `tests/run_tests.gd` 28 of 28; sims and bot without script errors (numbers in the plan's P6-10a entry).
- **Not verified / risks:** new enemies have no art yet (P6-10b): on stage they fall back to the default look. La Segua at Campeón is far too hard (45.5% in the sim) and Veterano is on the hard side (88%): P6-10c. The Bosque stays `wip` (debug builds only).
- **Decisions needed:** none.
- **Next step:** P6-10b (Bosque art on CPU): `pip install --index-url https://download.pytorch.org/whl/cpu torch` + `pip install diffusers transformers accelerate`, add entries for the 8 enemies (portrait + `look`) to `tools/art_manifest.json` (copy the `enemy_segua_boss` entry's shape), run `tools/sd_local.py` then `tools/sd_sprites.py` in the background; or P6-10c first with the sim (`--region res://data/regions/bosque.json`).

## 2026-11-26 (53) — P6-02: region hazards
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-02 done; P6-06 merged into main before it.
- **Changed:** `scripts/domain/region_hazards.gd` (new); `GameState` (`pending_hazards`, `_roll_move_hazards` in `move_to_node`, `roll_fight_hazards`, `region_ambush_bonus`, outcomes `shuffle_party` / `send_back`); `camping_system.gd` (`ambush_chance` region bonus); `combat_controller.gd` (fight-start hazards, hero units re-aligned in place after a shuffle); `expedition_screen.gd` (hazard result card on room entry → `_after_room_entry`, region dangers at the start, camp bonus); `hacienda_hub.gd` (region tooltip "Peligros"); `data/regions/bosque.json` (placeholder flora venenosa + niebla cerrada); `tools/playtest_campaign.gd --region`; validator (hazards, new outcome keys); `tests/test_region_hazards.gd` (new); doc 05 §1 "Built", AGENTS.md §6 Regions.
- **Verified:** `validate_data.py` 0 errors; full `tests/run_tests.gd` 28 of 28; `playtest_campaign.gd -- --missions 6 --region res://data/regions/bosque.json`: 6 of 6 cleared, no script errors. The Sótanos have no hazards, so their balance is unchanged.
- **Not verified / risks:** the hazard result card was not seen on screen (headless only). Party split is not built (P6-12).
- **Decisions needed:** none.
- **Next step:** P6-10 (Bosque Nuboso Maldito): claim it; design 8–10 Bosque enemies (doc 05 §1.2, §2.7: stealth, dodge, stress; families from P6-03), La Segua de Niebla with mirror phases (P6-03 `phases`/`clones`) and tier variants (P6-06), real hazards (P6-02), ≥ 20 Bosque curios/traps, art on CPU; start from `data/enemies.json` `segua_boss` / `nuboso_spectre`.

## 2026-11-26 (52) — P6-06: boss ladder (Veterano / Campeón variants; the Mayordomo's)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-06 done; P6-03 merged into main before it.
- **Changed:** `scripts/domain/boss_tiers.gd` (new); `GameState.make_enemy` applies it; `combat_controller.gd` logs the variant text at the start of the fight; `expedition_screen.gd` enemy panel "variante …"; `data/enemies.json` (`_doc`, Mayordomo `tiers`); validator (tier keys, replaced skills, cycle skill, phases, and every tier's merged skills against the 1 basic + 1–3 specials rule); `tests/test_boss_tiers.gd` (new); doc 05 §3 "Built", AGENTS.md §4 Enemies.
- **Verified:** `validate_data.py` 0 errors (and a deliberately broken Campeón block is caught); full `tests/run_tests.gd` 27 of 27; sim 2000 boss fights per tier before/after: Aprendiz 100/100, Veterano 100/99.8, Campeón 99.5/98.5% (Campeón party stress +85 → +122, Al Borde 0.20 → 0.35).
- **Not verified / risks:** the new phase and skill were not seen on the real stage (headless only); the campaign bands (P5-12) were not re-measured with 24-week campaigns; the sim says the change is small.
- **Decisions needed:** none.
- **Next step:** P6-02 (region hazards): read doc 05 §1, design the hazard vocabulary in a region file (`hazards`), rules in a new `scripts/domain/region_hazards.gd`, hooked into `expedition_screen.gd` moves/rooms. Then P6-10 (Bosque).

## 2026-11-26 (51) — P6-03: enemy engine (families, large enemies, phases, mirror images)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-03 done. Pushed to the branch only (not merged into main).
- **Changed:** `data/enemies.json` (`family` on all 15 enemies, `families` names, `_doc`); `scripts/domain/formation.gd` (size-2 positions); `GameState` (`expand_packs` by positions, `enemy_size`, `family_name`, mirror images drop nothing); `combat_controller.gd` (`vs_family` in `_scaled_damage`, `_check_phases`, `_spawn_clones`, `_add_enemy`, illusion punish, `_dispel_lone_illusions` in `_check_end`, summons fit by positions); `battle_unit.gd` (`_large` box); `expedition_screen.gd` (enemy panel: family, large, reflection); `skill_button.gd` (`vs_family` line); validator (families, size, phases, clones, `vs_family`); `tests/test_enemy_engine.gd` (new); doc 05 §2 "Built", AGENTS.md §4 Enemies.
- **Verified:** `validate_data.py` 0 errors; full `tests/run_tests.gd` 26 of 26; Sótanos sim 2000 fights per room kind unchanged (100 / 100 / 99.9%).
- **Not verified / risks:** size-2 enemies, phases and mirror images are not used by any enemy yet, so they were never seen on the real stage; the first region that uses them (P6-10, La Segua's mirror phases) should take a screenshot of a fight with them. Forced moves (`move_by`, `swap`) still count units, not positions, around a large enemy.
- **Decisions needed:** none.
- **Next step:** P6-02 (region hazards) or P6-06 (boss ladder: Mayordomo variants per tier); then P6-10 (Bosque). Start P6-06 by reading doc 05 §3 and `data/enemies.json` `mayordomo_hundido`.

## 2026-11-26 (50) — P6-01: region framework (order, unlocks, clears, Bosque on the generator)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6-01 review (owner: look at the region picker). New todo P1-24 (test runner time limit).
- **Changed:**
  - `data/regions.json` (new): Sótanos (open), Bosque (`cleared: [sotanos]`, `wip`). `scripts/domain/region_progress.gd` (new): unlock rules (cleared / cleared_any / cleared_count), `wip` visibility, Spanish lock reasons.
  - `GameState`: `PLAYABLE_REGIONS` / `BOSQUE_REGION_PATH` gone; `regions_cleared` recorded in `complete_mission` (summary `regions_opened`); `region_rows`, `region_unlocked`, `region_lock_reason`, `is_region_playable` from the data; save v20 + `tests/fixtures/save_v19.json` (from e3b5cc4).
  - `data/regions/bosque.json` rebuilt on the generator (level 1, placeholder pools: Nuboso spectre + Sótanos ghosts, La Segua boss, Sótanos curios/traps; fog labels). Sótanos gets `boss_name`.
  - Hub picker: every listed region, locked ones greyed out with the reason as tooltip; fixed width so long names don't push the bar. Victory screen: "Se abre una región nueva: …". Expedition screen: region `background` / `combat_background` (fallback: today's art).
  - Validator `check_region_list`; `tests/test_regions.gd` (new); `test_progression`, `test_skill_loadout` adjusted; doc 05 §4 "Built", AGENTS.md §6, plan.
- **Verified:** `validate_data.py` 0 errors; full `tests/run_tests.gd` 25 of 25; combat sim on the placeholder Bosque (300 fights per room kind, all won); 1280×720 screenshot of the picker.
- **Not verified / risks:** old saves start with no clears (nothing tracked them), so the Bosque stays locked until the Mayordomo is beaten again; it is `wip` anyway. `OS.is_debug_build()` is true in the editor, so the owner sees the Bosque (locked) while playing from the editor.
- **Decisions needed:** none.
- **Next step:** P6-02 (region hazards) or P6-03 (enemy engine), both unblocked; P6-03 first is better for P6-10. Open `docs/05-regions-enemies-bosses.md` §2 and `scripts/combat/combat_controller.gd`.

## 2026-11-26 (49) — P6: Alpha planned (roadmap Phase 3 broken into tasks)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P6 section added to `docs/12-phase-plan.md`, 25 tasks, all `todo`. No code.
- **Changed:** `docs/12-phase-plan.md` (P6 — Alpha: foundations P6-01–06, regions P6-10–14, classes P6-20–24, events P6-30, story and finale P6-40–42, meta/balance/stability P6-50–53, sign-off P6-60; the "Later" note now points to P6); `docs/08-content-standards-satire.md` (owner 2026-11-26: the "caricature of Indigenous peoples" clause removed; class 7 stays the Shaman Bribri as in doc 03, still to be written and drawn respectfully).
- **Owner decisions 2026-11-26:** Bosque Nuboso is the first new region, then Cañaverales; art generated in the cloud on CPU; P5-03 and the `review` tasks stay open while P6 starts.
- **Verified:** `validate_data.py` 0 errors (docs only).
- **Not verified / risks:** task sizes are estimates; the region and class checklists at the top of P6 apply to every region/class task.
- **Decisions needed:** none for P6-01.
- **Next step:** P6-01 (region framework): claim it, read doc 05 §1 and §4, start with the unlock rules in a new `scripts/domain/region_progress.gd` and the region picker in `hacienda_hub.gd` (`_region_option`), then rebuild `data/regions/bosque.json` on the generator with placeholder pools.

## 2026-11-25 (48) — P4-04a: silent button hover and "Cuadrilla" checkbox
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-04a still review.
- **Changed:** owner 2026-11-25: "remove the sound when hovering on clickable buttons" and "when clicking or unclicking in cuadrilla". `scripts/autoload/sfx.gd` no longer hooks `mouse_entered`; `ui_hover` removed from `tools/import_sfx.py` / `data/sfx.json` (49 ids) with its two Kenney tick files; the "Cuadrilla" CheckBox in `hacienda_hub.gd` has meta `no_ui_sfx`. `test_sfx` checks hovering is silent. Doc 10 line, plan note, listening page updated.
- **Verified:** `validate_data.py` 0 errors; `test_sfx`, `test_ui`, `test_hub` pass.
- **Not verified / risks:** none.
- **Decisions needed:** none.
- **Next step:** as entry (47): owner listens to the rest; otherwise P4-04b (music).

## 2026-11-25 (47) — P4-04a: book sound for opening and closing town buildings
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-04a still review (owner picked a replacement sound; other sounds not yet judged).
- **Changed:** `tools/import_sfx.py` SOUNDS: `ui_open` / `ui_close` → Kenney RPG `bookOpen` / `bookClose` (owner pick, option 6 on the listening page https://claude.ai/artifact/W3yWCSgGmxhytQGmPNJNB3, which plays every option and every game sound); `skill_learn` → `bookPlace1/2` so it no longer shares `bookOpen`. The importer now keeps existing files (`--force` re-encodes) and lists unused ones. `data/sfx.json` regenerated; the four Kenney UI open/close files removed.
- **Verified:** `validate_data.py` 0 errors; `test_sfx`, `test_ui`, `test_hub` pass. Not listened to here (no speakers); the owner chose by ear on the page.
- **Not verified / risks:** none.
- **Decisions needed:** any other sound to swap (the page lists all 50 with their variants).
- **Next step:** owner listens to the rest; swap ids in `tools/import_sfx.py` SOUNDS and rerun it with the packs (links in `assets/audio/CREDITS.md`). Otherwise P4-04b (music).

## 2026-11-24 (46) — P4-04a: sound effects and UI sounds (music and voices later)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-04a review (owner 2026-11-24: "add sfx and UI sounds, we will add voices and music later"; CC0 packs; speaker button with slider and mute). P4-04 split into a (this), b (music, todo) and c (narrator/voices, todo).
- **Changed:**
  - `scripts/autoload/sfx.gd` (new autoload `Sfx`, `project.godot`): buses SFX/UI/Music/Voice, `Sfx.play(id)` from `data/sfx.json`, pool of 10, 45 ms throttle per id, every button clicks/ticks/denies, volume + mute in `user://settings.cfg` (off in `-s` runs), disk fallback for un-imported OGGs.
  - Sounds: `tools/import_sfx.py` (new) → `assets/audio/sfx/<pack>/*.ogg` + `.metadata.json` (109 files, 1.7 MB) and `data/sfx.json` (50 ids); `assets/audio/CREDITS.md`. Packs (all CC0, license field checked on each OpenGameArt page): artisticdude RPG Sound Pack, Kenney 50 RPG sound effects and Interface Sounds, rubberduck 80 CC0 RPG SFX and 100 CC0 SFX.
  - Hooks: `battle_unit.gd` (actions, hits, crits, heals, deaths, equipment drops), `combat_controller.gd` `_sfx` (silent in `instant`), `expedition_screen.gd` (moves, rooms, traps, curios, camp, food, candle, loot, items), `hacienda_hub.gd` `_act(sound, call)` around every GameState action (sound if the hacienda changed, else "no"), building open/close, new week; `equip_slot.gd`.
  - `scripts/ui/volume_button.gd` (new): speaker button in the hub banner and the expedition top bar; "Sonido" card with the Efectos slider and Silenciar.
  - Validator `check_sfx`; `tests/test_sfx.gd` (new); AGENTS.md §6, doc 10 "Sound effects", plan.
- **Verified:** `validate_data.py` 0 errors; full `tests/run_tests.gd` 24 of 24; 1280×720 screenshot of the volume card. Not listened to: the container has no speakers. A sound board (all 50 ids in order) was rendered for the owner.
- **Not verified / risks:** the mix (relative volumes in `tools/import_sfx.py` SOUNDS) is a first guess; enemies share one generic cry; ranged/magic heroes use "cast" for buffs and the swing for every attack.
- **Decisions needed:** which sounds to swap or rebalance after listening (edit SOUNDS in `tools/import_sfx.py`, rerun it with the packs).
- **Next step:** owner listens in game; adjust `tools/import_sfx.py` SOUNDS (files, `volume_db`) and rerun with the five packs extracted (download links in `assets/audio/CREDITS.md`). Then P4-04b (music) when the owner wants it.

## 2026-11-24 (45) — P5-12: Sótanos vs the per-tier bands; Veterano eased after the Taller's weekly stock
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P5-12 done (owner 2026-11-24: per-tier bands Aprendiz 85–90 / Veterano 70–80 / Campeón 55–70, not doc 06's 55–70% for all).
- **Changed:** `data/progression.json` Veterano `enemy_hp` 1.18 → 1.1, `enemy_dmg` 1.13 → 1.06 (+ its doc text); doc 01 difficulty table and measurement note; doc 09 §8 paragraph; doc 10 "Mission success" note; `docs/playtests/2026-11-24-p5-12.md` (tables, commands, `run.sh` / `agg.py`, raw output).
- **Verified:** baseline on main ff1da6d: Aprendiz 89.9% on fresh 8-week campaigns (in band); 24-week, 12 seeds: Veterano 62.5% (below), Campeón 67.9%; `--missions` 97.5% and tier-start 92–96% read high (week-1 / synthetic parties). Kept ×1.1 / ×1.06: Veterano 74.9% (311 expeditions), deaths 0.17, 34 of 36 solvent; ×1.04 / ×1.0 gave 77.1%. `validate_data.py` 0 errors; full `tests/run_tests.gd` 23 of 23.
- **Not verified / risks:** Campeón swings 49–68% between runs with unchanged data (49–59 expeditions each; pooled 62% on 161); a Campeón-only retune would need more expeditions. Aprendiz expeditions inside 24-week campaigns clear 64–69% (weaker parties staying low): not the band's measurement, flagged only.
- **Decisions needed:** none new. The summary line of `playtest_campaign.gd` still compares with doc 06's 55–70%; it could print the tier's own band instead (small tools change, not done).
- **Next step:** owner playtests (P3-17 Casa Comunal, P4-33/P4-34, P3-05e); otherwise P4-04 (audio and narrator lines, placeholder sounds) is the last open coding task in `docs/12-phase-plan.md`.

## 2026-11-24 (44) — P3-17: 7 skills per class, learn 3 at the Casa Comunal, bring 4
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P3-17 review (owner 2026-11-23: 3 new skills per class; bought once at the Casa Comunal, 1,000 ₡ base scaled like other hub prices; bring 4, swap free in town, basic attack fixed).
- **Changed:**
  - Data: 24 new skills (`data/skills.json`), `extra_skill_ids` per class (`data/heroes.json`), `hub.skill_learn_cost` 1000 (`data/balance.json`); doc 03 lists them under each class. Only fields the engine already had, plus `element` on hero attacks (combat now uses the skill's element over the weapon's; Agua Bendita del Tubo and Exorcismo Exprés are sagrado).
  - Rules: `scripts/domain/skill_loadout.gd` (class skills, known, learnable, benched, learn and swap block reasons, the loadout must still reach enemy position 1). `GameState`: `hero_template`, `skill_learn_cost`, `learn_skill`, `skill_slot_block_reason`, `set_skill_slot`; `skill_known` on new heroes; `SkillRanks` trains any known skill.
  - Save v19 (`skill_known`); `tests/fixtures/save_v18.json` from 214023d (README). Migration keeps a valid loadout (4 known class skills, basic first), else the class's 4, keeping learned skills and their ranks.
  - UI: Casa Comunal page: the 4 brought (slot 1 "básico, siempre va"), then "Otras habilidades del oficio" with "Aprender — N ₡" or "Llevar…" (menu of the 3 replaceable skills) and a rank button; hero sheet lists known-at-home and still-to-learn; `skill_icon.gd` glyphs for the new skills; Casa Comunal subtitle in `data/town.json`.
  - Validator: 4 `skill_ids` + 3 `extra_skill_ids` per class, every skill owned by exactly one class, skill `element` known and only on attacks; balance key.
  - `tools/sim_combat.gd --bring id,id` (doc 10).
  - Docs: 01 §6.3, 02 §4, 03, 04 §3.3, 10, AGENTS.md §4 Heroes.
- **Verified:** `validate_data.py` 0 errors; Godot 4.7.2 full `tests/run_tests.gd` 23 of 23 passed (new `test_skill_loadout`: learning, prices, swaps, expedition lock, ranks at home, saves, v18 fixture; `test_ui`: the page learns and brings a skill); 1280×720 screenshot of the Casa Comunal page.
- **Sim (1,000 fights per room kind, Aprendiz, smart policy, level 0):** party Campesino/Montador/Abuela/Tecnólogo: starters 100/100/100% (combat/elite/boss), all 3 new skills brought 99.4/99.1/98.5%; party Guachimán/Exorcista/Médica/Curandero: starters 99.9/99.9/100%, new 99.6/99.8/99.6%. No stalls; the new skills alone are a bit weaker than the starters, which fits extras meant to be mixed in.
- **Not verified / risks:** the campaign bot doesn't learn or swap skills (on purpose, see the plan entry); skill art reuses existing glyphs.
- **Decisions needed:** the owner reads the 24 names and effects (doc 03). Should a veteran from a town event (Veterano de las Bananeras) arrive knowing all 7? Today they know the class's 4, at high rank.
- **Next step:** owner playtest of P3-17 at the Casa Comunal; then the open mission-success decision from entry (42), or P4-04 (audio).

## 2026-11-23 (43) — P4-01/P4-02 cut; merge of main (a second P1-22 fix dropped)
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-01 and P4-02 `cut` (owner 2026-11-23: covered by the hub, expedition screen, victory card, tooltip cards and hero sheet). P1-22 had been fixed on this branch too (same cause, the hunger popup ate the room click; a seeded loop: 1/60 failures before, 0/120 after); main's fix (`_close_popups` before the click) was kept and this branch's test change dropped in the merge.
- **Changed:** `docs/12-phase-plan.md` (P4-01, P4-02 cut; a note under P1-22; new P1-23 done). `tests/test_quirks.gd`: another flaky check found after the merge (P1-23: a random *No le entra el guaro* quirk refused the Cantina booking, 2 in 40 runs); the test clears that hero's quirks first (0 in 60 after).
- **Verified:** after the merge: `validate_data.py` 0 errors; full `tests/run_tests.gd` 22 of 22 passed.
- **Not verified / risks:** none known.
- **Decisions needed:** the open one in entry (42): mission success is above the 55–70% target.
- **Next step:** as in entry (42): owner answers the mission-success decision; else P4-04 (audio) or owner playtest of the `review` tasks (newest P4-33, P4-34, P3-05e).

## 2026-11-23 (42) — P1-22 + P1-15: flaky UI test fixed; mission-success mode in the campaign bot
- **Agent / branch:** Claude Code (cloud) / `betomm/upbeat-einstein-xoe2dl`
- **Status after session:** P1-22 done, P1-15 done. P3-05e gained *Bodega de Hierros* (still review).
- **Changed:**
  - **P1-22:** the expedition screen enters the room it opens on, so when `test_ui`'s walk ended on a hunger turn a hunger popup ate the room click (reproduced every time with `moves_since_meal = 6`). `tests/test_ui.gd` `_close_popups` answers popups before clicking; 20/20 runs pass. No game change.
  - **P1-15:** `tools/playtest_campaign.gd -- --missions N` plays N fresh week-1 expeditions (real screen, provisions, camp, items, traps, curios, hunger, light) and prints **Mission success** with a 95% Wilson interval against doc 06's 55–70% target, plus how the rest ended. Done in the bot, not `sim_combat.gd`, to avoid a second copy of the expedition rules (doc 10 "Mission success").
  - **P3-05e:** Taller upgrade *Bodega de Hierros* (owner yes): `extra_gear_stock` +1/+2/+3 weapons and armors a week, arrives at once when bought; validator, `test_upgrades`, the bot buys it last.
- **Verified:** validator 0 errors; `test_upgrades`, `test_hub`, `test_save_migration` pass; `test_ui` 20/20; full suite 22/22 after merging main (P4-33, P4-34).
- **Results:** `--missions 40`: Aprendiz fresh party **95%** (CI 83–99%), Veterano level 3 / rank 2 / 2 gear **88%** (CI 74–95%). Normal and elite fights almost never lost; the boss is the only real risk.
- **Decisions needed:** mission success is well above the 55–70% target even allowing for the bot being careful. Make the Sótanos harder (boss, elites, fewer provisions), or accept it because real players play worse than the bot? Nothing was changed.
- **Next step:** owner answers the decision above; if "harder", a P5-02 balance task: tune `data/balance.json` / the Sótanos boss and rerun `playtest_campaign.gd -- --missions 40` for Aprendiz and Veterano until both land in 55–70%.

---

## 2026-11-23 (41) — P4-34: building Mejoras fold up, closed by default
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-34 review (owner: the Mejoras hid the shops' inventory).
- **Changed:** `scripts/hacienda/hacienda_hub.gd` `_refresh_upgrades`: the section is a fold bar ("▸/▾ Mejoras del edificio (k/n) — N Reliquias del Abuelo"), closed by default in every building (`_mejoras_open`, per building, not saved); `tests/test_hub_activities.gd` checks closed → click → open.
- **Verified:** `validate_data.py` 0 errors; Godot 4.7.2 full `tests/run_tests.gd` 22 of 22 passed; 1280×720 screenshot of the Taller (grid fully visible, one bar at the bottom).
- **Not verified / risks:** the open state resets when the hub scene reloads (after an expedition).
- **Decisions needed:** none.
- **Next step:** owner playtest of P4-33/P4-34; otherwise the top `todo` in docs/12-phase-plan.md.

## 2026-11-23 (40) — P4-33: event curses read red; N-fight buffs and curses shown as icons on the heroes
- **Agent / branch:** Claude Code (cloud) / `betomm/blissful-dijkstra-f06pdx`
- **Status after session:** P4-33 review (owner screenshot: Altar roto's curse shown as green ▲; "these should be viewable as long as they are in effect").
- **Changed:**
  - `scripts/expedition/expedition_screen.gd` `_result_tone`: a line with a mod list in parentheses ("X: Maldición del altar (-5 precisión, +10 % estrés recibido) por 3 peleas.") is judged by those mods through `TooltipCard.is_bad_line`, before the old "+" = good fallback.
  - `scripts/combat/battle_unit.gd` `_make_buff_icon`: every `camp_buffs` entry gets an icon in the status row above the fighter (exploring and fighting): Salado art + red rim for curses (`CampingSystem.is_debuff`), Chiva art + gold rim for blessings, fights left in the corner (none for whole-expedition ones, ≥ 99), tooltip name / maldición|bendición / origin / fights left / mods.
  - Tests: `test_ui` (curse red, blessing green), `test_feedback` (2 icons, tooltips).
- **Verified:** `validate_data.py` 0 errors; Godot 4.7.2 (downloaded to the scratchpad) `tests/run_tests.gd`: 22 of 22 passed.
- **Not verified / risks:** no screenshot taken; with many statuses + buffs the icon row may get wider than the 160 px fighter (it is an HBox, so it overflows sideways rather than wrapping).
- **Decisions needed:** dedicated icon art for "bendición"/"maldición" instead of reusing Chiva/Salado?
- **Next step:** owner playtest of P4-33 (open a curio like Altar roto, check the red ▼ lines and the icons over the party); otherwise continue the top `todo` in docs/12-phase-plan.md.

---

## 2026-11-23 (39) — P3-05e: the Taller's stock changes every week; 53 new weapons and armors
- **Agent / branch:** Claude Code (cloud) / `betomm/upbeat-einstein-xoe2dl`
- **Status after session:** P3-05e review (owner request: "make taller equipment randomized per week too, and add much more possible equipments weapons and armour").
- **Changed:**
  - `data/items.json`: +27 weapons, +26 armors (now 37 and 36), Tico names (Chuzo de boyero, Picahielos de raspados, Mazo de trapiche, Cadena del Cadejo; Gabacha de pulpería, Overol del ICE, Traje de mascarada, Coraza de carreta pintada…), prices 300–1800, elements, on-hit statuses, element and status resistances.
  - `data/balance.json` `taller.stock_weapons/stock_armor` (6 + 6), `cheap_price` 800, `pricey_min_weight` 0.3, `full_stock_week` 8; validator `BALANCE_KEYS`.
  - `scripts/domain/feria.gd`: the stall draw takes a balance `section` ("feria" default, "taller").
  - `GameState`: `taller_stock`, `refresh_taller()` (new game, every week, old saves), `buy_block_reason` ("El taller no tiene X esta semana."), a buy takes it off the stock, save v18. The week report mentions the Taller.
  - `hacienda_hub.gd`: the Taller grid shows only this week's stock (rebuilt when it changes), with a hint when a filter is empty.
  - `tests/fixtures/save_v17.json` (made from e49c068; README updated), `test_hub` (stock size, filters, buy/remove, save/load, cheap-early draw), `test_town_events`, `test_save_migration`.
  - `tools/art_manifest.json` + `assets/items/`: 53 icons (seeds 6800+), CPU dreamshaper-8, not hand-picked.
  - Docs: AGENTS.md shop rule, doc 02 §5, plan P3-05e.
- **Verified:** validator 0 errors; Godot 4.7.2 Linux `run_tests.gd` 22 of 22; `playtest_campaign.gd --campaigns 2 --weeks 6`: 12/12 cleared, 0 deaths, the bot still buys gear (13% of spending).
- **Not verified / risks:** no long balance run: the dearest new pieces (damage +4, prot 25) are stronger than the old top ones, so later-week runs may get easier; 16 weak icons were re-rolled from 3–4 seed candidates each (the trowel still reads a bit like a blade); nobody has looked at the Taller in the running game.
- **Later (2026-11-23, owner: yes to a stock upgrade):** Taller track *Bodega de Hierros* (`data/upgrades.json`, effect `extra_gear_stock`: +1/+2/+3 weapons and the same armors, 1/2/3 Reliquias + 500/1000/1600 ₡; tops up at once like *Tamaño de Puestos*; `GameState.taller_stock_size`, `_top_up_taller`; validator; `test_upgrades`; the playtest bot buys it last).
- **Decisions needed:** base stock size 6 + 6 OK?
- **Next step:** owner playtest of the Taller over a few weeks; then a P5 balance run (`tools/playtest_campaign.gd --campaigns 6 --weeks 12`) against the latest baseline in `docs/playtests/`. Re-roll any icon with `tools/sd_local.py --only item_<id> --try-seeds 3 --preview-dir <dir>`.

---

## 2026-11-22 (38) — P4-08 follow-up: owner art changes (Segua, Campesina, Murciélago)
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P4-08 review (owner asked for these three after seeing the sheets).
- **Changed:**
  - **Segua** (owner: "ok to be sexualized, with the dead horse head"): look leads with the rotting horse head, then the seductive body (corset dress, stockings, heels); human-face and nudity negatives; `ref_scale` 0.8 (the portrait is that head); seed 5223. Ailment redrawn (hair blob). Corpse = idle tipped by hand: every drawn corpse came with a second, human-faced Segua.
  - **Campesina** (owner: every pose dressed like her attack): idle/cast/hurt/ailment redrawn with the attack sprite as reference (`redo_reference: attack`, 0.6) and the attack outfit in the look (small straw hat, cropped trousers, sandals); attack byte-identical.
  - **Murciélago de bodega** (owner: keep the horns, no human body): flying horned bat; `poses.idle` "flying with wings spread"; `ref_scale` 0.2; `single_figure: bottom` (the tall canvas drew two bats stacked; `keep_bottom_figure` keeps the lower); cropped; corpse = tipped idle.
  - `tools/sd_sprites.py`: per-character `ref_scale` (beasts and sheets), `poses` (pose text per state), `single_figure` (`true` = biggest blob, `"bottom"` = lower of two stacked), `keep_bottom_figure`.
- **Verified:** looked at every pose of the three; validator 0 errors. After merging main (P4-31/P4-32 from another session; only conflict this log's entry numbers): `run_tests.gd` 21 of 22, test_ui failed once ("a hero's turn comes up in a fight", stuck on the map) and passed 2 of 2 reruns; main alone also passes it. Logged as P1-22 (flaky, seen twice today).
- **Not verified / risks:** the Segua's and the bat's corpses and the bat's crop were done by hand on the PNGs; rerunning `sd_sprites.py --force` for them overwrites that (noted in the manifest `_doc_*`). Faint grey smudge above the bat's head in two poses.
- **Decisions needed:** none.
- **Next step:** owner look at the three in a fight; then the plan's remaining todo (P1-15 expedition sim, P4-02 tooltips, P4-01 prep/extraction, P4-04 audio) or P5-03 sign-off.

---

## 2026-11-22 (37) — P4-31 + P4-32: event choices hide odds and outcomes; enemies the heroes' size
- **Agent / branch:** Claude Code (cloud) / `betomm/zen-mayer-gmak4j`
- **Status after session:** P4-31 review, P4-32 review (owner requests from screenshots).
- **Changed:**
  - `scripts/expedition/expedition_screen.gd`: trap buttons "Desarmar" / "Pasar con cuidado" with no %, trap text no longer gives the disarm or trigger odds; hunger text no longer spells out the penalty; "Calentarse" no longer shows its relief; night-ambush log line drops its %. Outcomes still show after the pick (result card / log).
  - `tools/playtest_campaign.gd`: the bot gets the disarm chance from `TrapRules.disarm_chance` instead of parsing the button.
  - `scripts/combat/battle_unit.gd`: `ENEMY_SPRITE_SIZE = HERO_SIZE` (160×262); a unit is a cut-out if its idle PNG exists on disk even when not yet imported (`*.import` is git-ignored, so after a pull the enemies fell back to the framed square with a square glow — the owner's screenshot).
  - `scenes/expedition/expedition_screen.tscn` + `CombatController.layout_enemy_row`: enemy row h_separation −14 for one line (4 × 160 fit the 600 px half-stage), 10 when two compact lines stack (so the 5th still wraps).
- **Verified:** validator 0 errors; Godot 4.7.2 Linux `run_tests.gd`: 21 of 22, then test_ui fixed (row separation) and test_ui, test_enemies, test_feedback rerun green; 1280×720 screenshot: 3 enemies at hero size, red glow hugging the silhouette.
- **Not verified / risks:** no screenshot of a full 4-enemy line (positions computed to fit); the playtest bot's trap branch not run in a campaign.
- **Decisions needed:** none.
- **Next step:** owner playtest of P4-31/P4-32 and the other open reviews; then the plan's remaining todo (P1-15 expedition sim, P4-02 tooltips, P4-01 prep/extraction, P4-04 audio) or P5-03 sign-off.

---

## 2026-11-22 (36) — P4-08: battle sprites for all 15 enemies; enemies stand as cut-outs in battle
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P4-08 review (owner to look at the enemies in a fight).
- **Changed:**
  - `assets/sprites/<enemy>/` for all 15 enemies, 6 poses each, generated on CPU here with `tools/sd_sprites.py` (~15–20 min per enemy; 90 PNGs + metadata).
  - Re-rolls: Monaguillo hurt/ailment redrawn (they had two figures); Susurro redone (look: soaked tattered dress; negatives: bodysuit, latex); Segua redone (look: robed, horse skull; negatives: corset, stockings, heels); manifest seeds updated.
  - `tools/sd_sprites.py`: `dead_tipped` (a beast's corpse = its idle picture tipped onto its side; set for rata, murciélago, cadejo, since the model draws them standing whatever the prompt says) and `txt_states` (draw a beast state from text). `tools/art_manifest.json` docs these.
  - `scripts/combat/battle_unit.gd`: an enemy with sprites is a cut-out like the heroes (140×240, compact 104×170 for two lines; silhouette glow, no frame); without sprites it keeps the P4-21 framed square. `tests/test_ui.gd` compact check takes either size.
  - Environment notes: the venv needed `rembg[cpu]` and a CPU torchvision matching torch (`controlnet_aux` had pulled a mismatched one: "torchvision::nms does not exist"); a model download was cut once by the proxy and simply retried.
- **Verified:** `run_tests.gd` 22 of 22 (after the test_ui fix: test_ui, test_enemies, test_feedback rerun green); validator 0 errors; battle screenshot at 1280×720 shows a sprite enemy with the red silhouette glow.
- **Not verified / risks:** the crowded-stage layout (6 sprite enemies in two lines) only through test_ui's fit checks, not by eye. Known art nits listed in the plan entry.
- **Decisions needed:** owner: keep the nits or re-roll on your machine (Sombra's look, Susurro's/Segua's attack pose, Nuboso's ailment fog box, the rat).
- **Next step:** owner playtest of the open reviews; then the plan's remaining todo (P1-15 expedition sim, P4-02 tooltips, P4-01 prep/extraction, P4-04 audio) or P5-03 sign-off.

---

## 2026-11-22 (35) — P1-01 + P3-08: one test runner; rules tests; real saves from every old version
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P1-01 done, P3-08 done. Owner order (2026-11-22): P1-01, P3-08, then P4-08 (enemy sprites).
- **Changed:**
  - `tests/run_tests.gd` (new): runs the smoke test and every `tests/test_*.gd`, each in its own Godot process (`OS.execute`, works on Windows too); fails on a non-zero exit or a `SCRIPT ERROR`; `--only`, `--skip`, `--verbose`. AGENTS.md §3 now gives this one command instead of the list.
  - `tests/test_rules.gd` (new): combat resolver (hit band, crit cap / multiplier, damage floor, protection cap, death-save penalties) and stress (relief floor, Quebranto / Virtud and its reset, Colapso → Al Borde, a second Colapso's death roll), every threshold read from balance.json.
  - `tests/fixtures/save_v3…v16.json` (13 files; v14 never existed): real saves written by the commit that introduced each version, with `tools/dump_save.gd` (how-to in `tests/fixtures/README.md`). `tests/test_save_migration.gd` (new) loads each with today's code: progress kept, today's hero fields present, saves as v17, nothing lost on reload, then stable. AGENTS.md §6: add the outgoing fixture before bumping `SAVE_VERSION`.
  - `tests/test_ui.gd` `_wait_turn`: 30 s → 120 s wall clock (it failed once while 4 cores were busy importing old checkouts; 3 of 3 alone).
  - The repo clone was unshallowed (`git fetch --unshallow`) to reach the old commits.
- **Verified:** validator 0 errors; `run_tests.gd`: 22 of 22 passed in 104 s (Godot 4.7.2 Linux).
- **Findings:** every old save loads; the first reload after migrating still fills defaults (fresh recruits for saves that had none, whole-number resistances, a sorted camp-skill list) — harmless, so the test checks "nothing lost, then stable" rather than byte-identical.
- **Not verified / risks:** the runner was not tried on Windows (it only uses `OS.execute` with the running executable).
- **Decisions needed:** none.
- **Next step:** P4-08: generate the 15 enemies' battle sprites with `tools/sd_sprites.py` (heroes are done); workflow in the plan entry (`--only <id> --try-seeds 2 --preview-dir`, pick, set seeds in `tools/art_manifest.json`, `--force`). CPU works but is slow.

---

## 2026-11-21 (34) — P3-05c + P3-05d: Feria art and town repaint; Taller weapon/armor ranks
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P3-05c review, P3-05d review (owner asked for both).
- **Changed (P3-05d):**
  - New `scripts/domain/gear_ranks.gd`: weapon / armor ranks 1–5 per hero slot (DD blacksmith, doc 04 §3.4), kept across items, counted only while the slot is worn, resolve as skill ranks; `data/balance.json` `taller.*` (600 / 1300 / 2200 / 3500 ₡, rank 5 + 1 Reliquia; +1 daño/+1 precisión or +3% prot/+2 PV per rank).
  - `data/upgrades.json` `taller`: Forja de Machetes (`weapon_rank_cap` 2→5), Chapería de Armaduras (`armor_rank_cap` 2→5), Horno Eficiente (`cost_discount` 15/30% on rank prices).
  - `GameState`: `gear_rank_cap/cost/block_reason`, `buy_gear_rank`, bonus in `recompute_stats`, hero `gear_ranks`, **SAVE_VERSION 17**. A `taller_compra` closure stops sharpening too.
  - Hub: Afilar / Reforzar rows under the hero's slots on the Taller page; its Mejoras hide while that fold is open (the page can't fit both). Bot: buys ranks after skill ranks and gear, the three tracks in `UPGRADE_ORDER`.
  - Validator (`taller.*`, `rank_costs` shape, cap tracks end at `taller.max_rank`), `test_upgrades` (+16 checks), AGENTS.md, docs 02 §5 / 04 §3.4.
- **Changed (P3-05c):** generated on CPU here (dreamshaper-8, ~40 min for the repaint): `assets/town/feria.png` (`town_feria`, seed 5209, cut out), town repainted (`town_painted.png` + 9 crops, `painted/layout.json` now has `feria`), Cantina crop alpha cleared from x ≥ 814 again (the shed is the Guardabosques' crop). Real icons for the five cursed trinkets (seeds in the manifest; the Diente prompt reworded after two horse heads, seed 6411 is a bone pendant).
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures after P3-05d; test_ui, test_hub, smoke again after the repaint, 0 failures; screenshots (Taller ranks fold open / closed, town with the painted Feria). Balance: 12 seeds × 3 × 24 weeks with the Taller: Veterano 75%, Campeón 60% (70 exp.), deaths 0.14, 34 of 36 solvent — every P5-11 band holds (`docs/playtests/2026-11-21-p5-11.md`).
- **Not verified / risks:** not played by hand. The repaint changed every building crop slightly (same seed/strength; the old ones are in git history). Rank prices are below doc 04's.
- **Decisions needed:** owner: Taller rank prices 600/1300/2200/3500 (doc 04 said 900/1900/3400/5600) — keep? Diente de la Segua icon: keep the bone pendant or re-roll on your machine?
- **Next step:** owner playtest of the P3-05 Feria/Taller work and the town; then pick from the plan's remaining todo (P4-01 prep/extraction screens, P4-02 tooltips, P4-04 audio) or P5-03 sign-off once reviews are done.

---

## 2026-11-21 (33) — P5-11: Veterano / Campeón retuned for the upgraded game
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P5-11 done.
- **Changed:**
  - `data/progression.json`: Veterano `enemy_hp` 1.15 → 1.18, `enemy_dmg` 1.1 → 1.13; Campeón `enemy_hp` 1.6 → 1.65, `enemy_dmg` 1.4 → 1.44. Rewards untouched (owner).
  - `docs/playtests/2026-11-21-p5-11.md` (settings v0–v3 + raw seed-1 output of the kept one), doc 01 §difficulty table, doc 09 summary.
- **Verified:** 12 seeds × 3 campaigns × 24 weeks per setting (`tools/playtest_campaign.gd`, route full). Kept v3: Veterano 77%, Campeón 65% on 63 expeditions, deaths 0.15 per expedition, 34 of 36 campaigns with ≥ 500 ₡ at week 24. Validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR (with the new numbers).
- **Findings:** 6 seeds are too few (unchanged data: Campeón 67% on seeds 1–6, 81% on 7–12). With upgrades + the Feria both tiers were too easy (12 seeds: 82% / 76%), so entry 28's idea of easing Campeón was a small-sample artefact. The tiers are coupled through money: v2 (Veterano +5%, Campeón +10%) halved upgrades and dropped Campeón to 32%.
- **Not verified / risks:** Campeón deaths 0.30 per Campeón expedition (at the limit). Aprendiz 68% (was 71%). Cursed trinkets not in the bot's play. Not played by hand.
- **Decisions needed:** none.
- **Next step:** owner playtest of the open reviews (P3-05a/b Feria, the P3 upgrades, P4-22–P4-25); then P3-05d (Taller tracks + gear tiers: open `data/upgrades.json`, doc 02 §5) or P3-05c on the owner's GPU machine (Feria town art + cursed trinket icons from `tools/art_manifest.json`). Future balance runs: use 12 seeds.

---

## 2026-11-21 (32) — P3-05b: Feria Nocturna upgrades + cursed trinkets
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P3-05b review. Owner order (2026-11-21): P3-05b first, then P5-11.
- **Changed:**
  - `data/upgrades.json` `feria`: *Tamaño de Puestos* (`extra_stock` +1/+2/+3, fills at once when bought) and *Cadena de Comerciantes* (`cost_discount` 10/20/30% on Feria prices; sell-back still half the list price).
  - `data/items.json`: 5 `cursed` accessories (Diente de la Segua, Rosario del Padre sin Cabeza, Espuela del Mandador, Cascabel de la Tulevieja, Peseta del Diablo; 900–1100 ₡). `data/balance.json` `feria.cursed_chance` 0.25: one on top of the stall that week. Never dropped (validator), never from curios or event gifts (code).
  - `GameState`: `is_cursed`, `feria_stock_size`, `_feria_pool`, `_top_up_feria` (from `buy_upgrade`), Feria discount in `item_price`. `feria.gd` `roll_stock(..., count)`. No save change (v16).
  - Item card: "Maldito" line, "Débil a <elemento>" for resist > 1 (it used to say "Resiste"), and lower resistances now red (`tooltip_card.is_bad_line`; also fixes Colmillo de cadejo's −5 resist. estrés showing as good).
  - Hub: Mejoras rows on the Feria page. Bot: skips cursed trinkets; buys the two Feria tracks last in `UPGRADE_ORDER`.
  - Icons: 5 tinted stand-ins in `assets/items/` (+ metadata `stand_in`), real prompts in `tools/art_manifest.json` (`item_<id>`).
  - Validator: `feria` upgrade effects, `feria.cursed_chance`, cursed = accessory with a bonus and a drawback, no cursed drops. Tests: `test_upgrades` (+12 checks), `test_hub`. AGENTS.md §4, doc 02 §8. `tools/screens/feria_screenshot.gd` shows a curse + the Mejoras.
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR, after fixing one flaky check (below); Feria page screenshot at 1080p.
- **Also fixed:** `test_expedition_systems` "the key item is spent" failed 1 run in 4: since P3-16 the Nicho de santos key outcome is weighted (−12 stress 75%, −4 25%) and the test only took −12. It now accepts either.
- **Not verified / risks:** curse strength not balanced by simulation (the bot never buys them). Stand-in icons only roughly match (fang icon shows a dog, coin shows a portrait).
- **Decisions needed:** owner: read the five curse names and texts (doc 08); is 25% a week right?
- **Next step:** P5-11 (owner order): start from `docs/playtests/2026-11-20-p3-upgrades.md`; Veterano enemy_hp/dmg ~+10%, Campeón ~−10% in `data/progression.json`, 6 seeds × 3 × 24 weeks.

---

## 2026-11-21 (31) — P4-30: hero sheet closes on an outside click
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ptolemy-yhk24c`
- **Status after session:** P4-30 review.
- **Changed:** `hacienda_hub.gd`: `_close_on_outside_click(dlg)` (exclusive off, `popup_window` on) used by `_show_hero_sheet`. `tests/test_ui.gd`: click inside keeps it open, click outside closes it (`_click` helper pushes real mouse events; the test fails without the fix).
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR.
- **Not verified / risks:** not tried in a window. Other hub dialogs (Clínica, Despedir, Provisiones, events) are unchanged; reuse `_close_on_outside_click` if the owner wants the same there.
- **Decisions needed:** none.
- **Next step:** owner playtest of P4-29/P4-30; otherwise as entry (29).

---

## 2026-11-21 (30) — P4-29: sharper text at 1080p
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ptolemy-yhk24c`
- **Status after session:** P4-29 review (owner to look at 1080p on Windows).
- **Changed:** `project.godot`: `gui/theme/default_font_antialiasing=2` (LCD subpixel, ClearType-style). Plan entry P4-29 with the findings.
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR; hub and battle screenshots at 1920×1080. Text is already drawn at the window's resolution (font oversampling, also after a resize); oversampling off reproduces the stretched blur. Full hinting / no subpixel positioning / 2D pixel snap gave no sharper text (full hinting spaces letters unevenly), so they were left out.
- **Not verified / risks:** LCD anti-aliasing can't be judged in a Linux screenshot; it shows on a real monitor. On a BGR or rotated screen colored fringes are possible (`gui/theme/lcd_subpixel_layout`).
- **Decisions needed:** if the text is still soft: is the game run as its own window or inside the editor's Game tab (which can scale the picture)?
- **Next step:** owner playtest of P4-29 at 1080p; otherwise as entry (29).

---

## 2026-11-21 (29) — P3-05 split; P3-05a: Feria Nocturna (accessories move off the Taller)
- **Agent / branch:** Claude Code (cloud) / `betomm/hopeful-hopper-ope58w`
- **Status after session:** P3-05 split into P3-05a–d (owner 2026-11-20: "move accessories to the Feria, split and start it"). P3-05a review. P3-05b (Feria upgrades + cursed trinkets), P3-05c (Feria art + repaint, needs a GPU), P3-05d (Taller tracks + gear tiers) todo.
- **Changed:**
  - `GameState`: `shop_of` → pulperia | taller | feria, `is_accessory`, `feria_stock` (rerolled in `end_of_expedition_week` and at a new campaign, `refresh_feria`), Feria buy/sell rules and messages; **SAVE_VERSION 16** (old saves get a fresh stall).
  - `scripts/domain/feria.gd` (new, pure): weekly draw, dearer accessories rarer early. `data/balance.json` `feria.*` (6 a week, one of each; > 550 ₡ at 0.35 weight in week 1, full by week 8).
  - Hub: page `feria` in `hacienda_hub.tscn`; `hacienda_hub.gd` `_build_feria`, the equipment fold moves to whichever of Taller/Feria is open (`_move_equip_to`); Taller filter without Accesorios; shop texts.
  - Town: `data/town.json` `feria` at x 190 / bottom 505 (left of the church, above the bus; x > 900 is under the roster panel). Stand-in art `assets/town/feria.png` cut from the *Feria de artesanía* event picture (`tools/sd_cutout.py --file` + hand mask, dimmed).
  - Town events: `feria_compra/_venta` closures, accessory prices/sell rates name the Feria; *El herrero anda de buenas* → *La de la feria anda de buenas* (same id `guino_de_la_pulpera`, same effect).
  - Validator: `feria.*` keys, 9 town buildings, new services. Tests: `test_hub` (stall, one of each, sell-back, week reroll, save v15→v16), `test_town_events`, `test_ui`. `tools/screens/feria_screenshot.gd`. AGENTS.md §4, doc 02.
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR; screenshots at 1080p (town, Feria page, equipment fold, Taller). Bot comparison (6 × 16 weeks, seed 3, before → with the Feria): Aprendiz cleared 92% → 93%, Veterano 76% → 78%, deaths 0.08 → 0.07 per expedition, equipment spend 219 → 285 ₡ a week: the weekly stall does not slow gearing (differences are run-to-run noise).
- **Not verified / risks:** with 6 accessories a week the bot (and players) gear up a little slower; balance not rerun at the P5-11 scale. The stand-in art is brighter and flatter than the painted town. Not played in a window.
- **Owner decisions (2026-11-21):** 6 accessories a week, one of each: yes. Town events close the Feria: yes — *Aguacero de octubre* closes buying and selling (the carreta is stuck in the mud), *Huelga de transportistas* closes buying (the road is blocked); texts updated, same pictures. Tested in `test_town_events`.
- **Decisions needed:** none.
- **Next step:** owner playtest of P3-05a; then P5-11 (balance, see entry 28) or P3-05b (open `data/upgrades.json`, add the Feria's two tracks; cursed accessories in `data/items.json`).

---

## 2026-11-20 (28) — P3-14 + P3-16 + P3-18 + P3-21: building upgrades, Reliquias del Abuelo, tiered hub prices
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P3-14, P3-16, P3-18, P3-21 review (owner to play). New P5-11 todo (tier retune).
- **Changed:**
  - Owner 2026-11-20: build P3-14 with the building upgrades so they balance each other; upgrades cost Reliquias + colones; include P3-21; max rank starts at 3, heroes above keep their ranks.
  - `data/upgrades.json` (new; 10 tracks over Casa Comunal, Iglesia, Cantina, Guardabosques), `scripts/domain/building_upgrades.gd` (new, pure).
  - `GameState`: `reliquias`, `building_levels`, `buy_upgrade`, `upgrade_*`, `skill_rank_cap`, `tier_price_mult`, `grant_reliquias`, `roll_elite_reliquia`, `camp_class_skills_per_camp`, `activity_slots`; `activity_cost(b, a, hero)` is per hero now; EBAIS/Iglesia/Cantina × tier; **SAVE_VERSION 15** (old saves: no Reliquias, Maestría from the best rank already bought).
  - Reliquia sources: `progression.json difficulties[].reliquias` (1/2/3), `balance.json upgrades.elite_reliquia_chance` 0.25 (elite / roaming kill), curios Caja del abuelo, Nicho de santos, Retrato del abuelo (`reliquias` outcome). `hub.tier_price_mult` [1.0, 1.4, 1.8].
  - `skill_ranks.gd` `block_reason(..., cap)`; `camping_system.gd` `deal_hand(hero, extra)`.
  - Hub: Mejoras rows on the four pages, Reliquias next to the colones, tier-price notes; loot card + victory screen show Reliquias. `tools/screens/upgrades_screenshot.gd`.
  - Validator: upgrades.json schema, difficulty `reliquias`, curio key, `hub.tier_price_mult`, `upgrades.elite_reliquia_chance`. `tests/test_upgrades.gd` (new, in AGENTS.md list); `test_progression`, `test_hub_activities` updated.
  - `tools/playtest_campaign.gd`: buys Maestría (when capped) + Plan de Formación before ranks, other upgrades after ranks/gear; per-hero relief prices; reports levels and Reliquias.
  - Docs 01, 02, 04, 09, AGENTS.md §4; `docs/playtests/2026-11-20-p3-upgrades.md`.
- **Verified:** validator 0 errors; Godot 4.7.2 Linux: smoke + all 20 tests 0 failures, no SCRIPT ERROR; screenshots of the four pages at 1080p. Balance (18 × 24 weeks, 4 settings): kept v4 = 74% overall, Veterano 86%, Campeón 49% (39 exp.), 0.12 deaths, 18 of 18 solvent, 15 of 24 upgrade levels by week 24.
- **Merged with main (2026-11-20):** main brought P4-26/27/28 (other-sex portrait loading, resistance icons, status icons, town-event modal with 58 pictures). Only conflict: HANDOFF.md entry numbers (this branch's became (24)–(28)). Save stays v15. After the merge: validator 0 errors, 0 warnings (the amarrado icon now exists); smoke + all 20 tests 0 failures. Entry (22)'s next step (the smoke flake) is P1-20, done in entry (26).
- **Not verified / risks:** Veterano above and Campeón below their bands (P5-11). Not played in a window. Iglesia/Cantina tracks are per building, not per activity as doc 02 §7 sketched (noted there).
- **Decisions needed:** P5-11 lever: enemy numbers for Veterano/Campeón, or soften the Campeón side (Maestría cheaper, tier ×1.8 lower)?
- **Next step:** P5-11: start from `docs/playtests/2026-11-20-p3-upgrades.md`; try Veterano enemy_hp/dmg up ~10% and Campeón down ~10% in `data/progression.json`, run 6 seeds × 3 × 24 weeks.

---

## 2026-11-20 (27) — P4-06: readable map rooms (bigger, color per type, legend)
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P4-06 review. P3-14 (level-tiered hub prices): discussed with the owner, not started; my advice was to defer it to the building upgrades (P3-16/P3-18) or cut it, since it would squeeze the economy P5-06 just settled. Left `todo`.
- **Changed:** `scripts/expedition/map_view.gd` (CELL 72, ROOM 56, `TYPE_COLORS` / `TYPE_NAMES` frames, outer rings for current/reachable, `_draw_legend` wrapping legend; rooms centered above the legend); new `tools/screens/map_screenshot.gd` (+ .uid).
- **Verified:** screenshots at 1920×1080 and 1280×720 (xvfb + opengl3); validator 0 errors; test_ui, smoke_expedition, test_retreat, test_enemies 0 failures.
- **Not verified / risks:** fewer rooms fit in the panel at once (bigger cells; the map stays centered on the current room). Colors picked for contrast on the dark map, not checked for color-blind players (the icons and the tooltip still say the type).
- **Decisions needed:** owner: keep, or tweak colors/size.
- **Next step:** owner playtest of the open reviews (P4-06, P4-22–P4-25, P3-13, P3-20, P5-10); then P3-14 decision (defer or cut).

---

## 2026-11-20 (26) — P1-20: smoke expedition fails on a hang, not on a long fight
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P1-20 done.
- **Changed:** `tests/smoke_expedition.gd`: the 3000-frame total cap is gone (96 expeditions measured today: median 1444, max 2938 frames — almost at the cap). Now a run fails when nothing happens for `STALL_STEPS` (600) frames in a row (no room move, hero turn, target pick, event button or screen-mode change); `MAX_STEPS` 30000 only stops an endless loop. The "expedition ended" line prints frames used and the longest still stretch. `-- --hang-test` makes the bot stop acting in fights to prove a hang still fails.
- **Verified:** Godot 4.7.2 Linux: 32 smoke runs in a row, 0 failures, no SCRIPT ERROR (longest 2525 frames, longest still stretch 102); `--hang-test`: all 3 expeditions FAIL with "HANG". Validator 0 errors. Other tests not rerun (only this test file changed).
- **Not verified / risks:** none known.
- **Decisions needed:** none.
- **Next step:** P3-14 (level-tiered hub prices): read doc 04 for the price tiers, then `GameState` price helpers (`camp_price`, `activity_cost`, EBAIS) and `data/balance.json`.

---

## 2026-11-20 (25) — P5-06 closed: week-24 target is "solvent"
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P5-06 done.
- **Changed:** owner 2026-11-20 chose option (a) from entry (24): the week-24 money target is "solvent (≥ 500 ₡)", not a 4–8k bank. Plan and doc 09 §8 updated. No code or data change.
- **Verified:** docs only; validator 0 errors.
- **Not verified / risks:** 1 of 18 bot campaigns still ends under 500 ₡ (169 ₡).
- **Decisions needed:** none.
- **Next step:** P1-20 (smoke expedition sometimes runs out of frames): open `tests/smoke_expedition.gd`, run it ~10× with Godot and find which seed/run hits the step limit.

---

## 2026-11-20 (24) — P5-06: Veterano/Campeón re-measured after drops; bot fixes; bank band open
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P5-06 review (was blocked). Its clear-rate and death targets were already met by P5-08/P5-09; this session re-measured after P5-10 (drops) and looked at the week-24 bank.
- **Changed:**
  - `tools/playtest_campaign.gd`: (1) Iglesia/Cantina weeks booked before the party is picked are now reported under Iglesia (they showed up as "Hires", ~700 ₡/week; recruits are free). (2) `_calm_heroes()`: heroes at `sim_policy.RETREAT_STRESS` (150) who got no relief week stay home and rest; free recruits fill the party. Before, broke campaigns sent them out to retreat from the first fight every week with no loot.
  - `docs/playtests/2026-11-20-p5-06.md` (table + seed 1 raw), doc 09 §8, plan.
  - No game data changed.
- **Verified:** 6 seeds × 3 campaigns × 24 weeks (full route), Godot 4.7.2 Linux, twice (old bot, new bot): 72% overall, Veterano 72%, Campeón 74% (19 expeditions), 0.11 deaths/exp, weeks < 500 ₡ 19 → 9, week-24 bank 4–8k in 7 of 18 (median 2.7k). Validator 0 errors. Unit tests not rerun (only a tools script changed).
- **Not verified / risks:** direct route not re-run; Campeón samples are ~20 expeditions per setting (5–6 of 18 campaigns reach it), so its number is noisy (P5-08 tier-start: 63%).
- **Decisions needed:** the "bank 4–8k at week 24" target. Money in ≈ out every week and the bot spends down to its 1000 ₡ reserve, so the bank shows where a campaign is in its spending cycle (169 to 13.5k), not difficulty. With rewards frozen, options: (a) drop/soften the target to "solvent (≥ 500 ₡) in week 24" (17 of 18 now); (b) cheaper Iglesia/Cantina (relief is ~27% of spending); (c) a higher bot reserve (a policy choice, not the game).
- **Next step:** owner answers the bank decision; if (a), set P5-06 done. Otherwise P1-20 (smoke expedition runs out of frames) or P3-14 (level-tiered hub prices).

---
## 2026-11-20 (23) — P4-28: town-event modal with a picture per event
- **Agent / branch:** Claude Code (cloud) / `betomm/nice-franklin-xo0yr1`
- **Status after session:** P4-28 review (owner looks at the art). Started as P4-26 (commit messages say so); renamed P4-28 when merging main, which had used P4-26/P4-27 meanwhile. Main's Amarrado icon (P4-27) kept over the one generated here.
- **Changed:**
  - `hacienda_hub.gd` `_show_event_card`: Darkest Dungeon-style scroll — big centered title, 16:9 framed picture (frame tinted by good/bad/special), centered flavour text, effects in their own dark box; resurrect / paid-offer choices stay below. The window bar shows "Buena noticia / Mala noticia / Suceso".
  - `tooltip_card.gd`: `banner(path, size, hue)`; `is_bad_line` no longer paints "-N estrés" lines red (less stress is good).
  - `town_events.gd`: `image_path(ev)` → `res://assets/events/<id>.png`.
  - Art: 58 pictures `assets/events/<id>.png` (640×360, generated 768×432) + metadata, manifest ids `event_<id>` (seeds 7001+, coloured style, "monochrome, sepia" negative). corte_de_luz and veranillo_de_san_juan were re-rolled with sharper prompts (veranillo seed 7008). 
  - `tools/validate_data.py`: every town event needs its picture. `tests/test_ui.gd`: every event card has its title and a loaded picture. New `tools/screens/town_event_screenshot.gd`.
- **Verified:** validator 0 errors, 0 warnings; Godot 4.7.2 Linux: smoke + all 19 tests 0 failures, no SCRIPT ERROR; screenshots of several event cards reviewed. `test_ui` failed once on "a hero's turn comes up in a fight (room , …)" — the random map had no combat room found; passed on every rerun (pre-existing flake). After merging main: all green except `test_expedition_systems` "the key item is spent for its outcome", which fails ~1 in 3 runs on untouched origin/main too (pre-existing flake).
- **Not verified / risks:** not looked at in a running game window at other resolutions (the card is 560 px wide + picture 315 px high; fits 720p).
- **Decisions needed:** owner look at the 58 pictures; any can be re-rolled with `tools/sd_local.py --only event_<id> --try-seeds 3 --preview-dir <dir>` and a new seed in the manifest.
- **Next step:** owner playtest of P4-22–26; find the test_ui / test_expedition_systems random flakes.

---
## 2026-11-20 (22) — P4-27: missing status icons (Empujones, Amarrado, Embargado)
- **Agent / branch:** Claude Code (cloud) / `betomm/tender-newton-5a2hb7`
- **Status after session:** P4-27 done.
- **Changed:**
  - Checked every status and resist category against `assets/status/`: missing were `movimiento` (Empujones resistance), `amarrado` (manifest entry existed, never generated: the old validator warning) and `embargado` (no entry). `cuidando` uses `guardia` on purpose (`ICON_ALIAS`).
  - `tools/sd_local.py` on CPU (dreamshaper-8), 3–4 candidates each, picked by eye: amarrado = coiled rope (seed 6562), embargado = chained rusty padlock (6591), movimiento = muddy boot kicking dust (6602; a first try with a shoving hand came out as claws). Manifest seeds match the picks, so `--only <id> --force` reproduces them.
- **Verified:** validator 0 errors, **0 warnings**; Godot 4.7.2: test_ui, test_status 0 failures; hero sheet screenshot shows the Empujones boot. Battle status row and expedition panels load these through the same paths as the other icons.
- **Not verified / risks:** icons are dark like the rest of the set; the boot is the dimmest at 20 px. Re-roll with `--try-seeds` if the owner wants something else.
- **Decisions needed:** none.
- **Next step:** the smoke/expedition_systems flake from entry (21): loop `tests/smoke_expedition.gd` until it fails and find the fight that never ends.

## 2026-11-20 (21) — P4-26: missing other-sex portraits; resistance icons + tooltips in the hero sheet
- **Agent / branch:** Claude Code (cloud) / `betomm/tender-newton-5a2hb7`
- **Status after session:** P4-26 done.
- **Changed:**
  - Cause of the blank portraits: P4-24's other-sex PNGs (`exorcista_m`, `abuela_m`, …) not yet imported by the owner's Godot. `portrait_path` picked them (raw file exists) but every screen loaded through `ResourceLoader`, which only sees imported files → empty picture.
  - `GameState.load_texture(path)` (cached): imported resource, else `Image.load_from_file` on the raw PNG, else null. Used by `tooltip_card.picture`, the hub roster row, the expedition hero/enemy info portraits, the victory card and battle sprites (`battle_unit._load_textures`).
  - Hero sheet (`hacienda_hub._resist_grid`): Resistencias is now a 3-column grid, icon (`assets/status/<icon>.png`, or a letter badge) + name + % ("Inmune" in blue), tooltip "Name — %\nwhat it protects against". `data/statuses.json` `resist_categories[]` gained `desc`; Empujones (no icon art) has `color`/`letter` for its badge.
  - `tests/test_ui.gd`: sheet has every resistance with icon + tooltip; `load_texture` works. New `tools/screens/hero_sheet_screenshot.gd`.
- **Verified:** validator 0 errors (old amarrado icon warning); Godot 4.7.2 Linux: smoke + all 19 tests 0 failures, no SCRIPT ERROR. Screenshot of the sheet checked (icons, male Exorcista portrait). `smoke_expedition` failed once (2 failures: an expedition that never ended) and passed 3 reruns with and 3 without this change: a pre-existing random flake like the `test_expedition_systems` one in entry (20).
- **Not verified / risks:** the hover tooltip itself couldn't be captured headless (the sheet is an embedded dialog); the quirk badges in the same dialog use the same `tooltip_text` path. Opening the project in the editor once imports the new art anyway.
- **Decisions needed:** Empujones has no icon art (letter badge ↔); generate `assets/status/movimiento.png` if wanted.
- **Next step:** look into the smoke/expedition_systems flake: run `tests/smoke_expedition.gd` in a loop until it fails and read the stuck fight (201 hero turns, 7 moves) — likely a fight that never ends; check the drag penalty in `scripts/combat/` for a case where nobody can hit.

## 2026-11-20 (20) — P4-25: random starting party, always 2 warriors + 2 supports
- **Agent / branch:** Claude Code (cloud) / `betomm/relaxed-darwin-k1c6iz`
- **Status after session:** P4-25 done.
- **Changed:**
  - `data/heroes.json`: each class has `role` — warrior: campesino, montador, guachiman, exorcista (doc 03 Vanguard + the front-line Exorcista [1,2,3]); support: abuela, medica_josefina, curandero, tecnologo (Sustain + the back-line Tecnólogo [2,3,4]). New top-level `starter_party` {warrior: 2, support: 2, fixed: [campesino, montador, abuela, tecnologo]}.
  - `GameState.reset_party_from_catalog(random_classes := false)`; `true` draws `starter_class_ids_random()` (warriors first, each group sorted by front-most preferred position). Used by a clean start (`SaveService._ready` with no save) and `dev_reset_campaign`. Tests, sims, playtest bot and screenshot tools still call it without the flag and get the fixed party.
  - `tools/validate_data.py`: `role` required; `starter_party` counts must fit the roles and add to 4; `fixed` = 4 different classes.
  - `tests/test_hub.gd`: 30 random draws are always warrior, warrior, support, support with no repeats, and vary.
- **Verified:** validator 0 errors (old amarrado icon warning); Godot 4.7.2 Linux: smoke + all 19 tests 0 failures, no SCRIPT ERROR. `test_expedition_systems` failed once (1 failure) in the first full run and passed 5 reruns, with and without this change — looks like a pre-existing random flake.
- **Not verified / risks:** not looked at in a running game window. Saves are untouched (no SAVE_VERSION change): an existing campaign keeps its heroes; only a new one or the dev reset rolls.
- **Decisions needed:** owner check the role split (Exorcista as warrior, Tecnólogo as support) — change `role` in `data/heroes.json` if wanted.
- **Next step:** owner playtest of P4-22/23/24/25; find the `test_expedition_systems` flake (run it ~20× and print the failing check).

---

## 2026-11-20 (19) — P4-24: heroes are men and women (names, class names, portraits, sprites)
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-24 review. Merged main (P3-13/P3-20): both had bumped the save to v13 on their own; now v14 (migrations are field-based, so either v13 save loads).
- **Changed:**
  - `data/heroes.json`: per class `base_sex`, `class_names` {m, f}, `names_m` + `names_f` (20 each, 320 names, none twice; includes Keilor, Tito, Don Vito, Greivin). The old `names` list is gone (validator rejects it).
  - `game_state.gd`: heroes get `sex` (recruits 50/50), names skip ones in use (roster, recruits, graveyard), `class_name_for`, `art_id` / `portrait_path` / `sprite_id` (other-sex art, falling back to the class art). Save v13: old heroes get a sex from the name lists, else the class's `base_sex`.
  - All portrait/sprite users go through `GameState.portrait_path` / `sprite_id` (battle_unit, expedition, victory, hub, hero_card).
  - Art: 8 portraits `assets/portraits/<id>_<m|f>.png` and 8 sprite sets `assets/sprites/<id>_<m|f>/`. `tools/sd_sprites.py`: per-character `redo_states`, `redo_modes`, `redo_seeds`, `redo_reference` ("portrait"); a redrawn dead pose is drawn on a wide band (`redo_band`) so no second standing figure appears.
  - `AGENTS.md`: "Men and women" rule; validator checks it.
- **Verified:** validator 0 errors (1 old warning: status_amarrado icon); smoke + all 19 tests 0 failures; every sprite set reviewed on a contact sheet next to its portrait.
- **Not verified / risks:** not looked at in a running game window; SD re-rolls are seed-specific (a fresh sheet regeneration would change them).
- **Decisions needed:** owner look at the art (guachimana dead pose has a dark chair shape behind her; tecnóloga dead has a small brass gear).
- **Next step:** owner playtest of P4-22/23/24; P3-13/P3-20 (merged from main) are also waiting for review.

---

## 2026-11-19 (18) — P3-13 follow-up: town events reach the Guardabosques
- **Agent / branch:** Claude Code (cloud) / `betomm/trusting-hamilton-bga408`
- **Status after session:** P3-13 review (prices approved by the owner: 500 / 300 / 100 ₡).
- **Changed:**
  - New town-event service `guardabosques` (validator `services`, `TownEvents.SERVICE_NAMES`, `town_events.json` _doc). `data/town.json`: the building is `closed_by` it (greyed in town).
  - `GameState.camp_price(kind)` = balance price × `service_mult(…, "guardabosques")`; `camp_closed_reason()` blocks learn / fix / swap; the page shows the closure in red and the event prices; the bot reads `camp_price("learn")`.
  - 2 new events (58 now), `dd` "(Tico extra: Guardabosques)": *Día de los Parques Nacionales* (Guardabosques −50%) and *Quema en el Arenal* (closed; Casa Comunal −50%, the same "one closed, another cheaper" shape as the DD-style negatives).
  - `test_town_events`: half price, lesson charged at the event price, closed blocks learn and fix, Casa Comunal half price.
- **Verified:** validator 0 errors; test_town_events, test_ui, test_progression, test_hub 0 failures. Full run (Godot 4.7.2 Linux): smoke + all 18 tests 0 failures, no SCRIPT ERROR.
- **Not verified / risks:** the two new event texts need the owner's tone check (doc 08); they join the shuffled deck, so every other event comes up a little less often.
- **Decisions needed:** none.
- **Next step:** owner playtest the Guardabosques; then P3-21 once P3-16 brings building upgrades.

---

## 2026-11-19 (17) — P3-13: Guardabosques del Arenal (learn, fix, swap camp skills)
- **Agent / branch:** Claude Code (cloud) / `betomm/trusting-hamilton-bga408`
- **Status after session:** P3-13 review; P3-21 (upgrade tracks) added as todo (owner: later).
- **Changed:**
  - Owner 2026-11-19: a new hero knows **3 of their 6** class camp skills (random, `CampingSystem.starting_known`); the fogata draws only known ones. Heroes from saves before v13 know all 6.
  - `data/balance.json` `camp`: `known_at_hire` 3, `learn_price` 500, `fix_price` 300, `shared_swap_price` 100 (+ `BALANCE_KEYS`).
  - `camping_system.gd`: `known_ids`, `knows`, `fixed_id`; `deal_hand` = shared + fixed (if any) + random known class skills up to `class_skills_per_camp`.
  - `GameState`: hero fields `camp_known`, `camp_fixed`; `learn_camp_skill`, `fix_camp_skill` ("" lets go, free), `swap_shared_camp_skill`, `camp_*_block_reason`, `camp_shared_options`; **SAVE_VERSION 13** (shared-only `camp_skill_ids`, known = all 6, fixed checked).
  - Town: the shed right of the Cantina is now the Guardabosques. Its pixels were split off `assets/town/painted/cantina.png` (alpha x ≥ 815 moved) into `painted/guardabosques.png`, rect in `painted/layout.json`; `assets/town/guardabosques.png` is the same cut as a stand-in; `data/town.json` entry; `tools/art_manifest.json` `town_guardabosques` for real art. Validator now wants 8 buildings.
  - Hub: page `guardabosques` (`hacienda_hub.tscn` + `_refresh_guardabosques` / `_ranger_row`): 6 class rows (Aprender / Fijar / Soltar) and 2 shared rows (Cambiar por …); in `HERO_PAGES`. Hero sheet marks unknown and fixed skills.
  - Bot: learns one class camp skill per hero a week while it keeps RESERVE, watch skills first (`row["camp_learned"]`).
  - Tests: `test_progression` (start with 3, draw from known, learn/fix/let go/swap, no money, v12 migration), `test_ui` (8 buildings, page rows, Aprender works). Docs 01 §4.4, 02 §9 and hub table.
- **Verified:** validator 0 errors; test_progression, test_ui, test_hub, test_save 0 failures; screenshots of the town hover and the page (1280×720). Full run with Godot 4.7.2 (Linux, scratchpad): smoke + all 18 tests 0 failures, no SCRIPT ERROR; `playtest_campaign -- --campaigns 1 --weeks 4` runs clean (no SCRIPT ERROR).
- **Not verified / risks:** the next `tools/town_paint.py` repaint uses the stand-in `guardabosques.png` (a dark 89×97 cut) and the Cantina cut-out still contains the shed, so run `sd_local.py` + `sd_cutout.py` for `town_guardabosques` first. Prices are guesses; the bot spends some money on lessons now, so P5-09 baselines shift a little.
- **Decisions needed:** answered 2026-11-19: prices kept; town events reach it (entry 18).
- **Next step:** owner playtest the Guardabosques page; then P3-21 once P3-16 brings building upgrades.

---

## 2026-11-19 (16) — P3-20: 4 more class camp skills per class, drawn at random at every fogata
- **Agent / branch:** Claude Code (cloud) / `betomm/trusting-hamilton-bga408`
- **Status after session:** P3-20 review.
- **Changed:**
  - `data/camp_skills.json`: 32 new class skills (4 per class, Tico names), so each class has 6; new `class_skills_per_camp: 2`.
  - `data/heroes.json`: `camp_skill_ids` now lists only the hero's 2 shared skills (was 2 class + 2 shared).
  - `camping_system.gd`: `shared_skills`, `class_pool`, `class_skills_per_camp`, `deal_hand` (shared + random class draw), `hand_skills`; `hero_skills` = shared + whole pool. Old saves with 4 ids keep only their shared ones (no save bump needed).
  - `expedition_screen.gd`: `_camp_hands` dealt in `_camp_begin`; the respite menu shows `camp_hand(h)`; the hint says class skills change at every fogata.
  - `hacienda_hub.gd` hero sheet: the 2 shared skills, then the 6 class skills ("en cada fogata le salen 2 al azar").
  - `tools/playtest_campaign.gd` bot uses `screen.camp_hand`; `tools/validate_data.py` requires 2 shared ids, 6 class skills per class (one helping others), `class_skills_per_camp` 1..6; `tests/test_progression.gd` checks the hand and the draw.
- **Verified:** validator 0 errors. Godot 4.7.2 (Linux, scratchpad): import; smoke_expedition + all 18 tests 0 failures, no SCRIPT ERROR (test_guard prints no count; all its checks ok).
- **Not verified / risks:** camp balance: a hand of 2 random class skills may lack a watch (prevent_ambush) skill more often than the old fixed loadout; no playtest_campaign rerun.
- **Decisions needed:** owner: review the 32 names/effects (doc 08 tone); is 2 class skills per fogata the right count?
- **Next step:** owner playtest a fogata; then P3-13 (Guardabosques) — decide whether it picks the shared skills or raises `class_skills_per_camp`.

---

## 2026-11-19 (15) — Quirks after an expedition: much rarer, one at most
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P3-06 tuning (no new task).
- **Changed:** `data/balance.json` `quirks.positive_chance` 0.25 → 0.08, `negative_chance` 0.25 → 0.08, `disease_chance` 0.08 → 0.04; `QuirksScript.roll_after_expedition` rolls the three in random order and stops at the first hit (one new quirk per hero per expedition at most). Chance a hero gains something: ~48% → ~19%. `test_quirks` checks exactly one at 100%.
- **Verified:** validator 0 errors; test_quirks, test_hub, test_hub_activities, test_save, smoke 0 failures.
- **Not verified / risks:** the playtest bot's Clínica spending will drop; P5-09 baselines were made with the old rates.
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (14) — P4-23: the hero sheet ("Ficha de X") from the town roster
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-23 review.
- **Changed:**
  - `hacienda_hub.gd`: `_show_hero_sheet(h)` — a scrolling 620 px card dialog: portrait 150, name/class/resolve/XP, state chips, ideal positions; stats grid; resistances (statuses + elements); equipment tiles (`ItemHoverScript`); skills (`SkillButtonScript` icons with pips + description + effects); quirks (badge with tooltip + flavour + effect); camp skills; Al Borde survivals this expedition.
  - Roster row click: no building open → the sheet; a building open → pick the hero (as before). `_roster_click_hint()` sets the hover text accordingly (the old "Clic para ver su equipo y sus habilidades" pointed nowhere).
  - `test_ui`: the click opens "Ficha de X" with stats, resistances, equipment and one skill icon per skill.
- **Verified:** validator 0 errors; smoke + all 19 tests 0 failures (the suite finished just after the push); screenshots at 1920×1080 (top and bottom of the sheet).
- **Not verified / risks:** none known.
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (13) — P4-20 follow-up: dev menu sets colones, resets the game, scrolls
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` (→ `main`)
- **Status after session:** P4-20 done (follow-up).
- **Changed:**
  - `hacienda_hub.gd` `_show_dev_menu`: "Colones en la bolsa" SpinBox + "Poner"; the Resolución hero list in a ScrollContainer (`DevHeroes`, max 300 px); "Reiniciar el juego desde cero…" → `_confirm_dev_reset` card → `dev_reset_game()` (wipe save, reset state, save, reload the scene).
  - `GameState.dev_set_colones(n)` (turns infinite money off, not counted as week income/spending); `GameState.dev_reset_campaign()` copies every script variable's default from a fresh unattached GameState, then reloads catalogs, starter alforja and the four starter heroes.
  - `SaveService.wipe_save()` deletes `save.json`, `.bak` and `.tmp` (broken-save copies stay).
  - `test_hub`: set colones, full reset.
- **Verified:** validator 0 errors; smoke + all 19 tests 0 failures; screenshot of the dev menu with 30 heroes at 1920×1080.
- **Not verified / risks:** telemetry.jsonl is not wiped by the reset (it is a log, not game state).
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (12) — P4-22: Clínica card rows, quirk tooltips, 18 new quirks, 30 beds
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` (→ `main`)
- **Status after session:** P4-22 review.
- **Changed:**
  - `hacienda_hub.gd` `_add_clinic_button`: a card row per hero like the Terminal's (header, PV/estrés, quirk badges, "Tratar (n)" button kept as meta `treat`); the button tooltip no longer lists the quirks.
  - `hero_card.gd`: quirk badges take the mouse and show `quirk_tooltip(id)` (name — kind, flavour, "Efecto: …", fijado / curable line).
  - `data/quirks.json`: +8 positive (Ojo de boyero, Mano de tortillera, Aguantador, Lengua de serenata, Patas de cabro, Sangre de toreador, Más tico que el gallo pinto, Chispa), +8 negative (Torta andante, Chismoso, Manos de mantequilla, Goma eterna, Alma de feriado, Corazón de pollo, Pleitero, Le tiene pereza a la misa), +2 diseases (Sereno, Empacho).
  - `data/balance.json` `limits.roster_cap` 8 → 30 (owner). Roster and Clínica lists scroll.
  - `test_quirks`: rows by `treat` meta, badge tooltips.
- **Verified:** validator 0 errors; smoke + all 19 tests 0 failures (test_expedition_systems failed once more at random in the suite, passed on rerun — the known flake).
- **Not verified / risks:** with 30 beds the playtest bot may hire more heroes; the P5-09 baselines were made with 8. New quirk names need the owner's doc 08 read.
- **Decisions needed:** none.
- **Next step:** owner playtest of the Clínica page.

---

## 2026-11-19 (11) — No event option has a single fixed result
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` (→ `main`)
- **Status after session:** content pass on P2-02 (no new task).
- **Changed:**
  - `data/curios.json`, edited as text to keep its hand formatting:
    - the 8 choice options that had one outcome now have 2–3 (e.g. "Esconderse hasta que pase": 70% the old wait, 30% an ánima leaves a candela);
    - the 12 key-item options moved from `key_outcome` to weighted `key_outcomes`: 75% the old good result, 25% a smaller twist (new Spanish lines, doc 08 tone).
  - `GameState.curio_options` reads `key_outcomes` (falls back to `key_outcome`).
  - `validate_data.py` requires ≥ 2 outcomes on every choice, key option and Examinar table.
  - `test_expedition_systems` "Option variety": every option has 2+ results, and the key gives both over 200 tries, mostly the good one.
  - `test_equipment` / `test_expedition_systems` read `key_outcomes`.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
- **Not verified / risks:** the new Spanish lines need the owner's read (doc 08).
- **Decisions needed:** none.
- **Also:** looted items on both victory screens (the card after a fight, the expedition's screen) show the item card on hover (`scripts/ui/item_hover.gd`, a PanelContainer that hands its hover to the item card; its children ignore the mouse). One `test_expedition_systems` run failed once at random during the suite and passed 3/3 on its own (a random event roll; worth pinning down).
- **Next step:** owner playtest.

---

## 2026-11-19 (10) — Battle stage: info panel closes on click-away, 5+ enemies stack, long-range skills reach all
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** fixes on P4-21 / P1-03a (no new task).
- **Changed:**
  - **Info panel:** the hero/enemy details panel closes on any left-click that isn't on the panel or on a fighter's painted part (`_input`; the holder rect + 12 px, because a hero's unit box spans the stage height).
  - **Enemy row:** `EnemyRow` is an `HFlowContainer` (end-aligned, `reverse_fill`).
    - `CombatController.layout_enemy_row` puts positions 1–4 on the bottom line (1 nearest the middle) and a 5th+ on the line above.
    - With more than 4 enemies, portraits shrink to `ENEMY_COMPACT` 118 px (`BattleUnit.set_compact`), sized so a 5th never fits on the first line. `ENEMY_SIZE` 146 → 140 so four fit on one line.
    - Enemies (and corpses) never spill over the party any more.
  - **Long-range skills:** a hero skill used from position 3 or 4 that reaches 3 or 4 reaches every enemy position (owner: Dron Casero couldn't hit position 1).
    - Dron Casero 2–4, Mecatazo, Silbatazo and Liturgia de Hierro 1–3 → 1–4.
    - Retén (used from 1–2, reaching 2–3) stays melee.
    - `validate_data.py` enforces the rule; `AGENTS.md` formation rule updated.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures (new checks in `test_ui`).
  - Screenshot of a boss fight with 5 units.
- **Not verified / risks:**
  - The ranged reach is a small buff for the Tecnólogo, Montador, Guachimán and Exorcista; not re-measured with the bot.
  - Corpses still lie tipped over beside the living.
- **Decisions needed:** none.
- **Also:** dragging a piece of equipment lights up where it can go (owner request). `EquipSlot` and hero `BattleUnit`s listen for `NOTIFICATION_DRAG_BEGIN` / `DRAG_END` and reuse their own `_can_drop_data`: matching slots get a gold glowing border, heroes a green silhouette glow. `test_ui` drives a real drag with `force_drag` / `gui_cancel_drag`.
- **Also:** target picks light only valid targets (owner request).
  - The red "current target" marker no longer glows on enemies the chosen skill can't reach (e.g. Machetazo vs positions 3–4). It is cleared while picking and restored by `_clear_selectable` → `_combat._refresh_markers()`.
  - Heals (skills with `heal_min`, items with a `heal` effect) can't pick Embargado allies (`_action_heals`). With nobody left the action doesn't fire and the log says why.
- **Next step:** owner playtest.

---

## 2026-11-19 (9) — P5-10 — Enemy drops, battle victory card; alforja fixes
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-10 `review`.
- **Changed:**
  - **Drops:**
    - `data/enemies.json`: every enemy has 3 themed `drops` {item, chance}. Totals: vermin ~0.15, ordinary ~0.18, Cadejo 0.45, bosses 0.70.
    - `scripts/domain/loot_drops.gd`: one roll gives at most one item; × `drops.chance_mult[difficulty]` × `loot_mult()` (Luz, town event), capped at `drops.max_total_chance` 0.9.
    - `GameState.roll_drops(enemies)`: only the dead, not the fled; into the alforja and the ledger; what doesn't fit is reported.
    - The validator checks 3 different known items, 0 < chance < 1, total ≤ 0.8, and the new balance keys.
  - **Battle card:** `expedition_screen._show_battle_result` after every won fight that isn't the boss:
    - colones and drops with icons, plus what didn't fit;
    - for each hero: PV a → b, stress ±, fallen, new Quebranto/Virtud;
    - the party snapshot is keyed by hero `uid` (a Dictionary key hashes by content and stopped matching once PV changed).
    - Boss drops go to the expedition victory screen via the ledger.
    - `_card_dialog` is shared with the event result card.
  - **Alforja:**
    - Empty cells take no mouse: Godot built the custom tooltip even with empty text, which showed an empty card.
    - Every icon shows its count in the bottom-right corner.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures (new "Drops" checks in `test_enemies`, battle card in `test_ui`).
  - Screenshots.
  - Bot, 4 seeds: Aprendiz 96%, Veterano 73%, deaths 0.04, money in 4267 / out 4107.
- **Not verified / risks:** Aprendiz may now sit a bit above its 85–90% band (more consumables); lower the vermin/ordinary drop chances if so.
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (8) — Event results in a card dialog
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** UX fix on P2-01/P2-02 events (no new task).
- **Changed:** `expedition_screen.gd`:
  - Curio and trap results (outcome lines, trap disarm or careful pass) show in a dialog styled like the hub's card dialogs: event name as title, the outcome text, then each effect, green ▲ good / red ▼ bad / neutral. `_result_tone` reads stress and Luz the right way round.
  - Exploring waits until "Continuar"; an ambush starts its fight after it.
  - The log still records everything.
  - `results_modal` is off in headless `-s` runs (tests and bots press event buttons themselves); `test_ui` turns it on and checks it ("Event result card").
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
  - Screenshot at 1080p.
- **Not verified / risks:** camp events and hunger stops still report in the log only (they have their own panels).
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (7) — Item cards say what every item does; sharper item icons
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** fix on the P4-12/P4-14 item card (no new task).
- **Changed:**
  - `GameState.item_tooltip_parts` now describes every consumable effect: "Cura N PV", "Quita N de estrés", "Daño A–B de <elemento> a un enemigo", stun/status chance on enemies, buffs with their numbers, "Luz +N", the guaro's risk, "Sirve en: <curio>", what the Lentes show, and "Se usa en un aliado / toda la cuadrilla / un enemigo". Before, heal, stress, damage, light and risk were never shown.
  - `validate_data.py` rejects effect keys the card doesn't describe (`ITEM_EFFECT_KEYS`) and usable items with nothing to describe.
  - `test_hub` checks that no card is silent.
  - Item card icon 52 → 84 (the icons are 128 px: about 1:1 at 1080p), with a mipmap filter.
  - `project.godot` `[importer_defaults]` texture mipmaps on (new imports only; `.import` files aren't in git).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - `test_hub`, `test_equipment`, `test_combat_items`, `test_ui`, `test_expedition_systems`, `test_town_events`: 0 failures.
  - Screenshot of 9 cards at 1920×1080.
- **Not verified / risks:** existing imports on the owner's machine keep no mipmaps until reimported. The 1:1 size is what makes the card sharp.
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (6) — P4-21 — 1080p pass: whole-game scaling, bigger fighters, glow targeting
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-21 `review` (owner to play at 1080p).
- **Changed:**
  - `project.godot`: stretch mode `canvas_items`, aspect `expand`. The game is still designed at 1280×720 and scales ×1.5 at 1080p with crisp text; wider windows get extra room.
  - `battle_unit.gd`:
    - heroes in a 160×262 box (was 140×210; the hero row has separation −12 so they overlap a little);
    - enemies keep their portraits as 146×146 framed squares, bottom-aligned with the heroes (owner: don't cut them out);
    - the coloured line under a unit is gone. Instead heroes get an outline shader along their silhouette (the material is set only while glowing) and enemies a glowing frame. Gold = acting, red = enemy target / pickable enemy, green = pickable ally.
  - `combat_controller._refresh_markers` now clears `set_active` on enemies that stopped acting (the old line hid this).
  - Expedition screen: stage taller (bottom panel 250 → 212), portrait 124×180, map column 470 → 390, log 13 pt, skill icons 46 → 52 (9 fit at full size).
  - Tried and dropped: cutting enemies out of their portraits (owner asked to keep the portraits).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
  - Screenshots at 1920×1080 of the battle (turn, targeting) and the hub.
- **Not verified / risks:**
  - Other screens (victory, camp, events) were not looked at in 1080p, but they scale the same way.
  - A shader detail: in Godot 4 a canvas shader's `COLOR` already includes the texture. Multiplying the texture in again made sprites faint.
- **Decisions needed:** none.
- **Also (same day):** town roster rows are more compact so the 4 party heroes fit without scrolling.
  - Each row: portrait | name and numbers over a small line (EBAIS, Despedir, Cuadrilla) | ↑↓ stacked on the right.
  - Title "Héroes N/8 · cuadrilla N/4"; the position-order hint is in its tooltip.
  - Tests that dig into rows now use `row.get_child(0).get_child(1).get_child(0)` for the name button.
- **Next step:** owner playtest at 1080p.

---

## 2026-11-19 (5) — P4-20 — Dev menu; bigger alforja
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-20 `done`.
- **Changed:**
  - Dev menu, debug builds only: a DEV button in the town banner, or F12.
    - "Plata infinita": `GameState.dev_infinite_money`; the `colones` setter holds `DEV_MONEY` = 999999; not saved.
    - "Pasar a la semana N ya": `dev_skip_week()` = `end_of_expedition_week(false)` + `draw_town_event()`, the same week change as coming back. With no expedition, everyone rests at home and nobody gets expedition quirks.
    - "+1 Resolución" per hero (`dev_add_resolve`, through `ResolveSystemScript.grant_xp` + `recompute_stats`).
  - Town alforja: 6 columns of 56×58 cells (was 8 × 44×48).
  - The `AGENTS.md` repo facts don't mention the dev menu; the plan does (P4-20).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures (`test_hub` has 6 new dev checks).
  - Screenshots.
- **Not verified / risks:** the dev menu is visible whenever the game runs from the editor or a debug export. Release exports hide it.
- **Decisions needed:** none.
- **Next step:** owner playtest.

---

## 2026-11-19 (4) — P4-18 fix — sell mode no longer pushes the roster off-screen; bigger shop tiles; faster tooltips
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-18 `review`.
- **Changed:**
  - The owner's sell mode at the Pulpería/Taller widened the right panel off-screen: the alforja title was one long line. It now wraps (`PackTitle` autowrap), with shorter text.
  - Shop tiles 60×72 → 84×100, price 13 pt (`scripts/ui/shop_slot.gd`).
  - Tooltips appear after 0.15 s instead of Godot's 0.5 s (`project.godot` `gui/timers/tooltip_delay_sec`; game-wide).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - `test_hub`, `test_ui`, `test_equipment`, `test_town_events`: 0 failures.
  - Screenshots of both shops in sell mode: right panel inside the window.
- **Not verified / risks:** a 0.15 s delay may make tooltips pop while the mouse just passes over the town and the battle bar.
- **Decisions needed:** none.
- **Also (same day):** scroll bars were invisible game-wide: the theme's styleboxes had no content margin, so the bar had no width. `ui_theme.gd` now draws them 10 px wide (`SCROLL_WIDTH`); the shops (and every other list) show a bar when they overflow.
- **Also (same day):** in the Taller the equipment section (hero strip, help, 4 slots) folds away so the shop has room (owner request).
  - It starts closed, as a "▸ Equipo de X" bar.
  - Clicking a hero on the right opens it for that hero; clicking the same hero again closes it; the bar or its ✕ toggles it.
  - `_equip_open`, `_refresh_equip_fold` in `hacienda_hub.gd`; 5 checks in `test_ui`.
- **Also:** Terminal candidates are card rows with everything in the row (owner: "the info in the row, not in a tooltip"): portrait, name, class, resolve, PV / speed / protection / ideal positions, skill icons (hover: the skill card) with their names, quirk chips, and a "Contratar" button on the right (`_recruit_row`).
- **Next step:** owner playtest.

---

## 2026-11-19 (3) — P5-09 — Long campaigns: Veterano and Campeón sized for the party that arrives
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-09 `done`.
- **Changed:**
  - `data/progression.json`: Veterano 1.5/1.4/1.7 → 1.15/1.1/1.3; Campeón 2.0/1.7/2.0 → 1.6/1.4/1.65 (enemy PV / damage / stress).
  - Doc 01 §6.1 table + why; doc 09 §8; `docs/playtests/2026-11-19-p5-09.md`.
  - A bot change (bench heroes at 100 stress) was tried and reverted; see the playtest notes.
- **Verified:**
  - 24-week bot runs, 6 seeds, 18 campaigns: 69% cleared overall, Veterano 70%, Campeón 63%, 0.14 deaths per expedition, money in 4544 / out 4448 a week.
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
- **Not verified / risks:**
  - Aprendiz reads 69% across long campaigns because it includes rebuilt parties after a failed promotion (91% for fresh campaigns).
  - Parties started at a tier (P5-08 method) will now find Veterano/Campeón easier than the bands.
  - One campaign banked 56k ₡ by week 24 while farming Campeón: watch Campeón pay (×2.5).
- **Decisions needed:** none.
- **Next step:** owner playtest of all three tiers (this branch). Then pick from P3-05 (Taller upgrades + Feria Nocturna), P4-02 (tooltips) or P4-04 (audio).

---

## 2026-11-19 (2) — P5-08 — All three difficulty tiers in the owner's bands
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-08 `done`. New `todo` P5-09: 24-week runs.
- **Changed:**
  - `data/progression.json` enemy PV / damage / stress: Aprendiz 0.8 / 0.8 / 0.95, Veterano 1.5 / 1.4 / 1.7, Campeón 2.0 / 1.7 / 2.0.
  - Doc 01 §6.1 table, doc 09 §8, `docs/playtests/2026-11-19-p5-08.md`.
  - Tests `test_progression` and `test_town_events` compare tiers instead of the old fixed values.
- **Correction to P5-07:** it aimed Aprendiz at 55–70%, copying the task text. The owner's bands are per tier (85–90 / 70–80 / 55–70; doc 09 §6, plan "Clear rate for the careful bot").
- **Verified:**
  - Bot runs: Aprendiz 91% (6 seeds, fresh campaigns), Veterano 80% and Campeón 63% (4 seeds each, tier-start runs as in P5-02f); deaths 0.05–0.18 per expedition.
  - Fresh campaigns: money in 3765 / out 3971 a week, never under 500 ₡.
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
- **Not verified / risks:** parties that reach Veterano inside an 8-week campaign cleared 7 of 22 there (fewer ranks and less gear than the tier-start parties); see P5-09.
- **Decisions needed:** should the careful bot (and the hint to players) wait for more ranks or gear before moving up to Veterano?
- **Next step:** owner playtest. Then P5-09: run `tools/playtest_campaign.gd -- --campaigns 3 --weeks 24 --seed 1..6 --telemetry <path>` and look at time spent per tier and clear rate after promotion.

---

## 2026-11-19 — P5-07 — Rebalance after the merge: 26% → 58% cleared
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-07 `done`. New `todo` P5-08: Veterano/Campeón.
- **Changed:**
  - `data/progression.json` Aprendiz: `enemy_hp` 1.1 → 1.0, `enemy_dmg` 1.2 → 1.0, `enemy_stress` 1.5 → 1.15.
  - `data/balance.json`: `hub.heal_cost_per_hp` 15 → 12, `hub.idle_stress_relief` 15 → 20.
  - `docs/playtests/2026-11-19-p5-07.md` (method, table, raw seed-1 output); doc 09 §8.
- **Verified:**
  - Bot campaigns, 6 seeds × 3 campaigns × 8 weeks = 144 expeditions per setting. Baseline 26% → final 58% cleared; deaths 0.33 → 0.19 per expedition; money in 2946 / out 3118 a week; weeks under 500 ₡ 31 → 7.
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
- **Not verified / risks:**
  - Two-seed runs swing by ±15 points (broke campaigns snowball), so judge balance changes on 6 seeds.
  - Failures are all bot retreats: about half are long Mayordomo fights (two escorts + two summons, 10–17 rounds), half a death in an early fight.
  - Veterano/Campeón are untouched (P5-08).
- **Decisions needed:** none. The rest-at-home question from entry 11 is settled by this pass: it stays, at 20.
- **Also:** `tools/playtest_campaign.gd` now reports the roaming mini-boss as its own fight kind (`roaming`, `R` in the fight list): killed, escaped, party retreated, party fell.
  - Veterano run (4 seeds, `--start-level 3 --start-ranks 2 --start-gear 2`): the Cadejo was met 8 times in 35 Veterano expeditions — killed 4, escaped 2 (it flees when round 5 starts), the party retreated 2.
  - The same run shows Veterano too hard (0–22% cleared): P5-08.
- **Next step:** owner playtest of Aprendiz on the new numbers. Then P5-08: run `tools/playtest_campaign.gd -- --campaigns 3 --weeks 24 --seed 1..6 --telemetry <path>`, pool with a script like the one in the P5-07 notes, and tune the Veterano/Campeón rows of `data/progression.json`.

---

## 2026-11-17 (17) — P4-19 — The town painted as one picture
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-19 `review`.
- **Changed:**
  - Owner: the buildings looked like "a collage of splattered images, not a town".
  - `tools/town_paint.py` (new):
    - lays out `data/town.json` (backdrop, dirt ground and road, contact shadows, `filler` houses, buildings);
    - repaints it with SD img2img + ControlNet canny (`lllyasviel/sd-controlnet-canny`, strength 0.7, control 1.0, seed 5300);
    - cuts each building out of the painting with its cut-out's alpha (`assets/town/painted/<id>.png` + `layout.json` rects).
    - `--preview-dir/--strengths` for candidates; `--from` keeps one.
  - Hub: draws `town_painted.png` as `Painting` in the town at design scale and places the crops at their exact rects. Without a painting it falls back to the P4-17 cut-outs.
  - `assets/town/filler/`: 4 unused takes, cut out.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
  - Town and hover screenshots.
- **Not verified / risks:**
  - Plain img2img at 0.6 made a lovely village but moved and dropped buildings; ControlNet fixed that.
  - Each building's hover outline follows its old cut-out shape, which may differ slightly from the repainted roofline.
  - Moving a building in `data/town.json` now needs a repaint (~10 min on CPU).
- **Decisions needed:** none.
- **Next step:** owner review of P4-17/18/19. Otherwise P5-07.

---

## 2026-11-17 (16) — P4-18 — Only the Taller buys equipment back
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-18 `review`.
- **Changed:** owner answered entry 15's question ("yes"): each shop buys back only what it sells.
  - `sell_item(id, shop = "")`: "" sells at the item's own shop; the Pulpería refuses equipment. The bot's default calls keep working.
  - The hub sells at the open shop's window, else at the item's own shop.
  - Pulpería texts, `AGENTS.md` selling rule, doc 02, `test_hub` updated.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
- **Not verified / risks:** not played by hand.
- **Decisions needed:** none.
- **Next step:** owner review of P4-17/P4-18. Otherwise P5-07.

---

## 2026-11-17 (15) — P4-18 — Equipment at the Taller, consumables at the Pulpería
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-18 `review`.
- **Changed:**
  - `GameState.shop_of(id)`: `taller` for equipment, `pulperia` for the rest.
  - `buy_block_reason` checks `<shop>_compra`.
  - `sell_item(id, shop = "pulperia")`: the Pulpería still buys anything; the Taller only equipment; closure `<shop>_venta`.
  - Hub: the Taller page has the equipment shop (filters Todo / Armas / Armaduras / Accesorios, Vender, drop to sell) under the equipment slots. The Pulpería shows consumables only. One sell mode shared by both `Vender` buttons; selling from the alforja goes to whichever of the two windows is open.
  - Town events:
    - "La pulpera anda de buenas" (first accessory −80%) is now "El herrero anda de buenas"; the id `guino_de_la_pulpera` is kept for saves.
    - "Corte de luz" also closes `taller_venta`.
    - Price lines say Taller for equipment.
  - Validator accepts `taller_compra` / `taller_venta`.
  - `AGENTS.md` shop rule; doc 02 town table.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
  - Screenshots of both shops.
- **Not verified / risks:** the playtest bot buys gear through `GameState.buy_item` (unchanged), so it still works.
- **Decisions needed:** the Pulpería still buys equipment back (the old rule "buys any item"). Should only the Taller buy equipment?
- **Next step:** owner review of P4-17/P4-18. Otherwise P5-07.

---

## 2026-11-17 (14) — P4-17 fix — town art loads before Godot has imported it
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` (→ `main`)
- **Status after session:** P4-17 `review`.
- **Changed:** `hacienda_hub.gd` `_load_texture`. The owner opened `main` and saw no buildings: `*.import` is in `.gitignore`, so new PNGs are invisible to `ResourceLoader` until the editor imports them. The hub now falls back to `Image.load_from_file` (and warns if a file is missing).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - `test_ui`, `test_hub`, `test_quirks`, `test_hub_activities`, `test_town_events`: 0 failures.
  - Town screenshot with every `.import` removed: all buildings and the backdrop show.
- **Not verified / risks:** an exported build needs the PNGs imported (the editor does this on export).
- **Decisions needed:** see entry 13.
- **Next step:** owner review of P4-17. Otherwise P5-07.

---

## 2026-11-17 (13) — P4-17 — Town view: clickable buildings, Darkest Dungeon style
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-17 `review` (owner to look at the screenshots / play the hub).
- **Changed:**
  - `hacienda_hub.tscn`: rebuilt. Painted town (`Town`), top-left banner (week, town event), roster and alforja on the right, bottom bar (colones, region, difficulty, Pura Vida, start, quit), and a building window (`Building`) with one page per building.
  - `hacienda_hub.gd`: new node paths; `_build_town` / `_layout_town` / `_refresh_town`, `open_building` / `close_building` (Esc closes), `_refresh_who` (hero strip on the per-hero pages).
    - Iglesia and Cantina are separate pages (`_relief_boxes`).
    - The Clínica page lists every hero (`_refresh_clinic_page`).
    - Roster rows are two lines.
  - `town_building.gd` (new): picture with alpha hit-test, hover outline shader, name plate, grey when closed.
  - `data/town.json` (new): positions, texts, `closed_by` / `note_by`; checked by `validate_data.py`.
  - Art: `assets/town/` (7 buildings + `town_bg`), new manifest entries.
  - `tools/sd_cutout.py` (new): UperNet scene parsing, built into transformers. BiRefNet was dropped because it needs `trust_remote_code`.
  - Tests updated (`test_ui` "Town view", `test_hub_activities`, `test_quirks`); `tools/screens/town_screenshot.gd` (new); `clinic_screenshot.gd` adapted.
  - `docs/02` §1 town view; `AGENTS.md` UI note.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures (`test_ui` 3 runs in a row).
  - Screenshots: town, hover, and the 7 windows.
- **Not verified / risks:**
  - Not played by hand in a window.
  - The art is SD output: the terminal bus lost its lamppost in the cutout, and the Taller keeps a dark edge on its right.
  - Feria Nocturna, Guardabosques and Mejoras have no building (not built yet).
  - Other `tools/screens/*` hub tools (relief, skills, tooltip) still run but were made for the old two-column layout.
- **Decisions needed:**
  - The EBAIS stays a button on each roster row rather than a building. OK?
  - The Taller is where heroes are equipped (no upgrades exist yet). OK?
- **Next step:** owner review of P4-17. Otherwise P5-07 (see entry 11).

---

## 2026-11-17 (12) — P4-16 — Skill tooltips stay up during a fight
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P4-16 done. P4-17 (town view) claimed, `in-progress`.
- **Changed:**
  - `expedition_screen.gd`: the combat action bar is no longer freed and rebuilt each turn. `_bar_button` refills the same SkillButtons in place, and `_lock_skills` disables them after a hero acts instead of clearing them. A hovered button stays alive, so its tooltip doesn't close when another unit acts.
  - `skill_button.gd`: `setup` can be called again (it replaces the icon and pips); `action` is the click callable and is ignored while the button is disabled.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests: 0 failures.
  - `test_ui` has a new "Combat bar" section (same nodes after acting, locked, reused next turn); it passed 15 runs in a row.
- **Not verified / risks:** not hovered by hand in a windowed game. A tooltip that is open when the next hero's turn starts shows the old skill until the mouse moves.
- **Decisions needed:** none.
- **Next step:** P4-17 (town view), see the plan.

---

## 2026-11-17 (11) — Merge measured; main updated
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` (= `main`)
- **Status after session:**
  - `main` holds both lines of work (fast-forward to `132acb2`, then this entry).
  - New `todo` P5-07: rebalance after the merge.
- **Verified:**
  - Smoke test and all 19 tests: 0 failures.
  - Bot measurement on the merged game (48 expeditions, seeds 1 and 2), success / retreats / deaths:
    - first run: 19%, 39 retreats, 0.38 deaths;
    - after the bot books heroes at 60+ stress into the Iglesia/Cantina before picking the party (free recruits fill the gaps): **29%**, 34 retreats, 0.29 deaths.
  - Party stress at departure is 35–57.
  - Money: about 2.0k in and 2.4k out a week; some campaigns end at 0–330 ₡.
- **Not done:**
  - **Deleting the merged remote branches:** this session's GitHub access returns 403 on branch deletion. Every `betomm/*` branch has 0 commits outside `main`. The owner can delete them with `git push origin --delete betomm/amazing-clarke-lv3whd betomm/happy-faraday-5yrmcr betomm/sleepy-ramanujan-78dwh9 betomm/tender-brown-x04ghq betomm/vigilant-babbage-jovigc`, and later `claude/p3-03-followup-48gkar`.
  - **Rebalancing:** see P5-07.
- **Decisions needed:** "rest at home" (15/week) stays pending.
- **Next step:** P5-07. Start from `data/progression.json` (Aprendiz `enemy_stress` 1.5) and the support skills' `stress_relief` in `data/skills.json`. Measure with `tools/playtest_campaign.gd -- --campaigns 3 --weeks 8 --seed 1/2 --telemetry <path>` and `tools/telemetry_report.py`.

---

## 2026-11-17 (10) — Merge — happy-faraday (P5-02a–f, P5-04, P5-05) + this branch into main
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar` → `main`
- **Status after session:** both lines of work are on `main`. P2-11 is `cut` (done as P5-04). My P5-02 pass is superseded (plan note; doc 09 §7).
- **What happened:**
  - The owner asked to merge pending work to `main`.
  - `betomm/happy-faraday-5yrmcr` (22 commits, 14–15 Nov) and this branch (32 commits, 16–17 Nov) had grown from the same `main`. They conflicted in 15 files.
  - The owner chose "merge both, reconciled".
- **Reconciliation:**
  - **Kept from happy-faraday:**
    - the P5-02a–f numbers: difficulty table with `enemy_stress`, lower relief on support skills, dragging-fight stress (`combat.drag_*`);
    - P5-04 retreat from a fight (`combat.retreat_*`, `tests/test_retreat.gd`);
    - free recruits (owner 2026-11-15), the Darkest Dungeon XP curve, two provision kits;
    - its campaign bot and `sim_policy.gd`.
  - **Kept from this branch:**
    - Iglesia/Cantina, quirks and the Clínica (week-long stay), enemy gimmicks and bosses, 36 room events, choice-event conditions;
    - telemetry, the UI theme and cards, lone-survivor rule, `hub.idle_stress_relief`.
  - **Dropped:**
    - my `combat.enemy_stress_pct` and `combat.long_fight_*` (their per-difficulty stress and drag rule do the same);
    - my difficulty numbers;
    - the EBAIS back at 15 ₡/PV.
  - **Adapted:**
    - the campaign bot books the Iglesia/Cantina instead of misas (the group misa has been gone since 2026-11-16) and skips busy heroes; `--telemetry` added back;
    - the provisions card shows both kits;
    - recruit card buttons show "gratis";
    - enemies get `stress_mult` in `make_enemy`.
  - **Save version 12:** v10 now also covers their XP-curve floor. All migrations are "fill missing fields", so any older save loads.
  - **Tests:** `test_retreat` now measures retreat stress from the hero's turn (bigger squads let enemies act first). `test_ui` updated for the new provisions dialog.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 19 tests (AGENTS list + `test_retreat`): 0 failures, no `SCRIPT ERROR`.
  - Post-merge bot measurement: see the next entry or the commit.
- **Not verified / risks:**
  - No human play of the merged game.
  - happy-faraday's numbers were tuned with misas available; resting at home and the Iglesia/Cantina replace them, so their stress balance may have shifted. See the measurement.
- **Decisions needed:**
  - "Rest at home" (15 stress a week, free): keep?
  - The open items in happy-faraday's last handoff (P5-06 blocked; Veterano/Campeón bands) still stand.
- **Next step:** owner plays a campaign on `main`. Then P5-06 (see happy-faraday's 2026-11-15 (4) entry below) or P3-05 (Taller + Feria).

---

## 2026-11-17 (9) — P5-02 — First balance pass
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-02 `review` (first pass; deaths still above target). New `todo` P2-11 (retreat from a fight).
- **Changed:** full write-up with the 8 iterations in doc 09 §6.
  - **`balance.json`:**
    - new `combat.enemy_stress_pct` 35;
    - new `combat.long_fight_from` 14 / `long_fight_stress` 3 (code in `combat_controller.gd`);
    - `hub.heal_cost_per_hp` 15 → 20;
    - new `hub.idle_stress_relief` 15: `end_of_expedition_week` takes 15 stress off anyone home all week without a booking.
  - **`progression.json`:** Veterano enemy HP ×1.15 and damage ×1.06 (were 1.22/1.12); Campeón ×1.35 / ×1.15 (were 1.46/1.24). Sótanos rewards end where they started.
  - **Bots:**
    - `playtest_campaign.gd` retreats a breaking party (2 Quebrantos or a hero at `RETREAT_STRESS` 150) and leaves frayed heroes home;
    - `sim_policy.gd` finishes the last or a weak enemy before support and calms at 70 (it used to calm forever while a boss sat at 10 PV).
  - **Validator:** new keys added.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 18 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR` (`test_progression` was updated for the new Veterano HP).
  - 8 measurement runs (24 or 48 expeditions each). The final numbers are iteration 6's, 48 expeditions:
    - success 71% (Aprendiz 91%, Veterano 31%);
    - deaths 0.52 per mission;
    - about 1 Quebranto/Virtud per mission;
    - about 3.5k ₡ in and 3.6k ₡ out per week.
  - Combat sim on the final data: boss cleared 97.3%, 0 stalls.
- **Not verified / risks:**
  - The bot is not a human: it ignores gear and town-event offers.
  - The system has strong feedback loops: 5–10% changes swing success by 15–30 points.
  - Iteration 6's exact numbers weren't re-run after the iteration 7 revert. The data now matches iteration 6.
- **Decisions needed:**
  - Approve "rest at home" (15 stress per week without paying). It's new: Darkest Dungeon has no such thing. It was added to stop broke campaigns spiralling.
  - Accept fights that drag (round 14+) costing stress to everyone?
  - The Aprendiz → Veterano jump (91% → 31%): soften a seasoned hero's refusal of easy runs, or keep it?
- **Next step:** P2-11 (retreat from a fight). Add a "Retirarse" action in `scripts/combat/combat_controller.gd` and the expedition action bar, then re-measure deaths with `tools/playtest_campaign.gd -- --campaigns 3 --weeks 8 --seed 1/2 --telemetry <path>`.

---

## 2026-11-17 (8) — P3-19 + P4-15 — Clínica keeps the hero home; menus in the item-card style
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P3-19 `done`; P4-15 `review` (owner to look at the screens).
- **Changed:**
  - **P3-19** (owner: "yes, like the Iglesia and Cantina"):
    - A Clínica treatment keeps the hero home for the rest of the week (`GameState.in_clinic`, `hero_busy`, `busy_place`; `clinic["stay"]`): out of the cuadrilla, can't rejoin or book the Iglesia/Cantina.
    - A hero booked at the Iglesia/Cantina can't be treated, nor can the last free hero.
    - The hub and the bot use `hero_busy`; tests in `test_quirks`.
  - **P4-15 menus** (owner: "make all menus better, including the Clínica, similar to the item tooltips"):
    - `scripts/ui/ui_theme.gd`: one theme in the card palette for buttons (warm wood, gold hover and press), dialogs (opaque card, gold title bar, shadow), dropdown lists, check boxes and scroll bars. `TooltipStyler` puts it on the root window, so every screen gets it.
    - `tooltip_card.gd` gains `chip`, `picture`, `section` and `is_bad_line`. Bullets are red when a line is bad, including "+X% estrés recibido" and "no va a…".
    - `scripts/ui/hero_card.gd` (portrait, resolve and Quebranto/Virtud chips, stats, skills, quirk chips) and `scripts/ui/card_button.gd` (a button with a card on hover).
    - **Hub:**
      - the Clínica is a card: hero header, quirks grouped by kind with coloured edges, tags, effects and priced buttons, the reason under a disabled button, scrolling when long;
      - the town-event card: kind chip, text, "Esta semana" bullets, revive buttons with hero cards;
      - the provisions card: item pictures, prices, total;
      - the dismiss card: hero header, red warning;
      - hover cards on the 6 Iglesia/Cantina activities, the Terminal's candidates and the roster heroes.
    - **Victory screen:** section bars in the card palette.
  - **Tests and tools:** `tests/test_ui.gd` (8 checks: theme, every hover card, every dialog, all 56 town-event cards). `tools/screens/clinic_screenshot.gd` also saves the hover cards and the dismiss card.
  - **Docs:** AGENTS (UI style note, test list), doc 02 §6.
- **Verified:** `validate_data.py` 0 errors; smoke test and all 18 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`. Screenshots at 1280×720 checked: hub, Clínica, town event, provisions, dismiss, hover cards, trap, camp, victory.
- **Not verified / risks:**
  - No human look yet. Godot only shows tooltips after a hover delay, which the screenshots fake with a mouse event.
  - Expedition-screen panels (trap, curio, camp, hunger) keep their scene cards; they only got the new buttons.
- **Decisions needed:** none.
- **Next step:** owner looks at the hub, then P5-02 (balance to 55–70%). Run `tools/playtest_campaign.gd -- --campaigns 3 --weeks 8 --telemetry <path>` and `tools/telemetry_report.py <path>` for the baseline.

---

## 2026-11-17 (7) — P3-06 — Quirks, diseases and the Clínica de Espantos
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P3-06 `review`.
- **Changed:** details in doc 02 §6 "Built".
  - **`data/quirks.json`** (new): 8 positive, 8 negative, 3 diseases. Each changes combat stats.
    - *Descreído* refuses the Iglesia; *No le entra el guaro* refuses the Cantina (owner 2026-11-16).
  - **`data/balance.json` `quirks`:** gain chances 25/25/8%, caps 5/5, recruit chances 50/50%, Clínica prices by resolve tier (doc 04 §3.5).
  - **`scripts/domain/quirks.gd`** (new): catalog, `mod`, `refusal`, `gain` (replaces an unlocked one at the cap), `roll_after_expedition`, `roll_recruit`, prices and weekly limits.
  - **`StatusEffects.stat`** adds quirk mods.
  - **`GameState`:** quirks rolled at week end for everyone who went (week report lines); recruits roll quirks; refusals in `activity_block_reason`; `clinic_options` / `clinic_treat`; save v12.
  - **Hub:** a "Clínica de Espantos — rasgos de X (n)" button under the Iglesia/Cantina panel opens a card listing each quirk with Quitar / Fijar / Curar and its price. Disabled buttons give the reason in their tooltip. The roster tooltip lists quirks.
  - **Town events:** `clinica` is a service (`closed`, `service_pct`).
  - **Validator:** checks quirks (kinds, stats, refuses; a positive must help and a negative must hurt), the balance keys and the price tables.
  - **Tests:** `tests/test_quirks.gd` (23 checks). `tests/test_hub_activities.gd` now expects the Clínica button in the panel.
  - **Screenshot tool:** `tools/screens/clinic_screenshot.gd`.
  - **Docs:** doc 02 §6, doc 13 (save v12), AGENTS test list.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 17 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
  - Screenshot at 1280×720: the card is readable (colors by kind; a locked quirk's Quitar is disabled).
  - Bot run, 2 × 8 weeks with telemetry: 15 of 16 expeditions won; fights won: regular 100%, elite 100%, boss 94%; no `SCRIPT ERROR`.
- **Not verified / risks:**
  - No human play-test.
  - The bot never uses the Clínica.
  - Quirk names and descriptions were checked against doc 08 by the agent only. *Delicadito* and *Desjaretado* are teasing but about behaviour.
  - Treatment is immediate (DD makes the hero busy for the week) and has no slots yet.
- **Decisions needed:**
  - Should Clínica treatments take the hero out for the week, like the Iglesia/Cantina (DD style)?
  - Are the gain chances (25% / 25% / 8% per expedition) right?
- **Next step:** owner play-test of the hub (Clínica, Iglesia/Cantina) and a Veterano run. Then P5-02 (balance to 55–70% success): run `tools/playtest_campaign.gd -- --campaigns 3 --weeks 8 --telemetry <path>` and `tools/telemetry_report.py <path>` for the baseline.

---

## 2026-11-17 (6) — P5-01 — Local telemetry log
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P5-01 `done`.
- **Changed:**
  - **New `Telemetry` autoload** (`scripts/autoload/telemetry.gd`, registered in `project.godot`). It appends JSON lines to `user://telemetry.jsonl`.
    - Every line has `kind`, `t` and `week`.
    - It is off during `-s` runs and rotates to `.1` past 2 MB.
  - **Events:**
    - `session`: the game starts.
    - `mission_end`: logged by the expedition screen via `GameState.log_mission_end`: result, region, difficulty, rooms, ledger, each hero.
    - `stress_spike`: StressSystem `spike_hook` (Quebranto or Virtud at 100, collapse).
    - `week`: `end_of_expedition_week`: colones, in, out, roster, fallen, busy.
  - **Money in and out:** a setter on `GameState.colones` counts every change into `week_colones_in/out`. Save v11 keeps them; loading or starting a campaign resets them.
  - **Bot:** `tools/playtest_campaign.gd -- --telemetry <path>`.
  - **Report:** `tools/telemetry_report.py [path]` prints success by difficulty, heroes lost, stress spikes and a weekly money table. It finds Godot's user folder by itself.
  - **Tests:** `tests/test_telemetry.gd` (11 checks).
  - **Docs:** AGENTS (autoloads, test list, telemetry note), doc 13 (layer table, save v11).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 16 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
  - Bot run, 2 × 6 weeks with `--telemetry`, then the report: 27 events.
    - Success 92% (Aprendiz 100%, Veterano 67%), 0.42 heroes lost per mission.
    - 3 stress spikes; the weekly money table filled in.
- **Not verified / risks:**
  - The real game writing the log on the owner's Windows machine was not run (no desktop here); the user-folder path in the report is Godot's documented default.
  - Two campaigns in one file make the week column repeat; the report doesn't separate campaigns.
- **Decisions needed:** none.
- **Next step:** P3-06 (Clínica de Espantos + quirks), as the owner asked. Spec: doc 02 §6 and doc 04 §3.5 (prices).

---

## 2026-11-17 (5) — P2-10 — Conditions for choice events
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P2-10 `done`.
- **Changed:**
  - **`data/curios.json`:** a curio may have `requires` {`after_fight`, `max_light`, `min_light`}, a `fallback` curio and `missing_text`.
    - *Mercado clandestino* needs the room right after a won fight (fallback: Carreta pintada).
    - *Visión del abuelo* needs Luz ≤ 50 (fallback: Retrato del abuelo).
  - **`GameState`:** `rooms_since_fight` (+1 per move, 0 on a won fight via `note_fight_won`), `curio_ready`, `room_curio()`. When the moment has passed, the room becomes the fallback for good, and its label changes.
  - **Expedition screen:** `_open_curio` uses `room_curio()` and narrates `missing_text`; a win calls `note_fight_won()`.
  - **Validator:** checks `requires`; the fallback must exist and have no `requires`; `missing_text` is required.
  - **Tests:** `tests/test_expedition_systems.gd` gets 5 checks. I also fixed a flaky P2-04 check: a curio ambush that rolls a Rata brings its pair, so up to 3 enemies.
  - Doc 07 §5.
- **Verified:** `validate_data.py` 0 errors; smoke test and all 15 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
- **Not verified / risks:** no human play-test. The map shows the event's name before entering, so a player can see *Mercado clandestino* on the map and then find the Carreta.
- **Decisions needed:** none.
- **Next step:** P5-01 (local telemetry log), then P3-06 (Clínica de Espantos + quirks), as the owner asked on 2026-11-17.

---

## 2026-11-17 (4) — P1-09 — Phase 1 signed off
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P1-09 `done`. **Current phase is now P2.** The owner signed off Phase 1 on 2026-11-17.
- **Changed:** `docs/12-phase-plan.md` only (current phase, P1-09).
- **Verified:** docs only; `validate_data.py` 0 errors.
- **Not verified / risks:** P1 tasks still open move along as they are: P1-01 (single test runner, `in-progress`), P1-15 (expedition sim, `todo`), P1-20 (smoke frame-cap flake, `todo`).
- **Decisions needed:** none.
- **Next step:** P2-10 (conditions for choice events), the only `todo` in P2. Open `data/curios.json` and `GameState.curio_options`. Every other P2 task is in `review`, waiting for the owner's play-test.

---

## 2026-11-17 (3) — P1-21 — The last one standing ignores use_ranks
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P1-21 `done`.
- **Changed:**
  - `FormationScript.can_use`: when the user is the only living unit on its side, `use_ranks` is not checked. `target_ranks` still is.
    - It covers heroes (skill bar, sim, bot) and enemies.
    - The validator already guarantees every class has an attack that reaches enemy position 1, so a lone hero can always act.
  - `tests/test_formation.gd`: 3 checks.
  - Doc 01 §2.1 rule.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 15 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
  - `sim_combat --runs 300 --chain 3`, seeds 1–3: boss cleared 98.3% / 99.0% / 99.7%; stalls 1 / 0 / 0.
  - The one stall left is not a stuck hero. A lone Abuela at Luz 0 heals herself and keeps hitting a half-dead Mayordomo, who keeps hitting back, until the sim's 40-round cutoff. That's attrition, for balance (P5-02).
- **Not verified / risks:** no human play-test.
- **Decisions needed:** none. The owner confirmed (2026-11-17) that a lone survivor may use any of their skills; recorded in AGENTS.md §4 (Formation) and doc 01 §2.1.
- **Next step:** owner play-tests a Veterano Sótanos run (P2-02, P2-04, P2-05 in review). Otherwise sign off Phase 1 (P1-09) and start P5-02 balance; doc 09 §5 and the 2026-11-17 handoffs list the open numbers.

---

## 2026-11-17 (2) — P2-05 — Mayordomo mechanics and the roaming Cadejo
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P2-05 `review`. New `todo` P1-21 (a lone hero stuck where none of their skills work).
- **Changed:**
  - **Mayordomo** (`data/enemies.json`):
    - `summon`: rings for a Sirviente ahogado on rounds 4 and 7, while fewer than 2 stand, at most 2 per fight;
    - `cycle`: *Pulso de oscuridad* every 4th round;
    - *Golpe al escudo* `vs_guard_pct 50`: targets and punishes a guarding hero.
  - **Cadejo Negro:**
    - `flee_after 4`;
    - `generator.roaming` in `sotanos.json`: 0/50/75% by difficulty, starts in a fight, empty, curio or trap room, moves every 3 party moves (never onto the party), bounty 600–900 ₡ × difficulty reward + one equipment;
    - out of the elite pool (Mandador en pena took its place).
  - **Code:**
    - `CombatController._boss_round_start` (summons and fleeing), the cycle in `_pick_enemy_skill`, anti-guard targeting and damage;
    - `GameState` roaming (`_place_roaming`, `roaming_tick` in `move_to_node`, `build_roaming_context`, `finish_roaming`, `roaming_clears_room`);
    - expedition screen: the encounter, the bounty, and a curio or trap room keeps its event after the fight;
    - `map_view.gd`: a red dot and a tooltip on the Cadejo's room.
  - **Validator:** `summon` (now needs `max_total`), `cycle`, `flee_after`, `vs_guard_pct`, `generator.roaming`.
  - **Tests:** `tests/test_enemies.gd`, +19 checks: summon timing and cap, beat, anti-guard, spawn chance, movement, fight, fleeing, bounty, and the real screen.
  - **`tools/sim_policy.gd`:** a shoved hero with nothing to hit now steps back toward its class's positions. Before, it buffed forever and the fight stalled.
  - **Docs:** doc 05 §3.1 and §3.2 "Built", doc 13.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 15 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
  - `sim_combat --runs 300 --chain 3`, seeds 1 and 2:
    - boss cleared 97.3–98.0%, 0–1 stalls, boss fights about 10 rounds;
    - first version, with uncapped summons and a pulse every 3 rounds: 77% and 48 stalls.
  - Bot run, 2 campaigns × 8 weeks: no `SCRIPT ERROR`.
    - 13 of 16 expeditions won.
    - Fights won: regular 98%, elite 94%, boss 85%.
    - Average rounds: regular 8.2, boss 18.2.
- **Not verified / risks:**
  - No human play-test. The map's red dot was not checked visually.
  - Campaign 1 lost weeks 6–8 in a row:
    - After a wipe, the bot kept going to Veterano with fresh level-0 recruits, because a surviving level-3 hero refuses easier runs.
    - The week-8 loss was a 48-round stall with a healer-heavy party (the doc 09 issue).
  - The game is clearly harder now, which is closer to P5-02's 55–70% target, but nobody has tuned it.
  - Infernal shards (doc 05 §3.2 drops) wait for materials (doc 02 §11).
- **Decisions needed:**
  - Is the Cadejo's 50% / 75% chance and its 4-round flee right?
  - The bot campaign's death spiral after a wipe: should a hero's refusal to take easy runs be softer (P5-02)?
- **Next step:** owner play-tests P2-02, P2-04 and P2-05 in a Veterano Sótanos run. Otherwise P1-21 (lone hero stuck; start in `scripts/combat/combat_controller.gd` `skill_usable`), or sign off Phase 1 (P1-09) and start P5-02 balance.

---

## 2026-11-17 — P2-04 — Sótanos enemy gimmicks and authored squads
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P2-04 `review` (the owner asked for it; the plan's current phase is still P1).
- **Changed:** every doc 05 §2.6 gimmick that was missing. The table is in doc 05 §2.6 "Built".
  - **Sombra:** strikes back while marked.
  - **Peón:** grudge against healers, +15% per heal (max 3), and it goes for the healer.
  - **Mandador:** new *Embargo*, which applies the new status *Embargado* (no healing).
  - **Ratas:** come in pairs.
  - **Murciélago:** −3 Luz per hit.
  - **Monaguillo:** new *Bendición torcida* (Chiva on the two in front, `target: allies`).
  - **Vigía:** *Pedrada* marks; alive at round 3, it calls one reinforcement.
  - **Duende:** stolen colones come back when it dies.
  - **Squads:** 4 authored squads in the Sótanos generator, used for 50% of regular fights.
  - **Code:**
    - `GameState.make_enemy` / `expand_packs` (the squad builder now uses them);
    - `CombatController.spawn_enemy` + `enemy_spawner` (screen: `_spawn_enemy_unit`; sim: `SimUnit`), ready for the Mayordomo's summons in P2-05.
  - **Validator:** checks the new enemy fields, `allies` skills and `squads`.
  - **Tests:** `tests/test_enemies.gd` (31 checks, including a reinforcement on the real stage row). `tests/test_formation.gd` now expects the rat pair.
  - **Docs:** doc 05 §2.6, doc 13, AGENTS test list.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and all 15 tests in the AGENTS list: 0 failures, no `SCRIPT ERROR`.
  - `sim_combat --runs 300 --chain 3`: boss cleared 99.7%, 0.07 heroes lost per clear (before: 100%, 0.03).
  - Bot run, 2 campaigns × 6 weeks: 12 of 12 expeditions won, no `SCRIPT ERROR`.
- **Not verified / risks:**
  - No human play-test, and the reinforcement unit was not checked visually (only its place in the row).
  - Fights got longer in the bot run:
    - regular fights average 6.0 rounds (was 4.9);
    - boss fights average 13.2 rounds (was 8.6), the longest 34. This is the Mayordomo without his P2-05 mechanics, plus the Embargo and grudge slowing healer-heavy parties.
  - Watch this in P5-02.
- **Decisions needed:** none new. The Phase 1 sign-off and the doc 09 §5 balance questions are still open.
- **Next step:** P2-05 (the Mayordomo's 3 mechanics + the Cadejo as a roaming mini-boss). Open `scripts/combat/combat_controller.gd` and summon `sirviente_ahogado` with `spawn_enemy()`.

---

## 2026-11-16 (3) — P2-02 — 36 Sótanos room events
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P2-02 `review` (the owner asked for it; the plan's current phase is still P1). New `todo` P2-10 (conditions for choice events).
- **Changed:**
  - `data/curios.json`: 15 new curios (blind table, 8 with a key item) and 7 choice events. Choice events: Caminante perdido, Mercado clandestino, Visión del abuelo, Mesa de dominó, Llanto en el pasillo (La Llorona), Duendes juguetones, Procesión de ánimas.
  - `data/traps.json`: 5 new Sótanos traps (bahareque, corriente negra, cepo, barriles, vapor de cava).
  - `data/regions/sotanos.json`: pools now hold 27 curios + 9 traps = 36. The region pool is the "tag"; there is no `data/events.json` (the plan's Files line predated P2-01).
  - `GameState`:
    - `curio_options` / `pick_curio_option` / `curio_can_leave` (the logic moved out of the screen, so it can be tested);
    - new outcome keys `light` (Luz ±, clamped) and `stress_random` (one hero).
  - `expedition_screen.gd` `_open_curio`: shows the options. Disabled choices carry a tooltip reason. Choice events have no "Dejarlo".
  - `tools/validate_data.py`:
    - choice schema: each curio has a blind table or choices, ≥2 choices, one of them free;
    - every outcome has text;
    - curio ids unique;
    - new keys allowed;
    - Sótanos pools must hold ≥30 events.
  - `tests/test_expedition_systems.gd` `_test_room_events`: all 99 Sótanos outcomes apply; light clamps; stress_random; item and colones costs; key item only when carried; the screen lists the choices without Dejarlo.
  - Docs: doc 07 §5 and §5.1 (the pool), doc 13 (curio flow).
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Smoke test and the whole AGENTS test list: 0 failures, no `SCRIPT ERROR`. The new `_test_room_events` has 13 checks.
  - Bot run, 2 campaigns × 6 weeks: no `SCRIPT ERROR` and no stuck room.
    - 11 of 12 expeditions won.
    - The one loss was a 74-round fight at Veterano with a healer-heavy party (2 Abuelas), the stall already noted in doc 09 §5, not a room event.
- **Not verified / risks:**
  - No owner read of the Spanish text. I checked it against doc 08: folklore figures (Llorona, duendes, ánimas) are treated as characters with rules, and the jokes are about situations. Robbing the peón costs stress.
  - Balance is a first guess. Blind outcomes are roughly 50/50 good and bad, as before.
  - The bot presses the first choice of a choice event.
- **Decisions needed:** Should doc 07 §5's conditions (mercado after a fight, visión in low light) be enforced (P2-10), or are the events fine anywhere?
- **Next step:** the owner reads the new rooms in `data/curios.json` / `data/traps.json` (or plays a Sótanos expedition) and marks P2-02 done. Otherwise sign off Phase 1 (P1-09) and take P2-04 (Sótanos enemies to ~12).

---

## 2026-11-16 (2) — P3-03 — Owner decisions: misa rápida removed, Quebranto cure kept
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P3-03 `review` (unchanged; the owner answered the 3 questions from the entry below).
- **Changed:**
  - The group "misa rápida" is gone:
    - `GameState.iglesia_cost/iglesia_relief/iglesia_misa_rapida` removed;
    - the hub's `BtnIglesia` became the `ReliefTitle` label;
    - `hub.iglesia_*` removed from `balance.json` and `BALANCE_KEYS`.
  - `data/town_events.json`: the event texts that said "la misa" now talk about the Iglesia Vieja. The effects are unchanged; `service_pct.iglesia` and `relief_pct` already apply to the activities. `town_events.gd` effect line reads "La Iglesia Vieja alivia …".
  - `tests/test_town_events.gd`: the misa checks now test activity cost and relief and the closed Iglesia.
  - `tools/playtest_campaign.gd`: heroes left at home with stress ≥ 30 or a Quebranto book the cheapest free activity; busy heroes are not picked for the party.
  - Docs: doc 02 §7 records the decisions (activities cure the Quebranto; no refusals by Quebranto; refusals come with quirks). P3-06 has the quirk note. Doc 04 points to `hub_activities.json`.
- **Verified:** see the commit; `validate_data.py` 0 errors; full test list + smoke 0 failures; a 1-campaign × 8-week bot run finished without `SCRIPT ERROR`.
- **Not verified / risks:** no human play-test. Older doc 09 §5 playtest notes still mention the misa (historic record, left as is).
- **Decisions needed:** none new.
- **Next step:** owner play-tests P3-03 in the hub. Otherwise the next `todo` in the current phase (P1-20 smoke frame-cap flake).

---

## 2026-11-16 — P3-03 — Iglesia Vieja + Cantina del Centro (stress activities)
- **Agent / branch:** Claude Code (cloud) / `claude/p3-03-followup-48gkar`
- **Status after session:** P3-03 `review`. New `todo` P3-18 (Iglesia/Cantina upgrade tracks).
- **Changed:**
  - `data/hub_activities.json` (new): 2 buildings × 3 activities (Meditación, Rezo, Penitencia; Guaro y Conversa, Juegos de Azar, Noche de Fiesta). Each has a cost, a relief range, slots, a side-effect chance and weighted side effects.
  - `scripts/domain/hub_activities.gd` (new): pure rules (catalog, slots, cost, relief and side-effect rolls).
  - `scripts/autoload/game_state.gd`:
    - `send_to_activity` / `cancel_activity` (full refund) / `activity_block_reason`;
    - `_resolve_hub_activities` runs inside `end_of_expedition_week`: relief, Quebranto cured, one side effect;
    - side-effect kinds: buff/debuff, lose/gain colones, lose a consumable, extra week, stress;
    - a busy hero can't join the party;
    - `town_buffs` become camp buffs at mission start;
    - save v10 (`busy`, `town_buffs` sanitized; busy heroes never loaded into the party).
  - `scripts/hacienda/hacienda_hub.gd`: a panel under the misa button for the selected hero (3 buttons per building with price and slots, or Cancel). The roster row shows "En Cantina del Centro (…)" and the Cuadrilla box is locked.
  - `scripts/domain/town_events.gd` + validator: `cantina` is a service (`closed`, `service_pct`). `relief_pct` scales Iglesia activities only.
  - `tools/validate_data.py` checks `hub_activities.json`: shape, ranges, kinds, placeholders, and that buff mods help and debuff mods hurt.
  - New: `tests/test_hub_activities.gd` (29 checks) and `tools/screens/relief_screenshot.gd`.
  - Docs: doc 02 §7 "Built", doc 13 (save v10), the plan, and the AGENTS.md test list.
- **Verified:**
  - Godot 4.7.2 Linux was downloaded into the scratchpad. `--import` ran clean.
  - `validate_data.py`: 0 errors, 1 known warning (Amarrado icon).
  - Smoke test and every test in the AGENTS list, plus the new test: 0 failures, no `SCRIPT ERROR`.
  - Screenshot at 1280×720: the panel fits under the misa button in both states (free, booked).
- **Not verified / risks:**
  - No human play-test.
  - Prices (900–1500 ₡) and relief (25–65) are first guesses. Doc 09 §5 says the economy isn't tight and stress rarely reaches 100, so these may matter little until P5-02 balance.
  - `tools/playtest_campaign.gd` still uses only the misa rápida, not the new activities.
- **Decisions needed:**
  - Keep the old group "misa rápida" (−10 to everyone, no busy week) now that real activities exist? It undercuts the duality. Kept for now, because town events mention "la misa".
  - Should activities cure the Quebranto (DD rule; implemented) or only lower stress?
  - DD-style activity restrictions by Quebranto (e.g. a hero who refuses the church) are not implemented. Do we want them?
- **Next step:** owner play-tests P3-03 in the hub (select a stressed hero → panel under "Iglesia Vieja: misa rápida"). Otherwise take the next `todo` in the current phase (P1: P1-20 smoke frame-cap flake), or teach `tools/playtest_campaign.gd` to book stressed idle heroes into `GameState.send_to_activity`.
## 2026-11-15 (4) — P5-05 — Bots that retreat; P5-06 blocked
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-05 `review`. P5-06 `blocked` (needs P3-03 and bigger samples). Nothing `in-progress` from this branch.
- **Changed (tools and docs only; no game data):**
  - `tools/sim_policy.gd`: `_should_retreat` (a death in this fight, two heroes Al Borde, or a dragging fight with someone at 150+ stress), `retreats` switch.
  - `tools/sim_combat.gd`: `--no-retreat`; retreats counted.
  - `tools/playtest_campaign.gd`: goes home after a Retirada or one death; up to three misas a week (`MISAS_MAX`); "Retreats" line and ↩ marks in the report.
  - Doc 09 §6 (table and findings), `docs/playtests/2026-11-15-retreat-{full,direct}.md`, phase plan.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Smoke expedition `0 failure(s)`; all 13 test scripts pass, no `SCRIPT ERROR` (run after the last tool change).
  - Playtest 3 × 24 weeks per route, data unchanged: heroes lost per expedition 0.18 full / 0.06 direct (were 0.76 / 0.25); direct route 94% / 96% / 55% cleared by tier; full route 28 of 72 cleared.
- **Not verified / risks:**
  - The saved reference was run before the bot paid for more than one misa a week; with three misas the totals differ (see doc 09 §6).
  - Run-to-run noise is large. On the direct route Veterano was 96%, 76% and 68% in three runs that differed only in the Iglesia's relief (10, 20, 30), where more relief should not hurt.
  - The combat sim's headline number changed meaning: the starting party now clears about 84% of Aprendiz chains and retreats from 16% (it was 96% fighting to the end). Use `--no-retreat` to compare with older tables in doc 10.
- **Decisions needed:**
  1. The full route can't be balanced until the hacienda can take off real stress. P3-03 (Iglesia Vieja + Cantina) is the task for that; should it come next, ahead of the P2 content tasks?
  2. A retreat costs 10 stress and nothing else (no Luz, no hunger move). Enough?
- **Next step:** P3-03 if the owner agrees (spec: doc 02 and doc 04 §3.2; first file `scripts/autoload/game_state.gd` `iglesia_misa_rapida`, which is still a stub). Then P5-06 with `tools/playtest_campaign.gd -- --campaigns 10 --weeks 24` per route and setting. Without a decision: P1-20 (smoke frame-cap flake) or P2-02.

---

## 2026-11-15 (3) — P5-04 — Retreat from a fight ("Retirada")
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-04 `review`. New `todo` tasks P5-05 (a bot that retreats) and P5-06 (retune Veterano and Campeón).
- **Owner decisions (2026-11-15), answering the last handoff:** make failing cheaper than dying, then bring the later tiers into their bands; keep the economy tight; the event veteran stays at 6,000 ₡; bosses keep dragging from round 12; top hero's stress was not asked and stays as it is.
- **Changed:**
  - `data/balance.json` `combat.retreat_chance` 0.75, `combat.retreat_stress` 10; `BALANCE_KEYS`.
  - `scripts/domain/combat_resolver.gd` `roll_retreat`; `scripts/combat/combat_controller.gd` `can_retreat`, `retreat`, signal `combat_fled`, `_close_fight` (split out of `_finish`).
  - `scripts/autoload/game_state.gd` `previous_node_id`, `retreat_to_previous_room`.
  - `scripts/expedition/expedition_screen.gd`: "Retirada" on the action row, `_on_combat_fled`, honest text for "Abandonar expedición", smaller icons when the row holds nine.
  - `scripts/ui/skill_icon.gd`: a retreat glyph.
  - `tests/test_retreat.gd` (new, 13 checks); `tools/screens/battle_screenshot.gd` also saves `battle_actions.png`.
  - Docs: 01 §5.3, 13, AGENTS.md §3 and §4.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Smoke expedition `0 failure(s)`; all 13 test scripts pass, no `SCRIPT ERROR`.
  - Screenshot under xvfb: the row of nine icons fits and the retreat icon draws. The first try overflowed the bottom panel; that is why the icons shrink.
- **Not verified / risks:**
  - The bots don't retreat yet, so no playtest numbers changed. That is P5-05.
  - What I found before building this: retreating on the map already kept all colones and items; the old text ("con las manos vacías") was wrong. So "retreat keeps loot" needed no rule change, only a way out of a fight.
  - A retreat costs no Luz and no hunger move. A player could walk in, look at the squad and retreat for 10 stress each; say if that should cost more.
- **Decisions needed:** none.
- **Next step:** P5-05: in `tools/sim_policy.gd` `act()`, call `cc.retreat()` when `cc.can_retreat()` and a hero died in this fight, or two are Al Borde, or the fight drags with someone at 150+ stress; in `tools/playtest_campaign.gd` listen to `screen._combat.combat_fled` and then press "Abandonar expedición" (`screen._on_flee_pressed()`), and abandon on the map after one death. Then rerun 3 × 24 weeks on both routes and compare with `docs/playtests/2026-11-15-final-*.md`.

---

## 2026-11-15 (2) — P5-02c, P5-02f — Stress and difficulty numbers; recruits are free
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-02c `review`, P5-02f `review`. All of P5-02a–f is now in `review`; nothing is `in-progress` from this branch.
- **Changed:**
  - `data/skills.json`: `stress_relief` on *No Me Tumban* 2, *Círculo de Tiza* 3, *Humo de Hierbas* 3, *Regaño Santo* 8, *Rezo de Nicoya* 2; *Sopa Milagrosa* heals 1–3.
  - `data/progression.json` difficulties, PV / damage / stress: Aprendiz 1.1 / 1.2 / 1.5, Veterano 1.75 / 1.6 / 2.0, Campeón 2.4 / 2.0 / 2.25.
  - Recruits are free (owner 2026-11-15): `hire_cost` removed from `data/heroes.json`; `GameState.hire_cost`; the hub button says "gratis"; `tests/test_hub.gd`; AGENTS.md §4, doc 02 §3, doc 13.
  - `tests/test_progression.gd`: the Veterano check follows the new multipliers.
  - Tools: `tools/sim_combat.gd --level --ranks --gear`; `tools/playtest_campaign.gd --start-level --start-ranks --start-gear --start-colones`, a core-team party pick (`REST_AT` 60) and two free spares (`SPARE_ROSTER` 6).
  - Docs: 01 §6.1 (difficulty table), 09 §6 (final table, targets, what the tuning showed), 10 (sim rerun); `docs/playtests/2026-11-15-final-{full,direct}.md`.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Smoke expedition `0 failure(s)`; all 12 test scripts pass, no `SCRIPT ERROR`, on the final data.
  - Sim, 10,000 chains each: Aprendiz 95.9% (fresh party), Veterano 98.7% and Campeón 92.3% (seasoned parties), 0 chains past 40 rounds.
  - Playtest 3 × 24 weeks per route: 128 of 144 cleared; Aprendiz 91%, Veterano 86%, Campeón 4 of 5; all 12 campaigns solvent in week 24. It ran on a copy of the project with the same data values (checked key by key) and the bot as committed.
- **Not verified / risks:**
  - The final numbers rest on one pair of runs; an earlier pair with the same Aprendiz numbers but paid recruits gave very different totals. Three campaigns per route can tell "fine" from "broken", not 85% from 90%.
  - Campeón: 5 expeditions in the final runs. Its multipliers come from tier-start runs with a prepared party (58 of 58 cleared at ×2.2 / ×1.9; 33 of 36 at ×2.6 / ×2.1).
  - The first six weeks of a campaign are never lost (36 of 36); the Aprendiz losses come from parties rebuilt after a wipe.
  - Nothing here was played by a person. The hub's "gratis" recruit buttons were checked in a screenshot (`tools/screens/expedition_events_screenshot.gd` under xvfb); the new difficulty tooltip (with "x… estrés") was not.
- **Decisions needed:**
  1. **Clear rate or hero deaths?** The bands (85–90 / 70–80 / 55–70) and doc 04 §4 (a death every 5–8 missions) can't both hold while a failed expedition is a wipe. Veterano on the full route is at 64% cleared and 1.5 heroes lost per expedition. Options: a retreat that keeps part of the loot, so failing is cheaper than dying; or accept higher clear rates on the later tiers. I stopped at the softer side.
  2. **The economy is tight now** (bank 4–8k, was planned at 8–15k after week 8). Raise rewards, or keep it tight?
  3. The level-6 veteran from a town event still costs 6,000 ₡. Free too?
  4. Top hero's stress on the full route is 83 (target 60–80). Leave it, or give back a little relief (for example *Regaño Santo* 10)?
  5. Still open from P5-02b: should bosses start dragging at round 8 instead of 12?
- **Next step:** owner playtest of P5-02a–f (a direct run and a full run on Aprendiz, then one on Veterano), then the decisions above. For an agent with no decision yet: P1-20 (smoke frame-cap flake, `tests/smoke_expedition.gd`) or the first `todo` in P2 (P2-02, 30–40 Sótanos event variants). If decision 1 goes to "retreat keeps loot", add it as a new task in P5 and rerun `tools/playtest_campaign.gd -- --campaigns 3 --weeks 24` on both routes against `docs/playtests/2026-11-15-final-*.md`.

---

## 2026-11-15 — P5-02d, P5-02e — Darkest Dungeon XP curve; two provision kits; reference run for the tuning
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-02d `review`, P5-02e `review`. P5-02c (stress) is `in-progress`: the lever is in, the numbers are not set. P5-02f `todo`.
- **Changed:**
  - P5-02d: `data/progression.json` thresholds `[0, 2, 10, 24, 48, 84, 132]` (Pura Vida `[0, 2, 8, 19, 38, 67, 106]`); `SAVE_VERSION` 10 and the XP floor on load in `game_state.gd`; validator check for the Pura Vida curve; tests; doc 01 §6.1, doc 13.
  - P5-02e: both region JSONs; `missing_provisions` / `buy_missing_provisions` take a kit; the hub prompt (`hacienda_hub.gd` `_confirm_provisions`); validator; `tests/test_expedition_systems.gd`; doc 01 §4.6, doc 04 §3.1, AGENTS.md §4; `tools/screens/expedition_events_screenshot.gd` call updated.
  - P5-02c so far: `enemy_stress` per difficulty in `progression.json` (all 1.0), read in `game_state.gd` (`stress_mult`) and `combat_controller.gd`; shown in the hub's difficulty tooltip; validator.
  - Tools: the bot steps back into position (`tools/sim_policy.gd` `_step_to_attack`) and plans its party per difficulty (`tools/playtest_campaign.gd` `_plan_party`).
  - Doc 09 §6: table for these two tasks. `docs/playtests/2026-11-15-xp-kits-{full,direct}.md`.
- **Why the order changed:** the first stress try (relief on four skills cut) did nothing on the direct route and far too much on the full one, because half the full route's hunger stops were short of food. So the kits and the curve went in before the stress numbers.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Smoke expedition `0 failure(s)`; all 12 test scripts pass, no `SCRIPT ERROR` (run on commit `3495406` plus the bot change; no game code changed after).
  - The provisions prompt rendered under xvfb (`tools/screens/expedition_events_screenshot.gd`): both kits and both buttons show.
  - Playtest 3 × 24 weeks per route: Veterano in week 7–9, Campeón in week 15–17; 3 of 152 full-route hunger stops short of food; 144 of 144 cleared.
- **Not verified / risks:**
  - The game is now far too easy for the bot (no expedition lost, stress back at 12–16). That is the starting point for P5-02c and P5-02f, not a regression.
  - Bosque's kits are a guess; the region is not playable in the slice.
  - A v9 save was only tested through `apply_save_data` in the test, not by loading a real save file from the owner's machine.
- **Decisions needed:** none new. (Still open from P5-02b: should bosses start dragging at round 8 instead of 12?)
- **Next step:** P5-02c and P5-02f together. Copies of the project with data edits live in the scratchpad (`tools/variant.py`; recreate it if the container is new: it copies the repo and edits `data/skills.json` / `data/progression.json`). Compare 3 × 24-week runs on both routes with `docs/playtests/2026-11-15-xp-kits-*.md`. Levers tried so far in the sim: enemy damage alone barely moves the clear rate, because in-combat healing absorbs it; enemy PV and smaller heals move it more. Targets: stress back at the hub 30–50 with a resolve check in about 1 of 3 expeditions; clear rate 85–90% Aprendiz, 70–80% Veterano, 55–70% Campeón.

---

## 2026-11-14 (2) — P5-02b — Dragging-fight stress; a second Colapso in a fight is a death roll
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-02b `review`. P5-02c (stress pass) is next.
- **Changed:**
  - `data/balance.json` `combat.drag_round` 8, `drag_round_boss` 12, `drag_stress` 4, `drag_stress_step` 2; `BALANCE_KEYS` in the validator.
  - `scripts/domain/stress_system.gd`: `drag_stress`, `apply_drag`; `_apply_colapso` marks `collapsed_this_fight`, and a second Colapso in the fight is a death roll.
  - `scripts/combat/combat_controller.gd`: `_apply_drag_stress()` in `_start_round()` (log lines and "+N estrés" over the heroes); the mark is cleared at the start and end of a fight.
  - `tests/test_balance.gd`: 10 new checks.
  - Tools: the smart bot plays to finish a dragging fight (`tools/sim_policy.gd`); `tools/sim_combat.gd` has `--party` and `--log-long N`; the campaign bot retreats after losing two heroes on the expedition.
  - Docs: 01 §3.1 and §3.4, 09 §6, 10, AGENTS.md §4 and §6; `docs/playtests/2026-11-14-drag-{full,direct}.md`.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Smoke expedition `0 failure(s)`; all 12 test scripts pass, no `SCRIPT ERROR`.
  - Sim, 10,000 chains each: 0 chains past 40 rounds for the starting party (99.2% cleared, was 99.8%), 3 Abuelas + Curandero (97.6%) and 3 Campesinos + Abuela (89.2%).
  - Playtest, 3 × 16 weeks per route: 96 of 96 cleared, longest fight 23 rounds (was 58). Forced stall-prone parties: longest 13 and 12.
- **Not verified / risks:**
  - The two saved playtest runs were made before the second-Colapso rule. It only matters in fights past about 30 rounds, and none got there, so I did not rerun them.
  - The second-Colapso rule also applies outside dragging fights: a hero who collapses, is healed up and reaches 200 again in the same fight now rolls for death. That was almost impossible to reach before.
  - How the warning and the stress numbers feel in a real fight needs the owner.
- **Decisions needed:**
  - The plan said one threshold; I added a later one for bosses (round 12), because boss fights average 7–10 rounds. Say if bosses should use round 8 too.
- **Next step:** P5-02c: lower `stress_relief` on *No Me Tumban*, *Círculo de Tiza*, *Humo de Hierbas* and *Regaño Santo* in `data/skills.json`, rerun `tools/playtest_campaign.gd -- --campaigns 3 --weeks 16` on both routes and compare with `docs/playtests/2026-11-14-drag-*.md`. Targets: top stress at the end 60–80, a resolve check in about 1 of 3 expeditions, party average back at the hub 30–50.

---

## 2026-11-14 — P5-02a — Balance pass planned; playtest bot spends like a player; 16-week baselines
- **Agent / branch:** Claude Code (cloud container) / `betomm/happy-faraday-5yrmcr`
- **Status after session:** P5-02a `review`. P5-02 is split into P5-02a–f (plan and owner decisions in the phase plan); P5-02b is next.
- **Changed:**
  - `docs/12-phase-plan.md`: P5-02 split into six tasks, with the owner's four decisions of 2026-11-14.
  - `tools/playtest_campaign.gd`:
    - `--set path=value` and `--party id,id,id,id`;
    - the bot takes at most one dedicated healer, and buys skill ranks, equipment and stress items;
    - the report adds stress on returning to the hub, a clear-rate table per difficulty, food, and colones by sink.
  - `docs/playtests/2026-11-14-baseline-{full,direct}.md`: 3 campaigns × 16 weeks per route.
  - Doc 09 §6: the baseline table and what it changes. AGENTS.md §6: the tool's new options.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2 Linux (downloaded into the scratchpad): all 12 test scripts print `0 failure(s)`, no `SCRIPT ERROR`.
  - Both baseline runs finished with no `SCRIPT ERROR` and no stuck expedition (675 s and 421 s, run in parallel).
- **Findings (doc 09 §6):**
  - With a spending bot the bank stays at 5–12k through week 16. The economy was not loose; the old bot just didn't buy anything.
  - Still too easy: 93 of 96 cleared, Aprendiz and Veterano never lost.
  - Stress is held under 50 by free relief skills; 5 of 96 expeditions had a resolve check.
  - The two longest fights (51 and 58 rounds) had Campesinos healing with *Aguante de Campo*, so stalls are not only a healer-party problem.
- **Not verified / risks:**
  - `tests/smoke_expedition.gd` failed 2 of 6 runs with the P1-20 flake ("expedition ended () after 4 moves"). No game code changed in this task, and the baselines were running on the same CPU.
  - The bot buys the dearest equipment it can afford, not the best for the class; a human would choose better.
- **Decisions needed:** none.
- **Next step:** P5-02b: add `combat.drag_round` / `drag_stress` / `drag_stress_step` to `data/balance.json` and `BALANCE_KEYS`, write the rule in `scripts/domain/stress_system.gd`, call it from `_start_round()` in `scripts/combat/combat_controller.gd`, then rerun the playtest with `--party campesino,campesino,campesino,abuela` and `--party abuela,abuela,abuela,curandero`.

---

## 2026-11-12 (night, 6) — P1-09 — Headless campaign playtest
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-09 `review`. The owner reads doc 09 §5 and decides whether Phase 1's exit criteria are met.
- **Changed:**
  - `tools/sim_policy.gd` (new): the sim's smart/basic hero policy, shared. It adds `use_items` (a healing item for an ally Al Borde) and per-class action counts.
  - `tools/sim_combat.gd` uses it (same results: 200 chains, 100.0% cleared, 0.02 heroes lost, as before).
  - `tools/playtest_campaign.gd` (new):
    - plays whole campaigns through the real expedition screen with a careful-player bot (hub services, provisions, ranks, difficulty step-up, exploration, items, events, camp, smart combat);
    - prints per-week tables and a summary.
  - `docs/playtests/2026-11-12-campaign-{full,direct}.md`: raw output of 2 × 3 campaigns × 8 weeks.
  - Doc 09 §5: playtest notes, the doc 09 success criteria, the Phase 1 exit criteria and 5 balance questions for P5-02.
  - AGENTS.md §6 mentions the tool.
- **Verified:**
  - `validate_data.py`: 0 errors.
  - Both playtest runs finished with no `SCRIPT ERROR` and no stuck expedition (544 s and 254 s). They ran in parallel, which P1-19 makes safe.
  - Only tools and docs changed, so the test suite was not rerun.
- **Findings (details in doc 09 §5):**
  - 46 of 48 expeditions cleared.
  - The economy isn't tight: colones grow to 21–41k by week 8.
  - Stress rarely reaches 100.
  - Full exploration needs about 16 gallo pinto, not 10.
  - Healer-heavy parties stall.
  - Heroes reach Veterano by week 4–6.
- **Decisions needed:**
  - Phase 1 sign-off (set **Current phase** to P2?).
  - The 5 balance questions at the end of doc 09 §5.
- **Next step:** if the owner signs off Phase 1, set **Current phase** to P2 in the plan and continue with the first `todo` P2 task. Otherwise, P1-20 (smoke frame-cap flake) or P1-15 (expedition sim; `tools/playtest_campaign.gd` already covers much of it, so consider cutting or narrowing P1-15).

---

## 2026-11-12 (night, 5) — P1-08 — Technical architecture doc
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-08 `done`.
- **Changed:**
  - `docs/13-architecture.md` (new), checked against the code:
    - layers and autoloads;
    - save system: file, when it's written, P1-19 safety, schema, v3→v9 history, how to bump;
    - encounter flow: `start_mission`, map generator, room loop, building a fight, the combat controller's rounds, turns, damage and end, back to the hub;
    - status engine: storage, apply, tick, `stat`, lifetime;
    - data files: what each holds and who loads it, the outcome vocabulary;
    - tests and tools.
  - `docs/README.md` index links it.
- **Verified:** `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon). Docs only; no code changed.
- **Not verified / risks:** the doc describes the code as of `e93a3b7`; it will drift. Update it when the save shape, the flow or the status engine change.
- **Decisions needed:** none.
- **Next step:** P1-09 (paper/headless playtest + Phase 1 sign-off) if its dependencies are done; otherwise P1-20 (smoke frame-cap flake) or P1-15 (expedition sim).

---

## 2026-11-12 (night, 4) — P1-19 — Tests and tools no longer touch the real save
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-19 `done`. New `todo` P1-20 (smoke expedition sometimes runs out of frames).
- **Changed:**
  - `scripts/autoload/save_service.gd`:
    - `is_script_run()` (`-s`/`--script` on the command line, or the main loop has a script) turns saving off: tests, the sim and screenshot tools start from `reset_party_from_catalog()` and never read or write `user://save.json`.
    - `save_to()` writes `save.json.tmp`, reads it back, moves the previous good save to `save.json.bak`, then renames the temp file into place.
    - `load_from()` copies an unreadable save to `save.broken-<unix time>.json` and loads the `.bak` instead; a broken save never becomes the backup.
    - `save_path` is a var so tests can use a scratch folder; JSON is parsed with `JSON.parse()` (no engine error spam on a broken file).
  - `tests/test_save.gd` (new, 17 checks).
  - AGENTS.md (verify list, §6 save note), README save line.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2: all 13 test scripts 0 failures, no `SCRIPT ERROR`; the real save's md5 was the same before and after the suite, the sim and 8 more smoke runs.
  - One normal headless game start loaded the owner's save, wrote it back and left `save.json.bak` (same campaign: week 1, 5,000 ₡; only hero defaults filled in by `apply_save_data`).
- **Not verified / risks:**
  - The smoke expedition failed once in 27 runs: one fight outlasted the bot's 3000-frame cap (P1-20). It isn't from this change; both before and after, the bot played the catalog party.
  - Tests used to start from whatever was in the owner's save; they now start from a fresh catalog party. All of them pass that way.
- **Decisions needed:** none.
- **Next step:** P1-08 (architecture doc), or P1-20 if the smoke flake gets in the way.

---

## 2026-11-12 (night, 3) — P1-17, P1-18 — Accuracy in the dark, provision prices
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-17 and P1-18 still `review`. New `todo` P1-19 (tests must not touch the real save).
- **Owner decisions (2026-11-12):**
  - Heroes lose accuracy in the dark.
  - The agent picks the provision prices.
- **Changed:**
  - **Accuracy:** `light.tiers` gains `hero_accuracy` (Penumbra −3, Oscuro −6, Negro −10; 2% to hit per point). `combat_controller._resolve_hero_attack` reads it from the live Luz; the HUD tooltip lists it; the sim's policy uses it; the validator requires the key.
  - **Prices (`data/items.json`):** gallo pinto 150 → 75, candela de sebo 200 → 100, fósforos 120 → 60. The full Sótanos kit is 1,050 ₡, about 30% of an Aprendiz run (≈3,500 ₡), which is DD's ratio and fits doc 04 §3.1's 1,200–2,200 ₡ loadout once healing items are added. Topping up the starter kit costs 550 ₡.
  - **Tests:** `test_town_events` computes the Huelga price from data; `test_expedition_systems` checks the tier values and that a −100-accuracy hero misses (49 checks).
  - **Docs:** doc 01 §4.5 table and §4.6 prices, doc 04 §3.1, doc 10 sim results, AGENTS.md §4.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2: all 12 test scripts 0 failures, no `SCRIPT ERROR`.
  - Sim chains (5,000 each): smart play clears 99.6% in Penumbra and 96.9% in Negro (was 99.0%). Boss fights in Negro last 11.6 rounds instead of 7.4.
- **Not verified / risks:**
  - **The owner's dev save was reset** (now week 1, 5,000 ₡). Running several Godot instances at once raced on `user://save.json`. One failed to read it, started a new game and saved it (see P1-19). There was no backup.
  - In Negro, 0.9% of smart chains stall past 40 rounds (healers out-heal a blind party).
- **Decisions needed:** none.
- **Next step:** P1-19. In `scripts/autoload/save_service.gd`, skip load/save when Godot runs a `-s` script, and write saves through a temp file + `.bak`. Then P1-08 (architecture doc).

---

## 2026-11-12 (late night, 2) — P1-16, P1-17, P1-18, P2-01, P2-09 — Expedition systems, DD-style
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-16 done. P1-17, P1-18, P2-01 and P2-09 are in review (the owner should play a run).
- **Owner decisions (2026-11-12):**
  - Damage outside combat uses the combat rule (heroes can die).
  - Travel hunger every 6 moves, −10% PV (floor 1) and +10 stress.
  - Full DD-style Luz tiers.
- **Changed:**
  - **P1-16 (the bug):** `scripts/domain/hero_damage.gd` now holds the PV rule: Al Borde, then Golpe de gracia. Combat, traps and curios all use it. Before, trap and curio damage left heroes at 0 PV without Al Borde. A wipe outside combat ends the expedition.
  - **P1-17 Luz:**
    - `data/balance.json` `light.tiers` and `scripts/domain/light_system.gd`.
    - Effects: enemy damage and crit, hero stress taken (live in combat), loot, the surprise roll (`combat_context.surprise`; heroes or enemies act first in round 1), trap disarm, and stress per move in Oscuro/Negro.
    - Decay is 8 per move. New "Apagar la candela" button; the tier and a tooltip on the HUD.
    - Camp resets Luz to `light_max()`. The ambush counts low light as Penumbra or darker and gets doc 07's exhausted +4%.
    - The region `low_light_*` fields are gone.
  - **P1-18 Hunger:**
    - A hunger stop before the room resolves: eat, share what there is, or go hungry. Short of food, the most hurt eat first.
    - A camp meal resets the count. The dead `mission_food` is gone.
    - Regions list `provisions`. The hub warns before leaving short and can buy what is missing.
  - **P2-01 Traps:**
    - `data/traps.json` and `scripts/domain/trap_rules.gd`.
    - Disarm works as in DD: best *trampa* + Luz bonus − difficulty. The plain base chance was dropped, because the starting Tecnólogo's trampa 60 made every trap trivial.
    - Pasar con cuidado costs 10 Luz and still springs 30% of the time.
    - The generator sets `trap_id`. The Bosque gets Raíces traicioneras.
  - **P2-09 Curios:**
    - Doc 07's bad outcomes: curse, mimic ambush, Susto, Fiebre (stands in for disease), noise ambush.
    - `GameState.apply_curio_outcome` became `apply_event_outcome`, with `damage_party`, `applies`, `buff`/`debuff`, `ambush`.
    - Curses show red with their source. Thrown items respect Santiguado.
  - **Validator:** checks the Luz tiers, hunger keys, camp ambush keys, provisions, traps, every curio/trap outcome and the region references.
  - **Tests:** new `tests/test_expedition_systems.gd` (47 checks). `test_progression` uses the new ambush signature.
  - **Sim:** `tools/sim_combat.gd` rolls surprise and has `--light N`. The results are in doc 10.
  - **Screenshots:** `tools/screens/expedition_events_screenshot.gd` (hunger, trap, Luz tooltip, provisions).
  - **Docs:** doc 01 §4.4–4.7, doc 07 §3/§4/§6, doc 10 (Luz, sim rerun), AGENTS.md §4.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2: all 12 test scripts 0 failures, no `SCRIPT ERROR`. The smoke bot passes hunger stops and traps.
  - The 4 screenshots were checked by eye.
  - Sim at full light matches P1-07 within noise. In Negro, stress is about 50% higher and deaths about 3×.
- **Not verified / risks:**
  - Nobody has played a full run yet. The new numbers (tiers, hunger, trap difficulty) are first guesses.
  - The provisions purchase was only tested through `GameState.buy_missing_provisions`, not by clicking the dialog.
  - Surprise in the dark can now give enemies the first round in any normal fight.
  - Statuses from traps (Sangrado, Amarrado) wait for the next fight to tick.
- **Decisions needed:**
  - (1) The Sótanos provisions (10 gallo pinto + 3 candelas, about 1,650 ₡ when starting from the starter kit). Is that too expensive at 150 ₡ a gallo pinto?
  - (2) Should Penumbra and darker also lower hero accuracy (DD does)? It's left out for now.
- **Next step:** P1-08 (technical architecture doc): create `docs/13-architecture.md` (save schema and versioning, hub → map → combat flow, status engine, data file schemas, now including traps/light/hunger) and link it from `docs/README.md`. Alternatively, P1-15 can now model hunger, traps and curios in the sim's chain mode.

---

## 2026-11-12 (late night) — P1-07 — Combat Monte Carlo sim
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-07 done. New follow-up task P1-15 (expedition sim with camp, items and room events).
- **Changed:**
  - **`tools/sim_combat.gd` (new):** a headless Godot sim, not the Python mirror the plan named. It drives the real combat controller with stub stage units, so it can't drift from the rules.
    - Options: `--runs`, `--node combat|elite|boss|all`, `--policy smart|basic`, `--chain N` (N fights + elite + boss, carried over, no recovery), `--set path=value` (Balance overrides), `--difficulty`, `--seed`, `--log`.
    - Prints markdown tables: per room kind, per room leader, per chain step.
    - About 100 fights a second.
  - **`combat_controller.gd`:** new `instant` flag. The seven animation timers go through `_pause()`, which returns at once when `instant` is set. With the flag off (the game and the tests), behaviour is unchanged.
  - **`docs/10-implementation-notes.md`:** "Combat sim (P1-07)" section with how to run it, the Sótanos results (10k per row) and the findings.
  - **`AGENTS.md` §6:** a line on how to run the sim.
  - **Plan:** P1-07 done; P1-15 added.
- **Verified:**
  - `validate_data.py`: 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2: all 11 test scripts 0 failures, no `SCRIPT ERROR`.
  - Four 10k sim runs (fresh and chain × smart and basic) finished with no errors.
- **Not verified / risks:**
  - The hero policies are heuristics. `smart` is close to an upper bound and `basic` to a lower bound for a real player.
  - The chain mode leaves out camp, items, traps, curios, light and hunger (that is P1-15).
- **Decisions needed:**
  - (1) Is the headless GDScript sim acceptable in place of the planned `tools/sim_combat.py`? The default taken: yes, because a Python mirror of about 1,000 lines of controller rules would drift.
  - (2) Findings for P5-02 (doc 10): smart play wins every fresh fight (100.0% rounded) and 99.8% of 5-fight chains with no recovery. Healing outpaces damage (Abuela's Sopa Milagrosa and Cataplasma). Quebrantos almost never happen from combat alone. Cadejo negro gives about twice the stress of the other elite. Should combat be tuned harder now, or wait for P5-02 as planned?
- **Next step:** P1-08 (technical architecture doc). Create `docs/13-architecture.md` covering save schema and versioning (`GameState` `SAVE_VERSION`/`apply_save_data`), the encounter flow (hub → map → combat → map, `expedition_screen.gd` `_start_combat`), the status engine (`status_effects.gd` + `data/statuses.json`) and the data file schemas. Link it from `docs/README.md`.

---

## 2026-11-12 (night) — P1-06 — Balance constants to data/balance.json
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-06 review. Owner 2026-11-12: the tunable limits moved too; party size 4 stays in code.
- **Changed:**
  - **`data/balance.json` (new):**
    - `combat`: hit band, initiative, crit cap/mult, prot cap, Guard, miss stress, Encarrerado turns, enemy base crit.
    - `crits`; `death`; `stress` (thresholds and resist caps); `afflictions` (all Quebranto/Virtud numbers).
    - `enemies`: boss/elite HP, squad scale. `hub`: starting colones, sell rate, EBAIS, Iglesia and its backfire. `limits`: roster, inventory, recruits, graveyard. `light.max`.
    - Same values as before.
  - **`scripts/domain/balance.gd` (new):**
    - `num` / `int_of` / `arr` getters are strict (`push_error` on a missing key).
    - `req(dict, key)` for required keys in other data files.
    - `override` / `reset` for tests.
  - **Domain scripts:**
    - `combat_resolver` and `stress_system` constants were removed.
    - `status_effects`, `camping_system`, `resolve_system`, `skill_ranks`, `town_events` and `map_generator` lost their duplicate numeric fallbacks.
    - The map shape numbers went to the `sotanos.json` generator block (`branch_newest_chance`, `max_exits`).
  - **`GameState`:**
    - Prices, starting colones, stress/light/resist caps come from data; one `leader_hp_mult` replaces the duplicated 1.45 / 1.25.
    - The limits are now functions (`inventory_slots()`, `roster_cap()`, `recruit_pool_size()`, `graveyard_cap()`, `light_max()`). Callers in the hub, the expedition screen and the tests are updated.
  - **`combat_controller.gd`:** miss stress, Ira ciega self-stress, Encarrerado turns, Guard, prot cap, light max and crit numbers come from `Balance`.
  - **`tools/validate_data.py`:**
    - `BALANCE_KEYS` checks the type and range of every balance key, and every path the scripts read must be listed there.
    - The magic-number scan rejects numeric consts and `.get(…, N)` fallbacks in `scripts/domain/` unless marked `# structural`.
  - **Tests:**
    - `tests/test_balance.gd` (new, 12 checks: values match the data, overrides change behaviour, reset).
    - `test_hub` / `test_town_events` read prices from `Balance`.
    - The `test_formation` Patada check no longer flakes on the 95% hit cap (it forces the hit through `override`).
  - **Docs:** 04 §0 "Where the numbers live", AGENTS.md §2/§4 and the verify list.
- **Verified:**
  - `validate_data.py` 0 errors, 1 warning (the known Amarrado icon).
  - Godot 4.7.2: all 11 test scripts 0 failures, no errors or `push_error` lines; `test_formation` passed 3 runs in a row.
  - Hub screenshot shows 4/8 heroes, 4/24 slots, Iglesia 800 ₡ / −10.
- **Not verified / risks:**
  - The behaviour should be identical. The smoke bot lost 3/3 in one run, which is noise on top of P1-05's deadlier rules: the values are unchanged and the numeric tests all pass.
  - Trap/curio chances, the camp ambush roll and the Light reset in `expedition_screen.gd` are still in code. They belong to P2-01 (data-driven events).
- **Decisions needed:** none.
- **Next step:** P1-07 (combat Monte Carlo sim). Write a headless script that runs N fights of the starting party vs each Sótanos squad, using `Balance.override` to compare settings, and reports win rate, hero deaths and stress per fight. Start from the `tests/test_formation.gd` fight setup.

---

## 2026-11-12 (later) — P1-03b — Push, pull, shuffle, Amarrado, and fixing the formation between fights
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-03b review. P1-03 is now fully built (a and b both in review).
- **Changed:**
  - `scripts/domain/formation.gd`: `can_move` (alive and not Amarrado), plus `move_by` / `move_to`. These insert rather than swap, so the others shift, and the dead stay at the back.
  - `combat_controller.gd`:
    - Hits queue their forced moves (`_queue_move`). `_apply_queued_moves` runs after the hit animations, because the snapshots are index-based.
    - `_force_move` handles Amarrado, the Empujones roll, the log and the popup. `_reorder_side` keeps data, units and stage rows aligned.
    - `move_options` and `_enemy_reposition` respect Amarrado.
  - Data:
    - `statuses.json`: Amarrado status (`resist: "movimiento"` alias) and an Empujones (`movimiento`) resist category.
    - Empujones values for every class and enemy.
    - Retén (reaches 2–3, pulls 1), Patada de Corral (pushes 1), Cadenazo (pulls a hero 1), Travesura (shuffle), Sombra que pesa (+50% Amarrado 2 turns). Descriptions and `_doc` strings updated.
  - `status_effects.gd`: the `resist` alias in `resist_chance`.
  - UI:
    - Skill tooltips: "Lo empuja / Lo jala / Lo revuelve".
    - Enemy info: reach and moves.
    - Hero card: "← Adelante / Atrás →" outside combat (`_reorder_party`).
  - `tools/validate_data.py`: `move_target` / `shuffle_target` rules, `resist` aliases, and enemy resist keys may be categories.
  - `tools/art_manifest.json`: `status_amarrado` queued, not generated. The validator warns about it, and an "M" letter badge shows until then.
  - Tests: `test_formation.gd` (now 56 checks), with screenshots in `formation_screenshot.gd`.
  - Docs: 01 §2.1, §2.5; 03; AGENTS.md §4.
- **Verified:**
  - `validate_data.py` 0 errors, 1 warning (the icon above).
  - Godot 4.7.2: all 10 test scripts 0 failures, no errors.
  - Screenshots checked: the push popup and log, the enemies re-laid out, the Amarrado badge, and the reorder buttons on the hero card.
- **Not verified / risks:**
  - Balance of the push/pull content and of the Empujones values.
  - The smoke bot won 1/3 this run (deadlier since P1-05).
  - The Amarrado icon needs `python tools/sd_local.py --only status_amarrado` on a machine with the SD model.
- **Decisions needed:** none.
- **Next step:** P1-06 (balance constants to data, now unblocked by P1-05). Create `data/balance.json` and move `CombatResolver` and `StressSystem` constants into it. The numbers to move are listed at the top of `scripts/domain/combat_resolver.gd`.

---

## 2026-11-12 — P1-05 — Spec-accurate Al Borde and crit stress
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-05 review. Owner decisions 2026-11-11: surviving the death roll stays Al Borde at 0 PV; crits work as in Darkest Dungeon.
- **Changed:**
  - `scripts/domain/combat_resolver.gd`:
    - `death_save_chance(hero, collapse)`: Golpe de gracia %, −8 per earlier roll this expedition, −10/−20 at 100/150 stress, −30 on a Colapso.
    - `final_damage(raw, atk%, prot%, element, crit)`, `crit_chance`.
    - Constants (move to data in P1-06).
  - `combat_controller.gd`:
    - Surviving keeps the hero Al Borde at 0 PV, and the log shows the %.
    - A hero's crit relieves 3 stress for the party (it used to add +5 to the critter).
    - Enemies crit: 5% base, `crit` in data. A crit deals ×1.5 damage and +10 stress, with a "¡Crítico!" popup and log line.
    - Enemy `prot` goes through `final_damage`; hero protection uses it too.
  - `stress_system.gd` Colapso: uses the −30 roll; surviving stays Al Borde with stress 170.
  - `expedition_screen.gd`: an Al Borde hero's info panel shows the survival %.
  - `data/enemies.json`: `crit: 8` on the Mayordomo, the Cadejo and the Segua; `_doc`.
  - Tests:
    - `test_status.gd`: 17 checks (odds, cap, survive, die, Colapso, damage formula, party relief).
    - `test_formation.gd`: enemy crits in a real fight.
    - `formation_screenshot.gd`: enemy crit + Al Borde panel shots.
  - Docs: 01 §2.3, §2.4, §3.4; AGENTS.md §4.
- **Verified:**
  - `validate_data.py` 0 errors.
  - Godot 4.7.2: all 10 test scripts 0 failures, no errors.
  - Screenshots checked: crit popup −11 / +12 stress; the info panel shows 54% for a Montador with one earlier roll and 110 stress.
- **Not verified / risks:**
  - Deadlier, as intended: the smoke bot won 2/6 expeditions (it was about half after P1-03a).
  - Balance pass is P5-02; the numbers are in `CombatResolver` until P1-06.
- **Decisions needed:** none.
- **Next step:** P1-03b (push/pull/shuffle, Amarrado, reorder between fights). The plan is in this session's plan file and in `docs/12-phase-plan.md` P1-03b. Start in `scripts/domain/formation.gd` (`move_by`, `move_to`, `can_move`).

---

## 2026-11-11 (late night) — P1-03a — Battlefield positions 1–4 and "Moverse"
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P1-03a review. P1-03 split into P1-03a (this) and P1-03b (push/pull/shuffle, todo); the owner picked "formation + a Move action" first.
- **Changed:**
  - Data:
    - `heroes.json` `ranks` per class (doc 03).
    - `skills.json` `use_ranks` on every hero skill, plus `target_ranks` on enemy-target skills.
    - `enemies.json` `ranks` per enemy (doc 05 §2.6) and `target_ranks` on single-target skills.
    - `_doc` strings updated.
  - `scripts/domain/formation.gd` (new, pure): positions count only the living, `at_positions`, `valid_targets`, `can_use`, `neighbours`, `step_toward`, `collapse_order`, `sort_squad`, `ranks_text`. JSON floats are converted to ints.
  - `combat_controller.gd`:
    - `current_target(skill)`, `targets_for`, `skill_usable`, `position_of`.
    - `move_options` / `move_hero` (Moverse).
    - The enemy AI filters skills by reach and picks targets in reach; with nothing in reach it calls `_enemy_reposition` ("se reacomoda").
    - `_collapse_ranks` runs at the start and between turns. `_swap_units` and `_sync_rows` keep the data arrays, unit arrays and stage rows in the same order.
  - `expedition_screen.gd`:
    - Greyed-out skills, a "Moverse" button, and a turn-label note ("Desde la posición N, X habilidades no alcanzan").
    - Target picking follows reach, and Moverse offers only neighbours.
    - The hero card shows "Posición N (ideal …)".
  - `skill_button.gd`: buttons are now 46 px (8 buttons didn't fit at 52 and pushed the map off-screen); the tooltip line reads "Desde posición …, alcanza …". `skill_icon.gd` has a `move` glyph.
  - `GameState`:
    - Squads are sorted by enemy `ranks` (`build_combat_context_for_node`, which ambushes also use).
    - The starting party is now Campesino, Montador, Abuela, Tecnólogo, so every hero starts in their class's positions.
  - Hub: "⚠ fuera de posición (ideal …)" on party rows, plus a positions line in the tooltip.
  - `tools/validate_data.py`: position fields, plus the two no-stall invariants (every class reaches enemy position 1, every enemy reaches hero position 1 from anywhere).
  - Tests:
    - `tests/test_formation.gd` (new, 34 checks).
    - Smoke bot presses only enabled buttons, moves when nothing is in reach or every 11th turn, and checks that it moved.
    - Two class-specific party lookups in `test_progression` / `progression_screenshot` now find heroes by id.
  - `tools/screens/formation_screenshot.gd` (new). Docs: 01 §2.1, 03, 05 §2.6, AGENTS.md §1 (verify list) and §4 (Formation rule).
- **Verified:**
  - `python3 tools/validate_data.py` 0 errors / 0 warnings.
  - Godot 4.7.2 headless: all 10 test scripts 0 failures, no errors.
  - Screenshots checked: hub warning, greyed-out bar + tooltips, Moverse prompt (only the neighbour highlighted), collapse (fallen Peón moved to the back).
- **Not verified / risks:**
  - Balance: the smoke bot won 2/3, 1/3 and 2/3 across three runs after the change, vs about 2/3 before. The bot plays badly and nobody has played a fight by hand.
  - The tooltip on a greyed-out button shows only sometimes. The turn label always says how many skills don't reach.
  - Enemy skills can be used from any position (only their reach is limited). That is deliberate: back-line enemies collapse forward and would otherwise stall.
- **Decisions needed:**
  - Are the per-skill positions right? The table is in this session's plan and in `data/skills.json`. For example, the Médica's Bisturí reaches 1–2 from 2–4, and Corrientazo reaches 1–4.
  - DD keeps enemy corpses in place; we collapse them (doc 01 says "collapse"). OK?
- **Next step:** P1-05 (spec-accurate Al Borde and crit stress, no deps): read doc 01 §2.4, then `combat_controller._apply_damage_to_hero`. P1-03b (push/pull) can wait until the owner has played P1-03a.

---

## 2026-11-11 (night) — P2-08 — Each class has its own basic attack
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P2-08 review. This answers the Machetazo question in the entry below: the owner wants one basic attack per class.
- **Changed:**
  - `data/skills.json` + `data/heroes.json`: three new attacks, each the class's first skill and themed on its sprite's weapon. Campesino keeps Machetazo.
    - Abuela: **Cucharonazo** (wooden ladle): 2–6, +2 accuracy, 20% Atarantado.
    - Tecnólogo: **Corrientazo** (drone with a stripped charger cable): 3–6, +1 accuracy, +25% damage vs Fichado (pairs with Dron Casero's mark).
    - Montador: **Mecatazo** (lasso rope): 4–8, +1 accuracy, 30% Salado (−5 dodge, 2 turns).
  - `tools/validate_data.py`: no skill may be shared by two classes, and every class's first skill must be an attack.
  - `GameState`, save v9: a hero's `skill_ids` always follow the class on load (no mechanic changes them). A rank bought in a replaced skill moves to the new skill in the same slot, so an old Abuela's rank 3 Machetazo becomes rank 3 Cucharonazo.
  - `scripts/ui/skill_icon.gd`: new `ladle` and `lasso` glyphs; Corrientazo uses `bolt`.
  - `tests/test_progression.gd`: 11 checks (own first attack for all 8 classes, v8 save migration). `skills_screenshot.gd` also captures each party hero's hub row.
  - Docs: AGENTS.md §4 Heroes rule; doc 03 lists the basic attacks; plan P2-08.
- **Verified:** `python3 tools/validate_data.py` 0 errors / 0 warnings (32 skills). Godot 4.7.2 headless: all 9 test scripts 0 failures, no errors. Hub rows for the Abuela, Tecnólogo and Montador checked by screenshot.
- **Not verified / risks:**
  - Balance of the three attacks; nobody has played them.
  - The lasso glyph reads a little like a magnifying glass at 52 px.
  - The attack sprites were drawn before these skills existed. They hold the right weapons (ladle, drone, lasso), but nobody has checked them against the new names.
- **Decisions needed:** none.
- **Next step:** P1-03 battlefield ranks 1–4 (see the next entry's Next step).

---

## 2026-11-11 (later) — P3-04 — Casa Comunal skill ranks
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P3-04 review (last acceptance box ticked). New todo tasks: P3-16 (Casa Comunal building upgrades), P3-17 (unlockable skills).
- **Changed:**
  - Data:
    - `data/progression.json` `skill_ranks`: ranks 1–5; costs 300/900/1500/2700 (doc 04 §3.3); rank N needs Resolución N−1; generic `per_rank` bonus.
    - `data/skills.json`: Escudo de Barrio gets `rank_bonus` `{status_mods: 5}`, and its description no longer hard-codes +20.
    - `data/town_events.json` `_doc`: `casa_comunal` is a service for `closed` and `service_pct`.
  - `scripts/domain/skill_ranks.gd` (new): rank lookup, `ranked()` copies with bonuses, gates, preview lines, ranks for seasoned heroes.
  - `GameState`:
    - New functions `hero_skill`, `skill_rank_cost`, `skill_rank_block_reason`, `buy_skill_rank`.
    - Heroes get `skill_ranks`. The Veterano event hero arrives with rank 5 skills.
    - Save v8: v7 and older load at rank 1; ranks are clamped and unknown ids dropped.
  - Combat:
    - Hero ripostes use the ranked attack.
    - Crit adds the skill's `skill_crit`.
    - The action bar uses `hero_skill`; title "X (rango N)", rank pips, tooltip shows precision, crit, status chances and mods.
  - UI:
    - `skill_button.gd`: rank pips, plus a shared `body_for(skill)` tooltip builder that `expedition_screen._skill_tooltip` now calls.
    - Hub: Casa Comunal row under the inventory for the selected hero. Icon + pips, then "Rango N — X ₡" or "Rango N: Resolución M". Tooltip shows what the next rank adds. The roster tooltip lists ranks.
  - `tools/validate_data.py`: checks `skill_ranks` and `rank_bonus` keys, and accepts the `casa_comunal` service. `town_events.gd`: service name.
  - `tests/test_progression.gd`: 28 new skill-rank checks. `tools/screens/skills_screenshot.gd` (new).
  - Docs: 01 §6.3 (new), 01 §6.1, 02 §4, plan.
- **Verified:**
  - `python3 tools/validate_data.py`: 0 errors / 0 warnings.
  - Godot 4.7.2 headless: all 9 test scripts 0 failures, no errors.
  - Screenshots (Windows, windowed), checked by eye: hub row for a Resolución 2 hero (gated + buyable buttons, tooltips) and the battle bar with pips (rank 3 Machetazo 6–11, +2 precision, +2% crit).
- **Not verified / risks:**
  - Balance: +1/+1 damage per rank is about +20% on a 4–9 attack at rank 5. Prices are doc 04's. Nobody has played it.
  - The pips are small (5 × 5 px) on the 52 px icons.
  - A disabled Godot button may not show its tooltip, which is why the resolve gate is written on the button. "Not enough colones" only shows as a greyed-out price.
- **Decisions needed:**
  - Are the per-rank numbers right (`progression.json` `skill_ranks.per_rank`)?
  - Should the four starting classes keep sharing Machetazo as their first skill? Today a rank in it is per hero, so this is only a flavour question, but it predates this task.
- **Next step:** P1-03 battlefield ranks 1–4 (first `todo` in P1 with deps done; it's L, so split it first). Read doc 01 §2.1 and doc 03 "Position Notation", then add `use_ranks`/`target_ranks` to `data/skills.json` and a pure `scripts/domain/rank_rules.gd`. Combat rules now live in `scripts/combat/combat_controller.gd` (the plan still says `combat_scene.gd`).

---

## 2026-11-11 — P0-02 — Merged `tender-brown` into `main`; project moved to Godot 4.7
- **Agent / branch:** Claude Code (Opus 5.5, owner's Windows machine) / `main`
- **Status after session:** P0-02 done. P4-12, P4-13, P4-14 are now on `main` (still `review`, owner to look in-game).
- **Changed:**
  - Merged `origin/betomm/tender-brown-x04ghq` into `main` (no conflicts).
  - `project.godot` `config/features` 4.6 → 4.7: the owner's editor (the only install, `C:\Godot\Godot_v4.7.2-stable_win64.exe`) had already made this change.
  - `.cursor/rules/godot-runtime.mdc`, `README.md`, `launch-editor.bat`: 4.7.2 executable path, project root is now `C:\Code\darkest-tico`.
  - `AGENTS.md`: engine 4.7; cloud agents download the official 4.7.2 Linux build.
- **Verified:** `python3 tools/validate_data.py` 0 errors / 0 warnings (Python 3.15 installed with `uv python install --default`, so `python3` is on PATH on the owner's machine). Godot 4.7.2 headless `--import` clean; all 9 test scripts 0 failures, no `SCRIPT ERROR`. Ran `tools/screens/tooltip_screenshot.gd` windowed on 4.7.2: hub and battle tooltips still show the P4-14 card, so the engine's tooltip structure (`TooltipPanel` / `TooltipLabel`) is unchanged.
- **Not verified / risks:** none known. Commits from the owner's machine are now authored as the owner (global git identity set 2026-11-11).
- **Decisions needed:** none
- **Next step:** P3-04 skill ranks (Casa Comunal): open `scripts/hacienda/hacienda_hub.gd`; rank purchase gated by `resolve_level`, costs in doc 04 §3.3.

---

## 2026-11-09 (night) — P4-14 — One tooltip design for the whole game
- **Agent / branch:** Claude Code (cloud) / `betomm/tender-brown-x04ghq`
- **Status after session:** P4-14 review · P4-13 review · P4-12 review (entries below). Owner to look at all three in-game.
- **Changed:**
  - `scripts/ui/tooltip_card.gd` (new): the shared tooltip look (opaque dark card, warm border, gold title, rule, wrapped body, effect bullets, hint colour for "Clic…" lines). `from_text("Title\nbody")` / `"Title — body"` / plain sentence.
  - `scripts/autoload/tooltip_styler.gd` (new autoload `TooltipStyler`, registered in `project.godot`): when Godot's default tooltip popup enters the tree, its label is replaced by the card. So **every** `tooltip_text` in the game is styled with no change at the call site; new tooltips need nothing.
  - `item_tooltip.gd`, `skill_button.gd`, `equip_slot.gd` build on `tooltip_card.gd` (skill effects are one row each).
  - `tests/test_feedback.gd` (+2 checks), `tools/screens/tooltip_screenshot.gd` (new: hovers 9 controls in hub and battle).
- **Verified:** `validate_data.py` 0 errors / 0 warnings. Godot 4.6.2 headless: all 9 test scripts 0 failures, no `SCRIPT ERROR`. Tooltips checked by screenshot with real hovers: hub (sell, Pura Vida, hero row, event), battle (skill, guard, status icon, enemy, map room).
- **Not verified / risks:**
  - `TooltipStyler` relies on how Godot 4.6 builds the default tooltip (a `PopupPanel` "TooltipPanel" with one `Label` "TooltipLabel"). If an engine upgrade changes that, tooltips fall back to Godot's default look; `test_feedback` and `tooltip_screenshot.gd` will show it.
  - Tooltip wording was not changed; some would read better rewritten as "Title\nbody" (P4-02).
- **Decisions needed:** none.
- **Next step:** P3-04 skill ranks (Casa Comunal): open `scripts/hacienda/hacienda_hub.gd`; rank purchase gated by `resolve_level`, costs in doc 04 §3.3.

---

## 2026-11-09 (later) — P4-13 — Defeated enemies can't be selected and lie behind the living
- **Agent / branch:** Claude Code (cloud) / `betomm/tender-brown-x04ghq`
- **Status after session:** P4-13 review · P4-12 review (entry below). Owner to look at both in-game.
- **Changed:**
  - `scripts/combat/battle_unit.gd`: a fallen fighter gets `z_index = DEAD_Z` (-1) so living sprites draw over it. A defeated enemy also sets `mouse_filter = IGNORE` and drops its tooltip, so clicks reach the living enemy it overlaps. `rest()` restores both for a living fighter.
  - `scenes/expedition/expedition_screen.tscn`: `BgTexture` and `Darken` at `z_index = -2`, otherwise the fallen would go behind the background.
  - `scripts/expedition/expedition_screen.gd`: `_on_unit_clicked` ignores defeated enemies (no info panel, no target).
  - `tests/test_feedback.gd` (+2 checks).
- **Verified:** `validate_data.py` 0 errors / 0 warnings. Godot 4.6.2 headless: all 9 test scripts 0 failures, no `SCRIPT ERROR`. Draw order checked by screenshot (a living enemy between two fallen ones).
- **Not verified / risks:**
  - Fallen heroes stay clickable on purpose (the click shows the first living hero, as before).
  - Anything added to the expedition screen below z -1 would hide behind the background.
- **Decisions needed:** none.
- **Next step:** P3-04 skill ranks (Casa Comunal): open `scripts/hacienda/hacienda_hub.gd`; rank purchase gated by `resolve_level`, costs in doc 04 §3.3.

---

## 2026-11-09 — P4-12 — Pulpería shows icon tiles; new opaque item tooltip card
- **Agent / branch:** Claude Code (cloud) / `betomm/tender-brown-x04ghq`
- **Status after session:** P4-12 review (owner to look at it in-game).
- **Changed:**
  - `scripts/ui/shop_slot.gd` (new): a store tile is the item's icon with this week's price under it. Click buys. Price is green/red when a town event changes it, "cerrado" when blocked.
  - `scripts/ui/item_tooltip.gd` (new): the item card (icon, name, category chip, description, one line per effect, where it is used, buy/sell, hint or red warning). Fully opaque. Used by the store, alforja cells (`inventory_slot.gd`, new `tooltip_note`), equipment slots and the combat alforja.
  - `GameState.item_tooltip_parts(id)`: the tooltip facts as a Dictionary; `item_tooltip(id)` builds the same plain text from it.
  - `hacienda_hub.tscn`: `ShopGrid` is now an `HFlowContainer` (tiles wrap to the column width).
  - `tests/test_hub.gd` (+4 checks), `tools/screens/shop_screenshot.gd` (new).
- **Verified:** `validate_data.py` 0 errors / 0 warnings. Godot 4.6.2 headless: `smoke_expedition`, `test_guard`, `test_status`, `test_hub`, `test_equipment`, `test_feedback`, `test_combat_items`, `test_progression`, `test_town_events`: all 0 failures, no `SCRIPT ERROR`. Store and tooltip checked by screenshot (xvfb, real hover).
- **Not verified / risks:**
  - The store area shows about 3 rows of tiles at 1280×720 before scrolling; item names are only in the tooltip now.
  - `item_tooltip.gd` uses the `GameState` autoload, so a `-s` script must `load()` it at run time, not `preload` it.
- **Decisions needed:** none.
- **Next step:** P3-04 skill ranks (Casa Comunal): open `scripts/hacienda/hacienda_hub.gd`; rank purchase gated by `resolve_level`, costs in doc 04 §3.3.

---

## 2026-11-08 (night) — P3-15 — Town events (Tico versions of every DD one), Modo Pura Vida, Mano vuelta
- **Agent / branch:** Claude Code (cloud) / `betomm/amazing-clarke-lv3whd`
- **Status after session:** P3-15 review. The open question from the previous entry is answered: the owner asked what DD does (it blocks), then asked for DD's two exceptions.
- **Changed:**
  - `data/town_events.json` (56 events) + `scripts/domain/town_events.gd`: deck draw (60%, week windows, once, requirements), price/service/relief/mission modifiers, plain-language effect lines.
  - `GameState`:
    - `draw_town_event()`, called from `main.gd` after `end_of_expedition_week`.
    - `item_price`/`buy_block_reason`, event-aware `sell_price`/`heal_cost`/`iglesia_cost`/`iglesia_relief`/`hire_cost`.
    - Mission modifiers in `start_mission`/`complete_mission`: XP, damage buff, virtue chance via `StressSystem.virtue_bonus`, light decay, loot/items, firewood, tough, treasure.
    - Graveyard + `resurrect`, stolen items returned on a completed expedition, paid offers.
    - `radiant_mode` (Modo Pura Vida). Save v7 migrating v6.
  - `resolve_system.gd`: `radiant` (faster curve, +2 to max_level).
  - Hub: event button + card (choices), Pura Vida checkbox, prices "X ₡ (antes Y)", closed services. The EBAIS button now shows whenever PV is missing (free events made the price 0).
  - Expedition info panel labels event buffs "(evento, toda la expedición)". Victory screen shows the botija.
  - Docs: 02 §12.1 (mapping table), 01 §6.1.
- **Verified:** `validate_data.py` 0 errors / 0 warnings. Godot 4.6.2 headless: `test_town_events` (119 checks: every event forced and the hub opened with it), `test_progression`, `smoke_expedition`, `test_hub`, `test_status`, `test_equipment`, `test_feedback`, `test_guard`: all 0 failures. Event card and hub checked by screenshot (`tools/screens/progression_screenshot.gd` → hub_event.png).
- **Not verified / risks:**
  - Balance of event frequency (60%) and of each effect. The −100% consumables event makes combat items free too (as DD's Bumper Crop does for provisions).
  - Texts are first drafts against doc 08 (Ley seca, Huelga en la Caja, OIJ…); owner tone review wanted.
  - Events only draw through `main.gd`; tests call `draw_town_event(id)` directly.
- **Decisions needed:**
  - Event frequency: should it be a player option like DD (currently data, 60%)?
  - Are the adaptations OK where we lack DD systems (upgrades → gifts, tavern → Iglesia/EBAIS/Terminal/Pulpería, special missions → next-expedition modifiers)?
- **Next step:** P3-04 skill ranks (Casa Comunal): open `scripts/hacienda/hacienda_hub.gd`; rank purchase gated by `resolve_level`, costs in doc 04 §3.3.

---

## 2026-11-08 (later) — P1-14, P3-04, P3-07, P4-11 — 7+7 Quebrantos/Virtudes, resolve levels, camping, victory screen
- **Agent / branch:** Claude Code (cloud) / `betomm/amazing-clarke-lv3whd` (based on `betomm/sleepy-ramanujan-78dwh9` at 84b2602, owner request)
- **Status after session:** P1-14 review · P3-04 in-progress (XP/levels/difficulty done; skill ranks todo) · P3-07 review · P4-11 review · new todo: P3-13, P3-14
- **Changed:**
  - **Quebrantos/Virtudes, 7 each** (`stress_system.gd`):
    - Paranoia now refuses heal/buff skills (spec) instead of skipping turns.
    - New afflictions: Bravata (wastes Luz), Desesperanza (spreads stress when hit), Nervios, Fatalismo.
    - New virtues: Valentía, Puntería, Esperanza (calms others each round), Vigor (+1 PV each round), Abnegación (takes hits for a companion).
    - Stat parts are data: `statuses.json` `mental_mods`, read by `StatusEffects.stat()` and `deathblow_chance()`, so they show in the info panel.
  - **Resolve levels** (`data/progression.json`, `resolve_system.gd`):
    - Levels 0–6 using the Darkest Dungeon XP curve (2/8/14/24/36/48). XP only on a completed expedition.
    - +10% Atarantado/Veneno/Sangrado/Salado and +5% Trampas resistance per level (`recompute_stats`).
    - **Difficulty** picker in the hub: Aprendiz/Veterano/Campeón. Heroes above the range refuse to go; heroes below get +20 stress per missing level and +25% stress taken per level. Enemy PV/damage/accuracy and pay scale with difficulty.
    - Hub roster shows level, XP and warnings. Save v6, migrating v5.
  - **Camping** (`data/camp_skills.json`, `camping_system.gd`, `expedition_screen.gd`):
    - 1 leña per expedition. Meal tiers in gallo pinto, 12 respite points, 4 camp skills per hero (2 class + 2 shared, `heroes.json` `camp_skill_ids`), each usable once per camp.
    - Buffs last 4 fights (`hero.camp_buffs`, ticked in `combat_controller._finish`).
    - Night ambush 12% (+6% low light, 0 with a watch skill): 2–3 region monsters who act first in round 1.
    - Luz back to 100. "Seguir sin acampar" keeps the fogata for later.
    - `EventActions` is now an `HFlowContainer` (one row per hero in the respite menu).
  - **Victory screen** (`victory_screen.gd`, `main.gd`): page 1 rewards (encargo, loot colones, item tiles, fights/curios/camps), page 2 per-hero cards (XP, level badge + bar, level-up, new Quebranto/Virtud, fallen). Data from `GameState.mission_ledger` + `complete_mission()`.
  - Validator checks `camp_skills.json`, `progression.json`, `camp_skill_ids` and `mental_mods`. Spec doc 01 §3.3, §4.4, §6.1, §6.2.
- **Verified:** `validate_data.py` 0 errors. Godot 4.6.2 headless: `test_progression` (71 checks), `smoke_expedition` (now camps on the way and checks the victory summary), `test_status`, `test_hub`, `test_equipment`, `test_feedback`, `test_guard`: all 0 failures, no script errors. Screenshots of the camp, both victory pages and the hub checked by eye (`tools/screens/progression_screenshot.gd`).
- **Not verified / risks:**
  - Balance. 6 of 9 smoke runs won vs 5 of 6 on the base branch (small samples; the smoke now detours to the camp). Veterano/Campeón multipliers are first guesses.
  - The smoke bot always eats the Festín.
  - Esperanza/Vigor only start from round 2.
- **Owner decision (same day):** keep the global difficulty picker, and give each dungeon its own scaling level with Sótanos the easiest.
  - Done: `region_level` in region JSONs (Sótanos 0, Bosque 1, more per doc 05 §4), `ResolveSystem.expedition()` combines it with the difficulty, and the hub labels show the combined level.
  - Difficulty enemy multipliers were corrected to doc 05 §4 (Veterano ×1.22 PV / ×1.12 damage / +10% resist; Campeón ×1.46 / ×1.24 / +20%).
  - Bosque stays hidden (P2-07); its level-1 scaling applies once it's back in `PLAYABLE_REGIONS`.
- **Merged into `betomm/sleepy-ramanujan-78dwh9`** (owner request), on top of aef3787 (action bar P4-09, new icons). One conflict in `expedition_screen.gd` (new vars + combat start), kept both sides. After the merge: validate_data 0 errors / 0 warnings; all 7 Godot tests 0 failures, no script errors; camp screen re-checked by screenshot.
- **Decisions needed:** should heroes too seasoned for the expedition block the start (as now, like DD) or just warn? (asked 2026-11-08)
- **Next step:** P3-04 skill ranks: open `scripts/hacienda/hacienda_hub.gd`, add the Casa Comunal (doc 02 §4: rank purchase gated by `resolve_level`, costs in doc 04 §3.3).

## 2026-11-08 (late night) — P1-04 — Effects list, % resistances, gear with resistances/buffs
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P1-04 review
- **Changed:**
  - Clicking a hero or enemy opens the stage info panel (opposite side of the clicked unit): stats, active effects (icon, turns, stacks, stat changes; hover the name for the description) and resistances as a % table like Darkest Dungeon. Enemy resistances only while someone wears the Lentes del abuelo. `expedition_screen.gd` (`_show_hero_info`, `_effects_bbcode`, `_resist_bbcode`).
  - Resistances (`data/statuses.json` `resist_categories`): Atarantado, Veneno, Sangrado, Salado, Susto, Golpe de gracia (death blow, cap 87), Trampas. Class bases in `heroes.json`, full tables for all enemies, equipment `status_resist`; immunity shows as 100. Death save and traps use them.
  - Items: existing gear got thematic resistances (e.g. botas de hule: trampas/veneno; ojo de venado now resists Salado instead of stun immunity); weapons `on_hit` (machete de Cartago bleed, garrote stun, honda mark); accessories `start_status`; 8 new accessories and 4 new buff consumables (`data/items.json`). Tooltips show all of it.
  - `tools/screens/battle_screenshot.gd`: real screenshots under Xvfb (`xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/battle_screenshot.gd -- <dir>`).
- **Verified:** validate_data 0 errors; Godot headless test_equipment, test_status, test_feedback, test_hub, smoke all 0 failures; screenshots checked.
- **Not verified / risks:** Balance (heroes now resist ailments ~30-70%).
- **Decisions needed:** none
- **Later the same night:** 7 more consumables — debuff removers (Puño de sal gruesa: salado+fichado; Agua florida: susto+salado; Café bien cargado: atarantado → espabilado), buffs (Guarapo, Chicharrón de olla, Chilero casero → respondón) and the cure-all **Agua de la Negrita** (`effects.cure_all`, also usable on skills). Tooltips list what each item removes. Tests updated (test_status).
- **Next step:** commit the icons from the running `python tools/sd_local.py` (18 missing item/status icons; rerun it with no arguments if the container restarted — it only makes missing ones); then P4-08 enemy sprites.

## 2026-11-08 (night) — P1-04 — Every Darkest Dungeon status effect, Tico names
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P1-04 review; P1-13 review; P4-08 in-progress (enemies left)
- **Changed:**
  - `data/statuses.json` (new): 18 statuses — Sangrado, Envenenado, Atarantado → Espabilado, Salado, Fichado, Susto, Chiva, Encarrerado, Al cuido / Cuidando, Respondón, Sobado, Santiguado, Agazapado, En guardia, Al Borde, Convaleciente — with names, descriptions, colours, letters, stacking, defaults.
  - `scripts/domain/status_effects.gd` rewritten: per-application stacks, 3-turn default / 5 on crit DoTs, `status_resist` (+50% stun resist per Espabilado stack), stat changes (`stat()`), Al Borde/Convaleciente penalties, aegis, stealth targeting, marked-target AI pick, guardian lookup.
  - `combat_controller.gd`: initiative/accuracy/dodge/crit/damage/prot/stress use status stats; sobado/susto ticks; Al cuido redirect; ripostes both ways; Santiguado blocks direct hits; stealth breaks on attacking; crit gives Encarrerado; `applies` may be a list; `self_applies`, `guard_ally`, `vs_marked_pct`.
  - Content: hero skills, enemy specials, enemy `status_resist`, té de tilo cures susto, agua bendita cures salado (`data/*.json`). Validator checks all of it. AGENTS.md §4 updated.
  - Icons: data-driven badges + tooltips; 13 new `status_*` art entries queued (letter badges until generated).
- **Verified:** `validate_data.py` 0 errors. Godot headless: test_status (50 checks), smoke (3 expeditions), test_guard, test_hub, test_equipment, test_feedback — all 0 failures, no script errors.
- **Not verified / risks:** Balance of the new effects untested by a human (marks + bonuses, enemy ripostes). Move/Shuffle not done (no formation ranks yet). Escudo de Barrio changed from "ally gets Guard" to "Al cuido" (guachimán takes the hits).
- **Decisions needed:** none
- **Next step:** Check the queued status icons (`assets/status/*.png`), commit them; then P4-08 enemy sprites one by one.

## 2026-11-08 (later) — P4-08, P1-13 — Right-arm attacks (mirrored stage), combat feedback
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P4-08 in-progress (8 hero attack sprites done; enemies left); P1-13 review
- **Changed:**
  - Owner: the weapon must be in the RIGHT arm. SD 1.5 + OpenPose always raises the arm on the enemy side of the picture, which for a right-facing hero is the left arm (profile, two-handed, back-view, init-from-another-sprite and hand-repaint attempts all failed). Fix: **mirrored the battle stage** — party on the right facing left, enemies on the left (`scenes/expedition/expedition_screen.tscn`, `expedition_screen.gd`, `battle_unit.gd`). Attack skeleton faces left; weapon guide angle 135°, `hand: right`. Rule in AGENTS.md §4.
  - All 8 hero `attack.png` regenerated facing left (seeds in `redo_seeds`); small hand edits recorded in each sprite's metadata `post` (second weapons erased, médica syringe moved to the right hand, curandero smoke). Scripts in `tools/sprite_edits/`.
  - P1-13 combat feedback: floating damage/crit/heal/stress/miss numbers + hit flash; status icons (sangrado, veneno, aturdido, guardia) above fighters with turns + tooltip (`battle_unit.gd`). Art entries `status_*` in the manifest (`assets/status/<id>.png`, 64 px); a coloured letter badge shows until the PNG exists. Test `tests/test_feedback.gd`.
- **Verified:** `validate_data.py` 0 errors. Godot headless: smoke (0 failures), test_guard, test_status, test_hub, test_equipment, test_feedback (0 failures).
- **Not verified / risks:** Nobody has looked at the mirrored stage or the popups in a running game. Hero idle/cast/hurt sprites were made for the old layout (mostly front-facing, so they still work).
- **Decisions needed:** none
- **Next step:** P4-08 enemies one by one: rewrite each enemy `look` from `assets/enemies/<id>.png`, generate facing LEFT like heroes (the game mirrors enemies), `redo_reference: idle`, check for extra weapons. Then commit the `status_*` icons if the queued run produced them (`python tools/sd_local.py --only status_sangrado status_veneno status_aturdido status_guardia`).

## 2026-11-08 — P4-08 — Hero attack poses aimed at the enemy
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P4-08 in-progress (8 heroes done incl. new attack poses; 15 enemies left)
- **Changed:**
  - Attack pose (owner request): turned toward the enemy (right), lunging, weapon held forward. The pose skeleton alone could not place the weapon (SD 1.5 draws blades hanging down), so attack is redrawn from scratch with a 2nd ControlNet (`lllyasviel/control_v11p_sd15_scribble`, `sprites.weapon_guide`) fed a drawn weapon shape per hero (`weapon_shape`: line / rope / cross / box / bowl).
  - New per-character knobs in `tools/art_manifest.json`: `redo_seeds`, `redo_poses`, `redo_looks`, `redo_ref_scale`, `negative_extra`, `weapon_shape`. Null keypoints allowed in skeletons.
  - `--redo-tries N --preview-dir D` writes PNG + metadata variants; pick one by copying both into `assets/sprites/<id>/attack.*` and setting `redo_seeds`.
  - Medica Josefina: black leggings (her negative no longer contains "stockings", which suppressed leg coverings).
- **Verified:** `validate_data.py` 0 errors. Each attack picked by eye from 2 variants.
- **Not verified / risks:** Fixed later the same day (owner: hats stretched, faces not looking right): attack redraws for campesino, montador, medica, exorcista use the character's own idle sprite as the IP-Adapter reference (`redo_reference: idle`) instead of the portrait close-up, plus 'head in profile facing right'. Campesino attack (seed 5101) had a stray second machete erased by hand (`post` in its metadata). Guachimán attack has a ponytail he lacks elsewhere.
- **Decisions needed:** Owner review of the 8 attack sprites (all now face right).
- **Next step:** P4-08 — start enemies one by one (see previous entry); for their attack poses set `redo_reference: idle` (portrait close-ups distort full-body redraws) and a `weapon_shape`.

## 2026-11-07 (night) — P4-08, P4-10 — Hero sprites that match the portraits; all item icons
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P4-10 review (all 64 item icons); P4-08 in-progress (8 heroes done, 15 enemies left)
- **Changed:**
  - `tools/sd_sprites.py`: portrait → IP-Adapter reference (portrait cut out on grey, cached in `tools/.sprite_cache/<id>_ref.png`); attack cell redrawn full-size (`sheet.redo_states`); per-character `seed`, `redo_seeds`, `redo_poses`, `skeletons`; `--states attack --force` reuses the cached raw sheet (~3 min); dead sprites keep only the main figure; `--try-seeds N --ref-scales ... --preview-dir` for comparisons.
  - `tools/art_manifest.json`: hero `look`s rewritten from their portraits; sprite prompts/negative kept under CLIP's 77 tokens.
  - `assets/sprites/<hero>/` for all 8 hero classes. AGENTS.md §4 + doc 11: sprites must look like the portrait (owner rule).
- **Verified:** `validate_data.py` 0 errors / 0 warnings. Each hero's sprites reviewed by eye next to the portrait. Godot tests not re-run this session (no code changes in game scripts).
- **Not verified / risks:** Owner still reviewing heroes one by one. Re-rolls landed: montador (seed 5013 + lasso attack redo 5015; leftover: hat in hand on attack, hide behind hurt), medica_josefina (seed 5051, flat boots, knee skirt), exorcista attack (processional cross). Per-character `negative_extra` exists for outfit drift (keep total under 77 CLIP tokens).
- **Decisions needed:** Owner verdict per hero sprite set.
- **Next step:** P4-08 — after owner OK on heroes, run enemies one by one: rewrite each enemy `look` in `tools/art_manifest.json` from `assets/enemies/<id>.png`, then `python tools/sd_sprites.py --only <id> --force` (humanoids ~12 min; beasts rata_de_troje, murcielago_bodega, cadejo_negro use img2img), review next to the portrait, re-roll attack with `--states attack --force` if it has a third hand / no weapon.

## 2026-11-07 (later) — Combat depth, recruiting, equipment, Godot tests
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:**
  - done: P1-02, P1-10, P1-11, P1-12
  - review: P2-03, P3-01, P3-02, P3-09, P3-10, P3-11, P4-09
  - in-progress: P1-01, P1-04, P2-01, P4-08 (sprites), P4-10 (icons)
- **Changed (owner requests, in order):**
  - Per-hero item limit per room
  - Godot 4.6.2 now runs headless in the container, plus tests under `tests/`
  - Guard action; 4 skills per class with ally/party support
  - Enemy abilities (basic + 1–3 specials, Tico names) and ailments (sangrado/veneno/aturdido)
  - Curios with key items (`data/curios.json`)
  - Recruiting at the Terminal de Buses with a roster of 8 and a party of 4; 4 new hireable classes; weekly turnover with permadeath; EBAIS healing; save v5
  - Multi-enemy squads with click-to-target
  - Equipment (25 pieces, 1 weapon / 1 armor / 2 accessories, drag-and-drop) and 8 elements with enemy affinities
  - Content rules in AGENTS.md §4, enforced by `validate_data.py`
- **Verified:** `validate_data.py` 0 errors. Godot 4.6.2 headless: `tests/smoke_expedition.gd` (3 full expeditions with squads, guard, support skills, targeting; 0 failures, no script errors), `test_guard`, `test_status`, `test_hub` (19), `test_equipment` (17) all pass.
- **Not verified / risks:** Visual layout was not seen by a human (headless only), especially the new hub columns, the hero-panel equipment row and drag-and-drop feel. Fights are long (~100 hero turns per expedition in the smoke test), so balance is needed (P5-02).
- **Art in progress:** item icons (37), then the campesino sprite **sheet** (all 6 poses in one image so outfit and weapon match). Then run `python tools/sd_sprites.py` for the other 22 characters (~10 min each on CPU; resumable).
- **Decisions needed:** none open
- **Next step:** Review the campesino sheet. If consistent, run the full sprite batch in ≤2 h chunks. Owner: play in Godot and report layout issues.

---

## 2026-11-07 — P4-05, P2-06, P3-09, P4-07/09, P4-08 — Expedition overhaul + battle sprites
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P4-05 review · P2-06 review · P3-09 review · P4-07 done (folded into P4-09) · P4-09 review · P4-08 in-progress (sprite batch running)
- **Changed:**
  - Export-safe texture loading + GDScript warning fixes (P4-05)
  - `scripts/domain/map_generator.gd` + `sotanos.json` generator block: random grid dungeons, boss (Mayordomo) in the farthest dead end. `tools/preview_map.py` mirrors it in Python for checks/previews.
  - `data/items.json` (11 Tico items), inventory/save v4 in `GameState`, Pulpería in the hub, `scripts/domain/item_effects.gd`
  - **New `scenes/expedition/expedition_screen.tscn`** replaces `expedition_map` + `combat_scene`. It holds the stage (party + enemies in place), the hero card bottom-left (follows the turn; click a hero to view), the map/inventory bottom-right (tabs, M/I keys, arrows/arrow keys/click to move), and event panels over the stage. Combat rules moved to `scripts/combat/combat_controller.gd` (logic unchanged).
  - `scripts/autoload/game_state.gd`: blank lines inside functions removed (parse tree verified identical)
  - Sprites: `tools/sd_sprites.py` now uses OpenPose skeletons (ControlNet) per state for humanoids; beasts use img2img only. Sprite style drops candlelight.
- **Verified:** `validate_data.py` 0 errors; every `.gd` parses with gdtoolkit (`gdparse`); generator rules checked over 3000 seeds in the Python mirror.
- **Not verified / risks:** **Nothing here was run in Godot** (this container can't download it). Expect small runtime errors on first run; the newest code is the expedition screen. New scripts have no `.uid` files yet; Godot creates them on open, so commit those. If every hero dies, the hub has no way to recruit (P3-02).
- **Decisions needed:** none
- **Next step:** Owner runs the game and sends any red errors from Debugger → Errors. The agent fixes them first. Then continue the sprite batch (`python tools/sd_sprites.py` resumes; see P4-08) and generate item icons (P4-10).

---

## 2026-11-07 — Owner in-game check (no task change)
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** unchanged. P4-03b/c stay `review` until the owner approves the art.
- **Verified by owner in Godot 4.7.2** (not 4.6 as the docs say; project still opens fine):
  - The hub loads, the dropdown shows only Sótanos (P2-07 works), and the new hub background shows
  - The expedition map shows the new background and icons
  - Combat shows the Espanto art and hero portraits (Tecnólogo) correctly
  - Debugger: 0 errors and 13 warnings. They are 4 harmless unused-parameter warnings plus 9 "Loaded resource as image file, this will not work on export".
- **Changed:** `docs/12-phase-plan.md`: new tasks P4-05 (export-safe texture loading + warning cleanup) and P4-06 (map icons too small at 40 px)
- **Decisions needed:** none
- **Next step:** **P4-05** is a quick win (~5 small edits) and prevents a broken export. Then **P1-02** (multi-enemy squads) in `scripts/combat/combat_scene.gd`.

---

## 2026-11-07 — P4-03c — Art fixes
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P4-03c: review
- **Changed:**
  - `tools/sd_local.py`: `--try-seeds N --preview-dir DIR` writes candidates (seed, seed+1, …) outside `assets/`. There's an optional per-asset `post` (brightness/contrast).
  - `tools/art_manifest.json`: new subjects/seeds for the 6 fixed assets; map icons get `post` brightening
  - `assets/`: segua_boss, rata_de_troje, nuboso_spectre, duende_sotano, campesino, medica_josefina, and all 6 map icons regenerated (metadata updated)
- **Verified:** `python3 tools/validate_data.py` → 0 errors. I picked each image by eye from 3 candidates (6 for rats and campesino).
- **Not verified / risks:** Not checked in Godot. Picked images were copied from previews, so their metadata timestamps are preview times; the seeds match the manifest.
- **Decisions needed:** Owner to look at the art in-game and approve or list further fixes.
- **Next step:** Start **P1-02** (multi-enemy squads): open `scripts/combat/combat_scene.gd` and replace the single `_enemy` dict with an `_enemies` array.

---

## 2026-11-07 — P2-07, P2-04 (roster), P4-03a/b — Bosque hidden, roster approved, slice art generated
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P2-07: done · P2-04: roster checkbox done (data still todo) · P4-03a: done · P4-03b: review · P2-03: portrait checkbox done
- **Changed:**
  - `scripts/autoload/game_state.gd`, `scripts/hacienda/hacienda_hub.gd`: hub picker reads `GameState.PLAYABLE_REGIONS` (Sótanos only); saves pointing at Bosque fall back to Sótanos
  - `docs/05` §2.6: approved Sótanos roster with data ids
  - `tools/sd_local.py` + `tools/art_manifest.json`: batch art generation with diffusers, model `Lykon/dreamshaper-8` (CreativeML OpenRAIL-M, commercial use OK). Runs on CPU at about 95 s per 512² image.
  - `tools/sd_export.py`, `.cursor/rules/stable-diffusion-assets.mdc`, `docs/11`: one style source (the manifest); prompts no longer name an existing game
  - `assets/`: 32 generated images with `.metadata.json` (8 portraits, 15 enemies, 6 map icons, 3 backgrounds), replacing all placeholders
  - `tools/validate_data.py`: checks the art manifest
- **Verified:** `python3 tools/validate_data.py` → 0 errors, 0 warnings. I reviewed every image by eye through contact sheets.
- **Not verified / risks:** Godot was not run (the binary download was blocked in this container), so the Bosque-hiding GDScript change and the new images are untested in-engine. Risk is low: the change is small, and the images are plain PNGs at the old paths/sizes, except map icons, which are now 128 px instead of 64 (displayed at 40 px).
- **Decisions needed:** Owner to review art (P4-03b). The known misses are listed in P4-03c.
- **Next step:** Start **P1-02** (multi-enemy squads): open `scripts/combat/combat_scene.gd` and replace the single `_enemy` dict with an `_enemies` array. Owner should also open the game once on Windows to confirm the hub still loads (P2-07 change) and to look at the new art.
- **Agent setup for art in a fresh container:** `python3 -m venv <scratch>/sdenv`, then `pip install --index-url https://download.pytorch.org/whl/cpu torch`, then `pip install diffusers transformers accelerate safetensors pillow`, then `python tools/sd_local.py --only <id>`.

---

## 2026-11-06 — P0-01 follow-up — Owner decisions recorded
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** no task status changes
- **Changed:** `docs/12-phase-plan.md` (P2-03, P2-04, P2-05 notes)
- **Verified:** `python3 tools/validate_data.py` → 0 errors (docs-only change)
- **Not verified / risks:** none (no code changed)
- **Decisions made:**
  1. Slice classes 5–8 = Guachimán Jubilado, Médica Josefina, Curandero Nicoyano, Exorcista de Barrio. ✅
  2. El Mayordomo Hundido = Sótanos final boss, fought at objective node `n9`. ✅
- **Decisions needed:**
  1. Bosque region: keep in slice, hide, or debug-only? (P2-07, still open)
  2. Per-region enemy lists don't exist in the docs. Only families (`05` §2) and bosses (§3) do. P2-04 now starts by drafting the Sótanos roster for owner sign-off.
- **Next step:** Unchanged. Start **P1-02** (multi-enemy squads) in `scripts/combat/combat_scene.gd`, or **P1-01** first if Godot is available.

## 2026-11-06 — P0-01 — Handoff protocol + agent-sized phase plan
- **Agent / branch:** Claude Code (cloud) / `betomm/sleepy-ramanujan-78dwh9`
- **Status after session:** P0-01: done
- **Changed:**
  - `AGENTS.md` (+ `CLAUDE.md` import, `.cursor/rules/agent-handoff.mdc`): start/work/end-of-session rules
  - `docs/12-phase-plan.md`: status snapshot plus phases P0–P5 with task IDs, deps, specs, acceptance
  - `docs/HANDOFF.md`: this log
  - `tools/validate_data.py`: JSON cross-reference and reachability checks; warns on PNGs without SD metadata
  - `docs/README.md`, `README.md`: links
- **Verified:** `python3 tools/validate_data.py` → 0 errors, 19 warnings (all placeholder PNGs lack `.metadata.json`)
- **Not verified / risks:** No Godot in this container, so the game was not launched. No game code was changed.
- **Decisions needed:**
  1. Bosque region: keep in slice, hide, or debug-only? (P2-07)
  2. Classes 5–8 for the slice: the proposal in P2-03 is Guachimán, Médica Josefina, Curandero Nicoyano, Exorcista. OK?
  3. The Mayordomo Hundido is a regular fight at Sótanos `n7`, but `05` makes him the Sótanos apex boss. P2-05 assumes the doc wins.
- **Next step:** Start **P1-02** (multi-enemy squads). Open `scripts/combat/combat_scene.gd` and replace the single `_enemy` dict with an `_enemies` array. Do **P1-01** first instead if the session has Godot available, because tests make every later task safer.
