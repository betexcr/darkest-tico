# Economy and Progression Balance Spec

This spec defines currency loops, costs, reward scaling, and long-term pacing targets.

## 0) Where the numbers live (P1-06)

- `data/balance.json`, read through `scripts/domain/balance.gd`:
  - `combat`: hit band, crits, protection cap, Guard, miss stress
  - `crits`: crit stress
  - `death`: Al Borde death roll
  - `stress`: thresholds and caps
  - `afflictions`: Quebranto and Virtud chances and amounts
  - `enemies`: boss and elite HP, squad HP scale
  - `hub`: starting colones, sell rate, EBAIS (Iglesia Vieja / Cantina activity prices are in `data/hub_activities.json`)
  - `limits`: roster, inventory, recruits, graveyard
  - `light`
- Next to their system:
  - `items.json`: item prices
  - `progression.json`: resolve XP, difficulty, skill-rank costs
  - `statuses.json`: status durations and caps
  - `camp_skills.json`: camp, meals, ambush
  - `town_events.json`: event chance and effects
  - region JSONs: map generator, rewards, light decay
- `tools/validate_data.py` checks every balance key's type and range. It also fails on new numeric constants or numeric fallbacks in `scripts/domain/`.
- Tests can change a value for one check with `Balance.override` / `Balance.reset` (`tests/test_balance.gd`).

## 1) Currency Model

### 1.1 Colones (soft currency)

Primary use:
- Provisions
- Skill training
- Stress relief
- Trait treatment
- Basic upgrades

Primary sources:
- Mission completion rewards
- Gold stack loot nodes
- Sell duplicate trinkets

### 1.2 Reliquias del Abuelo (upgrade relics)

Primary use:
- Building upgrades in Hacienda
- District-style structures

Primary sources:
- Objective completion cache
- Curio outcomes
- Boss and elite drops

Built (P3-16, 2026-11-20): objective 1 / 2 / 3 by difficulty, elite or roaming mini-boss 25% for 1, three curios. Spent with colones on building upgrades (doc 02 §11, `data/upgrades.json`).

### 1.3 Fragmentos Infernales (hard progression)

Primary use:
- Late gear tiers
- Endgame rituals
- High-rank class mastery unlocks

Primary sources:
- High-risk map branches
- Regional apex bosses
- Portal event chains

Built (P6-05, 2026-11-29): a hacienda counter beside the colones and Reliquias (save v21). Sources: the region boss (the objective) gives 0 / 1 / 2 on Aprendiz / Veterano / Campeón (`progression.json difficulties[].fragmentos`), the roaming mini-boss 1 (`balance.json fragmentos.roaming_kill`), curios may give them (outcome `fragmentos`). Sinks: the Taller's rank 5 (2, `taller.top_rank_fragmentos`, instead of the Reliquia that stood in) and Maestría de Oficio's last level (rank cap 5, 1 on top of its Reliquias and colones; an upgrade level may list `fragmentos`). P6-50 adds two more sinks. The last level of seven tracks costs Fragmentos too (doc 02 §11). Late gear is 11 infernal pieces sold at the Taller and the Feria once *Fragua Infernal* / *Puesto de Medianoche* are bought (2 F a level). Each piece costs 1–2 F plus 1400–3000 ₡. The Ruinas Volcánicas (P6-13) and portal events add more. P6-52 (2026-12-19) raised the sources because the P6-51 campaigns never bought infernal gear: the region boss now gives 0 / 2 / 3 on Aprendiz / Veterano / Campeón and the roaming mini-boss 2 (Aprendiz stays at 0, so the early game is unchanged).

## 2) Expedition Reward Bands

## 2.1 Base Reward by Mission Length

Built in P9-10 as multipliers of the region's objective pay (doc 01 §5.2, `data/missions.json` `lengths`: `reward_mult`, `xp_mult`, `reliquias`, `item_pct`); Fragmentos come only from bosses.

Measured in P9-10e with the campaign bot, against the boss hunt of the same difficulty with the same kind of party ([playtests/2026-12-22-p9-10e.md](playtests/2026-12-22-p9-10e.md)). Net = colones found, paid and from selling the loot, less items spent and the EBAIS:

| Length | Net ₡ Aprendiz / Veterano / Campeón | Worth against the boss hunt (with Reliquias, Fragmentos and XP) | Cleared | Deaths per expedition |
|---|---:|---:|---:|---:|
| Boss hunt | 5,600 / 9,400 / 10,700 | 100% | 95 / 97 / 58% | 0.01 / 0.01 / 0.05 |
| Corta | 3,000 / 5,500 / 7,900 | 57 / 55 / 72% | 100 / 100 / 97% | 0.00 / 0.00 / 0.02 |
| Media | 3,600 / 7,200 / 10,100 | 77 / 74 / 93% | 99 / 99 / 92% | 0.01 / 0.00 / 0.04 |
| Larga | 5,500 / 10,400 / 13,300 | 112 / 102 / 119% | 97 / 96 / 78% | 0.04 / 0.05 / 0.15 |

P9-98 and P9-98b (2026-12-23) raised the enemies; on Campeón the encargos got a factor of their own (`difficulty_mods`, ×1.2) and not less pay. Today, with the parties that arrive ([playtests/2026-12-23-p9-98.md](playtests/2026-12-23-p9-98.md)), cleared · worth against the boss hunt:

| | Boss hunt | Corta | Media | Larga |
|---|---:|---:|---:|---:|
| Aprendiz | 87% | 96% · 56% | 95% · 82% | 82% · 97% |
| Veterano | 65% | 82% · 57% | 76% · 73% | 65% · 94% |
| Campeón | 63% | 91% · 62% | 86% · 82% | 74% · 101% |

What to keep when these numbers change: short ones safest and worst paid; long ones best paid and deadliest; and no mission taken every week may clearly beat hunting bosses over a campaign (today the best, long scouting, nets 5,200 ₡ a week against 5,900, and comes level once its Reliquias count).

The bands below are the first draft, kept for reference.

| Length | Colones | Reliquias | Fragmentos |
|---|---:|---:|---:|
| Short | 3,500-6,000 | 8-14 | 0-2 |
| Medium | 6,500-10,500 | 14-24 | 1-4 |
| Long | 11,000-18,000 | 24-40 | 3-8 |

## 2.2 Risk Modifier

- Low risk: `x0.85`
- Standard: `x1.00`
- High: `x1.25`
- Brutal: `x1.55`

## 2.3 Performance Modifier

- Perfect clear: `+25% total value`
- Objective clear: baseline
- Partial clear: `-35% total value`
- Mission fail: `-70% total value`, keep only extracted inventory

## 3) Core Cost Structure

## 3.1 Provisions

Per mission starting loadout target:
- Short: 1,200-2,200 colones (Sótanos, 2026-11-14: food and candles 1,050 ₡ for the short-run kit or 1,700 ₡ for the full-exploration kit, the rest for healing and stress items; see doc 01 §4.6)
- Medium: 2,200-3,600 colones
- Long: 3,600-5,400 colones

## 3.2 Stress Relief

- Tier 1 activity: 1,000 colones
- Tier 2 activity: 1,250 colones
- Tier 3 activity: 1,500 colones
- Veteran tier multiplier: `x1.4`
- Champion tier multiplier: `x1.8`
- Built (P3-14, 2026-11-20): by the hero's resolve tier (0–2 / 3–4 / 5–6), Iglesia, Cantina and EBAIS prices × `balance.json hub.tier_price_mult` [1.0, 1.4, 1.8]. The Iglesia/Cantina upgrades (P3-18: up to -30% price, +30% relief, +2 slots) bring it back down. Actual activity prices are in `data/hub_activities.json` (900–1,500 ₡).

## 3.3 Skill Training

- Unlock new skill: 1,000 base (built P3-17: `hub.skill_learn_cost` × resolve-tier price × *Plan de Formación*)
- Rank 2: 300
- Rank 3: 900
- Rank 4: 1,500
- Rank 5: 2,700

Training discount building line should reduce this up to 50% at cap. Built (P3-16): *Plan de Formación*, -15 / -30 / -50%; *Maestría de Oficio* starts the rank cap at 3 and raises it to 5 (doc 01 §6.3).

## 3.4 Equipment Upgrades

Weapon/armor costs per hero:
- Rank 1 -> 2: 900
- Rank 2 -> 3: 1,900
- Rank 3 -> 4: 3,400
- Rank 4 -> 5: 5,600 + 3 infernal fragments

Built (P3-05d, 2026-11-21) at 600 / 1,300 / 2,200 / 3,500 ₡ and 1 Reliquia del Abuelo for rank 5 (P6-05: 2 Fragmentos Infernales instead) (`balance.json` `taller.*`): the prices above would have cost about a week's income per rank next to skill ranks (300–2,700). Cap and discount come from the Taller's tracks (doc 02 §5).

## 3.5 Trait and Disease Treatment

- Negative trait remove: 1,500 / 2,100 / 2,700 (tiered by resolve)
- Locked negative remove: 5,000 / 7,000 / 9,000
- Positive trait lock/remove: 7,500 / 10,500 / 13,500
- Disease cure: 750 / 1,050 / 1,350

## 3.6 Measured (P5-02, 2026-11-17)

The first balance pass against these targets is in doc 09 §6: 71% success, ~1 Quebranto/Virtud per mission, weekly money in ≈ out, deaths 0.52 per mission (above target; P2-11).

Balance pass #1 (P6-52, 2026-12-19, [docs/playtests/2026-12-19-p6-52.md](playtests/2026-12-19-p6-52.md)) after the full campaign existed:
- Region scaling (`progression.json region_scaling`): enemy PV +15%, damage +9% and enemy stress +10% per region level (was +11% / +6% / none), so Bosque, Pueblo Fantasma, Ruinas and the Portón stop being easier than the Sótanos for a party at their level. Aprendiz enemy stress ×0.8 (was 0.95) for fresh recruits in the Sótanos. A difficulty may carry its own `region_scaling` (none set: a steeper Aprendiz, 0.2 / 0.13 / 0.12, made the bot clear 64% and miss the finale in one campaign of three; left for P7-07).
- Veterano enemies ×1.2 PV / ×1.12 damage (was 1.1 / 1.06; ×1.3 / ×1.2 was tried and the bot cleared 3 of 19 Veterano runs); `min_level_cap` 5, so Veterano in the Ruinas asks for level 5 (owner 2026-12-19). Campeón enemies scale as region level 1 at least (`min_enemy_region_level`), so Campeón in the Sótanos is not a walk.
- Campeón bosses: the Campanera and the Segua summon on Campeón, the Mayordomo gets +25 protection and a second phase.
- A week at home (a hero not sent out) brings back half the PV as well as the stress (`balance.json hub.idle_hp_relief_pct` 50): a broke hacienda that can't pay the EBAIS no longer sends heroes out at 1 PV and spirals.

Balance pass #2 (P7-07, 2026-12-21, [docs/playtests/2026-12-21-p7-07.md](playtests/2026-12-21-p7-07.md)) re-measured P6-52 on 10 seeds. Six seeds of P6-52's own data and bot gave Aprendiz 75% and Veterano 38%, not 96% and 100%: three seeds were too few. Changes:
- `max_level_cap` (Aprendiz 4, Veterano 5): in the Pueblo Fantasma, the Ruinas and the Portón a level-5 hero plays Veterano and a level-6 hero Campeón. The step up is forced in every region, so Campeón is reached everywhere.
- A region file may carry `difficulty_mods` (per-tier enemy PV / damage / stress factors for that region only): Pueblo Fantasma Aprendiz ×1.2 / ×1.1 / ×1.1 and Portón Aprendiz ×1.1, the two Aprendiz rows above the band; Portón Campeón ×0.85 / ×0.85 / ×0.9, where Campeón and region level 4 stacked to 27–33% in the chain sim (now 59–67%); Bosque Veterano stress ×0.85, where parties fled before the boss on the stress of the whole route (Bosque-only bot campaigns: 0 of 22 → 10 of 28).
- Veterano stays ×1.2 / ×1.12: on 10 seeds the bot clears it below its band, never above it.
- Class parity: every class within ±8 points of the median in the chain sim except the Médica Josefina as the only healer in Campeón (an owner decision, see the report). Derrape from position 2 at 4–8, Llave de Cruz 4–7, the Artesano's Mazazo 4–7 / 25% stun and Brochazo 2–4, the Médica's Triage 10–14, Desfibrilar 5–8 / 12 relief, Antibiótico 3–5, Suero oral 2–4 / 4.
- The campaign bot plays more like a player with a full cuadrilla: it keeps 8 heroes (§4), rotates them (§8), hires the class it has fewest of, upgrades worn gear and keeps 2 000 ₡.

Balance pass #3 (P9-98, 2026-12-23, [docs/playtests/2026-12-23-p9-98.md](playtests/2026-12-23-p9-98.md)) after all of P9: only the enemy side moved. Veterano enemies ×1.73 PV / ×1.5 damage / ×1.72 stress (were 1.2 / 1.12 / 1.3), Campeón ×2.15 / ×1.78 / ×2.03 (were 1.65 / 1.44 / 1.65), and every region has its own small factors (doc 05 §4). Pay, prices and paths are untouched. P9-98b: encargos on Campeón have ×1.2 enemies on top (§2.1).

## 4) Attrition and Recovery Targets

- On average successful mission should produce:
  - 1 hero needing stress care
  - 1 hero needing medical/trait attention every 2 missions
  - 1 death every 5-8 medium/high-risk missions
- Reserve roster target:
  - At least 8 mission-ready heroes by midgame
  - 12+ by late game

## 5) Weekly Cashflow Expectations

## 5.1 Early Game (weeks 1-12)

- Expected inflow: 5,000-10,000 per week.
- Expected outflow: 4,500-9,500 per week.
- Goal: mild pressure, not bankruptcy spiral.

## 5.2 Midgame (weeks 13-35)

- Expected inflow: 11,000-24,000 per week.
- Expected outflow: 10,000-22,000 per week.
- Goal: maintain meaningful tradeoffs between building and roster maintenance.

## 5.3 Endgame (week 36+)

- Expected inflow: 22,000-42,000 per week.
- Expected outflow: 21,000-45,000 per week.
- Goal: force strategic spending and risk-taking for infernal progression.

## 6) Sink/Faucet Controls

### Faucets

- Mission completion bundles
- Curio jackpot outcomes
- Sell value from excess trinkets
- Event bonuses

### Sinks

- Stress and treatment spending
- Gear and skill investment
- Provisioning and utility item replenishment
- High-tier ritual unlock fees

Balancing policy:
- If average wallet growth > 20% over 5 weeks, increase sink pressure 8-12%.
- If bankruptcy events spike > 30% of campaigns, reduce provisioning and treatment costs 10%.

## 7) Progression Gates

- Region unlocks tied to:
  - Story beats
  - Hacienda upgrade thresholds
  - Boss clear flags
- Class unlocks tied to:
  - Quest chains and building levels
- Late power gates require both:
  - Colones (operational readiness)
  - Fragmentos Infernales (capstone progression)

## 8) Anti-Snowball Design

- Diminishing returns on repeated low-risk farming.
- Market inflation event can spike trinket/provision costs temporarily.
- Hero downtime constraints prevent one-core-team steamroll.
- Death of over-invested heroes should hurt but not delete campaign viability.

## 9) Live-ops levers (P8-06)

Two data-only levers for the post-launch cadence (doc 06 §5). Both are in place as of 2026-12-19. P7-07 (2026-12-21) checked the example numbers against a whole campaign and left them as they are (the report, "Economy"): the Difuntos Reliquia adds about 3–4% of all upgrade costs over its 4 weeks, and the set bonus is about one ordinary accessory.

- **Seasons (event modifiers)**, `data/modifiers.json`, rules in `scripts/domain/modifiers.gd`. A season holds for whole campaign weeks and can move the economy: shop prices by category (`price_pct`, the town-event categories), colones found (`loot_pct`), enemy drop chance (`drop_pct`), town-event gold (`event_gold_pct`), Reliquias per grant (`reliquias_bonus`), and the risk side: Luz drain (`light_decay_pct`), stress (`stress_pct`), enemy PV by family (`enemy_hp_pct`). It stacks with the week's town event (a price change adds to the event's %; multipliers multiply). Since P9-03 (2026-12-21) the three are **on, in rotation**: nothing before week 9, then 4 weeks of *Temporada de lluvias*, 4 normal, 4 of *Feria de la calle*, 4 normal, 4 of *Mes de los difuntos*, 4 normal, and again. The baseline numbers in this doc are for normal weeks; the bot runs with and without seasons are in `docs/playtests/2026-12-21-p9-items.md`. A season that is added or changed in a patch needs a `tools/sim_combat.gd` / `tools/playtest_campaign.gd` before/after (doc 14 §6.6).
  - *Temporada de lluvias*: Luz drain +20%, drops +15% (more risk, more loot).
  - *Feria de la calle*: Feria Nocturna −20%, town-event gold +50% (a faucet week).
  - *Mes de los difuntos*: espantos +5% PV (8 before P9-98), +1 Reliquia per grant, +5% stress (a Reliquias week with a price). P9-03 halved it from +15% / +10%, which took the Pueblo Fantasma at Campeón from 70% to 40%.
- **Trinket sets**, `data/item_sets.json` + `set` on accessories in `data/items.json`, rules in `scripts/domain/item_sets.gd`. Two different pieces worn by one hero add the set bonus on top of each piece's own. A set adds a reason to buy a second accessory at the Feria instead of the strongest single one, so its bonus should stay around one ordinary accessory's worth. The first set, *Atuendo de sabanero* (Faja de sabanero + Pañuelo rojo de sabanero, 950 ₡ together), adds +1 Velocidad, +2 Precisión and +10% Resist. Atarantado; it is live in the base game.
  - **Eight sets (P9-50, 2026-12-21)**, each two ordinary Feria accessories aimed at a role. A full set takes both accessory slots, so it has to be worth it for that role without beating the best two singles for everyone (sim: `docs/playtests/2026-12-21-p9-items.md`).

    | Set | Pieces | Bonus | For |
    |---|---|---|---|
    | Atuendo de sabanero | Faja de sabanero + Pañuelo rojo de sabanero | +1 Velocidad, +2 Precisión, +10% Resist. Atarantado | fast front hero |
    | Contra el mal de ojo | Pulsera de azabache + Ojo de venado | +2 Esquiva, +5% Resist. estrés, +10% Resist. Susto | anyone facing curses and debuffs |
    | La herencia de la abuela | Pañuelo de la abuela + Anillo de la abuela | +3 PV, +5% Resist. Golpe de gracia | survival |
    | Promesa de romero | Medalla de la romería + *Tenis de romero* | +10% Resist. estrés, +2 PV | healers and support on long routes |
    | Lagartero del Tárcoles | Collar de dientes de lagarto + *Foco de carburo* | +2 Crítico, +1 Precisión | damage dealers |
    | Domingo de estadio | Gorra de la Sele + *Radio de transistores* | +1 Velocidad, +1 Daño | openers |
    | Cogida de café | Chonete + *Canasto de coger café* | +3 PV, +3% Protección | front line |
    | Turno de la noche | Silbato de guachimán + *Llavero de guachimán* | +4% Protección, +5% Resist. estrés, +10% Resist. Atarantado | tank |

    The five pieces in italics are new (450–550 ₡). Next to the better of two ordinary pairs on the same hero, a set measured from 5 points worse to 4 better (1 worse on average), so buying the second piece is a choice, not an upgrade everyone needs.

## 10) Otra vuelta: new game+ (P9-12a)

Once any campaign has been won, the title screen and the ending page offer **Otra vuelta…**: a new campaign in an empty slot, with **cláusulas** the notaries add to the abuelo's contract. The player signs them one by one, from none to all; each has a level, and the sum is that campaign's **Condena** (20 at most). They hold until the campaign ends and cannot be changed.

- **Nothing comes along but the records.** No hero, colón, item or upgrade; the reward is the Condena itself, kept with the ending in `Records` (`wins`) and shown on the card ("best so far"), the slot card, the hub and the ending page.
- **Signing none is allowed**: a plain new campaign. The difficulty is the player's to compose, and nothing else in the game asks for a Condena.
- **With the three slots taken** the card says so and sends the player to the slots. It never deletes a campaign.
- They are *cláusulas*, never *maldiciones*: that word is the cursed trinkets' (the validator checks).

| Cláusula | Level | Effect |
|---|---|---|
| Candelas racionadas | 1 | Luz spent +25% |
| Cuartos clausurados | 1 | 6 beds fewer |
| Viático recortado | 2 | hunger 1 move earlier |
| Precio de turista | 2 | every shop and service +25% |
| Doble diezmo | 2 | colones found and mission pay −15% |
| Reliquias en custodia | 2 | Reliquias −35% |
| Notificación nocturna | 2 | expedition stress +15% |
| Vigencia prolongada | 2 | every enemy +15% PV |
| Cobro por la fuerza | 3 | every enemy +15% damage |
| Sin apelación | 3 | Golpe de gracia −15% |

Data: `data/clauses.json`; rules: `scripts/domain/clauses.gd`. The effects multiply with the season (§9) and the town event, and are read where those already are. The advised provisions grow with *Candelas racionadas* and *Viático recortado*, so the advice stays right. El Pozo sin Fondo (doc 05 §6) feels them too, and its mark notes the Condena it was made with.

Measured with the campaign bot: `docs/playtests/2026-12-22-p9-after.md`.
