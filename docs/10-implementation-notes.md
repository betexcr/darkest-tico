# Implementation notes (runtime tuning)

## Luz / Oscuridad (P1-17)

- **Decay:** each move between rooms lowers `mission_light` by the region's `light_decay_per_move` (8 in Sótanos and Bosque since 2026-11-12; it was 5, which never got below 40 on a Sótanos map). Town events can change it (`light_decay_pct`).
- **Tiers:** `data/balance.json` `light.tiers` (Radiante, Tenue, Penumbra, Oscuro, Negro), read by `scripts/domain/light_system.gd`. They change enemy damage and crit, hero stress taken, loot, surprise and trap disarming. Walking in Oscuro or Negro adds stress per move. Table and rules: [01-core-systems-spec.md](01-core-systems-spec.md) §4.5.
- **Apagar la candela:** an explore button, −25 Luz (`light.snuff`).
- The old region fields `low_light_threshold` / `low_light_stress` are gone. "Low light" now means Penumbra or darker.

## Combat sim (P1-07)

`tools/sim_combat.gd` plays thousands of fights headless and prints markdown tables. It runs the real `combat_controller.gd` (`instant = true`, stub stage units), so it always follows the current rules and `data/*.json`. There is no second copy of the combat math.

```
godot --headless --path . -s tools/sim_combat.gd -- --runs 10000                 # each room kind, fresh party
godot --headless --path . -s tools/sim_combat.gd -- --runs 10000 --chain 3       # 3 fights + elite + boss, no recovery
godot --headless --path . -s tools/sim_combat.gd -- --set combat.hit_base=0.8    # try a balance.json value
```

Other options: `--policy smart|basic`, `--node combat|elite|boss`, `--difficulty`, `--seed`, `--log` (prints the first fight).

What the sim leaves out:

- The heroes are the four starting classes at level 0 with starting gear, in formation order.
- Squads are drawn and scaled the way the map generator and `GameState` do it.
- Heroes never use items, camp or retreat.
- Chains skip traps, curios, light and hunger. For whole expeditions use the mission mode below.

### Mission success (P1-15)

`--chain` measures fights only. Mission success comes from the campaign bot instead, which plays real expeditions through the expedition screen: the region's provision kit, hunger, light, traps, curios, the camp, healing and stress items, retreats and going home after a death. That way there is no second copy of the expedition rules.

```
godot --headless --path . -s tools/playtest_campaign.gd -- --missions 40                       # fresh week-1 parties, Aprendiz
godot --headless --path . -s tools/playtest_campaign.gd -- --missions 40 --difficulty veterano --start-level 3 --start-ranks 2 --start-gear 2
```

`--missions N` is `--campaigns N --weeks 1` without the per-campaign journal. Each expedition starts from a fresh campaign, and the bot does its normal week-1 hub shopping first. `--route direct`, `--set`, `--party` and `--seed` work as usual. The summary starts with **Mission success** (with a 95% Wilson interval) against doc 06's 55–70% target, then how the other expeditions ended: after a Retirada, after a death, from the map, or wiped / stuck.

Results, Sótanos, route full, seed 1, 40 expeditions each (2026-11-23, after P3-05e):

| Setup | Mission success | Not cleared | Deaths / exp. | Boss won | Time |
|---|---:|---|---:|---:|---:|
| Aprendiz, fresh week-1 party | **95%** (CI 83–99%) | 2 after a Retirada | 0.03 | 95% | 450 s |
| Veterano, level 3, rank 2, 2 gear | **88%** (CI 74–95%) | 5 after a Retirada | 0.07 | 92% | 563 s |

P5-12 (2026-11-24): the owner's target is per tier (Aprendiz 85–90%, Veterano 70–80%, Campeón 55–70%), each measured as it was tuned (Aprendiz on fresh 8-week campaigns: 89.9%; Veterano and Campeón on 24-week campaigns, 12 seeds), so `--missions` (week-1 parties only: Aprendiz 97.5% on 80) reads high and is not the band's measurement. The summary line still prints doc 06's 55–70%. Earlier note: both are above the 55–70% target. The bot is a careful player (it full-clears, camps every time, uses items and retreats early), so a real player will do worse, but the gap is wide. Regular and elite fights are almost never lost; the risk is all in the boss (7–9 rounds on average, the longest 15–16).

The two hero policies:

- **smart:** heals the worst-hurt ally below 40% PV (or Al Borde) and calms anyone at 50+ stress. In round 1 it opens with a self or party buff. Otherwise it uses the attack with the best expected damage, preferring kills and then the weakest enemy in reach.
- **basic:** uses the first usable attack on the front enemy, every turn. It never heals. It plays about like the smoke bot.

A fair player sits between the two.

### Results — Sótanos, Aprendiz, seed 1, 10,000 fights per row (2026-11-12)

The columns are averages per fight:

- **Party stress +** is the stress the four heroes gained together.
- **Top stress** is the highest hero stress when the fight ends.
- **Al Borde** counts heroes who fell Al Borde during the fight.
- **PV lost** is the share of the party's total PV lost in the fight.

Fresh party for every fight:

| Room | Policy | Win % | Rounds | Party stress + | Top stress | Deaths | Fights with a death | Al Borde | PV lost |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Combat (1–3 enemies) | smart | 100.0 | 3.7 | 22.5 | 10.9 | 0.00 | 0.1% | 0.01 | 16% |
| Elite + escorts | smart | 100.0 | 4.4 | 28.9 | 13.0 | 0.00 | 0.1% | 0.02 | 20% |
| Boss + 2 Sirvientes | smart | 100.0 | 6.0 | 33.2 | 15.2 | 0.00 | 0.0% | 0.03 | 25% |
| Combat (1–3 enemies) | basic | 99.9 | 4.3 | 34.8 | 15.7 | 0.02 | 2.0% | 0.07 | 23% |
| Elite + escorts | basic | 99.9 | 5.4 | 47.7 | 20.4 | 0.07 | 5.9% | 0.20 | 33% |
| Boss + 2 Sirvientes | basic | 98.2 | 8.2 | 54.8 | 25.6 | 0.45 | 34.3% | 0.97 | 58% |

By the room's enemy, smart policy (the rest of the squad is random):

| Room enemy | Rounds | Party stress + | PV lost | Fights with a death (basic) |
|---|---:|---:|---:|---:|
| Duende del sótano | 3.8 | 20.0 | 13% | 1.6% |
| Espanto | 3.7 | 30.1 | 17% | 1.9% |
| Mandador en pena | 3.8 | 28.5 | 18% | 4.2% |
| Monaguillo del portón | 3.5 | 21.0 | 16% | 0.8% |
| Murciélago de bodega | 3.6 | 18.8 | 15% | 0.7% |
| Peón penado | 3.9 | 21.8 | 17% | 3.6% |
| Rata de troje | 3.4 | 15.9 | 15% | 1.6% |
| Susurro del aljibe | 3.6 | 24.1 | 13% | 0.5% |
| Vigía del portón | 3.7 | 21.7 | 22% | 3.2% |
| Cadejo negro (elite) | 4.4 | 39.5 | 22% | 6.4% |
| Sombra de cuadrilla (elite) | 4.4 | 18.4 | 19% | 5.5% |

Chains of 3 fights, then the elite, then the boss. PV, stress, deaths and Al Borde rolls carry over, with nothing healed between fights:

| Policy | Fight 1 | Fight 2 | Fight 3 | Elite | Boss | **Boss cleared** | Top stress before the boss |
|---|---:|---:|---:|---:|---:|---:|---:|
| smart (win %) | 100.0 | 100.0 | 100.0 | 99.9 | 99.8 | **99.8%** | 23.7 |
| basic (win %) | 100.0 | 98.0 | 88.8 | 62.8 | 5.1 | **2.8%** | 54.9 |

### What the numbers say

- **Combat alone is easy for a careful player.** Smart play loses about 1 fight in 5,000 and clears 99.8% of the chains. The roadmap's mission target is 55–70% (doc 06). Traps, light, hunger and curios add some risk, but items and the camp take more of it away. The combat side probably needs to be harder for P5-02.
- **Healing outpaces damage.** In smart chains the party ends fights 4–5 and later with more PV than it started with (PV lost −1% and −3%). That comes from Abuela's Sopa Milagrosa (party heal plus Sobado) and Cataplasma, with Aguante and Firewall on top. The heal amounts are the first lever to try.
- **Stress is too low to matter.** In every smart row (about 80,000 fights), Quebrantos and Virtudes average 0.00 per fight. That means fewer than 1 fight in 200 reaches the resolve check at 100 (doc 01 §3.2). The top hero ends a full smart chain at about 28 stress, and at 61 even under basic play. Combat stress alone never brings a hero near the check in one expedition.
- **Without healing, attrition is real.** The basic chain falls from 100% to 2.8%. The boss is the wall: 34% of fresh basic fights at the boss already lose a hero. So difficulty depends on healing and target choice, not on single fights.
- **Outliers:**
  - Cadejo negro gives the most stress, about twice the other elite (39.5 vs 18.4).
  - Vigía del portón and Mandador en pena cost the most PV and deaths among normal enemies.
  - Rata de troje is the softest.
- **Stalls:** 5 smart chains (0.05%) went past 40 rounds, likely healers out-healing a weak last enemy. Not seen with fresh parties.

### Rerun after the Luz tiers (2026-11-12, P1-17)

`--light N` plays every fight at a fixed Luz; without it, fights use the region's starting Luz (100 = Radiante). At full light the results match the tables above within noise, so the shared damage rule (P1-16) didn't change combat.

Chains of 3 fights + elite + boss (5,000 per row):

| Policy | Luz | Boss cleared | Top stress before the boss | Party stress + in fight 1 | Fights with a death (elite / boss) |
|---|---|---:|---:|---:|---:|
| smart | 100 Radiante | 99.8% | 23.9 | 22.9 | 1.1% / 2.1% |
| smart | 40 Penumbra | 99.8% | 27.5 | 25.5 | 1.5% / 2.1% |
| smart | 0 Negro | 99.0% | 36.6 | 33.9 | 2.9% / 4.6% |
| basic | 100 Radiante | 3.1% | 54.6 | 34.9 | 66% / 99% |
| basic | 0 Negro | 0.9% | 75.6 | 52.2 | 78% / 99.5% |

- In the dark, stress per fight is about 50% higher and deaths roughly triple. It now matters to carry candles, which is the point of the tiers.
- Smart play still clears 99% even in Negro. Combat difficulty is still P5-02's job; the Luz tiers are a multiplier on it, not a fix.
- Travel hunger, trap damage and curio curses are not in the sim (P1-15).

With hero accuracy in the dark (owner 2026-11-12: Penumbra −3, Oscuro −6, Negro −10), chains of 3 fights + elite + boss, 5,000 per row:

| Policy | Luz | Boss cleared | Rounds in the boss fight | Top stress before the boss | Fights with a death (elite / boss) |
|---|---|---:|---:|---:|---:|
| smart | 40 Penumbra | 99.6% | 8.3 | 30.9 | 1.4% / 2.5% |
| smart | 0 Negro | 96.9% | 11.6 | 43.8 | 4.3% / 7.3% |
| basic | 0 Negro | 0.0% | 5.0 | 96.8 | 90% / 100% |

- Missing more makes fights longer (boss 7.4 → 11.6 rounds in Negro), so stress and deaths climb. Careful play now actually loses runs in the dark.
- 45 smart chains in Negro stalled past 40 rounds (0.9%): healers out-heal what a blind party can hit. Watch for this in P5-02.

### Rerun with dragging-fight stress (2026-11-14, P5-02b)

`--party a,b,c,d` plays another class mix; `--bring id,id` (P3-17) has each hero bring the listed skills of its class in place of its last slots; `--log-long N` prints the first fight that passes N rounds, which is how the stall below was found. Chains of 3 fights + elite + boss, 10,000 per row, smart policy, Aprendiz:

| Party | Dragging stress | Boss cleared | Rounds in the boss fight | Top stress after the boss | Chains past 40 rounds |
|---|---|---:|---:|---:|---:|
| Starting party | off | 99.8% | 7.4 | 28.3 | 5 |
| Starting party | on | 99.2% | 7.3 | 31.2 | 0 |
| 3 Abuelas + Curandero | on | 97.6% | 12.7 | 70.9 | 0 |
| 3 Campesinos + Abuela | on | 89.2% | 12.5 | 68.0 | 0 |

- The rule costs the starting party almost nothing, because its fights last 4–7 rounds. Slow parties pay for it in stress: about 70 on the top hero after the boss, against 31.
- **Why fights stalled.** The log of a 41-round boss fight showed the same loop every round: a hero collapses at 200 stress and drops to Al Borde, a companion heals them back up, and the next stress collapses them again. Nobody died and nobody attacked. A second Colapso in the same fight is now a death roll (doc 01 §3.4).
- **The smart policy changed too.** Once a fight is about to drag it stops calming, heals only a hero Al Borde or under 25% PV, and attacks. Before that it spent every turn healing and calming while one self-healing enemy was left, which is what a player would not do. With the rule off the policy plays as before.

### Bonds between heroes (2026-12-22, P9-11c)

`--wear class=item+item` puts accessories on a class (P9-50), `--season id` turns a season on (P9-03) and `--reform` lines the party up again between the fights of a chain, as a player does on the map (P9-61: use it when enemies move heroes around).

`--bonds compadres|pleito` bonds positions 1–2 and 3–4; `compadres2|pleito2` is the extreme, a ring where every hero has two. Smart policy, chains of 3 fights + elite + boss. Campeón (level 4, rank 4, gear) is 900 chains per cell, 300 on each of seeds 5, 6 and 7:

| Bond effect | No bonds | Compadres | Pleitos | Ring of compadres | Ring of pleitos |
|---|---:|---:|---:|---:|---:|
| ±2 accuracy (and dodge), ±5% stress, stacking | 64.9% | 70.6% | 60.4% | 76.7% (300) | 47.7% (300) |
| ±1, ±5%, stacking | | 68.3% | 61.0% | 73.9% | 51.9% |
| **±1, ±5%, each kind once (shipped)** | | same rule as above | same | **66.8%** | **61.2%** |

- The first try (±2, ±10% stress) gave 76.3% / 54.3% for pairs on one seed, outside the 55–70% Campeón band, so the numbers came down and bonds of one kind stopped stacking.
- 300 chains are noisy: the no-bond party alone cleared 66.7%, 68.0% and 60.0% on the three seeds.
- Aprendiz and Veterano (300 chains, seed 7, shipped numbers): 96.0% / 91.3% without bonds, 96.0% / 96.3% with compadres, 96.7% / 91.7% with pleitos. The sim sits above those two bands with or without bonds, so there it only shows the difference.

### Rerun on the P5-02c/f numbers (2026-11-15)

`--level N --ranks R --gear` plays a seasoned party: every hero at that resolve level, every skill at that rank, the dearest weapon and armor. Chains of 3 fights + elite + boss, 10,000 per row, smart policy:

| Party | Difficulty | Boss cleared | Rounds in the boss fight | Top stress after the boss | Boss fights with a death | Chains past 40 rounds |
|---|---|---:|---:|---:|---:|---:|
| Starting party, level 0, rank 1 | Aprendiz | 95.9% | 9.7 | 57.8 | 8.3% | 0 |
| Starting party, level 3, rank 3, weapon and armor | Veterano | 98.7% | 7.7 | 46.8 | 9.8% | 0 |
| Starting party, level 5, rank 4, weapon and armor | Campeón | 92.3% | 10.5 | 65.1 | 22.8% | 0 |
| 3 Abuelas + Curandero, level 0, rank 1 | Aprendiz | 48.2% | 17.4 | 163.1 | 49.1% | 0 |

- **Aprendiz is no longer free.** The starting party cleared 99.2% of chains before; now 95.9%, with the top hero at 58 stress, up from 31.
- **The tiers are in order for a seasoned party**, but the sim's seasoned party is better prepared than most parties that reach a tier in a campaign. In the campaign playtest Veterano on the full route was cleared 64% of the time (doc 09 §6). Use the sim to compare settings, not to predict the clear rate.
- **Damage alone does little.** Raising enemy damage from ×1.25 to ×1.35 on Aprendiz moved the chain clear rate by under a point, because healing absorbs it. Enemy PV (longer fights, so more stress and more dragging) and smaller heals move it more.
- **A healer-only party now loses most chains.** It can't kill fast enough, so the dragging stress gets it. That is the stall penalty doing its job.



### Paths (P9-31, 2026-12-21)

`--spec <path id>[,<path id>…]` gives those paths of `data/specializations.json` to the heroes of the party whose class they belong to; `--spec auto` gives each hero the one the campaign bot would take (`best_path` in `tools/sim_policy.gd`). The bot picks attacks by damage only, so the sim understates paths built on statuses. Results: `docs/playtests/2026-12-21-p9-31.md`.

## Campaign bot and crash soak (P6-51, 2026-12-19)

`tools/playtest_campaign.gd` plays the whole campaign, from the Sótanos to the Portón's ending:

```
godot --headless --path . -s tools/playtest_campaign.gd -- --campaigns 3 --weeks 120 --seed 1 --telemetry <log>
godot --headless --path . -s tools/soak_campaigns.gd -- --sessions 20 --weeks 120 --out <log> [--hours 6] [--timeout-min 60] [--logs <dir>] [--bot "--route direct"]
python3 tools/telemetry_report.py <log>
```

- **Region and difficulty**: every unlocked region × difficulty gets a `_plan_party`; the bot takes the fullest party, then the fewest missing levels, then `_goal` (0 the Portón's next act, 1 a portal component still missing, 2 a region not cleared, 3 farming), then the easier expedition (enemy PV × damage). `--region` still forces one region. After the last act it calls `choose_ending` (the open endings, rotated by seed + campaign) and the campaign stops.
- **Skills**: `sim_policy.gd` `loadout_value(skill, class)` scores a skill the way the smart policy uses it (expected damage, statuses, heals, calming, buffs; 0 if the class can't use it from its positions). Every hero brings the 3 best it knows besides the basic attack (a healer class keeps its best ally heal); a learnable skill that beats the weakest of the 3 joins the cheapest-first ranks/gear loop at `skill_learn_cost`, one per hero a week. Spending is reported as "Casa Comunal (ranks, skills learned)".
- **Spending**: with `RELIQUIAS_IDLE` (2) Reliquias in hand, upgrades get up to `UPGRADE_SHARE` (half) of the colones above `RESERVE` before ranks and gear. `_clear_alforja` sells unworn equipment, then consumables outside the kit, until `ALFORJA_FREE` (6) slots are free; without it the 24-slot alforja was full by week ~13 and no provisions were bought.
- **Report**: clear rate per region × difficulty, loadout swaps and skills learned, and one progress row per campaign (regions per tier, components, acts, ending, deaths, ₡, Reliquias spent / left, upgrade levels, first clear of each region/tier). With `--telemetry` it also writes a `campaign_end` line per campaign; tool logs are never rotated. `--quiet` prints only one progress line per campaign.
- **Crash soak** (`tools/soak_campaigns.gd`): one bot campaign per Godot process (`OS.create_process`, the child's output in `--log-file`), seed S + k for session k. Each session appends a `soak_session` line (Telemetry format: kind, t, week) with `result` ok | crash (non-zero exit, a signal, or no "Done in") | timeout (killed after `--timeout-min`) | script_error (finished but printed SCRIPT ERROR), the exit code, the error count and the first error with its `at:` line. Failed sessions keep their log. `--hours H` keeps starting sessions until the clock runs out (no session limit unless `--sessions` is given too), so it can run for hours (P6-53). `telemetry_report.py` prints the crash-free rate, the failed sessions and the campaign progress table; `--weeks` adds the week-by-week money table.
- First results (3 campaigns, seeds 1–3): all reached the finale in weeks 42, 48 and 60, crash-free 3 of 3, 93% of 150 expeditions cleared. Details and the balance notes for P6-52: [playtests/2026-12-19-p6-51.md](playtests/2026-12-19-p6-51.md).
- **Missions** (P9-10e): the bot plays every mission type (`tools/bot_missions.gd`: which encargo it takes, where it walks, what it picks in the mission's rooms, when it goes home). `--mission jefe|explorar|altares|santos|caza|vecino|mix|all` and `--length` choose what it goes out for (`mix`, the default, is a player's choice each week). `--tier ID` measures one difficulty in every region with a party that has just reached it, `--rows PATH` appends one JSON line per expedition, and `python3 tools/mission_report.py PATH [--by-region]` turns those into a table per type and length against the boss hunt (`--curve` for whole campaigns, one file per group). One tier, everything: `-- --tier veterano --mission all --missions 30 --quiet --rows <file>`. `--trial T --log` replays one expedition of a table with its whole log.
- **Tier bands** (P9-98): `mission_report.py <rows> --bands` prints cleared % per tier, region, season, bonds and paths with the error between campaigns. `--checkpoints DIR` saves the hacienda when a campaign can first send a full party to each region and difficulty (and 8+ weeks later), and `--from DIR --tier T [--stage late]` plays from those saves, so a tier is measured with the parties that reach it. `--tier` alone takes random parties and is only a stress test.
- **Fast screen** (P9-10e): the bot plays the real expedition screen without its drawing (`tools/fast_expedition_screen.gd`), about 0.4 s an expedition instead of 17; `--real-ui` puts it back.
- **Beta exit targets** (P7-09): `python3 tools/telemetry_report.py --targets <log> [--no-fail]` prints the seven metrics of doc 06 §4 (week-2 reach, bank slope, broke campaigns, top class share and distinct classes in winning parties, deaths per expedition, crash-free sessions) with PASS / FAIL / NO DATA and exits 1 on a FAIL. Campaigns are split at `campaign_start` (new in P7-09, logged by `GameState.dev_reset_campaign`, so by Nueva campaña, the DEV reset and every bot campaign) and `campaign_end`; older logs split where the week goes down. A `week` line's "week" is already the next one, so its colones are the bank at the end of week − 1. Crash-free needs `session` / `soak_session` lines, so measure the bot with `tools/soak_campaigns.gd`. `TARGETS` in the script and doc 06's table must agree: `python3 tools/test_telemetry_report.py` (Python unittest, not part of `run_tests.gd`). First bot run: [playtests/2026-12-19-p7-09.md](playtests/2026-12-19-p7-09.md).

## Sound effects (P4-04a, 2026-11-24)

- `Sfx` autoload (`scripts/autoload/sfx.gd`): `Sfx.play(id)` picks one of the id's files at random, pitch 1 ± `pitch_jitter`, on a pool of 10 players. The same id within 45 ms is skipped, so six enemies hit at once sound like one hit. Unknown ids and missing files are silent.
- Data: `data/sfx.json` (50 ids, 109 files). It is generated: `python3 tools/import_sfx.py <packs_dir>` converts the chosen files of five CC0 OpenGameArt packs (artisticdude, Kenney ×2, rubberduck ×2) to mono OGG with a `.metadata.json` each. Credits: `assets/audio/CREDITS.md`. On a fresh checkout (no `*.import`) the OGGs are read straight from disk.
- Buses Master > SFX, UI, Music, Voice (Music and Voice are empty until P4-04b/c). The speaker button in the hub banner and the expedition top bar opens the "Sonido" card: one "Efectos" slider for SFX and UI, and "Silenciar". It is kept in `user://settings.cfg` (`[audio] sfx_volume, sfx_muted`), not in the save; `-s` runs never touch it.
- Where sounds play: every `BaseButton` (click, "no" on a disabled one; hovering is silent and the "Cuadrilla" checkbox is silent, owner 2026-11-25); combat in `battle_unit.gd` (swing or cast, hit or crit, enemy cry, heal or relief, deaths) and `combat_controller.gd` `_sfx` (miss, guard, statuses, stress, Al Borde, Quebranto/Virtud, retreat, victory/defeat, ambush/boss roar; silent with `instant`); expedition (footsteps, door, trap, disarm, curio, camp, eating, candle, loot, items); hub through `_act(sound, call)`, which plays the action's sound only if the hacienda changed, else "no" (buy, sell, equip, upgrades, skills, hires, Clínica, EBAIS), plus building open/close and the new week.

## Title screen and settings (P7-01, 2026-12-19)

- `main.gd` opens on `scenes/bootstrap/title_screen.tscn` (`scripts/bootstrap/title_screen.gd`, built in code over `assets/town/town_painted.png`): Continuar (the slot played last; only when there is one), Nueva campaña (the first empty slot; with none, a card that says to free one), Ajustes, Créditos, Salir (hidden on web), and the save slots beside the menu (P9-80, below). The version (`application/config/version`, "0.7.0-beta") sits in the bottom-right corner. `TitleScreen.menu_ids(has_save)` is pure; tests set `save_override` or `slots_override`.
- `Settings` autoload (`scripts/autoload/settings.gd`, first in the autoload list): `get_value` / `set_value` (snaps numbers to the offered choices, applies, saves, emits `changed`). Keys: `fullscreen` (DisplayServer window mode; skipped headless), `combat_speed` (1 / 1.5 / 2 / 3: divides `combat_controller._pause` and speeds up `battle_unit._fx_tween`), `text_scale` (0.9 / 1 / 1.15 / 1.3: the theme's default font size via `ui_theme.build(scale)` and every `tooltip_card.label` size via `TooltipCard.text_scale`; cards already built keep their size until rebuilt; P7-04 audits the rest), `screen_shake` (the hurt shake in `battle_unit.play_hurt`), `reduced_motion` (P7-10, see Accessibility), `show_hints` (P7-02 hint cards; see below). Kept in `user://settings.cfg` section `[settings]`, next to the Sfx `[audio]` section; each side loads the file before saving. Off in `-s` runs (`persist`), so tests start from the defaults.
- Ajustes and Créditos cards: `scripts/ui/settings_card.gd` (static; the sound slider is `volume_button.gd`'s `add_volume_controls`, shared with the speaker card). Créditos read the pack table in `assets/audio/CREDITS.md` (a fallback line if an export leaves the .md out) plus the art (Stable Diffusion 1.5, DreamShaper 8, ControlNet, IP-Adapter), engine and tools lines.
- Hub pause card: Esc with no building open, or the bottom bar's "Menú" button (was "Salir"): Ajustes / Volver al título (saves, `title_requested`) / Salir del juego. The hub's DEV reset now emits `reload_requested` inside main.tscn.
- Screenshots: `tools/screens/title_screenshot.gd -- <out_dir>` (title with full, empty and problem slots, its cards and Ajustes / Créditos, all at normal and "Muy grande" text; hub pause card). Tests: `tests/test_title_settings.gd`.

### Save slots (P9-80, 2026-12-21)

- Three slot cards, `scripts/ui/slot_card.gd`, built from `SaveService.slot_info`: "Partida N", chips (La última; Portón abierto or Campaña ganada; Dañada; Versión más nueva), week, colones, regions cleared, the day it was last played. Buttons: Continuar and Borrar; Nueva campaña on an empty one; "¿Por qué no abre?" and Borrar on a save from a newer build; only Borrar on a damaged one.
- Nothing on the screen overwrites a campaign. Borrar asks first, with Cancelar focused (Enter right away deletes nothing). A newer or damaged save is moved aside, not deleted.
- `title_screen.gd` emits `continue_requested(slot)` / `new_campaign_requested(slot)`; `main.gd` calls `SaveService.open_slot` / `start_slot` and shows the title again if the slot changed meanwhile. `refresh()` rebuilds the menu and the cards. Buttons by id: `title.button("open_2")`, `"new_2"`, `"delete_2"`, `"why_2"`.
- Files, crash safety and the move of the old `save.json`: doc 13 §2. Telemetry lines carry `slot`, and `tools/telemetry_report.py` keeps each slot's campaigns apart.
- Tests: `tests/test_save_slots.gd` (every crash point, slots, the title by keyboard, records), `tests/test_screens_title.gd`.

### Resuming an expedition (P9-13, 2026-12-22)

- Continuar opens the expedition (or the victory screen) when the save has one: `main.gd` `_on_continue`. The slot card and Continuar's tooltip say "En expedición: <región>" (`SaveService.slot_info` `expedition`, `fighting`); the crash card says that the expedition is safe, and that a fight starts over.
- `scripts/ui/expedition_menu.gd`: "Menú" on the expedition's top bar, also Esc: Volver al título / Salir del juego. In a fight it waits for a hero's turn before leaving. "Abandonar expedición" is unchanged.
- `main.gd` `_leave_expedition` reads the slot from disk again, so what is in memory on the title is what Continuar will open.
- How it is saved, and how to add a variable: doc 13 §2.2. Screenshots: `tools/screens/resume_screenshot.gd -- <out_dir>`. Test: `tests/test_resume.gd` (about 80 s): it closes the game at every kind of moment in the five mission types and the boss hunt.

## Tutorial hints (P7-02, 2026-12-19)

- Data: `data/hints.json` — `triggers` (id → where the game fires it) and 22 `hints` (id, trigger, title, text, optional `glossary` entry id). Text numbers are `{balance.path}` placeholders, filled by `GlossaryCard.fill`. A trigger may own several hints; each firing shows the next unseen one. Rules: `scripts/domain/hints.gd` (pure: `next_for(trigger, seen)`).
- State: `GameState.hints_seen` (save v23; a save from before v23 starts with every hint seen, since that player knows the game), `take_hint(trigger)` (marks seen), `unsee_hint`, `reset_hints`, `hints_enabled()` = `Settings.hints_active()` = "Mostrar consejos" and not a `-s` run. Tests and screenshot tools set `Settings.hints_in_script_runs = true`; the campaign bot and the smoke test never see a card.
- Card: `scripts/ui/hint_card.gd` — `HintCard.fire(host, trigger)` queues a non-blocking card (top-left corner, 360 px, "Entendido" + "Ver en el Glosario") on one `HintLayer` CanvasLayer under the root; a card goes away with the node that fired it, and a queued hint whose screen closed first is unseen again. `HintCard.inline(col, trigger, width)` puts the hint inside a card being built (the provisions dialog, where a corner card would sit under the modal window). Turning "Mostrar consejos" off clears the card.
- Hooks (one line each): hub `_ready` (town, week, reliquias), `open_building` (`building_<id>`), `_confirm_provisions` (inline); expedition `_ready` (map), `_open_trap` / `_open_curio` / `_open_hunger` / `_open_camp`, `_state_hints` from `_refresh_all` (light_drop below the starting tier, al_borde / quebranto from a trap or curio); combat controller `_hint()` (silent when `instant`): fight_start, boss, hero_turn, stress, al_borde, quebranto, virtud.
- "Reiniciar consejos" (Ajustes, `settings_card.gd`): clears the list and saves. Validator `check_hints`: shape, unique ids, ≥ 15 hints, known triggers each fired in `scripts/` (or `building_<town id>` through `open_building`), placeholders, glossary links. Tests: `tests/test_hints.gd`.

## Hero lines (P9-11, 2026-12-21)

What the heroes say, in text (owner: no audio). Data: `data/barks.json`; rules: `scripts/domain/barks.gd` (pure); bubble: `scripts/ui/bark_layer.gd`, one layer on the expedition's `Stage`.

- **Triggers** have a `priority`, a `chance` and who speaks (`self`, `other` = a companion, `any`). The combat controller calls `_bark("<trigger>", hero)` (signal `barked`; nothing in `instant` fights); the screen calls `_barks.say("<trigger>")` for hunger and the fogata, and `_barks.watch(fighting)` on every refresh for the Luz and for what traps and curios do. To add one: a row in `triggers`, its lines, and the call (the validator checks all three).
- **P4-04d (2026-12-26):** `fight_start` (two enemies or more, never a boss) and `signature` (the skill in `signatures`, fired in `use_skill`; a skill the class has when hired, never the basic attack). A line's `affliction` may be a list. Every class has at least 5 lines of its own per trigger (`BARK_CLASS_MIN` in the validator) and one for every Quebranto (`tests/test_barks.gd`), so about three lines in four are the class's.
- **Never spam:** what happens within `gather_s` competes and the highest priority speaks; a bubble on screen gives way only to a higher priority; then `cooldown_s` of silence, which priorities from `urgent_priority` up skip.
- **No repeats:** the last `recent` lines don't come back while another fits. Class lines weigh `class_weight` times a shared one. A hero with a Quebranto answers a `mood` trigger with a `quebrado` line `mood_chance` of the time.
- **Dice:** the lines have their own random generator, so they never change a fight's rolls.
- **Place:** over the speaker, between the top bar and the fighters, inside the heroes' half; it steps aside for the event and info cards (then the name goes in front of the text). With large text and no room it covers the status icons for a moment, and out of a fight it may hang over the heroes. No clicks, no waiting. If there is no room at all, the line is only in the log.
- **Time on screen** follows the text's length and the combat speed, never under the reading floor (`read_floor_*`). "Reducir movimiento": no fade. Off with "Frases de los héroes" in Ajustes (`hero_barks`).
- `tools/screens/barks_screenshot.gd` draws it at text sizes 1.0 and 1.3; `tests/test_barks.gd` checks the place at every size.

## Localization (P7-05a/b, 2026-12-19)

- **Model:** gettext style. The Spanish (es_CR) text in the code is the source and the key; a string with no translation shows as it is. `locale/es_CR.po` is the identity catalog (every `msgstr` empty); `locale/en.po` is the English translation (every UI string since P9-90a, data texts in P9-90b/c; terms and voice in [16-english-glossary.md](16-english-glossary.md)). Both are registered in `project.godot` (`internationalization/locale/translations`, fallback `es_CR`) and exported with `locale/*.po` in the include filter.
- **Adding a string:** in node code and other instance methods, `tr("Texto %d") % [n]`; in static functions and anything under `scripts/domain/`, `I18n.t("Texto %d") % [n]` (`scripts/domain/i18n.gd`, `class_name I18n`, wraps `TranslationServer.translate`). Always one whole sentence with placeholders: never `tr("Texto " + str(n))` or `tr("A") + x + tr("B")` (a translator can't reorder fragments). Literal `%` in a format string is `%%`. Ids, dictionary keys, node names, paths, data keys and `push_warning` / `print` text stay plain.
- **Consts:** a `const` can't call `tr()`. Put `# i18n` in a comment on its first line (the extractor then takes every value of that statement, not the dict keys) and translate where it is shown, e.g. `I18n.t(str(GameState.ELEMENT_NAMES.get(el, el)))`. Code that looks inside shown text (`TooltipCard.is_bad_line`, `HINT_PREFIXES`, `skill_button.EFFECT_PREFIXES`) compares with the translated prefix (`begins_with(I18n.t("Maldito"))`).
- **Scenes:** `text`, `tooltip_text`, `title`, `placeholder_text` and the dialog button texts in `.tscn` files are translated by Godot itself (auto-translate is on by default); the extractor reads them too.
- **Extract:** `python3 tools/extract_strings.py` rewrites `locale/messages.pot` (template, `file:line` references, `#, c-format` on strings with `%`) and `locale/es_CR.po`. Run it after changing text; `validate_data.py` warns when the `.pot` is stale. `--audit` lists every text-like literal still outside `tr()` (ids and debug text included, so it is noisy by design). The lexer is `tools/gd_lex.py`.
- **Lint:** `tools/extract_strings.py --check`, run by `validate_data.py` (an error): a text-like literal handed straight to a UI sink (`.text =`, `tooltip_text =`, `title =`, `add_item(`, `add_button(`, `title_label(`, `label(`, `chip(`, `section(`, `bullet_list(`, `_log(`, `_narrate(`, `float_text(`… see `SINK_CALLS`) outside `tr()`/`I18n.t()`. Debug or DEV text: `# notr (why)` on the line; a console-only script: `# notr-file`; anything else: a `path: literal` line in `tools/i18n_allowlist.txt`.
- **Language setting:** `Settings` key `language` (default `es_CR`, `Settings.LANGUAGES` = each language in its own name; `available_languages()` keeps those with a loaded catalog), applied with `TranslationServer.set_locale()`. Ajustes → Pantalla → *Idioma* (disabled while Spanish is the only one). Text built by code changes when its screen or card is rebuilt; `.tscn` text changes at once.
- **Plurals and gender (P7-05b):** never build a word from pieces (`"pelea%s" % ["" if n == 1 else "s"]`, `cerrad%s`). Use one whole sentence per form: `I18n.tn("%d pelea más", "%d peleas más", n) % n` (static / domain code) or `tr_n(...)` (nodes); a gender pair is two `tr()` sentences picked by code. The catalogs carry `Plural-Forms: nplurals=2; plural=(n != 1);` (a language with other plural rules changes its own header and gives `msgstr[0..k]`).
- **Rules a translator sets (P7-05b):** `I18n.tc(text, ctx)` is a string with a context. The article helpers use two: `i18n:articles` (`"El |La |Los |Las "`, the leading articles `I18n.mid_sentence` lower-cases in the middle of a sentence: "el Herrero del Cráter"; English: `"The "`) and `i18n:contractions` (`"a El =al "`, `from=to` pairs `I18n.to_name` applies after `"a %s"`: "al Mayordomo Hundido").
- **Result tones (P7-05b):** the ▲/▼ of the expedition's result card come from the code that wrote the line, not from its words: `ResultTone.good(line)`, `.bad(line)`, `.by_sign(line, delta, up_is_good)` (`scripts/domain/result_tone.gd`, the newest 256 lines remembered). `expedition_screen._result_tone` reads the tag, and for an untagged buff/curse line still judges its mods in parentheses (`TooltipCard.is_bad_line`, translated prefixes); anything else is neutral. Tagged at the source: `apply_event_outcome` (PV, stress, Luz, colones, items, the fog), `grant_reliquias` / `grant_fragmentos`, `StatusEffects.apply`, `HeroDamage.take`, the stress Quebranto / Virtud / Colapso lines, the trap and ambush lines.

### Data texts (P7-05b, 2026-12-19)

- **Model:** option A. msgid = the Spanish text in `data/`, msgctxt = a stable id `data:<file>:<path>:<field>`: `<file>` is the path under `data/` without `.json` (`items`, `regions/bosque`); `<path>` the keys and list ids from the root down to the entry, `.`-joined (a list entry with an `id` is that id, one without is its index); `<field>` the key, or `key.sub[.n]` inside a map. Examples: `data:items:items.agua_bendita:name`, `data:enemies:enemies.cadejo_negro.skills.aullido_de_medianoche:description`, `data:curios:curios.altar_roto.blind.0:text`, `data:heroes:heroes.campesino:class_names.f`, `data:regions/sotanos::name` (root). Without a catalog the Spanish shows as it is; a reordered id-less list (curio outcomes) changes its index ids, so those translations come back as fuzzy guesses (same msgid) on the next merge.
- **What is a text:** a string under one of `I18n.DATA_FIELDS` (`name`, `description`, `desc`, `text`, `title`, `label`, `fail_text`, `key_text`, `missing_text`, `boss_name`, `boss_label`, `intro`, `after`, `choice`, `hint`, `ready_text`, `key_name`, `encounter_text`, `date`, `epilogue_title`, `sealed_text`) or every string inside one of `I18n.DATA_MAPS` (`class_names`, `note_by`, `families`, `element_text`, `family_text`, `labels` (room labels), `bullets`, `level_names`); keys starting with `_` are skipped. `tools/extract_strings.py` has the same two lists (keep them in sync) and skips `sfx.json`, `perf_budget.json`, `regions.json`. That covers items, skills (heroes' and enemies', phases, councils, tiers), enemies and families, statuses and resist categories, classes, regions (names, bosses, hazards, room labels, roaming encounter), buildings and upgrades, hub activities, curios and traps (names, texts, choices, outcomes, buffs), town events, quirks, camp skills and meals, item sets, seasons, difficulties, Luz tiers, hints, the glossary, the story (chapters, letter, memories, mutations, portal, acts, endings).
- **Where it happens:** in the loaders, not at each screen. A module that caches a data file calls `I18n.keep(tree, path, tag)` once (DataLoader for GameState's heroes / skills / enemies / items / curios, and the domain caches: balance, camping, hints, hub activities, item sets, modifiers, quirks, resolve (progression), statuses, story, town events, traps, upgrades, ClassUnlocks' town names, the glossary): the tree is translated in place and remembered (one per path + tag), and `I18n.relocalize()` (Settings, on a language change) translates every remembered tree again from its Spanish. A one-off read (`ExpeditionLoader.load_region`, the hub's `town.json`, the glossary card's generated entries) calls `I18n.localize(tree, path)` (nothing to do in Spanish). So `GameState.get_item(id).name` and every log line built from it is already the shown language. `I18n.data(file, id, field, spanish)` looks one text up by hand.
- **Rule:** code never compares data text (it is the shown language). Copies made before a switch keep their language until rebuilt: a fight's enemies, a running expedition's map and room labels, buff names on heroes; a hero's saved `class_name` is refreshed by `GameState.refresh_class_names()` on a switch and from the template when a save loads.
- **Switching:** Ajustes → *Idioma*. The data caches, the class names and Godot's own scene text change at once; a screen or card built by code changes when it is opened again (the Ajustes card itself included), which the Idioma tooltip says.
- **Cost:** each catalog (~540 KB, 4,100 entries) loads in ~40 ms at start on the cloud CPU (es_CR + en ≈ 80 ms of the title's 3 s budget); walking a cached file is ~3 ms for the biggest (curios).
- **Left in Spanish only** (not data-driven, or not covered yet): hero personal names (`names_m` / `names_f`, on purpose); `town_events.json` `dd` notes (designer notes) and `hints.json` `triggers` (dev notes); status `letter` badges; the `{balance.path}` numbers are filled in after translating, so a translation must keep them; text that code builds by joining data names with code words (", ".join of names, `"%s — %s"`) translates per piece. `.tscn` text and code strings were P7-05a.

### Adding a language

1. `cp locale/messages.pot locale/<lang>.po` (e.g. `pt_BR.po`); set `"Language: <lang>\n"` in its header (and `Plural-Forms` if the language's plurals differ).
2. Translate `msgstr` (Poedit or any PO editor; keep `%d`/`%s`/`%+d`, `{balance.path}`, `[b]` markup and `\n`). For the rules, give `i18n:articles` and `i18n:contractions`. Anything left empty shows in Spanish.
3. Register it: add `"res://locale/<lang>.po"` to `internationalization/locale/translations` in `project.godot`, and `["<lang>", "<its own name>"]` to `Settings.LANGUAGES` (Ajustes lists only languages with a loaded catalog). The export already takes `locale/*.po`.
4. Run `python3 tools/extract_strings.py` after any text change: it rewrites the template and the identity `es_CR.po` and merges every other `locale/*.po` (translations kept, new entries empty, gone ones dropped, a text that only moved to another id comes back `#, fuzzy`; Godot ignores fuzzy entries).
5. `tests/test_i18n.gd` shows how to check a switch (`Settings.set_value("language", "<lang>")`).

- Tests: `tests/test_i18n.gd` (catalog loads, `tr()` / `I18n.t()` go through the server, the setting snaps and sets the locale, the Idioma row; P7-05b: the en stub switches the title menu, Ajustes and a data name live, missing entries fall back to Spanish, plurals, articles and tones keep the Spanish output).

### Translation tools (P9-90a, 2026-12-21)

- **`tools/check_translation.py`**: progress per file, then the broken translations. `--list` / `--todo <files> --out b.json` / `--merge b.json answers.txt` translate in numbered batches (doc 16 §1); `--merge x.json` takes `{key: translation}`. It only rewrites the entries it fills. `validate_data.py` runs its checks: a broken placeholder, `{balance.path}`, BBCode tag, title line or plural is an **error**; unfinished entries are one warning.
- **Look at it:** `tools/ui_audit.gd -- --lang en --shots <dir> --leftovers <file>` runs the whole audit in English and lists the texts that still read as Spanish (hero names are on it by design).
- **More rules a translator sets:** `i18n:percent` (`" %"`, English `"%"`; `I18n.percents()` on texts joined as number + "% daño": "+5 % daño" / "+5% damage") and `map_letter:<room type>` (the five map letters, which must differ from each other).
- `level_names` (resolve levels, `progression.json`) is in `DATA_MAPS`; town events name a class through `heroes.json`, not its id.

## Accessibility (P7-10, 2026-12-19)

- **Colour-blind safe:** nothing tells good from bad, or one kind from another, by colour alone (`TooltipCard.MARK_GOOD` ▲ / `MARK_BAD` ▼, `tone_mark(good)`):
  - status icons on the fighters: ▲ (good) / ▼ (bad) in the top-left corner (`battle_unit._make_status_icon`); camp buffs and curses get the same through their Chiva / Salado art; the enemy and hero info panel puts ▲/▼ before each effect name;
  - `TooltipCard.chip(text, color, size, mark)`: quirk chips (hero card, hero sheet, Clínica) carry ▲ / ▼ (`HeroCard.quirk_mark`); `bullet_list` and the Glosario's bullets use ▼ for a bad line instead of a red ◆;
  - map: each room type has a letter (P Pelea, T Trampa, C Curiosidad, F Fogata, J Jefe; `MapView.TYPE_LETTERS`, translated) on a chip of its colour in the room's corner and in the legend;
  - skill icons: a corner mark for the kind (× attack, + heal, ^ buff) on top of the background colour (`skill_icon._kind_mark`); a skill that heals PV and also relieves stress or boosts is half green, half blue, with both marks (`SkillIcon.kind_of`, P8-31);
  - fighters that can be picked: × over an enemy (and over the current target), + over an ally, ▼ under the keyboard cursor (`battle_unit.marker_text`), besides the red / green glow;
  - shop prices: ↓ cheaper / ↑ dearer than usual next to the green / red price (`shop_slot.gd`); status-badge letters are black or white by contrast (`Contrast.ink`).
- **Contrast:** `scripts/ui/contrast.gd` (WCAG 2: `ratio(fg, bg, base)` with alpha compositing, `readable`, `ink`). `tests/test_contrast.gd` checks the card and button text (`tooltip_card.gd`, `ui_theme.gd`), the focus ring, every chip hue in use (statuses, quirks, item kinds), status badges, skill-icon glyphs, the map legend and room letters, and every `[color=#…]` / log colour in `scripts/combat`, `expedition`, `hacienda`, `ui` against the bottom panel: body text ≥ 4.5:1, large text, disabled buttons and UI parts ≥ 3:1. The first run found two log reds (#aa4444 3.4:1, #cc4444 4.2:1), now #e06050 (5.5:1); everything else already passed (card TEXT 14:1, MUTED 7:1).
- **Keyboard** (`tests/test_keyboard.gd` plays the hub and a whole fight with `InputEventKey`s only):
  - everywhere: Tab / Shift-Tab move the focus, with a 3 px light-gold ring (`UiTheme.FOCUS`, `focus_box`; buttons, check boxes, sliders, fields); Godot shows it only for keyboard focus. Enter / Space press; Esc closes dialogs (Godot) and the hub's building window and pause card. The combat bar, the formation buttons and the shop tiles took no focus before; now they do;
  - town: the buildings are in the Tab order, left to right (`_chain_building_focus`); the focused one lights up with its plate ("Enter para entrar · Tab, el siguiente"); Enter / Space opens it and moves the focus to its first button (`first_focusable`); Esc closes it and gives the focus back to the building;
  - expedition (`expedition_screen._keyboard`, read in `_input` before the GUI so a focused button never takes the arrows): map: arrows walk (the gamepad: "Gamepad" below), 1–4 show that hero's card, M / I map and alforja; events: the first choice takes the focus (hidden until Tab), so Enter answers it; fight: 1–4 the skills, 5 Alforja, 6 Moverse, 7 Guardia, 8 Retirada, 9 Pasar (`BAR_KEYS`; each button shows its number in the corner and "Tecla: N" in its tooltip), ← / → change the target; picking a target: arrows or Tab move a cursor (▼, thicker glow), Enter / Space confirm, Esc cancels; Alforja: 1–9 use the item, Esc back. Glosario entry `teclado`.
  - the actions of a fight show a short card on hover (P8-30, `scripts/ui/detail_card.gd`), under the button, over the log. T, or a right click, turns the hovered or focused one into the whole card; `tests/test_action_cards.gd`, screenshots `tools/screens/action_cards_screenshot.gd`;
- **Reducir movimiento** (Ajustes → Combate, `Settings` key `reduced_motion`, default off): implies no shake (`Settings.shake_on()` is false; the "Sacudir" box greys out), no idle breathing (`Settings.idle_motion()`), combat motions and flashes run `REDUCED_MOTION_SPEED` (×2) faster on top of the combat speed (`battle_unit._fx_tween`), a softer hurt flash, and big damage numbers no longer pop in.
- **Portraits:** `data/perf_budget.json` imports `assets/portraits/*` with mipmaps (+0.3 MB imported), and `TooltipCard.small_picture(c)` (`TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`) draws them at 44–69 px without shimmer: `TooltipCard.picture`, the hub roster, the expedition hero card, the enemy info portrait, the victory screen. Enemy portraits (drawn at 118–180 px on the stage) are left without mipmaps.
- **Expedition stats:** "PV" on its own line, then "Estrés · Resolución"; `expedition_screen.stat_line` glues each stat to its number with no-break spaces, so a narrow column wraps between stats, never inside one.
- Screenshots: `tools/screens/a11y_screenshot.gd -- <out_dir>` (town and building focus, map letters, fight focus and target cursor, Ajustes).

## Gamepad (P9-81, 2026-12-22)

The whole game with a gamepad and nothing else. The bindings are in the input map of `project.godot` (`ui_accept` / `ui_cancel` got A and B; `pad_x`, `pad_y`, `pad_tab_prev/next` LB / RB, `pad_zone_prev/next` LT / RT, `pad_menu` Start, `pad_help` Select, `pad_tips` R3) and what they do, with the drawn button of each, in `scripts/ui/controls.gd`: Ajustes → "Controles" (`controls_card.gd`) is built from it. Glosario entry `mando`, hint `mando`.

- **`Gamepad`** (autoload, `scripts/autoload/gamepad.gd`) does everything a screen would otherwise need code for:
  - `active` and `device_changed(pad)`: the last device used. A stick counts from half its travel, the mouse from 2 px. `Gamepad.say(keys_text, pad_text)` picks a text; `Gamepad.badge(control, action)` draws a button on a control's corner while the pad is in use;
  - d-pad and left stick move the focus by position (`pad_nav.gd`), with repeat, in the game window and in every dialog (each `Window` gets a small listener when it enters the tree). Sliders change with left / right. It also stops on things that only have a hover card (a chip, a counter, a loot picture): the ring is drawn for them and they give the focus mode back when the mouse returns;
  - the focus is never lost: when its control goes (a page rebuilds, a dialog closes), after 2 frames the nearest control of the same kind takes it;
  - the focused control shows its hover card after 0.3 s (`focus_card.gd`: the control's own `_make_custom_tooltip`, or the shared card), in a window that takes no input, so it shows over dialogs. On a fight's action R3 goes short card → whole card → none (`Gamepad.tips_full`, P8-30); elsewhere it hides or shows it;
  - right stick: scrolls. LT / RT: a page in a long card, the next part of the screen elsewhere. A on a text field: the letters (`letter_grid.gd`), or the system's on-screen keyboard where Godot can open it (`DisplayServer.FEATURE_VIRTUAL_KEYBOARD`: phones and web, not Windows or Linux);
  - keys and the mouse never pass through it, so keyboard play is as it was (`test_keyboard`).
- **A screen with ways of its own** adds a node that extends `scripts/ui/pad_host.gd` (`hub_pad.gd`, `expedition_pad.gd`): which parts can take the focus, the LT / RT zones, where the focus starts, buttons with a special use, what the prompt bar says, and the choices of an item or an equipment slot (`item_menu.gd`: what dragging does). Without one the whole screen takes the focus.
- **A card with tabs** joins group `pad_tabs` and has `pad_tab(step)`; one with uses of its own for the buttons joins `pad_press` and has `pad_press(action) -> bool`; a card over the screen that is nobody's page joins `pad_extra` (the hints).
- Prompts: `prompt_bar.gd` (over the town's bottom bar, over the expedition's actions), drawn by `pad_glyph.gd`: letters in shapes in our own style, no logos, no symbol fonts.
- **Steam Deck** (P9-91, `docs/playtests/2026-12-22-p9-91-steam-deck.md`): with `SteamDeck=1` in the environment and no text size picked yet, `Settings` starts at 1.3. `tools/ui_audit.gd -- --size 1280x800 --pad [--lang en] [--min-cap 9]` audits the Deck's screen and prints how tall the letters come out.
- `tests/test_gamepad.gd` plays from the title through a week in town and an expedition with `InputEventJoypad*` only, and checks on every page and card that each button can be reached. Screenshots: `tools/screens/gamepad_screenshot.gd -- <out_dir> [text_scale] [WxH]`.

## Combat effects (P9-70)

`scripts/combat/combat_fx.gd` is a `Node2D` that the expedition screen puts between the fighters and the stage's text. It draws what the combat controller reports; it never waits, takes the mouse or changes a rule.

- **Data:** `data/combat_fx.json` (its `_doc` explains every key), checked by `tools/validate_fx.py`. Tables choose the effect: `elements`, `kinds` (hero attack / heal / buff, enemy physical / magical / allies), `hits` (a physical blow by skill, then hero class, then enemy family), `statuses` (with `_good` / `_bad` for new ones), `ticks`, `moments`. An effect is a colour and layers: `particles`, `glow`, `slash`, `bolt`.
- **Art:** none. `scripts/ui/fx_textures.gd` paints 12 small white textures the first time each is needed (1–35 ms each) and shares them.
- **Hooks:** one line each in `combat_controller.gd`, through `_fx(what, args)`: `cast`, `prime` (what the next impact is made of), `impact` (with the hurt motion), `support`, `status`, `prime_statuses`, `moment`. `_fx` does nothing in `instant` fights or without a layer, so the sims create no nodes.
- **Settings:** "Velocidad de combate" speeds effects up. "Reducir movimiento" replaces each one with a single dim glow that stands still and fades.
- **Cost:** at most 24 effects alive (the oldest goes first) and 80 particles each; each frees itself.
- **Camera (P9-71):** `scripts/combat/combat_camera.gd` zooms on a crit (either side), a hero falling to Al Borde and a phase change. The scenery grows toward the fighter, the fighter steps closer, the rest dims, and the fight waits for `in` + `hold` seconds (`camera` in `data/combat_fx.json`, 0.27–0.66 s at normal speed, divided by the combat speed). Then it eases back while the hurt motion plays. The fighter moves with a Control offset transform (not a zoom of the whole stage), so the top bar and the narration stay put, clicks follow the picture, and a fighter near an edge slides inward instead of leaving the screen. The controller asks for it with `await _moment(id, unit)`; "Reducir movimiento" and `instant` fights skip it. Screenshots: `tools/screens/camera_screenshot.gd`.
- **Looking at them:** `tools/screens/fx_screenshot.gd -- --out <dir> [--effects fuego,hielo] [--reduced]` writes contact sheets with three moments of each effect.

## Candlelight and weather (P9-72)

Look only: no rule, no sound, nothing saved. Data in `data/atmosphere.json`, checked by `tools/validate_fx.py` (every Luz tier, every region of `regions.json`, darker tiers must be darker). A new region needs its row.

- **Scenery** (`scripts/ui/atmosphere.gd`): one shader on `BgTexture` does the region's colour, two layers of drifting mist, light from the ground (Ruinas, Cañaverales, Portón) and the candle: a warm pool that flickers and closes in as the Luz drops, 5 looks plus a small shrink inside each tier, eased over 0.9 s. The candle stands with the party on the map and between both sides in a fight.
- **Fighters:** their pictures darken with the distance to the candle (`self_modulate`, never below `min_fighters`); names, bars, badges and panels don't.
- **Text:** behind the top bar and behind the names and the narration the shader caps how bright the scenery gets, so text there keeps 4.5:1 in every region at every tier. `tests/test_atmosphere.gd` checks it on the real pictures with a script copy of the formula (`shade()`): change both together.
- **Weather** (`scripts/ui/weather_layer.gd`): Sótanos dust and drips, Bosque drizzle and leaves, Cañaverales ash and a few embers, Pueblo rain and ripples, Ruinas embers and ash, Portón dark flakes and red sparks. One layer behind the fighters, a sparse one in front (`front`), under the hit effects.
- **Town** (`scripts/hacienda/town_weather.gd`): rain, ripples, mist and a cold tint while the *Temporada de lluvias* is the active season (`town.seasons`); nothing any other week.
- **"Reducir movimiento":** no particles, no flicker, still mist, light changes at once. The tiers and regions still look different. `tools/screens.gd` turns it on so its pictures can be compared.
- **Particles** come from `scripts/ui/fx_particles.gd`, shared with the combat effects. Screenshots: `tools/screens/atmosphere_screenshot.gd`.

## The changing town (P9-42)

Look only; doc 02 §1.1 has the design.

- **Rules** (`scripts/domain/town_growth.gd`): `state_of(building, levels, cleared)`, `needed(state, of)`, `decor(count)`, `progress_line` (the Mejoras tooltip). Everything is worked out from `building_levels` and `regions_cleared`; nothing is saved.
- **Drawing** (`scripts/hacienda/town_look.gd`, a child of the hub's `Town`): `setup` once the buildings exist, `layout(k)` on every resize, `refresh(window_open)` from `_refresh_town` and `close_building`. It swaps each building's texture (`TownBuilding.set_look`, a cross-fade in the building's own shader), lays shadow or light on the plaza (`GroundLight`, under the buildings; patches in `data/town_growth.json` `ground`) and owns `Decor` (`scripts/hacienda/town_decor.gd`), over the buildings and under the season's weather and tint, so rain and cold light fall on it too.
- **Clicks:** `set_look` never changes `_mask`: the clickable shape is always the repaired crop's. All crops of a building have the rect in `painted/layout.json` (`tools/validate_town.py` checks the sizes).
- **What was seen last** is a static in `town_look.gd` (week, slot, states, regions), so an expedition's clears fade in on the way back; loading a game shows the town as it is, without a word.
- **Cost:** only the crop in use is loaded (a hub holds one per building); the decor redraws 15 times a second while there is any, never with "Reducir movimiento".
- Screenshots of every state, mixed, hovered, in the rain and at the moment of buying: `tools/screens/town_states_screenshot.gd`. Tests: `tests/test_town_look.gd`.

## Builds (P8-01, 2026-12-19)

- **Build:** `tools/build.sh [--templates-dir DIR] [--only linux|windows|macos] [--godot PATH] [--no-smoke]` (Godot from `--godot`, `$GODOT` or `godot` on the PATH). It:
  - fetches the official export templates for the running Godot version (`Godot_v4.7.2-stable_export_templates.tpz`, 1.3 GB) unless they are already in DIR. Only the Linux and Windows x86_64 files and `macos.zip` are kept and the `.tpz` is deleted. DIR defaults to `~/.local/share/godot/export_templates/4.7.2.stable`, where Godot looks; any other DIR gets a symlink from there. Cloud agents use `<scratchpad>/godot_templates`. Never commit templates or builds;
  - imports the project (`*.import` files are not in git), writes the texture import settings from `data/perf_budget.json` `textures` into them (`tools/texture_import.py`, P7-06, doc 13 §7) and imports again what changed;
  - syncs the Windows `file_version` / `product_version` / `file_description` in `export_presets.cfg` from `application/config/version` (Windows wants four numbers: `0.7.0-beta` → `0.7.0.0`, and the full version goes in the description);
  - runs `--headless --export-release` for each preset into `build/<platform>/` (in `.gitignore`, with a `.gdignore` so the editor skips it). Logs go to `build/export_<platform>.log`;
  - runs the smoke check (below) on the build of the system it is on, and prints the sizes.
- **On GitHub (P8-09):** `.github/workflows/release.yml` runs it on every push to a `release/**` branch, starts the zipped `.exe` on a Windows machine and the `.app` on two Macs too, and leaves a draft release (doc 14 §2.7).
- **On Windows (P8-09):** run it in Git Bash with `--godot /c/Godot/Godot_v4.7.2-stable_win64.exe`; templates go to `%APPDATA%/Godot/export_templates/4.7.2.stable`. `.gitattributes` keeps `*.sh` with LF, or Git Bash can't run them.
- **Outputs** (0.7.0-beta, 2026-12-19). The `.pck` sits next to the binary (not embedded), so a hotfix that only changes data or scripts could ship just the `.pck`.

  | Preset | Files | Size |
  |---|---|---|
  | Windows Desktop (x86_64) | `build/windows/DarkestTico.exe` (104 MB) + `DarkestTico.pck` (35 MB) | 139 MB |
  | Linux (x86_64) | `build/linux/DarkestTico.x86_64` (70 MB) + `DarkestTico.pck` (35 MB) | 105 MB |

  P7-06 (2026-12-19) cut the `.pck` from 115 MB to 35 MB with texture import settings (lossy WebP for the opaque paintings, no unused mipmaps); the budget is `pck_mb` in `data/perf_budget.json`, checked with `tools/perf_probe.gd -- --pck build/linux/DarkestTico.pck`.

  The pack is 1,667 files: mostly the imported textures (752 `.ctex`/`.oggvorbisstr` under `.godot/imported`), then the scripts as binary tokens (`script_export_mode=2`) and the JSON data.
- **Filters** (`export_presets.cfg`, the same for each preset):
  - export: all resources;
  - `include_filter`: the non-resource files the game reads with `FileAccess`. These are `data/*.json`, `data/regions/*.json`, `assets/town/painted/layout.json` (the hub's painted-town rects) and `assets/audio/CREDITS.md` (the Créditos card). A new non-resource file read at runtime needs a line here. `smoke_check.gd`'s `FILE_CONSTS` lists the code constants that name these files, so a missing one fails the smoke run;
  - `exclude_filter`: `docs/*, tools/*, tests/*, build/*, assets/press/*, assets/icon.ico, .github/*, *.metadata.json, README.md, AGENTS.md, CLAUDE.md, CHANGELOG.md, *.bat`. Godot applies the exclude filter after the include filter, so a bare `*.md` would also drop `CREDITS.md`. The root `.md` files are listed by name instead. Non-resource `.md` and `.metadata.json` files never go in unless an include filter names them;
  - checked on the 0.7.0-beta pack: no `tools/`, `tests/` or `docs/` files, no `.metadata.json`, and `.md` only for `CREDITS.md`.
- **Smoke check:** `DarkestTico.x86_64 --headless -- --smoke`. `main.gd` adds `scripts/bootstrap/smoke_check.gd` to the root when it sees the flag. With `--smoke`, `SaveService.is_script_run()` is true, so the save and telemetry are off, and the check also sets `Settings.persist = false`. The player's files are never touched. It checks:
  - every data file named by the code constants and every region in `data/regions.json` is in the pack and parses;
  - the catalog party and the sound ids loaded;
  - the title screen comes up, then the town;
  - one Sótanos expedition plays to its end with a plain bot (shortest path to the boss, first usable event option, first usable skill, at time scale 20).

  It prints `SMOKE ok|FAIL …` lines and exits 0 or 1. It takes about 10 s. `tools/build.sh` also fails if the output has `SCRIPT ERROR`, `ERROR:` (except Godot's leak report at quit), "not found" or a failed load. It works in the editor too: `godot --headless --path . -- --smoke`.
- **Why `tests/smoke_expedition.gd` doesn't run on the build:** release export templates ignore `-s`. The exported game just opens the title screen. The `--smoke` bot is a short form of that test.
- **Windows:** exported in the cloud but not run there. The version resources and the icon are written natively, without rcedit: Godot 4.7 edits the exe's resources itself when `application/modify_resources` is on, also in a headless export on Linux (no rcedit path in the editor settings is needed; that was Godot ≤ 4.1). No code signing (SmartScreen will warn). The owner's smoke test on a real window is doc 14 §2.8.
- **Icon (P8-04):** `assets/icon.png` (256 px, `application/config/icon`: the window and taskbar icon, and the Linux build's) and `assets/icon.ico` (16–256 px, the Windows preset's `application/icon`), both cut from the Cadejo negro's portrait by `python3 tools/press_capsules.py --icon` (`--icon-src` / `--icon-box` to pick another crop); one `assets/icon.metadata.json` says where they came from. Godot takes the 16, 32, 48, 64, 128 and 256 px entries of the `.ico` (checked on a 0.7.0-beta export: all six in the exe, the 24 px one unused); a missing size fails the export with "Icon size … is missing". `assets/icon.ico` is in the exclude filter (the export reads it from the project, the game never loads it).
- **macOS (P8-12):** `build/macos/DarkestTico.zip` holds `Darkest Tico.app`, universal (Apple chip and Intel; the official templates only have that one). Godot signs it ad hoc by itself (`codesign/codesign=1`), also on Linux: Apple-chip Macs refuse to start a program with no signature at all. It is not notarized (that needs a paid Apple Developer account), so macOS blocks the first start and the player allows it in Ajustes del Sistema → Privacidad y seguridad; `tools/release_notes.py` prints the steps. A universal export needs `rendering/textures/vram_compression/import_etc2_astc` on; our pictures are not VRAM-compressed, so the pack does not grow. `tools/build.sh` syncs `short_version` / `version` (three numbers). Only a Mac can start it: `release.yml` unzips it like Finder, checks the signature and runs `-- --smoke` on `macos-latest` (Apple chip) and `macos-15-intel`, then plays it in a window and keeps pictures (`window-*` artifacts). The Apple-chip machine draws with Metal. The Intel one uses OpenGL (`--rendering-method gl_compatibility`): its virtual graphics card lacks `newIndirectArgumentEncoderWithLayout:`, so any Godot project, even an empty one, aborts in `vkCreateInstance` there. Vulkan on a real Intel Mac is therefore still to be tried by a person. Building needs Linux or Git Bash (macOS ships a bash too old for the script).
- **A data-only `.pck`:** not built. Godot can export a pack alone (`--export-pack "Linux" build/patch.pck`) or a patch pack against a base pack (preset `patches`, `--export-patch`). That could ship a P8-06 content patch (`data/*.json` only) without the 100 MB binaries. It would need the game to call `ProjectSettings.load_resource_pack()` at start, so it's worth doing only if patches through a store's delta updates turn out too big.

## QA (P7-08, 2026-12-19)

- **On GitHub** (P9-01, `.github/workflows/checks.yml`): every push and pull request runs the validator, `tools/test_telemetry_report.py` and the headless suite with a cached Godot 4.7.2 (`--timeout 900`: shared runners are slow). A failed run keeps the test logs as the `test-logs` artifact.
- **Default run** (`godot --headless --path . -s tests/run_tests.gd`, about 3 minutes): the smoke test (3 expeditions) and every `tests/test_*.gd`, each in its own process. A test fails on a non-zero exit or any `SCRIPT ERROR` in its output. **Time limit** (P1-24): each test process is killed after 300 s (`-- --timeout N`; the `--long` jobs get 1200 s) and reported as `TIMED OUT` with its last output lines, so a test that hangs (a scene that never loads) fails instead of hanging the run. The child runs through `tests/proc_runner.gd` (`OS.execute_with_pipe`, non-blocking, both pipes drained while polling, every 2 ms because on Windows each print waits for the read (P8-10); its output is also written to `user://qa/run_tests/<test>.log`). `tests/test_run_timeout.gd` proves it on `tests/fixtures/hang_forever.gd` and `quit_with_code.gd`.
- **Seeded:** every test gets `-- --seed N` (default 1). `SaveService` reads it in `-s` runs (`seed_from_args`, before the catalog party is drawn), so a run rolls the same dice every time and a failure replays. A failing test prints its replay line (`godot --headless --path . -s tests/test_x.gd -- --seed 1`). `-- --seed 42` runs the suite on another seed; `-- --seed random` picks one (to hunt for flaky tests). Without `--seed` a test run alone stays random.
- **The flaky `test_upgrades` (2026-12-19):** "…paid with colones and Fragmentos" failed about 1 run in 75. An earlier check handed out 60 random curio gifts (`random_equipment`), and that pool included infernal gear (P6-50: never given, only bought with Fragmentos). When the gift was the piece the Taller then sold, the alforja held two. Fixed in `GameState.apply_event_outcome` (curio gifts and the roaming bounty skip infernal gear) and the test checks it. Every other test that rolls dice (fights, shuffles, recruits, stock) is covered by the seeded run; `test_final_arc` also seeds its own shuffle.
- **UI smoke tests per screen** (`tests/test_screens_*.gd`, helpers in `tests/screens_lib.gd`): open a screen or dialog, press every button a player could press (`click_all`: shown, enabled, not on the deny list; a dialog a press opens gets its own buttons pressed, then it is closed; the page reopens if a press closed it), close it, and check `Performance` `OBJECT_ORPHAN_NODE_COUNT` is back to where it started. The deny list (`DENY`, `DENY_EXACT`, `DENY_NAMES`, meta `qa_skip`) keeps out Salir del juego, Abrir carpeta, Abrir página de reportes, Reportar problema / Guardar reporte (they quit, open the OS or write to the desktop) and the DEV menu.
  - `test_screens_title` (~2 s): title screen with and without campaigns (Continuar, Nueva campaña, the slot cards, Borrar and its confirm card), Ajustes (every control), Créditos, the crash card, the report-saved cards, the newer-save card, the ending screen (choose, back to the hacienda).
  - `test_screens_hub` (~50 s): Pulpería buy and sell (drop on the shop), EBAIS, Iglesia, Terminal hire, a Casa Comunal upgrade, then every building in `data/town.json` with every button pressed (the hacienda must change on the pages that sell or teach something), the provisions card (buy the full kit, Salir así), the pause card (Ajustes, Volver al título), the hero sheet, the Glosario, the Diario, three town-event cards.
  - `test_screens_expedition` (~3 s): alforja (an item used, every item pressed), a map move, a trap, a curio and a camp (choices pressed until the room clears, result cards on via `results_modal`), Retirada (`combat.retreat_chance` overridden to 1), a won fight to its battle card, the boss to "Fin de la expedición" and both victory-screen pages.
- **`--long`** (`tests/run_tests.gd -- --long`, about 3 more minutes): after the tests, a short crash soak (`tools/soak_campaigns.gd -- --sessions 2 --weeks 3`, log `user://qa/soak_long.jsonl`, ~1 min) and `tools/perf_probe.gd -- --skip-imports` (data/perf_budget.json, ~2 min; the imported-pictures check is left to `tools/build.sh`, since a checkout whose `.import` files the editor made fails it). `--only soak` / `--skip perf_probe` take their names. Run it before a release candidate and after big changes to the expedition screen, the hub or GameState's lifetime.
- **UI audit:** `tools/ui_audit.gd` (P7-04) now also covers the town-event card and the ending screen (both pages). It found the ending page taller than the screen at text size 1.3 ("Volver a la hacienda" off the bottom); the picture now shrinks to fit (`ending_screen._fit_picture`). On 2026-12-19 it reports the Ajustes card at 1.3 as 731 px tall (11 px more than the screen), since P7-10 added *Reducir movimiento*.
- **Screenshot regression set:**

  ```
  xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 -s tools/screens.gd -- [--out build/screens] [--only hub,fight]
  python3 tools/screens_diff.py build/screens_baseline build/screens [--diff-dir build/screens_diff] [--report <md>]
  ```

  `tools/screens.gd` writes 28 screens (title, Ajustes, Créditos, the town and its 9 pages, hero sheet, provisions, pause, Glosario, Diario, town event, map, alforja, trap, fight, enemy panel, battle card, both victory pages, both ending pages) plus `index.txt`, always from the same state: seed 1, catalog party, no hints, recruits drawn after the seed. About 30 s. The set is **not committed**: every PNG in git needs a `.metadata.json`, and a set per release would bloat the repo. `build/` is git-ignored.

  `tools/screens_diff.py` counts the pixels whose colour moved by more than `--tolerance` (24) and flags a screen past `--threshold` (0.5 %). Screens with fighters breathe (idle animations), so `fight`, `fight_enemy`, `battle_card`, `map` and `alforja` use `--loose-threshold` (2 %). Two runs of the same build: 0 % on still screens, up to 0.95 % on the fight screens. `--diff-dir` writes each changed screen dimmed with the changed pixels in magenta. It exits 1 when something changed, so a script can stop and ask for a look.

  **Before a release:** check out the last release tag, run `tools/screens.gd -- --out build/screens_baseline`, come back to the candidate, run it again into `build/screens`, then run `screens_diff.py --diff-dir build/screens_diff`. Look at every flagged screen. A change you meant goes in the release notes; one you didn't is a bug. Doc 14 §2 step 4.
