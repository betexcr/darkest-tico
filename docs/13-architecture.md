# 13 — Technical Architecture

How the game is put together in code: the layers, the save system, how an encounter runs from the hub to a fight and back, the status effect engine and the data files. Read [../AGENTS.md](../AGENTS.md) first for the working rules. The design itself is in docs 01–09.

Written 2026-11-12 (P1-08), against save version 9.

## 1. Layers

| Layer | Where | Rules |
|---|---|---|
| Data | `data/*.json`, `data/regions/*.json` | All content and balance numbers. Checked by `tools/validate_data.py`. |
| Domain rules | `scripts/domain/*.gd` | Pure static functions on plain dictionaries. No nodes, no autoloads, no numeric literals (balance comes from `Balance.num("section.key")`). |
| State | `scripts/autoload/game_state.gd` (`GameState`) and the scripts it extends in `scripts/state/` (§1.1) | Owns the campaign (roster, colones, week, inventory) and the current expedition. Calls domain rules, holds the results. |
| Save | `scripts/autoload/save_service.gd` (`SaveService`) | The three save slots, `user://save_1.json` to `save_3.json` (§2). |
| Records | `scripts/autoload/records.gd` (`Records`) | `user://records.json`: what outlives a campaign, shared by the slots (§2.1). |
| Safe files | `scripts/data/safe_file.gd` | The crash-safe JSON files both of them use (§2). |
| Achievements | `scripts/autoload/achievements.gd` (`Achievements`) | Logros (P9-82): gathers the facts of the campaign, a fight or an expedition, asks `scripts/domain/achievements.gd` which ones they unlock, keeps them in `Records` and shows the notice. Off in `-s` runs. |
| Telemetry | `scripts/autoload/telemetry.gd` (`Telemetry`) | Appends JSON lines to `user://telemetry.jsonl` (P5-01): `session`, `mission_end` (the screen's `_end_expedition` → `GameState.log_mission_end`), `stress_spike` (StressSystem's `spike_hook`), `week` (`end_of_expedition_week`; money in/out via the `colones` setter). Off in `-s` runs; rotates to `.1` past 2 MB. |
| Screens | `scripts/bootstrap/`, `scripts/hacienda/`, `scripts/expedition/`, `scripts/combat/`, `scripts/ui/` | UI and flow. `CombatController` runs a fight; the screens own the nodes. |
| Tests and tools | `tests/*.gd`, `tools/*.gd`, `tools/*.py` | Headless Godot `-s` scripts and Python checks. |

Autoloads, in order: `Settings`, `TooltipStyler` (draws every `tooltip_text` as the shared card), `GameState`, `SaveService`, `Records`, `Telemetry`, `BugReport`, `Sfx`.

Units are plain dictionaries everywhere. A hero is one dictionary that lives in `GameState.roster`. The same dictionary sits in `GameState.party` and is what combat changes, so PV, stress and statuses carry over between fights without copying. An enemy is a deep copy of its `data/enemies.json` entry, scaled for the fight.

### 1.1 GameState's layers (P9-02)

`GameState` is one node and one API: every caller writes `GameState.buy_item(...)`, whatever file that is in. The code is split into a chain of scripts, each extending the one below:

| Layer (bottom first) | Holds |
|---|---|
| `scripts/state/state_core.gd` | Variables more than one layer uses (colones, roster, party, inventory, catalogs, town event, story flags) and the helpers everybody calls: `add_item`, `recompute_stats`, `_instantiate_hero`, `upgrade_effect`, `active_event`, `ledger_add`, `record_region_clear` |
| `scripts/state/hacienda_state.gd` | The town between expeditions: shops and weekly stock, skill / gear / camp ranks, recruits, the party list, EBAIS and Clínica, Iglesia/Cantina bookings, building upgrades, `end_of_expedition_week`, drawing and applying town events |
| `scripts/state/expedition_state.gd` | One expedition: the mission variables, `start_mission` … `complete_mission`, moving, Luz, hunger, curios and event outcomes, hazards, the roaming mini-boss, `build_combat_context_for_node`, rewards |
| `scripts/state/mission_state.gd` | What the party is sent to do (P9-10, §3.9): the week's offers and the pick, the running `mission`, its rooms and choices, its pay. A mission type hooks in by overriding a function of the layer below |
| `scripts/state/quest_state.gd` | The heroes' personal quests (P9-30, §3.10): who has one, the pick, what a story changes in the running mission, its reward |
| `scripts/state/descent_state.gd` | El Pozo sin Fondo (P9-12b, §3.11): when it is open, its floors, bank and mark. Overrides the same functions as the layer below, for the mission type `pozo` only |
| `scripts/state/campaign_save.gd` | `SAVE_VERSION`, `to_save_dict`, `apply_save_data` and its migrations, `_sanitize_runtime_hero` |
| `scripts/state/run_state.gd` | The expedition in progress inside the save (P9-13, §2.2): which variables, where the screen is, checking and restoring it |
| `scripts/autoload/game_state.gd` | The autoload: boot and catalogs, hero creation and art, item cards, equipping, story and diary, hints, the dev menu |

- **Calls only go down.** A layer can use anything below it and nothing above; Godot refuses to compile the other way round. If a lower layer needs a helper from above, move the helper down.
- **Where new code goes:**

| New code | Rules | State and hooks |
|---|---|---|
| Missions: objectives, lengths, room events, anything during a run | A pure file in `scripts/domain/` (`missions.gd`), data in `data/` | `scripts/state/expedition_state.gd` |
| Saves: a new key, a migration | — | `to_save_dict` / `apply_save_data` in `scripts/state/campaign_save.gd`; files, backups and slots in `SaveService` |
| A variable of the running expedition | — | `expedition_state.gd` / `mission_state.gd`, and its name in `RUN_VARS` of `scripts/state/run_state.gd` (§2.2) |
| Town: buildings, shops, recruits, weekly happenings | `scripts/domain/` | `scripts/state/hacienda_state.gd` |
| A variable or helper that two layers need | — | `scripts/state/state_core.gd` |
| Hero or item presentation, story, hints, dev tools | `scripts/domain/` | `scripts/autoload/game_state.gd` |

- **A feature with its own state and few ties to the rest** (more than about 200 lines) gets its own file: another layer in the chain, or a plain `scripts/domain/` file that receives the dictionaries it needs. Keep each layer under about 1,300 lines.
- Telemetry, `tr()` and the validator's scans read every file in `scripts/`, so moving a function between layers needs no other change. Two exceptions: `ELEMENT_NAMES` must stay in `game_state.gd` (validator) and data-path constants are listed per file in `scripts/bootstrap/smoke_check.gd` `FILE_CONSTS`.

## 2. Save system

**Files** (P9-80): three slots, `user://save_1.json`, `save_2.json` and `save_3.json`, each with its own `.bak`. On the owner's Windows machine that folder is `%APPDATA%\Godot\app_userdata\Darkest Tico\`. `SaveService.active_slot` is the slot the campaign in memory belongs to (0 = none, and then nothing is saved).

**When it is read and written:**
- `SaveService._ready` → `start()` moves an old `save.json` to its slot (below) and loads the slot played last, without writing. If there is none, a fresh campaign waits in memory and no file is made.
- The title screen's buttons: `open_slot(n)` (`GameState.clear_campaign()`, then `apply_save_data`, so nothing leaks from another campaign; `main.gd` saves it back at once), `start_slot(n)` (a new campaign; refuses a slot with anything in it) and `delete_slot(n)`. Only `delete_slot` (and the hub's DEV reset, on its own slot) removes a campaign.
- `slot_info(n)` reads what a slot's card shows, for a save of any version: `state` (`empty`, `ok`, `newer`, `broken`), week, colones, regions cleared, final arc, won, `saved_at`. `last_slot()` is the one with the highest `opened` counter; the date only breaks ties, so a wrong computer clock doesn't matter.
- `main.gd` `_back_to_hub` saves after every expedition, once the week has ended and the town event is drawn.
- `hacienda_hub.gd` saves after hub actions.
- The expedition screen saves on entering a room and with every result (§2.2). `GameState.saves_held` makes `save_game()` do nothing during a fight.

**Safety (P1-19):**
- **Scripts:** while a `-s` script runs (tests, `tools/sim_combat.gd`, `tools/screens/*`), `SaveService.enabled` is false. These scripts start from a fresh catalog party and never read or write the real save. Several can run at once.
- **Writes** (`SafeFile.write`): the new save goes to `save_1.json.tmp` and is read back. The previous good save becomes `save_1.json.bak`, then the temp file is renamed into place. A crash at any step leaves the new save or the one before it: when the file is missing but its `.tmp` is complete, the `.tmp` is the save.
- **Bad loads:** an unreadable save is copied to `save_1.broken-<unix time>.json` and the `.bak` is loaded instead. A broken file never becomes the backup.
- **Newer builds:** a save whose `version` is higher than `SAVE_VERSION` is never loaded or written over (doc 14 §5.1). Deleting its slot moves it to `save_1.newer-v<N>.json`.
- **The old `save.json`** (`move_legacy`, `SafeFile.move_set`): it goes to the first free slot, which is slot 1 for everyone who comes from an older build. The `.bak` is copied first (through a checked `.part` file), then the save is renamed, then the old `.bak` is removed. The rename is the moment it moves: a crash before it leaves everything in the old place, one after it leaves everything in the slot, and the next start finishes the job. The file is moved as it is, unread, so a newer or damaged save arrives untouched. If the file is locked, slot 1 plays from `save.json` for that session and the next start tries again. If the three slots are taken (someone ran an older build again), it waits and the title screen says so.
- **Limit:** Godot has no fsync, so a power cut can still leave a file the system had not written out. That is what the `.bak` is for.
- **Tests:** `tests/test_save_slots.gd` cuts the disk off after every single change (`SafeFile.crash_after`), and a second time on the next start.

**Schema** (`GameState.to_save_dict()`, in `scripts/state/campaign_save.gd`):

| Key | Contents |
|---|---|
| `version` | `GameState.SAVE_VERSION` (26) |
| `colones`, `week` | Campaign money and week |
| `roster` | Every hired hero dictionary (stats, PV, stress, equipment, skill ranks, `spec` = the path chosen (P9-31), Quebranto/Virtud, Resolve XP, `uid`; `busy` = Iglesia/Cantina booking, `town_buffs` = side-effect buffs waiting for the next expedition, `quirks` = quirks and diseases) |
| `party_uids` | The expedition party in formation order (position 1 first) |
| `recruit_pool`, `next_uid` | Candidates at the terminal; next hero uid |
| `selected_mission_region_path`, `selected_difficulty_id` | The last expedition choice in the hub |
| `radiant_mode` | Modo Pura Vida |
| `mission_offers`, `selected_mission_id` | The week's missions and the one picked ("" = the boss hunt of the selected region); a save without them gets new offers |
| `active_event_id`, `event_seen`, `event_deck`, `events_done_once`, `event_flags` | Town events (doc 02 §12) |
| `graveyard`, `stolen_items` | The fallen (for resurrection) and items a town event took |
| `bonds` | `{"<uid>:<uid>": "compadres" \| "pleito"}`, lower uid first (P9-11c, doc 01 §3.5). Empty when missing; pairs with an unknown hero or kind are dropped on load |
| `inventory` | `[{id, qty}]`, the shared alforja |
| `records` | What the hacienda remembers (P9, `scripts/domain/records.gd`): `log` and `totals` of the Bitácora, `since_week`, `fallen` and `flowers` of the Cementerio, `bestiary` (what is known of each enemy), `accounts` (v26, P10, doc 17: `names` found and, per region, kind and person, `heard`, `kills`, `settled` difficulties). Missing parts load empty |
| `clauses` | The clauses signed for this campaign (P9-12a, doc 04 §10): ids of `data/clauses.json`. Unknown ids are dropped on load; a save without the key has none. The Condena is always recounted from them |
| `residents` | The town's residents (P9-41, `scripts/domain/residents.gd`): `heard`, `chose`, `last`, this week's `offers` and `sales`. Missing: every story starts from the beginning, two conversations a week |
| `week_colones` | `{in, out}`: colones gained and spent since the last week ended (telemetry) |
| `run` | The expedition in progress (§2.2); missing in the hacienda and in saves from 0.8.0-beta or older |
| `run_over` | The victory screen's summary while it is open, packed like `run`; missing otherwise |

Two more keys in the file belong to `SaveService`, not to `GameState`: `saved_at` (unix time) and `opened` (above).

**Versioning:** `apply_save_data()` reads any older version and fills in what is missing. History:

| Version | Change |
|---|---|
| ≤ v3 | `colones`, `week`, `party` |
| v4 | `inventory`; older saves keep the starter pack |
| v5 | `roster` + `party_uids` + `recruit_pool`; older `party` lists become the roster |
| v6 | Expedition difficulty |
| v7 | Modo Pura Vida and town events |
| v8 | Casa Comunal skill ranks; older saves start every skill at rank 1 |
| v9 | A hero's `skill_ids` always follow the class; a rank in a replaced skill moves to the new skill in the same slot |
| v10 | Longer XP curve (P5-02d): on load a hero's `resolve_xp` is raised to the threshold of their `resolve_level`, so nobody loses a level. Also (P3-03) hero `busy` {building, activity, cost, weeks_left, resolved} and `town_buffs`; a busy hero is never loaded into the party. Both came from parallel branches merged on 2026-11-17 |
| v11 | `week_colones` {in, out}: the week's money so far, for telemetry (P5-01) |
| v12 | Hero `quirks` [{id, locked}] (unknown ids dropped) and `clinic` {week, remove_negative, positive} (P3-06) |

`_sanitize_runtime_hero()` fills hero fields added after a save was written, so new hero keys don't need a version bump on their own. Change the version when a key is renamed or its meaning changes:
1. Bump `SAVE_VERSION`.
2. Add a migration step in `apply_save_data()` (`scripts/state/campaign_save.gd`).
3. Add a case to `tests/test_hub.gd` or `tests/test_progression.gd` (both load old-shape saves).

JSON numbers load as floats: compare uids and counts with `int()`.

### 2.1 Records (P9-80)

`Records` (`scripts/autoload/records.gd`) keeps `user://records.json`, `{version, records: {key: value}}`: what outlives a campaign and is shared by the three slots. Who writes to it:

| Key | Holds |
|---|---|
| `achievements` | The Logros (P9-82) |
| `wins` | Campaigns won, one row per ending seen, with its week and Condena (P9-12a) |
| `round_open` | true once any campaign has been won: the title screen offers *Otra vuelta*. Opening a save from before it existed whose campaign is won sets it too |
| `pozo` | The deepest floor finished in El Pozo sin Fondo (P9-12b): `{floor, week, condena, heroes: [{name, hero_id, sex, level}]}`. Only a deeper floor replaces it |

 `Records.get_record(key, fallback)` returns a copy, `Records.set_record(key, value)` writes at once with the same safe writes as the saves. Off in `-s` runs: a test sets `path` and `enabled`, then calls `load_records()`.

### 2.2 The expedition in progress (P9-13)

Closing the game, a crash or "Volver al título" never ends an expedition: *Continuar* opens the expedition screen at the same place. Three pieces:

| Piece | Does |
|---|---|
| `scripts/state/run_state.gd` | A `GameState` layer. Writes the save's `run` and restores it (`RUN_VARS`, `run_point`, `run_resumed`, `run_lost`) |
| `scripts/expedition/run_keeper.gd` | The screen's side: `mark(at, info)` = the party is here now, save; `touch()` = something changed here, save; `show_result` / `show_battle` = save, then show the card; `resume()` = back to the saved place |
| `scripts/domain/dice.gd` (`Dice`) | The expedition's own dice, seeded at `start_mission`; their state is in the save |

**The points** (`GameState.run_point.at`): `enter` and `entered` (a room, before and after its hazards), `idle` (the map), `result` (an event's card, with the step after it), `fight`, `battle` (a won fight's card), `camp` (with its phase), `landing` (the stairs of a floor of El Pozo sin Fondo), `done`, `failed`, `end`. The header of `run_keeper.gd` lists what each holds.

**Nothing can be rolled again.** What a choice brings is applied and saved before its card shows, and the dice are saved too, so closing the game before choosing and choosing the same brings the same.

**Fights** are saved at their start and at their end, not in between. A fight cut short starts over from round 1 with the same PV, enemies, surprise and dice: the same decisions bring the same fight, other decisions may not. What only exists inside a fight (statuses, the special place, an announced attack, a combo's opening) is not saved: it is rolled again, the same, from round 1. So a new rule of that kind needs nothing here except rolling with `Dice`. A defeat is saved with the last blow (`CombatController.combat_decided`), a retreat when it works, a victory with its loot before the card.

**What is in `run`:** `region`, `mission`, `at` and `build` in plain text (the title screen reads them), and `state`: everything else through `var_to_bytes`, zstd and base64, with a SHA-256 `check`. It is not JSON because JSON turns whole numbers into decimals and rounds the decimals, and then a fight rolls differently. `godot --headless --path . -s tools/show_run.gd -- <save_1.json> [variable …]` prints it.

**A run that can't be resumed** (damaged; or naming a region, room, item, enemy, curio, trap, class, skill or hero this build doesn't have) is dropped with a warning: the party is in the hacienda with what the campaign's own keys say, the fallen in the graveyard, and the hub says so once. A run written by another build has its heroes brought up to date like the roster's.

**Cost:** one save in the middle of a long mission (21 rooms, a fight ready) takes 2–7 ms, about 1 ms of it packing and the rest writing and reading back the file, which is 20–30 kB (headless, cloud container, 2026-12-22). `tests/test_resume.gd` prints the figure and fails when even the quickest of 30 is above 60 ms.

**Adding a variable to the expedition:**
1. Declare it in `expedition_state.gd` or `mission_state.gd`, with plain data only (no nodes, no objects), and reset it in `start_mission` or `end_mission_abandon`.
2. Put its name in `RUN_VARS`. If it can be rebuilt, or belongs to the campaign, put it in `NOT_IN_RUN` with the reason. The test fails if it is in neither. Runs saved before it existed get the variable's reset value, so that value must be a safe one.
3. A key inside `mission`, `mission_params`, `run_point` or a hero is saved by itself. Read it with `.get(key, default)`.
4. Roll with `Dice.randi()`, `Dice.randf()`, `Dice.shuffle(list)`…, never the bare functions: the validator's `check_dice` covers `scripts/domain/`, the combat controller and the expedition's files. Outside an expedition `Dice` is the global generator, so `seed()` in tests and sims works as always; inside one, seed with `Dice.start(n)`.
5. A new card, choice or step on the screen: apply its effects first, then `_run.mark(…)` or `_run.show_result(…)`. A new kind of place needs its name in `RUN_POINTS` and a branch in `resume()`.

Texts already written into a saved run (room names, an open card) stay in the language they were written in if the player changes it.

## 3. Encounter flow (hub → map → combat → map)

```
HaciendaHub ──start_mission_requested──▶ main.gd ──GameState.start_mission()──▶ ExpeditionScreen
     ▲                                                                              │
     │                       room loop: move ▶ hunger? ▶ room event ▶ combat ◀─────┘
     │                                                                              │
     └── main._back_to_hub ◀── (VictoryScreen if objective) ◀── expedition_finished(reason)
```

### 3.1 Start (`GameState.start_mission`)
1. Refuses if nobody is alive or a hero refuses the difficulty (`party_refusals`).
2. Loads the region JSON (`ExpeditionLoader.load_region`). There are two kinds of region:
   - **Hand-made** (Bosque) lists `nodes` and `edges`.
   - **Generated** (Sótanos) has a `generator` block. `MapGenerator.generate(region, seed)` builds a grid dungeon from it (§3.2).
3. Curio and trap rooms take their names from `curios.json` / `traps.json`.
4. Sets up the mission state:
   - Luz = `initial_light`, capped by `light_max()`; hunger count 0.
   - Difficulty (`ResolveSystem.expedition`), with the town event's mission mods applied.
   - Firewood, the ledger and the party prep (`_prepare_party_for_mission`: clears camp buffs, adds the hero's Iglesia/Cantina `town_buffs`, snapshots each hero's mental state, applies the under-level penalty).

### 3.2 Map generator (`scripts/domain/map_generator.gd`)
- **Layout:**
  - Grows `rooms` cells on an integer grid from the entrance; corridors join orthogonal neighbours, with `max_exits` per room and `extra_links` loops.
  - The dead end farthest from the entrance is the boss room. If it is closer than `min_boss_distance`, the generator tries the next seed (up to 30 tries).
- **Room types:**
  - The entrance is `safe`.
  - `camps` camp rooms go about halfway to the boss; `elites` elite fights go in the far half.
  - Every other room is picked by `weights` (combat, trap, curio, empty). If there are fewer than `min_combat` fights, empty, curio and trap rooms become fights.
  - Curio and trap rooms get a `curio_id` / `trap_id` from the generator's `curios` / `traps` lists.
- **Fights:**
  - A fight gets a squad from `enemy_pool` and `squad_size`. Elites (`elites`, `elite_pool`) and the boss (`boss_enemy_id` + `boss_escort`) have their own rewards.
- **Missions (P9-10):** `no_boss` leaves the boss out (`objective_node` is ""), and `mission_spots` ([{kind, count, min_share, far, labels}]) places the mission's rooms before anything else: type `mission` + `mission_kind`. `Missions.generator()` writes both, with the length's `rooms`, `camps`, `elites`, `min_combat`, `extra_links`. A boss hunt uses the dice in the same order as before.
- **Output:** the same shape as a hand-made region: `nodes` (with `pos: [x, y]`), `edges`, `start_node`, `objective_node`, `undirected: true`, `seed`.

### 3.3 Room loop (`scripts/expedition/expedition_screen.gd`)
1. **Move:** `_on_room_clicked` / `_try_move` call `GameState.move_to_node`, which:
   - spends Luz (`light_decay`);
   - adds walking-in-the-dark stress (Luz tier);
   - counts one move toward hunger.
2. **Hunger:** `_enter_room` opens the travel meal first when `hunger_due()` (doc 01 §4.6), then `_resolve_room`.
3. **Room:** `_resolve_room` reads the node `type`:
   - `combat` / `boss`: `_start_combat`.
   - `trap`: `_open_trap` (disarm or pass with care, `TrapRules`).
   - Enemies for a fight come from `GameState.make_enemy(id, squad_size, hp_mult)` (difficulty scaling) after `expand_packs` (P2-04). Mid-fight newcomers (reinforcements, the Mayordomo's summons) go through `CombatController.spawn_enemy()`, which asks the screen's `enemy_spawner` callable for a stage unit and keeps `enemies` / `enemy_units` aligned.
   - A roaming mini-boss (P2-05, `GameState.mission_roaming`) is placed at `start_mission`, moves in `move_to_node` (`roaming_tick`), and is fought before the room's own content when the party walks into its room (`build_roaming_context`, `finish_roaming`).
   - `curio`: `_open_curio` lists `GameState.curio_options()`: the key item (when carried), then the curio's `choices` (a choice event) or "Examinar" (its blind table). `pick_curio_option()` spends the item or colones and rolls the outcome. Choice events have no "Dejarlo" (`curio_can_leave`).
   - `camp`: `_open_camp` (meal, respite skills, watch, sleep; may end in a night ambush).
   - `safe` and the rest: narrated and cleared.
4. **Outcomes:** traps and curios resolve through `GameState.apply_event_outcome()`, the one outcome vocabulary the validator checks. An outcome can be an ambush, which starts a fight from `build_ambush_context`.
5. **After any event,** `_check_wipe()` ends the expedition if trap or curio damage killed the last hero.

### 3.4 Building a fight (`GameState.build_combat_context_for_node`)
Writes `GameState.combat_context` (`enemies`, `enemy`, `is_elite`, `is_boss`, `is_ambush`, `surprise`).

For each enemy in the room's `enemy_ids`:
1. Deep copy the data entry.
2. Scale PV:
   - leader multiplier (elite or boss);
   - squad scale for the escorts (`balance.json` `enemies.squad_hp_scale`);
   - difficulty `enemy_hp`.
3. Add the difficulty's accuracy, damage and `enemy_resist`.
4. Letter duplicate names: "Cadejo A", "Cadejo B".
5. Order the squad by preferred position (`Formation.sort_squad`).
6. Roll Luz surprise (`LightSystem.roll_surprise`), except for the boss.

Night and curio ambushes use `build_ambush_context(node_id, count)` instead.

### 3.5 Combat (`scripts/combat/combat_controller.gd`)
`ExpeditionScreen._start_combat_from_context` spawns the units and calls:

```
CombatController.start(party, enemies, hero_units, enemy_units, elite, boss, ambush, surprised_enemies, note)
```

- **Rounds:**
  - `_start_round` applies the round-start Virtud effects, then `_roll_initiative_queue` (speed + roll, ties by speed, then Resolve, then a random roll).
  - In round 1, an ambush puts every enemy first; surprised enemies put every hero first.
- **Turns (`_process_turn`):** the fallen move to the back (`_collapse_ranks`). On a hero's turn:
  1. Guard drops.
  2. `StatusEffects.tick` runs, and its damage, heal and stress are applied.
  3. A stun, or a cowardice affliction, skips the turn.
  4. Otherwise `hero_turn_started(hero)` is emitted and the controller waits.
- **Hero input:** the screen shows the skill bar and calls one of `use_skill`, `use_item`, `guard`, `move_hero` or `pass_turn`. Each resolves, then `_after_action` animates, applies queued pushes and pulls, and goes on to the next turn.
- **Enemy turns:** tick, pick a skill by weight (`_pick_enemy_skill`) among those in reach, or step toward the preferred positions (`_enemy_reposition`).
- **Damage to heroes:** Santiguado, protection and Guard first, then `HeroDamage.take()`: Al Borde, then Golpe de gracia. Traps and curios use the same rule.
- **Live Luz:** enemy damage and crit and the stress heroes take read `GameState.mission_light` at that moment, so a skill that drains the candle matters in the same fight.
- **End:**
  1. `_check_end` → `_finish(victory)` clears statuses and Guard and ticks camp buffs.
  2. It emits `combat_over(victory)`.
  3. The screen pays the reward (`combat_reward × loot_mult`, which includes the Luz tier) unless it was an ambush.
  4. A boss or objective win calls `complete_mission()` and ends the expedition with `"objective"`.
  5. A loss ends it with `"defeat"`.
- **Signals to the screen:** `hero_turn_started`, `actor_changed`, `logged`, `enemy_changed`, `combat_over`, and `combat_fled` when the party retreats (P5-04): the screen then calls `GameState.retreat_to_previous_room()` and the room stays uncleared.
- **Instant mode:** `instant = true` (plus stub units) makes the controller resolve without timers. `tools/sim_combat.gd` uses it to play thousands of fights headless.

### 3.6 Back to the hub
`expedition_finished(reason)` reaches `main.gd`:
1. On `"objective"`, the victory screen comes first (loot and Resolve XP from `last_expedition_summary`). It is saved (`run_over`): closing the game there opens it again, and the pay is given once.
2. `_back_to_hub` ends the week (`end_of_expedition_week`) and draws a town event.
3. It saves, then opens the hub.

### 3.9 Missions (P9-10)

What the party is sent to do. Four pieces:

| File | Holds |
|---|---|
| `data/missions.json` | Lengths, types, offers a week, and each region's names (`regions.<id>.labels.<kind>`: one per room) |
| `scripts/domain/missions.gd` | Pure rules: rolling and cleaning offers, goal, pay, XP, provisions, the generator block, distances |
| `scripts/state/mission_state.gd` | GameState's side: the offers, the running `mission`, its rooms, what each choice does, pay |
| `scripts/expedition/mission_flow.gd` | The expedition screen's side (`screen._mission`): the event panel, fights started by a choice, "Encargo cumplido"; the tracker is `mission_tracker.gd`, the hub's board `scripts/hacienda/mission_board.gd` |

**An offer** is `{id, type, length, region, pick, reward_item}`; `pick` chooses the region's row for types that have named things. `GameState.start_mission()` starts the picked offer or the selected region's boss hunt; `start_mission(path)` is always the boss hunt there; `start_offer(offer)` starts any offer, also one the week did not draw (class quests, the descent, tests).

**The running mission** is `GameState.mission`, plain JSON data: `{id, type, length, region, pick, reward_item, reliquias, need, have, done, failed, stay, pay_pct, tally: {option: times}, seen: [room ids]}` plus the type's own keys. The rooms it uses are ordinary map nodes (`type: "mission"`, `mission_kind`), done when they are in `cleared_node_ids`; the hunted beast is in `mission_roaming`.

**Harder encargos** (P9-98b): `difficulty_mods` {difficulty: {enemy_hp, enemy_dmg, enemy_stress: factor}} is multiplied into `mission_difficulty` by `Missions.harden()`, only for the types of this file's `types` other than `jefe`.

**A type** (`types[]`): `id`, `name`, `text`, `objective` (`%d` = the goal), `tracker`, `done_text`; `goal` {length: steps} or `goal_pct` {length: % of the rooms}; `reward_mult`; `provisions` {item: per step}; `spots` [{kind, count: {length: n} or "goal", min_share, far, shown (on the map from the start)}]; `rooms` {kind: {name, text, options}}.

**An option:** `id`, `label`, `text`, `tally` ("Altares: %d", for the victory screen); its cost: `item` + `qty`, `light`; what it does: `outcome` (the curios' vocabulary), `effect` (`survey: N` = map the rooms within N steps), `pay_pct`, `advance` (one step of the goal), `stay` (the room is not used up); `fight` {pool: enemy_pool / elite_pool, count, extra, surprise, text} is fought first, and the option happens once it is won; `risk` {pct, text, outcome, effect, pay_pct, fight} replaces the good ending that often.

**Type keys that bend the expedition** (each one an override or a hook in `mission_state.gd`): `light_tax` {length: Luz per open step on every move, `mission_params["light_tax"]`}; `carry_slots` (alforja spaces per step done: `inventory_slots()` shrinks by `mission_carry_slots()`, `mission["carried"]`); `chase` {per_carried, per_move, max {length: times}, count, text} (`mission_chase()` when the party walks into a cleared room: a fight like an ambush, no pay); `flavor` (which rows of `regions.<id>` name who it is about, chosen by the offer's `pick`: `mission_flavor()`; `%s` in the texts is that name); `prey` {clues, escort, hp_pct, move_every, flee_after, hurt_max_pct}: the hunted one takes the place of the roaming mini-boss (`_roaming_cfg`, `_place_roaming`, `build_roaming_context`, `finish_roaming` are overridden; state in `mission["prey"]` {enemy_id, escort, clues, need, hint, tracked, alert, lured, called, hurt} and `mission_roaming`). Effects `clue: N`, `lure`, `call` belong to it. `guest` (the neighbour, P9-10d; state in `mission["guest"]` {hp, hp_max, carrier: a hero's uid, 0 = walks, -1 = undecided}; effect `rescue: % of PV lost`): `combat_controller.gd` asks `guest_draws_attack()` on every single-target attack (no dice without a guest) and calls `hit_guest()`; the signal `guest_changed` redraws the tracker. A mission that can no longer be met sets `mission["failed"]`, and the screen says so once (`told`).

**Flow:** `mission_choose(id)` pays and resolves (or builds the fight: `combat_context["mission_option"]`, then `mission_fight_won()`); `mission_update()` recounts and returns true the one time the goal is met; `mission_goal_rooms()` lists rooms worth walking to (tests, bots). `is_boss_hunt()` guards everything only a boss gives.

**Campaign rules in static variables:** what the town event, the season and the clauses (P9-12a) change in the pure rules during an expedition (stress multiplier, virtue chance, Golpe de gracia) is set by `_arm_stress_rules()` in `expedition_state.gd`, also when a saved expedition is resumed, and undone by `end_mission_abandon()`. The clauses' other effects are read where they are used, next to the seasons'.

**Adding a type:** a row in `types`, its labels in every region, and, if it bends the expedition, an override in `mission_state.gd`. The validator (`check_missions`) and `tests/test_missions.gd` pick it up by themselves.

### 3.10 Personal quests (P9-30)

One story per class, lived once by each hero of it (doc 03 "Las historias de cada oficio"). A quest is a mission, so everything of §3.9 applies; only this is new:

| File | Holds |
|---|---|
| `data/class_quests.json` | One quest per class: `region`, `length`, `text` (the card), `again` (after a failed try), `mission` (a mission type), `endings` {a, b: {item, text, after}} |
| `scripts/domain/class_quests.gd` | Pure rules: who has a story, the wait, the offer, `{name}` in the texts, `hero.quest` cleaned |
| `scripts/state/quest_state.gd` | The GameState layer above `mission_state.gd`: overrides for the offer, the rooms, the ending, the reward and the week's report |
| `scripts/ui/quest_card.gd`, `quest_notice.gd` | The card, the chip, the hero sheet's section, the board's rows; the note over the town |

**The mission** has the keys of a type in `missions.json` with plain numbers (a quest has one length), its own `labels` and `flavors`, and:
- `bullets`: the tracker's line for each step; `goal` = the rooms that are not `optional` (plus the prey).
- `rooms.<kind>`: `opens_at` (steps needed first) with `sealed_text`; `optional` (not a step); `no_carry` (a step here loads nothing).
- Options: `ending` (a | b, only in the last room), `if_took` / `if_not` (another option of the quest), `pick` (which row of its `flavors` it is about from here on), `effect.hero` {stress, damage, heal}, `effect.unload`.
- Fights: `enemy_ids` (exactly these), `elite`, `name`. Also `chase.always`, `carry_note`, `tax_note`, `fail_text`, `guest.lost_text`, `guest.walk_label`, and a guest's own portrait (`flavors.vecino[].art` → `assets/portraits/vecino_<art>.png`).

**State:** `hero["quest"]` = {retry, tries, ending, owed, seen, told} (v25; missing = fresh), and in the running `mission` `hero` (uid) and `ending`. The type id is `historia_<class>`, the offer id `historia:<uid>`; `MissionsScript.type_of` knows both kinds, so the Bitácora, the victory screen and the tracker need nothing special. Nothing has to be undone when a try fails: starting it already set `retry`. A story in progress is saved like any expedition (§2.2): everything it needs is in `mission` and in the hero, it rolls with `Dice`, and its cards go through `mission_flow.gd`; `tests/test_quest_resume.gd` closes the game at every step and at every ending.

**The mementos** (`class_only` in `items.json`) are in `_items_by_id` but not in `_item_order`, which every shop, drop, gift and bot draws from. `equip` refuses other classes and a second one on the same hero.

**Adding or changing a quest:** edit the data; `check_class_quests` (validator) checks that it can be finished and `tests/test_class_quests.gd` plays it to both endings.

### 3.11 El Pozo sin Fondo (P9-12b)

The descent (doc 05 §6) is one mission whose map is replaced again and again. It is the row `pozo` of `missions.json` **`special`**: types that `Missions.type_of()` knows but the week never draws (`offer_types()` leaves them out, `clean_offer()` rejects them).

| File | Holds |
|---|---|
| `data/descent.json` | Every number: floor size, growth per floor, stages, pay, camps, guardians, supplies, kits, landing lines |
| `scripts/domain/descent.gd` | Pure rules, each a function of the floor `n` |
| `scripts/state/descent_state.gd` | `descent_open()`, `descent_offer()`, `finish_floor()`, `descend()`, `descent_best()`, and the overrides |
| `scripts/expedition/descent_flow.gd` | The landing panel and the two buttons left on the bar after *Quedarse* |

- **State** is plain JSON in `GameState.mission`: the usual keys plus `floor`, `landed` (this floor's stairs are reached and paid), `route` (region ids in this descent's order), `bank` {colones, xp, reliquias} and the room counts of the floors above. `descend()` swaps `mission_region_data`, `current_region_id`, the difficulty and the map (`_lay_out_map`), and leaves party, alforja, Luz, hunger, wounds and expedition buffs as they are.
- **A floor is a real region's data** with its `generator` block rewritten by `Descent.generator()`, so hazards, backgrounds, curios and traps need nothing special.
- **`is_boss_hunt()` is false**, also on a guardian floor: no clear, memory, key piece or Fragmentos.
- **`select_mission("pozo")`** is saved like any pick (`selected_mission_id`) and dropped after the week.
- **Quitting** (§2.2): the run point `landing` {guardian} is the panel at the stairs, after the floor is in the bank; the next floor's card is a `result` whose step after is `floor`. `descent_state.gd` has no variables of its own.
- `tools/sim_descent.gd` plays it with the campaign bot on `tools/sim_screen.gd`, the real expedition screen with nothing drawn (about 3 s a descent).

## 4. Status effect engine

**Rules:** `scripts/domain/status_effects.gd`. **Definitions:** `data/statuses.json`: name, letter, colour, `kind` (positive/negative), `stacks`, `resist` category, `irresistible`. The same file holds `state_mods` (Al Borde, Convaleciente), `mental_mods` (Quebranto/Virtud stat effects), `resist_categories` and caps.

**Storage on any unit dictionary:**
```
unit["statuses"][id] = {"stacks": [{"turns": int, "value": int, "mods": {stat: delta}}], "by_uid": int}
```
- Stacking statuses (sangrado, veneno, susto, salado, chiva, sobado, espabilado) keep one stack per application, each with its own timer.
- The others hold one stack that a new application refreshes.

**API:**
- `apply(unit, id, turns, value, opts)` returns a log line, or "" if nothing happened.
  - It checks death, immunity and the resist roll (`resist_chance`; Amarrado uses the Empujones category through `resist`).
  - `opts`: `mods`, `by_uid` (who guards), `crit` (DoTs last longer), `ignore_resist`.
- `tick(unit)` runs at the start of the unit's own turn. It returns `{damage, heal, stress, skip, logs}`; the controller applies these so Al Borde, death and stress rules run in one place.
  - Sobado heals before Sangrado and Veneno damage.
  - Susto adds stress.
  - Atarantado skips the turn, then grants Espabilado.
- `stat(unit, key)` is the sum of every stat delta (accuracy, dodge, speed, crit, prot, dmg_pct, stress_pct) from statuses, Al Borde/Convaleciente and Quebranto/Virtud. Combat reads stats only through it.
- `use_aegis` (Santiguado blocks), `targetable` / `pick_target` (Agazapado, Fichado), `guardian_of` (Al cuido / Cuidando), `remove_all_negative`, `clear`.

**Where effects come from:**
- Skills and items: `applies` / `self_applies` (`{status, chance, turns, value, mods}`), `cure`.
- Enemy skills: `applies`.
- Trap and curio outcomes: `applies`.
- Camp buffs and debuffs are a separate list (`hero["camp_buffs"]`, `CampingSystem.add_buff`) that lasts a number of fights and counts down in `_finish`.

**Lifetime:** every status is cleared when a fight ends. Convaleciente is a hero flag for the whole expedition.

## 5. Data files

Every file has a `_doc` string that explains its fields; the validator is the strict reference.

| File | What | Loaded by |
|---|---|---|
| `balance.json` | Hit band, crits, death roll, stress, afflictions, enemy squad scaling, hub prices, limits, hunger, Luz tiers | `Balance` (`num`, `int_of`, `arr`, `req`) |
| `heroes.json` | 8 classes: stats, preferred `ranks`, `skill_ids` (first = the class's basic attack), `camp_skill_ids`, `status_resist`, `names` (recruits are free) | `GameState` |
| `skills.json` | Hero skills: `kind`, `target`, `use_ranks`/`target_ranks`, damage/heal ranges, `applies`, `cure`, movement, stress, `rank_bonus` | `GameState` |
| `enemies.json` | Enemies by id: stats, `ranks`, `elements` (affinities), `status_resist`, `crit`, `skills` (one `basic`, 1–3 specials with `type`, `element`, `applies`, `target_ranks`, `weight`, `light`, `steal_colones`) | `GameState` |
| `statuses.json` | Status definitions and stat tables (§4) | `StatusEffects` |
| `items.json` | 83 items: consumables (`effects`, `target`, `usable`, `uses_per_node`), equipment (`slot`, `bonus`, `element`, `resist`, `immune`, `status_resist`, `on_hit`, `start_status`), `curio_keys`, `price`; `starter_inventory`; the element list | `GameState` |
| `camp_skills.json` | Respite points, firewood, ambush chances, meals, 19 camp skills | `CampingSystem` |
| `curios.json` | Curios: `text`, `blind` outcome, `key_item` + `key_outcome` | `GameState` |
| `missions.json` | Mission types, lengths, offers a week and each region's names for their rooms (§3.9) | `Missions` |
| `descent.json` | El Pozo sin Fondo: growth, pay, camps and guardians per floor (§3.11) | `Descent` |
| `clauses.json` | Otra vuelta's clauses: `level` and `effects` (doc 04 §10) | `Clauses` |
| `traps.json` | Disarm settings and traps (`difficulty`, `effects` in the outcome vocabulary) | `TrapRules` |
| `progression.json` | Resolve levels and XP, Casa Comunal skill rank costs, region scaling, the 3 difficulties | `ResolveSystem` |
| `town_events.json` | 58 weekly town events (`effects`, `requires`, week range, `once`) | `TownEvents` |
| `regions/*.json` | Region: Luz start and decay, `provisions`, rewards, `region_level`, then either `nodes` + `edges` or a `generator` block (§3.2) | `ExpeditionLoader`, `MapGenerator` |

**Conventions:**
- Ids are `snake_case` Spanish; display text is Costa Rican Spanish (doc 08).
- **Outcome vocabulary:** trap and curio results share one key set: `damage_random`, `damage_party`, `heal_party`, `stress_party`, `applies`, `buff`/`debuff`, `colones`, `random_equipment`, `add_item`, `reveal`, `ambush`. `GameState.apply_event_outcome` handles them; the validator rejects unknown keys.
- **New balance number:** put it in `balance.json`, add the key to `BALANCE_KEYS` in the validator, and read it with `Balance.num`. The validator rejects numeric literals in `scripts/domain/`; mark real structural numbers `# structural`.

## 6. Tests and tools

| Command | What |
|---|---|
| `python3 tools/validate_data.py` | Parses every data file and checks cross-references, the content rules in AGENTS.md §4, balance keys and the magic-number rule. |
| `godot --headless --path . -s tests/<name>.gd` | One test script. Most print `N failure(s)` and exit 1 on failure (`test_guard.gd` prints one `ok` line per check). `smoke_expedition.gd` plays 3 full expeditions through the real screen. The list is in AGENTS.md §3. |
| `godot --headless --path . -s tools/sim_combat.gd -- --runs N [--chain 3] [--light N] [--set path=value]` | Monte Carlo of real fights in instant mode (doc 10). |
| `godot --path . -s tools/screens/<name>.gd -- <out_dir>` | Screenshots for owner reviews (needs a window or `xvfb-run`; see each script's header). |

| `godot --headless --path . -s tools/show_run.gd -- <save_1.json> [variable …]` | Prints the expedition saved in a campaign file (§2.2). |

None of these touch the owner's save (§2).

## 7. Performance and memory budget (P7-06)

**Where:** the numbers are in `data/perf_budget.json`. `tools/perf_probe.gd` measures them and exits 1 when one is over. `tests/test_perf_budget.gd` runs a 2-expedition form of the probe in about 25 s.

```
godot --headless --path . -s tools/perf_probe.gd -- [--expeditions 10] [--report docs/playtests/<date>-perf.md]
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/perf_probe.gd -- \
  --pck build/linux/DarkestTico.pck --textures docs/playtests/<date>-texture-audit.md
```

The second form adds texture and video memory, real draws and the `.pck` check.

**What the probe does:** it drives the game the way `main.gd` does:
1. It opens the title screen, the town and the map.
2. It turns the first fight on the way to the boss into 4 one-position enemies of the region. It times that fight's start and 240 of its frames at normal speed.
3. It plays N expeditions in a row with the smoke bot, at ×20 speed. Each expedition has a new random party and goes to the next region, so new art keeps coming in. Each one goes through the victory screen and the end of the week.
4. After each expedition it opens the town again in one fixed state (the catalog party and no town event) and counts nodes, objects, resources, orphan nodes and memory there.
5. It writes and reads back a late-campaign save. That save has every upgrade, 40 seasoned heroes, a full graveyard and a full alforja.
6. It weighs the imported pictures, and with `--pck` the export.

`--textures` also samples every picture drawn on each screen (every building page, the hero sheet, the info panels, the fight). It writes the texture audit: source pixels, file size, imported size and the largest size drawn. `--orphans` and `--state-sizes` are for hunting leaks.

**Timings vary from machine to machine.** The cloud machine that set these numbers has 4 shared cores, and with xvfb it renders frames in software. So the `ms` budgets have about 3× headroom and are only a guard against big regressions. Windows has its own title limit (`load_ms_windows`, P8-10): from source the title took 2.4–4.0 s there (packed, the whole start is about 2.7 s). The machine-independent budgets are counts, bytes and growth.

| Budget | Value | Measured 2026-12-19 |
|---|---|---|
| Load to the first frame: title (with `main.tscn`, which preloads the town and expedition scenes) / town / map / 4-vs-4 fight | ≤ 3000 / 2500 / 2000 / 1500 ms | 600–970 / 410–600 / 110–340 / 100–320 ms |
| 4-vs-4 fight frame, p95 | ≤ 33 ms headless (scripts and layout only), ≤ 250 ms rendered | 7–9 ms headless; 76–98 ms rendered in software (llvmpipe) |
| Nodes at title / town / map / fight | ≤ 100 / 1000 / 400 / 500 | 34 / 656 / 150 / 205 |
| Objects at title / town / map / fight | ≤ 3000 / 6000 / 4000 / 4500 | 1690 / 3480–3580 / 2140–2240 / 2350–2500 |
| Static memory at the town / in a fight | ≤ 150 / 160 MB | 68–77 / 60–85 MB |
| Texture memory at the town / map / fight | ≤ 60 / 80 / 80 MB | 27 / 40 / 44 MB |
| Orphan nodes, any screen | ≤ 2 | 0 |
| Growth over expeditions 2 → 10: nodes / objects / resources / orphans / static / textures | ≤ 40 / 150 / 60 / 0 / 12 MB / 8 MB | −5 / −1 / +8 / 0 / +0.4 MB / 0 MB |
| Late-campaign save: size / save / load | ≤ 256 KB / 250 ms / 400 ms | 113 KB (82 KB compact) / 5–13 ms / 14–30 ms |
| Imported pictures (`.godot/imported`) | ≤ 60 MB | 32.6 MB |
| Linux `.pck` | ≤ 60 MB | 35.2 MB |

Resources rise for the first few expeditions and then stay flat: `Sfx` keeps every sound it has played (at most `data/sfx.json`'s list). The graveyard fills up to `limits.graveyard_cap`.

**Leaks fixed by P7-06:**

| Leak | Before | After |
|---|---|---|
| `GameState._tex_cache` held every texture ever loaded, for the whole session. That is every portrait, pose sprite and enemy seen. | Texture memory at the town went 66 → 145 MB over 10 expeditions, and static memory grew about 23 MB per expedition headless. | Imported textures are no longer cached there: `ResourceLoader` shares a loaded resource while it is in use. Only PNGs read straight from disk (art not imported yet) are cached, through a `WeakRef`. Texture memory stays at 32–34 MB. |
| The hub built a `Ground` TextureRect even when the painted town replaced it, and never freed it. | +1 orphan node per town opened (more with each visit). | It is freed at once. 0 orphans. |

**Texture import settings:** the `*.import` files are not in git, so the settings for each folder are in `data/perf_budget.json` `textures.rules`. `python3 tools/texture_import.py` writes them into the `.import` files; `--check` lists the files that differ, and `--list` shows every picture with its rule. `tools/build.sh` runs it after its first import and imports again, so every build carries these settings. After pulling, run the tool once and then `godot --import`, or the probe reports the drift. A new art folder gets the `default` rule unless you add one. The rules come from the texture audit (`docs/playtests/2026-12-19-texture-audit.md`):

- Mipmaps are on only for item icons. The item card draws those with a mipmap filter; nothing else in the game uses one, so elsewhere mipmaps were 25% of memory spent for nothing.
- The opaque paintings use lossy WebP at quality 0.85: enemies, portraits, events and backgrounds. None of them has alpha.
- Cut-outs with alpha stay lossless: sprites and town buildings. So do the small icons.
- Sprites are limited to 512 px. The largest are 768 px, and they are drawn at most 262 px tall.
- No other limit is needed. Portraits (512 px) are drawn up to 243 px and enemies up to 380 px. Backgrounds fill the screen. That is about ×2 at most, which is what a 1440p window needs.

The source PNGs and their `.metadata.json` are unchanged.

| Pictures | Imported before | Imported after |
|---|---:|---:|
| sprites (288) | 34.0 MB | 19.4 MB |
| enemies (64) | 22.1 MB | 1.5 MB |
| events (63) | 23.6 MB | 2.1 MB |
| portraits (32) | 11.6 MB | 0.8 MB |
| ui_bg (11) | 11.4 MB | 0.6 MB |
| town, items, status, map nodes | 9.8 MB | 8.1 MB |
| **All (663)** | **112.4 MB** | **32.6 MB** |
| Linux `.pck` (`tools/build.sh --only linux`) | **115.0 MB** (120,556,644 bytes) | **35.2 MB** (36,865,684 bytes) |
