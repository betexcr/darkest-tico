# Hacienda Hub Design (One-to-One Mirror)

This spec mirrors core Darkest Dungeon town systems with Costa Rican theming and matching strategic function.

## 1) Hub Structure

- Hub name: `Hacienda del Abuelo`.
- Time unit: 1 week per completed/failed expedition.
- Weekly updates:
  - Recruit pool refresh
  - Market rotation
  - Town events
  - Recovery and treatment resolution

### Town view (P4-17, owner 2026-11-17)

The hub is drawn as a painted town, like the Darkest Dungeon hamlet: one painting of the whole village at night (`assets/town/town_painted.png`, P4-19), made by laying out the buildings from `data/town.json` (cut-outs from `tools/sd_cutout.py`, plus unclickable `filler` houses) and repainting the layout as one scene with `tools/town_paint.py`. Each building is its own crop of that painting, so it can light up on hover. Since P9-42 there are three crops per building (§1.1).

- **Hover:** the building gets a warm outline and its name plate.
- **Click:** opens that building's window (Esc or "Volver al pueblo" closes it).
- **Closed buildings:** a building closed by the week's town event (`closed_by`) is drawn grey. Partial closures, like the Pulpería not buying, go on the plate (`note_by`).
- **Roster:** on the right, with the alforja under it.
- **Bottom bar:** colones, region, difficulty, Pura Vida and "Salir de expedición".
- **Top-left banner:** the week and the town event.

| Building | Window |
|---|---|
| Pulpería | consumables shop (buy; sell consumables back with sell mode or by dropping them) |
| Terminal de Buses | the week's candidates |
| Iglesia Vieja / Cantina del Centro | the selected hero's week of rest |
| Clínica de Espantos | every hero, with a button to their quirk card |
| Casa Comunal | the selected hero's skill ranks |
| Taller de Herrería y Carretas | the selected hero's equipment slots (drag from the alforja) and the weapon and armor shop, with a filter; buys used weapons and armor back (P4-18; accessories moved to the Feria in P3-05a) |
| Feria Nocturna | this week's accessories (one of each, rerolled weekly), the same equipment slots, and buys used accessories back (P3-05a) |
| Guardabosques del Arenal | the selected hero's camp skills: learn, fix one, swap a shared one (§9) |
| Cementerio de la Hacienda | the graves and the week's flowers (§14) |

The EBAIS stays a button on each roster row. Mejoras de Hacienda has no picture (its rows are on each building's page). The Feria Nocturna (P3-05a) is the red-canopied wagon left of the church, above the bus: its own art (`town_feria`, P3-05c) painted into the town with the 2026-11-21 repaint (same seed and strength as before, so the rest of the town barely changed). The Guardabosques is the shed by the Cantina, cut from the painted town; `tools/art_manifest.json` `town_guardabosques` is its own art for the next repaint.

### 1.1) The town changes as you improve it (P9-42)

Looks only: no price, service or rule depends on it, and nothing new is saved.

| State | When | What is seen |
|---|---|---|
| Venido a menos | fewer than 25% of the building's upgrade levels | lamps out, boarded windows with a weak light behind one of them (somebody is in: every service is open from week 1), stained and peeling walls, moss, missing tiles, weeds |
| En pie | from 25% (`balance.json` `town.repaired_share`, rounded up) | today's painting |
| En su mejor momento | from 75% (`town.thriving_share`, rounded up) | every window lit, fresh paint, flowers, more light on the ground |

- A building without upgrades (the Cementerio) follows the campaign: the same shares of the regular regions cleared (2 of 5, then 4 of 5).
- **Region clears** add to the plaza, one lot per regular region (`data/town_growth.json` `decor`): strings of bulbs, papel picado, neighbours out again. Quiet on purpose; it doesn't cover a building's name or take a click.
- **The moment:** what was bought in a building's window shows when the window closes. The picture turns into the new one in 1.6 s, a few motes of light rise and a line over the building says it ("Ya no se cae a pedazos: está otra vez en pie."), no sound. What an expedition changed fades in on the way back. With "Reducir movimiento" the picture changes at once, lights and paper stay still, and the line still shows.
- The tooltip of each building's "Mejoras" bar says its state and how many upgrades are missing for the next one.
- **Pictures:** `tools/town_paint.py --states` makes them by editing the painting in place (`tools/town_states.py`, positions in `tools/town_states.json`), so any state fits beside any other. A missing picture shows the painting's own.

## 2) Building Mapping

| Darkest Dungeon | Tico Gothic Equivalent | Primary Function |
|---|---|---|
| Stage Coach | Terminal de Buses de Sarchi | Recruit and roster capacity |
| Guild | Casa Comunal de Oficios | Skill unlocks and rank upgrades |
| Blacksmith | Taller de Herreria y Carretas | Weapon/armor upgrades |
| Sanitarium | Clinica de Espantos | Quirk and disease/curse treatment |
| Abbey | Iglesia Vieja | Stress healing (spiritual track) |
| Tavern | Cantina del Centro | Stress healing (vice/social track) |
| Nomad Wagon | Feria Nocturna | Trinket market |
| Survivalist | Guardabosques del Arenal | Camp skill upgrades |
| Districts | Mejoras de Hacienda | Global account bonuses |

## 3) Terminal de Buses de Sarchi (Recruitment)

**Recruits are free** (owner 2026-11-15, as in Darkest Dungeon's Stage Coach). The weekly candidates cost nothing; the roster cap is the only limit. The exception is the level-6 veteran a town event can offer for colones. Why: a wiped party used to cost about 3,000 ₡ in hires on top of its ranks and equipment, and the playtest campaigns that lost one went bankrupt (doc 09 §6).

### Upgrade Tracks

1. `Rutas Regionales` (Stage Coach Network mirror)
   - Increases weekly recruit offers.
2. `Dormitorios de Cuadrilla` (Barracks mirror)
   - Increases roster cap.
3. `Veteranos Recomendados` (Experienced Recruits mirror)
   - Chance for higher-level recruits with partial kit upgrades.

### Upgrades built (P6-50, 2026-12-17)

- *Rutas Regionales* +1 / +2 candidates a week (they step off the bus at once; 1 R + 400 ₡, 2 R + 900 ₡).
- *Dormitorios de Cuadrilla*: the beds. A new campaign starts with 16 (owner 2026-12-17: start lower so the upgrade matters; it replaces the old `limits.roster_cap` of 30), then 22 / 30 / 40 (1 R + 500 ₡, 2 R + 1000 ₡, 3 R + 1600 ₡).
- *Veteranos Recomendados*: each candidate has `balance.json upgrades.veteran_recruit_chance` (50%) to arrive at Resolución 1 to 1 / 2 / 3, skills ranked to match (the same rule as the town event's veteran). The last level also costs 1 Fragmento.

### Design Intent

- Ensure steady hero replacement due to death, stress lockout, and diseases.
- Encourage bench depth and role redundancy.

### Renaming heroes (P9-32, 2026-12-21)

- The hero sheet (a click on a roster row) has a pencil next to the name. Free, in town only.
- Up to 16 characters (`limits.hero_name_max`: the longest class name, and it fits every card at "Muy grande"): letters, digits, spaces, `'`, `.` and `-`. Refused: empty, no letters, or the name of another hero of the hacienda or of a candidate at the terminal.
- The name lives only in the hero, so fights, bookings, the diary cards and the graveyard follow. The reports of the current week are rewritten. Recruits still skip names in use (`GameState._names_in_use`).
- Rules `scripts/domain/hero_names.gd`, field `scripts/ui/hero_name_row.gd`, `GameState.rename_hero`.

## 4) Casa Comunal de Oficios (Skill Training)

### Upgrade Tracks

1. `Maestria de Oficio`
   - Raises maximum skill rank ceiling.
2. `Plan de Formacion`
   - Reduces skill training costs.

### Rules

- Skill rank purchase gated by hero resolve level.
- Skill unlock costs scale by hero tier and skill archetype.

### Built (P3-04, 2026-11-11)

- Rank purchase is in the hub: a row for the selected hero, with ranks 1–5 gated by resolve level and doc 04 §3.3 prices. Rules are in doc 01 §6.3.
- Skill unlocks built (P3-17, 2026-11-24): under the 4 skills the hero brings, the class's other 3 with "Aprender — N ₡" (once per hero) or, once learned, "Llevar…" (a menu of the 3 skills it can replace; free, in town only) and their own rank button. The hero sheet lists what the hero knows but left at home and what is still to learn. Rules in doc 01 §6.3.

### Paths of the trade (P9-31, 2026-12-21)

- Between the skills and "Otras habilidades" the page shows the class's two paths (`scripts/ui/spec_box.gd`): name, stat bonus, the skills it changes (the changed card on hover) and "Tomar este camino". Below Resolución 4 the buttons are off and say what is missing. A click asks first, with the full text and "Es para siempre"; after that only the chosen path shows.
- It is free: reaching that resolve is the price. Closed with the Casa Comunal and on an expedition.
- The hero card and sheet carry a chip: "Puede escoger camino", then "Camino: …". Rules in doc 01 §6.4.

### Upgrades built (P3-16, 2026-11-20)

- *Maestría de Oficio*: the max rank starts at 3; two levels raise it to 4 and 5.
- *Plan de Formación*: three levels, -15 / -30 / -50% on rank prices (doc 04 §3.3).
- Bought with Reliquias del Abuelo + colones (§11); data in `data/upgrades.json`, rules in `scripts/domain/building_upgrades.gd`, the "Mejoras" rows at the bottom of the page.

## 5) Taller de Herreria y Carretas (Equipment)

### Upgrade Tracks

1. `Forja de Machetes` (weapon branch)
   - Improves damage and crit scaling.
2. `Chaperia de Armaduras` (armor branch)
   - Improves HP and defensive stats.
3. `Horno Eficiente` (cost branch)
   - Reduces upgrade prices.

### Rules

- Equipment ranks capped by building tier.
- Late gear tiers require infernal currency fragments.

### Built (P3-05d, 2026-11-21)

- **Weekly stock** (P3-05e, owner 2026-11-22): the Taller doesn't have every weapon and armor at once. Each week it brings 6 weapons and 6 armors (`balance.json` `taller.stock_*`), one of each, drawn like the Feria's stall: pieces dearer than 800 ₡ are rarer in the first weeks and common by week 8. A bought piece is gone until the week turns; what the party sells back doesn't go on the shelf. The upgrade *Bodega de Hierros* (owner 2026-11-23) adds +1/+2/+3 of each, arriving at once. 37 weapons and 36 armors exist (P3-05e added 53).
- **Weapon and armor ranks**, as Darkest Dungeon's blacksmith (doc 04 §3.4): with a hero's equipment fold open, the Taller page shows *Afilar* (weapon slot) and *Reforzar* (armor slot). Rank 1–5; each rank above 1 gives +1 daño / +1 precisión (weapon) or +3% protección / +2 PV máx. (armor) while something is worn in that slot. The rank is the hero's, so it carries over to a new weapon or armor. Rank N needs the same resolve as a skill rank N. Prices 600 / 1300 / 2200 / 3500 ₡, and rank 5 also 2 Fragmentos Infernales (P6-05; was 1 Reliquia). Rules `scripts/domain/gear_ranks.gd`, numbers `balance.json` `taller.*`, hero field `gear_ranks` (save v17).
- **Tracks** (`data/upgrades.json` `taller`): *Forja de Machetes* raises the weapon cap 2 → 3 / 4 / 5, *Chapería de Armaduras* the armor cap the same way (1 R + 500 ₡, 2 R + 1000 ₡, 3 R + 1600 ₡); *Horno Eficiente* takes 15 / 30% off rank prices (1 R + 400 ₡, 2 R + 800 ₡). "Reduces upgrade prices" read as the rank prices, not the building's own tracks.
- The Taller's Mejoras step aside while a hero's fold is open there (the page can't fit both). A town event closing the Taller's buying (`taller_compra`) also stops sharpening and reinforcing.

## 6) Clinica de Espantos (Trait and Disease Management)

### Upgrade Tracks

1. `Archivo de Costumbres`
   - Reduces quirk lock/removal cost.
2. `Equipo Medico-Ritual`
   - Improves disease/curse treatment efficiency.
3. `Sala de Pacientes`
   - Increases concurrent treatment slots.

### Rules

- Each hero can:
  - Remove one negative trait per week.
  - Lock or remove one positive trait per week.
- Disease/curse treatment uses separate slot pipeline.

### Built (P3-06, 2026-11-17)

- **Data:**
  - `data/quirks.json`: 8 positive, 8 negative, 3 diseases (Tico names). Each changes combat stats (`mods`, read by `StatusEffects.stat`) and may `refuse` a building.
    - *Descreído* won't go to the Iglesia.
    - *No le entra el guaro* won't go to the Cantina.
    - This is the owner's 2026-11-16 decision: refusals come with quirks.
  - Numbers in `data/balance.json` `quirks`; rules in `scripts/domain/quirks.gd`.
- **Gaining:**
  - After each expedition, every hero who went and lived rolls a positive (25%), a negative (25%) and a disease (8%).
  - Caps: 5 positive and 5 negative. At the cap, a new one replaces a random unlocked one.
  - Recruits arrive with a positive and a negative at 50% each.
  - The week report says who got what.
- **The Clínica,** for the selected hero (the button under the Iglesia/Cantina panel opens the card):
  - remove a negative quirk (1,500 / 2,100 / 2,700);
  - lock or remove a positive one (7,500 / 10,500 / 13,500);
  - cure a disease (750 / 1,050 / 1,350).
  - Prices are tiered by resolve: levels 0–2, 3–4, 5–6 (doc 04 §3.5).
  - Each hero gets one negative treatment and one positive treatment per week; diseases any time.
  - **The hero stays at the Clínica for the rest of the week** (P3-19, owner 2026-11-17): they leave the cuadrilla, can't rejoin and can't book the Iglesia/Cantina. A hero booked at the Iglesia/Cantina can't be treated, and neither can the last free hero.
- **Town events:** `closed` / `service_pct` accept `clinica`.
- **Save:** v12 (`quirks`, `clinic`).
- **Not yet:** the upgrade tracks above (with the building-upgrade system), treatment slots, "locked negative" quirks, and curio/enemy sources of diseases.

### Upgrades built (P6-50, 2026-12-17)

- *Archivo de Costumbres*: -15 / -30 / -45% on every treatment.
- *Equipo Médico-Ritual*: -15 / -30% at the EBAIS (it hangs from the Clínica's page; the EBAIS has no building).
- *Sala de Pacientes*: each hero may have two negative and two positive treatments a week instead of one (diseases were never limited). Treatment slots per week are not limited otherwise, so this is the "more slots" track.

## 7) Iglesia Vieja + Cantina del Centro (Stress Relief Duality)

Each branch has 3 activities with independent slots and upgrade levels.

### Iglesia Vieja Activities

- `Meditacion`
- `Rezo`
- `Penitencia`

### Cantina del Centro Activities

- `Guaro y Conversa`
- `Juegos de Azar`
- `Noche de Fiesta`

### Upgrade Pattern (Both Buildings)

1. Increase stress recovery amount.
2. Reduce cost.
3. Increase slot count.
4. Repeat for higher tiers.

### Side Effects

- Every stress activity has a chance for a side effect:
  - Positive mood trait
  - Temporary debuff
  - Lost gold item
  - Hero unavailable for one extra week

### Built (P3-03, 2026-11-16)

- Data: `data/hub_activities.json` (costs, `relief` [min, max], `slots`, `side_chance`, weighted side effects). Rules: `scripts/domain/hub_activities.gd`; state in `GameState` (`send_to_activity`, `cancel_activity`, `_resolve_hub_activities`).
- In the hub, the selected hero can be sent to one activity (panel under "Iglesia Vieja y Cantina del Centro" in the left column). The hero pays now, takes a slot, leaves the cuadrilla and can't rejoin it. A booking can be cancelled for a full refund until the week ends.
- When the week ends (after the next expedition), the hero loses the rolled stress **and their Quebranto** (Darkest Dungeon rule), then may get one side effect:
  - `buff` / `debuff`: a camp-buff-style modifier for N fights of the hero's next expedition (*En paz*, *Fe renovada*, *Alma limpia*, *Desahogado*, *Fiestero*; *Goma*, *Rodillas peladas*).
  - `lose_colones` / `gain_colones`: the collection plate, paying the round, the chance.
  - `lose_item`: a consumable pawned at dominoes.
  - `extra_week`: busy one more week (no slot held).
  - `stress`: a bad night.
- Guards: a hero with 0 stress is refused; the last free hero can't be booked; if nobody is left free at week end (the lone free hero died), busy heroes come back early.
- Town events: `closed` / `service_pct` accept `cantina` as well as `iglesia`; `relief_pct` scales Iglesia activities only.
- Owner decisions (2026-11-16):
  - The old group "misa rápida" (−10 stress to everyone, nobody busy) is **removed**. It beat every activity on price and cost no week, so nobody would book one. A group blessing, if wanted, comes back only as a one-off town-event offer (`offer.all_stress`).
  - Activities **cure the Quebranto** (Darkest Dungeon rule). This is the main way to clear one.
  - **No refusals by Quebranto.** Restrictions on which activity a hero will take come with quirks (P3-06), as in Darkest Dungeon.
- Upgrades (P3-18, 2026-11-20): each building has three tracks that apply to all three of its activities (the per-activity tracks above would be 18 rows; one set per building keeps the page readable): more relief (+10 / +20 / +30%), cheaper (-10 / -20 / -30%), more slots (+1 / +2). Iglesia: *Bancas de Cedro*, *Cofradía de la Limosna*, *Capilla Lateral*; Cantina: *Marimba de Planta*, *Cuenta al Fiado*, *Corredor Techado*. Data in `data/upgrades.json`.
- Prices by hero level (P3-14, 2026-11-20): activities cost ×1.0 / ×1.4 / ×1.8 for resolve 0–2 / 3–4 / 5–6 (doc 04 §3.2; `balance.json hub.tier_price_mult`), the EBAIS too. The upgrades above bring it back down.
- Mood traits as lasting quirks wait for P3-06.
- Bonds (P9-11c, doc 01 §3.5): a pleito ends when both heroes spend the same week at the Iglesia or the Cantina (each may be in a different one), 50% when only one goes. Two heroes at the Cantina the same week become compadres 25% of the time. The page says so when the chosen hero has a pleito, and the week report tells how it went.

## 8) Feria Nocturna (Trinkets)

### Upgrade Tracks

1. `Tamano de Puestos`
   - Increases trinkets shown per week.
2. `Cadena de Comerciantes`
   - Reduces trinket prices.

### Rules

- Inventory rotates weekly.
- Stock weighted by game phase and unlocked regions.
- Small chance for cursed trinket with strong upside.

### Built (P3-05a, owner 2026-11-20)

- The Feria sells **all accessories**; the Taller keeps weapons and armor. It buys accessories back at half price (they don't go back on the stall).
- Each week the stall shows `feria.stock_size` (6) different accessories, one of each; buying one takes it off until the next week. Accessories dearer than `feria.cheap_price` (550 ₡) are drawn at `feria.pricey_min_weight` (0.35) of the weight in week 1, rising to full weight by `feria.full_stock_week` (8). Regions don't weigh in yet (only Sótanos is playable). Rules: `scripts/domain/feria.gd`; stock: `GameState.feria_stock` (save v16).
- Its page carries the same equipment fold as the Taller, so a hero can put on an accessory where it was bought. Town events close it (owner 2026-11-21): *Aguacero de octubre* (buying and selling), *Huelga de transportistas* (buying); *La de la feria anda de buenas* (was *El herrero…*) gives the first accessory −80%.
- **Upgrades (P3-05b):** *Tamaño de Puestos* +1/+2/+3 accessories on the stall (the new places fill at once when bought; 1 R + 500 ₡, 2 R + 1000 ₡, 3 R + 1600 ₡); *Cadena de Comerciantes* −10/−20/−30% on Feria prices (1 R + 400 ₡, 2 R + 800 ₡, 3 R + 1400 ₡; selling back still pays half the list price). `data/upgrades.json` `feria`.
- **Cursed trinkets (P3-05b):** five accessories (`cursed: true` in `data/items.json`), each a strong bonus with a real cost, from Costa Rican legends: *Diente de la Segua* (+4 daño, +3 crítico, −15 resist. estrés), *Rosario del Padre sin Cabeza* (+30 resist. estrés, +30 susto, −3 velocidad), *Espuela del Mandador* (+4 velocidad, +3 precisión, −6 PV máx.), *Cascabel de la Tulevieja* (+6 esquiva, weak to oscuridad ×1.5), *Peseta del Diablo* (+8 PV máx., +4 protección, −15 resist. golpe de gracia). 900–1100 ₡. Each week, at `feria.cursed_chance` (0.25), one is added on top of the stall. Never dropped, found in curios or given by events. Icons generated from `item_<id>` in the art manifest (P3-05c; the Diente's is a bone pendant, the model kept drawing horses for "horse tooth").
- **Cursed trinkets with rules (P9-51, 2026-12-21):** ten more, 15 in all. Their drawback is a rule, not a number (`curse` in `data/items.json`, rules in `scripts/domain/curse_rules.gd`, one small hook per rule in the system that owns it):

  | Trinket | Bonus | Curse |
  |---|---|---|
  | *Herradura al revés* | +2 Daño, +2 Precisión | can't use Guardia (nor be put on guard by a skill) |
  | *Cencerro de la Carreta* | +4 Esquiva, +2 Velocidad, +3 PV, -10% Resist. estrés | starts every fight one position further forward |
  | *Cuchara del Duende* | +5 PV, +10% Resist. estrés | eats for two (hunger stops and camp meals) |
  | *As del tahúr* | +4 Crítico, +2 Precisión | the party can't retreat from a fight while the wearer lives |
  | *Linterna tragaluz* | +3 Esquiva, +2 Crítico | each fight starts with Luz −6 |
  | *Pagaré del prestamista* | +6% Protección, +4 PV | each fight costs 60 ₡ |
  | *Trapo de torear* | +10% Protección, +6 PV | starts every fight Fichado for 2 turns |
  | *Rencor embotellado* | +3 Daño, +2 Crítico | in a fight, only attack skills |
  | *Muñeca de la Llorona* | +25% Resist. estrés, +2 Esquiva | at the start of each fight, the others gain 3 stress |
  | *Clavo de ataúd* | +9 PV, +3% Protección | heals on an expedition give 35% less (skills, items, camp, curios) |
  The item card says each curse in red ("Maldición: …"); in a fight the buttons it blocks are off and their tooltip says why.
- Art (P3-05c, 2026-11-21): the town wagon and the five icons were generated on CPU in a cloud container (dreamshaper-8, as the manifest says).

## 9) Guardabosques del Arenal (Camp Skills)

Built (P3-13, owner 2026-11-19). The ranger's shed next to the Cantina. Prices in `data/balance.json` `camp`; rules in `scripts/domain/camping_system.gd` and `GameState` (`learn_camp_skill`, `fix_camp_skill`, `swap_shared_camp_skill`).

### Rules

- Each class has 6 camp skills of its own; there are 3 shared ones. A hero carries 2 shared skills.
- A new hero knows 3 of their 6 class skills, at random. At every fogata they get their 2 shared skills plus 2 of the class skills they know, at random (`camp_skills.json` `class_skills_per_camp`).
- **Aprender** (500 ₡): teaches one more class skill.
- **Fijar** (300 ₡): one known class skill comes up at every fogata and takes one of the two slots. Letting it go is free; fixing another replaces it.
- **Cambiar** (100 ₡): swaps one of the 2 shared skills for the third.
- Town events reach it like the other buildings (service `guardabosques`): `closed` shuts it for the week, `service_pct` scales all three prices.

### Upgrade Tracks (built P3-21, 2026-11-20; `data/upgrades.json`)

1. `Guia de Supervivencia`
   - More class skills per fogata (3 instead of 2). Later idea: stronger camp skills.
2. `Entrenamiento de Patrulla`
   - Cheaper lessons and fixing: -25 / -50% (the shared swap stays at its price).

### Pulpería upgrades (P6-50, 2026-12-17)

The Pulpería had no tracks. Now:
- *Despensa Central* (doc §10's idea, moved here): +4 / +8 alforja slots.
- *Cuenta en la Pulpería*: -10 / -20% on consumables.

## 10) Mejoras de Hacienda (District-Style Meta)

Global structures built from rare relics:

- `Despensa Central`: +provision carry capacity.
- `Capilla del Abuelo`: small global stress resist.
- `Bodega de Trofeos`: extra reward roll on boss clear.
- `Taller Artesanal`: slight global equipment discount.
- `Archivo Familiar`: narrative unlock rate boost.

**Built (P6-50):** *Despensa Central* is the Pulpería's track. The other ideas here stay unbuilt.

## 11) Upgrade Material Taxonomy

- `Madera Tallada`
- `Hierro Viejo`
- `Reliquias del Abuelo`
- `Fragmentos Infernales` (late game)

Each building consumes a distinct primary material plus gold equivalent to control pacing.

**Built (P3-16, owner 2026-11-20): one material for now, Reliquias del Abuelo.** A hacienda counter like the colones (not an alforja item), shown next to the colones. Sources: clearing the objective (Aprendiz 1, Veterano 2, Campeón 3: `progression.json difficulties[].reliquias`), an elite fight or a killed roaming mini-boss (`balance.json upgrades.elite_reliquia_chance`), and three curios (*Caja del abuelo*, *Nicho de santos*, *Retrato del abuelo*; outcome `reliquias`). Every building upgrade costs Reliquias plus colones (`data/upgrades.json`). The other materials (Madera Tallada, Hierro Viejo) wait for later buildings. **Fragmentos Infernales** (P6-05, 2026-11-29): a second counter next to the Reliquias, from region bosses on Veterano (1) and Campeón (2) and the roaming mini-boss (1); they pay the Taller's rank 5 and Maestría de Oficio's last level (doc 04 §1.3).

### Fragmentos tiers and late gear (P6-50, 2026-12-17)

- **Fragmentos tiers.** A last level that also costs 1 Fragmento Infernal:
  - *Bancas de Cedro* and *Marimba de Planta*: +40% relief.
  - *Tamaño de Puestos*: +4 accessories.
  - *Bodega de Hierros*: +4 weapons and armors.
  - *Guía de Supervivencia*: +2 class skills per fogata.
- **Late gear.** 11 infernal pieces (4 weapons, 4 armors, 3 accessories; items with `fragmentos` in `data/items.json`). They cost colones plus 1–2 Fragmentos. They are never in the ordinary weekly stock and never dropped or given.
  - The Taller's *Fragua Infernal* (3 R + 2500 ₡ + 2 F, then 4 R + 3500 ₡ + 2 F) puts 1 / 2 of the weapons and armors on top of each week's stock.
  - The Feria's *Puesto de Medianoche* (3 R + 2000 ₡ + 2 F, then 4 R + 3000 ₡ + 2 F) does the same for the accessories.
  - Selling one back pays half its colones, never Fragmentos.

## 12) Weekly Event Framework

- Positive events:
  - Free treatment week
  - One building upgrade cost waived
  - Rare recruit arrivals
- Negative events:
  - Building temporarily locked
  - Stress relief less effective
  - Market inflation spike

Events should create short-term adaptation pressure without hard-locking progress.

### 12.1 Implemented (P3-15, owner request 2026-11-08)

- One Tico version of **every Darkest Dungeon town event**: 56 in `data/town_events.json`, each naming the DD event it mirrors (`dd`), plus 2 Tico extras for the Guardabosques (owner 2026-11-19): *Día de los Parques Nacionales* (half price) and *Quema en el Arenal* (closed). Rules are in `scripts/domain/town_events.gd`, state in `GameState`.
- **When:** the party returns (`main.gd` → `GameState.draw_town_event()` after `end_of_expedition_week`). There's a 60% chance (`chance_pct`) of an event, drawn from a shuffled deck. It respects `min_week`/`max_week`, `once`, and `requires` (graveyard, inventory, quebrantos). The event lasts until the next return.
- **Hub:** an "Evento: …" button in the info row opens the event card automatically the first time. The card shows the text, every effect in plain words, what already happened, and any choices (who to bring back, paid offers). Shop buttons show "X ₡ (antes Y)". Closed services are greyed out.
- **What the events can do,** adapted to the hub we have (no Taller, Cantina, quirks or trinkets yet):

| Group | Effects | DD source |
|---|---|---|
| Shop prices | price_pct, first_buy_pct, sell_rate, blocked_items | Bumper Crop, Supply Run, Lost Shipment, Nomad New Year, Medical Breakthrough, Twinkle in Her Eye, A Bargain…, Empty Kegs |
| Services | closed, service_pct, relief_pct | Abbey/Tavern locks, Caregivers Convention, All Saints Day, Town Fair, A Ray of Sunlight, The Miserable Dark, Maddening Whine, Town is Abuzz |
| Next expedition | mission (region XP/damage, virtue, light, loot, items, firewood, no level limits, tough, treasure, quebranto stress) | region events, Helping Hand, Valiant Spirit, The Dark is Rising, In Radiance, The Lights, Tangible Legacy, Outdoor Enthusiasts, Brigand Incursion, Shrieker's Prize, Heresy in the Blood |
| Heroes | idle stress / quebranto cure, idle class +1 level, recruits by class, +6 recruits, a level-6 hero for hire, a free hero | One Good Week, Mardi Gras, Wellness Program, class events, A Day Long Awaited, Experienced Hero for Hire, A Desert Wind |
| Special | resurrect (Día de los Difuntos), thief (items return on the next completed expedition), offers (Limpia general, Agua de coco), gifts | From Beyond, A Thief in the Night, Crystalline Focii, They Made a Tonic, Cornerstone, Shard Harvest, Labour Force, A Job Well Done, Lost and Found, A Veil Lifted |

- Fallen heroes go to `GameState.graveyard` (last 12) so that Día de los Difuntos can bring one back with their resolve level but no gear.
- Adaptations to systems we don't have yet:
  - Building or weapon/armour upgrades become a gift: colones or a piece of gear.
  - Tavern events use the Iglesia, EBAIS, Terminal and Pulpería.
  - Diseases are replaced by full PV.
  - Shards and heirlooms are replaced by colones and items found.
  - DD's special missions become modifiers on the next expedition.

### 12.2 Boss events (P6-30)

Each region boss opens one more town event, with `requires: {"cleared": "<region>"}`. It joins the deck only after that region has been cleared once, at any difficulty. They are all good news, and they follow the boss's memory in the Diario (P6-40):

| Region | Event | Effect |
|---|---|---|
| Sótanos | *Las cajas de la bodega* | a piece of armor + 500 ₡ |
| Bosque | *Vuelven los arrieros* | next Bosque run: Luz lasts twice as long (−50% decay), +50% items |
| Cañaverales | *Los peones pagan la fiada* | +1500 ₡, idle heroes −10 stress |
| Pueblo Fantasma | *Callan las campanas* | idle heroes −30 stress and out of quebranto |
| Ruinas | *El yunque frío* | weapons and armor −30% at the Taller |

The validator wants one such event for every region.

### 12.3 Town residents (P9-41)

The person who runs each building, with a portrait, a voice and a small story told over the campaign. Data `data/residents.json`; rules `scripts/domain/residents.gd` (pure, on the dictionary `GameState.residents`); state and effects `GameState.resident_*` (`scripts/state/hacienda_state.gd`); card `scripts/hacienda/resident_card.gd`; checks `tools/validate_residents.py`.

- **Where:** a speech bubble with "!" over the building when its resident has something new (its name plate says so too), and a button with their portrait in the head of the building's window. It opens a card: portrait, words, one button per answer with what it does written on it. With nothing new, the same button gives a line about how the campaign goes.
- **How often:** at most `residents.new_per_week` (2) of them have something new each week, drawn the first time the hub asks. Whoever wasn't heard goes on waiting; then come the ones silent for longest. The same one waits `residents.wait_weeks` (2) weeks, or the step's own `wait`. So an older save meets them two a week too.
- **Steps** go in order and wait for the campaign week, region clears, story flags, or something heard or answered before (their own or another resident's). `optional` steps wait for things that may never happen (a death) and hold nobody up; a step that hangs on an answer that wasn't given is skipped. Single lines inside a step have their own `when`, so a story mentions deaths, clears and earlier answers.
- **Answers:** closing the card without answering loses nothing. One answer is always free. Effects are favours, not income: up to 400 ₡ either way, 1 Reliquia, a consumable of up to 450 ₡, 5 stress for every hero, or a discount of up to 20% at one building for that week only (it doesn't add up with an event's or a season's discount: the better one counts).
- **A closed building** (town event) has nobody to talk to that week.
- **Portraits:** `portrait_<id>` in the art manifest, `assets/portraits/<id>.png`. Until one exists the card shows the building (`art_fallback`).
- **Writing:** `voice` in the data says how each one speaks (usted or vos, length, tics) and `summary` tells the story in a line. The heir's sex is never given away. Nobody contradicts the Diario (doc 05 §5): what a resident knows about the abuelo is what they saw.

## 13) Archivo Familiar (P9)

One dialog holds the hacienda's books, so the hub needs only one more button: *Archivo* in the banner, or F2. Each book is a tab (`scripts/ui/archive_card.gd` `TABS`, digits switch them) with a list on the left and the picked row on the right; the arrows walk the list and show each row. What is remembered is one plain dictionary, `GameState.records`, with its rules in `scripts/domain/records.gd`.

### 13.1 Bitácora (P9-83)

- One row per expedition, however it ends: week, region, difficulty, party (with who fell), result, rooms, fights, elites, bosses, colones, Reliquias, Fragmentos and items. Written by `GameState.log_mission_end`, not from telemetry.
- It keeps the last `limits.expedition_log` (100). The campaign totals are counted apart, so they include the rows already dropped.
- Older saves start an empty Bitácora in the week they are loaded, and the page says so.
- The ending screen shows the expeditions and the fights won among its totals.

### 13.2 Bestiario (P9-60)

A page per enemy that fills in as the party fights it: doc 05 §2.8.

### 13.3 Logros (P9-82)

37 achievements (30 or more, the validator checks) in `data/achievements.json`, 7 of them secret: the page shows neither their name nor their text until they are unlocked. They belong to the player: kept in `user://records.json`, shared by the save slots, never lost with a campaign.

- `when` lists facts that must all hold. Campaign facts are looked at whenever the town changes, so a save from before P9 gets what it already earned; a won fight, the end of an expedition and the ending bring their own.
- "All of them" goals count what is missing (`classes_left`, `champion_left`…), so new content raises the bar by itself.
- A notice at the top of the screen (6 seconds, no clicks, no sound; several at once share it) says which one.
- Nothing unlocks while the dev menu's endless money is on.
- A store's achievements connect to the signal `Achievements.unlocked(id, store_id)`; `Achievements.sync()` repeats it for the ones already unlocked. Never rename an id.

## 14) Cementerio de la Hacienda (P9-40)

A building of the town (`cementerio` in `data/town.json`) with a gravestone per hero who died. It has no upgrades and no prices.

- **Graves:** `GameState.records.fallen` keeps a short row per dead hero (name, class, sex, resolve, week, region, difficulty, cause) and is never trimmed. `GameState.graveyard` still keeps only the last 12 whole heroes, for Día de los Difuntos.
- **Cause:** whatever is about to hurt a hero says so with one line, `RecordsScript.blame(kind, id, skill)` (enemy and skill, status, trap, curio, a choice in a mission room, region hazard, a companion in ira ciega). A death copies it to `hero.death`; a Colapso is its own cause and remembers which enemy was at them.
- **Epitaphs:** two lines from `data/epitaphs.json`, always the same for a hero: one for the class, one for the cause or the region. `{m|f}` is the word for a man or a woman. Tone: doc 08, dark and tender. The Chamán Bribri lines go in the cultural review with the class.
- **Flowers:** once a week, on one grave, free: every hero in the hacienda loses `cemetery.flowers_stress` (4) stress. A week resting at home takes off 20, so it's a gesture, not a strategy.
- **Who comes back:** the grave stays, marked empty. Dying again gives that hero one new grave.
- **Older saves:** the heroes in the graveyard get a grave with what is known (no week, region or cause).
- **Art:** on the slope between the Clínica and the Cantina, drawn by hand and painted over with img2img into today's town (`tools/town_cementerio.py`, `tools/town_paint.py --cementerio`, P9-42). It has the three states of §1.1.

