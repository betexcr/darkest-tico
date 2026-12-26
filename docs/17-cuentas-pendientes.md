# 17 — Cuentas pendientes: settling ghosts instead of only killing them

**Status: the Sótanos prototype (section 3) is built on `betomm/cuentas-pendientes` and is in no release (2026-12-26).** The owner said yes to it that day: it becomes 0.9.0 if the playtest of section 7 convinces them. Sections 4 to 6 are outlines, nothing of them is built. Section 3.8 lists where the build differs from the first plan; the other texts of section 3 are already up to date. Tasks: [12-phase-plan.md](12-phase-plan.md), phase P10.

## 1. The idea

> In Darkest Dungeon you purge your ancestor's sins. Here you are the heir, the monsters are his creditors, and they are right.

The story already says this: nearly every resident, class story and ghost is about something the abuelo never paid. The fights don't. A player meets a peón who died owing the hacienda's own shop, and the only thing to do is hit him until he falls, as in Darkest Dungeon.

Three linked changes move that idea from the texts into the rules:

1. **Settle ghosts as well as kill them** (section 3). This is the prototype.
2. **A notary at the death roll** (section 4). Only if the prototype works.
3. **The party's own dead come back as creditors** (section 5). Only if the prototype works.

### What stays and what stops

- **Stays:** the party of four, positions, Luz, stress, the town, the regions, the classes, the building upgrades. All bestias, culto and infernales are still fought to the death (40 of the 69 enemies). Espantos and penados (29) can in time be settled.
- **Stops for now:** new regions, classes, statuses and features copied from Darkest Dungeon. They make the game bigger, not different.

### What it must not become

- A "good" button. Settling must cost something the player feels, and killing must stay a sensible choice.
- A puzzle solved once. The answer to each ghost gets known, so the interest has to come from the rest of the squad: whom to protect, whom to hit, who loses two turns.
- A sermon. Doc 08 applies: ghosts have motive and dignity, and the jokes aim at whoever wrote the ledger.

## 2. What the numbers say today

**Measured again with the real rules in P10-06: [playtests/2026-12-26-p10-06.md](playtests/2026-12-26-p10-06.md).** What follows is the estimate the prototype was decided on.

Measured on 2026-12-26 with a throwaway script on top of `tools/sim_combat.gd` (real controller, bot heroes, first region). The bot settles every ghost it can, never saves up, and the script does not model debts that come back or the drops that settling gives up.

**First try: one turn to listen, a second hero can settle at once, 4 stress, everyone calms by 3.** Level 0 party, Aprendiz, 1,000 fights a row. Settling was better at everything, so nobody would ever kill:

| Fight | Hero turns: kill → settle | PV lost | Stress |
|---|---|---|---|
| Peón + Mandador + Susurro | 13.7 → 10.9 | 17% → 11% | +29 → +20 |
| Sombra (elite) + 2 | 19.5 → 11.2 | 27% → 19% | +29 → +11 |
| Mayordomo + 2 servants | 20.8 → 13.1 | 26% → 21% | +29 → +7 |

**Second try, the rule in section 3: the same hero spends two turns, it breaks if the ghost is hurt, 8 stress, nobody calms.** Aprendiz, 150 fights a row:

| Fight | Hero turns: kill → settle | PV lost | Stress | Colones |
|---|---|---|---|---|
| Peón + Mandador + Susurro | 13.6 → 10.5 | 17% → 13% | +27 → +31 | 54 |
| Peón + Vigía + Monaguillo | 17.3 → 12.1 | 27% → 18% | +31 → +34 | 134 |
| Espanto + Duende + Susurro | 12.8 → 12.4 | 15% → 15% | +30 → +37 | 0 |
| Sombra (elite) + 2 | 20.0 → 16.3 | 27% → 28% | +31 → +42 | 142 |
| Mayordomo + 2 servants | 20.5 → 17.6 | 25% → 29% | +30 → +39 | 232 |

At Campeón (level 6, rank 5 skills, best gear, paths; three fights, elite and boss in a row, nothing healed; 500 chains each):

| Policy | Chains cleared |
|---|---|
| Kill everything | 92% |
| Settle, 8 stress, no calm | 87% |
| Settle, 6 stress, no calm | 86% |
| Settle, 4 stress, calm by 3 | 83% |

Each figure is good to about ±3 points, so the three settling rows can't be told apart. What this tells us:

- Two turns is the right order of cost. Killing a ghost in a squad takes 3 to 5 hero turns that hurt it.
- In the first region settling is still faster and hurts less. It pays in stress and colones. That is acceptable for a first meeting, but the prototype has to show that players still kill sometimes.
- At Campeón settling is the riskier way, because two turns without damage matter there. The stress number is not what decides it.
- Settling everything cost about 410 colones per chain, against about 2,600 base pay for the same five fights: 16%.

## 3. Change 1 in detail: the Sótanos prototype

### 3.1 What the player does

A ghost with an open account carries a small ledger badge. While one is alive, the action bar shows one more button. Its text depends on the target:

1. **Escuchar.** The hero spends the turn and gains 8 stress. The ghost says what it wants, and that stays written down for the rest of the campaign. The ghost keeps fighting meanwhile.
2. **Saldar.** On **the same hero's next turn**, if nobody has hurt the ghost since and what it wants is there, the hero pays and the ghost leaves the fight.

Rules:

- **Hearing it holds until something breaks it**: the same hero may settle on any later turn, not only the next one. A second hero can't take over a ghost that is being heard.
- **Any PV the ghost loses breaks it**, including bleeding, poison, burns, ripostes and attacks on several enemies. Listening then has to start again. The target marker says "Lo están escuchando", so nobody breaks it by accident.
- If the listener dies or falls Al Borde, it breaks. If the listener is stunned, it waits for their next turn.
- Any hero, from any position, unless the ghost asks for a position. Not a hero who is Al Borde. Two ghosts can be heard at once by two heroes.
- **No dice.** The button shows the whole price and, when it can't be used, what is missing. This keeps the owner's rule that costs are on the button.
- **Killing always works**, exactly as today. No ghost ever needs to be settled to win, so no fight can stall; the stress of dragging fights applies as always.
- Once heard, a kind's wish is known. Listening is still needed each time: it is the price, not a puzzle.

### 3.2 The four ghosts and the servant

| Ghost | Says (draft) | Wants | Price | Quicker way |
|---|---|---|---|---|
| **Espanto del Sótano** | "¿Y ustedes saben cómo me llamo yo?" | His name, found on the map (known for good from then on) | 6 stress to the hero who says it | — |
| **Peón penado** | "Debo una cobija, dos candelas y la cadena. La cadena también me la cobraron." | His account closed | 120 colones | With the Mandador's ledger: one turn, free, and **every** peón in the fight leaves |
| **Sombra de cuadrilla** (elite) | "¿Ya podemos subir?" | Someone who holds the light until they are out | 10 Luz; the hero stands in position 1 from listening to settling, with Luz 51 or more (Tenue or better) | — |
| **Sirviente ahogado** | "Aquí está la botella, patrón." | Somebody to take it | The hero drinks: poison, 2 PV for 3 turns | After one was heard in this fight, the others take one turn. **Not at Campeón**, where he calls more of them (3.8) |
| **El Mayordomo Hundido** (boss) | "¿Se les ofrece algo más?" | To be dismissed properly: "Nada más, don. Puede retirarse." | 400 colones, his *liquidación* | None. He must be at a third of his PV or less, with no servant alive and **none killed in this fight** |

The Mandador en pena is not settled in the prototype. He keeps the books: he has to be beaten, and when he falls the party has his **ledger** until the expedition ends. That makes the authored squad *peón, Mandador, Susurro* the lesson of the whole mechanic: leave the peón alone, reach the man behind him, then free the peón.

So each ghost asks for a different thing from the fight:

- Espanto: explore before fighting.
- Peón: pick the right target.
- Sombra: hold a position and keep the light.
- Sirviente: pay with a hero's health.
- Mayordomo: hold back in a boss fight, against servants he keeps calling.

### 3.3 Names and the ledger on the map

- Four curios of the Sótanos can give a **name**, whatever else they do: `libreta_de_deudas`, `retrato_del_abuelo`, `procesion_de_animas`, `caja_abuelo`. Each one resolved gives one name that is still missing, of a ghost on this map if there is one. Half the maps with a nameless ghost are sure to have one (`accounts.name_map_share`), and more have one by chance.
- `libreta_de_deudas` also gives the Mandador's ledger when it is opened.
- With no name, the Espanto can still be heard. *Saldar* stays grey with "Nadie sabe cómo se llama. En algún cuarto alguien lo tuvo que anotar.", which tells the player to look on the map.

### 3.4 Accounts: why it matters after the fight

The Sótanos have a short list of people, not an endless supply:

| Kind | People in the prototype (draft names, none used by heroes) |
|---|---|
| Espanto | Práxedes Mena, Casimiro Rojas |
| Peón penado | Nolasco, Hermógenes, Crisanto |
| Sombra de cuadrilla | La cuadrilla del 1911 |
| Mayordomo | himself, in three payments: one per difficulty |

- **Settled:** that person is gone for the rest of the campaign. When all of a kind are settled, that kind no longer appears in the region; rats, bats and the cult take its place. The bots met about 0.9 peones and 0.4 espantos per expedition, so three peones is about four expeditions.
- **Killed:** the account stays open and **earns interest**. That person comes back with +4% PV and damage for each time they were killed, up to +20% (the Mayordomo earns none: 3.8). The enemy card says so: "Ya lo mataron antes: vuelve con intereses, +8% de PV y de daño."
- **Neither:** a ghost left behind in a retreat stays as it was. One that was settled before the retreat doesn't come back to that room.
- A new page in the Archivo Familiar, **Cuentas**, lists every person met, what they want, and whether it is paid. This is the campaign's visible progress on the idea.

The people are shown by their own name once they were heard (and the espantos once named). Each turns up at most once per expedition.

### 3.5 Rewards

| | Kill | Settle |
|---|---|---|
| The room's colones, resolve XP, objective | yes | the same |
| The enemy's own drop roll | yes | no |
| Elite Reliquia roll, boss rewards, story memory, region cleared | yes | the same |
| Bestiario | counts as a kill | counts as a kill, and listening opens the lore line at once |
| The account | stays open, with interest | closed |

A settled elite, boss or hunted prey must count as beaten everywhere. Otherwise settling would lock players out of the campaign.

### 3.6 On screen

- Badge, button and card use parts that exist: `intent_badge.gd`, `_bar_button`, `set_brief`, `tooltip_card.gd`.
- It would be the tenth icon in the action row. The row already shrinks its icons past nine; check that ten fit at 1280×800 and at text size 1.3. Hotkey `0`: `_digit()` returns 0 for "no digit" today, so it needs its own case.
- A settled ghost **does not play the death animation**. Its picture fades upward and its line stays on screen for a moment. This is the moment the whole prototype is for, so it gets a pause like the crits have.
- The log says who left and what was paid. When the last enemy was settled, the victory line is not "Cae el último enemigo".
- One hint the first time a ghost with an account appears, and one Glosario entry, *Saldar cuentas*.
- Current portraits, no new art.

### 3.7 How to build it

**Data.** A new `data/accounts.json`, so `enemies.json` keeps its shape and other regions are untouched:

```json
{
  "kinds": {
    "peon_penado": {
      "text": "Debo una cobija, dos candelas y la cadena. La cadena también me la cobraron.",
      "hint": "Que le cierren la cuenta: pagándola, o con la libreta del mandador.",
      "after": "…",
      "price": { "colones": 120 },
      "shortcut": { "when": "ledger", "free": true, "all_of_kind": true }
    },
    "sombra_cuadrilla": { "needs": { "position": 1, "light_min": 51 }, "price": { "light": 10 } }
  },
  "regions": { "sotanos": { "peon_penado": ["Nolasco", "Hermógenes", "Crisanto"] } },
  "ledger_from": ["mandador_en_pena"]
}
```

- `needs`: `name`, `position`, `light_min`, `hp_max_pct`, `none_alive`, `none_killed`.
- `price`: `stress`, `colones`, `light`, `applies`.
- A kind works only in a region that lists it.
- Numbers shared by all ghosts go in `balance.json` `accounts.*`: listening stress, interest per kill, its cap, share of maps with a name.

**Rules.** `scripts/domain/accounts.gd`, pure, built like `telegraph.gd`: `option` (what this hero can do, its price and what is missing, as text), `hurt`, `has_shortcut`, `leaving`, `interest`, `open_people`, `tally`. Fight state lives on the enemy as `_listener` and `_heard`; clones and summons must not copy it.

**Combat controller.**

- Two public actions, `listen(enemy)` and `settle(enemy)`, that end the turn like `use_item`.
- One check in `_apply_damage_to_enemy` breaks listening. Damage over time goes through it too, or needs the same check.
- To leave, the ghost sets `dead`, `fled` and a new `settled` flag, as `_objective_fallen()` does for enemies that give up. `_check_end()` then works unchanged.
- `fled` also means "got away" in some places. These need `settled` handled apart: the roaming check and the achievements facts in `expedition_screen.gd`, `finish_roaming` in `mission_state.gd` (the hunted prey), and the counters in `tools/playtest_campaign.gd`. `roll_drops` is already right.

**Who appears.** `build_combat_context_for_node` gives each ghost a person with an open account, with `Dice`. If a squad has more ghosts than people left, the extra ones are replaced from the rest of the pool. Authored squads with a closed kind are skipped.

**Saves.**

- `GameState.records.accounts`: per region and person, `heard`, `settled`, `kills`. A new key, so it starts **v26**, and `tests/fixtures/save_v25.json` has to be made first.
- The names found are in `records.accounts` too. The ledger and who is already on this map (`mission_accounts`) go in `RUN_VARS` of `run_state.gd`. A fight always resumes from its start, so nothing inside a fight is saved.

**Bots.** `tools/sim_policy.gd` needs three policies: `kill`, `settle` (every ghost it can) and `mixed` (settles when nobody is in danger and the price is under a share of the purse). Without them every balance tool only measures killing.

**Tests.** `tests/test_accounts.gd`: each ghost settled and refused for each missing thing; listening broken by a hit, bleeding and a fallen listener; the last enemy settled wins the fight; a settled boss clears the region; a settled prey completes its mission; retreat; interest and its cap; a closed kind never appears; clones carry nothing. Plus `test_resume`, `test_save_migration`, gamepad and UI audit lines.

**Validator.** Every kind and person in `accounts.json` exists, no person shares a hero's name, `needs` and `price` use known keys, and each region keeps enough of its pool when every kind is closed.

### 3.8 What changed while building it

- **A hunt is a hunt.** The roaming prey (*La Sombra Cobradora*: "No aceptan abonos") and the enemies a class story names have no account. A night ambush does. So no encargo can be met by settling, and nothing there had to learn about `settled`.
- **The poison of the servant's bottle can't be resisted.** It is a price.
- **The Mayordomo earns no interest.** At Campeón, everyone killed five times (+20%) took the kill bots from 85% to 74% of chains cleared, and all of it was his fight; the other ghosts at +20% made no difference that could be measured.
- **At Campeón every servant has to be heard.** With the one-turn shortcut, bots that settle cleared 80% of Campeón hunts in the Sótanos and bots that kill 57%. Six rules were tried ([report](playtests/2026-12-26-p10-06.md)).
- **A settled boss** can be settled again for free on a difficulty he was already paid on, and keeps coming back until he was paid on all three.
- **What a settled ghost leaves in the room:** its place stays empty after a retreat, and nobody inherits the PV of an elite who left.

**Not in a release.** Build it on its own branch. The beta releases keep going from the current one until the playtest says yes.

## 4. Change 2 (outline): the notary at the death roll

When a hero Al Borde is hit, today a die decides. Instead, a notary appears and offers a choice:

- **Let it roll**, as now.
- **Sign.** The hero lives, and the hacienda gets a clause: a small permanent rule such as less Luz, dearer services or stronger interest.

The final boss, *El Pacto del Abuelo*, is built from the clauses signed. The player ends the campaign fighting the exact deal they made, one signature at a time, as the abuelo did.

What is there: ten clauses in `data/clauses.json` with their rules, the notaries as bosses, the three endings (*firmar*, *romper*, *cerrar*), and one shared place where a hero's death is decided, `scripts/domain/hero_damage.gd`.

Still open:

- The ten clauses are sized for a whole second campaign. Signing needs smaller ones.
- How many can be signed: the default would be one per expedition, and never the same twice.
- Traps and curios also kill, so the offer has to work outside a fight.
- With a way to buy lives, the tier bands (doc 04) have to be measured again.
- Can a clause be bought back? It would give the late game a goal and the colones a use.

## 5. Change 3 (outline): your dead are creditors too

A hero who dies in a region can later be met there as an ánima, with their name and their class's skills. They want something that fits how they died: someone who starved wants a gallo pinto; someone killed by the Mayordomo wants him dismissed. Settling one closes their grave in the Cementerio with a new line.

What is there: `GameState.records.fallen` keeps name, class, sex, resolve, week, region, difficulty and cause.

Still open:

- The skills aren't saved, so rows need them from the day this is built.
- The *Día de los Difuntos* event can bring three heroes back. A hero can't be alive and a ghost.
- At most one per expedition, never in the first weeks, and never as the only way through.

## 6. Look, sound and name (outline)

| Thing | Proposal |
|---|---|
| Enemy frames | *Estampitas*, prayer cards. Killed: the card burns. Settled: it is kept in the *Cuentas* page |
| Frames and menus | Ornament of the Sarchí oxcarts instead of dark metal |
| Narrator | The town gossiping ("no es por contar, pero…") instead of one grave voice |
| Music | Slow, slightly out-of-tune marimba. There is none in the game yet (P4-04b) |
| Key art | A paid artist for the cover and the frames |
| Name | *Darkest Tico* tells everyone it is a clone, and DARKEST DUNGEON is a registered trademark. Working title: **Cuentas Pendientes** (*Unsettled Accounts*). One quick search found no game with that name; that is not a clearance. Ask a lawyer before the store page |

None of this is needed for the prototype. Music and the paid artist come last of all, after everything else in P10 (owner 2026-12-26).

## 7. The playtest that decides

Five to ten people who have not seen the game, two or three expeditions each in the Sótanos. They are told the controls, not that the test is about settling.

Written down for each one: ghosts met, settled and killed (telemetry), when they first settled one, and their answers to:

1. "How would you describe this game to a friend?"
2. "Tell me about one fight you remember."
3. "Was there an enemy you decided not to kill? Why?"

| Result | Then |
|---|---|
| At least half bring up the ghosts or the debts by themselves in question 1 or 2, and most both killed and settled ghosts in their last expedition | Build changes 2 and 3 |
| They like the ghosts but always settle, or never do | Change the price or the interest, and test again with new people |
| They describe it as Darkest Dungeon in Costa Rica | Stop. Section 3 stays off, and the way to stand out is look, sound and name |

With so few people these are signs, not statistics. The owner decides.

## 8. Risks

- **It becomes a chore.** Two turns per ghost, every time, once the answer is known. Watch the last expedition, not the first.
- **The first region gets too easy.** The sims already show it. Levers, in order: the interest, the price in colones, the ghost hitting harder while it is being heard.
- **Balance work grows.** Every sim and band has to run with three policies.
- **Others are close.** *Pactbound* (Early Access since October 2026) also lets the player bargain with every creature. Bargaining is not enough to stand out. What is ours is who the creditors are, and that they are right.
- **No person has played a whole campaign yet** (P5-03, P6-60, P7-11, P9-99 are open). The playtest of section 7 would be the first by strangers.

## 9. Decisions for the owner

| # | Question | Default used here |
|---|---|---|
| 1 | Build the Sótanos prototype? | **Yes** (owner 2026-12-26), as 0.9.0 if approved after the playtest |
| 2 | May a boss be settled, and does it count as beaten? | Yes to both |
| 3 | Is a settled ghost gone for good, even if the region runs out of ghosts? | Yes |
| 4 | Should settling cost the drop? | Yes, and nothing else |
| 5 | Is paying peones with colones right, or should it cost something that isn't money? | Colones, because the ledger was in colones |
| 6 | Should the three draft voices in 3.2 be more serious, or are they right? | As written |
| 7 | The name of the game | Not touched until after the playtest |
