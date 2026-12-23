# Core Systems Specification

This document formalizes the gameplay loop and systemic rules for the Tico Gothic Roguelike.

## 1) Session Loop

1. Hacienda prep:
   - Review roster state, stress, injuries, diseases, and locked traits.
   - Buy provisions and utility items.
   - Upgrade hero skills and gear.
2. Mission selection:
   - Pick region, mission type, length, and risk tier.
   - Preview reward package and known hazards.
3. Expedition:
   - Traverse node-to-node map and resolve encounters.
   - Manage light pressure, supplies, stress, and inventory.
4. Extraction:
   - Return voluntarily, complete objective, or fail/retreat.
   - Process deaths, trauma, disease, and loot.
5. Week resolution:
   - Trigger town events, refresh recruit pool, update market offers.

## 2) Combat Model

### 2.1 Party and Ranks

- Player squad size: 4 heroes.
- Enemy squad size: 1-4 enemies.
- Battlefield ranks: front (1) to back (4) on each side.
- Skill availability depends on:
  - User position constraints.
  - Target position constraints.
  - Status conditions (stun, daze, immobilize).

Implemented (P1-03a). Rules: `scripts/domain/formation.gd`; combat: `combat_controller.gd`. In-game text says **posición** ("rango" is the Casa Comunal skill level).

- **Position:** 1 + the number of living units ahead on the same side. Position 1 is nearest the middle of the stage. The party's order in the hub is its starting formation.
- **Collapse:** between turns, the fallen move to the back of their side, in data and on the stage. The last living enemy is always in position 1.
- **Hero skills** (`data/skills.json`):
  - `use_ranks`: the positions the hero can use the skill from.
  - Enemy-target skills also have `target_ranks`, the enemy positions they reach.
  - Unusable skills are greyed out on the action bar, and the turn text says how many don't reach. Tooltips show "Desde posición 1–2, alcanza 1–2".
  - Ally and party skills only check `use_ranks`.
  - **The last one standing** on a side ignores `use_ranks` (P1-21, owner confirmed 2026-11-17): with nobody beside them they can't "Moverse", so a lone hero (or enemy) can always use their skills. `target_ranks` still apply. The validator already guarantees every class has an attack that reaches enemy position 1.
- **Moverse:** an action-bar button that swaps the acting hero with a living neighbour (forward or back). It spends the turn.
- **Enemies** (`data/enemies.json`):
  - `ranks` are their preferred positions (doc 05 §2.6). Squads are sorted by them when a fight starts; ties keep the generator's order, so the leader or boss stays in front.
  - Single-target skills have `target_ranks`. They may be used from any position unless the skill sets `use_ranks`.
  - The AI picks only among usable skills, then a hero in reach (Fichado preferred, Agazapado avoided).
  - Al cuido and Abnegación redirects ignore position.
  - With nothing in reach, the enemy **se reacomoda**: one step toward its preferred positions.
- **No stalled fights** (validator):
  - Every class has an attack that reaches enemy position 1 from one of its own positions.
  - Every enemy can hit hero position 1, or the whole party, from anywhere.
- **Hub:** each hero row warns "⚠ fuera de posición (ideal 1–2)" when the hero stands outside their class's positions. The hero card in the expedition shows "Posición N (ideal …)".
- **Forced moves (P1-03b):**
  - A single-target skill may have `move_target: N`: the unit hit moves N positions on its side, negative toward the front, positive toward the back. The others shift to make room.
  - `shuffle_target: true` sends the unit hit to a random other position.
  - Moves happen after the hit (if the unit is still alive), shown as "¡Empujado!", "¡Jalado!" or "¡Revuelto!".
  - They are resisted with **Empujones** (`status_resist.movimiento`).
  - Current content:
    - Retén pulls an enemy from position 2–3 one forward.
    - Patada de Corral pushes one back.
    - The Peón penado's Cadenazo drags a hero forward.
    - The Duende's Travesura shuffles the hero hit.
- **Amarrado** (root, from the Sombra de cuadrilla's Sombra que pesa):
  - The unit can't move: no Moverse, nobody can swap with it, no forced moves, and enemies can't "reacomodarse".
  - It is resisted with Empujones (the `resist: "movimiento"` alias in `statuses.json`).
- **Between fights:** the formation carries over from fight to fight. Outside combat, the hero card has "← Adelante" / "Atrás →" to fix it.

### 2.2 Turn Order

- Initiative roll each round:
  - `initiative = baseSpeed + random(-2..+2) + statusModifiers`
- Highest initiative acts first.
- Tie-breakers:
  1. Higher base speed
  2. Higher resolve level
  3. Random
- **Announced attacks** (P9-21, doc 05 §2.9): a hero that a boss or elite is aiming its announced attack at always plays before it lands.

### 2.3 Hit, Crit, and Damage

- Hit check:
  - `hitChance = attackerAccuracy + skillAccuracy - targetDodge`
  - Clamp to 5%-95%.
- Crit check:
  - `critChance = baseCrit + skillCritMod + buffs - targetCritResist`
  - Crit multiplies damage and applies stress shock.
- Damage:
  - `rawDamage = random(skillMin, skillMax) * (1 + atkMods)`
  - `finalDamage = rawDamage * defenseMultipliers * resistMultipliers`

Implemented (P1-05) in `scripts/domain/combat_resolver.gd`:
- `final_damage(raw, atk%, prot%, element, crit)`: crit ×1.5, attack mods, protection (capped 80%; heroes from gear and buffs, enemies from an optional `prot`), elemental multiplier. A hit does at least 1, and immunity gives 0.
- **Crits** (owner 2026-11-11, Darkest Dungeon style):
  - A hero's crit relieves 3 stress for every living hero.
  - Enemies crit too: 5% base, or `crit` in `enemies.json` (bosses 8). An enemy crit deals ×1.5 damage and +10 stress to the hero hit (after stress resist and stress mods).

- **Guard** halves physical damage until the hero's next turn; magic goes through it, except an announced attack (P9-21), whose damage and stress it halves either way.

### 2.4 Death's Door Equivalent

- At 0 HP hero enters `Al Borde`.
- While at `Al Borde`, any further damage triggers death save:
  - Base survival chance: 67%.
  - Reduced by prior `Al Borde` checks in same mission.
  - Reduced by high stress and doom-type debuffs.
- Failed save -> hero death.

Implemented (P1-05, `CombatResolver.death_save_chance`):
- **Survival chance** = the hero's "Golpe de gracia" resistance (67 base; Quebranto/Virtud mods; cap 87)
  - minus 8 for each earlier roll this expedition (`borde_checks`, reset at week end);
  - minus 10 at 100+ stress, or minus 20 at 150+;
  - minus 30 more on a Colapso.
- **Surviving keeps the hero Al Borde at 0 PV** (owner 2026-11-11). Only healing gets them out, and they then stay Convaleciente for the expedition.
- The info panel of an Al Borde hero shows the current odds.

### 2.5 Status Types

- Damage-over-time: bleed, burn, rot.
- Control: stun, pull, push, root. (Stun: Atarantado. Pull, push and shuffle: `move_target` / `shuffle_target`. Root: Amarrado. See §2.1.)
- Utility: mark, guard, riposte, stealth, taunt.
- Mental: fear, paranoia, panic spikes.

### 2.6 Class Combos (P9-20)

Two heroes working together: one leaves a status on an enemy (the **opening**), another uses a skill that makes the most of it (the **finisher**).

- The finisher must be a different hero from the one who left the status. Any hero's skill or weapon effect can open, not items or curios.
- One opening pays one combo. The status stays on the enemy, but it has to be left again to open another. A missed finisher doesn't spend it; a resisted status opens nothing.
- Effects: more damage, more crit chance, a small heal for the worst-hurt hero, a little stress off the party, or one more status.
- The action bar marks a skill with a combo ready (gold frame, two linked rings, first line of the tooltip); every finisher's tooltip explains its combo at all times; the log and a floating text name it when it lands. The Glosario lists them all.
- Rules `scripts/domain/combos.gd`, data `data/combos.json` (table in doc 03), tests `tests/test_combos.gd`.

## 3) Stress and Affliction Model

### 3.1 Stress Scale

- Stress ranges from 0 to 200.
- Common stress sources:
  - Enemy crits and fear attacks.
  - Ambushes and traps.
  - Low light state.
  - Horror events and failed curios.
  - Fights that drag on (below).

**Dragging fights** (P5-02b, owner 2026-11-14; Darkest Dungeon's stall penalty). A party that heals faster than the enemy hits could stay in a fight forever, so long fights wear everyone down:

- At the start of every round from round 8 on (round 12 against a boss), each living hero gains 4 stress, and 2 more for every round after that: 4, 6, 8, 10…
- Light and stress buffs change the amount like any other stress, and it can cause a resolve check or a Colapso (§3.4: a hero already at 200 collapses, and a second Colapso in the fight is a death roll).
- The log warns one round before it starts ("La pelea se está alargando…").
- Numbers: `data/balance.json` `combat.drag_round`, `drag_round_boss`, `drag_stress`, `drag_stress_step`. Rule: `StressSystem.drag_stress`, applied in `combat_controller.gd` `_start_round()`.

### 3.2 Resolve Check at 100

- At 100 stress, hero tests resolve:
  - 75% chance `Quebranto` (negative affliction).
  - 25% chance `Virtud` (positive breakthrough).
- On `Virtud`, stress drops to 40.
- On `Quebranto`, stress remains and behavior corruption begins.

### 3.3 Affliction Behavior Hooks

Seven `Quebranto` afflictions (one picked at random on a failed resolve check). Behaviour hooks live in `scripts/domain/stress_system.gd`; stat changes are data (`data/statuses.json` `mental_mods`, read by `StatusEffects.stat()`).

- `Paranoia`: 35% chance to refuse a heal/buff skill (turn lost); in camp, may refuse a companion's care.
- `Cobardia`: 20% chance to skip the turn and gain +5 stress.
- `Ira Ciega`: 15% chance per attack to hit a random ally for 2–5 instead.
- `Bravata`: 20% chance per attack to waste 5 Luz showing off (extra resource use).
- `Desesperanza`: when hit, 25% chance to give every other living hero +3 stress.
- `Nervios`: −5 accuracy, −5 crit.
- `Fatalismo`: −15 points of death-save chance (Al Borde and Colapso).

Seven `Virtud` breakthroughs (stress drops to 40):

- `Serenidad`: incoming stress −25%.
- `Firmeza`: +8 points of death-save chance.
- `Valentia`: +15% damage.
- `Punteria`: +5 accuracy, +5 crit.
- `Esperanza`: from round 2 on, other living heroes −2 stress at the start of each round.
- `Vigor`: from round 2 on, +1 PV at the start of each round (not while Al Borde).
- `Abnegacion`: 25% chance to take a single-target attack aimed at a companion (not while Al Borde).

### 3.4 Heart-Attack Equivalent at 200

- At 200 stress, hero suffers `Colapso`.
- If above 0 HP: drops to `Al Borde`.
- If already at `Al Borde`: immediate death check with severe penalty.

Implemented (P1-05): a −30 penalty on top of the usual ones (§2.4). Surviving keeps the hero Al Borde with stress 170.

Two additions (P5-02b), so that a dragging fight always ends:

- **A second Colapso in the same fight is a death roll**, even if a companion healed the hero out of Al Borde in between. Without this, two heroes could revive each other every round. The mark clears when the fight ends.
- **Dragging stress on a hero already at 200 is a Colapso.** Other stress at 200 does nothing more, as before.

### 3.5 Bonds: Compadres and Pleitos (P9-11c)

Two heroes who fight and camp together may become *compadres* (two women: *comadres*) or start a *pleito*. Rules: `scripts/domain/bonds.gd`; numbers: `data/balance.json` `bonds.*`; saved in `GameState.bonds`, one entry per pair of hero uids.

- **Forming:** after a won fight (8%) or a quiet night at the fogata (25%), one pair of the party with no bond gets one. It is a pleito 35% of the time, 65% when one of the two has a Quebranto or 60 stress or more. At most 2 bonds per hero.
- **In a fight,** while both stand: compadres +1 accuracy, +1 dodge, −5% stress; a pleito −1 accuracy, +5% stress. Each kind counts once per hero: two compadres help no more than one.
- **Death:** when a hero falls, each standing compadre gains 12 stress (once; also when a trap or a curio kills).
- **At the fogata:** after a quiet night compadres lose 5 stress each and rivals gain 3. Caring for a rival with a camp skill ends the pleito 35% of the time.
- **In town** (when the week ends): a pleito ends if both spent the week at the Iglesia or the Cantina (not necessarily the same one), 50% if only one did. Two heroes at the Cantina the same week become compadres 25% of the time.
- A hero who dies or is dismissed takes their bonds along; coming back from the graveyard doesn't restore them.
- Shown on the hero sheet and the hero card (▲ / ▼), in the expedition's hero info, on the result cards and in the week's report. The heroes comment on it (doc 08 §2.1).

## 4) Expedition Map Structure

### 4.1 Node Types

- Combat node
- Curio node
- Trap node
- Camp node (`Fogata de Trocha`)
- Elite node
- Boss node
- Safe pocket node (rare)

### 4.2 Graph Rules

- Mission graph is generated as a directed branching network.
- Minimum one critical path to objective.
- Optional branches contain risk/reward spikes.
- Dead ends can host rare relic or elite ambush.

### 4.3 Scouting and Fog

- Base map reveals adjacent node type only.
- Scouting effects can reveal:
  - Future nodes
  - Encounter danger
  - Trap placement
  - Curio outcomes

### 4.4 Camp Rules

Implemented (P3-07). Data: `data/camp_skills.json`; rules: `scripts/domain/camping_system.gd`.

- Each expedition carries **1 leña** (`firewood_per_expedition`, or region `firewood`). Camping in a Fogata room spends it; the party may also walk on and come back later.
- Camp phase:
  1. **Meal** in gallo pinto (cost listed for 4 heroes, scaled down with fewer living): Festín 4 (+25% PV, −10 stress), Comida completa 2 (+10% PV), Media ración 1 (no effect), Ayuno 0 (−20% PV, never below 1; +15 stress). Any meal resets the travel hunger count (§4.6).
  2. **Respite: 12 points.** Each hero has 4 camp skills per camp (owner 2026-11-19, P3-20/P3-13): their 2 shared skills (`camp_skill_ids`) plus `class_skills_per_camp` (2) class skills drawn at random from the class skills they know (each class has 6; a new hero knows 3, see the Guardabosques below). A fixed class skill always comes up and takes one of the two slots. Each hero may use each of their skills once per camp. Targets: self, one companion, every companion, or the whole party. Effects: stress, % PV, cures, and buffs that last **4 fights** (same stat keys as statuses).
  3. **Night ambush:** 12% base, +6% if Luz is Penumbra or darker (§4.5), +4% if the living party's average stress is 50 or more (doc 07 §6 "exhausted"), 0% if a watch skill was used (Dron vigía, Cámara trampa, Guardia de corral, Ronda con foco, Chapear el contorno, Vigilia de oración). The ambush is a fight against 2–3 region monsters in which the enemies act first in round 1. It pays nothing.
- After sleeping, Luz resets to its maximum (`light.max`).
- With no firewood left, the party can only warm their hands (`no_firewood_relief` stress).
- Guardabosques del Arenal (P3-13, doc 02 §9): teaches a hero one more class skill (`camp.learn_price`), fixes one known class skill so it comes up at every fogata (`camp.fix_price`; letting it go is free), or swaps one shared skill for the third (`camp.shared_swap_price`). Heroes from saves before v13 know all 6.

### 4.5 Luz (light) tiers

Implemented (P1-17, owner 2026-11-12: DD torch). Data: `data/balance.json` `light`; rules: `scripts/domain/light_system.gd`.

- Luz runs 0–100. It drops `light_decay_per_move` (8) per move. Candles raise it (candela de sebo +25, fósforos +15), and some enemy skills drain it. "Apagar la candela" lowers it on purpose (−25).
- Five tiers. Darker is more dangerous and pays more:

| Tier | Luz | Hero accuracy | Enemy dmg | Enemy crit | Hero stress taken | Loot | Party surprised | Enemies surprised | Trap disarm | Walking |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Radiante | 76–100 | — | — | — | — | — | 0% | 15% | +15 | — |
| Tenue | 51–75 | — | — | — | — | +10% | 5% | 10% | +5 | — |
| Penumbra | 26–50 | −3 | +5% | +3 | +10% | +20% | 10% | 5% | — | — |
| Oscuro | 1–25 | −6 | +10% | +6 | +20% | +35% | 15% | — | −10 | +3 stress to one hero per move |
| Negro | 0 | −10 | +20% | +10 | +30% | +50% | 25% | — | −20 | +3 stress to every hero per move |

Hero accuracy is in points (owner 2026-11-12); each point is 2% to hit (`combat.hit_per_point`), so Negro is −20% to hit.

- The combat effects read the live Luz, so a skill that drains it mid-fight matters.
- **Surprise:** when the party is surprised, the enemies all act first in round 1, as in a night ambush. When the enemies are surprised, the heroes all act first. Boss fights and ambushes never roll surprise.
- **Loot** multiplies the colones from fights and curios.
- **Penumbra and darker** count as low light for the camp ambush.

Each tier also looks different: the candlelight on the scenery and the fighters closes in and cools as the Luz drops (P9-72, look only; doc 10 "Candlelight and weather").

### 4.6 Travel hunger

Implemented (P1-18, owner 2026-11-12: DD hunger checks). Data: `data/balance.json` `hunger`, region `provisions`; rules: `scripts/domain/camping_system.gd` (`travel_meal`).

- Every **6 moves** the party stops to eat: **1 gallo pinto per living hero**. The choices are eat, share what there is, or go hungry.
- Short of food, the most hurt heroes eat first.
- A hero who doesn't eat loses **10% of max PV (never below 1)** and gains **+10 stress**.
- A camp meal (§4.4) resets the count.
- **Provisions:** each region lists two recommended kits (P5-02e, owner 2026-11-14). Before leaving, the hacienda shows both against the alforja and offers to buy what either lacks; it asks nothing when the full kit is already covered.
  - **Vuelta corta** (straight to the boss, about 8 moves). Sótanos: 10 gallo pinto, 3 candelas de sebo (1,050 ₡).
  - **Explorar todo** (every room, about 19 moves). Sótanos: 16 gallo pinto, 5 candelas de sebo (1,700 ₡).
  - Data: region `provisions.short` and `provisions.full`; `GameState.missing_provisions(region, kit)`.
- **Prices** (2026-11-12, DD ratio): gallo pinto 75 ₡, candela de sebo 100 ₡, fósforos 60 ₡. The full Sótanos kit costs 1,050 ₡, about 30% of what an Aprendiz run pays (≈3,500 ₡). Topping up the starter kit (4 gallo pinto, 2 candelas) costs 550 ₡.

### 4.7 Traps and curios

Implemented (P2-01, P2-09). Data: `data/traps.json`, `data/curios.json`. Both use the same outcome vocabulary (`GameState.apply_event_outcome`): damage, stress, statuses, curses and blessings that last some fights, loot, map reveals, ambushes.

- **Damage outside combat follows the combat rule** (owner 2026-11-12): a hero who drops to 0 PV is Al Borde, and a hit while Al Borde rolls Golpe de gracia and can kill. If nobody is left standing, the expedition is lost. Hunger and fasting never kill.
- **Traps (DD disarm):**
  - **Desarmar:** chance = the party's best *trampa* value (each class's trap skill) + the Luz tier's bonus − the trap's difficulty, clamped 5–95%. Success clears the room and calms whoever spotted the trap. Failure springs it.
  - **Pasar con cuidado:** costs 10 Luz, and the trap still springs 30% of the time.

### 4.8 Leaving and coming back (P9-13)
- The expedition saves itself on entering a room and with every result. The player can close the game or go back to the title anywhere; *Continuar* brings the party back to the same room, card or camp.
- Results are saved before they are shown, and the expedition has its own dice: closing the game doesn't change what a curio, a trap or a night brings.
- A fight that was cut short starts over from round 1, with the party as it went in and the same dice. The same decisions bring the same fight.
- Only "Abandonar expedición" (§5.3) gives an expedition up.

## 5) Mission and Objective System

Built in P9-10 (2026-12-22). Numbers and texts: `data/missions.json`; rules: `scripts/domain/missions.gd`; the code's shape: doc 13 §3.9.

**The week's offers.** Every week the hacienda gets 3 *encargos* (`offers.per_week`) spread over the open regions, each with a type and a length, and the player picks one on the board ("Encargo:" in the hub's bar). Next to them there is always one **boss hunt** per open region, cleared or not. A card says what to do, how many rooms, the pay, the experience, the Reliquias, an item when there is one, and the provisions it takes.

**Only the boss hunt** clears a region, opens the next ones, and gives the grandfather's memories, the pieces of the portal key and Fragmentos Infernales. The Portón offers only its acts.

**When the objective is met** the party chooses: go home and get paid, or keep exploring. Nothing is paid until they go home, so if they fall while staying, the mission is lost. "Abandonar expedición" becomes "Volver a la hacienda".

**A room of the mission** (marked **E** on the map) offers 2–4 choices. A choice's cost is always on its button (an item, Luz, part of the pay); what may go wrong never is (owner 2026-11-22). Every room has a choice that costs neither an item nor Luz, so nobody gets stuck, and "Dejarlo para después" leaves the room as it is.

### 5.1 Mission Types

| Type | What the party does | What makes it different |
|---|---|---|
| **Vencer al jefe** (`jefe`) | Reach the boss and beat it | The region's fixed map size (10–13 rooms), as before P9-10 |
| **Reconocer el terreno** (`explorar`) | Map 85 / 80 / 75% of the rooms | A cleared room counts, and so does one seen from a *mirador* (1 / 2 / 3 on the map): draw it with care (−15 Luz, 2 rooms around), climb higher (3 rooms around, may end in a fall) or take a look (the rooms next door). It trades Luz and risk for fewer rooms to walk |
| **Limpiar los altares** (`altares`) | Clean 1 / 2 / 3 altars, far from the entrance and on the map from the start | A race against the Luz: each altar still standing takes 3 / 2 / 1 more Luz on every move. Holy water cleans one at once; breaking it wakes an elite; praying it backwards costs stress and may leave a curse for 3 fights |
| **Los santos robados** (`santos`) | Pick up 3 / 4 / 6 wooden saints spread over the map | Each one takes 2 alforja spaces until they go home (with no room, the party leaves things behind). In rooms already cleared, 4% per saint carried that something catches up with them (at most 1 / 2 / 3 times). Wrapping costs Luz or a bandage; carrying it as it is may chip it (−10% pay) |
| **Espanto suelto** (`caza`) | Find and beat a named elite (two per region, 120% of an elite's PV; alone on short missions, with 1 / 2 companions on the others) | It walks from room to room and is not on the map. 2 / 3 / 4 trails say which way and how far it is; with 2 / 2 / 3 read it is on the map. Read one (−12 Luz), leave bait (2 gallo pinto: it also comes near) or shout (stress; it attacks here and now). Whoever knows more strikes first: tracked or baited, the party; with no trail read or after shouting, the beast. After 5 rounds it runs far away, keeps its wounds (up to 70%) and stays on the map; it holds out one round longer every time it has run, so no party can end up chasing it for ever. It replaces the region's roaming mini-boss and gives no Fragmentos |
| **Sacar a un vecino** (`vecino`) | Find a named neighbour in a far room and bring them back to the entrance alive | They have PV (34 × the difficulty's enemy damage) and never fight. Getting them out: beat 3 guards, sneak (−20 Luz, may end in a surprise fight and a wound) or sign a voucher (−35% pay). Then they walk, or a hero carries them: half the damage, but −2 speed and −4 dodge for that hero. In fights, 18% of the enemies' single-target attacks go to them unless a hero is on Guard. On the way back the guards (2) come after them: +5% per move, in rooms already cleared, at most 1 / 2 / 2 times. A bandage heals 35%, a night at the fogata 50%. Arriving with 75% of their PV pays 15% more. If they die the mission is lost and everyone gains 15 stress; going home without them, once found, costs 10 |

### 5.2 Mission Length Tiers

| Length | Rooms | Camps / firewood | Elites | Pay | XP | Extra Reliquias | Extra item |
|---|---|---|---|---|---|---|---|
| Corta | 8–12 | 0 / 0 | 1 | ×0.7 | ×0.5 | 0 | no |
| Media | 13–18 | 1 / 1 | 1 | ×1 | ×1 (the difficulty's XP, as a boss hunt) | +1 | 40% |
| Larga (from week 3) | 19–26 | 2 / 2 | 3 | ×1.4 | ×1.5 | +1 | 75% |

The pay is the region's objective pay × the length × the type (`reward_mult`) × the difficulty. By type: explorar ×0.75, altares and vecino ×1, caza ×1.1, santos ×1.2. The recommended provisions scale with the length too (×0.75 / ×1.4 / ×2.2), plus what the type needs.

**What each length is for** (P9-10e, measured with the campaign bot against the boss hunt of the same difficulty with the same party; numbers in doc 04 §2.1): a short one is the safest week and brings a little over half of a boss hunt; a medium one a bit less than a boss hunt; a long one a bit more, for about twice the walking, more Luz and food, and the most deaths. No type or length clearly earns more over a campaign than hunting bosses, because the bosses are what opens the richer regions.

**Harder on Campeón** (P9-98b): with the P9-98 numbers the encargos on Campeón were almost free (92–98% cleared), so their enemies have their own factor per difficulty on top of the tier's and the region's: `data/missions.json` `difficulty_mods`, today only Campeón, ×1.2 PV, damage and stress. Parties that arrive there clear a short one 91%, a medium one 86% and a long one 74% of the time (a boss hunt 63%). It does not touch the pay, the boss hunt, the class stories or the Pozo, and the hub's difficulty tooltip shows the numbers of the mission picked. The neighbour to bring home has PV that grow with the enemies' damage, so they grow too.

### 5.3 Failure/Retreat

- Retreat options:
  - Combat retreat with penalty chance.
  - Mission abandon with partial loss.
- Penalties:
  - Increased stress
  - Possible random trinket loss
  - Reputation/morale hit event next week

Implemented (P5-04, owner 2026-11-15: failing should be cheaper than dying):

- **Retirada (in a fight).** On a hero's turn the player may order a retreat. It works 75% of the time; a failed try spends that hero's turn. On success the fight ends, every living hero gains 10 stress, and the party is back in the room it came from. The room they left keeps its enemies at full PV, so walking in again starts the fight over. There is no retreat from a night ambush.
- **Abandonar expedición (on the map).** The party goes home with the colones and items it has already found. It gets no objective reward and no resolve XP.
- Neither takes loot away. The trinket loss and the next-week event above are not built.
- Numbers: `data/balance.json` `combat.retreat_chance`, `combat.retreat_stress`. Rule: `CombatResolver.roll_retreat`, `combat_controller.gd` `retreat()` (signal `combat_fled`), `GameState.retreat_to_previous_room()`.

## 6) Reward Resolution

- Reward bundle is made of:
  - Colones
  - Upgrade relics
  - Trinkets
  - Story fragments
- Completion grades:
  - Perfect clear
  - Objective clear
  - Partial
  - Failed extraction

Grade impacts loot roll quality and town event weighting.

### 6.1 Resolve Level and Expedition Difficulty

Implemented (P3-04, XP part). Data: `data/progression.json`; rules: `scripts/domain/resolve_system.gd`.

- Heroes have a **resolve level 0–6** (Novato, Aprendiz, Baquiano, Veterano, Maestro, Campeón, Leyenda). Cumulative XP to reach each level: 2 / 10 / 24 / 48 / 84 / 132 (P5-02d, owner 2026-11-14: the Darkest Dungeon curve, where each level costs 2 / 8 / 14 / 24 / 36 / 48 more than the last). At 4 / 8 / 16 XP per expedition a hero outgrows Aprendiz after 6 expeditions and Veterano after 8 more. Save v10 keeps every saved hero at the level they had.
- **Resolve XP is earned only by completing an expedition** (killing the boss). Fleeing or a wipe gives none, and the fallen get none.
- Each level adds **+10% resistance** to Atarantado, Veneno, Sangrado and Salado, and **+5%** to Trampas.
- **Expedition difficulty** is picked in the hub (one global picker, owner 2026-11-08). Enemy accuracy and ailment resist follow doc 05 §4; PV, damage and stress were set by the P5-02c/f playtests (doc 09 §6) and retuned by P5-07/P5-08/P5-09, P5-11 and P5-12 (doc 09 §8) to the owner's per-tier bands of 85–90 / 70–80 / 55–70% cleared (owner 2026-11-24: per tier, not doc 06's 55–70% for all). P9-98 (2026-12-23) set the numbers below for the game with paths, combos, bonds, places, seasons and missions. Measure: every expedition of a tier in whole bot campaigns (week 1 to the ending), all together; the spread between regions is checked with the parties that really arrive there (`tools/playtest_campaign.gd --checkpoints / --from`, [playtests/2026-12-23-p9-98.md](playtests/2026-12-23-p9-98.md)). Before that, Aprendiz was measured on 8-week campaigns and the others on 24-week ones:

| Difficulty | Level | Heroes without penalty | XP per survivor | Enemy PV / damage / stress / accuracy / ailment resist | Pay |
|---|---|---|---|---|---|
| Aprendiz | 1 | 0–2 | 4 | ×0.8 / ×0.8 / ×0.8 / +0 / +0% | ×1 |
| Veterano | 3 | 3–4 | 8 | ×1.73 / ×1.5 / ×1.72 / +3 / +10% | ×1.6 |
| Campeón | 5 | 5–6 | 16 | ×2.15 / ×1.78 / ×2.03 / +6 / +20% | ×2.5 |

- The stress multiplier applies to the stress an enemy skill causes; the extra stress of an enemy crit is not scaled.
- Why the later tiers grow so much: skill ranks and equipment make a seasoned party about twice as strong. With the old ×1.22 and ×1.46 a seasoned party found Veterano and Campeón easier than a new party found Aprendiz.
- Why Veterano and Campeón are sized for a party that just moved up (P5-09): a hero who reaches level 3 refuses Aprendiz, so the step up is forced; tuned for parties started at the tier with extra ranks and gear (P5-08), real campaigns cleared Veterano 30% and spiralled back down.
- Why Aprendiz is below ×1 (P5-08): the careful player leaves an expedition after any death in a fight, so about 8 fights each have to be won nearly every time for 85–90% of expeditions to be cleared.

- **Regions have their own level** (owner 2026-11-08: "dungeons should have scaling difficulty, Sótanos the easiest"). Each region JSON has a `region_level` following the doc 05 §4 order: Sótanos 0, Cañaverales/Bosque 1, Pueblo Fantasma 2, Ruinas Volcánicas 3, Portal 4. It **adds to the picked difficulty**:
  - The expedition level and the hero range both move up by the region level, capped at 6. For example, Aprendiz in Bosque is level 2 for heroes 1–3. Two more caps: `min_level_cap` (P6-52, Veterano 5) and `max_level_cap` (P7-07, Aprendiz 4, Veterano 5), so in the Pueblo Fantasma, the Ruinas and the Portón a hero of level ≤ 4 plays Aprendiz, level 5 Veterano and level 6 Campeón. A hero who outgrows a tier refuses it in every region, as in the Sótanos.
  - Per region level, enemies get +15% PV, +9% damage, +10% stress, +1 accuracy and +5% ailment resist, pay grows 15%, and survivors earn +1 XP (`progression.json` `region_scaling`, P6-52). A region file tunes each tier on top with `difficulty_mods` (P9-98: every region has them, the table is in doc 05 §4); encargos have one more factor (§5.2).
  - The hub shows the combined level on each difficulty and the region's offset in the region list. The validator requires Sótanos to have the lowest `region_level`.

- A hero **above** the difficulty's range refuses to go, and the expedition can't start with them in the party (same rule as Darkest Dungeon). Two exceptions, also from DD:
  - **Modo Pura Vida** (DD's Radiant mode; a checkbox in the hub, saved): heroes accept expeditions up to 2 levels below their range (`radiant_extra_levels`) and level up on a faster curve: 2 / 8 / 19 / 38 / 67 / 106 XP (about 20% less).
  - **Mano vuelta** (DD's Helping Hand town event): for that week nobody refuses. Under-leveled heroes still take the penalty.
- A hero **below** it goes **under-leveled**: +20 stress per missing level on entering, plus 25% more stress taken per missing level for the whole mission.
- Skill ranks gated by level: see §6.3. Not built yet: level-tiered treatment prices (doc 04 §3.5).

### 6.2 Victory Screen

After a completed expedition (`scripts/expedition/victory_screen.gd`, shown by `main.gd` before the hub):

1. **Page 1:** the encargo reward, colones from fights and curios, the items found, fights won (elites and bosses), curios, camps, ambushes, and the total.
2. **Page 2:** one card per hero with portrait, Resolve XP gained, a level badge and XP bar, any level-up, a new Quebranto or Virtud, PV and stress. The fallen are greyed out with no XP.

The data comes from `GameState.mission_ledger`, filled during the run, and `GameState.complete_mission()`.

### 6.3 Skill Ranks (Casa Comunal de Oficios)

Implemented (P3-04). Data: `data/progression.json` `skill_ranks` (and an optional `rank_bonus` per skill in `skills.json`); rules: `scripts/domain/skill_ranks.gd`; hub row: `hacienda_hub.gd` `_refresh_skills`.

- Every hero skill has a **rank 1–5**, bought one step at a time in the hub for the selected hero. Gated by resolve level, as in Darkest Dungeon:

| Rank | Needs Resolución | Cost (doc 04 §3.3) |
|---|---|---|
| 2 | 1 | 300 ₡ |
| 3 | 2 | 900 ₡ |
| 4 | 3 | 1,500 ₡ |
| 5 | 4 | 2,700 ₡ |

- **Each rank above 1** adds to the numbers the skill already has (`per_rank`):
  - attacks: +1 min and max damage, +1 accuracy, +1% crit;
  - heals: +1 min and max;
  - stress relief: +1;
  - statuses it applies: +5% chance (capped at 100%) and +1 value (bleed, poison, Sobado…).
  - Turns, status mods and cures don't change.
- A skill's own `rank_bonus` replaces `per_rank`. It may use `status_mods` (+N to each numeric status mod per rank). Escudo de Barrio uses it: +5 protection on its Chiva per rank.
- Combat reads every hero skill through `GameState.hero_skill(hero, id)`, so the action bar, tooltips, attacks, heals and ripostes all use the hero's rank. Rank pips show on the skill icons.
- Recruits start at rank 1. A seasoned hero from a town event (Veterano de las Bananeras) arrives with every skill at the highest rank their resolve allows. A resurrected hero keeps their ranks. Levels from the idle-class event don't grant ranks.
- Town events can close the Casa Comunal or change its price with the `casa_comunal` service (`closed`, `service_pct`). No event uses it yet.
- Save v8 stores `skill_ranks` per hero. Older saves load at rank 1.
- **Rank cap (P3-16, owner 2026-11-20):** the Casa Comunal teaches up to rank 3 at first. Its upgrade *Maestría de Oficio* raises the cap to 4 and then 5 (`data/upgrades.json`, `GameState.skill_rank_cap()`); *Plan de Formación* takes up to 50% off rank prices. A hero already above the cap (a town-event veteran, a save from before v15) keeps their ranks but can't buy more until the cap catches up. Saves before v15 get the Maestría levels their best trained skill already needs.
- **Skills to learn (P3-17, owner 2026-11-23):** every class has 7 skills: the 4 a recruit knows (`skill_ids`, basic attack first) and 3 more (`extra_skill_ids`) learned once per hero at the Casa Comunal for `hub.skill_learn_cost` (1,000 ₡) × the hero's resolve-tier price × *Plan de Formación* × the town event's Casa Comunal price (`GameState.skill_learn_cost`). A hero brings 4 of the skills they know (`hero.skill_ids`; all of them in `hero.skill_known`). Swapping is free in town (Casa Comunal "Llevar…"), never on an expedition, and slot 1 always holds the basic attack. A loadout must still hit enemy position 1 from one of the class's positions (every basic attack already does). Ranks belong to the skill: a skill left at home keeps its rank and can still be trained. Rules: `scripts/domain/skill_loadout.gd`. A hero attack's own `element` (e.g. *Agua Bendita del Tubo*, sagrado) replaces the weapon's. Save v19 stores `skill_known`; older saves know and bring the class's 4.

### 6.4 Paths of the trade (P9-31, "Caminos del oficio")

From Resolución 4 (`balance.json` `specializations.min_level`) a hero picks one of the two paths of their class at the Casa Comunal: free, asked once in a confirmation, and for good. A path changes one or two of the class's 7 skills and adds a small stat bonus; it never adds a skill. The list is in doc 03 ("Los caminos").

- Data: `data/specializations.json`; rules: `scripts/domain/specializations.gd`; `hero.spec` holds the path id ("" = none yet).
- A path's skill fields are written over `data/skills.json` before the rank bonus (`GameState.base_skill` → `SkillRanks.ranked`), so ranks bought before or after keep counting. The changes apply only while the hero brings that skill.
- The bonus is summed in `GameState.recompute_stats` with equipment and quirks.

## 7) Balancing Guardrails (Initial)

- Average mission win rate target: 60-70% for equal-level parties.
- Attrition target:
  - 1-2 heroes needing recovery per successful mission.
  - 0.2-0.4 deaths per long mission in high-risk tiers.
- Stress economy target:
  - Low light should feel profitable but dangerous.
  - Stress healing should never fully erase poor decisions in one week without heavy spending.
