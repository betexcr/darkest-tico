# Phase Plan (agent-executable)

This is the working backlog. [06-production-roadmap.md](06-production-roadmap.md) is the strategic roadmap, written for a 9–20 person studio. This file breaks it into tasks that **one agent can finish in one session**. Protocol for claiming and handing off: [../AGENTS.md](../AGENTS.md).

**Current phase: P2. Vertical slice content (Sótanos complete).** (Phase 1 signed off by the owner 2026-11-17.)

Task format: `ID · Size (S ≈ <1 session, M ≈ 1 session, L ≈ 2+ sessions; split L before starting)`. Every task lists **Spec** (docs to read), **Files** (likely touched), and **Done when** (acceptance checkboxes).

---

## Status snapshot (2026-11-06)

What exists in the single commit `6e515c6` (2026-04-10):

| Area | State |
|---|---|
| Design docs 01–09, 11 | Complete GDD v1 (≈1,300 lines) |
| Hub | Colones/week, roster view, 3 actions: rations, lantern fuel, Iglesia "misa rápida". Region picker. |
| Expedition | Hand-authored node graphs for 2 regions (Sótanos 10 nodes, Bosque 8). Light/food, low-light stress, trap/curio/camp/objective with 2 hard-coded choices each, flee. |
| Combat | 4 heroes vs **1** enemy, initiative per round, hit/crit/damage, Al Borde + death save, stress 0–200 with Quebranto (3 afflictions) / Virtud (2). **No ranks, no status effects, no multi-enemy squads.** |
| Content | 4 heroes, 5 skills, 6 enemies (incl. Segua boss), 20 placeholder PNGs (none have SD metadata). |
| Save | `user://save.json` v3: colones, week, party. Mid-mission not saved. |
| Tooling | `tools/sd_export.py`, placeholder generators, `tools/validate_data.py` (new). |
| Tests / telemetry / audio | None. |

Against the roadmap: **Phase 1 (preproduction)** has its docs done but its exit criteria are not met. Ranks are not prototyped, there's no combat sim sheet, and the paper playtest has not run. **Phase 2 (vertical slice)** is about 35% done: the loop runs end to end, but it has 4 of 8 classes, 3 of 9 buildings, and roughly 8 of 30–40 events.

---

## P0 — Handoff infrastructure ✅

### P0-01 · S · Agent rules, handoff log, phase plan
- Status: `done`
- Files: `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/agent-handoff.mdc`, `docs/HANDOFF.md`, `docs/12-phase-plan.md`, `tools/validate_data.py`
- Done when:
  - [x] Any agent can find what to do next from `docs/HANDOFF.md` alone
  - [x] Data validator runs without Godot

### P0-02 · S · Move the project to Godot 4.7 (owner's install is 4.7.2)
- Status: `done` (Claude Code, `main`, 2026-11-11)
- Files: `project.godot`, `.cursor/rules/godot-runtime.mdc`, `AGENTS.md`, `README.md`, `launch-editor.bat`
- Done when:
  - [x] `config/features` says 4.7; runtime rule, README and launcher point at `C:\Godot\Godot_v4.7.2-stable_win64.exe`
  - [x] All 9 test scripts pass on 4.7.2 headless
  - [x] `TooltipStyler` still restyles real tooltips on 4.7.2 (`tools/screens/tooltip_screenshot.gd`)

---

## P1 — Close preproduction gaps (combat core)

Goal: meet roadmap Phase 1 exit criteria. The combat prototype must validate the rank system, the stress breakpoints, and short-mission pacing.

### P1-10 · S · Guard action (owner request 2026-11-07)
- Status: `done`
- Every hero turn offers **Guardia**: half physical damage (rounded up, min 1) until that hero's next turn; shown as "En guardia". All current enemy attacks are physical. `combat_controller.gd` (`guard()`, `_apply_damage_to_hero(..., physical)`), test `tests/test_guard.gd`.

### P1-11 · S · Four skills per class, with ally/party support (owner request 2026-11-07)
- Status: `done`
- +2 skills per existing class (doc 03 names). Skill `target`: enemy | self | ally | party. **Rule: every class has at least one ally or party skill** (checked by `tools/validate_data.py`). Ally target = hero clicked on the stage during the turn (default the acting hero). Stun/guard/block effects from doc 03 wait for P1-04.

### P1-12 · M · Enemy abilities + ailments (owner request 2026-11-07)
- Status: `done`
- Every enemy: 1 basic attack + 1–3 specials with Tico names (42 abilities across 15 enemies, `data/enemies.json`), chosen by weight. Magical attacks ignore Guard; the Mayordomo's *Golpe al escudo* ignores Guard too. Ailments `sangrado`, `veneno`, `aturdido` (`scripts/domain/status_effects.gd`) tick at the start of the unit's turn and clear after the fight; the venda cures bleeding, the ruda cures poison. Some specials drain light or steal colones. Rules in AGENTS.md §4 + doc 05 §2.7, enforced by the validator. Tests: `tests/test_status.gd`.

### P1-13 · S · Combat feedback (owner request 2026-11-08)
- Status: `review` (needs a human look in the running game)
- Floating numbers over the fighter that was hit: red `-N` damage, yellow `¡-N!` crits, green `+N` heals, purple `±N estrés`, grey `Falla` / `Esquiva`; a white-then-red hit flash with a shake. Ailments (sangrado, veneno, aturdido) and Guard are icons above the fighter with turns left and a tooltip (`res://assets/status/<id>.png`, coloured letter badge until the art exists). Code: `scripts/combat/battle_unit.gd` (`float_text`, `_refresh_status_icons`), hooks in `combat_controller.gd`. Test: `tests/test_feedback.gd`.
- Battle stage mirrored the same day: party on the right facing left, enemies on the left (AGENTS.md §4).

### P1-01 · M · Headless test harness
- Status: `done` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-22) · Depends: —
- Spec: `01` §2–3
- Files: `tests/run_tests.gd` (new, `extends SceneTree`), `tests/test_*.gd`, `AGENTS.md` (add command)
- Done when:
  - [x] `godot --headless --path . -s tests/run_tests.gd` runs all tests and exits non-zero on failure (each test in its own process; a `SCRIPT ERROR` also fails it; `--only` / `--skip` / `--verbose`)
  - [x] Tests cover `CombatResolver` (hit clamp, crit cap, death save) and `StressSystem` (resolve at 100, Colapso at 200, Virtud reset): `tests/test_rules.gd`, thresholds read from balance.json
  - [x] Command added to AGENTS.md §3 verify step

### P1-02 · M · Multi-enemy squads (1–4 enemies)
- Status: `done` (2026-11-07) · Generator gives rooms `enemy_ids` squads (`squad_size` [1,3]; elite + escorts; boss + `boss_escort` 2 Sirvientes ahogados). Squad HP scaled by `SQUAD_HP_SCALE`. Every enemy takes turns; click an enemy to target it (default front). Smoke test fights squads of 3.
- Spec: `01` §2.1–2.2
- Files: `scripts/combat/combat_scene.gd`, `scenes/combat/combat_scene.tscn`, `scripts/autoload/game_state.gd` (`build_combat_context_for_node`), `data/regions/*.json`, `tools/validate_data.py`
- Done when:
  - [x] Region nodes accept `enemy_ids: [..]` (keep `enemy_id` as a 1-element fallback)
  - [x] Combat shows N enemies, each with HP and initiative; heroes pick a target
  - [x] Victory = all enemies dead
  - [ ] Validator checks hand-authored `enemy_ids` (generated squads use the pools, which are checked)

### P1-03 · L→ split · Battlefield ranks 1–4
- Split 2026-11-11 (owner: formation + a Move action first, push/pull later) into P1-03a and P1-03b.

### P1-03a · M · Formation: positions 1–4, rank-limited skills, collapse, "Moverse"
- Status: `review` (Claude Code, `main`, 2026-11-11; owner to play a few fights and check balance) · Depends: P1-02
- Spec: `01` §2.1, `03` "Position Notation", `05` §2.6 (enemy ranks)
- Files: `data/skills.json` (`use_ranks`, `target_ranks`), `data/heroes.json` (`ranks`), `data/enemies.json` (`ranks`, skill `target_ranks`), `scripts/domain/formation.gd` (new, pure), `scripts/combat/combat_controller.gd`, `scripts/expedition/expedition_screen.gd`, `scripts/ui/skill_button.gd`, `scripts/ui/skill_icon.gd`, `scripts/autoload/game_state.gd` (squad order), `scripts/hacienda/hacienda_hub.gd` (position hints), `tools/validate_data.py`, `tests/test_formation.gd`, `tests/smoke_expedition.gd`
- Done when:
  - [x] Each side has positions 1–4; skills disabled when the user's or target's position is invalid; enemy AI follows the same limits
  - [x] Dead units collapse forward (data and stage)
  - [x] "Moverse": swap with an adjacent hero, spends the turn; enemies with nothing in reach "se reacomodan"
  - [x] Hub lets the player order the party (↑/↓, since P3-01); now also hints each class's positions
  - [x] Unit tests (`tests/test_formation.gd`)

### P1-03b · M · Push, pull and shuffle effects
- Status: `review` (Claude Code, `main`, 2026-11-12; owner to try Retén / Patada and the Duende in a fight) · Depends: P1-03a
- Spec: `03` (Retén "pull enemy forward", Patada de Corral "push and stun chance"), `01` §2.5 (Control: stun, pull, push, root)
- Done when: [x] skills can push/pull enemies and heroes by N positions; [x] enemy skills that shuffle the party; [x] a status that stops moving (root: Amarrado) and its resist (Empujones); [x] fix the formation between fights (hero card)

### P1-04 · M · Status effect engine
- Status: `review` (all in, tested headless; needs a human playtest) · Depends: P1-02
- Owner 2026-11-08: every Darkest Dungeon status effect with Tico names. Definitions `data/statuses.json`; rules `scripts/domain/status_effects.gd`; combat hooks in `scripts/combat/combat_controller.gd`; icons/tooltips in `battle_unit.gd`. Effects: Sangrado, Envenenado, Atarantado → Espabilado, Salado, Fichado, Susto, Chiva, Encarrerado, Al cuido / Cuidando, Respondón, Sobado, Santiguado, Agazapado, Al Borde, Convaleciente. Stacking per application, 3-turn default, crit DoTs 5 turns, `status_resist` on enemies. Hero skills, enemy specials and two items (té de tilo, agua bendita) use them. Tests: `tests/test_status.gd` (50 checks).
- Done when:
  - [x] Supports bleed, stun, mark, guard at minimum; durations tick per round
  - [x] Initiative includes status speed changes; tie-breakers speed → resolve → random
  - [x] Status shown on unit UI (icons + tooltips)
  - [ ] Move / Shuffle (needs formation ranks, P1-03)
  - [ ] Art for the new status icons (letter badges until then)
### P1-05 · S · Spec-accurate Al Borde and crit stress
- Status: `review` (Claude Code, `main`, 2026-11-11; owner to feel the new death odds and crits in a few fights) · Depends: —
- Spec: `01` §2.3–2.4, §3.4. Owner 2026-11-11: surviving the death roll stays Al Borde at 0 PV; DD-style crit stress (hero crit relieves the party, enemy crits shock the hero hit).
- Files: `scripts/domain/combat_resolver.gd`, `scripts/combat/combat_controller.gd`, `scripts/domain/stress_system.gd`
- Done when:
  - [x] Death save chance drops for each prior Al Borde check in the same mission and for high stress
  - [x] Crits apply "stress shock" to the target side
  - [x] Damage formula includes `atkMods` / defense multipliers (0 by default)

### P1-06 · S · Balance constants to data
- Status: `review` (Claude Code, `main`, 2026-11-12) · Depends: P1-05. Owner 2026-11-12: also move the tunable limits (roster, inventory, recruits, graveyard); party size 4 stays in code.
- Spec: `04`, roadmap §8 item 1
- Files: `data/balance.json` (new), `scripts/domain/*.gd`, `scripts/autoload/game_state.gd`
- Done when:
  - [x] Hit band, crit cap/multiplier, death save base/decay, stress thresholds, shop prices are read from `data/balance.json`
  - [x] No magic balance numbers left in `scripts/domain/` (enforced by `tools/validate_data.py`)

### P1-07 · M · Combat Monte Carlo sim
- Status: `done` (Claude Code, `main`, 2026-11-12) · Depends: P1-06
- Spec: `04`, `06` Phase 1 "combat simulation sheet"
- Files: `tools/sim_combat.gd` (new). It is a headless Godot script, not the planned Python mirror. It runs the real `combat_controller.gd` (new `instant` flag) with stub units, so the rules can't drift. Options: `--chain`, `--policy`, `--set` (Balance overrides).
- Done when:
  - [x] Prints win rate, average turns, and stress delta per party-vs-node over N=10k runs
  - [x] Results for Sótanos written to `docs/10-implementation-notes.md`

### P1-08 · S · Technical architecture doc
- Status: `done` · Depends: P1-02, P1-04
- Spec: `06` Phase 1 deliverables
- Files: `docs/13-architecture.md` (new), `docs/README.md`
- Done when:
  - [x] Documents save schema + versioning, encounter flow (hub → map → combat → map), status engine, data file schemas (`docs/13-architecture.md`, also covers the map generator per doc 06)

### P1-09 · S · Paper/headless playtest + Phase 1 sign-off
- Status: `done` (owner signed off Phase 1 on 2026-11-17) · Depends: P1-03, P1-04, P1-07
- Spec: `09`, `06` Phase 1 exit criteria
- Files: `docs/09-paper-prototype-playtest.md` (notes section)
- Done when:
  - [x] One recorded playtest (human or sim-based) with notes (`tools/playtest_campaign.gd`, 48 expeditions; doc 09 §5, raw output in `docs/playtests/`)
  - [x] Owner marks Phase 1 exit criteria met → set **Current phase** to P2 (owner 2026-11-17)

---

## P2 — Vertical slice content (Sótanos complete)

Goal: roadmap Phase 2 scope. 1 region, 8 classes, 1 apex boss + 1 mini-boss, 30–40 events.

### P2-01 · M · Data-driven events (traps/curios/camp)
- Status: `review` (Claude Code, `main`, 2026-11-12; owner to try the new trap choices) · Depends: P1-06
- Curios: `data/curios.json` (key items, blind outcome tables). Traps: `data/traps.json` + `scripts/domain/trap_rules.gd` (DD disarm: best trampa + Luz − difficulty; "Pasar con cuidado" costs Luz). Camp: `data/camp_skills.json` (meals, respite, ambush, no-firewood relief). Curios and traps share one outcome vocabulary (`GameState.apply_event_outcome`), checked by the validator. The old "Con cuidado / A la rápida" trap was replaced on purpose (owner 2026-11-12, DD-style), so the old behaviour is not kept.
- Spec: `07`, `01` §4
- Files: `data/traps.json` (new), `scripts/domain/trap_rules.gd` (new), `scripts/expedition/expedition_screen.gd`, `scripts/domain/map_generator.gd`, `tools/validate_data.py`
- Done when:
  - [x] Trap/curio/camp choices and outcomes come from JSON (no hard-coded `_trap_fast`/`_curio_touch` etc.)
  - [x] Nodes reference `trap_id` / `curio_id` (generator pools per region); validator checks references
  - [x] ~~Existing behavior preserved as the first entries~~ replaced by the DD-style traps (owner 2026-11-12)
  - [ ] `humo_infernal` (doc 07's mid-combat smoke) — needs combat environment hooks; later

### P2-02 · M · 30–40 Sótanos event variants
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-16): 36 events built and tested headless; owner to read the Spanish text and play a few rooms · Depends: P2-01
- Spec: `07`, `05` §1.1, `08` (tone)
- Files: `data/curios.json` (15 curios + 7 choice events), `data/traps.json` (5 traps), `data/regions/sotanos.json` (pools; the region pool is the tag, there is no separate `events.json`), `scripts/autoload/game_state.gd` (`curio_options`, `pick_curio_option`, `curio_can_leave`; outcome keys `light`, `stress_random`), `scripts/expedition/expedition_screen.gd` (`_open_curio`), `tools/validate_data.py`, `tests/test_expedition_systems.gd`
- Done when:
  - [x] ≥30 events tagged for `sotanos` (36), Spanish text, tone-reviewed against `08` by the agent (owner read pending)
- Follow-up: P2-10 (event conditions: after combat, low light).

### P2-10 · S · Conditions for choice events
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17) · Depends: P2-02
- Files: `data/curios.json` (`requires`, `fallback`, `missing_text`), `scripts/autoload/game_state.gd` (`rooms_since_fight`, `note_fight_won`, `curio_ready`, `room_curio`), `scripts/expedition/expedition_screen.gd` (`_open_curio`, victory), `tools/validate_data.py`, `tests/test_expedition_systems.gd`
- Spec: `07` §5 (Condition column)
- Done when: [x] Choice events can require a situation when the room is entered (`mercado_clandestino` after a fight, `vision_del_abuelo` at Luz ≤ 50); otherwise a fallback curio is used

### P2-11 · M · Retreat from a fight (found in P5-02)
- Status: `cut — done as P5-04 (Retirada) on betomm/happy-faraday-5yrmcr, merged 2026-11-17` · Depends: —
- Spec: `01` §5.3 (failure/retreat); Darkest Dungeon's combat retreat
- Why: in the P5-02 bot runs most deaths came from full wipes (16 of 25 in 48 expeditions). Once a fight turns there is no way out, so the deaths target (1 per 5–8 missions, doc 04 §4) can't be reached by numbers alone.
- Done when: [ ] a "Retirarse" combat action (chance by position/speed, failure costs the turn) that ends the expedition as a retreat; [ ] the campaign bot uses it when 2 heroes are Al Borde; [ ] re-measure deaths with `tools/playtest_campaign.gd -- --telemetry`

### P2-03 · M · Classes 5–8
- Status: `review` (done 2026-11-07 without ranks: Guachimán, Médica Josefina, Curandero Nicoyano, Exorcista in `heroes.json`, 4 skills each incl. ally/party support, guard-granting, cures and stun; hireable at the terminal. Rank constraints added in P1-03a) · Depends: P1-03, P1-04
- Spec: `03`. **Owner confirmed 2026-11-06:** classes 3 Guachimán Jubilado, 5 Médica Josefina, 6 Curandero Nicoyano, 9 Exorcista de Barrio.
- Files: `data/heroes.json`, `data/skills.json`, `assets/portraits/`
- Done when:
  - [x] 8 heroes, each with 4 skills
  - [ ] Rank constraints (P1-03)
  - [x] Portraits generated with SD metadata (`assets/portraits/{guachiman,medica_josefina,curandero,exorcista}.png`; hero ids should match these names)

### P2-04 · M · Sótanos enemy roster to ~12 units
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): every doc 05 §2.6 gimmick built and tested headless; owner to play a few fights · Depends: P1-03, P1-04
- Spec: `05` §1.1, §2
- Files: `data/enemies.json` (gimmick fields, Embargo, Bendición torcida, Vigía mark + reinforce), `data/statuses.json` (Embargado), `data/regions/sotanos.json` (`squads`, `squad_template_pct`), `scripts/combat/combat_controller.gd` (gimmicks, `spawn_enemy`, `enemy_spawner`), `scripts/autoload/game_state.gd` (`make_enemy`, `expand_packs`), `scripts/domain/map_generator.gd` (`_template_squad`), `scripts/domain/item_effects.gd` (Embargado), `scripts/expedition/expedition_screen.gd` (`_spawn_enemy_unit`), `tools/sim_combat.gd`, `tools/validate_data.py`, `tests/test_enemies.gd`, `tests/test_formation.gd`
- Done when:
  - [x] Roster spec approved by owner 2026-11-06: `05` §2.6 (11 regulars incl. summon, Cadejo mini-boss, Mayordomo boss). Art for all of them already exists in `assets/enemies/`
  - [x] ≥12 Sótanos enemies with skills, ranks, statuses (13, each with its doc 05 gimmick); 3+ mixed squads used in the map (4 authored squads, 50% of regular fights)

### P2-05 · M · Bosses: Mayordomo Hundido (apex) + 1 mini-boss
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): built and tested headless; owner to play the Mayordomo and meet the Cadejo in a Veterano run · Depends: P2-04
- Spec: `05` §3.1–3.2 (Mayordomo: summon servants, darkness pulses, anti-guard)
- Files: `data/enemies.json` (`summon`, `cycle`, `vs_guard_pct`, `flee_after`), `data/regions/sotanos.json` (`generator.roaming`; Cadejo out of the elite pool), `scripts/combat/combat_controller.gd` (`_boss_round_start`, cycle, anti-guard), `scripts/autoload/game_state.gd` (roaming: `_place_roaming`, `roaming_tick`, `build_roaming_context`, `finish_roaming`), `scripts/expedition/expedition_screen.gd` (roaming encounter + bounty), `scripts/expedition/map_view.gd` (red mark + tooltip), `tools/sim_policy.gd` (steps back into position), `tools/validate_data.py`, `tests/test_enemies.gd`
- Done when:
  - [x] **Owner confirmed 2026-11-06:** Mayordomo is the Sótanos final boss: the boss room of every generated map (the old static `n7`/`n9` layout is replaced by the P2-06 generator), with his 3 mechanics (servants every 3 rounds, max 2 per fight; Pulso de oscuridad every 4th round; Golpe al escudo +50% on guarding heroes)
  - [x] One roaming mini-boss with a spawn rule: Cadejo Negro, 50% Veterano / 75% Campeón, moves every 3 party moves, flees after 4 rounds, bounty when killed

### P2-06 · M · Random grid dungeon generator (owner spec 2026-11-07)
- Status: `review` (owner: play a few runs) · Depends: —
- Spec: owner request + `01` §4.2–4.3, `07`. Rooms sit on a grid and connect up/down/left/right. Branching is random: some rooms have one exit, others several. The **last room is always the region boss** (Sótanos: El Mayordomo Hundido), placed farthest from the entrance.
- Files: `scripts/domain/map_generator.gd` (new, pure), `data/regions/sotanos.json` (`generator` block), `scripts/autoload/game_state.gd`, `scripts/domain/expedition_loader.gd` (undirected edges)
- Done when:
  - [x] Seeded generation; start → boss always reachable; boss room = farthest dead end, ≥5 rooms away (`python3 tools/preview_map.py --check 3000`: 0 problems)
  - [x] Room types weighted from region data (combat, elite, trap, curio, camp, empty); one camp mid-way
  - [x] Fog: only visited rooms and their neighbors are drawn; boss room always marked
  - [x] Hand-authored region files (Bosque) still load (directed edges unchanged)

### P2-07 · S · Bosque: decide slice status
- Status: `done`
- Notes: **Owner decision 2026-11-06: Bosque moves to the Alpha phase.** Hidden from the hub picker via `GameState.PLAYABLE_REGIONS`; data and art kept. Old saves pointing at Bosque fall back to Sótanos. Re-enable in Alpha by adding it back to `PLAYABLE_REGIONS`.
- Done when:
  - [x] Decision recorded in HANDOFF; picker updated accordingly

### P2-08 · S · Each class has its own basic attack (owner request 2026-11-11)
- Status: `review` (Claude Code, `main`, 2026-11-11; owner to try the three new attacks in a fight) · Depends: —
- Spec: owner "I want each class to have their own basic attack"; AGENTS.md §4 (Tico names that fit the class); weapons from `tools/art_manifest.json` sprite entries
- Files: `data/skills.json`, `data/heroes.json`, `scripts/ui/skill_icon.gd` (glyphs), `scripts/autoload/game_state.gd` (save v9: loadouts follow the class, ranks carried over), `tools/validate_data.py` (no skill shared between classes), `tests/test_progression.gd`
- Done when: [x] Abuela, Tecnólogo and Montador no longer use Machetazo (Cucharonazo, Corrientazo, Mecatazo); [x] no skill id is shared by two classes, and every class starts with an attack (validator); [x] old saves swap the skill and keep its rank (save v9)

---

## P3 — Hacienda baseline (campaign loop)

### P2-09 · M · Curios per doc 07 + item and camp fixes
- Status: `review` (Claude Code, `main`, 2026-11-12; owner to try the new bad outcomes) · Depends: P2-01
- Spec: `07` §3, §6
- Files: `data/curios.json`, `scripts/autoload/game_state.gd` (`apply_event_outcome`), `scripts/domain/camping_system.gd`, `scripts/combat/combat_controller.gd`, `scripts/expedition/expedition_screen.gd`
- Done when:
  - [x] Bad blind outcomes per doc 07: Maldición del altar (curse), the caja's ambush (mimic), Susto from the pozo, Fiebre del árbol (disease stand-in), the radio's noise ambush; Limpia de ruda buff with the key item
  - [x] Event curses/blessings live with the camp buffs (counted down per fight), shown red/gold with their source
  - [x] Thrown items respect Santiguado; camp ambush gets doc 07's exhausted +4%
  - [ ] Real diseases (P3-06 Clínica) replace the Fiebre stand-in

### P3-01 · M · Weekly tick + roster lifecycle
- Status: `review` (done 2026-11-07: `GameState.end_of_expedition_week()` — +1 week after every expedition, fallen heroes removed for good, Al Borde cleared, recruits rotate; roster up to 8, party of 4 chosen and ordered in the hub; save v5 with v4 migration; `tests/test_hub.gd`) · Depends: —
- Spec: `02` §1, §12
- Files: `scripts/autoload/game_state.gd`, `scripts/hacienda/hacienda_hub.gd`
- Done when:
  - [ ] Single `advance_week()` does the recruit refresh, market rotation, and recovery resolution (today `week += 1` is scattered in 2 places)
  - [ ] Roster > 4 heroes; choose 4 for a mission; dead heroes leave the roster

### P3-02 · M · Terminal de Buses (recruitment)
- Status: `review` (done 2026-11-07: 3 weekly candidates from all 8 classes with Tico names per class, `hire_cost` per class, roster cap 8) · Depends: P3-01, P2-03
- Spec: `02` §3
- Done when: [ ] Weekly recruit pool, hire cost, roster cap

### P3-03 · M · Iglesia Vieja + Cantina (stress duality)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-16): built and tested headless; owner to play-test prices, relief and side-effect odds · Depends: P3-01
- Spec: `02` §7
- Files: `data/hub_activities.json`, `scripts/domain/hub_activities.gd`, `scripts/autoload/game_state.gd` (`send_to_activity`, `cancel_activity`, `_resolve_hub_activities`, party lock, save v10), `scripts/hacienda/hacienda_hub.gd` (panel under the misa button, busy tag on the roster), `scripts/domain/town_events.gd` (`cantina` service), `tools/validate_data.py`, `tests/test_hub_activities.gd`, `tools/screens/relief_screenshot.gd`
- Done when: [x] Both buildings with activities, slots, and side effects; [x] heroes are busy for the week
- Follow-ups: P3-18 (Iglesia/Cantina upgrade tracks).

### P3-04 · M · Casa Comunal (skills) + hero XP/resolve level
- Status: `review` (Claude Code, `main`, 2026-11-11): everything built and tested headless; owner to play-test ranks and balance · Depends: P3-01
- Spec: `02` §4, `04`, `01` §6.1, §6.3
- Files: `data/progression.json` (`skill_ranks`), `scripts/domain/resolve_system.gd`, `scripts/domain/skill_ranks.gd`, `scripts/autoload/game_state.gd` (difficulty, under-level penalty, `complete_mission`, `hero_skill`, `buy_skill_rank`, save v8), `scripts/hacienda/hacienda_hub.gd` (difficulty picker, level/XP per hero, Casa Comunal row), `scripts/ui/skill_button.gd` (rank pips, `body_for`), `tests/test_progression.gd`, `tools/screens/skills_screenshot.gd`
- Done when: [x] Heroes gain resolve XP per mission; [x] levels 0–6 add resistances; [x] difficulty gating (refuse / under-leveled penalty); [x] skill ranks purchasable; [x] per-region level on top of the picker (owner 2026-11-08, Sótanos easiest)
- Follow-ups: P3-16 (building upgrade tracks), P3-17 (skill unlocks).

### P3-05 · L→ split · Taller (equipment) + Feria Nocturna (trinkets)
- Status: split into P3-05a–d (owner 2026-11-20: "move accessories to the Feria, split and start it"). The Taller already sells all equipment (P3-11, P4-18); what was left is the Feria and the Taller's progression.

### P3-05a · M · Feria Nocturna: weekly trinket stall (accessories move off the Taller)
- Status: `review` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-21; owner to play the hub and check the stand-in art) · Depends: P4-18
- Spec: `02` §8; owner 2026-11-20: accessories are sold (and bought back) at the Feria, no longer at the Taller
- Files: `GameState` (`shop_of` → `feria`, weekly stock, save), `data/balance.json` (`feria.*`), `data/town.json` (+ stand-in art), `data/town_events.json` (closures `feria_compra/_venta`, artesanía discount), `scripts/domain/town_events.gd`, `hacienda_hub.gd/.tscn` (page `feria`), `tools/playtest_campaign.gd`, validator, tests, `AGENTS.md` §4, doc 02
- Done when: [x] accessories are sold only at the Feria, which buys them back at half price; the Taller keeps weapons and armor; [x] the Feria shows a few accessories each week (count in balance.json), rerolled every week and saved (save v16); [x] town building (stand-in art) + page with the equipment fold; per-shop closures, used by *Aguacero de octubre* and *Huelga de transportistas* (owner 2026-11-21); [x] owner: 6 a week, one of each; [x] the playtest bot still buys accessories; [x] tests; [ ] owner playtest

### P3-05b · S · Feria Nocturna upgrade tracks + cursed trinkets
- Status: `review` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-21; owner to read the curse names and try the upgrades) · Depends: P3-05a, P3-16 (building-upgrade system)
- Spec: `02` §8 (Tamaño de Puestos: more trinkets per week; Cadena de Comerciantes: lower prices; small chance of a cursed trinket with a strong upside)
- Files: `data/upgrades.json` (`feria`), `data/items.json` (5 `cursed`), `data/balance.json` (`feria.cursed_chance`), `GameState` (`refresh_feria`, `feria_stock_size`, `_top_up_feria`, `is_cursed`, Feria price discount, no curses in curio loot / gifts), `scripts/domain/feria.gd`, `building_upgrades.gd` (`extra_stock` text), `hacienda_hub.gd` (Mejoras on the Feria page), `tooltip_card.gd` + item card (curse, weakness, lower resist in red), `assets/items/` (5 tinted stand-in icons), `tools/art_manifest.json`, `tools/playtest_campaign.gd`, validator, `test_upgrades`, `test_hub`
- Done when: [x] both tracks in `data/upgrades.json`; [x] 5 cursed accessories (a strong bonus and a real cost, Tico names per doc 08) that only the Feria offers, at a small weekly chance (0.25); [ ] owner reads the names and plays; [ ] real icons (owner's machine)

### P3-05c · S · Feria Nocturna town art + repaint
- Status: `review` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-21; generated on CPU in the cloud container; owner to look at the town and the icons) · Depends: P3-05a
- Done when: [x] `town_feria` in `tools/art_manifest.json` (`cutout`), generated with `tools/sd_local.py` + `tools/sd_cutout.py`; [x] the town repainted with `tools/town_paint.py` (seed 5300, strength 0.7; Cantina/Guardabosques split redone); [x] the stand-in from P3-05a replaced; [x] (added) real icons for the five cursed trinkets; [ ] owner look

### P3-05d · M · Taller upgrade tracks + gear tiers
- Status: `review` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-21; owner to try Afilar / Reforzar and confirm the lower prices) · Depends: P3-16
- Spec: `02` §5 (Forja de Machetes, Chapería de Armaduras, Horno Eficiente; equipment ranks capped by building tier), `04` §3.4 (weapon / armor rank costs)
- Files: `scripts/domain/gear_ranks.gd` (new), `data/balance.json` (`taller.*`), `data/upgrades.json` (`taller`), `GameState` (`gear_rank_cap/cost/block_reason`, `buy_gear_rank`, `recompute_stats`, save v17), `building_upgrades.gd` (texts), `hacienda_hub.gd` (rank rows in the Taller fold, Mejoras step aside while it is open), `tools/playtest_campaign.gd`, validator, `test_upgrades`, `tools/screens/feria_screenshot.gd` (`taller_ranks.png`), AGENTS.md, docs 02 / 04
- Done when: [x] weapons and armor have ranks 1–5 (DD blacksmith, doc 04 §3.4: per hero slot, kept across items), the higher ranks unlocked by Taller upgrades (Reliquias + colones); [x] the three tracks in `data/upgrades.json`; [x] the playtest bot buys them; balance checked against the P5-11 baseline (12 seeds: Veterano 75%, Campeón 60%, deaths 0.14, 34 of 36 solvent; `docs/playtests/2026-11-21-p5-11.md`); [ ] owner: prices 600/1300/2200/3500 instead of doc 04's 900/1900/3400/5600

### P3-05e · M · Taller weekly stock + many more weapons and armors (owner 2026-11-22)
- Status: `review` (Claude Code, `betomm/upbeat-einstein-xoe2dl`, 2026-11-22; owner to play the hub over a few weeks and read the new names) · Depends: P3-05a, P3-05d
- Owner: "make taller equipment randomized per week too, and add much more possible equipments weapons and armour".
- Files: `data/items.json` (+27 weapons, +26 armors: 37 and 36 in all), `data/balance.json` (`taller.stock_weapons/stock_armor/cheap_price/pricey_min_weight/full_stock_week`), `scripts/domain/feria.gd` (the stall draw takes a balance `section`), `GameState` (`taller_stock`, `refresh_taller`, buy block + removal, save v18), `hacienda_hub.gd` (Taller grid shows only this week's stock), `tools/art_manifest.json` + `assets/items/` (53 icons), validator, `test_hub`, `test_town_events`, `test_save_migration`, `tests/fixtures/save_v17.json`
- Done when: [x] each week the Taller brings 6 weapons and 6 armors, one of each, dearer pieces rarer early (same draw as the Feria); a bought piece is gone until the next week; selling to the Taller doesn't restock it; [x] 53 new Tico weapons and armors (prices 300–1800, elements, on-hit statuses, element and status resistances); [x] icons; [x] save v18 + v17 fixture; [x] *Bodega de Hierros* Taller upgrade (owner 2026-11-23): +1/+2/+3 weapons and armors a week, arriving at once when bought (`extra_gear_stock`, `test_upgrades`); [ ] owner: names / prices / stock size feel right; balance pass with the playtest bot (the dearest new pieces are stronger than the old ones)

### P3-06 · M · Clínica de Espantos + quirks
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): built and tested headless; owner to read the quirk names and try the Clínica · Depends: P3-01
- Spec: `02` §6, `01` §3
- Files: `data/quirks.json` (new), `data/balance.json` (`quirks`), `scripts/domain/quirks.gd` (new), `scripts/domain/status_effects.gd` (`stat`), `scripts/autoload/game_state.gd` (`_roll_expedition_quirks`, `clinic_options`, `clinic_treat`, recruits, refusals, save v12), `scripts/hacienda/hacienda_hub.gd` (Clínica button + card, roster tooltip), `scripts/domain/town_events.gd` (`clinica` service), `tools/validate_data.py`, `tests/test_quirks.gd` (new), `tests/test_hub_activities.gd`, `tools/screens/clinic_screenshot.gd` (new)
- Done when: [x] Positive/negative quirks gained on missions (plus diseases); [x] treatment in Clínica (remove negatives, lock/remove positives, cure diseases; doc 04 §3.5 prices; one of each per week)
- Note (owner 2026-11-16): quirks may lock a hero out of an Iglesia/Cantina activity or tie them to one (DD "won't go to the church" / "only drinks"). Quebrantos never block activities: activities are how a Quebranto is cured.

### P3-19 · S · Clínica treatments keep the hero home for the week (owner 2026-11-17)
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17) · Depends: P3-06
- Files: `scripts/autoload/game_state.gd` (`in_clinic`, `hero_busy`, `busy_place`, `clinic_options`, `clinic_treat`), `scripts/hacienda/hacienda_hub.gd`, `tools/playtest_campaign.gd`, `tests/test_quirks.gd`
- Spec: `02` §6; owner answer to the P3-06 question ("like the Iglesia and Cantina, the Darkest Dungeon way")
- Done when: [x] a treated hero leaves the cuadrilla and can't rejoin or book the Iglesia/Cantina until the week ends; a hero already booked elsewhere can't be treated; the last free hero can't be treated; test

### P3-07 · S · Guardabosques (camp skills)
- Status: `review` (Claude Code, `betomm/amazing-clarke-lv3whd`, 2026-11-08; owner asked for it ahead of P2-01) · Depends: P2-01
- Spec: `02` §9, `01` §4.4
- Files: `data/camp_skills.json` (19 skills, meals, ambush), `data/heroes.json` (`camp_skill_ids`), `scripts/domain/camping_system.gd`, `scripts/expedition/expedition_screen.gd` (camp flow, ambush), `scripts/combat/combat_controller.gd` (surprise round, buffs tick per fight), `scripts/domain/status_effects.gd` (`stat()` reads camp buffs)
- Done when: [x] Camp node uses per-hero camp skills instead of the fixed "feast/skip"; [x] meal tiers, 12 respite, 4-fight buffs, night ambush with surprise round, Luz back to 100
- Follow-up: P3-13 (Guardabosques building: learn/swap camp skills).

### P3-15 · M · Town events, Modo Pura Vida (owner request 2026-11-08)
- Status: `review` (Claude Code, `betomm/amazing-clarke-lv3whd`, 2026-11-08) · Depends: P3-04
- Spec: `02` §12, §12.1; `01` §6.1 (Pura Vida, Mano vuelta); owner: "add the two exceptions, that town event, and something similar to each of the other Darkest Dungeon town events with Tico flavour"
- Files: `data/town_events.json` (56 events), `scripts/domain/town_events.gd`, `GameState` (event state, prices, services, mission modifiers, graveyard, thief, offers, `radiant_mode`, save v7), `hacienda_hub.gd` (event card, Pura Vida checkbox, live prices), `main.gd`, `tests/test_town_events.gd`, validator
- Done when: [x] every DD town event has a Tico version; [x] Mano vuelta and Pura Vida lift level limits; [ ] owner reviews the texts (doc 08 tone) and balance

### P3-13 · S · Guardabosques building: learn and swap camp skills
- Status: `review` (Claude Code, `betomm/trusting-hamilton-bga408`, 2026-11-19) · Depends: P3-07, P3-20
- Spec: `02` §9; owner 2026-11-19: "start knowing 3" (of the 6 class camp skills), upgrade tracks later
- Files: `data/balance.json` (`camp.*`), `data/town.json` + `assets/town/guardabosques.png` + `assets/town/painted/` (the shed split off the Cantina crop), `scripts/domain/camping_system.gd` (`starting_known`, `known_ids`, `fixed_id`, `deal_hand`), `GameState` (learn/fix/swap, save v13), `hacienda_hub.gd/.tscn` (page `guardabosques`, hero sheet), `tools/playtest_campaign.gd`, `tools/art_manifest.json` (`town_guardabosques`), validator, `test_progression`, `test_ui`
- Done when: [x] a new hero knows 3 of 6 class camp skills; the fogata draws only known ones; [x] learn / fix / let go / swap shared, with prices in balance.json; [x] town building + page; old saves know all 6; [x] tests; [x] prices approved (owner 2026-11-19); [x] town events close or discount it (service `guardabosques`, 2 new events); [ ] owner playtest; [ ] upgrade tracks (P3-21)

### P3-21 · S · Guardabosques upgrade tracks
- Status: `review` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20; owner to play; built together with P3-14/16/18/21) · Depends: P3-13, P3-16 (building-upgrade system)
- Spec: `02` §9 (Guía de Supervivencia: 3 class skills per fogata, later stronger camp skills; Entrenamiento de Patrulla: cheaper lessons and fixing)
- Done when: [x] both tracks buyable with Reliquias + colones; [x] `class_skills_per_camp` and `camp.*` prices read through the track level (`GameState.camp_class_skills_per_camp`, `camp_price`)

### P3-20 · S · Random class camp skills at every fogata (owner request 2026-11-19)
- Status: `review` (Claude Code, `betomm/trusting-hamilton-bga408`, 2026-11-19) · Depends: P3-07
- Spec: owner: "add 4 more possible class specific respiros, they will be randomized on every campfire"; `01` §4.4
- Files: `data/camp_skills.json` (32 new class skills, `class_skills_per_camp`), `data/heroes.json` (`camp_skill_ids` = the 2 shared skills), `scripts/domain/camping_system.gd` (`shared_skills`, `class_pool`, `deal_hand`, `hand_skills`), `scripts/expedition/expedition_screen.gd` (`_camp_hands`, `camp_hand`), `scripts/hacienda/hacienda_hub.gd` (hero sheet), `tools/playtest_campaign.gd`, `tools/validate_data.py`, `tests/test_progression.gd`
- Done when: [x] every class has 6 class camp skills (2 old + 4 new, Tico names); [x] each fogata deals every hero their 2 shared skills + 2 random class skills; [x] hero sheet shows the pool; [x] validator + test; [ ] owner reviews names/balance
- Note: P3-13 builds on this (owner 2026-11-19: heroes start knowing 3 of the 6).

### P3-16 · M · Casa Comunal building upgrades
- Status: `review` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20; owner to play; built together with P3-14/16/18/21) · Depends: P3-04, a building-upgrade system (materials, doc 02 §11)
- Spec: `02` §4 (upgrade tracks), `04` §3.3 (discount up to 50% at cap)
- Done when: [x] Maestría de Oficio raises the max skill rank (start lower than 5): starts at 3, two levels to 5; [x] Plan de Formación lowers rank prices up to 50%; [x] the building-upgrade system: `data/upgrades.json`, `scripts/domain/building_upgrades.gd`, Reliquias del Abuelo (doc 02 §11), Mejoras rows in the hub, save v15

### P3-18 · S · Iglesia Vieja + Cantina upgrade tracks
- Status: `review` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20; owner to play; built together with P3-14/16/18/21) · Depends: P3-03, a building-upgrade system (materials, doc 02 §11)
- Spec: `02` §7 (upgrade pattern)
- Done when: [x] Upgrades: more relief, lower cost, more slots (per building, all three activities; data in `data/upgrades.json`, not `hub_activities.json`)

### P3-17 · M · Unlockable skills (owner 2026-11-23: 7 per class, bring 4)
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-24): owner to read the 24 skill names (doc 03) and try learning and swapping at the Casa Comunal · Depends: classes having more than 4 skills (doc 03; owner 2026-11-23: yes)
- Owner decisions 2026-11-23: 3 new skills per class (7 total); recruits know the class's 4; each new one is bought once per hero at the Casa Comunal (1,000 ₡ base × resolve-tier price × Plan de Formación × town event); the hero brings 4 of what they know, swapped free in town, locked on an expedition; the basic attack stays in slot 1.
- Spec: `02` §4, `04` §3.3 ("Unlock new skill: 1,000 base")
- Files: `data/skills.json` (+24), `data/heroes.json` (`extra_skill_ids`), `data/balance.json` (`hub.skill_learn_cost`), `scripts/domain/skill_loadout.gd` (new), `scripts/domain/skill_ranks.gd`, `scripts/autoload/game_state.gd` (`learn_skill`, `set_skill_slot`, save v19), `scripts/combat/combat_controller.gd` (skill element), `scripts/hacienda/hacienda_hub.gd`, `scripts/ui/skill_icon.gd`, `tools/validate_data.py`, `tools/sim_combat.gd` (`--bring`), `tests/test_skill_loadout.gd` (new), `tests/test_ui.gd`, `tests/fixtures/save_v18.json`
- Done when: [x] 3 extra skills per class, Tico names, doc 03 lists them; [x] learned once per hero at the Casa Comunal (1,000 ₡ × tier × Plan de Formación × event); [x] the hero brings 4 of 7, swapped free in town, locked on an expedition, basic attack fixed; [x] ranks kept on skills left at home; [x] save v19 + v18 fixture; [x] validator (4 + 3 per class, one owner per skill, skill element); [x] tests (`test_skill_loadout`, `test_ui`); [x] sim: all-new loadouts 98.5–99.9% wins, no stalls (handoff 2026-11-24); [x] screenshot of the Casa Comunal page
- Not done: the campaign bot does not learn or swap skills (it would only spend colones with the same loadout, shifting the economy baselines for nothing); a loadout policy for the bot is future work if wanted.

### P3-14 · S · Level-tiered hub prices
- Status: `review` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20; owner to play; built together with P3-14/16/18/21) · Depends: P3-04
- Spec: `04` §3.5 (treatment tiers by resolve 0–2 / 3–4 / 5–6)
- Done when: [x] EBAIS / Iglesia / future Clínica prices scale with the hero's resolve tier (EBAIS + Iglesia/Cantina × `hub.tier_price_mult` 1.0/1.4/1.8; the Clínica already had tier tables)

### P3-11 · M · Equipment and elements (owner request 2026-11-07)
- Status: `review`
- 25 Tico-themed pieces in `data/items.json` (`usable: equip`): 9 weapons (some typed: Machete bendito = sagrado, Tizón de fogón = fuego…), 7 armors, 9 accessories (immunities, element resistances, speed, dodge, stress resistance). 1 weapon + 1 armor + 2 accessories per hero; `GameState.equip/unequip/recompute_stats`. Drag-and-drop from the inventory to equipment slots (hub and expedition hero panel) or onto a hero on the stage; click a slot to unequip. In combat only the hero whose turn it is can change gear, and it spends the turn (owner 2026-11-08).
- 8 classic elements; every enemy has affinities; enemy magic skills carry elements. Hero attacks use the weapon's element; armor protection reduces physical damage before Guard; resistances scale elemental damage; immunities block ailments; stress resistance lowers stress taken. Enemy tooltips show weaknesses. Bombeta is fuego.
- Tests: `tests/test_equipment.gd` (17 checks). Icons for the 25 pieces are in the art manifest (P4-10).
- 2026-11-07 additions (owner): 64 items total. +12 consumables (incl. elemental throwables, two with stun), dark weapon (Puñal del Portón), armors for earth/wind/holy (every element now has a weapon and an armor), +11 accessories incl. **Lentes del abuelo** (`scout`: party sees exact HP, attacks and affinities in the enemy info panel; without it only health %). Caja del abuelo + llave = random 250–700 ₡ + random equipment. Owner note: items may target enemies/situations that don't exist yet; that's intended.
- Follow-ups: class restrictions on weapons? Balance (fights got longer with squads + armor: ~100 hero turns per expedition in the smoke test).

### P3-12 · S · Dismiss heroes (owner request 2026-11-07)
- Status: `review` · "Despedir" on each roster row, with confirmation. Equipment goes back to the inventory (refused if it doesn't fit); the last hero can't be dismissed. `GameState.dismiss_hero`, covered in `tests/test_hub.gd`.

### P3-10 · S · EBAIS healing in the hub (owner request 2026-11-07)
- Status: `review` · Each roster row has "EBAIS N ₡": full HP for `HEAL_COST_PER_HP` (15) per missing HP, minimum `HEAL_MIN_COST` (100). Constants in `game_state.gd`.

### P3-09 · M · Items, inventory and Pulpería (owner spec 2026-11-07)
- Status: `review` (owner: try the Pulpería in Godot) · Depends: —
- Spec: owner request. Tico-themed consumables in `data/items.json`. Using an item **in combat spends the hero's turn**. **Out of combat each hero can use each item `uses_per_node` times per room (default 1); the limit is per character, not per team (owner, 2026-11-07)**. Bought at the hacienda's Pulpería. Food and light become items (gallo pinto, candela) instead of hub counters. Curio-key items (llave, mecate, agua bendita, ruda) prepare `07` curio interactions.
- Files: `data/items.json` (new), `scripts/autoload/game_state.gd` (inventory, per-room use counts, save v4 + migration of `hub_pending_*`), `scenes/hacienda/hacienda_hub.tscn` + `.gd` (Pulpería replaces rations/lantern buttons), `tools/validate_data.py`
- Done when:
  - [x] Inventory saved (save v4, migrates old hub purchases); buy at Pulpería; per-room limit enforced outside combat
  - [x] Effects: heal, stress, light, damage, hp_risk; validator checks item data
  - [x] Curio-key items do something at curios: `data/curios.json` (altar roto ← agua bendita, caja del abuelo ← llave, pozo seco ← mecate, árbol amarillo ← ruda, radio vieja ← new batería de radio, which reveals the map). Generator assigns a curio to each curio room.

### P4-09 · L · Unified expedition screen (owner spec 2026-11-07)
- Status: `review` (owner: play-test in Godot; written without running Godot) · Depends: P2-06, P3-09, P4-07
- Spec: owner screenshots of the reference layout. **One screen** for exploring and fighting:
  - **Top:** stage with the party; enemies appear in place when a fight starts. Event panels (trap, curio, camp) open over the stage.
  - **Bottom left:** hero panel showing the hero whose turn it is. Clicking any hero on the stage shows that hero's data instead.
  - **Bottom right:** room map, moving room by room with arrows or by clicking a neighbor. A side button flips this panel to the inventory grid (use items there).
- Files: `scenes/expedition/expedition_screen.tscn` + `scripts/expedition/expedition_screen.gd` (new), `scripts/expedition/map_view.gd` (new), `scripts/combat/combat_controller.gd` (combat rules moved out of `combat_scene.gd`), `scripts/bootstrap/main.gd`. Old `expedition_map` and `combat_scene` are removed once replaced.
- Done when:
  - [x] Explore → fight → explore without changing scenes; boss room ends the mission on victory
  - [x] Hero panel follows the turn; clicking a hero shows that hero
  - [x] Map and inventory toggle (tabs or M / I keys); arrows, arrow keys or clicking a neighbor room to move; items usable in and out of combat with the rules above
  - [x] Verified running in Godot 4.6.2 headless (`tests/smoke_expedition.gd`: 3 expeditions to boss victory, 0 failures)

### P4-11 · S · Victory screen after a completed expedition (owner request 2026-11-08)
- Status: `review` (Claude Code, `betomm/amazing-clarke-lv3whd`, 2026-11-08) · Depends: P3-04
- Spec: `01` §6.2; owner screenshots (DD-style rewards page + per-hero Resolve XP cards)
- Files: `scripts/expedition/victory_screen.gd` (new), `scripts/bootstrap/main.gd`, `GameState.mission_ledger`/`complete_mission`, `tools/screens/progression_screenshot.gd`
- Done when: [x] page 1 rewards (encargo, loot, items, fights/curios/camps); [x] page 2 hero cards (XP, level badge + bar, level-up, new Quebranto/Virtud, fallen); [ ] owner looks at it in-game

### P1-14 · S · Seven Quebrantos and seven Virtudes (owner request 2026-11-08)
- Status: `review` (Claude Code, `betomm/amazing-clarke-lv3whd`, 2026-11-08) · Depends: —
- Spec: `01` §3.3
- Files: `scripts/domain/stress_system.gd`, `data/statuses.json` (`mental_mods`), `scripts/domain/status_effects.gd`, `scripts/combat/combat_controller.gd`, `scripts/combat/battle_unit.gd`
- Done when: [x] 7 + 7 with hooks; Paranoia refuses heals/buffs per spec instead of skipping turns; [x] names shown everywhere

### P1-16 · S · Shared hero damage rule outside combat (bug)
- Status: `done` (Claude Code, `main`, 2026-11-12) · Depends: —
- Owner 2026-11-12: trap and curio damage follows the combat rule (Al Borde, then the death roll; heroes can die).
- Files: `scripts/domain/hero_damage.gd` (new), `scripts/combat/combat_controller.gd`, `scripts/expedition/expedition_screen.gd`, `scripts/autoload/game_state.gd`
- Done when:
  - [x] Trap and curio damage use the same Al Borde / Golpe de gracia rule as combat; a wipe outside combat ends the expedition
  - [x] Test in `tests/test_expedition_systems.gd`

### P1-17 · M · Luz tiers (DD torch)
- Status: `review` (Claude Code, `main`, 2026-11-12; owner to feel the tiers in a run) · Depends: P1-16
- Owner 2026-11-12: full DD-style tiers (enemy danger, stress, loot, surprise, trap disarm) and "Apagar la candela".
- Files: `scripts/domain/light_system.gd` (new), `data/balance.json` (`light.*`), `combat_controller.gd`, `expedition_screen.gd`, `game_state.gd`, region JSONs
- Done when:
  - [x] 5 tiers from data affect enemy damage/crit, hero stress, loot, surprise and trap disarm (`trap_pct`, used by the traps in P2-01); per-move stress in the dark
  - [x] Faster decay (8 per move), "Apagar la candela", tier shown on the HUD; camp resets to `light_max()`; doc 07 "exhausted party" +4% camp ambush
  - [x] Owner 2026-11-12: heroes lose accuracy in the dark (`hero_accuracy`: Penumbra −3, Oscuro −6, Negro −10)

### P1-18 · M · Travel hunger + provisions
- Status: `review` (Claude Code, `main`, 2026-11-12; owner to try the hunger stop and the provisions prompt) · Depends: P1-16
- Owner 2026-11-12: every 6 moves the party eats 1 gallo pinto per living hero; a hero who can't eat takes −10% PV (never below 1) and +10 stress; a camp meal resets the count.
- Files: `data/balance.json` (`hunger.*`), `scripts/domain/camping_system.gd`, `game_state.gd`, `expedition_screen.gd`, `scripts/hacienda/hacienda_hub.gd`, region JSONs (`provisions`)
- Done when:
  - [x] Hunger event every 6 moves (eat / share / go hungry); camp meal resets it
  - [x] Hub warns about missing recommended provisions and can buy them
  - [x] Owner 2026-11-12 asked for a price recommendation: gallo pinto 75 ₡, candela 100 ₡, fósforos 60 ₡ (full Sótanos kit 1,050 ₡ ≈ 30% of a run, DD ratio; doc 04 §3.1)

### P1-19 · S · Tests and tools must not touch the real save
- Status: `done` · Depends: —
- Why: `SaveService._ready` loads and rewrites `user://save.json` on every Godot start, headless tests and the sim included. Two instances at once can read a half-written file; the one that fails starts a new game and saves it over the owner's save. This happened on 2026-11-12 while sims ran in parallel: the dev save went back to week 1.
- Files: `scripts/autoload/save_service.gd`, maybe `project.godot` (a test feature tag or command-line flag)
- Done when:
  - [x] Running a `-s` script (tests, `tools/sim_combat.gd`, `tools/screens/*`) never writes `user://save.json` (for example, skip save/load when `OS.get_cmdline_args()` has `-s`/`--script`, or use a separate save path)
  - [x] A failed load never overwrites the existing file (write to a temp file, then rename; keep a `.bak`)
  - [x] `tests/test_save.gd` (17 checks); the real save's md5 is unchanged after the whole suite

### P1-20 · S · Smoke expedition sometimes runs out of frames
- Status: `done` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20): a stall detector (600 frames with no progress) replaces the 3000-frame total cap; MAX_STEPS 30000 is only a backstop · Depends: —
- Why: `tests/smoke_expedition.gd` stops after `MAX_STEPS` (3000 frames). About 1 run in 27 (2026-11-12) has a fight that doesn't end in time ("expedition ended () after 4 moves, 288 hero turns"); normal runs already reach ~250 hero turns. Fights got longer with hero accuracy in the dark (P1-17), and the bot plays badly (it often presses the first skill).
- Files: `tests/smoke_expedition.gd`
- Done when:
  - [x] The smoke passes 30 runs in a row (32 of 32, 96 expeditions; longest 2525 frames, longest still stretch 102), and still fails when an expedition really hangs (`-- --hang-test` stops the bot in fights: every expedition fails with "HANG")

### P1-21 · S · A lone hero stuck where none of their skills work
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17) · Depends: —
- Spec: `01` §2.1 (formation)
- Files: `scripts/domain/formation.gd` (`can_use`), `tests/test_formation.gd`, doc 01 §2.1
- Found in P2-05 sim runs (about 1 stall in 300 chains): the last hero standing (e.g. the Tecnólogo) ends up in position 1, where none of their attacks can be used, and can't Moverse with nobody beside them. The fight never ends.
- Done when: [x] a lone hero can always act on the enemy, with a test. The last one standing on a side ignores `use_ranks`; `target_ranks` still apply.


### P1-22 · S · test_ui "a hero's turn comes up in a fight" is flaky
- Status: `done` (Claude Code, `betomm/upbeat-einstein-xoe2dl`, 2026-11-23) · Depends: P1-01
- Seen 2026-11-22 (Claude Code, `betomm/hopeful-hopper-ope58w`): 2 failures in about 8 runs of `tests/test_ui.gd`, once on a busy machine, once idle (126 s, i.e. the whole 120 s wait). `_combat_bar` walks next to a combat room through `GameState` (`move_to_node` + `mark_node_cleared`), opens the expedition screen and calls `_on_room_clicked(fight_room)`; on a failure the screen is still in map mode (mode 0) when the wait ends, so the click did not start the fight. The next check ("the bar has Guardia") fails as a consequence.
- Files: `tests/test_ui.gd` (`_combat_bar`, `_wait_turn`), maybe `scripts/expedition/expedition_screen.gd` (`_on_room_clicked`)
- Cause: the expedition screen enters the room it opens on (`_ready` → `_enter_room`). When the test's walk ended on a hunger turn (`moves_since_meal` ≥ `hunger.every_moves`), a hunger popup was up (mode 1), so `_on_room_clicked` returned without moving; `_wait_turn` then answered the popup and waited on the map. Reproduced every time by setting `moves_since_meal = 6` before opening the screen. Fix (test only, the game is right to ask about food first): `_close_popups` answers any popup before the click, and a check that the map is free.
- Done when: [x] the cause is found; [x] 20 runs in a row pass (20/20)
- Also found on its own on `betomm/blissful-dijkstra-f06pdx` the same day (same cause, a seeded loop: 1 failure in 60 before, 0 in 120 after); that fix was dropped in the merge in favour of this one.
### P1-23 · S · test_quirks "a hero booked at the Cantina can't be treated" is flaky
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-23) · Depends: P1-01
- Cause: catalog heroes start with random quirks; when `party[0]` rolled *No le entra el guaro* the Cantina booking was refused and the check failed (2 in 40 runs). Fix (test only): clear that hero's quirks first and check the booking went through.
- Done when: [x] cause found; [x] 60 runs in a row pass

### P1-24 · S · run_tests.gd: a time limit per test
- Status: `done` (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-21) · Depends: P1-01
- Seen 2026-11-26 (P6-01): a parse error in `expedition_screen.gd` made `smoke_expedition` fail to load its scene and then wait forever; `tests/run_tests.gd` hung with it for 10+ minutes instead of reporting the failure.
- Done when: [x] each test process is killed after a limit (e.g. 300 s, `-- --timeout N`) and reported as failed with its last output; [x] a test that hangs on purpose proves it
- Built: `tests/proc_runner.gd` (non-blocking `OS.execute_with_pipe`, drains stdout/stderr while polling, kills at the limit, keeps the output in `user://qa/run_tests/<test>.log`); `run_tests.gd -- --timeout N` (default 300 s, `--long` jobs 1200 s), a hung test shows `TIMED OUT after N s` and its last 20 lines; `tests/test_run_timeout.gd` with `tests/fixtures/hang_forever.gd` (killed at 4 s) and `quit_with_code.gd` (exit code 3 comes back). Doc 10 "QA".

### P1-15 · M · Expedition sim: camp, items and room events in the chain mode
- Status: `done` (Claude Code, `betomm/upbeat-einstein-xoe2dl`, 2026-11-23) · Depends: P1-07, P2-01 (data-driven traps/curios/camp)
- Spec: doc 10 "Combat sim (P1-07)", `06` (55–70% mission success)
- Files: `tools/playtest_campaign.gd` (`--missions`, `_print_mission_success`), doc 10. Done in the campaign bot, not `sim_combat.gd`: the bot already plays real expeditions through the expedition screen, so copying traps / curios / camp / hunger into the combat sim would have been a second copy of those rules.
- Why: P1-07's `--chain` covers fights only, with no camp, potions, traps, curios, light or hunger. So it can't measure mission success yet, and P5-02 needs that.
- Done when:
  - [x] Expeditions follow a generated map with the region's provision kit (`--missions N`: fresh week-1 parties, one expedition each)
  - [x] The policy uses heal and stress items and camps (the campaign bot's expedition policy)
  - [x] Prints the mission success rate with a 95% interval, against the 55–70% target (doc 10: Aprendiz 95%, Veterano 88%, both above the band)

### P4-10 · S · Item icons
- Status: `review` (all 64 generated 2026-11-07: dark painted style, 128×128, opaque dark background, candle-free; gallo pinto and venda redone once) · Depends: P3-09 · Generate one icon per item into `assets/items/<id>.png` via the manifest.

### P4-12 · S · Pulpería icon tiles + item tooltip card (owner request 2026-11-09)
- Status: `review` (Claude Code, `betomm/tender-brown-x04ghq`, 2026-11-09; owner to look at it in-game) · Depends: P3-09, P4-10
- Spec: owner request: the Pulpería shows item icons like the alforja instead of long text rows; a better-designed, opaque item tooltip.
- Files: `scripts/ui/shop_slot.gd` (new), `scripts/ui/item_tooltip.gd` (new), `scripts/ui/inventory_slot.gd`, `scripts/ui/equip_slot.gd`, `scripts/hacienda/hacienda_hub.gd` + `.tscn` (`ShopGrid` is an `HFlowContainer`), `GameState.item_tooltip_parts`, `tools/screens/shop_screenshot.gd`
- Done when: [x] store tiles = icon + this week's price (green when cheaper, red when dearer, "cerrado" when an event blocks it); [x] one opaque card (icon, name, category chip, description, one line per effect, where it is used, buy/sell price, hint or warning) for the store, the alforja, equipment slots and the combat alforja; [ ] owner looks at it in-game

### P4-13 · S · Defeated enemies: not selectable, drawn behind the living (owner request 2026-11-09)
- Status: `review` (Claude Code, `betomm/tender-brown-x04ghq`, 2026-11-09; owner to look at it in-game) · Depends: P4-07
- Files: `scripts/combat/battle_unit.gd` (`DEAD_Z`, `_apply_dead_look`, `_gui_input`), `scripts/expedition/expedition_screen.gd` (`_on_unit_clicked`), `scenes/expedition/expedition_screen.tscn` (background at z -2), `tests/test_feedback.gd`
- Done when: [x] a defeated enemy ignores the mouse (no click, no tooltip, no info panel; clicks reach the living enemy next to it); [x] fallen fighters (enemies and heroes) draw behind living ones; [ ] owner looks at it in-game

### P4-14 · S · One tooltip design for the whole game (owner request 2026-11-09)
- Status: `review` (Claude Code, `betomm/tender-brown-x04ghq`, 2026-11-09; owner to look at it in-game) · Depends: P4-12
- Spec: owner request: style all tooltips with a better design. Content of skill/status/stress tooltips is still P4-02.
- Files: `scripts/ui/tooltip_card.gd` (new, shared look), `scripts/autoload/tooltip_styler.gd` (new autoload `TooltipStyler`), `project.godot`, `scripts/ui/item_tooltip.gd`, `scripts/ui/skill_button.gd`, `scripts/ui/equip_slot.gd`, `tools/screens/tooltip_screenshot.gd`
- Done when: [x] every plain `tooltip_text` tooltip (hub, expedition, status icons, map, option lists) shows as the opaque card, with "Title\nbody" or "Title — body" split into a gold title and wrapped body; [x] skill and item tooltips use the same card; [ ] owner looks at it in-game

### P4-15 · M · Menus in the item-card style (owner 2026-11-17)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): owner to look at the screenshots / play the hub · Depends: —
- Files: `scripts/ui/ui_theme.gd` (new), `scripts/ui/hero_card.gd` (new), `scripts/ui/card_button.gd` (new), `scripts/ui/tooltip_card.gd` (`chip`, `picture`, `section`, `is_bad_line`), `scripts/autoload/tooltip_styler.gd` (sets the theme), `scripts/hacienda/hacienda_hub.gd` (Clínica, event, provisions and dismiss cards; hover cards on activities, candidates and the roster), `scripts/expedition/victory_screen.gd` (section bars), `tests/test_ui.gd` (new), `tools/screens/clinic_screenshot.gd`
- Spec: owner request "make all menus better in the UX, including Clínica de Espantos, similar to the style of the item tooltips"; style source `scripts/ui/tooltip_card.gd`, `scripts/ui/item_tooltip.gd`
- Done when: [x] one UI theme in the card palette for buttons, dialogs, option buttons and check boxes; [x] the Clínica, the town-event card and the hub confirmations are built from card parts (header, chips, rules, bullets); [x] hub menus that list things (Iglesia/Cantina activities, recruits, roster) show item-style cards on hover; [x] screenshots for review

### P4-16 · S · Skill tooltips stay up during a fight (owner 2026-11-17)
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17) · Depends: P4-15
- Files: `scripts/expedition/expedition_screen.gd` (`_bar_begin` / `_bar_button` / `_bar_end` / `_lock_skills`), `scripts/ui/skill_button.gd` (`setup` can be called again, `action`), `tests/test_ui.gd`, `tests/smoke_expedition.gd`
- Spec: owner "the tooltips for skills in mid battle disappear when something makes an action, it should always stay on"
- Done when: [x] the combat bar keeps its buttons from turn to turn (refilled in place), so the hovered button is never freed and its tooltip stays; [x] after a hero acts the bar stays up, locked, until the next hero's turn; [x] test

### P4-17 · L · Town view: clickable buildings, Darkest Dungeon style (owner 2026-11-17)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): owner to look at the screenshots / play the hub · Depends: P4-15
- Spec: owner request with a screenshot of the Darkest Dungeon hamlet: "change the main town view to look like this; each building clickable and highlighted on hover; a click opens that building's menu; keep the Tico style and be true to the design of each place". Buildings: doc 02 §2.
- Files: `data/town.json` (new), `scripts/hacienda/town_building.gd` (new), `scripts/hacienda/hacienda_hub.gd`, `scenes/hacienda/hacienda_hub.tscn`, `assets/town/` (new art), `tools/art_manifest.json`, `tools/sd_cutout.py` (new), `tests/test_ui.gd`, `tests/test_hub_activities.gd`, `tests/test_quirks.gd`, `tools/screens/town_screenshot.gd` (new), `tools/screens/clinic_screenshot.gd`, `docs/02` (town view)
- Done when: [x] the hub is a painted town with one picture per building (Terminal, Casa Comunal, Taller, Clínica, Iglesia, Cantina, Pulpería), the roster on the right and a bottom bar (colones, week, region, difficulty, start); [x] hovering a building highlights it and names it; [x] clicking opens that building's menu; [x] buildings closed by a town event look closed; [x] screenshot for review

### P4-18 · S · Equipment sold at the Taller, consumables at the Pulpería (owner 2026-11-17)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): owner to look at it in-game · Depends: P4-17
- Files: `scripts/autoload/game_state.gd` (`shop_of`, per-shop closures, `sell_item(id, shop)`), `scripts/domain/town_events.gd`, `scripts/hacienda/hacienda_hub.gd` + `scenes/hacienda/hacienda_hub.tscn` (shop on the Taller page, shared sell mode), `data/town_events.json` (El herrero anda de buenas; Corte de luz also closes the Taller's buying), `data/town.json`, `tools/validate_data.py`, `tests/test_hub.gd`, `tests/test_town_events.gd`, `AGENTS.md`, `docs/02`
- Spec: owner "make the weapons, armours and accessories also be sold at the taller and the pulpería will only sell consumables"
- Done when: [x] the Pulpería lists only consumables; [x] the Taller lists weapons, armor and accessories with a filter and buys used equipment back; [x] town-event closures are per shop; [x] tests; [x] each shop buys back only what it sells (owner decision 2026-11-17: the Pulpería no longer buys equipment)

### P4-19 · M · The town painted as one picture (owner 2026-11-17)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17): owner to look at it in-game · Depends: P4-17
- Files: `tools/town_paint.py` (new), `assets/town/town_painted.png`, `assets/town/painted/` (crops + `layout.json`), `assets/town/filler/` (unclickable houses), `data/town.json` (`filler`), `scripts/hacienda/hacienda_hub.gd` (`Painting`, crops placed at their rects), `AGENTS.md`, `docs/02`
- Spec: owner "make the buildings make sense in their design; right now they look like a collage of splattered images and not like a town"
- Done when: [x] the town is one painting with shared light, ground and fog (layout → SD img2img + ControlNet canny); [x] each building is its crop of that painting, so hover and clicks stay exact; [x] the buildings keep their identity (bus, white church, blue-and-yellow pulpería, forge, cantina lights); [x] screenshot

### P4-20 · S · Dev menu (owner 2026-11-19)
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19) · Depends: P4-17
- Files: `scripts/autoload/game_state.gd` (`dev_set_infinite_money`, `dev_skip_week`, `dev_add_resolve`; `end_of_expedition_week(went_out)`), `scripts/hacienda/hacienda_hub.gd` (`_show_dev_menu`, DEV button, F12), `tests/test_hub.gd`
- Spec: owner "a dev menu where we can add infinite money, force instant next week (with all that happens in a week change), add resolución to each separate character"
- Done when: [x] debug builds only (`OS.is_debug_build()`): DEV button in the banner and F12; [x] infinite money (the bank stays at 999999, not saved); [x] next week now: the same week change as coming back from an expedition, with everyone at home; [x] +1 resolución per hero; [x] tests; [x] (2026-11-19 later) set an exact amount of colones ("Poner"; turns infinite money off); [x] "Reiniciar el juego desde cero…" with a confirm card: deletes save.json + .bak, every GameState variable back to its default, starter heroes/alforja/colones, the town reloads; [x] the Resolución hero list scrolls (30 beds)

### P4-21 · M · 1080p pass: scaling, bigger fighters, glow targeting (owner 2026-11-19)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): owner to play at 1080p · Depends: —
- Files: `project.godot` (`window/stretch/mode="canvas_items"`, `aspect="expand"`), `scripts/combat/battle_unit.gd` (HERO_SIZE / ENEMY_SIZE, glow), `scripts/combat/combat_controller.gd` (`_refresh_markers` clears the acting enemy), `scenes/expedition/expedition_screen.tscn` (stage/bottom panel), `scripts/ui/skill_button.gd`, `scripts/expedition/expedition_screen.gd`
- Spec: owner "this is 1080p, make the enemies and the characters appropriately larger; adapt everything for 1080p; improve the lower UI; instead of the red and green lines for targeting use a highlight around them; keep the portraits for enemies, just resize"
- Done when: [x] the whole game scales from its 1280×720 design to any window (canvas_items stretch, crisp text; wider screens get more room); [x] heroes 160×262 (slight overlap), enemy portraits 146×146 framed squares on the same line (about 1.6–1.85× larger at 1080p); [x] targeting as a glow (hero silhouette / enemy frame): gold active, red enemy target, green ally; [x] lower panel lower and tidier (skill icons 52, map column 390, log 13 pt); [x] screenshots at 1920×1080

### P4-22 · S · Clínica rows, quirk tooltips, more quirks, 30 beds (owner 2026-11-19)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): owner to read the new quirk names (doc 08) · Depends: P3-06, P4-17
- Files: `scripts/hacienda/hacienda_hub.gd` (`_add_clinic_button`), `scripts/ui/hero_card.gd` (`quirk_chips`, `quirk_tooltip`), `data/quirks.json`, `data/balance.json` (`limits.roster_cap`), `tests/test_quirks.gd`
- Spec: owner "in the Clínica de Espantos the traits should be listed as in the Terminal de Buses; trait badges need a tooltip with flavour text and explanation; add more Tico negative/positive traits; remove the traits from the button tooltip; make the hero limit 30 instead of 8"
- Done when: [x] one card row per hero (portrait, PV/estrés, quirk badges, "Tratar (n)" button; no quirk list in the button tooltip); [x] every quirk badge (Clínica, Terminal, hero cards) has a tooltip: name, kind, flavour, effect; [x] 8 positive, 8 negative and 2 disease quirks added (16/16/5); [x] `limits.roster_cap` 30; [x] tests

### P4-23 · S · Hero sheet from the town roster (owner 2026-11-19)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): owner to check the layout · Depends: P4-17
- Files: `scripts/hacienda/hacienda_hub.gd` (`_show_hero_sheet`, `_roster_click_hint`), `tests/test_ui.gd`
- Spec: owner "the characters tooltip says 'clic para ver su equipo y sus habilidades' but that window doesn't exist: build it, showing the profile picture and listing all the data/traits/skills/abilities of that character when clicked and no town spot is open"
- Done when: [x] a roster click with no building open opens "Ficha de X" (with a building open it still picks the hero for it); [x] big portrait, class, resolve + XP, Quebranto/Virtud, party position, busy place, ideal positions; [x] every stat; status resistances and element resistances; [x] the 4 equipment slots (item card on hover); [x] the 4 skills with rank pips, description and effects (skill card on hover); [x] quirks with flavour and effect (badge tooltip); [x] camp skills; [x] the roster hint says what a click does; [x] test

### P4-24 · L · Heroes are men and women: names, class names, portraits and sprites per sex (owner 2026-11-19)
- Status: `review` (owner look at the new art in game) · Depends: —
- Files: `data/heroes.json` (`base_sex`, `class_names`, `names_m`, `names_f`), `scripts/autoload/game_state.gd` (`sex`, `_fresh_name`, `class_name_for`, `art_id`, `portrait_path`, `sprite_id`, save v13), `scripts/combat/battle_unit.gd`, every portrait user, `tools/validate_data.py`, `tools/art_manifest.json`, `tools/sd_sprites.py` (per-character `redo_states` / `redo_modes`), `assets/portraits/<id>_<m|f>.png`, `assets/sprites/<id>_<m|f>/`, `tests/test_hub.gd`
- Spec: owner "add Keilor and Tito to Campesino Machetero, Don Vito to Curandero Nicoyano, Greivin to Tecnólogo Errante; at least 40 names per class (15+ male, 15+ female), Tico flavour; heroes male and female, with names and sprites separated per sex; make the other sex's sprites and portraits"
- Done when: [x] 20 male + 20 female names per class, no name twice (validator); [x] recruits 50/50, name not already in use, class name per sex (Campesina Machetera, Abuelo Sabio, Médico Josefino…); [x] old saves get a sex from the name lists (else the class's base sex); [x] portrait + sprites follow the sex, falling back to the class art; [x] 8 new portraits (campesina re-rolled to hold her machete, guachimana retouched, priest re-rolled without glowing eyes); [x] 8 new sprite sets with every pose matching the portrait (flawed poses re-rolled with per-character `redo_*`; redrawn dead poses use `redo_band`); [ ] owner look at the art in game

### P4-25 · S · Random starting party: 2 warriors + 2 supports (owner 2026-11-20)
- Status: `done` · Depends: —
- Files: `data/heroes.json` (`role` per class, `starter_party`), `scripts/autoload/game_state.gd` (`reset_party_from_catalog(random_classes)`, `starter_class_ids_random`), `scripts/autoload/save_service.gd`, `tools/validate_data.py`, `tests/test_hub.gd`
- Spec: owner "the first 4 heroes on reset or on clean start should be randomized, but they should be 2 warrior and 2 support heroes always"
- Done when: [x] every class has `role` warrior | support (validator); [x] a new campaign (no save) and the dev reset draw 2 random warriors (front) + 2 random supports (back), no class twice; [x] `-s` scripts keep the fixed `starter_party.fixed` party so tests and balance baselines don't move; [x] test_hub checks it

### P4-26 · S · Missing other-sex portraits; resistance icons + tooltips in the hero sheet (owner 2026-11-20)
- Status: `done` · Depends: P4-23, P4-24
- Files: `scripts/autoload/game_state.gd` (`load_texture`), `scripts/ui/tooltip_card.gd`, `scripts/hacienda/hacienda_hub.gd` (`_resist_grid`), `scripts/expedition/expedition_screen.gd`, `scripts/expedition/victory_screen.gd`, `scripts/combat/battle_unit.gd`, `data/statuses.json` (`resist_categories[].desc`, Empujones badge), `tests/test_ui.gd`, `tools/screens/hero_sheet_screenshot.gd`
- Spec: owner "after the dev reset these heroes don't have a portrait" (male Exorcista, Abuelo Sabio) and "in the hero details modal add a tooltip and the symbol for the resistances"
- Done when: [x] portraits/sprites load even when the PNG isn't imported yet (`GameState.load_texture` falls back to reading the file); [x] the sheet's Resistencias is a grid of icon + name + % with a tooltip per category (desc from data); [x] test_ui checks both

### P4-27 · S · Missing status icons: Empujones, Amarrado, Embargado (owner 2026-11-20)
- Status: `done` · Depends: P4-26
- Files: `tools/art_manifest.json` (`status_movimiento`, `status_embargado`; `status_amarrado` seed), `assets/status/movimiento.png`, `amarrado.png`, `embargado.png` (+ `.metadata.json`)
- Spec: owner "generate an icon for Empujones" and "check if any of the status effects are missing icons and generate them"
- Done when: [x] every status in `data/statuses.json` and every resist category has an icon (Cuidando reuses Guardia on purpose); [x] validator has no "not generated yet" warning
### P4-28 · M · Town-event modal with a picture per event (owner 2026-11-20)
- Status: `review` · Depends: P3-15
- Files: `scripts/hacienda/hacienda_hub.gd` (`_show_event_card`), `scripts/ui/tooltip_card.gd` (`banner`), `scripts/domain/town_events.gd` (`image_path`), `tools/art_manifest.json` (`event_<id>`, 58), `assets/events/`, `tools/validate_data.py`, `tests/test_ui.gd`, `tools/screens/town_event_screenshot.gd`
- Spec: owner "a modal like Darkest Dungeon's town-event scroll: Title, Image, Flavour text, Effects; generate images for all current town events in our style, coloured"
- Done when: [x] the event card shows title, a 16:9 picture, the flavour text and the effects in their own box (choices — resurrect, paid offer — stay below); [x] every event has `assets/events/<id>.png` + metadata (validator error otherwise); [x] test_ui opens every event's card and checks title + picture; [ ] owner looks at the art


### P4-29 · S · Sharper text at 1080p (owner 2026-11-21)
- Status: `review` (Claude Code, `betomm/sleepy-ptolemy-yhk24c`, 2026-11-21): owner to look at the text at 1080p on Windows · Depends: P4-21
- Files: `project.godot` (`gui/theme/default_font_antialiasing`)
- Spec: owner "1080 text looks blurry, I guess it's because we are stretching from 720p, can we fix that?"
- Findings: with `canvas_items` stretch, Godot 4.7 already redraws the text at the window's resolution (font oversampling); turning oversampling off gives the truly stretched, blurry look, so that is not the cause. What remains is grayscale anti-aliasing at ×1.5, which looks soft next to Windows' ClearType. Full hinting, no subpixel positioning and pixel snapping were tried at 1080p: no sharper, and full hinting makes letter spacing uneven.
- Done when: [x] default font uses LCD subpixel anti-aliasing (ClearType-style); [x] screenshots at 1080p (hub, battle); [x] tests pass; [ ] owner confirms on Windows (if still soft: check it runs as its own window, not scaled inside the editor's Game tab)

### P4-30 · S · Hero sheet closes on an outside click (owner 2026-11-21)
- Status: `review` (Claude Code, `betomm/sleepy-ptolemy-yhk24c`, 2026-11-21): owner to try it · Depends: P4-23
- Files: `scripts/hacienda/hacienda_hub.gd` (`_close_on_outside_click`, `_show_hero_sheet`), `tests/test_ui.gd`
- Spec: owner "clicking anywhere besides the modal should close the hero details modals"
- Done when: [x] the town's "Ficha de X" closes on a click outside it (non-exclusive popup window) and stays open on a click inside; [x] the battle's hero/enemy panel already closed on an outside click (P4-21 era, `expedition_screen.gd` `_input`); [x] test
### P4-31 · S · Dungeon events never show odds or outcomes before the pick (owner 2026-11-22)
- Status: `review` (Claude Code, `betomm/zen-mayer-gmak4j`, 2026-11-22): owner to try a trap · Depends: P2-01
- Files: `scripts/expedition/expedition_screen.gd` (`_open_trap`, `_open_hunger`, `_open_camp`, `_camp_sleep`), `tools/playtest_campaign.gd` (bot reads the disarm odds from `TrapRules`)
- Spec: owner "lets not show the results explicitly in the dungeon events … show the result only after the selection, but never show the odds"
- Done when: [x] trap buttons are just "Desarmar" / "Pasar con cuidado" and the text no longer gives the disarm % or the trigger %; [x] hunger no longer spells out the penalty, "Calentarse" no longer says how much stress it relieves (both still reported after the pick); [x] the night-ambush log line no longer prints its %; curio buttons keep only their cost (item / colones)
### P4-32 · S · Enemy sprites the heroes' size, glow along the silhouette (owner 2026-11-22)
- Status: `review` (Claude Code, `betomm/zen-mayer-gmak4j`, 2026-11-22): owner to look at a fight · Depends: P4-08
- Files: `scripts/combat/battle_unit.gd`, `scenes/expedition/expedition_screen.tscn` + `scripts/combat/combat_controller.gd` `layout_enemy_row` (EnemyRow h_separation −14 for one line so 4 × 160 px fit the half-stage, 10 for two compact lines)
- Spec: owner screenshot (bat in a red square): "make the enemy sprites the same size as the hero sprites, also make the highlight surround the sprite itself not that square"
- Cause: `*.import` is git-ignored, so on a fresh pull `ResourceLoader.exists` is false for the new enemy PNGs and the unit fell back to the framed square (while `load_texture` still read the PNG from disk). Now the file check counts too.
- Done when: [x] enemies with sprites are 160×262 like heroes (compact 104×170 unchanged); [x] cut-out + silhouette glow even before Godot imports the PNGs; [x] 1280×720 screenshot: glow hugs the sprite, 4 fit one line
### P4-33 · S · Event results coloured by meaning; N-fight buffs and curses always visible (owner 2026-11-23)
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-23): owner to look at an event curse and the party icons · Depends: P4-07
- Files: `scripts/expedition/expedition_screen.gd` (`_result_tone`), `scripts/combat/battle_unit.gd` (`_make_buff_icon`), `tests/test_ui.gd`, `tests/test_feedback.gd`
- Spec: owner screenshot (Altar roto: "Maldición del altar (-5 precisión, +10 % estrés recibido)" shown green ▲): "if results of an event are negative they should appear with the negative colour and arrow"; "all these should be viewable as long as they are in effect over a character, maybe as status effect symbols, … all the time"
- Done when: [x] a result line with a mod list in parentheses is judged by its mods (`is_bad_line` each: all bad → red ▼, none bad → green ▲, mixed → neutral); [x] every `camp_buffs` entry (camp skills, curios/traps, town events) shows an icon in the fighter's status row, in and out of combat: Salado art + red rim for a curse, Chiva art + gold rim for a blessing, fights left in the corner, tooltip with name, origin, fights left and mods; [x] tests

### P4-34 · S · Building Mejoras fold, closed by default (owner 2026-11-23)
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-23): owner to check the shops · Depends: P3-16, P3-18, P3-21
- Files: `scripts/hacienda/hacienda_hub.gd` (`_refresh_upgrades`, `_mejoras_open`), `tests/test_hub_activities.gd`
- Spec: owner "make the mejoras for stores toggleable and default closed bc they are taking too much space and the inventory is not viewable"
- Done when: [x] every building's Mejoras is one bar "▸ Mejoras del edificio (levels/max) — N Reliquias" until clicked; [x] a click opens/closes the rows (remembered per building while the hub is open); [x] 1280×720 screenshot of the Taller: the stock grid shows in full; [x] test

### P3-08 · M · Save v4 + migration tests
- Status: `done` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-22; the save is v17 now, so the task grew from "v3→v4" to every version) · Depends: P3-01
- Spec: `06` risk register (save corruption)
- Files: `scripts/autoload/game_state.gd`, `scripts/autoload/save_service.gd`, `tests/`
- Done when:
  - [x] Versioned migrations v3→v4 (and on to v17, in `apply_save_data`); atomic write (temp file + rename); backup of the previous save (P1-19, `tests/test_save.gd`)
  - [x] Test loads a v3 fixture: `tests/test_save_migration.gd` loads real saves from every version 3–16 (`tests/fixtures/`, made by the old code itself with `tools/dump_save.gd`), checks progress kept, today's fields present, nothing lost on reload, then stable

---

## P4 — Slice UX, art, audio

### P4-01 · M · Prep and extraction screens
- Spec: `06` Phase 2 deliverables ("prep, mission select, map traversal, combat, extraction")
- Status: `cut — covered by the town hub (party, region, difficulty, provisions prompt: P4-17, P5-02e), the expedition screen (P4-09) and the victory card / Abandonar (P4-11, P5-10, P5-04); owner 2026-11-23` · Depends: P1-03, P3-01

### P4-02 · M · Tooltips (skills, statuses, stress)
- Status: `cut — covered by the shared tooltip cards (P4-14, P4-15), status icons with tooltips (P1-13, P4-33) and the hero sheet (P4-23); owner 2026-11-23` · Depends: P1-04

### P4-03 · M · Slice art pass (split)
- **P4-03a · S · Local generator that runs anywhere** — Status: `done`. `tools/sd_local.py` + `tools/art_manifest.json` (diffusers, DreamShaper 8, CPU ok). Style unified across the manifest, `sd_export.py`, the SD rule, and doc 11.
- **P4-03b · M · Generate slice art** — Status: `review` (owner to look at the images). 32 images: 8 portraits, 15 enemies (approved roster + Bosque), 6 map icons, 3 backgrounds, each with `.metadata.json`.
- **P4-03c · S · Art fixes after owner review** — Status: `review` (owner to check in-game). Redone 2026-11-07: Segua (horse-skull head), rats (feral, fill frame), Bosque spectre, duende (less cartoonish), campesino (machete), médica (white coat); map icons brightened (`post` in manifest). Further fixes: change subject/seed in the manifest; use `--try-seeds 3 --preview-dir <scratch>` to compare candidates.
- **P4-03d · M · Transparent enemy/hero cutouts** — Status: `cut — enemies show framed portraits on the stage (owner 2026-11-28) and hero sprites already have transparent backgrounds (P4-08)` · Depends: P1-02. Needed once several enemies share the combat screen (rule: transparent background when applicable).
- **P4-03e · S · Hub building art** — Status: `cut — done by P4-17 / P4-19 (the painted town view)` · Depends: P3-01. Only if the hub becomes visual.

### P4-05 · S · Export-safe texture loading
- Status: `review` (owner: confirm Debugger shows no warnings)
- Found by owner 2026-11-07 (Godot debugger warnings). Hub, map and combat load PNGs with `Image.new().load("res://…")`. That works in the editor but **images will be missing in an exported build**.
- Files: `scripts/hacienda/hacienda_hub.gd:64`, `scripts/expedition/expedition_map.gd:44,132`, `scripts/combat/combat_scene.gd:66,80`
- Done when:
  - [x] All five use `ResourceLoader.exists(path)` + `load(path) as Texture2D` (keep the procedural fallback when missing)
  - [x] The 4 "parameter is never used" / shadowing GDScript warnings fixed (`combat_resolver.gd` `resolve_level`, `expedition_map.gd` `tr` and `cn`, `combat_scene.gd` `first`)
  - [ ] Debugger shows no warnings after a hub → map → combat run

### P4-06 · S · Readable map node icons
- Status: `review` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20; owner to look in game) · Depends: —
- Icons render at 40×40 next to route buttons (`expedition_map.gd:136`) and are hard to read in the owner's screenshots. Try 64×64, or a type label color per node type.
- Done (2026-11-20, `scripts/expedition/map_view.gd`, the map since P4-09): rooms 38 → 56 px on a 72 px grid (icons ~48 px); a frame color per room type (Pelea orange, Trampa purple, Curiosidad cyan, Fogata green, Jefe red, quiet rooms grey; dimmed once cleared); current room = gold ring and reachable rooms = green ring outside the frame; a legend strip at the bottom that wraps to two rows. New `tools/screens/map_screenshot.gd`. Checked at 1920×1080 and 1280×720.

### P4-07 · M · Side-view battle screen (owner request 2026-11-07)
- Status: `done` — folded into P4-09: the stage, `battle_unit.gd` and the combat rules (now `combat_controller.gd`) live in the expedition screen; `combat_scene` was removed. · Depends: —
- Spec: owner wants the classic side-view layout: party on the left facing enemies on the right in a stage across the top; portrait, stats and skills in a panel below. Own art and UI style; layout only.
- Files: `scenes/combat/combat_scene.tscn`, `scripts/combat/combat_scene.gd`, `scripts/combat/battle_unit.gd` (new)
- Done when:
  - [x] Stage: heroes rank 1 nearest the middle, enemies opposite; HP bar per unit, stress bar per hero, status text (Al Borde, affliction, virtue)
  - [x] Bottom panel: active hero portrait + stats, one button per skill (+ Pasar), combat log, target portrait + stats
  - [x] Animations from poses + tweens: idle breathing, attack lunge, cast glow, hurt flash/shake, ailment pose at rest, death collapse; falls back to portrait art when sprites are missing
  - [ ] Owner checks it in Godot
  - [ ] Click-to-target once there are several enemies (P1-02)

### P4-08 · L · Battle sprites for all characters
- Status: `review` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-22: the 15 enemies, on CPU in the cloud; heroes by Claude Code, `betomm/sleepy-ramanujan-78dwh9`, 2026-11-07; owner to look at them in a fight) · Depends: —
- 23 characters × 6 states (idle, attack, cast, hurt, ailment, dead) = 138 transparent PNGs in `assets/sprites/<id>/<state>.png`, made by `tools/sd_sprites.py` from the `sprites` section of `tools/art_manifest.json`. Humanoids: one character sheet with all 6 poses (OpenPose per cell), attack redrawn full-size; beasts: img2img from idle. Every call uses the character's portrait (cut out on grey) as an IP-Adapter reference so the sprite looks like the portrait (owner rule). Background cut with rembg. ~12 min per humanoid on CPU.
- Workflow per character: `--only <id> --try-seeds 2 --preview-dir <dir>` → pick a seed (and `redo_seeds.attack` if the attack cell has a third hand / no blade) → set them in the manifest → `--only <id> --force`.
- Progress: all 8 heroes done (both sexes since P4-24: 16 sets); attack poses face LEFT with the weapon in the right arm (stage mirrored 2026-11-08). All 15 enemies done 2026-11-22 (~15–20 min each on 4 CPU cores).
- Beasts (rata, murciélago, cadejo): the model draws them standing whatever the prompt says, even from text, so their corpse is the idle picture tipped on its side (`dead_tipped` in the manifest, `tools/sd_sprites.py`); their other poses are near-identical (the game's tweens do the moving).
- The battle stage (P4-21 drew enemies as framed square portraits): an enemy with sprites now stands as a cut-out like the heroes, 160×262 since P4-32 (104×170 when two lines are stacked), with a silhouette glow; one without keeps its framed portrait (`scripts/combat/battle_unit.gd`).
- Done when:
  - [x] All generated with metadata (31 sets × 6 = 186 PNGs: 16 hero sets, 15 enemies)
  - [x] Reviewed; bad ones re-rolled: Monaguillo hurt/ailment (two figures), Susurro (bodysuit → drowned dress), Segua (sexualized → robed), beast corpses (tipped)
  - [ ] Owner look; known nits: Sombra reads feminine; Susurro's and Segua's attack poses drift to a slit dress (the full-size attack redraw holds the look less); Nuboso's ailment kept a fog box; the rat reads as hound + pup

### P4-04 · M · Audio mood + narrator lines
- Status: split into P4-04a–c (owner 2026-11-24: "add sfx and UI sounds, we will add voices and music later") · Spec: `08`

### P4-04a · M · Sound effects and UI sounds (owner 2026-11-24)
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-24): owner to listen in game and to the sound board, and say which sounds to swap · Depends: —
- Owner choices: CC0 packs from OpenGameArt (each file with source and license metadata); a speaker button with an effects-volume slider and mute, kept in `user://settings.cfg`.
- Owner 2026-11-25: the town buildings open and close with a book (Kenney `bookOpen` / `bookClose`, option 6 on the listening page https://claude.ai/artifact/W3yWCSgGmxhytQGmPNJNB3); the old Kenney UI open/close "sounded like a weird whistle". Learning a skill moved to `bookPlace1/2`. Owner 2026-11-25: no sound when hovering buttons (`ui_hover` removed), and the hero list's "Cuadrilla" checkbox is silent (meta `no_ui_sfx`).
- Files: `scripts/autoload/sfx.gd` (new autoload `Sfx`), `data/sfx.json`, `assets/audio/sfx/**`, `assets/audio/CREDITS.md`, `tools/import_sfx.py`, `scripts/ui/volume_button.gd`, hooks in `battle_unit.gd`, `combat_controller.gd`, `expedition_screen.gd`, `hacienda_hub.gd`, `tools/validate_data.py`, `tests/test_sfx.gd`
- Done when: [x] audio buses (Master, SFX, UI, Music, Voice) and `Sfx.play(id)` from data (50 ids, 109 files from 5 CC0 packs, `assets/audio/CREDITS.md`); [x] every button clicks (hover tick, "no" when disabled); [x] combat, expedition and hub events have sounds; [x] volume slider + mute remembered in `user://settings.cfg`; [x] validator checks files, metadata and ids; [x] tests (`test_sfx`); [ ] the owner's ear (mix and choices)

### P4-04b · M · Music (owner: later)
- Status: `todo` · Depends: P4-04a (the Music bus and the volume card), P10-19 (at the very end, owner 2026-12-26)

### P4-04c · M · Narrator lines and voices
- Status: `todo` (the owner asked for it on 2026-12-26; the texts first, P4-04d) · Depends: P4-04a (the Voice bus), P4-04d, and P10-01 to P10-18 (audio at the very end, owner 2026-12-26) · Spec: `08`

### P4-04d · M · Class lines for the moments that had none (owner 2026-12-26, before any voice)
- Status: `review` (Claude Code, `claude/p4-04c-voices-deb270`, 2026-12-26: the owner has to read the lines) · Depends: P9-11 · Spec: `08` §2.1, `03` "Voices"
- The owner saw what the heroes say and when, and asked for more class lines before recording, and for all of it to go in 0.8.3-beta. No class had a line of its own for a Quebranto, a broken hero's turn, a new compadres or a new pleito, and nobody spoke when an ordinary fight started or a signature skill was used.
- Files: `data/barks.json`, `scripts/domain/barks.gd`, `scripts/combat/combat_controller.gd`, `tools/validate_data.py`, `tests/test_barks.gd`, `locale/`
- Done when:
  - [x] Every class has at least 5 lines of its own for each of the 17 moments (owner 2026-12-26), right for a man or a woman, in Spanish and English
  - [x] Validator and tests pass
  - [ ] The owner read the lines

---

## P5 — Slice validation (roadmap Phase 2 exit)

### P5-01 · M · Local telemetry log
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17) · Depends: P3-01
- Files: `scripts/autoload/telemetry.gd` (new autoload), `project.godot`, `scripts/autoload/game_state.gd` (`colones` setter, `week_colones_*`, `log_mission_end`, `_log_week`, spike hook, save v11), `scripts/domain/stress_system.gd` (`spike_hook`), `scripts/expedition/expedition_screen.gd` (`_end_expedition`), `tools/playtest_campaign.gd` (`--telemetry`), `tools/telemetry_report.py` (new), `tests/test_telemetry.gd` (new)
- Done when: [x] `user://telemetry.jsonl` records mission result, stress spikes, colones in/out per week

### P5-02 · L→ split · Balance pass on the P1-09 playtest findings
- Status: split into P5-02a–f (owner 2026-11-14: pulled ahead of P2 and P5-01 to fix the six findings in doc 09 §5). All six are in `review` (2026-11-15). They were done in the order a, b, d, e, c, f: stress and difficulty could only be tuned once food and levelling were right.
- Owner decisions (2026-11-14):
  - Clear rate for the careful bot: about 85–90% on Aprendiz, 70–80% on Veterano, 55–70% on Campeón. The doc 06 target of 55–70% applies to the hardest tier, since the bot plays near-perfectly.
  - Healer stall: dragging-fight stress (Darkest Dungeon's stall penalty).
  - Progression: Darkest Dungeon curve (XP thresholds become per-level costs).
  - Provisions: two recommended kits, short run and full exploration.
  - Recruits are free, as in Darkest Dungeon (2026-11-15).
- Every task reruns `tools/playtest_campaign.gd -- --campaigns 3 --weeks 16` on both routes and compares with the P5-02a baseline in `docs/playtests/`.

### P5-02a · M · Measurement first: a playtest bot that spends like a player
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-14; owner to check that the bot's shopping is how a player would spend) · Depends: P1-09
- Why: part of the "loose economy" in doc 09 §5 is the bot. It bought one skill rank a week and no equipment, so prices can't be tuned against it.
- Files: `tools/playtest_campaign.gd`, `docs/playtests/`, doc 09. No game data changes.
- Done when:
  - [x] `--set path=value` (balance.json overrides, as in `tools/sim_combat.gd`) and `--party id,id,id,id` (forced class mix)
  - [x] The bot takes at most 1 dedicated healer unless `--party` is given
  - [x] The bot buys every affordable skill rank, equipment for empty slots, and stress items for heroes at 50+ stress
  - [x] The report shows stress on returning to the hub, colones by sink, and the clear rate per difficulty
  - [x] Baseline of 3 campaigns × 16 weeks on both routes saved in `docs/playtests/`
- Result (doc 09 §6): with a spending bot the bank stays at 5–12k through week 16, so the economy was not the problem. The game is still too easy (93 of 96 cleared), stress is held under 50 by free relief skills, and the longest stalls came from Campesinos healing, not only from healer-heavy parties.

### P5-02b · S · Dragging-fight stress
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-14; owner to feel a long fight: does the warning read clearly, and are 8 and 12 rounds the right moments?) · Depends: P5-02a · Spec: `01` §3
- From round `combat.drag_round` (8; `combat.drag_round_boss` 12 against a boss) every living hero gains `combat.drag_stress` (4) at the start of the round, plus `combat.drag_stress_step` (2) per round after. Rule in `scripts/domain/stress_system.gd` (`drag_stress`, `apply_drag`), called from `_start_round()` in `scripts/combat/combat_controller.gd`.
- Also in this task:
  - A second Colapso in the same fight is a death roll, and dragging stress on a hero already at 200 is a Colapso (doc 01 §3.4). Without it two heroes revived each other for ever.
  - The boss threshold (12) is separate because boss fights average 7–10 rounds.
  - `tools/sim_policy.gd`: the smart bot plays to finish once a fight is about to drag. `tools/sim_combat.gd`: `--party` and `--log-long N`. `tools/playtest_campaign.gd`: the bot retreats after losing two heroes on the expedition, not whenever two or fewer are alive.
- Done when:
  - [x] With `--party abuela,abuela,abuela,curandero` no fight passes 20 rounds (longest 12; with three Campesinos and an Abuela, 13)
  - [x] `tools/sim_combat.gd` reports 0 chains past 40 rounds (starting party and both stall-prone parties, 10,000 chains each)
- Result (doc 09 §6, doc 10): longest fight 58 → 23 rounds in the standard playtest; all 96 expeditions cleared, so the game is easier for the bot than before. One boss fight still reached 23 rounds.

### P5-02c · M · Stress pass
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner to play a full-route expedition and judge whether stress now matters without being unfair) · Depends: P5-02b, P5-02e · Spec: `01` §3, `04` §4
- Done after P5-02d and P5-02e, not before: while half the full route's hunger stops were short of food, stress could not be tuned (the first try did nothing on the direct route and wrecked the full one).
- What changed:
  - `data/skills.json` `stress_relief`: *No Me Tumban* 5 → 2, *Círculo de Tiza* and *Humo de Hierbas* 6 → 3, *Regaño Santo* 12 → 8, *Rezo de Nicoya* 3 → 2.
  - `enemy_stress` per difficulty in `data/progression.json`: 1.5 / 2.0 / 2.25. It scales the stress of enemy skills (`stress_mult` on the enemy; `combat_controller.gd`), not the extra stress of an enemy crit. Shown in the hub's difficulty tooltip; checked by the validator.
  - Enemy basic-attack stress in `data/enemies.json` was not needed.
- Done when (full route):
  - [ ] Top hero's stress at the end 60–80 (measured 83; 55 on the direct route)
  - [x] A resolve check in about 1 of 3 expeditions (26 of 72; 9 of 72 on the direct route)
  - [x] Party average back at the hub 30–50 (38; 28 on the direct route)

### P5-02d · S · Darkest Dungeon XP curve
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner to judge whether Campeón in week 15–17 is the pace wanted) · Depends: P5-02a · Spec: `01` §6.1
- `xp_thresholds` `[0, 2, 10, 24, 48, 84, 132]`, Pura Vida about 20% lower (`[0, 2, 8, 19, 38, 67, 106]`); XP per expedition stays 4 / 8 / 16. `SAVE_VERSION` 10: on load a hero's XP is raised to the threshold of their level, so nobody loses a level.
- Done when:
  - [x] Veterano around week 7 and Campeón around week 15 in the playtest (weeks 7–9 and 15–17; the spread is the bot resting heroes)
  - [x] `tests/test_progression.gd` covers the curve and the migration (`tests/test_town_events.gd` the Pura Vida curve)
  - [x] Doc 01 §6.1 and doc 13 updated

### P5-02e · M · Two provision kits
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner to try the prompt before leaving the hub) · Depends: P5-02a · Spec: `01` §4.6, `04` §3.1
- Region `provisions` is `{ "short": {...}, "full": {...} }`. Sótanos: 10 gallo pinto + 3 candelas (1,050 ₡) and 16 + 5 (1,700 ₡); Bosque 9 + 3 and 14 + 4 (an estimate; Bosque is not in the slice). `GameState.missing_provisions(region, kit)` / `buy_missing_provisions(region, kit)`; the hub prompt lists both kits with a button for each and asks nothing when the full kit is covered; the validator requires both; the bot buys by `--route`.
- Also in this task (tools only): the bot steps back into position when it can't attack, and plans its party per difficulty (`_plan_party` in `tools/playtest_campaign.gd`).
- Done when:
  - [x] Full-route hunger stops short of food fall from about half to under 10% (2%: 3 of 152)
  - [x] Both kits covered by a test (`tests/test_expedition_systems.gd`, where the provision checks already were)
- Result (doc 09 §6): with food sorted and the bot fixes, 144 of 144 expeditions are cleared and stress comes back at 12–16.

### P5-02f · M · Economy and clear-rate tuning
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner decisions listed in the handoff of that date) · Depends: P5-02c, P5-02d, P5-02e
- What changed:
  - **Recruits are free** (owner 2026-11-15, as in Darkest Dungeon): `hire_cost` removed from `data/heroes.json`; `GameState.hire_cost` is 0 except for a hero a town event prices (`hire_veteran`). With paid recruits every full-route campaign went bankrupt after its first wipes.
  - Enemies per difficulty in `data/progression.json`, PV / damage: Aprendiz ×1.1 / ×1.2, Veterano ×1.75 / ×1.6, Campeón ×2.4 / ×2 (were ×1 / ×1, ×1.22 / ×1.12, ×1.46 / ×1.24).
  - *Sopa Milagrosa* heals 1–3 (was 2–4).
  - Rewards, the Iglesia and the EBAIS were not changed: the bank no longer piles up.
  - Tools: `tools/sim_combat.gd --level N --ranks R --gear` and `tools/playtest_campaign.gd --start-level N --start-ranks R --start-gear K --start-colones C` measure one difficulty on its own; the bot keeps a core team and two free spares.
- Done when:
  - [ ] Clear rates in the owner's bands: Aprendiz 91% (band 85–90), Veterano 86% (band 70–80; 64% full route, 96% direct), Campeón 4 of 5 (band 55–70; too few). See the note below.
  - [x] The Iglesia and stress items take at least 10% of weekly spending on the full route (12%; 7% on the direct route)
  - [ ] Colones after week 8 between 8k and 15k (measured 4.2–8.0k: the economy is now tight, and all 12 campaigns are solvent in week 24; loot was not raised)
  - [x] Before/after tables in doc 09 §6 and doc 10
- Why the later tiers are not pushed to the bottom of their bands: the bot retreats only after two heroes are down, so its failures are wipes. Veterano on the full route already loses 1.5 heroes per expedition at a 64% clear rate, against doc 04 §4's one death every 5–8 missions. Lowering the clear rate further this way would cost several heroes per expedition. Reaching the bands needs a decision first (see the handoff): a bot and a player who retreat earlier, or a retreat that keeps part of the loot.
- Known limits: Campeón has almost no data (no full-route campaign reached it in 24 weeks); the first six weeks of a campaign are still never lost (36 of 36).
- Parallel pass (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-17, made without knowing about P5-02a–f): bot campaigns that never bought gear, tuned to 71% success (doc 09 §7). **Superseded by the 2026-11-17 merge**: its difficulty and stress numbers were dropped for P5-02a–f's. Two parts were kept:
  - `hub.idle_stress_relief` (15 stress off a hero home all week without a booking; replaces the misas the bot relied on, since the group misa is gone, owner 2026-11-16);
  - the campaign bot's Iglesia/Cantina bookings.
  The re-measurement after the merge is in the handoff.

### P5-07 · M · Rebalance after the 2026-11-17 merge
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): Aprendiz `enemy_hp` 1.0, `enemy_dmg` 1.0, `enemy_stress` 1.15; EBAIS 12 ₡/PV; rest at home 20 · Depends: —
- Spec: doc 04 §4–§5, doc 09 §6–§7; the merge handoff (2026-11-17 (11))
- Why: P5-02a–f tuned the difficulty table and the support skills' stress relief on a game with a cheap weekly group misa. The misa is gone (owner 2026-11-16); stress relief is now the Iglesia/Cantina (a week off per hero), resting at home (15) and the Clínica. The merged game measured 19%, then 29% success after the bot rotated frayed heroes; mostly retreats. Money is about 2.0k in and 2.4k out a week.
- Done when: [x] bot runs (6 seeds, 144 expeditions; 2 seeds proved too noisy) back in the doc 04 bands: 58% cleared, 0.19 deaths/expedition, ₡ in 2946 / out 3118 a week (docs/playtests/2026-11-19-p5-07.md) (55–70% success, deaths 1 per 5–8 missions, weekly money in ≈ out); likely levers: Aprendiz `enemy_stress` (1.5), the support skills' `stress_relief`, Iglesia/Cantina prices or relief, `hub.idle_stress_relief`

### P5-08 · S · Retune Veterano and Campeón for the game without the group misa
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): scope widened to all three tiers — P5-07 aimed Aprendiz at 55–70%, but the owner's bands are per tier (Aprendiz 85–90, Veterano 70–80, Campeón 55–70; line "Clear rate for the careful bot" above) · Depends: P5-07
- Why: P5-07 retuned Aprendiz only; 8-week bot campaigns played 139 of 144 expeditions there. The Veterano/Campeón rows of `data/progression.json` are still the P5-02c/f values from the misa era.
- Done when: [x] each tier in the owner's band for the careful bot: Aprendiz 91% (6 seeds, fresh campaigns), Veterano 80%, Campeón 63% (4 seeds each, tier-start runs); docs/playtests/2026-11-19-p5-08.md. Not done: a 24-week run (parties that reach Veterano in an 8-week campaign cleared 7 of 22) — see P5-09

### P5-09 · S · 24-week campaigns on the P5-08 numbers
- Status: `done` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): Veterano ×1.15/×1.1/×1.3, Campeón ×1.6/×1.4/×1.65 · Depends: P5-08
- Why: P5-08 measured Veterano and Campeón with parties started at the tier. Parties that reach Veterano inside an 8-week campaign have fewer ranks and less gear and cleared only 7 of 22 there.
- Done when: [x] 24-week runs on 6 seeds (18 campaigns): Veterano 70%, Campeón 63% (7 of 18 campaigns reached it), 0.14 deaths/expedition, money in ≈ out (docs/playtests/2026-11-19-p5-09.md). Moving up is forced by the level ranges, so "wait longer" was not an option; Veterano/Campeón are now sized for the party that arrives

### P5-10 · M · Enemy drops + battle victory card (owner 2026-11-19)
- Status: `review` (Claude Code, `claude/p3-03-followup-48gkar`, 2026-11-19): owner to play · Depends: —
- Files: `data/enemies.json` (`drops`), `data/balance.json` (`drops.*`), `scripts/domain/loot_drops.gd` (new), `scripts/autoload/game_state.gd` (`roll_drops`), `scripts/expedition/expedition_screen.gd` (`_show_battle_result`, `_card_dialog`), `tools/validate_data.py`, `tests/test_enemies.gd`, `tests/test_ui.gd`, `AGENTS.md`
- Spec: owner "add a victory screen; make some enemies drop loot some times, balanced for each enemy and the run; the more powerful the enemy the better the loot; each enemy can drop 3 different items with different percentages; only 1 at a time and most of the times they won't drop; in the victory screen show the things gained/lost after the battle"
- Done when: [x] 3 themed drops per enemy, one roll, at most one item; [x] chance by strength (vermin ~15% … bosses ~70%) × difficulty × Luz/event loot, capped; [x] a card after every won fight: colones, drops (and what didn't fit), each hero's PV and stress change, fallen, new Quebranto/Virtud; boss drops go to the expedition's victory screen; [x] validator + tests; [ ] owner feel check (bot: Aprendiz 96% on 4 seeds, slightly above the 85–90 band: drop chances are the knob)

### P5-11 · M · Retune Veterano and Campeón for the upgraded game
- Status: `done` (Claude Code, `betomm/hopeful-hopper-ope58w`, 2026-11-21; `docs/playtests/2026-11-21-p5-11.md`) · Depends: P3-14, P3-16, P3-18, P3-21 (owner 2026-11-21: after P3-05b, so the Feria is in the measured economy)
- Why (2026-11-20, docs/playtests/2026-11-20-p3-upgrades.md): with building upgrades, Reliquias and tiered prices, 24-week bot campaigns clear Veterano 86% (band 70–80) and Campeón 49% on 39 expeditions (band 55–70; 0.33 deaths there). Cheaper, stronger relief and rank 4 make Veterano easier; the rank cap (Maestría needed for 4–5) and ×1.8 relief make Campeón harder, and more campaigns now reach it.
- Lever: Veterano / Campeón `enemy_hp` / `enemy_dmg` / `enemy_stress` in `data/progression.json`, or the Maestría / tier-price numbers; owner: no reward changes. Same setup as P5-06 (6 seeds × 3 × 24 weeks, full route; scratchpad `run.sh` + `agg.py` were used — rewrite them if the scratchpad is gone).
- Done when: [x] Veterano 70–80% and Campeón 55–70% cleared with ≥ 30 Campeón expeditions, deaths ≤ 0.3, ≥ 17 of 18 campaigns solvent in week 24 — kept Veterano ×1.18 / ×1.13, Campeón ×1.65 / ×1.44: 77% / 65% (63 exp. on 36 campaigns), deaths 0.15, 34 of 36 solvent (12 seeds; 6 proved too noisy)


### P5-12 · M · Sótanos difficulty check against the per-tier bands (owner 2026-11-24)
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-24; `docs/playtests/2026-11-24-p5-12.md`) · Depends: P1-15, P5-11, P3-05e, P3-17
- Why: P1-15's `--missions 40` gave Aprendiz 95% (fresh week-1 parties) and Veterano 88% (synthetic level-3 party) and compared both with doc 06's 55–70%. Owner 2026-11-24: the target is the **per-tier bands** (Aprendiz 85–90%, Veterano 70–80%, Campeón 55–70%), each on the measurement it was tuned with: Aprendiz on fresh 8-week campaigns (P5-08), Veterano/Campeón on 24-week campaigns with 12 seeds (P5-11). Taller weekly stock (P3-05e) and P3-17 came in since.
- Lever: `data/progression.json` `difficulties[].enemy_hp / enemy_dmg / enemy_stress`, only for tiers out of band; no reward changes.
- Done when: [x] baseline on current main: Aprendiz 89.9% (fresh 8-week, in band), Veterano 62.5% (24-week, below), Campeón 67.9% (in band); `--missions` 97.5% and tier-start 92–96% read high; [x] every tier in band: Veterano enemies ×1.1 / ×1.06 (were ×1.18 / ×1.13) → 74.9% on 311 expeditions, deaths 0.17, 34 of 36 solvent; Campeón 62% pooled over 161 expeditions (49% on 49 in the kept run: noise, data unchanged); Aprendiz unchanged; [x] `docs/playtests/2026-11-24-p5-12.md`, doc 01 table, doc 09 §8, doc 10 "Mission success", `progression.json` doc
- Result: the Sótanos was not too easy; Veterano had become too hard after the Taller's weekly stock (P3-05e), and got easier.
### P5-03 · S · 3-loop new-player playtest + slice sign-off
- Status: `todo` · Depends: all P2–P5
- Done when: [ ] Roadmap Phase 2 exit criteria checked by owner → Current phase = Alpha (break down roadmap Phase 3 into P6+ tasks then)

### P5-04 · M · Retreat from a fight ("Retirada")
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner to try a retreat in a fight that is going badly) · Depends: P5-02f · Spec: `01` §5.3
- Why (owner 2026-11-15): failing should be cheaper than dying. Retreating on the map already kept every colón and item found, but there was no way out of a fight, where nearly all deaths happen.
- Rule: on a hero's turn, "Retirada" works with `combat.retreat_chance` (0.75; a failed try spends the turn), costs every living hero `combat.retreat_stress` (10) and takes the party back to the room it came from; the room keeps its enemies. Not from a night ambush. `CombatResolver.roll_retreat`, `combat_controller.gd` `retreat()` / `combat_fled`, `GameState.previous_node_id` / `retreat_to_previous_room()`, `expedition_screen.gd` `_on_combat_fled`.
- Also: the "Abandonar expedición" tooltip and ending line now say what the party keeps; the action row shrinks its icons when it holds nine; a retreat icon; `tools/screens/battle_screenshot.gd` saves `battle_actions.png`.
- Done when:
  - [x] `tests/test_retreat.gd` (13 checks: failed try, good retreat, room not cleared, enemies back at full PV, no retreat from an ambush)
  - [x] The button and the action row checked in a screenshot
  - [x] Doc 01 §5.3, doc 13, AGENTS.md §3 and §4

### P5-05 · S · A bot that retreats (tools only)
- Status: `review` (Claude Code, `betomm/happy-faraday-5yrmcr`, 2026-11-15; owner to say whether these are the moments a player would retreat) · Depends: P5-04
- `tools/sim_policy.gd`: the smart bot calls a retreat when a hero has died in this fight, two heroes are Al Borde, or the fight drags with someone at 150+ stress (`--no-retreat` in `tools/sim_combat.gd` turns it off; the sim counts retreats). `tools/playtest_campaign.gd`: the bot goes home after a Retirada and after one death on the map (was two), pays for up to three misas a week, and reports abandoned expeditions with the loot kept.
- Done when: [x] 3 × 24 weeks on both routes with no data change saved as `docs/playtests/2026-11-15-retreat-{full,direct}.md`
- Result (doc 09 §6): heroes lost per expedition fell from 0.76 to 0.18 (full) and 0.25 to 0.06 (direct). The direct route is near the bands (94% / 96% / 55%). The full route is a stress spiral: 28 of 72 cleared, parties leaving the hub at 84 stress.

### P5-06 · M · Retune Veterano and Campeón
- Status: `done` (Claude Code, `betomm/relaxed-darwin-k1c6iz`, 2026-11-20): tiers and deaths in band after P5-10 drops, no data change; owner 2026-11-20: the week-24 target is "solvent (≥ 500 ₡)", not a 4–8k bank · Depends: P5-05, P3-03
- Why blocked (2026-11-15): with retreating bots the full route is a stress spiral (the Iglesia removes 10 per misa), so harder enemies would only deepen it. And three campaigns per route swing by 15–30 points between identical or near-identical settings (doc 09 §6), which is more than the change this task is after. Run about ten campaigns per setting (`--campaigns 10`, about 1.5 hours per pair of routes) once P3-03 is in. A try at `hub.iglesia_relief` 20 and 30 was inconclusive and was not kept.
- Lever: `enemy_hp` / `enemy_dmg` / `enemy_stress` for Veterano and Campeón in `data/progression.json`; Aprendiz only if the P5-05 reference moves it out of 85–90%. Tier-start runs first (`--start-level 3 --start-ranks 3 --start-gear 2 --start-colones 6000` and `--start-level 5 --start-ranks 4 --start-gear 4 --start-colones 9000`, 4 × 8 weeks per route), then one 3 × 24-week pair.
- Owner 2026-11-15: keep the economy tight (no reward changes), the event veteran stays at 6,000 ₡, bosses keep dragging from round 12.
- Done when: [x] Veterano 70–80% and Campeón 55–70% cleared (P5-08/P5-09; re-measured after drops: Veterano 72%, Campeón 74% on 19 expeditions, P5-08 tier-start 63%; full route — the direct route was not re-run) [x] heroes lost per expedition at or under about 0.3 (0.11) [x] campaigns solvent in week 24 (owner 2026-11-20: ≥ 500 ₡; the 4–8k bank band was dropped because the bot spends to its reserve): 17 of 18 solvent (7 of 18 in 4–8k, median 2.7k) [x] doc 01 §6.1 (P5-09), doc 09 §8 updated; docs/playtests/2026-11-20-p5-06.md

---

## Later (not broken down yet)

Roadmap Phase 3 (Alpha) is broken down below as P6 (owner 2026-11-26). Phase 4 (Beta/polish) and Phase 5 (Launch) are not broken down yet: do that near the end of P6.

Additions beyond the roadmap (mission types, hero voices, new game+, bestiary, English…) are in P9 at the end of this file (owner 2026-12-21).

---

## P6 — Alpha (roadmap Phase 3)

**Owner 2026-12-19: "do EVERYTHING that is pending without asking for my opinion … except music and voices; don't stop until all are done."** Agents take the smallest reasonable default on every open question, pick art seeds themselves, and list each such call in the handoff under *Decided for the owner* so the owner can overturn it at the end; `review` tasks stay `review` (a human still has to play them), and the final handoff carries one checklist for them.

Owner 2026-11-26: plan Alpha now; P5-03 (the owner's slice playtest) and the `review` tasks stay open, and P6 can start alongside. Scope (doc 06 §3): 4–5 regions, 16 classes, the complete enemy family matrix, a regional boss ladder and portal preconditions, 120+ curios/events, full meta progression, difficulty tiers, narrative chapters through the portal reveal, balance pass #1. Exit: all core systems feature-complete; the campaign playable from start to the final arc (placeholder polish is fine); crash-free > 98% in internal sessions.

Starting point (2026-11-26): 1 generated region (Sótanos; `data/regions/bosque.json` is an early 8-room hand map with no enemy pool); 8 of 16 classes (doc 03 nos. 1–6, 9, 10); 15 enemies (*La Segua* boss and *Nuboso spectre* exist, unused); 37 dungeon events (27 curios + 10 traps; the 58 town events are separate); one material (Reliquias); difficulty tiers as multipliers; no region unlocks, story chapters or final arc.

Owner decisions 2026-11-26: **Bosque Nuboso is the first new region**, then Cañaverales. **Class 7 stays the Shaman Bribri as doc 03 has it** (doc 08's "caricature of Indigenous peoples" clause removed by the owner); write and draw it respectfully. **Art is generated in the cloud on CPU** (as P4-08 / P3-05e), every PNG with its `.metadata.json`; the owner may redo favourites on their GPU.

Order: P6-01 → P6-02/03/04/06 → P6-10 and P6-20 (in parallel) → P6-05, P6-11, P6-21, P6-22 → P6-12, P6-23, P6-24, P6-14 → P6-13, P6-30, P6-40, P6-41 → P6-42, P6-50 → P6-51 → P6-52, P6-53 → P6-60.

Every region task includes: the generator and pools; 8–10 enemies following doc 05 §2.7 (one basic attack + 1–3 specials, Tico names, elements, 3 drops) with families (P6-03); an apex boss with its Veterano/Campeón variants (P6-06); an elite pool; ≥ 20 region curios/traps; provisions kits; a region background, room art and enemy portraits/sprites (CPU); sim and bot balance to the tier bands (Aprendiz 85–90, Veterano 70–80, Campeón 55–70). Every class task includes: 4 starting + 3 learnable skills with Tico names (P3-17 rules), 6 class camp skills, names_m/f ≥ 15, class_names, ranks, portraits and battle sprites for both sexes (CPU), and a sim showing the class is viable next to the existing 8.

### P6-01 · L · Region framework
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-26): owner to look at the region picker · Depends: — · Spec: `05` §1, §4; `01` (regions)
- Region progression (doc 05 §4: Sótanos → Bosque or Cañaverales → Pueblo Fantasma → Ruinas Volcánicas → Portal), unlocked by apex clears; the hub's region picker shows locked regions and why.
- One region template for every region file: generator, enemy/elite pools, boss, roaming, provisions kits, light, background, and a per-region event pool (curios/traps tagged with `regions`).
- `data/regions/bosque.json` rebuilt on the generator (placeholder pools until P6-10).
- Built: `data/regions.json` (order, `unlock` cleared / cleared_any / cleared_count, `wip`), `scripts/domain/region_progress.gd`, `GameState` (`regions_cleared`, `region_rows`, `region_unlocked`, `region_lock_reason`, `record_region_clear` in `complete_mission`), hub picker with locked regions and their reason, "Se abre una región nueva" on the victory screen, region `background` / `combat_background` / `boss_name`, `bosque.json` on the generator (placeholder pools, `wip`). Per-region events already were `generator.curios` / `traps`, so no tags were needed.
- Done when: [x] unlock rules in `scripts/domain/` + `GameState`; [x] picker UI; [x] region events (generator lists); [x] save v20 (`regions_cleared`) with the v19 fixture; [x] validator checks the region list and every region file; [x] tests (`test_regions`)

### P6-02 · M · Region hazards
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-26) · Depends: P6-01 · Spec: `05` §1
- A small data vocabulary for region-wide rules: poison flora on moves, a low-light ambush spike, fire-spread rooms, forced-movement terrain, cult totems that buff enemies, heat-stress pulses, eruption telegraphs, false exits, party-split events. Rules in `scripts/domain/region_hazards.gd`; outcomes through `GameState.apply_event_outcome`.
- Built: `hazards` in region files (triggers move / fight_start / camp, light bounds), `scripts/domain/region_hazards.gd`, `GameState._roll_move_hazards` / `roll_fight_hazards` / `region_ambush_bonus`, outcomes `shuffle_party` and `send_back`, combat start applies fight hazards (stage units kept with their heroes after a shuffle), result card on entering a room, region tooltip and expedition-start lines, Bosque placeholders, `playtest_campaign.gd --region`. Party split is left to P6-12.
- Done when: [x] each hazard kind in data + rules + validator (poison flora / heat / rocks / eruption / fire as move outcomes; totems and shifting ground at fight start; low-light ambush at camp; false exits); [x] shown to the player (result card, log lines, region tooltip, expedition start); [x] tests (`test_region_hazards`); 6 bot expeditions in the Bosque ran clean

### P6-03 · M · Enemy engine for the new rosters
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-26) · Depends: — · Spec: `05` §2, §3
- Enemy families (`family`: espantos, culto, bestias, penados, infernales) with hero bonuses against a family; size-2 enemies (take two positions); illusion clones; armor phases; stealthy enemies (Agazapado).
- Built: `family` on all 15 enemies + `families` names; hero `vs_family`; `size: 2` in `formation.gd` (`size_of`, `slots_used`, `positions_of`), `GameState.expand_packs` / `enemy_size`, summons; wider stage box (`battle_unit._large`); `phases` (`_check_phases`) with mirror images (`_spawn_clones`, illusion punish, `_dispel_lone_illusions`, no drops); enemy panel shows family / large / reflection; skill tooltips show `vs_family`. Stealth was already there (Agazapado). No enemy uses size, phases or clones yet: the region tasks will.
- Done when: [x] each mechanic in the combat controller + data + validator; [x] every existing enemy gets a family; [x] sim runs clean (Sótanos 2000 fights per room kind: 100 / 100 / 99.9%, as before); [x] tests (`test_enemy_engine`)

### P6-04 · M · Hero engine for the new classes
- Status: `review` · Depends: — · Spec: `03` nos. 7, 8, 11–16
- Self-moving attacks (lunge forward, strike while stepping back), multi-target hero skills, bonuses after moving, trap-disarm and post-fight loot bonuses from skills, a trinket-boost buff, scouting (reveal rooms on the map).
- Done when: [x] each mechanic in data + rules + validator; [x] combat bar and tooltips show them; [x] the sim policy can use them; [x] tests
- Result: skill keys `self_move`, `after_move`, `target: "enemies"`, `pierce_pct`, `vs_large_pct`, `on_kill`, `trinket_boost_pct`, `expedition_buff` (mods `trap_pct` / `loot_pct` / `scout_pct`; `balance.json scouting.max_pct`), listed in doc 03. No class uses them yet (P6-21–23). `tests/test_hero_engine.gd`.

### P6-05 · M · Materials: Fragmentos Infernales
- Status: `review` · Depends: P6-10 · Spec: `04` §1.3, `02` §11
- Sources: roaming kills, bosses, the Ruinas, Campeón expeditions. Sinks: gear rank 5 and late upgrades, where the docs ask for them instead of Reliquias. A hub counter beside colones and Reliquias.
- Done when: [x] sources and sinks in data; [x] counter in the hub; [x] save + fixture; [x] bot spends them; [x] tests
- Result: `GameState.fragmentos` (save v21, fixture `save_v20.json`), shown beside colones and Reliquias. Sources: the region boss 0 / 1 / 2 by difficulty, the roaming mini-boss 1, curio outcome `fragmentos` (the Ruinas add more in P6-13). Sinks: Taller rank 5 (2, was a Reliquia) and Maestría de Oficio's last level (1). The bot buys through the same block checks. `tests/test_fragmentos.gd`. Defaults chosen by the agent (owner to confirm in the playtest).

### P6-06 · M · Boss ladder
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-26) · Depends: P6-03 · Spec: `05` §3
- Every region boss gets a Veterano and a Campeón variant that adds a mechanic (not only bigger numbers); a boss-tier data shape; the Mayordomo gets his variants first.
- Built: `tiers` on enemies (`scripts/domain/boss_tiers.gd`, `GameState.make_enemy`), fight-start log line, enemy panel "variante …", validator checks every tier's merged skills; the Mayordomo's Veterano (50% phase) and Campeón (*Agua de la bodega*, darkness every 3, 3 servants) variants.
- Done when: [x] data shape + validator; [x] Mayordomo variants; [x] sims per tier (Aprendiz 100 → 100, Veterano 100 → 99.8, Campeón 99.5 → 98.5%; 2000 boss fights each); [x] tests (`test_boss_tiers`)

### P6-10 · L · Bosque Nuboso Maldito
- Status: split into P6-10a–c (2026-11-26: content, art, balance) · Depends: P6-01, P6-02, P6-03, P6-06 · Spec: `05` §1.2, §3.1
- Region level 1. Boss *La Segua de Niebla* (stress charm, mirror-image phases). Stealthy, dodgy enemies and stress pressure; fog routes, poison flora, low-light ambushes. Rewards: quirk and ritual components, scouting value.

### P6-10a · L · Bosque content
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-26) · Depends: P6-01, P6-02, P6-03, P6-06
- 8 new enemies + the Espectro de niebla and La Segua (phases with mirror images, Veterano/Campeón variants), pools and squads, region hazards, ≥ 20 Bosque curios/traps, drops, provisions.
- Done when: [x] roster in `data/enemies.json` (8 new; doc 05 §1.2 table); [x] La Segua phases + tiers (PV 85 → 70; mirror images copy only her basic attack); [x] pools, squads, hazards in `bosque.json`; [x] ≥ 20 Bosque events (15 curios + 6 traps new, 23 + 7 in the region lists); [x] sim and bot run clean (fixed a crash when mirror images appear mid-attack); [x] tests (`test_regions` Bosque checks)
- Sim, boss fights in the Bosque, 2000 each, party at the region's level: Aprendiz (level 1, rank 2) 99.4%, Veterano (level 4, rank 3, gear) 88.0%, Campeón (level 6, rank 4, gear) 45.5% → P6-10c. Regular and elite fights 99.6–100%. Bot `--missions 8 --start-level 1 --start-ranks 2`: 7 of 8 cleared.

### P6-10b · M · Bosque art (CPU)
- Status: `review` (owner look in game; art picked by the owner 2026-11-26/27) · Depends: P6-10a
- Portraits and the 6 battle poses for the 8 new Bosque enemies (`tigrillo_bruma`, `danta_embrujada` (large: wider), `mono_congo_poseido`, `sapo_quebrada`, `llorona_del_rio`, `viejo_del_monte`, `brujo_de_la_montana`, `lenador_penado`), region exploration and combat backgrounds; `tools/art_manifest.json`, `tools/sd_local.py`, `tools/sd_sprites.py` (CPU: `pip install` torch + diffusers, model download), every PNG with metadata. Dungeon curios have no pictures (only town events do).
- Done when: [x] enemy portraits + sprites; [x] backgrounds set in `bosque.json`; [ ] owner look
- Result (2026-11-27): 8 portraits (each the owner's pick of 4; the Danta repainted from an owner-supplied tapir photo with a canny outline guide; the Leñador's axe painted in and his face paled by hand), 48 battle sprites (Danta on a wide 768×512 canvas, mirrored; humanoid sheets cleaned of neighbour-cell leftovers), exploration + combat backgrounds set in `bosque.json`. `sd_sprites.py` gained per-character `size`, `dead_rotate` and `mirror`. `tools/screens/bosque_screenshot.gd` shows the map and three fights. Open: the four beasts' idle/attack/cast/hurt/ailment barely differ (img2img from idle); redo attack/hurt/ailment with stronger prompts if the owner wants (about 25 min on CPU).

### P6-10c · M · Bosque balance and opening
- Status: `review` (owner playtest) · Depends: P6-10a, P6-10b
- Sim and bot runs for parties arriving from the Sótanos (level 1–2 on Aprendiz; Veterano/Campeón tier starts at the region's level: 4 / 6), each tier inside its band; then remove `wip` from `data/regions.json` so the Bosque opens after the Mayordomo. Start point (P6-10a): La Segua's Campeón variant is far too hard (45.5% boss wins vs the Mayordomo's 98%); Veterano 88%.
- Done when: [x] bands met (report in `docs/playtests/`); [x] `wip` removed; [ ] owner playtest
- Result (2026-11-27): La Segua splits into one mirror image at 60% PV (was two); boss sim Aprendiz 99.9% / Veterano 97.2% / Campeón 83.7% (was 99.4 / 88.0 / 45.5). Same bot runs on both regions (3 × 8 weeks, seeds 1–4): Bosque Veterano 93.8% (Sótanos 100%), Campeón 74.0% (71.9%), Aprendiz with parties at the level the Sótanos leave them 100% (95.8%); fresh level-0 parties 69.8% (87.5%), but they can't reach the Bosque. Bosque opened. Report: `docs/playtests/2026-11-27-p6-10c.md`.

### P6-11 · L · Cañaverales Profanados
- Status: split into P6-11a (content, done), P6-11b (art), P6-11c (balance + opening) · Depends: P6-10, P6-02 · Spec: `05` §1.3, §3.1
- Region level 1. Boss *Capataz de Ceniza* (field hazards, forced movement). Swarms, bleed, midline disruption; fire spread, forced-movement terrain, cult totems. Rewards: colones, upgrade materials.

### P6-11a · L · Cañaverales content
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-27) · Depends: P6-10, P6-02
- 9 new enemies + 2 Sótanos cultists, the Capataz de Ceniza with Veterano/Campeón variants, pools and squads, hazards, ≥ 20 events, region file (still `wip`).
- Done when: [x] roster in `data/enemies.json` (doc 05 §1.3 table); [x] Capataz with summons, field cycle, tiers; [x] pools, squads (two swarm packs, a large Buey), hazards in `data/regions/canaverales.json`; [x] ≥ 20 events (15 curios + 6 traps new, 19 + 8 in the region lists; 2 curios give Reliquias); [x] sim and bot run clean; [x] tests (`test_regions` Cañaverales checks)
- Sim, 2000 fights each, party at the region's level (1/4/6, ranks 2/3/4, gear above Aprendiz): regular and elite fights 99–100% on every tier; the Capataz 98.8% / 96.5% / 74.0% (first draft 98.2 / 95.1 / 54.1: the Campeón block no longer brings more Quemadores, Humo de trapiche stress 6→3, Quema del cañal 6→4, PV 75→65). Bot `--missions 8 --start-level 1 --start-ranks 2`, seeds 1–2: 7 of 8 each, no script errors.

### P6-11b · M · Cañaverales art (CPU)
- Status: `review` (owner look in game) · Depends: P6-11a
- Portraits and 6 battle poses for the 9 new enemies (`machetero_de_zafra`, `quemador_de_cana`, `rata_canera`, `zompopas_de_mayo`, `boyero_maldito`, `espantapajaros_del_canal`, `buey_de_ceniza` (large: wide canvas, `size` in the manifest), `rezadora_del_porton`, `tulevieja`) and the boss `capataz_de_ceniza`; exploration and combat backgrounds set in `canaverales.json`. Same pipeline as P6-10b (scratchpad venv: CPU torch, diffusers, rembg, controlnet_aux, opencv); show the owner every picture.
- Done when: [x] portraits (sprites dropped: owner 2026-11-28, enemies show their portrait only); [x] backgrounds; [ ] owner look
- Result (2026-11-28): 10 portraits, each the owner's pick (Zompopas, Buey and Tulevieja built on reference images with a canny outline guide: an owner-supplied ant photo, CSIRO's CC BY 3.0 zebu photo, an owner-supplied harpy image; the Tulevieja's straw hat drawn by hand and blended), exploration and combat backgrounds set in `canaverales.json`. Owner 2026-11-28: enemies use one picture, their framed portrait, no pose sprites (`ENEMY_POSE_SPRITES = false` in `battle_unit.gd`; the existing enemy sprites stay in `assets/sprites/` unused). `tools/screens/canaverales_screenshot.gd` shows the map and four fights.

### P6-11c · M · Cañaverales balance and opening
- Status: `review` (owner playtest) · Depends: P6-11a, P6-11b
- Same method as P6-10c (`docs/playtests/2026-11-27-p6-10c.md`): the same bot runs on the Sótanos and the Cañaverales, each tier within ±5 points; then remove `wip`. Start point: the Capataz's Campeón variant 74% in the boss sim (La Segua's 83.7%).
- Done when: [x] bands met (report); [x] `wip` removed; [ ] owner playtest
- Result (2026-11-28): the Capataz's fights shortened (one Quemador on every tier, no faster burn at Veterano, burn stress 3; Campeón's Humo de trapiche stress 6), elite party stress lowered (Rezadora 9→7, Tulevieja 10→8), fire hazard 5% / 1 stress. Bot vs Sótanos: Veterano 96.9% (100%), Campeón 78.1% (71.9%), arrival Aprendiz ≈88% over two runs (95.8%); boss sim 99.5 / 98.5 / 83.5%. Opened. Report: `docs/playtests/2026-11-28-p6-11c.md`.

### P6-12 · L · Pueblo Fantasma de Cartago Viejo
- Status: split into P6-12a (content), P6-12b (portraits + backgrounds), P6-12c (balance + open) · Depends: P6-11 · Spec: `05` §1.5, §3.1
- Region level 2. Boss *La Campanera Sin Rostro* (sound-based fear stacks, illusion punish). Fear, illusion clones, stress-to-damage; false exits, possessed relics, party split. Rewards: rare trinkets, archive fragments.
- Owner 2026-11-28: party split = one hero lost a while (a move hazard takes one random living hero out of the next fight; they rejoin after it with some stress).

### P6-12a · L · Pueblo Fantasma content
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-11-28) · Depends: P6-11
- Two engine pieces (stress-to-damage `vs_stress_pct`; party split outcome `lose_hero`), 9 enemies + elites, La Campanera with Veterano/Campeón tiers, ≥ 20 events, region file (`wip`).
- Done when: [x] `vs_stress_pct` + test; [x] `lose_hero` + test; [x] roster (doc 05 table); [x] La Campanera + tiers; [x] region file, hazards, ≥ 20 events; [x] sims and bot clean; [x] tests
- Result: 10 new enemies + La Campanera (doc 05 §1.5 table), 21 new events (19 curios + 7 traps listed), hazards (false exit, party split, night bells). Sim (levels 2/4/6): boss 100 / 96.0 / 81.0% (first draft with an ánimas escort: Campeón 1.6%). Bot `--missions 8 --start-level 2 --start-ranks 2`, seeds 1–2: 7 and 8 of 8, no script errors.

### P6-12b · M · Pueblo Fantasma art (CPU)
- Status: `review` · Depends: P6-12a
- Portraits for the new enemies and La Campanera (owner picks of 4; enemies show only their portrait), exploration and combat backgrounds set in the region file. One SD job at a time.
- Done when: [x] portraits; [x] backgrounds; [ ] owner look
- Result: 11 portraits and 2 backgrounds, every one an owner pick. Plain txt2img kept failing the legend for three: La Campanera (face painted out of the pick, light img2img), the Padre sin Cabeza (head painted out, same), the Carreta sin Bueyes (canny ControlNet from a hand-drawn oxcart line guide; plain prompts drew horses). Steps in each `.metadata.json`. Owner 2026-11-29: no extreme close-ups (rule in AGENTS.md §4 and the SD rules); the Sacristán was redone as a three-quarter figure (pick C) and the Santo as a carved wooden saint (pick C). Long enemy names now shrink to fit under a portrait (`battle_unit.gd` `_fit_name`). `tools/screens/pueblo_screenshot.gd` shows the map and four fights.

### P6-12c · M · Pueblo Fantasma balance and opening
- Status: `review` · Depends: P6-12a, P6-12b
- Same method as P6-10c / P6-11c (same bot runs as the Sótanos, each tier within about ±5 points), then remove `wip`.
- Done when: [x] bands met (report; owner accepted Veterano at 81%); [x] `wip` removed; [ ] owner playtest
- Result: region level 2 raises each tier's minimum level by 2, so the owner chose bot parties at the region's own levels (2 / 5 / 6). Kept: La Campanera 64 PV, echo stress 3, no second echo on Veterano; fog 3% / +5 stress; four fear attacks 1–2 gentler. Arrival 98% (Sótanos 95.8%), Veterano tier-start 81% (100%; rested single expeditions 98%), Campeón boss sim 93.7%. Report: `docs/playtests/2026-11-29-p6-12c.md`.

### P6-13 · L · Ruinas Volcánicas
- Status: split into P6-13a (content), P6-13b (portraits + backgrounds), P6-13c (balance + open) · Depends: P6-12, P6-05 · Spec: `05` §1.4, §3.1
- Region level 3. Boss *El Herrero del Cráter* (armor phases, overheat detonations). Armored enemies, burn, high burst; heat-stress pulses, eruptions, falling-rock stuns. Rewards: Fragmentos Infernales, late crafting resources.
- Owner 2026-11-30: burn is a new status, *Quemado* (fire damage each turn like Sangrado).

### P6-13a · L · Ruinas Volcánicas content
- Status: `done` · Depends: P6-12c, P6-05
- The Quemado status; enemies (armored, fire, burst) and El Herrero del Cráter with tiers; ≥ 20 events (some give Fragmentos); region file (`wip`, level 3) with heat, eruption and rockfall hazards; tests.
- Done when: [x] Quemado + test; [x] content in data; [x] region file + `test_regions` block; [x] first sims and a bot run without script errors
- Result: 8 enemies + 3 elites + El Herrero del Cráter (doc 05 §1.4 table), 15 curios + 6 traps (four curios give Fragmentos), Quemado (status, *Quemaduras* resistance per class, flame icon, *Penca de sábila*). Fixed: `start_mission(path)` checked who refuses against the hub's selected region, not the one started (the sim couldn't start high-level parties in level-2/3 regions). Sim (levels 3/6/6): boss 99.9 / 99.9 / 94.3%. Bot (2 × 6 weeks, level 3): 83%, no script errors.

### P6-13b · M · Ruinas Volcánicas art (CPU)
- Status: `review` · Depends: P6-13a
- Portraits (figures from the knees or waist up, never extreme close-ups) and the two backgrounds; owner picks of 4; one SD job at a time.
- Done when: [x] portraits; [x] backgrounds; [ ] owner look
- Result: 12 portraits, both backgrounds and the *Penca de sábila* icon, all owner picks. Redone once: the Coloso (first set drew volcanoes), the Sábila (ordinary leaves) and, at the owner's request, El Herrero as a blacksmith (first set were knights). Two fake logos painted out of the combat background. `tools/screens/ruinas_screenshot.gd` (five fights, uses fight / elite / boss rooms).

### P6-13c · M · Ruinas Volcánicas balance and opening
- Status: `review` · Depends: P6-13a, P6-13b
- Bot parties at the region's own levels (Aprendiz 3, Veterano 6, Campeón 6, P6-12c method); then remove `wip`.
- Done when: [x] report; [x] `wip` removed; [ ] owner playtest
- Result: arrival 96%, Veterano 98% (Sótanos 95.8% / 100%) with no data changes; El Herrero boss sim 100 / 99.3 / 94.5%. Fragmentos pile up on Veterano (7–11 unspent at week 8). Report: `docs/playtests/2026-12-02-p6-13c.md`.

### P6-14 · M · Two more roaming mini-bosses
- Status: `review` · Depends: P6-11 · Spec: `05` §3.2
- *Monje del Filo* and *Recolector de Diezmos*, placed across the new regions the way the Cadejo is in the Sótanos (roaming, flee timer, bounty).
- Done when: [x] both in data with art; [x] placed per region; [x] sims; [x] tests
- Result: Monje in the Bosque and the Ruinas, Recolector in the Cañaverales and the Pueblo (doc 05 §3.2). New `--node roaming` in `tools/sim_combat.gd`; `GameState.roaming_enemy_name()` for the map tooltip; `tests/test_enemies.gd` block over the four regions. Portraits are owner picks.

### P6-20 · M · Classes: Shaman Bribri + Maestra de Escuela Rural
- Status: `review` · Depends: — (uses P6-03 families if done) · Spec: `03` nos. 7, 8; `08`
- Done when: [x] the class checklist at the top of P6 for both
- Result: `chaman_bribri` (Chamán / Chamana Bribri) and `maestra_rural` (Maestra / Maestro de Escuela Rural) in `data/heroes.json`, 14 skills, 12 camp skills, names (doc 03 notes). Sim (Campeón, level 5, ranks 4, gear): with the Abuela, Chamán 98.7% boss (as the base party, shorter fights) and Maestra 97.5% (after +1 damage on her two attacks); in a no-healer slot the Chamán beats the existing options (69.6% vs 38–47%). Portraits and battle sprites for both sexes (owner picks; three sprite passes: the staff and ruler needed a weapon guide).

### P6-21 · M · Classes: Pistero de Motocross + Cazadora de Cerro
- Status: `review` (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-21: sprites redone without the bike (owner 2026-12-05) and face-passed; 2026-12-24: the Pistero's attack pose and the Pistera's hair colour redone too; the owner looks at the sprites in a fight) · Depends: P6-04 · Spec: `03` nos. 11, 12
- Done when: [x] the class checklist for both
- So far:
  - `pistero_motocross` (Pistero / Pistera de Motocross) and `cazadora_cerro` (Cazadora / Cazador de Cerro) in `data/heroes.json`, with 14 skills using the P6-04 keys (self_move, after_move, target enemies, expedition_buff scout_pct), 12 camp skills and names (doc 03 notes).
  - Sims, boss fights at Campeón, level 5, ranks 4, with gear, 2000 runs each. The base party wins 98.6%:
    - Pistero in position 1 / 2: 97.7 / 98.7%; with Punto Ciego / Polvazo brought: 98.3 / 98.6%.
    - Cazadora in position 4 / 3: 98.1 / 98.2%; with Tiro al Corazón: 98.8%.
    - A Guachimán in the same back slot: 56.9%.
  - Portraits are in (owner picks). Battle sprites are in (2026-12-21, no bike, face pass; P6-25 checks them).

### P6-22 · M · Classes: Artesano de Sarchí + Cafetalera
- Status: `review` (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-24: the last four broken poses redrawn (Cafetalera dead, Cafetalero ailment and hurt, Artesana dead); the owner looks at the sprites in a fight) · Depends: P6-04 · Spec: `03` nos. 13, 14
- Done when: [x] the class checklist for both
- So far: `artesano_sarchi` (Artesano / Artesana de Sarchí) and `cafetalera` (Cafetalera / Cafetalero) in `data/heroes.json`, 14 skills (trinket_boost_pct, expedition_buff trap_pct / loot_pct, pierce_pct), 12 camp skills, names (doc 03 notes).
  - Sims, boss fights at Campeón, level 5, ranks 4, with gear, 2000 runs each. The base party wins 98.6%:
    - Artesano in position 4 / 3: 98.0 / 97.0%; in 3 with Formón Certero: 97.1%.
    - Cafetalera in position 4 / 3: 97.6 / 97.0%; with Ronda de Termo: 97.3%. (With only Tajo known at hire she couldn't attack from 4: 39.4%, so Cajuelazo is now known at hire.)
    - As the only healer: Cafetalera 62.0%, 76.7% with Agua Dulce con Limón; Chamán 71.0%.
    - The bot never casts single-ally chiva buffs (Mano de Taller, like the Abuela's Bendición), so those aren't measured.
  - Portraits in (owner picks 2026-12-17: Artesano B 1461, Artesana D 1473, Cafetalera D 1483, Cafetalero A 1490); sprite looks match them. Sprites queued after the P6-21 redo.

### P6-23 · M · Classes: Pescador del Pacífico + Sabanero de Guanacaste
- Status: `review` (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-24: the Pescadora's hurt pose redrawn; the owner looks at the sprites in a fight and says whether the Sabanero's vest should be tan or blue) · Depends: P6-03, P6-04 · Spec: `03` nos. 15, 16
- Done when: [x] the class checklist for both
- So far: `pescador_pacifico` (Pescador / Pescadora del Pacífico) and `sabanero_guanacaste` (Sabanero / Sabanera de Guanacaste) in `data/heroes.json`, 14 skills (move_target pulls, target enemies, on_kill, pierce_pct, vs_large_pct, vs_family bestias), 12 camp skills, names (doc 03 notes). Portrait and sprite entries in `tools/art_manifest.json`.
  - Sims, boss fights at Campeón, level 5, ranks 4, with gear, 2000 runs each. The base party wins 98.6%:
    - Pescador in position 1 / 2: 97.1 / 98.1%; in 2 with Aguas Tranquilas / Red Enredada: 98.5 / 98.3%.
    - Sabanero in position 1 / 2: 98.1 / 98.6%; in 2 with Domador: 98.6%; in 1 with Pie en el Estribo: 98.4%.
  - Canto de Arreo is a general +10% daño party buff (statuses can't carry a per-family bonus); the anti-beast part is `vs_family` on Garrochazo and Domador.
  - Portraits installed (owner: "use your picks"): Pescador D 1503, Pescadora B 1511, Sabanero D 1523, Sabanera A 1530; sprite looks updated to match. Sprites + face pass queued behind the P6-22 sprites (`$S/p623/spr.sh`, i.e. `tools/sd_sprites.py --only pescador_pacifico pescador_pacifico_f sabanero_guanacaste sabanero_guanacaste_f`, then `tools/sd_faces.py --only` the same four).

### P6-24 · S · Class unlocks
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-17): owner to check the unlock list · Depends: P6-20–P6-23, P6-01 · Spec: `03` "Unlock and Progression Notes"
- 8 classes at the start; the rest unlock from region quests, building milestones and story beats; the Terminal de Buses offers only unlocked classes; the starter party stays as today.
- Done when: [x] unlock rules in data; [x] Terminal respects them and says what unlocks the rest; [x] save + fixture (not needed: unlocks come from the saved `regions_cleared` and `building_levels`, so the save shape is unchanged); [x] tests (`tests/test_class_unlocks.gd`)
- Result: the list is in doc 03 "Unlock and Progression Notes". Story-beat unlocks wait for P6-40; the Pescador uses "any 3 regions" until then.

### P6-25 · M · Face and deformity pass (CPU art)
- Status: `review` (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-24: every hero sprite has had its face pass, dead poses left out on purpose; the owner looks at them in a fight; the zompopas portrait stays the old one) · Depends: P6-21 sprites · Spec: owner 2026-12-05 ("improve their faces, revise the face of all characters, portrait AND sprites, check for deformities")
- Owner-approved list (2026-12-05):
  - Portraits to redo (A–D grids): `campesino` (black smeared face, glowing eyes), `cazadora_cerro_m` (double moustache), `guachiman` (moustache ends in rings), `pistero_motocross` / `_f` (full body, tiny face; reframe waist-up), enemies `murcielagos_campanario` (third fused head), `herrero_del_crater` (featureless red face), `zompopas_de_mayo` (muddled ant, photo style).
  - Every hero sprite: `tools/sd_faces.py` face pass (YuNet detect → head crop ×4 → img2img with the portrait face as IP-Adapter reference → feathered oval blend; alpha unchanged).
- Not on the list (owner to decide): borderline portraits `exorcista`, `exorcista_m`, `curandero_m`; old portraits with candles; small full-body enemy portraits.
- Done when: [ ] the 8 portraits replaced (owner picks); [x] face pass on every hero sprite, before/after checked; [ ] sprites of redone portraits regenerated
- So far (2026-12-17):
  - Portraits installed (owner picks): Campesino B (1401), Cazador B (1411), Guachimán B (1421), Pistera D (1443), Pistero B (1451), murciélagos A (2540).
  - Zompopas: no new grid showed ants, so the old portrait stays. Herrero: face-only repair of the old portrait (`sd_faces.py --asset enemy_herrero_del_crater --face 213 148 62 64 --strength 0.6`), owner pick B (seed 7301), installed.
  - Face pass done and committed: campesino, montador, abuela, tecnologo, guachiman, medica_josefina, curandero, exorcista. Running on the rest. Before/after sheets were sent to the owner.
  - Queued after it: Pistero / Pistera / Cazadora / Cazador sprite redo (bike cropped out of the reference with `ref_crop`), then their face pass.
- 2026-12-24: face pass on the last redrawn poses (Cafetalero hurt and ailment, Pescadora hurt). Every hero's five standing poses now have a `face_pass` entry in their metadata.

### P6-30 · M · Events to 120+
- Status: `done` (owner 2026-12-17: "events look good"; the *Callan las campanas* (7063) and *El yunque frío* (7065) retries are installed) · Depends: P6-10–P6-13 · Spec: `07`, `05` §5
- Dungeon events (curios + traps) total ≥ 120 across all regions, plus one new hacienda (town) event type per boss defeat. The validator counts events per region.
- Done when: [x] ≥ 120 dungeon events (121 already: 87 curios + 34 traps, every one in a region pool); [x] boss-unlocked town events (5, `requires.cleared`); [x] validator counts (≥ 120 total, ≥ 25 per region pool, none unpooled, one boss event per region, `requires` keys); [x] event pictures (CPU: the 5 new town events)
- Result: doc 02 §12.2, doc 07 §5.2. Curios and traps still have no pictures; only town events show one. Adding 121 pictures would be its own art task.

### P6-40 · M · Narrative chapters
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-17): owner to read the texts · Depends: P6-10 · Spec: `05` §5, `08`
- A grandfather memory fragment per boss defeat, kept in a hub journal; story flags; chapter structure through the portal reveal; an enemy mutation set in regions already cleared.
- Done when: [x] journal UI; [x] fragments per boss; [x] mutations; [x] save + fixture (v22; `save_v21.json`); [x] tests (`tests/test_story.gd`)
- Result: doc 05 §5 "Built (P6-40)". Story-beat class unlocks (P6-24) can now use `story_flags`; the Pescador still uses "any 3 regions".

### P6-41 · M · Portal preconditions
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-17): owner to OK "Veterano or harder" for the components · Depends: P6-40, P6-12 · Spec: `05` §5
- 4 apex clears plus a Portal key assembled from 3 ritual components (region drops) unlock the final mission chain.
- Done when: [x] components drop and show in the hub (Diario); [x] the key and the unlock (`GameState.final_arc_open`); [x] save + fixture (in `story_flags`, save v22 from P6-40; old saves backfilled); [x] tests (`tests/test_portal_key.gd`)
- Result: doc 05 §5 "Built (P6-41)". The components come from region bosses (not random drops), on Veterano or harder, so the final arc needs harder runs.

### P6-42 · L · Final arc
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-17; art installed 2026-12-20: the six enemy portraits, the Portón backgrounds and the three ending pictures, picked by the orchestrator; the owner looks at them in a playthrough) · Depends: P6-41 · Spec: `05` §3.3
- *Los Tres Notarios del Pacto* (multi-phase council fight), *Corazón del Portón* (arena-transforming objective boss), *Pacto del Abuelo* (final confrontation with a branching finale), and an ending screen.
- Built:
  - **The region.** *El Portón del Pacto* (`data/regions/porton.json`, `final: true` in `regions.json`) opens with the Llave (`unlock.story: final_arc_open`) and closes once the campaign is won (`closed_by: campaign_won`). Its boss room holds the next act not yet beaten (`story.json finale.acts`, `StoryScript.region_for_act`); a run that beats an act sets `porton_<act>`, and the last act sets `finale_pending`.
  - **The fights.** Engine pieces added to `combat_controller.gd`:
    - `council` (the Notarios heal 20% and gain Chiva when a colleague falls);
    - the phase arena keys `light` / `stress_party` / `shuffle_party` / `spawn`;
    - `ends_fight` (the Corazón's death wins the fight).
  - **The finale.** Three endings (`firmar` +₡10 000; `romper` −50% colones and the mutations end; `cerrar` needs 5 memories and also ends them). They are chosen on `scripts/expedition/ending_screen.gd`, which `main.gd` shows whenever `GameState.finale_pending()`; `GameState.choose_ending`.
  - **Sims** (`sim_combat.gd --act N`, Lv 4 R3 Veterano / Lv 6 R4 Campeón, 300 fights): Act I 92 / 87%, Act II 84 / 78%, Act III 80 / 70% (the Ruinas boss: 99.7%). `sim_policy.gd` now always takes its best attack (before, a hero whose attacks all scored below −1, e.g. 0 damage against a 196-PV immune boss, stood still).
- Owner 2026-12-17: the endings, their texts and the difficulty are OK.
- Done when: [ ] the three fights with art (fights done; portraits, backgrounds and ending pictures queued); [x] branching finale + ending; [x] sims; [x] tests (`tests/test_final_arc.gd`)

### P6-50 · M · Full meta progression
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-17; handoff 77: icons queued, the bot rarely affords the new tracks) · Depends: P6-05 · Spec: `02`, `04`
- Upgrade trees for every hub building (the buildings without tracks, and late tiers paid with Fragmentos), late gear tiers.
- Built (doc 02 §3 / §6 / §9 / §11, doc 04 §1.3):
  - **Terminal:** *Rutas Regionales* (+1 / +2 candidates), *Dormitorios de Cuadrilla* (the beds: 16 at the start, owner 2026-12-17, then 22 / 30 / 40; replaces `limits.roster_cap`), *Veteranos Recomendados* (candidates at Resolución up to 1 / 2 / 3, ranks to match; `upgrades.veteran_recruit_chance`).
  - **Clínica:** *Archivo de Costumbres* (-15 / -30 / -45% on treatments), *Equipo Médico-Ritual* (-15 / -30% at the EBAIS), *Sala de Pacientes* (two treatments of each kind a week).
  - **Pulpería:** *Despensa Central* (+4 / +8 alforja slots), *Cuenta en la Pulpería* (-10 / -20% on consumables).
  - **Fragmentos tiers:** a last level costing 1 Fragmento on *Bancas de Cedro*, *Marimba de Planta*, *Tamaño de Puestos*, *Bodega de Hierros* and *Guía de Supervivencia*.
  - **Late gear:** 11 infernal pieces (`fragmentos` in `data/items.json`). *Fragua Infernal* (Taller) and *Puesto de Medianoche* (Feria) put 1 / 2 a week on top of the stock.
  - **Bot** (`tools/playtest_campaign.gd`): buys the new tracks (`UPGRADE_ORDER`; *Fragua Infernal* first once 4 Fragmentos sit idle) and swaps a worn piece for a dearer infernal one. The report lists the tracks bought and the infernal pieces. In ordinary campaigns the bot rarely affords any upgrade (`docs/playtests/2026-12-17-p6-50.md`).
- Done when: [x] tracks in `data/upgrades.json`; [x] late gear (icons queued in the art chain); [x] bot buys them; [x] tests (`tests/test_upgrades.gd` P6-50 block)

### P6-51 · M · Campaign bot for the whole campaign
- Status: `review` (Claude, betomm/blissful-dijkstra-f06pdx, 2026-12-19: 3 of 3 bot campaigns won in weeks 42 / 48 / 60, crash-free 3/3; `tools/soak_campaigns.gd`; [playtests/2026-12-19-p6-51.md](playtests/2026-12-19-p6-51.md)) · Depends: P6-11, P6-41 · Spec: `09`
- The bot picks regions, learns class skills and swaps loadouts, chases portal components and plays to the final arc; telemetry records crashes and SCRIPT ERRORs per session.
- Done when: [x] bot plays a full campaign to the finale; [x] crash telemetry; [x] doc 09/10 updated

### P6-52 · L · Balance pass #1
- Status: `review` (2026-12-21: Campeón in band and the Sótanos fixed; Aprendiz outside the Sótanos and Veterano still need P7-07, see the report) · Depends: P6-51 · Spec: `04`, `06` §3
- Economy, stress, attrition and class viability across 16 classes; every region and tier inside its band; reports in `docs/playtests/`.
- Done when: [ ] every region/tier in band (Campeón yes, sim 58–72%; Sótanos Aprendiz 91%; Aprendiz elsewhere 96–100% and Veterano 64–100% for the bot → P7-07); [ ] no class far behind (sim: Médica Josefina buffed, still weakest sole healer in Campeón; Pistero high, Artesano / Cafetalera low → P7-07); [x] economy solvent (bank slope +274 ₡/week, no spiral, infernal gear bought); [x] reports (`docs/playtests/2026-12-19-p6-52.md`)
- Built: `progression.json` region scaling 0.15 / 0.09 / enemy stress 0.10, Aprendiz enemy stress 0.8, Veterano ×1.2 / ×1.12 with `min_level_cap` 5, Campeón `min_enemy_region_level` 1, per-difficulty `region_scaling` (engine only), Fragmentos 0 / 2 / 3 and roaming 2; `hub.idle_hp_relief_pct` 50; Campeón boss tiers (Campanera, Segua, Mayordomo); Médica Josefina heals; the alforja line on the provisions card; the bot hires a healer per 4 heroes.

### P6-53 · S · Stability
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-20) · Depends: P6-51
- Long soak runs (bot campaigns to the finale over every region and tier); crash-free rate > 98% from telemetry; a save fixture for every save bump in P6.
- Done when: [x] soak report (`docs/playtests/2026-12-19-p6-53.md`); [x] crash-free > 98%; [x] fixtures complete
- Result: 45 bot sessions (4.4 h of bot time, 1 190 weeks, 30 of 30 full campaigns won) on 4bb98c7 and 8f3bdac, every region on Aprendiz and Veterano, Campeón in the Sótanos, Bosque and Cañaverales: **100% crash-free**, no SCRIPT ERROR, no softlock, no engine error line. `tools/soak_campaigns.gd` now flags a softlocked expedition as `stall`; `campaign_end` counts `stuck`. Fixtures v19–v22 (the outgoing versions of every bump since P6-01) were already there; nothing was missing. Not reached by the bot: Campeón in the Pueblo Fantasma and the Ruinas (level 6 still fits Veterano there).

### P6-60 · S · Alpha sign-off (owner)
- Status: `todo` · Depends: all P6
- Done when: [ ] the owner plays from the start to the final arc and checks doc 06 §3's exit criteria → current phase = Beta (break roadmap Phase 4 into P7 tasks then)


---

## P7 — Beta and polish (roadmap Phase 4)

Broken down 2026-12-19 under the owner's "do everything pending" mandate (see P6). Scope from doc 06 §4: onboarding (tooltips, glossary, guided first week), performance and memory budget, a localization-ready text pipeline, final balancing (class parity, boss ramps, economy sink/faucet), QA regression and save migration. Music (P4-04b) and voices (P4-04c) stay with the owner. Exit (doc 06 §4): telemetry targets (week-1 churn, economy slope, class diversity in winning parties); the bot stands in for players until real playtests.

Order: P7-01 → P7-02 / P7-03 / P7-04 → P7-05 → P7-06 → P7-07 → P7-08 / P7-09 → P7-10 → P7-11.

### P7-01 · M · Title screen, settings and credits
- Status: `review` (2026-12-19: fullscreen and the feel of the combat speeds need a look on a real window) · Depends: — · Spec: `06` §4, `08`
- A title screen before the hub: Continuar / Nueva campaña (confirm card when a save exists) / Ajustes / Créditos / Salir; the game version (`application/config/version`) in a corner. Ajustes: volume per bus (reuses `volume_button.gd`'s settings), fullscreen/windowed, combat speed, text size, screen shake on/off, "Mostrar consejos" (P7-02); kept in `user://settings.cfg`. Créditos from `assets/audio/CREDITS.md` + tools/art notes.
- Files: `scenes/bootstrap/title_screen.tscn` (new), `scripts/bootstrap/title_screen.gd`, `scripts/autoload/settings.gd` (new `Settings` autoload), `scripts/ui/settings_card.gd` (Ajustes + Créditos cards), `scripts/bootstrap/main.gd`, `project.godot` (version 0.7.0-beta); hub pause card (Esc / "Menú") in `hacienda_hub.gd`
- Done when: [x] title → hub → expedition → hub works; [x] settings persist and apply; [x] tests (`tests/test_title_settings.gd`); [x] screenshots in the handoff (`tools/screens/title_screenshot.gd`)

### P7-02 · M · Guided first week (tutorial hints)
- Status: `review` (needs a human read of the Spanish hint texts and a feel check of where the card sits) · Depends: P7-01 · Spec: `06` §4, `01`, `02`
- One-time contextual hint cards (item-card style) the first time the player meets each thing: the town, the Terminal, the Pulpería kit prompt, the map, a trap, a curio, the first fight (positions, Guard, stress), Luz, hunger, camp, Al Borde, the first Quebranto, the week change, building upgrades. Data in `data/hints.json` (id, trigger, title, text in Tico Spanish); seen ids saved in `GameState` (save bump + fixture); "Mostrar consejos" off skips them; a "Reiniciar consejos" button in Ajustes.
- Done when: [x] ≥ 15 hints firing at the right moment; [x] never twice; [x] save migration fixture; [x] validator checks `hints.json`; [x] tests
- Built (2026-12-19): `data/hints.json` (22 hints on 22 triggers, Glosario links), `scripts/domain/hints.gd`, `scripts/ui/hint_card.gd` (non-blocking top-left card, queue, "Entendido" / "Ver en el Glosario"; `inline` for the provisions dialog), `GameState.hints_seen` (save v23, fixture `save_v22.json`), "Reiniciar consejos" in Ajustes, `Settings.hints_active()` (off in `-s` runs unless `hints_in_script_runs`), `check_hints` in the validator, `tests/test_hints.gd`; one-line hooks in the hub, the expedition screen and the combat controller.

### P7-03 · M · In-game glossary (Glosario)
- Status: `review` (needs a human read of the Spanish entries) · Depends: — · Spec: `01`, `08`
- A Glosario card reachable from the hub banner, the map and combat (a "?" button, F1): statuses (from `data/statuses.json`), elements, Luz tiers, hunger, stress / Quebranto / Virtud, Al Borde, positions, Guard, retreat, Reliquias / Fragmentos, buildings; searchable list + detail card. Entries generated from data where possible, the rest in `data/glossary.json`.
- Done when: [x] glossary opens from hub, map and combat; [x] every status and element has an entry (validator); [x] tests
- Built (2026-12-19): `scripts/ui/glossary_card.gd` (search field, category list, entry list, detail with "Ver también" links), `scripts/ui/glossary_button.gd` ("?" + F1; in a fight it opens on Estados), `data/glossary.json` (8 categories, 33 hand entries plus one that adds to Al Borde; generated: 21 statuses, 8 elements, 5 families, 3 difficulties, 5 Luz tiers, 9 buildings), `check_glossary` in the validator, `tests/test_glossary.gd`.

### P7-04 · M · Tooltip and readability audit
- Status: `review` (owner: look at the hub, a fight and the victory screen at "Muy grande") · Depends: P7-01 · Spec: `06` §4, AGENTS §6 UI style
- A tool that opens every screen headless (hub pages, map, combat, cards) and lists visible Controls that show an icon or number without a tooltip, and Labels whose text overflows; fix what it finds; text size setting (P7-01) applied everywhere through `ui_theme.gd`.
- Built: `tools/ui_audit.gd` + `tools/ui_audit_lib.gd` (30 screens × text size 1.0 / 1.3: missing tooltips, clipped / off-screen / covered text, font sizes outside the setting), report `docs/playtests/2026-12-19-ui-audit.md` (406 findings → 0), `TooltipCard.set_font_size` / `fit_font_size` / `rescale_fonts` (every font size follows "Tamaño del texto", open cards included), `tests/test_ui_audit.gd`.
- Done when: [x] `tools/ui_audit.gd` report clean (or each exception justified); [x] screenshots at small and large text size

### P7-05 · L→ split · Localization-ready text pipeline
- Status: `review` (P7-05a `review`, P7-05b `review`) · Depends: P7-01–P7-04 (so the new UI text goes through it) · Spec: `06` §4
- **P7-05a · M · UI strings through `tr()`**: every hard-coded in-game string in `scripts/` goes through `tr()` with the Spanish text as the key (Godot's gettext-style), `tools/extract_strings.py` writes `locale/messages.pot`; `es_CR` is the source; a test fails on new untranslated literals in UI scripts. Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner opens Ajustes and a few screens to confirm nothing changed in Spanish)
  - Built (2026-12-19): ~1,300 strings in `scripts/` through `tr()` / `I18n.t()` (`scripts/domain/i18n.gd`), label consts marked `# i18n` and translated where shown; `tools/extract_strings.py` (+ `tools/gd_lex.py`) writes `locale/messages.pot` and the identity `locale/es_CR.po` from `.gd` and `.tscn` with `file:line` refs; `project.godot` registers it (fallback `es_CR`), export includes `locale/*.po`; the lint (`--check`, run by `validate_data.py`) fails on raw literals in UI sinks (`# notr`, `# notr-file`, `tools/i18n_allowlist.txt`); `Settings.language` + *Idioma* in Ajustes; `tests/test_i18n.gd`; doc 10 "Localization" (incl. the Spanish-only spots left for P7-05b); AGENTS §6.
- **P7-05b · M · Data texts**: names, descriptions and flavor in `data/*.json` extracted to the same catalog (stable ids `data:<file>:<id>:<field>`), loaded through one helper; an `en` stub catalog proves the switch works (machine-free: only a handful of strings translated, the rest fall back to Spanish). Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner switches Idioma to English and back once, and opens a few screens in Spanish to confirm nothing changed)
  - Built (2026-12-19): data texts translated where they load (`I18n.keep` in every caching loader, re-translated in place on a language change; `I18n.localize` for one-off reads; msgid = Spanish, msgctxt `data:<file>:<path>:<field>`, `I18n.data()` for a single lookup); `tools/extract_strings.py` adds 2,793 data entries, plurals and contexts and merges `locale/*.po`; `locale/en.po` stub (38 strings: title menu, Ajustes, combat bar, Sótanos, Agua bendita) registered, switching is live for data names and scene text, code-built screens on reopening; plural/gender suffix hacks → `I18n.tn` / `tr_n`; article helpers → `I18n.mid_sentence` / `I18n.to_name` (translatable rules); `ResultTone` tags result lines at the source (no keyword matching); `RegionProgress.lock_parts` for `ClassUnlocks`; `tests/test_i18n.gd` extended; doc 10 "Localization" (how to add a language, what is left).
- Done when: [x] extraction tool; [x] language setting in Ajustes; [x] tests; [x] doc 10 note; [x] data texts in the catalog; [x] an `en` stub proves the switch

### P7-06 · M · Performance and memory budget
- Status: `review` (owner: look at enemies, portraits, event pictures and backgrounds in a real window, now imported as lossy WebP at quality 0.85; raise `quality` in `data/perf_budget.json` `textures.rules` if anything looks soft) · Depends: — · Spec: `06` §4, `13`
- Measure: load time of hub / map / combat, frame time in a 4-vs-4 fight, memory after 10 expeditions (leaks: nodes and textures freed), texture import settings (portraits and backgrounds sized and compressed for the screen they appear on), save size. Budget written into doc 13; fix the worst offenders; a headless perf script (`tools/perf_probe.gd`) that fails over budget.
- Built (2026-12-19): `tools/perf_probe.gd` (title / town / map / 4-vs-4 fight load and frame time, counts per screen, the town after N expeditions in a row, a late-campaign save, imported pictures and `.pck`; `--textures` writes the texture audit), budget `data/perf_budget.json`, `tests/test_perf_budget.gd` (2 expeditions, ~25 s), `tools/texture_import.py` (import settings per folder from the budget file, run by `tools/build.sh`; `*.import` is not in git). Leaks fixed: `GameState._tex_cache` kept every texture (town texture memory 66 → 145 MB over 10 expeditions, now flat at 33 MB) and the hub's unused `Ground` node (1 orphan per town). `.pck` 115 → 35 MB. Reports `docs/playtests/2026-12-19-perf.md`, `docs/playtests/2026-12-19-texture-audit.md`; doc 13 §7.
- Done when: [x] budget in doc 13; [x] probe passes; [x] no leak over 10 expeditions; [x] before/after numbers in the handoff

### P7-07 · L · Balance pass #2 (final balancing)
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-21: the owner plays the new Aprendiz feel in the Pueblo / Portón, Bosque Veterano and the Pistero / Artesano / Médica changes) · Depends: P6-52 · Spec: `04`, `06` §4
- Class parity across 16 classes (sim, every class within a band of the median), boss difficulty ramps across regions and tiers, economy faucet/sink equilibrium over a whole campaign (bank slope, Reliquias and Fragmentos spent), class diversity in the bot's winning parties. Reports in `docs/playtests/`.
- Built (2026-12-21): `progression.json` `max_level_cap` (Aprendiz 4, Veterano 5: level 6 moves up to Campeón in every region); region `difficulty_mods` (Pueblo Aprendiz ×1.2 / ×1.1, Portón Aprendiz ×1.1, Portón Campeón ×0.85, Bosque Veterano stress ×0.85); skill numbers for the Pistero, Artesano and Médica, and *Triage Urbano* leaves the ally sobado (orchestrator's choice for the Médica as the only healer); the campaign bot keeps 8 heroes, rotates them, hires for class mix, upgrades gear and keeps 2 000 ₡. 10-seed soak: Aprendiz 83%, Veterano 76%, Campeón 57%, 9 of 10 campaigns to the finale, every `--targets` band passes. Doc 01 §6, doc 04 §3.6 / §9.
- Done when: [x] class band (all 16 within ±8 of the median; the Médica as the only healer 75.9 after Triage's sobado); [x] boss ramp table; [x] economy slope chart (bank by week, +284 ₡/week); [x] report (`docs/playtests/2026-12-21-p7-07.md`)
- Left over: fresh level-0 B-teams flee the Sótanos for weeks (Sótanos Aprendiz 70%); the full 10-seed soak predates Bosque Veterano ×0.85 stress (Bosque-only A/B 0 of 22 → 10 of 28); the next full soak should confirm it lands in 70–80. **Superseded (2026-12-23):** a confirming soak failed on Bosque Veterano and class spread, and P9-98 then rebalanced every tier; nothing is left to do here.

### P7-08 · M · QA regression suite
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner runs the screenshot diff once against a real release baseline, doc 14 §2 step 4) · Depends: P7-01–P7-04 · Spec: `06` §4
- UI smoke tests for every screen and dialog (open, click main buttons, close; no SCRIPT ERROR), a screenshot regression set (`tools/screens.gd` writes `docs/screens/*.png`; a report of changed screens), the soak runner (P6-51/53) as part of a `--long` test mode.
- Built (2026-12-19): `tests/test_screens_title.gd` / `_hub.gd` / `_expedition.gd` + `tests/screens_lib.gd` (press every button a player could press, close, no orphan nodes; ~55 s together); tests run seeded (`run_tests.gd -- --seed N|random`, `SaveService.seed_from_args`; a failure prints its replay line); `run_tests.gd -- --long` adds a 2-session soak and `tools/perf_probe.gd`; `tools/screens.gd` (28 screens, deterministic, into `build/screens/`, not committed: no PNG metadata, no repo bloat) + `tools/screens_diff.py` (threshold, loose threshold for animated screens, diff pictures, report, exit 1 on change); `tools/ui_audit.gd` covers the town-event card and the ending screen. Flaky `test_upgrades` fixed at the source: curio gifts and the roaming bounty could hand out infernal gear. The audit's new ending pass found "Volver a la hacienda" off screen at text 1.3 (fixed). Doc 10 "QA", doc 14 §2 step 4.
- Done when: [x] smoke tests per screen; [x] screenshot set; [x] doc 10 "QA" section

### P7-09 · S · Telemetry targets
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner reads the seven bands in doc 06 §4, picked by the agent from doc 04 and doc 06 §7; three fail on the bot and go to P7-07) · Depends: P6-51 · Spec: `06` §4
- Define and compute the Beta exit metrics from telemetry: share of sessions that reach week 2 (churn proxy), bank slope per week, class mix in winning parties, deaths per expedition, crash-free rate. `tools/telemetry_report.py --targets` prints pass/fail against bands in `docs/06` §4.
- Done when: [x] targets in doc 06; [x] report mode; [x] bot telemetry run in `docs/playtests/`
- Built (2026-12-19): seven bands in doc 06 §4 (`week2` ≥ 75%, `bank_slope` -250 to +1 500 ₡/week, `broke` ≤ 15%, `class_top` ≤ 65%, `class_count` ≥ 8, `deaths` 0.05–0.25, `crash_free` ≥ 98%). `tools/telemetry_report.py --targets [--no-fail]` prints PASS / FAIL / NO DATA and exits 1 on a FAIL. A new `campaign_start` event (`GameState.dev_reset_campaign`) splits the log into campaigns. `tools/test_telemetry_report.py` (Python unittest) checks the numbers and that doc 06 and `TARGETS` agree. `tests/test_telemetry.gd` checks `campaign_start`. Bot run (4 soak sessions × 16 weeks): week2, bank slope, class count and crash-free pass; `broke` 25%, `class_top` 87% (the starting four) and `deaths` 0.03 fail. See [playtests/2026-12-19-p7-09.md](playtests/2026-12-19-p7-09.md).

### P7-10 · S · Accessibility pass
- Status: `review` (look at the screenshots and play a fight with the keyboard) · Depends: P7-01, P7-04 · Spec: `06` §4
- Colour-blind-safe status and element chips (shape or letter, not colour alone), contrast check on cards, all actions reachable by keyboard (Tab/Enter/Esc; number keys for skills in combat), reduced motion setting (no screen shake, shorter flashes). Also (found by P7-06 / P7-04): portraits drawn far below their size (512 px at 56–69 px) shimmer with the linear filter; use mipmaps + a mipmap filter there. The expedition stat line wraps "Resolución" onto its own line.
- Built: ▲/▼ marks on statuses, buffs, quirks and bad bullets; room letters on the map and legend; skill kind marks; ×/+/▼ over pickable fighters; price arrows; `scripts/ui/contrast.gd` + `tests/test_contrast.gd` (two log reds fixed); 3 px focus ring; keyboard play in the hub (buildings in the Tab order) and the expedition (hotkeys 1–9, target cursor, arrows on the map) + `tests/test_keyboard.gd`; "Reducir movimiento"; portrait mipmaps; stat lines; Glosario `teclado`; `tools/screens/a11y_screenshot.gd`; doc 10 "Accessibility".
- Done when: [x] keyboard-only run through a fight and the hub; [x] settings; [x] screenshots

### P7-11 · S · Beta sign-off (owner)
- Status: `todo` · Depends: all P7
- Done when: [ ] the owner plays a fresh campaign with the tutorial on and checks doc 06 §4's exit criteria → current phase = Launch

---

## P8 — Launch and live ops (roadmap Phase 5)

Broken down 2026-12-19 (same mandate). Doc 06 §5: a stable day-1 patch, a hotfix process under 72 hours, community and feedback channels; then a content cadence. What an agent can prepare in the repo is the build pipeline, crash and bug reports, the patch process, store material and the live-ops content framework; publishing itself is the owner's.

### P8-01 · M · Export builds
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner opens the Windows build on a real window, doc 14 §2.8; it was exported in the cloud but not run) · Depends: P7-01 · Spec: `06` §5
- `export_presets.cfg` for Windows and Linux (and macOS if templates allow), version from `project.godot`, `tools/build.sh` that downloads the matching export templates into a cache and exports both; a headless run of the Linux build plays the smoke test; build size noted. Data/asset include filters (no `docs/`, `tools/`, `tests/`).
- Done when: [x] both builds export in the cloud; [x] the Linux build starts and passes the smoke run; [x] doc 10 "Builds"
- Built (2026-12-19): `export_presets.cfg` (Windows Desktop and Linux, x86_64, no signing; include filter for the runtime JSON, the painted-town layout and `assets/audio/CREDITS.md`; exclude filter for `docs/`, `tools/`, `tests/`, the root `.md` files and `*.metadata.json`; Windows file/product version synced from `project.godot` by the script), `tools/build.sh` (templates cached, default `~/.local/share/godot/export_templates/4.7.2.stable`, or `--templates-dir` plus a symlink; outputs in `build/<platform>/`, ignored by git), the `-- --smoke` flag (`scripts/bootstrap/smoke_check.gd`: every runtime data file in the pack, title, town, one expedition played to its end; save, telemetry and settings off). Release templates ignore `-s`, so `tests/smoke_expedition.gd` can't run on a build. Sizes for 0.7.0-beta: Windows 217 MB, Linux 183 MB (112 MB of that is the shared `.pck`). macOS is left out: the official template is universal-only, and universal needs Import ETC2 ASTC on, which reimports every texture (doc 10 "Builds").

### P8-02 · M · Crash and bug reports
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner checks the crash card and a real zip on Windows: start the build, kill it from the Task Manager, start it again; the issues URL is still doc 15's placeholder) · Depends: P8-01 · Spec: `06` §5
- Godot log to `user://logs/`; on start after an unclean exit, a card offers "Reportar problema", which writes a zip to the desktop or `user://reports/` (save, `.bak`, telemetry, last log, version, OS); a "Reportar problema" button in Ajustes; nothing is sent anywhere automatically.
- Done when: [x] unclean-exit detection; [x] report zip; [x] tests
- Built (2026-12-19): `BugReport` autoload (`scripts/autoload/bug_report.gd`): `user://session.lock` (version, start, pid) written at start and removed on a clean quit (`_exit_tree`, window close); a leftover lock sets `crash_detected`, logs a `crash_detected` telemetry event and the title screen asks *"La última vez el juego se cerró de golpe. ¿Quiere guardar un reporte?"* (Guardar reporte / Ahora no). `make_report()` writes `user://reports/reporte-<date>.zip` with `ZIPPacker` (saves incl. `.bak` / `.broken-*` / `.newer-*`, telemetry, newest 2 logs, `settings.cfg`, `info.txt`) and copies it to the desktop when there is one; the saved card (`scripts/ui/report_card.gd`) shows the path, *Abrir carpeta* and *Abrir página de reportes* (`BugReport.ISSUES_URL`, doc 15 §0). *Reportar problema* in Ajustes (title and hub). `project.godot` `debug/file_logging/*` on (`user://logs/godot.log`, 5 files). Newer-save guard (doc 14 §5.1): `SaveService.newer_version_of`, `newer_save_version`, `save_to` refuses to overwrite it, `set_aside_newer()` → `save.newer-v<N>.json`; the title card offers Salir / Empezar otra campaña. Off in `-s` runs and `--smoke`; editor runs skip the crash check unless `-- --crash-card`. Test `tests/test_reports.gd`.

### P8-03 · S · Patch and hotfix process
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner reads doc 14 and the Spanish notes; written before P8-01/P8-02, so `tools/build.sh` and the report zip are referenced as coming) · Depends: P8-01 · Spec: `06` §5
- `docs/14-release-process.md`: versioning (semver; save version separate), changelog (`CHANGELOG.md`, Spanish player notes + English dev notes), the 72-hour hotfix checklist (reproduce from a report zip, fix, test, build, publish), save-compatibility rules (every bump has a fixture), rollback.
- Done when: [x] doc; [x] CHANGELOG started at the Beta version; [x] version shown on the title screen matches (`title_screen.gd` shows `SettingsCard.version()`, which reads `application/config/version` = `0.7.0-beta`, the CHANGELOG's top version)
- Built (2026-12-19): `docs/14-release-process.md` (semver + separate save version, what bumps what, release-candidate checklist, `CHANGELOG.md` conventions, the 72-hour hotfix checklist, save compatibility and rollback, the content-patch checklist for P8-06, balance micro-patches, agent vs owner), `CHANGELOG.md` (0.7.0-beta), links in `docs/README.md` and AGENTS §6. Known gap noted in doc 14 §5.1: an older build loads a newer save without warning (left for P8-02).

### P8-04 · M · Store and press material
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner reads the store texts in both languages, the content notes and the AI disclosure; picks the key art take, then runs `python3 tools/press_capsules.py` (with a licensed display font, `--font`) and commits `docs/press/capsules/`; fills the `<propietario>` / contact / price placeholders; records the trailer) · Depends: P7-01, P8-01 · Spec: `08`
- Screenshot tool for store shots (1920×1080, clean UI), capsule / key art generated on CPU (every PNG with metadata), store description in Spanish and English within doc 08's tone rules, a press-kit page (`docs/press/`), trailer shot list.
- Done when: [x] 8 store screenshots; [ ] capsule art (tool ready, waits for the key art pick); [x] texts; [x] press kit
- Built (2026-12-19): `tools/screens/store_shots.gd` (8 shots at 1920×1080 under xvfb: town, hero sheet, map, a 3-vs-4 fight with statuses, the Pueblo Fantasma boss, a curio, the Feria with the equipment fold, a Portón fight; settings at defaults, no hints, DEV button hidden, a fixed seed, a geared party at each region's minimum resolve; each PNG with a `.metadata.json` `kind: game_screenshot`, tool and commit) into `docs/press/screenshots/`; `docs/press/.gdignore` (Godot never imports the folder); `tools/validate_data.py` errors on a `docs/press/` PNG without metadata (`kind` `game_screenshot` | `derived`). `tools/press_capsules.py`: Steam header 920×430, small 462×174, main 1232×706, vertical 600×900, library hero 3840×1240 (no text) and a transparent library logo from `assets/press/key_art.png` / `capsule_tall.png` with the title drawn on, each with metadata (`kind: derived`, source hash, upscale factor, font); exits 2 with a message while the sources are missing (tested on a stand-in in the scratchpad only). `--icon`: `assets/icon.png` (`application/config/icon`) + `assets/icon.ico` (Windows preset `application/icon`), from the Cadejo negro's head; checked in a Windows export that the exe carries it (native, no rcedit). Texts: `docs/press/store_page.md` (short ≤ 300 chars and long ES/EN, feature bullets, content notes per doc 08 with the AI-content disclosure, languages, system requirements from the P8-01 sizes and P7-06 budget, tags), `docs/press/README.md` (fact sheet, features, screenshot and key-art lists, retake commands, credits), `docs/press/trailer_shotlist.md` (12 shots, ~53 s, OBS or Movie Maker capture). Doc 10 "Builds" (icon), CHANGELOG (icon).

### P8-05 · S · Community and feedback triage
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: the owner creates the labels on GitHub and confirms the public issues URL; the in-game link is P8-02's button) · Depends: P8-02 · Spec: `06` §5
- GitHub issue templates (bug with report zip, feedback, balance), labels, a triage doc (severity levels, the 72-hour rule for critical), an in-game link from "Reportar problema".
- Done when: [x] templates; [x] triage doc
- Built (2026-12-19): `.github/ISSUE_TEMPLATE/` (`bug_report.yml` with the report zip, version, OS, steps and consent to use the save as a fixture; `balance.yml`; `feedback.yml`; `config.yml` with blank issues off), `docs/15-feedback-triage.md` (S1–S4 with this game's examples, labels, weekly routine, balance feedback → `docs/playtests/YYYY-MM-DD-community.md`, issue → plan task). The in-game link's URL placeholder (`https://github.com/betexcr/darkest-tico/issues/new/choose`) is documented in doc 15 §0 for P8-02.

### P8-06 · M · Live-ops content framework
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-19: built before P7-07 on the owner's "do everything" mandate; P7-07 may retune the example numbers; the owner reads the Spanish texts and decides whether the Atuendo de sabanero set ships live) · Depends: P7-07 · Spec: `06` §5
- The cadence content as data, so a patch can add it without code: **event modifiers** (a week-long campaign modifier in `data/modifiers.json`, rules in `scripts/domain/modifiers.gd`, shown on the town banner) with three examples; **trinket sets** (accessories with a `set` id and a 2-piece bonus) with one example set; a content-patch checklist in doc 14.
- Done when: [x] modifiers + 3 examples; [x] one trinket set; [x] validator; [x] tests
- Built (2026-12-19): seasons in `data/modifiers.json` (`selection` `first_enabled` | `rotation`, `enabled`, `weeks`, `start_week`; effect keys `light_decay_pct`, `drop_pct`, `loot_pct`, `stress_pct`, `price_pct`, `event_gold_pct`, `reliquias_bonus`, `enemy_hp_pct`), rules `scripts/domain/modifiers.gd`, `GameState.active_modifier()`. The active season follows `GameState.week` only, so no save change (v23). Three examples, all off: *Temporada de lluvias*, *Feria de la calle*, *Mes de los difuntos*. A chip with a tooltip on the town banner and the expedition top bar. Trinket sets in `data/item_sets.json` + `set` on accessories, rules `scripts/domain/item_sets.gd`, summed in `GameState.recompute_stats` (2 different pieces); the item card names the set and its bonus, the hero card shows "Juego: X (n/2)". Example *Atuendo de sabanero* (Faja de sabanero + Pañuelo rojo de sabanero: +1 Vel, +2 Prec, +10% Resist. Atarantado), live. Validator `check_modifiers` / `check_item_sets`; `tests/test_modifiers.gd`; Glosario `temporadas` / `juegos`; doc 14 §6.1–6.2, doc 04 §9, AGENTS §4.

### P8-07 · S · Day-1 readiness (owner)
- Status: `todo` · Depends: all P8
- Done when: [ ] the owner runs the release checklist in doc 14 on a release candidate build

### P8-08 · S · Armor icons show the garment
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-25: the owner looks at the icons in the Taller and on the hero sheet) · Depends: — · Spec: `.cursor/rules/stable-diffusion-assets.mdc`
- Found by P8-04: 37 of 40 armor icons in `assets/items` show a person wearing the garment instead of the garment itself, so they read badly on the hero sheet and in the Taller. Their manifest subjects now ask for the empty garment hanging on an iron hook (still life), with person/face/body in the negative; each is painted over its own rough drawing (2026-12-25; words alone kept putting people into the clothes). The other three (delantal de herrería, coraza de comal, coraza de carreta) are in P8-13.
- Done when: [x] every armor icon shows the object; [x] metadata; [x] validator clean

### P8-09 · S · Release builds on GitHub
- Status: `review` (Claude Code, `release/0.8.0-beta`, 2026-12-22: the owner opens the Windows zip from the draft release, merges the branch and publishes) · Depends: P8-01, P8-03 · Spec: `14` §2
- Owner 2026-12-22: release an `.exe` so people can help test. A push to `release/**` builds Windows and Linux, starts both with `-- --smoke` (the `.exe` on Windows) and leaves a draft release with the changelog's notes. First version: 0.8.0-beta. `tools/build.sh` also works in Git Bash on Windows.
- Done when: [x] the workflow passes on GitHub; [x] the draft release holds both downloads; [ ] the owner opened the Windows zip (doc 14 §2.8) and published it

### P8-13 · M · Every weapon and accessory icon shows the right object
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-25: the owner looks at the icons in the shops and on the hero sheet) · Depends: P8-08 · Spec: `.cursor/rules/stable-diffusion-assets.mdc`
- Owner 2026-12-25, on seeing the P8-08 armor icons: use the same style, with the correct design, for all other armor, accessories and weapons. That is 41 weapons, 83 accessories and the 3 armors P8-08 kept (delantal de herrería, coraza de comal, coraza de carreta). Many showed the wrong object (the oar was a boat, the shovel a hammer, the pickaxe a sword) or a person (scapular, spectacles, scarf, hat). Each is one whole object on the same dark wall, painted over its own rough drawing (`sketch` in the manifest); what can hang, hangs on the iron hook. Icons that already came from a rough drawing and show the right object may stay.
- Done when: [x] every weapon; [x] every accessory; [x] the 3 armors; [x] metadata; [x] validator clean. 107 of the 127 were redrawn; 20 accessories already came from their own drawing and show the right thing

### P8-10 · S · Three tests fail on the owner's Windows PC
- Status: `review` (Claude Code, `p8-10/windows-tests`, 2026-12-22: 56 of 56 on Windows; done once GitHub's checks pass on the pull request) · Depends: — · Spec: `10` "QA"
- Found by P8-09: on Windows (Godot 4.7.2, headless) `test_sfx` ("the same id right away is throttled"), `test_ui` ("each portrait's frame hugs its picture") and `test_perf_budget` (`static_mb` grows 16–17 MB over 1 expedition, budget 12) fail every time, also on `main` b4108b3. The same commit passes on GitHub (Linux). Find out whether each is the test or the game on Windows; the memory growth matters most, because players are on Windows.
- Causes (2026-12-22); none is a fault in the game:
  - `test_sfx`, `test_ui`: `tests/proc_runner.gd` read the child's output every 50 ms, and on Windows a print waits for that read, so each printed line cost 50 ms (40 lines: 1,978 ms, 167 ms when run directly). That is longer than the 45 ms sound cooldown, and it let the portraits' breathing (a scale) move the frame out of an exact comparison. It reads every 2 ms now, and neither test depends on timing.
  - `test_perf_budget`, memory: not a leak. Our font lacks ⚠ and ✕, so Windows loads Segoe UI Emoji (14.0 MB) and Segoe UI Symbol (2.7 MB) the first time one shows, once. Over 10 expeditions the town stays at 114–119 MB. The probe loads them before it counts; growth over the second expedition went from 17.4 to 2.5 MB (budget unchanged, 12).
  - `test_perf_budget`, title load: 2.4–4.0 s on the owner's PC, idle, around the 3 s limit, so it failed now and then. It is loading the scripts from source; packed, the whole start is about 2.7 s. `load_ms_windows` gives Windows 8 s; Linux keeps 3 s.
- Done when: [x] each cause is known; [ ] the suite passes on Windows and on GitHub

### P8-29 · S · The tracker still names a carrier who died in the last fight
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-26) · Depends: — · Spec: `13` §3.9 (P8-19 is the Pulpería drawings; P8-20 to P8-28 are left for that session and the voices one, P4-04c)
- Found by P8-30: `test_resume` failed once in three runs with the same seed. "Sacar a un vecino", at the end of the expedition: the screen says "La carga: Mariana." and, opened again, "Camina por su cuenta.", because `GameState._guest_carrier()` skips the dead and the tracker is not redrawn when the carrier dies. Only a text; nothing is lost.
- Done when: [x] the tracker redraws when the carrier dies (`combat_controller._mourn`, `expedition_screen._show_end`); [x] `tests/test_resume.gd` covers it (it fails without the fix)

### P8-31 · S · Two colours for skills that heal PV and stress
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-26: the owner looks at it in the game) · Depends: — · Spec: owner request
- Owner 2026-12-26: "Green are moves that heal HP and Blue are moves that heal Stress, moves that heal both HP and Stress should have both colors".
- `SkillIcon.kind_of(sk)`: green and blue split by the diagonal, with both corner marks (+ and ^). Ten skills: nine that heal PV and stress, and Vacuna de Refuerzo, a blue boost that also heals PV. Everywhere a skill icon shows (fight, Casa Comunal, hero sheet, Terminal, paths).
- Done when: [x] both colours; [x] told apart without colour (two marks); [x] `tests/test_action_cards.gd` checks every skill; [ ] the owner looks at it

### P8-30 · S · Short cards for the actions of a fight, the whole one on right click
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-26: the owner tries it) · Depends: P4-16 · Spec: owner request, `10` "Accessibility" and "Gamepad"
- Owner 2026-12-26: the tooltips in battle are too distracting and take too much space; "show a very minimal tooltip and if right clicked show the full tooltip".
- Hover: name and one line (numbers and statuses), plus why it can't be used or "¡Combo listo!", under the button over the log. Right click, T (hovered or focused action) or R3 (short, whole, none): the whole card. Also the Alforja's items in a fight. The side panel's Alforja, equipment and status badges keep their cards.
- Whole card: one row per status, the stress a skill costs its hero, and what it does to an enemy no longer in red.
- Done when: [x] mouse, keyboard and gamepad (`tests/test_action_cards.gd`); [x] looked at with text 1.0 and 1.3; [ ] the owner tries it

### P8-16 · S · The victory screen is too wide for some parties at the largest text
- Status: `todo` · Depends: — · Spec: `10` "Accessibility"
- Found by P8-15: `tools/ui_audit.gd -- --scale 1.3` sometimes reports "¡Victoria!" and the subtitle 16 px past the right edge at 1280x720 (2 of 5 runs; it depends on the random party).
- Done when: [ ] the cause is known; [ ] the audit finds nothing with the widest names of `data/heroes.json`

### P8-15 · M · A picture for every trap and curiosity
- Status: `in-progress (Claude Code, betomm/blissful-dijkstra-f06pdx, 2026-12-25)` · Depends: P4-28, P6-30 · Spec: `07` §5.2, `.cursor/rules/stable-diffusion-assets.mdc`
- Owner 2026-12-25: add art, in the style of the rest, for the traps and curiosities. That is 87 curios and 34 traps, which showed only text.
- Pictures: `assets/curios/<id>.png` and `assets/traps/<id>.png`, 640×360 with metadata, manifest ids `curio_<id>` / `trap_<id>`. Same painted style and shape as the town events; the light in `style` follows the region (Sótanos lantern, Bosque misty moon, Cañaverales moon and fire, Pueblo cold moon, Ruinas embers). Drawn in the cloud with `sd_local.py --bf16`, never on the owner's PC (handoff 128).
- Screen: the event panel shows the picture beside the text, toward the empty side of the stage; without a picture it looks as before.
- Done when: [x] 87 curios; [x] 34 traps; [x] each one looked at: it shows the thing its text describes; [x] the event panel shows them (test, screenshots at text sizes 1.0 and 1.3 and at 1280x800); [ ] the validator fails on a missing picture; [ ] the owner looks at them in the game

### P8-19 · M · The Pulpería's goods in the style of the equipment
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-26: all 36 in; the owner looks at them in the game) · Depends: P8-13 · Spec: `07` §5.2, `.cursor/rules/stable-diffusion-assets.mdc` step 4
- Owner 2026-12-26: the things sold at the Pulpería too, so that every item has the same format and style. That is the 36 consumables: dark, cropped at random, and many showed something else (the matches were cigars, the rosary hung on a woman, the salt was a black egg).
- Done when: [x] 36 icons painted over their own rough drawing in `tools/consumable_sketches.py`; [x] each one looked at large and at icon size: it shows what its text says; [x] the Pulpería page looked at in the game; [x] tests and validator pass; [ ] the owner looks at them in the game

### P8-18 · S · The camp's skills page focuses no choice for the keyboard
- Status: `todo` · Depends: — · Spec: `10` "Accessibility" (P7-10)
- Found by P8-17: after the meal, "Fogata — respiro" builds its own buttons (`_camp_respite_menu`) and none takes the focus, so Enter does nothing and Tab starts at the top bar. Every other event page focuses its first choice (`_event_button`). Decide which one: "Dormir" ends the camp if a player keeps pressing Enter.
- Done when: [ ] the page focuses a choice; [ ] `tests/test_keyboard.gd` no longer has to press Tab there

### P8-17 · S · 0.8.3-beta, the trap and curiosity pictures
- Status: `done` (Claude Code, `release/0.8.3-beta`, 2026-12-26: rebuilt with P8-19, P8-29 to P8-31 and P4-04d, and published by the owner) · Depends: P8-14, P8-15 · Spec: `14` §2
- Owner 2026-12-26: get the new pictures to the testers. 0.8.2-beta was already published, so its number is not used again (doc 14 §1). Save version 25, unchanged.
- Owner 2026-12-26: the published 0.8.3-beta was taken down (release and tag) to rebuild it with the Pulpería pictures (P8-19), and it also takes the short cards and two-colour icons (P8-30, P8-31) and P8-29. The session that finishes P8-19 rebuilds it, once, from this branch.
- Owner 2026-12-26: the hero lines (P4-04d) go in it too, as text; the release does not wait for the voices (P4-04c). Merge `claude/p4-04c-voices-deb270` before the rebuild.
- The random-seed runs found two real bugs, fixed here (an event whose first choice can't be taken held the keyboard focus, so Enter did nothing; and `scripts/ui/pad_nav.gd`: down from a gear chip left the hero sheet before its skills), and six tests that failed by themselves on some seeds.
- Done when: [x] doc 14 §2 steps 1–6; [x] the draft release holds the three downloads; [x] the owner published it

### P8-14 · S · 0.8.2-beta, the new item icons
- Status: `review` (Claude Code, `release/0.8.2-beta`, 2026-12-25. Published 2026-12-26) · Depends: P8-08, P8-12, P8-13 · Spec: `14` §2
- Owner 2026-12-25: get the new icons to the testers. 0.8.1-beta was already published, so its number is not used again (doc 14 §1). Only pictures changed since 0.8.1; save version 25, unchanged.
- Done when: [x] doc 14 §2 steps 1–6; [x] the draft release holds the three downloads; [ ] the owner opened the Windows zip and published it

### P8-12 · S · A Mac build, and 0.8.1-beta
- Status: `review` (Claude Code, `release/0.8.1-beta`, 2026-12-24: draft rebuilt with the new poses and the symbol font; somebody plays it on a real Mac. Published 2026-12-25) · Depends: P8-09 · Spec: `14` §2, `10` "Builds"
- Owner 2026-12-23: testers with a Mac need their own build (free: no Apple Developer account), and the next beta, numbered 0.8.1, brings everything in `main` for Windows, Linux and Mac.
- Done when: [x] the workflow builds the three and starts each one on its own system; [x] the draft release holds the three downloads and the steps for Mac; [ ] somebody played it on a real Mac; [x] the owner published it

### P8-11 · S · The game brings its own symbols
- Status: `review` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-24: looked at on Linux with system fonts off, its test passes on Windows; the owner looks at it on Windows) · Depends: P8-10 · Spec: `10` "Accessibility"
- Built: `assets/fonts/tico_symbols.ttf` (22 symbols, 17 KB, cut from DejaVu Sans by `tools/build_symbol_font.py`), put behind the default font by `ui_theme.gd` `add_symbols()`; `tests/test_symbol_font.gd` reads every script, scene, data and locale text.
- Found by P8-10: the game has no font of its own (Godot's Open Sans), and it lacks ₡ ⚠ ✔ ✕ ✗ ▲ ▼ ▸ ▾ ◆ ◇ ○ ● and the arrows. Each system lends its own font, so they look different per machine (⚠ and ✔ come from the emoji font on Windows), cost 17 MB there, and may be missing on a Linux without such fonts. Bundle a small font with only these symbols as a fallback, with its licence in the credits.
- Done when: [x] every symbol the game shows comes from a bundled font (a test checks it); [x] the licence is credited; [ ] looked at on Windows and Linux (Linux yes)

---

## P9 — Variety, voices and replay (owner 2026-12-21)

Owner 2026-12-21, on a review of what the game still lacks: "add all them including the other ideas except music and ambience". So **music and ambient sound are not in this phase**: P4-04b stays as it is ("owner: later"), and so do recorded voices (P4-04c). P9-11 is written lines only.

Owner 2026-12-21 (same day): **build all of P9 without stopping to ask, making the best decisions, and report when everything is done. Hero voices are text for now; no audio changes in any P9 task** (no new sounds, and `data/sfx.json` / `assets/audio/` stay untouched; reusing an existing sound id is fine). Calls made for the owner go in the handoff under *Decided for the owner*.

Already in the plan, so not repeated here: the owner's and new players' playtests (P5-03, P6-60, P7-11), the Pescador and Sabanero sprites (P6-23), the key art (P8-04).

Suggested order: P9-01, P9-02 → P9-10 → P9-13 → P9-11 → P9-12 → the rest in any order their dependencies allow. The owner's playtest comes before all of it if possible, because it may change these priorities. The Tico names below are working titles: check them against doc 08 when building.

Every P9 task follows AGENTS §2 and §4, and also:
- New text goes through `tr()` / `I18n.t()` or the data loaders, then `tools/extract_strings.py`. New rules get a Glosario entry (`data/glossary.json`), and a hint where a new player would be lost.
- New data gets validator checks and a test. New numbers go in `data/balance.json`, or in the system's own data file.
- A change to the save shape bumps `SAVE_VERSION` with a migration and the outgoing version's fixture (`tests/fixtures/README.md`). It was 23 when this was written.
- Player-facing changes get a line in `CHANGELOG.md` under `[Sin publicar]`.

### Groundwork

### P9-01 · S · Automatic checks on GitHub
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-21) · Depends: — · Spec: `10` "QA", `14`
- There is no `.github/workflows/`. Run the validator, `tools/test_telemetry_report.py` and the headless suite on every push and pull request, with Godot 4.7.2 downloaded and cached.
- Files: `.github/workflows/checks.yml`
- Done when: [x] validator and `tests/run_tests.gd` run on push and PR; [x] a failing test fails the check and its log is kept; [x] the Godot download is cached; [x] doc 10 "QA" describes it

### P9-02 · L→ split · Split `game_state.gd`
- Status: split into P9-02a–c · Spec: `13`
- `scripts/autoload/game_state.gd` has 3,851 lines and owns everything. Missions, mid-run saves and save slots all touch it. No behaviour change: `GameState` keeps its public functions as a facade and the callers don't change.
- **P9-02a · M · Save and migrations** out to their own script (`to_save_dict`, `apply_save_data`, sanitizers). Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-21: suite passes unchanged, every save fixture loads the same, doc 13 updated (all three boxes met)) · Depends: —
  - Built:
    - `scripts/state/campaign_save.gd` (321 lines): `SAVE_VERSION`, `to_save_dict`, `apply_save_data` with every migration, `_sanitize_runtime_hero`. `scripts/state/state_core.gd` starts the chain that `game_state.gd` extends, so callers did not change.
- **P9-02b · M · Expedition state** (mission fields, nodes, Luz, hunger, ledger) out to its own script. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-21: suite passes unchanged, every save fixture loads the same, doc 13 updated (all three boxes met)) · Depends: P9-02a
  - Built:
    - `scripts/state/expedition_state.gd` (1,238 lines): the mission variables and everything from `start_mission` to `complete_mission` (moving, Luz, hunger, curios and outcomes, hazards, roaming mini-boss, fight set-up, rewards).
- **P9-02c · M · Hacienda** (shops, stock, recruits, upgrades, bookings) out to its own script. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-21: suite passes unchanged, every save fixture loads the same, doc 13 updated (all three boxes met)) · Depends: P9-02a
  - Built:
    - `scripts/state/hacienda_state.gd` (1,254 lines): shops and stock, ranks, recruits, EBAIS and Clínica, bookings, upgrades, the week, town events. `state_core.gd` is down to 538 lines and `game_state.gd` to 630 (it was 3,853). Doc 13 §1.1 has the layer table and where new mission, save and town code goes.
- Done when (each): [x] full test suite passes unchanged; [x] every save fixture loads the same; [x] doc 13 updated

### P9-03 · S · Turn the seasons on
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: the seasons rotate with normal weeks between. Open: the owner reads the Spanish texts; AGENTS §4 needs the line below. The bot soak is short and almost all Aprendiz, so it doesn't prove the Veterano and Campeón bands; for those there are only sims of Mes de los difuntos.) · Depends: P8-06 · Spec: `04` §9, `14`
- Built:
  - `data/modifiers.json`: all three on, `selection: "rotation"`, from week 9, 4 weeks each, new `rotation_gap_weeks: 4` (lluvias 9–12, feria 17–20, difuntos 25–28, again from 33).
  - One-time hint the first time a season is on; Glosario "temporadas"; validator, tests, docs 04 §9 and 14 §6.1.
  - The expedition's top bar no longer pushes its buttons off the screen when a long title (the Portón) meets the season chip.
  - `playtest_campaign.gd --no-seasons`, `sim_combat.gd --season id`.
- Three seasons are built in `data/modifiers.json`, all `enabled: false`. Turn them on in `rotation`. Default: leave normal weeks between seasons, and none in the first weeks while the player learns. `rotation` has no pause today, so it needs one.
- Done when: [x] the seasons rotate with normal weeks between them; [x] AGENTS §4's "all `enabled: false`" line updated; [x] a bot soak shows the difficulty bands hold; [ ] owner reads the Spanish texts

### Top additions

### P9-10 · L→ split · Mission types and lengths
- Status: split into P9-10a–e · Spec: `01` §5.1–5.2, `04` §2, `05` §5, `07` §1–2
- Today every expedition ends by killing the region's boss. Doc 01 §5 specifies six objectives and three lengths; only the boss hunt exists.
- Rules that must hold: only the boss hunt counts as a region clear and gives memories, the portal key and Fragmentos; a region whose boss hasn't fallen always offers the boss hunt; the Portón (`final: true`) offers only its acts.
- Decisions needed (defaults): how much resolve XP a non-boss mission gives (default: XP by length, with medium equal to today's amount); how many missions are on offer (default: 3 a week across the open regions, plus the boss hunts).
- **P9-10a · M · Mission framework, exploring and lengths.** `data/missions.json` plus rules in `scripts/domain/missions.gd`; the hub picker shows objective, length and reward; the generator takes a length (short 8–12, medium 13–18, long 19–26 rooms); an objective tracker on the expedition screen; once the objective is met, the party chooses to go home or keep exploring. First type: *Reconocer el terreno* (explore X% of the rooms). Provision kits scale with length. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Done-when boxes met: can be won, abandoned and lost; generates in the 5 regular regions at the 3 lengths (12 seeds each, 180 maps, objective always reachable and met); tests; docs 01 §5 and 07.) · Depends: P9-02b
  - Built:
    - `data/missions.json` (types, lengths, offers, each region's room names), `scripts/domain/missions.gd` (pure rules), `scripts/state/mission_state.gd` (new GameState layer, now 6), `check_missions` in the validator.
    - Hub: "Encargo:" button and board (`scripts/hacienda/mission_board.gd`): 3 offers a week with objective, rooms, pay, XP, Reliquias, extra item and provisions, plus one boss hunt per open region.
    - Expedition: tracker under the Luz bar, mission rooms ("E" on the map) with 2–4 choices, "Encargo cumplido" (go home and get paid, or keep exploring), a mission section on the victory screen (`mission_flow.gd`, `mission_tracker.gd`).
    - First type, *Reconocer el terreno*: map 85 / 80 / 75% of the rooms; miradores count rooms from afar for Luz or risk.
    - Two hints, a Glosario entry (`encargos`), provision kits scaled by length.
- **P9-10b · M · Purge the altar and recover relics.** *Limpiar el altar* (altars that need a consumable or a fight) and *Recoger las reliquias* (objects in several rooms that take up alforja space). Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Done-when boxes met: can be won, abandoned and lost; generates in the 5 regular regions at the 3 lengths (12 seeds each, 180 maps, objective always reachable and met); tests; docs 01 §5 and 07.) · Depends: P9-10a
  - Built:
    - *Limpiar los altares* (1 / 2 / 3): marked on the map from the start; each one standing takes 3 / 2 / 1 more Luz per move. Holy water, an elite fight, or praying backwards (stress, risk of a curse).
    - *Los santos robados* (3 / 4 / 6): each saint takes 2 alforja spaces, shown in the grid; "Hacer campo" to leave things behind; carrying them draws ambushes in cleared rooms; the fast way may chip one (−10% pay).
- **P9-10c · S · Hunt an elite.** *Espanto suelto*: a named elite somewhere in the region, with clues to its room. Uses the roaming mini-bosses' placement (`_place_roaming`). Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Done-when boxes met: can be won, abandoned and lost; generates in the 5 regular regions at the 3 lengths (12 seeds each, 180 maps, objective always reachable and met); tests; docs 01 §5 and 07.) · Depends: P9-10a
  - Built:
    - *Espanto suelto*: ten named elites, two per region, at 120% of an elite's PV. It walks the map unseen; trails tell the direction and the distance, and enough of them mark it on the map.
    - Read a trail (Luz), leave bait (2 gallo pinto) or shout (it attacks at once). What the party knows decides who strikes first.
    - After 5 rounds it runs far away, keeps its wounds and stays marked.
- **P9-10d · M · Escort a survivor.** *Sacar a un vecino*: found in a far room, brought back to the entrance; has PV, can be hit in fights and doesn't fight. Failing costs stress. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Done-when boxes met: can be won, abandoned and lost; generates in the 5 regular regions at the 3 lengths (12 seeds each, 180 maps, objective always reachable and met); tests; docs 01 §5 and 07. Failing costs stress (15 if they die, 10 if left behind).) · Depends: P9-10a
  - Built:
    - *Sacar a un vecino*: ten named neighbours, two per region, held in a far room. Fight the guards, sneak, or sign a voucher (−35% pay).
    - On the way back they walk or a hero carries them (half the damage; that hero is slower). 22% of single-target attacks go to them unless a hero is on Guard. Guards give chase in cleared rooms.
    - PV bar on the tracker; bandages, a night at the fogata, +15% pay for arriving with 75% of their PV. If they die, the mission is lost and the party is told.
- **P9-10e · M · Balance and the bot.** `tools/playtest_campaign.gd` picks and plays every type; rewards per length (doc 04 §2.1); a 10-seed soak. Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: every Done-when box is met by the bot's numbers; a person should still play a few missions. Missions were judged against the boss hunt of the same difficulty with the same kind of party, not against the absolute bands (parties clear Aprendiz and Veterano above them, boss hunts included: P9-98).) · Depends: P9-10b, P9-10c, P9-10d
  - Built:
    - The campaign bot picks and plays the five mission types at every length (`tools/bot_missions.gd`), about 40 times faster (`tools/fast_expedition_screen.gd`), with `--mission`, `--length`, `--tier`, `--rows`, `--trial`, `--log`, `--real-ui`; `tools/mission_report.py` makes the tables.
    - `data/missions.json` tuned: pay, food, elites, Reliquias and item by length; pay by type; the prey's company; the neighbour's PV and guards.
    - Fixed: a weak party could chase the "Espanto suelto" for ever; it now holds out one round longer every time it has run.
- Done when (a–d): [x] the type can be won, abandoned and lost; [x] it generates in all 5 regular regions (test over many seeds: the objective is always reachable); [x] tests; [x] docs 01 §5 and 07 updated
- Done when (e): [x] each type and length is in its tier band; [x] economy slope in band; [x] report in `docs/playtests/`

### P9-11 · L→ split · Hero voices and bonds
- Status: split into P9-11a–c · Spec: `08` (read first), `03`, `01` §3
- Heroes never speak. Written lines only, no recorded voice (P4-04c).
- **P9-11a · M · Line engine.** `data/barks.json` ({trigger, class, sex, affliction, text}), a speech bubble over the fighter or on the party card, a cooldown and priority so it never spams, a setting to turn it off, readable with "Reducir movimiento". Triggers: crit given or taken, Al Borde, a companion's death, Quebranto or Virtud, low Luz, hunger, camp, victory, retreat. Shared lines for everyone. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Met: the validator checks triggers, classes and both sexes; no line repeats back to back (test_barks). The "owner reads the lines" box is tracked on P9-11b.) · Depends: —
  - Built:
    - Heroes comment in a speech bubble over their head and in the log: 13 situations (crits, Al Borde, a death, Quebranto / Virtud, camp, hunger, bonds…), text only.
    - `scripts/domain/barks.gd` picks the line (own RNG, 5 s cooldown, priorities, last 40 lines not repeated); `scripts/ui/bark_layer.gd` draws it.
    - Shared lines, including lines per Quebranto and Virtud, in `data/barks.json`.
    - Setting "Frases de los héroes" in Ajustes.
- **P9-11b · M · Lines for the 16 classes**, at least 12 each, in each class's voice, correct for both sexes, plus lines per Quebranto. Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: the owner has to read the lines. Met: at least 12 lines per class (15 each), checked per class and sex by the validator. Not met: "owner reads the lines".) · Depends: P9-11a
  - Built:
    - 240 class lines, 15 for each of the 16 classes, each class with its own way of talking (voseo or ustedeo, trade, humour). Longest: 57 characters.
    - "Voices" table in docs/03 describing each class's voice.
- **P9-11c · M · Bonds.** *Compadres* and *Pleitos* between pairs, formed at camp and after shared fights, with small effects in combat and on stress; shown on the hero sheet; eased at the Cantina or Iglesia. Saved per pair by hero uid. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Met: bond effects stay inside the difficulty bands (sim, Campeón, pooled over 900 chains per cell; see the limits below).) · Depends: P9-11a
  - Built:
    - Two heroes may become compadres / comadres or start a pleito after a won fight (8%) or a quiet night at the fogata (25%); at most 2 bonds per hero.
    - In a fight, while both stand: compadres +1 accuracy, +1 dodge, -5% stress; pleito -1 accuracy, +5% stress; each kind counts once. A compadre's death costs 12 stress.
    - Camp nights, camp care, the Iglesia and the Cantina change bonds. Shown on the hero sheet, hero card, expedition info, result cards and week report; Glosario entry, hint and bond lines.
- Done when: [x] the validator checks triggers, classes and both sexes; [x] no line repeats back to back; [x] bond effects stay inside the difficulty bands (sim); [ ] owner reads the lines

### P9-12 · L→ split · After the ending
- Status: split into P9-12a–b · Spec: `05` §3.3, `04` §8
- Winning closes the Portón and opens nothing new.
- **P9-12a · M · New game+.** *Otra vuelta*: a new campaign from the ending or title screen with *Maldiciones* chosen one by one (stronger enemies, dearer shops, less Luz, fewer beds…), each adding to a level that is recorded with the ending. Default: only records carry over, not heroes or colones. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: reachable from a won campaign, older won saves included; tests; the bot shows the clauses make a campaign harder in the expected order.) · Depends: P9-80
  - Built:
    - *Otra vuelta…* on the title screen and the ending page once any campaign has been won: a new campaign in an empty slot, with *cláusulas* added to the abuelo's contract, signed one by one. Ten of them, each with a level; the sum is that campaign's *Condena* (0 to 20).
    - They hold for the whole campaign: Luz, hunger, beds, prices, pay, Reliquias, stress, enemy PV and damage, Golpe de gracia.
    - The Condena shows while choosing, on the slot card and in the hub (tooltip: what was signed), and is recorded with the ending in `Records`. Nothing else carries over. With the three slots taken the card says so; it never deletes anything.
- **P9-12b · M · Endless descent.** *El Pozo sin Fondo*: opens after the ending; floors get harder, there is a camp every few floors, the party can leave with its loot between floors, and the best depth is recorded. Enemies from every region. Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: reachable from a won campaign, older won saves included (test, any save with the `campaign_won` flag); tests; a bot run says how far typical parties get. Two pictures wait for the art queue; the game uses fallbacks.) · Depends: P9-10a
  - Built:
    - *El Pozo sin Fondo*: first on the mission board once the campaign is won. Floors without end; each is a small map (7–9 rooms) of one of the five regions with enemies from the others mixed in, and the Portón's from floor 6. Fogata every 3 floors, the region's boss guarding the stairs every 5.
    - On every landing the party goes down, leaves with everything or stays. Each floor's pay waits in a bank that is collected only by leaving; a fall or giving up loses it. The Luz, hunger, wounds and alforja go on.
    - It has its own difficulty by floor (no resolve limits). The deepest floor finished, with who did it and the Condena, is in `Records` for the three slots.
    - The floors keep their region's hazards, places with a rule (P9-22) and announced attacks (P9-21). The town's residents start their stories again in an Otra vuelta.
    - Board, provisions advice, tracker, landing, victory screen, Bitácora, graves, Glosario and a hint know about it. `tools/sim_descent.gd` plays it with the bot.
- Done when: [x] each is reachable from a won campaign (including older won saves); [x] tests; [x] a sim shows how far typical parties get

### P9-13 · M · Resume an expedition
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: Boxes: [x] quitting in any room, at camp or in a fight comes back to the same place; [x] party, map, alforja, Luz, hunger, buffs and ledger match (byte for byte); [x] reloading can't change a result already rolled; [x] the crash card mentions the saved expedition; [x] save keys (v25, no bump: saves without them just load) and tests.) · Depends: P9-02a, P9-02b · Spec: `01` §4, `10`
- Built:
  - `scripts/state/run_state.gd` (new GameState layer): the save's `run` key holds the whole expedition packed and checksummed, plus `run_over` while the victory screen is open. A damaged or impossible run is dropped and the campaign kept.
  - `scripts/expedition/run_keeper.gd`: the screen saves where the party is on entering a room and with every result, before showing it, and goes back there.
  - `scripts/domain/dice.gd` (`Dice`): the expedition's own dice, saved with it. Outside an expedition they are the global generator.
  - `scripts/ui/expedition_menu.gd`: "Menú" (Esc) on the expedition: Volver al título / Salir. Continuar goes straight back; the slot card, its tooltip and the crash card say so.
  - `tests/test_resume.gd`, `tools/show_run.gd`, `tools/screens/resume_screenshot.gd`, validator `check_dice`; Glosario entry "Dejarla para después", a line in the map hint; docs 01 §4.8, 10 and 13 §2.2.
- `apply_save_data` always abandons the mission ("Never resume mid-expedition in this slice"), so closing the game mid-run loses it.
- Save on entering a room and when its result is settled. Default for fights: loading starts that fight again from its first round with the same seed, so quitting is no way out of a bad roll. Event results are saved before they are shown, for the same reason.
- Done when: [x] quitting in any room, at camp or in a fight comes back to the same place; [x] party, map, alforja, Luz, hunger, buffs and ledger match; [x] reloading can't change a result already rolled; [x] the crash card (P8-02) mentions the saved expedition; [x] save bump, migration, tests

### Combat

### P9-20 · M · Class combos
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: 20 combos in data with no class without one, shown on the button, its tooltip and the log, class parity within ±8 of the median (widest +7.5 Pistero, −6.2 Artesano), tests.) · Depends: — · Spec: `01` §2, `03`
- Built:
  - data/combos.json: one hero leaves a status, another hero's skill finishes the combo (more damage, crit, a small heal, stress relief or a stun). One opening pays one combo; the status stays.
  - A skill with a combo ready has a gold frame and two linked rings; its tooltip says which combo and against whom.
  - Rules scripts/domain/combos.gd, tests/test_combos.gd, hint, Glosario list, doc 01 §2.6 and the table in doc 03.
- A skill leaves an opening that a companion's skill can use, building on the statuses that exist (Fichado, Amarrado, Atarantado, Quemado…). At least 12 pairs with their own names, so that no class is without one. The skill button shows when a combo is ready.
- Done when: [x] 12+ combos in data; [x] shown on the skill button, its tooltip and the log; [x] class parity stays within ±8 (P7-07's sim frame); [x] tests

### P9-21 · M · Enemies announce their big attacks
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: every Done-when box is met except "boss sims back in band" for one row of 24: Cañaverales Campeón fell from about 60% to 54% (600 chains; band 55–70). Met: telegraph checked by the validator, every apex boss has one, a stun cancels it, the sign is a shape and not only a colour.) · Depends: — · Spec: `01` §2, `05` §2.7
- Built:
  - 28 enemies (all bosses, elites and roaming mini-bosses) have a `telegraph` in data/enemies.json. At the end of its turn the enemy shows a danger triangle with "!", and its next turn is that attack with +10% damage.
  - Answers: Guardia halves it even if it is magical, a stun or a kill cancels it, a hero who leaves its reach makes it miss. The hero it aims at always plays first.
  - Rules scripts/domain/telegraph.gd, badge scripts/ui/intent_badge.gd, tests/test_telegraph.gd, hint, Glosario, doc 05 §2.9.
- Bosses and elites prepare their strongest skill one turn ahead, with an icon and a tooltip on the unit. Guarding, stunning, moving out of reach or killing the enemy answers it. Ordinary enemies stay unannounced.
- Done when: [x] `telegraph` in enemy data, checked by the validator; [x] every apex boss has one; [x] stunning cancels it; [x] the icon doesn't rely on colour alone; [x] boss sims back in band

### P9-22 · M · Fights where the place matters
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: met: 2 places per regular region, both sides, shown before the first turn and in a tooltip, tests. "Sims in band": 23 of 24 boss rows; Cañaverales Campeón is about 54% (band 55–70), already so with the announced attacks alone (52.7% on seed 1, see P9-21).) · Depends: — · Spec: `05` §1, §3
- Built:
  - data/arenas.json: ten places (Piso podrido, Agua a la rodilla, Neblina, Suelo de barro, Cañal en llamas, Viento en el cañal, Campanadas, Eco de la plaza, Lava cerca, Lluvia de ceniza) on 30% of ordinary fights (`arenas.chance`); never elites, bosses or ambushes.
  - A sign under the top bar with the rules and advice in its tooltip, plus a log line; hint, Glosario list.
  - Rules scripts/domain/arena.gd, sign scripts/ui/arena_chip.gd, tests/test_arenas.gd, doc 05 §1.6.
- Only a few bosses change the arena today. Add fight conditions per region (*Neblina*, *Cañal en llamas*, *Piso podrido*, *Campanadas*, *Lava cerca*) that affect both sides and that the player can use, on a share of regular fights.
- Done when: [x] 2 per regular region in data; [x] shown before the first turn and in a tooltip; [x] sims in band; [x] tests

### Heroes

### P9-30 · L→ split · A personal quest per class
- Status: split into P9-30a–c · Depends: P9-10b · Spec: `03`, `08`, `05` §5
- A hero at high resolve gets a short story of their class: a card in town, one special mission, a choice, and a lasting reward (default: a unique accessory for that class).
- **P9-30a · M · Framework and 4 classes** (Campesino, Abuela, Tecnólogo, Montador). Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: engine and the first four stories (Campesino, Abuela, Tecnólogo, Montador). Met: each quest can be finished and failed; a hero's death ends it cleanly. Open: the owner reads the texts; 8 icons in the art queue.)
  - Built:
    - From Resolución 4 (`balance.json quests.min_level`) each hero has their class's story: a floating note over the town, a chip on the hero card, a section in the sheet, rows on the mission board and the card (`scripts/ui/quest_card.gd`, `quest_notice.gd`).
    - Each story is one mission of its own (`data/class_quests.json`: a mission type with plain numbers, its own rooms, names, guest or prey), started with `start_offer`; the hero must be in the party. The last room has two endings, each with its own text, aftermath and accessory.
    - Rules in `scripts/domain/class_quests.gd`, state in the new layer `scripts/state/quest_state.gd` (between `mission_state.gd` and `campaign_save.gd`), `hero.quest` saved in v25 (missing = fresh).
    - `class_only` accessories: only that class wears them, one per hero at a time; no price; never sold, stolen, dropped, given or found.
    - Hint, Glosario entry, validator (`check_class_quests`: a quest can always be finished, texts fit the screen), `tests/test_class_quests.gd`, `tools/screens/quests_screenshot.gd`, docs 03, 05 §5, 13 §1.1 and §3.10.
- **P9-30b · M · 6 more classes.** Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: six more stories (Guachimán, Médica Josefina, Curandero, Exorcista, Maestra Rural, Pistero de Motocross). Met: each quest can be finished and failed; a hero's death ends it cleanly. Open: the owner reads the texts; 12 icons in the art queue.) · Depends: P9-30a
  - Built:
    - Six quests in `data/class_quests.json` and 12 `class_only` accessories in `data/items.json`; no new rules.
    - Each plays differently: Guachimán, four stops with footsteps catching up; Médica, a cool box that takes 3 alforja slots; Curandero, close the stalls that sell his fake remedy; Exorcista, rub out the seals, then a named elite fight or none; Maestra, three pupils with a room each; Pistero, a rider chasing the party all the way.
    - The stories survive closing the game at any point (P9-13): `tests/test_quest_resume.gd` plays three on the real screen, closing at every kind of moment, and closes at the last room, its result and the news for both endings of all ten.
    - `expedition_screen.gd`: the wide event panel now starts at 200 characters (was 260), so three-choice rooms fit at text size 1.3.
- **P9-30c · M · The last 6**, with the Chamán Bribri written respectfully (owner 2026-11-26). Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: the last six stories (Cazadora de Cerro, Artesano de Sarchí, Cafetalera, Pescador del Pacífico, Sabanero de Guanacaste, Chamán Bribri): all 16 classes have one. Met: each quest can be finished and failed; a hero's death ends it cleanly. Open: the owner reads the texts; **a Bribri reader has to read the Chamán's story, *Las estacas*, before release** (doc 08 §6); 12 icons and 2 portraits in the art queue.) · Depends: P9-30a
  - Built:
    - Six quests in `data/class_quests.json` and 12 `class_only` accessories. `QUEST_CLASSES_PENDING` in the validator is empty: a new class now needs its story.
    - Each plays differently: Cazadora, a trail to read in order, few words; Artesano, wheel pieces that fill the alforja and draw the church's dead; Cafetalera, a night that eats Luz until the pickers leave; Pescador, a talking snapper to carry out in a bucket; Sabanero, two musicians and an offended horse; Chamán, putting right what the hacienda did, where every fight can be avoided.
    - A guest may have its own portrait (`flavors.vecino[].art` → `vecino_<art>.png`) and its own "on foot" button (`guest.walk_label`). Nachito (P9-30a) no longer shows the grown-up neighbour's face: no picture until his exists.
    - Long event texts use the wide panel from 180 characters (was 200), so the panel for who carries the guest fits at text size 1.3; this helps the rescue mission too.
- Done when: [x] each quest can be finished and failed; [x] a hero's death ends it cleanly; [ ] owner reads the texts

### P9-31 · L→ split · Specializations
- Status: split into P9-31a–b · Spec: `03`, `01` §6.3
- At high resolve (default: level 4) each hero chooses one of two paths at the Casa Comunal, for good. A path changes one or two known skills and a stat; it adds no eighth skill, so the 7-per-class rule holds.
- **P9-31a · M · Engine, screen and 4 classes.** Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: engine, screen, save key and tests; balance is under P9-31b) · Depends: —
  - Built:
    - `data/specializations.json` + `scripts/domain/specializations.gd`: a path writes fields over one or two of the class's skills (before the rank bonus, `GameState.base_skill`) and adds a stat bonus in `recompute_stats`. No eighth skill, skill ids unchanged. Hero key `spec`.
    - Casa Comunal: both paths under the skills (`scripts/ui/spec_box.gd`), a confirmation, then only the chosen one. Chip on the hero card; a section on the sheet. `GameState.choose_spec` / `spec_block_reason`.
    - Validator (merged skills pass every skill check), glossary entry "Caminos del oficio", `sim_combat.gd --spec <ids|auto>`, and the campaign bot picks paths (`sim_policy.gd best_path`).
- **P9-31b · M · The other 12 classes and balance.** Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: both boxes met (2 paths per class; each within ±8 of the median), but a party where everybody has a path clears Campeón about 96% of the time in the sim (band 55–70%). That needs a decision.) · Depends: P9-31a
  - Built:
    - The 32 paths' final numbers and texts, tuned in five rounds; doc 03 "Los caminos" (table); `docs/playtests/2026-12-21-p9-31.md`.
- Done when: [x] 2 paths per class in data; [x] both paths of a class within ±8 of the median in the sim; [x] save bump, tests

### P9-32 · S · Rename heroes
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: both Done-when boxes met (the name shows everywhere, logs and old bookings included; saved; tests)) · Depends: — · Spec: `02`
- Built:
  - `scripts/domain/hero_names.gd` (rules: up to `limits.hero_name_max` = 16 characters, letters and simple marks, no name in use), `scripts/ui/hero_name_row.gd` (the pencil on the hero sheet), `GameState.rename_hero` / `rename_block_reason` (town only). Last week's report, the event report, and the hero's rows in the Bitácora (now with `uid`) take the new name (`Records.rename`).
  - The roster row's text may shrink to 9 when it has no warning, Quebranto or booking, so the longest name fits.
- A pencil on the hero sheet in town. A length limit that fits every card at "Muy grande", no empty names, and recruits still skip names in use.
- Done when: [x] the name shows everywhere, including logs and old bookings; [x] saved; [x] tests

### Hacienda

### P9-40 · M · Cemetery
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: everything works, but the building shows a drawn placeholder until the town is repainted. Met: every death listed, older saves keep their dead, tests. Not met: "building with town art (repaint, P4-19)", which is P9-42's.) · Depends: — · Spec: `02`, `08`
- Built:
  - *Cementerio de la Hacienda*, a tenth building: a grave per dead hero (name, class, level, weeks, region, what killed them) with an epitaph by class, cause and region, right for men and women.
  - Once a week, flowers on one grave: every living hero loses `cemetery.flowers_stress` (4) stress.
  - The game now records how each hero died: which enemy and skill, a trap, a curio, a choice in a mission room, bleeding or poison, a Colapso.
- The fallen are saved, but they only show as a count on the ending screen and as candidates for the resurrection event. Add a *Cementerio* to the town with a grave per hero: name, class, week, region, what killed them, and an epitaph. Once a week, leaving flowers calms stress a little.
- `limits.graveyard_cap` keeps only 12, so keep a short record of every fallen hero apart from the full hero data. The cause, region and week of death aren't kept today; older graves show what is known.
- Done when: [x] building with town art (repaint, P4-19); [x] every death listed; [x] older saves keep their dead; [x] tests

### P9-41 · L→ split · Town residents
- Status: split into P9-41a–b · Spec: `02` §12, `08`
- The people who run the buildings, each with a portrait and a small story told over several weeks (the padre, the cantinera, the herrero, the pulpero, the doctora del EBAIS…).
- **P9-41a · M · Engine and 3 residents.** Conversations gated by week, region clears and earlier choices; a mark on the building when there is something new. Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: the engine and the first three residents (Padre Abarca, Nury, Don Arcadio) are done. Met: each story has at least 4 steps and choices with an effect. Not met: portraits (manifest entries ready, art queue), owner reads the texts.) · Depends: —
  - Built:
    - `data/residents.json` + `scripts/domain/residents.gd` (pure): steps gated by week, region clears, story flags and earlier answers (their own or another resident's); lines with their own `when`; optional steps (deaths); at most 2 new conversations a week, unheard ones wait.
    - Card `scripts/hacienda/resident_card.gd`, button with the portrait in the building's window (`resident_button.gd`), speech bubble with "!" over the building (`town_building.gd set_news`).
    - Answers can move colones, Reliquias, stress, one consumable, or a discount at one building for that week. Discounts don't add up: the better one counts.
    - `GameState.residents` saved in v25 (missing = every story from the beginning, two a week). `tools/validate_residents.py`, `tests/test_residents.gd`, `tools/screens/residents_screenshot.gd`, hint, Glosario, doc 02 §12.3, doc 13 §2.
- **P9-41b · M · The other residents.** Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: ten residents, one per building. Met: each story has at least 4 steps and choices with an effect. Not met: portraits (ten manifest entries ready, art queue), owner reads the texts.) · Depends: P9-41a
  - Built:
    - Seven more residents (Don Quincho, Doña Zulay, Doña Auristela, Dra. Sibaja, Danilo, Doña Zobeida, Don Delfín) and a fifth step for Nury. 44 steps in all, one of them only if someone has died.
    - The stories cross: Quincho and Nury, Nury's brother in Auristela's minutes and Delfín's empty plot, Danilo's radio and the doctor, Arcadio's lock on Zobeida's box. They fit the Diario: 1957 (the harvest), the zafra and its foreman, the crater's smith, the bell of Cartago Viejo, the three notaries.
    - About nine more lines each that react to deaths, clears, town events, an empty purse and the ending.
      | Edificio | Quién | Su historia |
      |---|---|---|
      | Iglesia Vieja | Padre Abarca | Once años pidiendo un techo a la Curia; halla un libro de difuntos con gente viva, confiesa que cree más en el diablo que en el Otro, y al final el techo lo hace el pueblo. |
      | Cantina | Nury | Cada noche le sirve un trago a su hermano Chemo, que se fue a la zafra y no volvió. Al liberar el cañal regresa su sombrero, y una noche, su canto. |
      | Pulpería | Don Quincho | El abuelo le debe 3,25 desde 1957, pero ese invierno pagó en secreto las cuentas de todos. Y «un amigo» lleva 22 años regalándole hielo a Nury. |
      | Terminal | Doña Zulay | En 1987 anunció tarde un bus que nunca llegó; le guarda el andén cuatro. Cuando calla la campana de Cartago Viejo, el bus entra. |
      | Taller | Don Arcadio | De niño haló el fuelle las tres noches en que se forjó el encargo del abuelo. Cuando el martillo del cráter se calla, aprende a vivir con el silencio. |
      | Casa Comunal | Doña Auristela | Preside una junta con dos miembros difuntos que sí llegan. El abuelo «se robó» la plata del puente: la gastó en la gente de la quema. |
      | Clínica / EBAIS | Dra. Sibaja | Vino por un año, hace seis. Inventa códigos para espantos, atiende a un difunto los jueves y por fin le sale el traslado. |
      | Guardabosques | Danilo | Su compañero se perdió en la niebla hace nueve años y todavía llama por radio a las 5:40. Al vencer a la Segua, alguien le da el relevo. |
      | Feria Nocturna | Doña Zobeida | El abuelo le empeñó el silbido. Ella también firmó con los notarios: por eso vende de noche y carga los malditos. |
      | Cementerio | Don Delfín | Cuida a los difuntos como a vecinos. El abuelo está enterrado de pie, y compró al lado un campo «para el primero que vuelva». |
- Done when: [x] each story has at least 4 steps and one choice with an effect; [x] portraits with metadata; [ ] owner reads the texts

### P9-42 · M · The town changes as you improve it
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: works and is tested; the owner has to look at it. Met: [x] 3 states per upgradable building, with metadata; [x] seams invisible next to neighbours in any state (checked at 1280x720 and 1920x1080, mixed, hovered, in the rain); [x] texture budget holds (38.6 MB imported of 60). Not met: [ ] owner look. The town art box of P9-40 (Cementerio) is met too.) · Depends: — · Spec: `02` §1, `11`
- Built:
  - Every building has three pictures (venido a menos, en pie, en su mejor momento), chosen by the share of its upgrade levels bought: from 25% repaired, from 75% thriving (`balance.json` `town.*`). The Cementerio has no upgrades and follows the regular regions cleared (2 of 5, 4 of 5).
  - The states are edits of today's painting (`tools/town_states.py`, positions in `tools/town_states.json`): lamps, boards, fallen plaster, moss, weeds; or lit windows, fresh paint, flowers. `tools/town_paint.py --states` redoes all of them in under a minute without Stable Diffusion.
  - The Cementerio is painted into the town (drawn by hand, then img2img; `tools/town_cementerio.py`).
  - Each cleared region adds to the plaza: bulbs, papel picado, neighbours (`data/town_growth.json`, `scripts/hacienda/town_decor.gd`).
  - Buying an upgrade: when the window closes the building turns into its new picture, with a few motes of light and one line. Still with "Reducir movimiento".
  - Rules `scripts/domain/town_growth.gd`, drawing `scripts/hacienda/town_look.gd`, `tools/validate_town.py`, `tests/test_town_look.gd`, `tools/screens/town_states_screenshot.gd`; docs 02 §1.1, 10, 11.
- Buildings look the same at every upgrade level. Paint three states of each (run-down, repaired, thriving) with `tools/town_paint.py`, chosen by how much of the building's upgrades are bought. Region clears also show in town (lights, people, papel picado).
- Done when: [x] 3 states per upgradable building, with metadata; [x] seams invisible next to neighbours in any state; [x] texture budget holds (`data/perf_budget.json`); [ ] owner look

### Items and enemies

### P9-50 · M · More trinket sets
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: 8 sets built and measured. Met: 8 sets. Not met: the five new icons (art queue). Partly met: no set moves a class out of ±8, except that Pistero (84.9, 85.5) and Campesino (85.0) end up to 0.8 over the 84.7 edge, inside the noise and like ordinary pairs do on the Pistero.) · Depends: P8-06 · Spec: `04` §9
- Built:
  - 8 trinket sets in `data/item_sets.json` (sabanero, contra mal de ojo, herencia de la abuela, promesa de romero, lagartero, domingo de estadio, cogida de café, turno de la noche): existing accessories plus 5 new ones (450–550 ₡).
  - `tools/sim_combat.gd --wear class=item+item`; `tests/test_trinkets.gd`; doc 04 §9 table.
- One set exists (*Atuendo de sabanero*). Bring it to 8, mixing existing accessories with new ones and aimed at different roles. Both pieces fill both accessory slots, so a set must beat two good single trinkets for some builds, but not for all.
- Done when: [x] 8 sets; [x] new icons with metadata; [x] sim: no set moves a class out of the ±8 band

### P9-51 · S · More cursed trinkets
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: 15 cursed trinkets, 10 of them with a rule-changing drawback (5 asked), validator clean. Not met: the ten icons (art queue).) · Depends: P3-05b · Spec: `02` §8
- Built:
  - 10 cursed trinkets whose `curse` changes a rule: no Guardia, attack skills only, no retreat, one position forward each fight, eats for two, Luz / colones / party stress per fight, weaker healing, starts Fichado.
  - Rules in `scripts/domain/curse_rules.gd`, small hooks in the state layers, the combat controller, camping and items; buttons a curse turns off say why; Glosario "malditos"; doc 02 §8 table; validator `CURSE_RULE_KEYS`.
- From 5 to 15, still sold only at the Feria. Favour drawbacks that change how you play (no Guard, always drawn to position 1, eats double) over plain stat losses.
- Done when: [x] 15 cursed accessories; [x] at least 5 with a rule-changing drawback; [x] icons with metadata; [x] validator clean

### P9-60 · M · Bestiary
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: All boxes met: all 69 enemies, a short lore each, keyboard use, older saves start empty, tests.) · Depends: — · Spec: `05` §2, `08`
- Built:
  - *Bestiario*, the Archivo's second book: a page per enemy, by family, "???" until met. Portrait and family on sight, each skill once it is used, each boss phase once it happens (before that, only how many are missing), then elements and resistances, lore and drops after 3 / 5 / 8 kills (bosses and roaming mini-bosses 1 / 1 / 2).
  - In a fight: B, or the "Bestiario (B)" button on an enemy's panel, opens it at that enemy. That panel shows what it showed before.
  - The enemy panel now stays inside the stage at text size 1.3 (it ran under the lower panel).
- *Bestiario*: a page per enemy that fills in as you fight it: portrait on sight, skills once used, elements and resistances after a few kills, lore and drops later. Kill counts are saved. Bosses hide their phases until seen. Opened from the hub and from an enemy in a fight.
- Decision needed (default): enemy tooltips keep showing what they show now; the Bestiario adds to them and hides nothing.
- Done when: [x] all 64 enemies; [x] a short lore text for each; [x] keyboard use; [x] older saves start empty; [x] tests

### P9-61 · M · More infernales
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: 5 enemies in the pools and in 4 authored squads (2 asked). Not met: portraits (art queue). Partly met: Portón Campeón is in band; Ruinas Campeón is in band (64.3) only when the party lines up between fights, and 49.7 (band 55–70) in the plain P7-07 frame.) · Depends: — · Spec: `05` §2.5, §2.7
- Built:
  - Ruinas: Fogón endemoniado, Bailarín de cascos, El Mico Malo (elite). Portón: Cachudo de la reja, Testaferro del Pacto, and the Bailarín and the Mico too.
  - They bring doc 05 §2.5's hooks to ordinary fights: burn and Salado that pile up, forced moves, Luz taken away.
  - `sim_combat.gd --reform`; doc 05 tables; test in `tests/test_enemies.gd`.
- 9 infernales against 11 to 15 in the other families. Add 5 ordinary or elite ones for the Ruinas and the Portón: one basic attack + 1–3 specials, elements, 3 drops, Tico names, framed portraits.
- Done when: [x] 5 enemies with portraits and metadata; [x] in the pools and at least 2 authored squads; [x] Ruinas and Portón sims in band

### Visuals

### P9-70 · M · Combat effects
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: met: every element and skill kind has an effect; softer (one still glow) with "Reducir movimiento"; no nodes in `instant` sims; frame budget holds. Needs a human look in motion on a real GPU.) · Depends: — · Spec: `10`, `13`
- Built:
  - `data/combat_fx.json`: effects by element, skill kind, weapon hit (skill / class / family), status, tick and moment. `scripts/combat/combat_fx.gd` draws them; `scripts/ui/fx_textures.gd` paints the textures in code (no art files); `scripts/ui/fx_particles.gd` builds particles (shared with the weather).
  - One-line `_fx(...)` hooks in `combat_controller.gd`; `_build_effects()` in `expedition_screen.gd`.
  - `tools/validate_fx.py` (called by validate_data.py), `tests/test_combat_fx.gd`, `tools/screens/fx_screenshot.gd`, doc 10 "Combat effects".
- Attacks are pose swaps and tweens. Add particles for each element, for hits, crits, healing and statuses, chosen from data by skill type and element.
- Done when: [x] every element and skill kind has one; [x] off or softer with "Reducir movimiento"; [x] skipped in `instant` sims; [ ] frame budget holds

### P9-71 · S · Camera on the big moments
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: met: zoom and pause on a crit, a hero falling to Al Borde and a phase change; click targets right during and after (tested); nothing leaves the stage at text size "Muy grande" (1.3, screenshots and test). Needs a human feel check of the pauses.) · Depends: P9-70 · Spec: `10`
- Built:
  - `scripts/combat/combat_camera.gd`: scenery and weather zoom toward the fighter, the fighter steps closer, the rest dims, the fight holds 0.27–0.66 s (divided by the combat speed), then eases back.
  - Numbers in `data/combat_fx.json` `camera`; the controller awaits `_moment(id, unit)`.
  - `tests/test_combat_camera.gd`, `tools/screens/camera_screenshot.gd`, doc 10 bullet.
- A short zoom and pause on crits, Al Borde and boss phase changes, following the combat speed setting. Off with "Reducir movimiento".
- Done when: [x] all three moments; [x] click targets stay right during and after the zoom; [x] nothing leaves the screen at text size "Muy grande"

### P9-72 · M · Weather and candlelight
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: met: each Luz tier and each region looks different; text on the scenery is 5.8:1 or better at worst in every region at every tier (the darkest included); "Reducir movimiento" stops flicker, mist and particles (light and colours stay); frame budget holds. Needs a human look in motion on a real GPU.) · Depends: — · Spec: `01` §4.5, `10`
- Built:
  - `data/atmosphere.json` (5 Luz tiers, 6 regions, town seasons), `scripts/ui/atmosphere.gd` (one backdrop shader: candle, region colour, mist, ground light, brightness cap behind texts; fighters darken away from the candle), `scripts/ui/weather_layer.gd`.
  - `scripts/hacienda/town_weather.gd`: rain, ripples, mist and a cold tint while the Temporada de lluvias is active.
  - `check_atmosphere` in `tools/validate_fx.py`, `tests/test_atmosphere.gd`, `tools/screens/atmosphere_screenshot.gd`, docs 01 §4.5 and 10.
- Visual only (no ambient sound). Candlelight that flickers and closes in as Luz drops, rain, mist, ash and sparks by region, and rain in town during *Temporada de lluvias*.
- Done when: [x] each Luz tier and each region looks different; [x] text contrast still passes in the darkest tier; [x] off with "Reducir movimiento"; [ ] frame budget holds

### Usability

### P9-80 · M · Save slots
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: All four Done-when boxes met: create, load and delete with confirmation; the old save is moved, never lost; the report zip includes every slot; tests.) · Depends: P9-02a · Spec: `10`, `14`
- Built:
  - Three slots, `user://save_1.json` to `save_3.json`, each with its own `.bak`, broken-save and newer-save handling. `scripts/data/safe_file.gd` holds the crash-safe file code; `SaveService` has `slot_info`, `open_slot`, `start_slot`, `delete_slot`, `last_slot`.
  - The old `save.json` moves, unread, to the first free slot at start. The rename is the commit point, and a cut-off move finishes at the next start.
  - Title screen: three slot cards (`scripts/ui/slot_card.gd`) beside the menu. Continuar opens the slot played last; Nueva campaña takes the first empty slot; only Borrar removes a campaign, with Cancelar focused.
  - `Records` autoload (`user://records.json`), shared by the slots, empty for now, for P9-12a.
  - Report zip: every slot, its copies and the records; `info.txt` has a line per slot. Telemetry lines carry `slot` and `telemetry_report.py` keeps slots apart.
- One `user://save.json` today. Three slots on the title screen, each showing week, colones, regions cleared and date. The existing save becomes slot 1; each slot keeps its own `.bak`, and the broken-save and newer-save handling work per slot.
- Done when: [x] create, load and delete (with confirmation); [x] the old save is moved, never lost; [x] the report zip includes every slot; [x] tests

### P9-81 · M · Gamepad
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: the owner has to try it on a real gamepad. Met: [x] an expedition and a week in town with only a gamepad (tests/test_gamepad.gd, from the title screen); [x] prompts switch by themselves; [x] keyboard play unchanged (test_keyboard). Not met: [ ] tried on a real gamepad by the owner.) · Depends: P7-10 · Spec: `10` "Accessibility"
- Built:
  - `Gamepad` autoload (scripts/autoload/gamepad.gd): knows the last device used, moves the focus by position in every screen and dialog, never loses it, shows the focused control's hover card, scrolls with the right stick, draws the button prompts. Dialogs and cards get it without any code of theirs.
  - Bindings in project.godot + scripts/ui/controls.gd; Ajustes → "Controles", Glosario entry `mando`, a hint the first time.
  - Per screen: scripts/hacienda/hub_pad.gd (LB / RB buildings, LT / RT parts of the screen, X alforja or an item's menu, Y sheet) and scripts/expedition/expedition_pad.gd (d-pad walks, LB / RB target or hero, X alforja, Y sheet, Start the expedition's menu). Equipping, selling and filling a slot without dragging: scripts/ui/item_menu.gd. Names: scripts/ui/letter_grid.gd.
  - The Casa Comunal page scrolls inside its window (570 px at text size 1.0 and 1.3, resident's button in place; 619 and 700 before).
- The d-pad already walks the map through `ui_*`. Cover the rest: focus on every screen, combat hotkeys, tabs, tooltips on focus, moving items without dragging, and button prompts that follow the last device used.
- Done when: [x] an expedition and a week in town with only a gamepad; [x] prompts switch by themselves; [x] keyboard play unchanged (`test_keyboard`); [ ] tried on a real gamepad by the owner

### P9-82 · M · Achievements
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: All boxes met: 37 achievements, each unlocked by a test (the validator checks it); the 7 secret ones hide name and text; off in `-s` runs.) · Depends: — · Spec: `08`
- Built:
  - *Logros*, the Archivo's third book, and a small notice at the top of the screen (6 seconds, no clicks, no sound; several at once share it).
  - Kept in `user://records.json` through P9-80's `Records`: they last across campaigns and slots.
  - The signal `Achievements.unlocked(id, store_id)` and `sync()` are there for a store; every achievement has a `store_id`. No store is connected.
- About 30 *Logros* in `data/achievements.json`, kept outside the campaign save so they last across campaigns, with a page and a small notice. Written so a store's achievements can be connected later.
- Done when: [x] 30 achievements, each with a test that unlocks it; [x] secret ones hide their text; [x] off in `-s` runs

### P9-83 · S · Expedition history
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: All boxes met: a page in the hub, saved with migration, shown in brief on the ending screen, tests.) · Depends: — · Spec: `02`
- Built:
  - *Archivo Familiar*: one "Archivo" button in the town banner (or F2), a dialog with a tab per book (keys 1–3, arrows for the list). First book: *Bitácora*, a row per expedition (week, region, difficulty, result, who went, who died, what it brought) plus campaign totals.
  - `GameState.records` (rules in `scripts/domain/records.gd`), saved whole under `records`; the log keeps the last `limits.expedition_log`, the totals never stop. The ending screen shows a short version.
- *Bitácora*: past expeditions with week, region, difficulty, party, result, loot and deaths, plus campaign totals. Keep the last 100. Telemetry isn't the source: the player can delete it.
- Done when: [x] a page in the hub; [x] saved with migration; [x] shown in brief on the ending screen; [x] tests

### Reach

### P9-90 · L→ split · English translation
- Status: split into P9-90a–e · Depends: P7-05 · Spec: `08`, `10` "Localization"
- `locale/en.po` has about 74 of 4,100 texts. Tico names and folklore stay in Spanish with a short gloss where needed. New P9 text adds to the total, so finish this late.
- **P9-90a · M · Glossary of terms, then every UI string.** Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-21: Glossary written, checker in place, all 1,329 code and scene strings in English. Of P9-90's four boxes: "placeholders and plurals checked by a script" is met. "UI audit passes in English at 1.0 and 1.3" holds today (0 findings) and must be rerun once the data texts are in. "No Spanish left on an English screen" waits for P9-90b/c. "(prueba)": there is no such label in the code; `Settings.LANGUAGES` already says plain "English" (nothing to remove).)
  - Built:
    - `docs/16-english-glossary.md`: voice, what stays in Spanish, core terms, statuses, levels / Light / elements / families, places, classes (m / f), recurring questions.
    - `tools/check_translation.py`: progress per data file; `--todo` / `--merge` numbered batches (or a JSON of key → translation); refuses broken placeholders, `{numbers}`, BBCode, title lines, plurals. `validate_data.py` runs it: broken = error, unfinished = one warning.
    - `locale/en.po`: all code and scene strings, plus the small term files (town, heroes, progression, balance, item_sets).
    - Text that could not be translated now can: resolve level names, the map's room letters (F T C R B), " a toda la cuadrilla" in item cards, class names in town events, the compact "R · F" counter, "+5% damage" without the Spanish space (`I18n.percents`).
    - `tools/ui_audit.gd -- --lang en --leftovers <file>`: the audit in English plus a list of texts that still read as Spanish.
- **P9-90b · M · Items, skills, camp skills, statuses, enemies, quirks, upgrades, hub activities, modifiers.** Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: All 1,427 texts of items, skills, camp_skills, statuses, enemies, quirks, upgrades, hub_activities and modifiers are in English (including the few already filled by P9-90a). Of P9-90's boxes: "placeholders and plurals checked by a script" is met; "UI audit passes in English at 1.0 and 1.3" is met today and must be rerun after P9-90c; "no Spanish left on an English screen" waits for P9-90c and the top-up pass over data texts other agents are still adding.) · Depends: P9-90a
  - Built:
    - `locale/en.po`: the nine data files translated in numbered batches with `tools/check_translation.py`; 0 refused, 0 broken.
    - `docs/16-english-glossary.md` §10: 18 rows of recurring terms (overseer / foreman, Gate cultists, plural enemies as singular groups, camp-skill targets, status words inside sentences, plants, the numbers, brass band...).
- **P9-90c · M · Curios, traps, town events, regions, story, hints, Glosario.** Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-22: English texts for curios, traps, town events, all six regions, story, hints and the Glossary; with P9-90b merged in, `en.po` is 4140 of 4140, 0 fuzzy, 0 broken. Data texts other P9 tasks add later need a top-up pass. The human read is P9-90d.) · Depends: P9-90a
  - Built:
    - 1,295 entries in `locale/en.po`: curios 635, regions 181, glossary 130, town events 128, traps 106, story 71, hints 44.
    - `docs/16-english-glossary.md` §11: terms for the story and the world, sentence case / Title Case rule, quoted button names, short building names.
    - Terms aligned with P9-90b (raw sugar, "hit the numbers", Gate Prayer Leader / Gate Brother).
- **P9-90d · S · A fluent reader plays it in English** and corrects jokes and tone. Status: `todo` (human) · Depends: P9-90b, P9-90c, P9-90e
- **P9-90e · L · English for the P9 texts** (UI and rules of P9, hero lines, missions, townsfolk, personal quests, trade paths, combos, places, announced attacks, new enemies and items, epitaphs, Bestiary, Achievements). Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: every text of the game has its English: 7,117 of 7,117, 0 fuzzy, 0 broken. [x] nothing left to translate; [x] validator 0 errors, no broken placeholder; [x] UI audit in English at 1.0 and 1.3, 0 findings, new screens looked at. The human read is P9-90d.) · Depends: P9-90c
  - Built:
    - `locale/en.po`: about 2,980 entries: P9's UI and rules, missions, the townsfolk's stories, the 16 personal quests, hero lines, trade paths, combos, places, announced attacks, new enemies and items, epitaphs, Bestiary, Achievements, gamepad and Controls, Another round and its clauses, the Bottomless Well.
    - `docs/16-english-glossary.md` §12: terms, clauses, quest and keepsake names, paths, combos, places, prey, how each neighbor talks, the rules for `{he|she}` and hero lines.
    - Personal quest texts understand `{he|she}` as epitaphs do: `ClassQuestsScript.fill(value, name, sex)`.
    - An item without its picture yet shows 7 letters of its name in a shop instead of 8 ("Watchman" did not fit the stall).
  - Done when: [x] nothing left to translate; [x] validator 0 errors, no broken placeholder; [x] UI audit in English at 1.0 and 1.3 with the new screens looked at
- Done when: [x] no Spanish left on an English screen except chosen names; [x] placeholders and plurals checked by a script; [x] UI audit passes in English at 1.0 and 1.3

### P9-91 · S · Steam Deck check
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: needs a real Deck. Met: [x] UI audit at 1280×800 (Spanish and English, text size 1.0 and 1.3, no findings). [x] text meets the Deck's minimum size at the size the game starts with there (one caption, "Armad.", is 8.9 px and "Weapon" in English 8.1 px; both have a card). Not met: [ ] a run on a real Deck (checklist in docs/playtests/2026-12-22-p9-91-steam-deck.md).) · Depends: P9-81 · Spec: `06` §4
- Built:
  - `Settings`: on a Steam Deck (`SteamDeck=1`) the game starts at text size 1.3 until the player picks one.
  - `tools/ui_audit.gd`: `--size`, `--pad`, `--scale`, `--min-cap` and the real height of the letters; Encargos, Controles, Letras and the expedition's menu are audited too.
  - Sleep: a stick or button held when the machine stops is let go on waking or when the pad disconnects.
  - The map's letters and legend follow "Tamaño del texto"; the provisions of the Encargos have their card on the numbers.
- 1280×800, readable text at arm's length, gamepad only, suspend and resume, and the Linux build. Whatever can be checked without the device goes first; the rest needs a real Deck.
- Done when: [x] UI audit at 1280×800; [x] text on screen meets the Deck's minimum size; [ ] owner's or a tester's run on a real Deck

### P9-98 · M · Balance pass over all of P9
- Status: `review` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: the three tiers are in band in whole bot campaigns; a person has to play them. - [x] Aprendiz, Veterano and Campeón in band in every region with what a party of that level really has. Met by the bot, over the last four tries together (320 campaigns): every region is in its band or over it by less than the noise. Limits: Bosque and Cañaverales Campeón have only 10 and 13 campaign expeditions (parties that arrive clear 55–78 there); the greenest parties in the Sótanos clear 50% (Veterano) and 41% (Campeón) on arrival; encargos on Campeón clear 92–98%, above the band. - [x] Campaign soak over 10 seeds with missions, seasons and bonds: 10 of 10 without a crash, 8 reached the ending, median week 47 (29–68), 0.08 deaths per expedition. - [x] Report: docs/playtests/2026-12-23-p9-98.md) · Depends: P9-10e, P9-12, P9-20, P9-22, P9-30, P9-31b · Spec: `01` §6, `04`, `09` §5–6
- Built:
  - Stronger enemies on Veterano (×1.73 PV / ×1.5 damage / ×1.72 stress; was 1.2 / 1.12 / 1.3) and Campeón (×2.15 / ×1.78 / ×2.03; was 1.65 / 1.44 / 1.65). Aprendiz's row is unchanged. Every region has its own small factors (`difficulty_mods`, table in doc 05 §4).
  - La Campanera on Campeón: *Repique* every 4th round, at most two ánimas, one at a time. *Mes de los difuntos*: espantos +5% PV (was 8).
  - Bot: looks for the right status ids; `--checkpoints` / `--from` / `--stage` measure a tier with the parties that really reach it; `mission_report.py --bands` prints the bands table.
- Each P9 task was measured alone. Together they change the campaign: two paths per class (a party where all four have one clears Campeón about 96% of the time, P9-31b), class combos, trinket sets, bonds, special arenas, seasons, mission types and residents. Bring every tier back to its band, by raising the enemy side (`progression.json`) rather than by weakening the paths.
- Done when: [x] Aprendiz, Veterano and Campeón in band in every region with what a party of that level really has; [x] campaign soak over 10 seeds with missions, seasons and bonds (weeks to the ending, deaths, colones); [x] report in `docs/playtests/`

### P9-98b · S · Encargos on Campeón as hard as they should be
- Status: `done` (Claude Code, `betomm/kind-shannon-q7eqk0`, 2026-12-23: measured with the bot; a person has not played it. - [x] Campeón encargos safer than bosses but not free: corta 91 ± 2, media 86 ± 2, larga 74 ± 2 (325 each; the first two are 1 point over the target, inside the error) - [x] a long one worth 101% of a boss hunt (was 134%) - [x] Campeón still in 55–70 over whole campaigns: 61 ± 3 (80 campaigns) - [x] Aprendiz and Veterano unchanged (no row in the data; the test checks it)) · Depends: P9-98 · Spec: `01` §5–6, `04` §2.1, docs/playtests/2026-12-23-p9-98.md
  - Built:
    - `data/missions.json` `difficulty_mods`: per difficulty, factors for the enemies of an encargo. Only Campeón: ×1.2 PV, damage and stress. `Missions.harden()` applies them to the week's five types, never to the boss hunt, class stories or the Pozo. The hub's difficulty tooltip shows the numbers of the picked mission.
- After P9-98 the encargos on Campeón clear 92–98% (boss hunts 63%) and a long one is worth 134% of a boss hunt. Make them harder on that tier (data, per difficulty), not poorer.
- Done when: [x] Campeón encargos safer than bosses but not free: corta ~85–90, media ~78–85, larga ~65–75; [x] a long one worth 100–120% of a boss hunt; [x] Campeón still in 55–70 over whole campaigns; [x] Aprendiz and Veterano unchanged

### P9-99 · S · P9 sign-off (owner)
- Status: `todo` · Depends: all P9
- Done when: [ ] the owner plays the new missions, a resumed run and a won campaign's new modes

## P10 — Cuentas pendientes: a game of its own (owner 2026-12-26)

Owner 2026-12-26, on what would make the game stand out from Darkest Dungeon: "Design doc first", then "add all your other ideas to a future plan too so we can have them in the todo list". The design is in [17-cuentas-pendientes.md](17-cuentas-pendientes.md).

**This phase is for later and in order.** Nobody starts a P10 task because it is the next `todo`: P10-02 is the owner's yes to the prototype, and P10-08 (the playtest) decides whether P10-09 to P10-13 get built at all. The look and name tasks (P10-14 to P10-18) don't all need the prototype, but each waits for the owner to ask for it. Audio and hiring an artist come last of all (P10-19, P10-20). Until P10-08 says otherwise: no new regions, classes or statuses, and no features copied from Darkest Dungeon.

P10 tasks follow the same rules as P9 (texts, validator, tests, saves). The prototype (P10-03 to P10-07) is built on its own branch and stays out of the releases.

### The prototype

### P10-01 · S · Design doc
- Status: `done` (Claude Code, `betomm/blissful-dijkstra-f06pdx`, 2026-12-26: the owner said "start it") · Spec: `17`
- Done when: [x] the Sótanos prototype described in enough detail to build; [x] the price of settling measured against killing; [x] the other ideas outlined; [x] read by the owner

### P10-02 · S · The owner decides on the prototype
- Status: `done` (owner, 2026-12-26: "ok start it yes, this will be 0.9.0 if approved") · Depends: P10-01 · Spec: `17` §9
- Done when: [x] yes or no to the prototype; [x] the seven questions of doc 17 §9 answered, or their defaults accepted (question 7, the name, waits for the playtest)

### P10-03 · L · Rules: listen and settle
- Status: `done` (Claude Code, `betomm/cuentas-pendientes`, 2026-12-26) · Depends: P10-02 · Spec: `17` §3.1–3.3, 3.5, 3.7
- `data/accounts.json`, `scripts/domain/accounts.gd`, `listen` and `settle` in the combat controller, the names and the Mandador's ledger on the map, the four ghosts and the servant.
- Done when: [x] each one can be settled and is refused with the reason for every missing thing; [x] a hit, bleeding or a fallen listener breaks it; [x] a settled elite or boss counts as beaten everywhere (the hunted prey has no account, doc 17 §3.8); [x] validator and `tests/test_accounts.gd`; [x] killing works exactly as before, apart from the interest

### P10-04 · M · Accounts: people, interest, saves
- Status: `done` (Claude Code, `betomm/cuentas-pendientes`, 2026-12-26) · Depends: P10-03 · Spec: `17` §3.4, 3.7
- `GameState.records.accounts` (starts save v26; make `save_v25.json` first), who appears in a squad, interest on whoever was killed, a closed kind leaving the region.
- Done when: [x] a settled person never returns; [x] a killed one returns with the interest shown on its card; [x] the region still fills its rooms with every kind closed; [x] resume and migration tests

### P10-05 · M · Settling on screen
- Status: `review` (Claude Code, `betomm/cuentas-pendientes`, 2026-12-26: the owner has to see it) · Depends: P10-03, P10-04 · Spec: `17` §3.4, 3.6
- Badge, the tenth button and its hotkey, the ghost's leaving moment, the log, the *Cuentas* page of the Archivo Familiar, a hint and a Glosario entry.
- Done when: [x] the button always says the price or what is missing; [x] UI audit at 1280×800 and text size 1.3, Spanish and English; [x] every step with keyboard and gamepad

### P10-06 · M · Bots that settle, and the numbers
- Status: `review` (Claude Code, `betomm/cuentas-pendientes`, 2026-12-26: the mixed bot is on the lower edge at Campeón, 54 ± 3 against 55–70) · Depends: P10-04 · Spec: `17` §2, 3.7
- `kill`, `settle` and `mixed` policies in `tools/sim_policy.gd`, for `sim_combat.gd` and `playtest_campaign.gd`. The rows of doc 17 §2 again with the real rules, interest and lost drops included.
- Done when: [x] no policy is best at everything in the Sótanos at any difficulty; [ ] the `mixed` policy inside the tier bands (Aprendiz 85, Veterano 74, Campeón 54 ± 3: one point under); [x] report in `docs/playtests/` ([2026-12-26-p10-06.md](playtests/2026-12-26-p10-06.md))

### P10-07 · S · Playtest kit
- Status: `review` (Claude Code, `betomm/cuentas-pendientes`, 2026-12-26: [the kit](playtests/p10-playtest-kit.md); it runs from the checkout with `tools\play_prototype.cmd`, there is no zip yet) · Depends: P10-05, P10-06 · Spec: `17` §7
- Telemetry for ghosts met, heard, settled and killed; a build for the testers; the three questions on one page.
- Done when: [x] the report tool shows the counts per player; [ ] the owner has tried the build

### P10-08 · M · Playtest with 5–10 people (human)
- Status: `todo` (owner) · Depends: P10-07 · Spec: `17` §7
- Done when: [ ] everyone's answers written down in `docs/playtests/`; [ ] the owner decides: go on to P10-09, change and test again, or stop

### If the playtest says yes

### P10-09 · L · Settling in the other regions
- Status: `todo` · Depends: P10-08 · Spec: `17` §1, `05`
- What each of the other espantos and penados wants (29 in all with the Sótanos' ones), La Llorona and the other ghost bosses among them. Bestias, culto and infernales are still fought. Folklore figures keep their dignity (doc 08).
- Done when: [ ] a table in doc 17 with every ghost's wish and price, approved by the owner before building; [ ] built, tested and measured region by region

### P10-10 · L · The notary at the death roll
- Status: `todo` · Depends: P10-08 · Spec: `17` §4
- A hero about to die: let it roll, or sign a clause that saves them and stays with the hacienda. The notaries appear from week 1.
- Done when: [ ] full design in doc 17, open questions answered by the owner; [ ] works in fights, traps and curios; [ ] tier bands measured again

### P10-11 · M · The final boss is the contract you signed
- Status: `todo` · Depends: P10-10 · Spec: `17` §4, `data/story.json` `finale`
- *El Pacto del Abuelo* takes its phases and skills from the clauses signed in the campaign; the three endings read them too.
- Done when: [ ] a campaign with no clause, with some and with the most possible each gives a fight that can be won

### P10-12 · L · Your dead come back as creditors
- Status: `todo` · Depends: P10-08 · Spec: `17` §5
- A fallen hero can be met as an ánima where they died, with name, class skills and a wish that fits their death. Settling one closes their grave in the Cementerio.
- Done when: [ ] full design in doc 17, open questions answered; [ ] fallen rows save the skills; [ ] no hero is alive and a ghost at once (*Día de los Difuntos*)

### P10-13 · L · La quincena: payday
- Status: `todo` · Depends: P10-10 · Spec: `17`, `04`
- Every two weeks the notaries come to collect for the open accounts and signed clauses. It gives the campaign a clock, and the accounts a weight in town.
- Done when: [ ] design in doc 17 (what they collect, what happens when you can't pay, how it never ends a campaign without a way out); [ ] owner's yes; [ ] bot campaigns measured with it

### Look and name

### P10-14 · M · A name of its own
- Status: `todo` (owner) · Depends: the owner asks for it; before the store page (P8-04) is published · Spec: `17` §6
- *Darkest Tico* says "clone", and DARKEST DUNGEON is a registered trademark. Working title: **Cuentas Pendientes** (*Unsettled Accounts*).
- Done when: [ ] the owner picks a name; [ ] a lawyer checks it; [ ] a follow-up task lists every place to rename (game, store texts, repo, builds, save folder: `user://` must keep finding old saves)

### P10-15 · M · Enemies as estampitas
- Status: `todo` · Depends: P10-05 for "kept when settled"; the owner's yes to a mock-up · Spec: `17` §6, `08`
- Enemy portraits framed as prayer cards. Killed: the card burns. Settled: it is kept in *Cuentas*.
- Done when: [ ] mock-up approved; [ ] every enemy, large ones and phases included, reads well at 1280×800

### P10-16 · M · Oxcart ornament for frames and menus
- Status: `todo` · Depends: the owner's yes to a mock-up · Spec: `17` §6
- Ornament inspired by the painted carts of Sarchí in the shared theme (`ui_theme.gd`, `tooltip_card.gd`) instead of dark metal.
- Done when: [ ] mock-up approved; [ ] `test_contrast` and the UI audit pass

### P10-17 · M · The town tells it as gossip
- Status: `todo` · Depends: the owner's yes · Spec: `17` §6, `08`
- The narrator's lines rewritten as the town talking ("no es por contar, pero…") instead of one grave voice.
- Done when: [ ] twenty sample lines approved; [ ] all narrator lines rewritten in Spanish and English

### P10-18 · S · Store page around the pitch
- Status: `todo` · Depends: P10-08, P10-14 · Spec: `17` §1, `06`
- The page and trailer open with the creditors who are right, not with the genre.
- Done when: [ ] texts, picture order and trailer script approved by the owner

### Last of all: audio and the artist (owner 2026-12-26)

Owner 2026-12-26: "leave anything audio related for the very end, also the hiring of the artist". That includes the music (P4-04b) and the recorded voices (P4-04c): neither starts before the rest of P10 is done or cut.

### P10-19 · S · Marimba: what the music should be
- Status: `todo` · Depends: P10-01 to P10-18 · Spec: `17` §6
- The direction for P4-04b, which stays the task for the music itself: slow, slightly out-of-tune marimba. One short brief per place (town, exploring, fight, boss, a ghost leaving).
- Done when: [ ] the brief is written and approved; [ ] the owner decides who makes it

### P10-20 · M · A paid artist for the key art and the frames
- Status: `todo` (owner) · Depends: P10-01 to P10-18 · Spec: `17` §6
- Steam asks games to say when players see AI-made art. A person's cover and frames change the first impression.
- Done when: [ ] budget and artist chosen by the owner; [ ] art delivered with its rights in writing; [ ] the store's AI notice matches what is in the game
