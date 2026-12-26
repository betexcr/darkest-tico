# Expedition Map: Node Taxonomy and Event Tables

Companion to [01-core-systems-spec.md](01-core-systems-spec.md). Use these tables for content authoring and balancing.

## 1) Node taxonomy

| Node ID | Display name | Resolves as | Typical risk | Loot bias |
|---------|--------------|-------------|--------------|-----------|
| `combat` | Encuentro | Battle | Medium | Standard |
| `combat_elite` | Encuentro duro | Elite battle | High | Relics, trinkets |
| `curio` | Lugar extraño | Curio interaction | Variable | Story, consumables |
| `trap` | Trampa / Trocha mala | Skill check or damage | Low–medium | None (avoid tax) |
| `camp` | Fogata de Trocha | Camp phase | Safe if no ambush | Recovery |
| `boss` | Jefe regional | Boss | Very high | Apex rewards |
| `safe` | Refugio | Minor heal/stress relief | Low | Small |
| `mission` | Encargo | The mission's own room (`mission_kind`: P9-10, doc 01 §5.1): 2–4 choices, some of them fights | By choice | Moves the objective forward |

## 2) Edge and graph rules

- Every room can be reached from the entrance, so every objective can (`tests/test_missions.gd` checks it over many seeds, in every region, at every length).
- `boss` appears only in boss hunts and the Portón's acts; the other missions' maps have none.
- `mission` rooms are spread out: each one goes where it is farthest from the entrance and from the others, at least `min_share` of the way to the farthest room.
- `camp` count: boss hunts as the region says; short 0, medium 1, long 2.
- Dead-end branches may attach `curio` + `trap` pairs for risk/reward.

### 2.1 Mission rooms (P9-10)

| `mission_kind` | Mission | Choices |
|---|---|---|
| `mirador` | Reconocer el terreno | Draw it (Luz), climb higher (risk), take a look |
| `altar` | Limpiar los altares | Holy water, break it (elite fight), pray it backwards (stress, risk of a curse) |
| `santo` | Los santos robados | Wrap it (Luz), pad it (bandage), on the shoulder (risk of a chip); "Hacer campo" when the alforja is full |
| `rastro` | Espanto suelto | Read it (Luz), bait (2 gallo pinto), shout (stress, it attacks now) |
| `cautivo` | Sacar a un vecino | Fight the guards, sneak (Luz, risk), sign a voucher (pay) |

Their texts and numbers are in `data/missions.json`; each region gives its own names to the rooms (`regions.<id>.labels`).

## 3) Curio table (starter set)

Roll or place by biome. Format: `id` — interaction — outcomes (weighted).

Data: `data/curios.json` (P2-09). The bad outcomes match this table.

| Curio | Safe default | With item | Bad blind |
|-------|--------------|-----------|------------|
| `altar_roto` | Reveal nearby rooms | Agua bendita: −15 stress, reveal | +8 stress, *Maldición del altar* on the party (−5 precisión, +10% estrés recibido, 3 fights) |
| `caja_abuelo` | Small colones | Llave: colones + random equipment | *¡La caja tenía dueño!* An ambush by 1–2 region monsters |
| `pozo_seco` | +2 stress | Mecate: heal the party | One hero falls (damage) + stress + Susto |
| `arbol_amarillo` | Stress −5 | Ruda: −10 stress, heal, *Limpia de ruda* (−10% estrés recibido, 3 fights) | Damage + *Fiebre del árbol* (−2 velocidad, −5 esquiva, 4 fights; stands in for disease until P3-06) |
| `radio_vieja` | Reveal nearby rooms | Batería: reveal the map | Noise ambush (1–2 monsters) + stress |

## 4) Trap table

Data: `data/traps.json` (P2-01). Every trap triggers when the party enters its room. Mitigation: *Desarmar* (best trampa + Luz bonus − difficulty) or *Pasar con cuidado* (−10 Luz, 30% it still springs). See doc 01 §4.7.

| Trap | Difficulty | On fail |
|------|-----------:|---------|
| `vigas_inestables` (caída de vigas) | 15 | One hero 6 damage, party +5 stress |
| `alambre_de_pua` | 5 | One hero 3 damage + Sangrado |
| `escalera_resbalosa` | 0 | One hero 4 damage + Salado (−5 esquiva) |
| `piso_hundido` | 10 | One hero 5 damage + Amarrado |
| `raices_traicioneras` (Bosque) | 5 | One hero 3 damage + Amarrado |
| `humo_infernal` | — | Mid-combat stress spike; needs combat environment hooks (later) |

## 5) Non-combat event table (exploration)

| Event | Condition | Options | Outcomes |
|-------|-----------|---------|----------|
| `caminante_perdido` | Any path | Help / Ignore / Rob | Stress±, colones, ambush |
| `mercado_clandestino` | After combat | Buy / Steal / Leave | Gold, trinket, fight |
| `vision_abuelo` | Low light | Resist / Embrace | Virtud chance / stress |

Built (P2-02, 2026-11-16) as **choice events**: curio rooms with `choices` in `data/curios.json` instead of a blind table. A choice may spend an item (`item`) or colones (`cost`); a choice event has no "Dejarlo", so one choice is always free. Built: `caminante_perdido`, `mercado_clandestino`, `vision_del_abuelo`, `mesa_de_domino`, `llanto_en_el_pasillo`, `duendes_juguetones`, `procesion_de_animas`. Conditions (P2-10, 2026-11-17): a curio may have `requires` {`after_fight`, `max_light`, `min_light`}, checked when the party enters. `mercado_clandestino` needs the room right after a won fight; `vision_del_abuelo` needs Luz 50 or less. If the moment has passed, the room turns into the event's `fallback` curio for good (Carreta pintada / Retrato del abuelo) and its `missing_text` is narrated.

## 5.1) Sótanos room event pool (P2-02)

36 events in `data/regions/sotanos.json` (`generator.curios` + `generator.traps`). The validator requires at least 30.

- **Curios, examined blind (20):** the 5 above plus `sacos_de_cafe`, `trapiche_viejo` (mecate), `tinajas_de_guaro`, `nicho_de_santos` (candela), `ropero_de_la_abuela` (llave), `libreta_de_deudas` (agua bendita), `carreta_pintada`, `pila_de_lavar` (ruda), `horno_de_lena`, `retrato_del_abuelo`, `campana_de_capilla` (mecate), `hongos_de_luz`, `grieta_que_susurra` (rosario), `tumba_del_perro`, `estante_de_botica`.
- **Choice events (7):** see §5.
- **Traps (9):** the 4 Sótanos traps in §4 plus `pared_de_bahareque` (10, party damage), `corriente_negra` (10, −20 Luz + stress; doc 05's "darkness bursts"), `cepo_oxidado` (10, Amarrado), `barriles_sueltos` (5), `vapor_de_cava` (15, party damage + *Mareo de cava*).
- New outcome keys: `light` (Luz ±, clamped) and `stress_random` (one hero).

## 5.2) Event count (P6-30)

There are 121 dungeon events: 87 curios and 34 traps. Every one of them is in at least one region's pool. The validator requires at least 120 in total, a pool of at least 25 per region (Sótanos 36, the other regions 26–27), and no event left out of every pool. Each one has a picture (P8-15), like the town events: `assets/curios/<id>.png` and `assets/traps/<id>.png`, manifest ids `curio_<id>` / `trap_<id>`. The event panel shows it at the left of the text (`EVENT_PICTURE` in `expedition_screen.gd`); an event without a picture (camp, hunger, mission rooms) keeps the plain panel. A new curio or trap needs its picture.

## 6) Ambush rules

- Base ambush chance at camp: 12% (`data/camp_skills.json` `ambush`).
- Modifiers: low light (Penumbra or darker) +6%, exhausted party (average stress 50+) +4%, a watch skill → 0%. A scouting buff (−8%) waits for scouting skills.
- Ambush resolves as `combat` with surprise round for enemies.
- Outside camp, curios can also cause an ambush, and in the dark a normal fight may open with the party surprised (doc 01 §4.5).

## 7) Biome flavor tags

Attach tags to nodes for generator weighting: `infernal`, `bosque`, `culto`, `bestia`, `pueblo`, `volcan`.
