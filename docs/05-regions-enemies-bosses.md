# Regions, Enemies, and Boss Progression

This content spec defines launch biomes, enemy factions, and boss escalation toward the portal to hell.

## 1) Launch Regions

## 1.1 Sotanos de la Hacienda (Starter Corruption Zone)

- Theme: collapsed cellar tunnels beneath inherited hacienda.
- Combat profile: short corridors, ambush chains, infernal scouts.
- Hazards:
  - Darkness bursts
  - Structural collapse traps
  - Whispering curio nodes
- Resource identity:
  - High colones
  - Moderate relics
  - Low infernal fragments

## 1.2 Bosque Nuboso Maldito

- Theme: foggy cloud forest with spiritual distortion.
- Combat profile: stealth enemies, stress pressure, dodge-heavy threats.
- Hazards:
  - Confusing routes
  - Poison flora
  - Ambush chance spike at low light
- Resource identity:
  - Trait and ritual components
  - High scouting value rewards

**Built (P6-10a, 2026-11-26): the Bosque roster** (`data/enemies.json`, `data/regions/bosque.json`; art in P6-10b, balance in P6-10c):

| id | Name | Family | Ranks | Role and gimmick |
|---|---|---|---|---|
| `tigrillo_bruma` | Tigrillo de la bruma | Bestias | 1–2 | Fast, dodgy; pounce that bleeds and hides it (Agazapado) |
| `danta_embrujada` | Danta embrujada | Bestias | 1–2, **large** | Tank (prot 15); charge pushes a hero back 2; mud slows dodge (elite) |
| `mono_congo_poseido` | Mono congo poseído | Bestias | 3–4 | Thrown guavas anywhere; howl that stresses the whole party |
| `sapo_quebrada` | Sapo de la quebrada | Bestias | 2–3 | Vermin in pairs; poison spit |
| `llorona_del_rio` | La Llorona del río | Espantos | 3–4 | Party stress + Susto; marks the weakest (elite) |
| `viejo_del_monte` | Viejo del Monte | Espantos | 2–3 | Vines that root (Amarrado); false directions (−8 precisión) (elite) |
| `brujo_de_la_montana` | Brujo de la montaña | Culto | 3–4 | Poison curse; black copal smoke buffs the two in front |
| `lenador_penado` | Leñador penado | Penados | 1–2 | Tank; bleeding axe; falling tree stuns; grudge against healers |
| `nuboso_spectre` | Espectro de niebla | Espantos | 1–2 | (slice) dodgy ghost; boss escort |
| `segua_boss` | **La Segua de Niebla** | Espantos | 1–2 | Apex boss (70 PV): at 60% she splits into 2 mirror images; Veterano adds a 30% phase (one more image, Chiva); Campeón: *Galope de niebla* (party, may Susto) replaces *Relincho* |

Squads: fog ghosts (Espectro, Viejo, Llorona), beasts (Tigrillo, Sapos, Mono), the woodcutter's camp (Leñador, Brujo, Mono), Danta + Brujo. Hazards: *Flora venenosa* (8%/move, veneno), *Sendero que confunde* (5%/move, back to the room before), *Niebla cerrada* (+15% night ambush below Luz 50). Events: 15 new curios (quetzal nest, hollow ceiba, spring, roadside cross, highlander's shack, orchids, toad stone, lagoon, hunters' camp, offering to the Viejo del Monte, wasp nest, shawl in the creek, ranger station, warm hearth, shoe tree) + 4 outdoor Sótanos ones; 6 new traps + Raíces traicioneras.

## 1.3 Canaverales Profanados

- Theme: sugarcane fields converted into cult ritual grids.
- Combat profile: swarm enemies, bleed pressure, midline disruption.
- Hazards:
  - Fire spread events
  - Forced movement terrain
  - Cult totems buffing enemies
- Resource identity:
  - Good soft currency yields
  - Upgrade materials for smith and guild equivalents

**Built (P6-11a, 2026-11-27): the Cañaverales roster** (`data/enemies.json`, `data/regions/canaverales.json`; art in P6-11b, balance in P6-11c; the region is still `wip`):

| id | Name | Family | Ranks | Role and gimmick |
|---|---|---|---|---|
| `machetero_de_zafra` | Machetero de la zafra | Penados | 1–2 | Bleed bruiser; low cut that bleeds hard |
| `quemador_de_cana` | Quemador de caña | Culto | 2–3 | Sets the cane on fire: party damage, smoke (−precisión); boss escort and summon |
| `rata_canera` | Ratas cañeras | Bestias | 2–3 | Swarm in pairs; gnaws ankles: bleed and pulls a hero forward |
| `zompopas_de_mayo` | Zompopas de mayo | Bestias | 1–2 | Swarm in pairs; the ground crawls: party −esquiva |
| `boyero_maldito` | Boyero maldito | Penados | 2–3 | Midline disruption: pushes back, shuffles a hero, marks |
| `espantapajaros_del_canal` | Espantapájaros del cañal | Espantos | 1–2 | Tank (prot 10, fuego ×2); straw roots a hero; party stress |
| `buey_de_ceniza` | Buey de ceniza | Bestias | 1–2, **large** | Tank (prot 15); burning cart drags a hero to the back (elite) |
| `rezadora_del_porton` | Rezadora del Portón | Culto | 3–4 | Party stress + Susto; ash blessing buffs the front three (elite) |
| `tulevieja` | La Tulevieja | Espantos | 3–4 | Dodgy flyer: bleeding talons, pulls a hero 2 forward, bell that stresses everyone (elite) |
| `monaguillo_porton`, `vigia_porton` | (Sótanos cultists) | Culto | 3–4, 2–3 | The cult runs these fields too |
| `capataz_de_ceniza` | **El Capataz de Ceniza** | Penados | 1–2 | Apex boss (65 PV, prot 10): *¡A la fila!* pulls a back hero 2 forward; *Arreo de peones* shuffles one; *Quema del cañal* every 4th round (fire, party, bleed); whistles up a Quemador (max 2 a fight). Veterano: Chiva at 50% PV, burns every 3 rounds. Campeón: *Humo de trapiche* (party, −precisión/esquiva) replaces *Arreo* |

Squads: the zafra crew (Machetero, Boyero, Quemador), the swarm (Zompopas + Ratas: four bodies), the cult rite (Espantapájaros, Vigía, Monaguillo), Buey + Quemador. Hazards: *Fuego en el cañal* (8%/move, party damage + stress), *Zanjas y surcos* (15% of fights start with the party shuffled), *Tótems del Portón* (20% of fights: enemies start with Chiva). Rewards: richer colones than the Bosque (440–600 a fight, objective 1300) and Reliquias from two curios (Trapiche de bueyes, Cruz de ceniza) until the Fragmentos (P6-05). Events: 15 new curios (oxcart, ox mill, sugar pan, ritual spiral, harvesters' graves, workers' barracks, molasses tank, ash cross, estate store, abandoned yoke, cult flag, irrigation ditch, hawk's nest, foreman's house, half-done burn) + 4 Sótanos ones; 6 new traps + 2 Sótanos ones.

## 1.4 Ruinas Volcanicas

- Theme: lava-scarred ruins and obsidian ritual sites.
- Combat profile: armored enemies, burn effects, high burst damage.
- Hazards:
  - Heat stress pulses
  - Eruption telegraphs
  - Falling rock stun traps
- Resource identity:
  - High infernal fragment yield
  - Late-tier crafting resources

**Built (P6-13a, 2026-11-30): `data/regions/ruinas_volcanicas.json`** (region level 3, `wip` until P6-13c; opens after the Pueblo Fantasma). Burn is a new status, *Quemado* (owner 2026-11-30: fire damage each turn like Sangrado; resisted with *Quemaduras*, cured by the *Penca de sábila* and the *Ungüento de la abuela*). Fire beings resist fuego and take extra from agua and hielo.

| id | Name | Family | Positions | Role |
|---|---|---|---|---|
| `diablillo_del_crater` | Diablillos del cráter | Infernales | 2–3, pack of 2 | Sparks that burn; sulfur laugh (party, accuracy down) |
| `minero_del_azufre` | Minero del azufre | Penados | 1–2 | Armored (15); Poás gases (party, Envenenado) |
| `zopilote_de_ceniza` | Zopilotes de ceniza | Bestias | 3–4, pack of 2 | Bleeding pecks; ash rain (party, accuracy down) |
| `guardian_de_obsidiana` | Guardián de obsidiana | Infernales | 1–2 | Armored (30); obsidian shards: burst + Sangrado |
| `salamandra_del_arenal` | Salamandra del Arenal | Bestias | 2–3 | Lava spit: burst + heavy Quemado |
| `sacerdote_de_la_lava` | Sacerdote de la lava | Culto | 3–4 | Long-range burn; *Ofrenda al cráter* buffs the front two |
| `fuellero_del_herrero` | Fuellero del Herrero | Penados | 2–3 | Bellows: party burn |
| `penitente_del_irazu` | Penitente del Irazú | Penados | 1–2 | Ash in the eyes (stun) |
| `toro_de_magma` | Toro de magma | Bestias | 1–2, **large** | Armored (25); charge pushes the front hero to the back; steam (party burn) (elite) |
| `boticario_del_azufre` | Boticario del azufre | Culto | 3–4 | Boiling flasks (burn), sulfur fumes (party Envenenado), *Elixir* buffs allies (elite) |
| `coloso_de_basalto` | Coloso de basalto | Infernales | 1–2 | Armored (35); quake (party stun); at 50% it cracks: −20 protection, +damage (elite) |
| `fogon_endemoniado` | Fogón endemoniado | Infernales | 1–2 | P9-61. Armored (20); *Rescoldo*: Quemado that adds up over the fight; green-wood smoke (party, Luz −5) |
| `bailarin_de_cascos` | Bailarín de cascos | Infernales | 2–3 | P9-61. *¿Me concede esta pieza?* leaves its partner in any position; *Media vuelta* stuns. Also in the Portón |
| `mico_malo` | El Mico Malo | Infernales | 1–2 | P9-61. The folk tale's monkey that comes where people quarrel. Pulls the back hero to the front (bleed); *Pleito en la casa* (party Susto); at 50% Luz −8, party shuffled, +3 stress (elite; also in the Portón) |
| `herrero_del_crater` | **El Herrero del Cráter** | Infernales | 1–2 | Apex boss (78 PV, 35 protection): armor phases — at 66% and 33% his plates crack (−15 each), and at 33% he hits harder; *Detonación de la fragua* every 4th round (party fire + Quemado). Veterano: +5 protection. Campeón: *Lluvia de escoria* (party burn) replaces the sparks. No escort |

Hazards: *Pulso de calor* (8%/move, +3 stress), *Erupción* (12% of fights start with party damage and Quemado), *Derrumbe* (4%/move, a hero hit and maybe stunned). Events: 15 new curios (obsidian altar, lava tube, abandoned forge, acid lake, ash niche, melted statue, volcanologist's camp, fumarole, sulfur mine, beating stone, crater cross, slag cart, volcano chapel, bones in the ash, glowing crack; four give **Fragmentos Infernales**) + 4 shared ones; 6 new traps (rockfall stun, steam vent, lava crust, sulfur cloud, volcanic glass, hot ash) + 2 shared. Sim (1000 fights; levels 3 / 6 / 6): regular 99.4–100%, elite 94–99.8%, boss 99.9 / 99.9 / 94.3%.

## 1.5 Pueblo Fantasma de Cartago Viejo

- Theme: abandoned colonial town warped by collective fear.
- Combat profile: fear mechanics, illusion clones, stress-to-damage conversion.
- Hazards:
  - False exits
  - Possessed relic curios
  - Party split event risks
- Resource identity:
  - Rare trinkets
  - Story-critical archive fragments

**Built (P6-02, 2026-11-26): region hazards.** A region file lists `hazards`, each `{id, name, text, trigger, chance_pct, min_light?, max_light?, …}`: `trigger: "move"` rolls on every room move and applies an event `outcome` (poison flora, heat pulses, falling rocks, eruptions, fire…); `"fight_start"` rolls when a fight starts, with an `outcome` on the party and/or `enemy_applies` on every enemy (cult totems, shifting ground); `"camp"` adds `ambush_pct` to the night ambush. New outcomes: `shuffle_party` (forced-movement terrain) and `send_back` (a false exit returns the party to the room before). The hub's region tooltip and the start of an expedition list the region's dangers; a hit shows as a result card. Rules `scripts/domain/region_hazards.gd`. The Sótanos have none (their dangers are traps and curios); the Bosque has placeholder poison flora (8% per move) and *Niebla cerrada* (+15% night ambush below Luz 50) until P6-10. Party split (Pueblo Fantasma) still needs its own design (P6-12).

**Built (P6-12a, 2026-11-28): the Pueblo Fantasma roster** (`data/enemies.json`, `data/regions/pueblo_fantasma.json`; region level 2, still `wip`; art in P6-12b, balance in P6-12c). New mechanics: **stress-to-damage** (skill key `vs_stress_pct`: +N% damage per 50 stress the target carries) and the owner's **party split** (owner 2026-11-28: hazard outcome `lose_hero` — the fog takes one random living hero, who misses the next fight and rejoins after it at the back of the formation with the outcome's stress; never the last one standing, never two at once).

| id | Name | Family | Ranks | Role and gimmick |
|---|---|---|---|---|
| `animas_procesion` | Ánimas de la procesión | Espantos | 2–3 | Pair; litany that stresses the party and stacks Susto |
| `sacristan_del_terremoto` | Sacristán del terremoto | Penados | 1–2 | Tank (prot 10); falling rubble stuns |
| `mujer_de_la_ventana` | La de la ventana | Espantos | 3–4 | Glass claws anywhere; marks (Fichado) through the bars |
| `murcielagos_campanario` | Murciélagos del campanario | Bestias | 3–4 | Pair; bleed; party −precisión |
| `perro_de_la_ruina` | Perro de la ruina | Bestias | 1–2 | Bleed bite; howl that stresses the party |
| `escribano_del_cabildo` | Escribano del cabildo | Penados | 3–4 | *Acta de defunción* (stress-to-damage); seal that roots |
| `cofrade_del_porton` | Cofrade del Portón | Culto | 2–3 | Hits the most scared harder; buffs the front two |
| `carreta_sin_bueyes` | La Carreta sin Bueyes | Espantos | 1–2, **large** | Tank (prot 15); creaking wheels: party stress (6) + Susto; drags the front hero to the back (elite) |
| `padre_sin_cabeza` | El Padre sin Cabeza | Espantos | 2–3 | *Responso al revés* (stress-to-damage); midnight mass: party stress (6) + Susto (elite) |
| `santo_poseido` | Santo de madera poseído | Culto | 1–2 | Tank (prot 20); hot wax tears: party stress (5) + Susto (elite) |
| `espanto` | (Sótanos) | Espantos | 1–2 | — |
| `campanera_sin_rostro` | **La Campanera Sin Rostro** | Espantos | 1–2 | Apex boss (64 PV, P6-12c): *Repique de difuntos* every 4th round (party stress, stacking Susto), *Campanada en la nuca* (stress-to-damage), at 50% one mirror image that stresses whoever hits it (illusion punish, 3 stress). Veterano: no extra image (dropped in P6-12c). Campeón: *Toque a muerto* replaces the Campanada, and every 3rd round she calls an ánimas, one at a time and two in all (P9-98; three, two at once, plus a *Repique* every 3rd round drowned low-damage parties in stress) |

Hazards: *Salida falsa* (6%/move, back to the room before), *Niebla que separa* (3%/move, party split, +5 stress on return; P6-12c), *Campanas de noche* (+15% night ambush below Luz 50). Events: 15 new curios (cracked bell, possessed reliquary, town archive, saint's niche, confessional, font, wax procession, tower clock, police lieutenant's house, pilgrimage oxcart, plaza well, empty school, cult altar, mourning wardrobe, town photograph; three give Reliquias as archive fragments) + 4 Sótanos ones; 6 new traps + 1 Sótanos one. Sim (2000 fights, levels 2/4/6): regular 99.8–100%, elite 98–100%, boss 100 / 96.0 / 81.0%.

## 1.6 Places with Their Own Rule (P9-22)

About 30% of a regular region's ordinary fights (`arenas.chance` in `data/balance.json`) happen in one of its two special places. Never an elite, a boss, a roaming enemy or an ambush; the Portón has none.

| Region | Place | Rule (both sides) |
|---|---|---|
| Sótanos | *Piso podrido* | pos. 1: dodge -4; whoever is pushed, pulled or shuffled: 3–5 damage, 50% amarrado |
| Sótanos | *Agua a la rodilla* | all: speed -1, dodge -3; rayo ×1.25; fuego ×0.75 |
| Bosque | *Neblina* | pos. 3–4: dodge +10 |
| Bosque | *Suelo de barro* | all: speed -1; pos. 1–2: dodge -6 |
| Cañaverales | *Cañal en llamas* | every 2 rounds, pos. 1: 2–4 damage (fuego), 40% quemado; fuego ×1.2 |
| Cañaverales | *Viento en el cañal* | pos. 3–4: accuracy -6; viento ×1.25 |
| Pueblo Fantasma | *Campanadas* | every 3 rounds, all: 4 stress on heroes, 40% salado |
| Pueblo Fantasma | *Eco de la plaza* | all: crit +5 |
| Ruinas | *Lava cerca* | every 2 rounds, last in line: 3–5 damage (fuego) |
| Ruinas | *Lluvia de ceniza* | all: accuracy -6; agua ×1.15 |

- The rule is the same for heroes and enemies, so the formation is the player's tool: pull the hidden ones forward, keep a hurt hero off the burning spot, push enemies over the rotten boards.
- Round rules start in round 2. A hero on Guard is spared; the place never drops a hero below 1 PV, but it can kill an enemy.
- Shown before the first turn: a log line and a sign under the top bar with the rules and a tip in its tooltip; the Glosario lists all ten.
- Data `data/arenas.json`, rules `scripts/domain/arena.gd`, sign `scripts/ui/arena_chip.gd`, tests `tests/test_arenas.gd`. Different from `hazards`, which hit once when a fight starts or while moving.

## 2) Enemy Family Framework

## 2.1 Espantos Folcloricos

- Includes reinterpretations inspired by regional legends.
- Role style: stress damage, fear debuffs, and deception.
- Mechanical hooks:
  - Duplicate decoy creation
  - Terror marks
  - Escape/reappear patterns

## 2.2 Culto del Porton

- Infernal cultist network serving portal expansion.
- Role style: formation buffs, sacrifice combos, summon pressure.
- Mechanical hooks:
  - Backline chanters power frontline brutes
  - Ritual progress meter if not interrupted

## 2.3 Bestias Malditas

- Corrupted wildlife and livestock.
- Role style: bleed, pounce, speed pressure.
- Mechanical hooks:
  - Beastpack synergy
  - Bonus actions on wounded targets

## 2.4 Penados de la Hacienda

- Possessed workers and ancestral shades.
- Role style: tanky attrition and anti-heal pressure.
- Mechanical hooks:
  - Grudge stacks against specific hero actions
  - Retaliation when marked

## 2.5 Entes Infernales Mayores

- Mid-endgame infernal lieutenants.
- Role style: mixed elemental and stress burst.
- Mechanical hooks:
  - Arena control fields
  - Forced rank shifts
  - Corruption stacks over time

**Five more (P9-61, 2026-12-21).** They carry the three hooks above into ordinary fights:

| id | Where | Hook |
|---|---|---|
| `fogon_endemoniado` | Ruinas | Burn that stacks; smoke that eats Luz |
| `bailarin_de_cascos` | Ruinas, Portón | Shuffles one hero |
| `cachudo_de_la_reja` | Portón | The gatekeeper: armored front (20), *Hoy no hay paso* swaps the front hero with the one behind |
| `testaferro_del_pacto` | Portón | The front man in the back row: *Traspaso de deuda* stacks Salado, *Sociedad anónima* hides him (Agazapado) |
| `mico_malo` | Ruinas, Portón (elite) | Pulls the back hero forward; at half PV it takes light and shuffles the party |

Authored squads: Fogón + Bailarín + Salamandra and Guardián + Bailarín + Diablillo (Ruinas); Cachudo + Bailarín + Testaferro and Cachudo + Cofrade + Testaferro (Portón). Sims: `docs/playtests/2026-12-21-p9-items.md`.

## 2.6 Sotanos Enemy Roster (approved 2026-11-06)

Vertical slice roster. `id` is the key used in `data/enemies.json` and `assets/enemies/<id>.png`. Ranks follow `03` notation (1 = front). In data: each enemy's `ranks` and each single-target skill's `target_ranks` in `data/enemies.json` (P1-03a; rules in doc 01 §2.1).

| id | Name | Family | Ranks | Role and gimmick |
|---|---|---|---|---|
| `espanto` | Espanto del Sótano | Espantos Folclóricos | 1–2 | Stress attacks, fear |
| `sombra_cuadrilla` | Sombra de cuadrilla | Penados de la Hacienda | 1–2 | Elite tank; riposte when marked |
| `peon_penado` | Peón penado | Penados de la Hacienda | 1–2 | Tank; grudge stacks against whoever heals |
| `mandador_en_pena` | Mandador en pena | Penados de la Hacienda | 2–3 | Anti-heal: blocks healing on one hero |
| `rata_de_troje` | Rata de troje | Bestias Malditas | 1–3 | Fast, bleed; spawns in pairs (beastpack) |
| `murcielago_bodega` | Murciélago de bodega | Bestias Malditas | 3–4 | Pounces on back ranks; each hit drains light |
| `monaguillo_porton` | Monaguillo del Portón | Culto del Portón | 3–4 | Backline chanter; buffs front ranks |
| `vigia_porton` | Vigía del Portón | Culto del Portón | 2–3 | Infernal scout: marks a hero, calls reinforcements if alive after 2 rounds |
| `susurro_aljibe` | Susurro del aljibe | Espantos Folclóricos | 3–4 | Stress damage to back ranks |
| `duende_sotano` | Duende del sótano | Espantos Folclóricos | 2–4 | Escape/reappear; steals colones if not killed |
| `sirviente_ahogado` | Sirviente ahogado | Penados de la Hacienda | 1–2 | Summon only (Mayordomo); weak guard |
| `cadejo_negro` | **Cadejo Negro** | Bestias Malditas | 1–2 | Roaming mini-boss (§3.2); flees if not killed fast |
| `mayordomo_hundido` | **El Mayordomo Hundido** | Penados de la Hacienda | 1–2 | Sotanos apex boss at the objective node (§3.1) |

Example squad: `peon_penado` + `sombra_cuadrilla` + `monaguillo_porton` + `vigia_porton` (tough front, buffing back line).

**Built (P2-04, 2026-11-17).** Enemy fields in `data/enemies.json`, rules in `scripts/combat/combat_controller.gd`:

| Enemy | Gimmick | How |
|---|---|---|
| `sombra_cuadrilla` | Riposte when marked | `riposte_when_marked`: strikes back like Respondón while Fichado |
| `peon_penado` | Grudge against healers | `grudge {dmg_pct 15, max 3}`: each heal adds a stack against that healer; it goes for them when in reach |
| `mandador_en_pena` | Anti-heal | New special *Embargo*: 80% *Embargado* for 3 turns (new status: no healing from skills, items or statuses) |
| `rata_de_troje` | Pairs | `pack 2`: a rat in a squad brings a second one if there is room |
| `murcielago_bodega` | Light drain | `on_hit_light −3` on every hit (plus *Aleteo apagavelas*); *Chupasangre* already reaches positions 3–4 |
| `monaguillo_porton` | Buffs the front | New special *Bendición torcida* (`target: allies`, `ally_ranks [1, 2]`): Chiva (+15% daño, +5 precisión) on the two in front, never twice |
| `vigia_porton` | Marks, then reinforcements | *Pedrada certera* now also marks (Fichado); `reinforce {after_round 2, count 1}`: alive at the start of round 3, it calls a Monaguillo, Peón or Rata (once, if there is room) |
| `duende_sotano` | Steals colones | Stolen colones come back if it dies; Agazapado on stealing is its escape |

Authored squads (`generator.squads`, used for 50% of regular fights): Portón (Peón, Vigía, Monaguillo), Hacienda (Peón, Mandador, Susurro; punishes healing), Bestias (2 Ratas, Murciélago), Espantos (Espanto, Duende, Susurro). Mid-fight spawning (`CombatController.spawn_enemy`, `GameState.make_enemy`) is ready for the Mayordomo's summons (P2-05).

**Built (P6-03, 2026-11-26): the engine for the Alpha rosters** (`data/enemies.json`, `scripts/combat/combat_controller.gd`, `scripts/domain/formation.gd`):
- Every enemy has a `family` (espantos, culto, bestias, penados, infernales; Spanish names in `families`), shown in the enemy panel. Hero attacks may have `vs_family` ({family: +%}).
- `size: 2` is a large enemy: it stands on two positions, is hit by a skill reaching either, and counts as two when squads, summons and reinforcements are fitted into the four positions. On stage it is wider.
- `phases`: [{at_hp_pct, text, self_applies, prot, clones}] trigger once when its PV fall to that %: statuses on itself, extra protection, mirror images.
- Mirror images (`clones` {count, hp_pct, stress_on_hit}): copies with few PV and only the basic attack, named "(reflejo)", no phases or drops; a hero who hits one gains stress (illusion punish); once no real enemy is left they fade and the fight is won.
- Stealth enemies were already built (Agazapado, the Duende): single-target attacks skip a hidden unit while another is in reach.

## 2.7 Enemy Ability Rules (owner, 2026-11-07)

- Every enemy: one **basic attack** + **1–3 specials**. At least one special is **magical** (ignores Guard) or **inflicts an ailment** (`sangrado` bleed, `veneno` poison, `aturdido` stun).
- Ability names are Costa Rican and specific to the monster (folklore, hacienda work, Church, pulpería life), following [08-content-standards-satire.md](08-content-standards-satire.md).
- Data lives in `data/enemies.json` → `skills`; the AI picks by `weight`.

## 2.8 Bestiario (P9-60)

The *Bestiario* (Archivo Familiar, tab 2; in a fight, B or the button on an enemy's panel) has a page per enemy, by family. It only adds: the enemy panel and its tooltips show what they showed before, Lentes included.

| Part of the page | Opens |
|---|---|
| Name, portrait, family, regions | the first time the party meets it |
| Each skill | once that enemy uses it |
| Each phase of a boss | once it happens; until then the page only says how many are missing |
| Elements and resistances / lore / drops | after 3 / 5 / 8 kills; bosses and roaming mini-bosses after 1 / 1 / 2 (`data/bestiary.json` `reveal`, `rare`) |

- Counts are per enemy. Mirror images don't count, and one that runs away was seen, not killed.
- A boss's page follows the hardest variant met (P6-06).
- Every enemy needs a short `lore` text in `data/bestiary.json`; the validator asks for it. The page copes with a missing one.
- Rules in `scripts/domain/bestiary.gd`, saved in `GameState.records.bestiary`; older saves start empty.

## 2.9 Announced Attacks (P9-21)

Bosses and elites show their strongest special one turn ahead. Ordinary enemies never do.

- **Data:** `telegraph` {skill, text, power_pct?} on the enemy in `data/enemies.json`; `skill` is one of its own specials, `text` one Spanish line of what it is doing. A boss tier may override it (the Segua at Campeón announces *Galope de Niebla*). The validator asks for one on every apex boss, every elite of a region pool and every roaming mini-boss.
- **Who announces:** in a boss room, everyone with a `telegraph`; in an elite room, only the elite itself (the one with the most PV); in any other fight, nobody.
- **When:** at the end of its turn the enemy rolls its next skill with the usual weights (and `cycle` beats). If the roll is the big one it is announced: a line in the log, a floating text and a danger triangle with "!" on the unit, whose tooltip and enemy panel say what comes, for whom and how to answer. The big one never comes unannounced, and never on the enemy's first turn.
- **The blow:** it lands on the enemy's next turn with `telegraph.power_pct` % more damage (`data/balance.json`). Aimed at one hero, it lands after that hero has played, whatever the initiative.
- **Answers:**
  - *Guardia* cuts its damage and stress in half even if it is magical (the only magic Guard stops).
  - Stunning or killing the enemy cancels it.
  - A hero who leaves the skill's `target_ranks` (or hides) makes it miss; if the hero died, it picks another. *Al cuido* still puts the guardian in front.
- Rules: `scripts/domain/telegraph.gd`; badge: `scripts/ui/intent_badge.gd`; tests: `tests/test_telegraph.gd`.

## 3) Boss Ladder

Each region includes:
- 1 apprentice boss
- 1 veteran boss variant
- 1 champion boss variant

**Built (P6-06, 2026-11-26):** a boss may list `tiers` (`veterano`, `campeon`; Campeón also takes the Veterano block): `text` (logged when the fight starts), `add_skills` / `replace_skills` (the merged boss still has 1 basic + 1–3 specials), `phases`, `summon` / `cycle` overrides, `status_resist` and `prot` additions. Rules `scripts/domain/boss_tiers.gd`, applied in `GameState.make_enemy` before the difficulty numbers; the enemy panel shows "variante Veterano / Campeón". The Mayordomo has both: at Veterano he hardens at 50% PV (+15% protección, Chiva +15% daño); at Campeón *Agua de la bodega* (agua, the whole party, may slow) replaces *La cuenta, por favor*, the darkness pulse comes every 3 rounds and up to 3 servants come. Sim (2000 boss fights, seasoned parties): Veterano 100 → 99.8%, Campeón 99.5 → 98.5% with more stress (party +85 → +122).

## 3.1 Regional Apex Bosses (Launch)

1. `El Mayordomo Hundido` (Sotanos)
   - Mechanics: summon servants, darkness pulses, anti-guard attacks.
   - **Built (P2-05, 2026-11-17):**
     - He is the boss in the last room of every generated Sótanos map, with 2 *Sirvientes ahogados* as escort.
     - *Summons* (`summon`): every 3 rounds (rounds 4 and 7), he "toca la campanita del servicio" for another servant while fewer than 2 are standing, at most 2 per fight (with no cap the fight could stall: 77% clears in the sim).
     - *Darkness pulses* (`cycle`): every 4th round he always uses *Pulso de oscuridad* (party damage, −10 Luz, Chiva on himself). Every 3rd round drove long fights to Luz 0 and into stalls in the sim.
     - *Anti-guard*: *Golpe al escudo* ignores Guard, goes for a guarding hero, and does +50% to them (`vs_guard_pct`).
2. `La Segua de Niebla` (Bosque)
   - Mechanics: stress charm, mirror image phases.
3. `Capataz de Ceniza` (Canaverales)
   - Mechanics: field hazards and forced movement.
4. `El Herrero del Crater` (Ruinas Volcanicas)
   - Mechanics: armor phases, overheat detonations.
5. `La Campanera Sin Rostro` (Pueblo Fantasma)
   - Mechanics: sound-based fear stacks and illusion punish.

## 3.2 Roaming Mini-Bosses

- `Cadejo Negro`
- `Monje del Filo`
- `Recolector de Diezmos`

Rules:
- Randomly inserted in high-risk missions.
- Drop high-value trinkets and infernal shards.
- Escape if not killed quickly, reducing reward quality.

**Built (P2-05, 2026-11-17): Cadejo Negro in the Sótanos** (`generator.roaming` in `data/regions/sotanos.json`; rules in `GameState` and `CombatController._boss_round_start`).
- **When:** 0% Aprendiz, 50% Veterano, 75% Campeón. It starts in a fight, empty, curio or trap room away from the entrance, the camp and the boss.
- **Roaming:** every 3 party moves it moves to a neighbouring room of those kinds, never into the party's room. Once its room is revealed, the map marks it with a red dot (tooltip: *Rastro del Cadejo*).
- **The fight:** entering its room starts it: the Cadejo (elite HP) and a pair of Ratas de troje. The room's own reward is not paid. A curio or trap room still holds its event afterwards.
- **Flees:** if alive when round 5 starts (`flee_after 4`), it escapes, with no bounty.
- **Bounty:** killing it pays 600–900 ₡ × the difficulty's reward × loot multiplier, plus one random piece of equipment and 1 Fragmento Infernal (P6-05).
- It is no longer in the regular elite pool; the Mandador en pena took its place.

**Built (P6-14, 2026-12-02): Monje del Filo and Recolector de Diezmos**, same rules as the Cadejo (`generator.roaming` in each region file; chances 0 / 50 / 75%, move every 3, flee after round 4, bounty with equipment and 1 Fragmento).
- **Monje del Filo** (`monje_del_filo`, culto) roams the **Bosque** (escort: two Monos congo; bounty 700–1000 ₡) and the **Ruinas** (two Diablillos; 900–1200 ₡). *Tajo de penitencia* and *Rosario de navajas* bleed; *Voto de silencio* (party stress) makes him riposte for 2 turns.
- **Recolector de Diezmos** (`recolector_de_diezmos`, penados, protection 10) roams the **Cañaverales** (two Ratas cañeras; 700–1000 ₡) and the **Pueblo Fantasma** (two Murciélagos; 800–1100 ₡). *El diezmo del mes* steals 80 colones; *Embargo de salud* puts Embargado (no healing) on a hero.
- The map tooltip and the flee line name whichever mini-boss the region has. Sim (`tools/sim_combat.gd -- --node roaming`, 1000 fights, Campeón level 6): 98–100% won or fled, like the Cadejo.

## 3.3 Final Arc Boss Sequence

1. `Los Tres Notarios del Pacto` (multi-phase council fight)
2. `Corazon del Porton` (arena-transforming objective boss)
3. `Pacto del Abuelo` (final truth confrontation, branching finale)

**Built (P6-42, 2026-12-17):** the region *El Portón del Pacto* (`data/regions/porton.json`, region level 4). In `data/regions.json` it has `final: true` and unlock `{story: final_arc_open, closed_by: campaign_won}`. The acts, endings and texts are in `story.json` `finale`; the rules are in `scripts/domain/story.gd`.
- **Three expeditions.** Each is a normal generated map whose boss room holds the next act's boss (`StoryScript.region_for_act`, called in `GameState.start_mission`). The hub and the expedition show the act's name.
- **Not a regular clear.** Beating an act sets `story_flags` `porton_<act>`. It gives no memory, mutation, component or town event, and nothing goes into `regions_cleared`.
- **The acts:**
  1. **Los Tres Notarios del Pacto:** Tinta (front: bleed, Salado), Sello (middle: stun, *Fe pública* gives the others +15 protection) and Firma (back: party stress + Susto, marks). All three are `infernales`, a **council** (`council`): when one dies, the others heal 20% of their PV and gain Chiva +15% daño. Each one also has a phase at half PV:
     - Tinta: Chiva;
     - Sello: +15 protection;
     - Firma: a reflection.
  2. **El Corazón del Portón:** large (positions 3–4) and the fight's objective (`ends_fight`): when it dies, the custodios give up and the fight is won. It summons a *Custodio del Portón* every 2 rounds (at most 4). The arena changes at each phase:
     - 75%: the party is shuffled;
     - 50%: Luz −25 and +5 stress;
     - 25%: Luz −20, one more custodio and Chiva +25%.
  3. **El Pacto del Abuelo:** large, *Cobro de la deuda* every 3 rounds.
     - 66%: it takes the abuelo's face, +12 stress and a reflection.
     - 33%: the mask falls off, −15 protection and Chiva +25%.
- **The finale.** After the third act, the next return to the hub opens the ending screen (`scripts/expedition/ending_screen.gd`, `GameState.choose_ending`). It shows the last act's text and the choices:
  - *Firmar en lugar del abuelo:* +10 000 ₡; the mutations stay.
  - *Romper el contrato:* half the colones; the mutations end (`pact_ended`).
  - *Cerrar el Portón con el mismo trato:* needs all five memories; the mutations end and nothing is lost.

  The choice sets `ending_<id>` and `campaign_won`. The Diario keeps the ending's text, the Portón closes (`sealed_text`), and the campaign goes on.
- **Engine:**
  - new phase keys `light`, `stress_party`, `shuffle_party`, `spawn`;
  - `council`;
  - `ends_fight`.

  The validator checks them, the finale and the final region.
- **Save:** no new shape; everything is in `story_flags`, v22.
- **Sims** (`tools/sim_combat.gd -- --region res://data/regions/porton.json --act N --node boss`): see the plan's P6-42 entry.

## 4) Difficulty Ramp Targets

**Built (P6-01, 2026-11-26):** the region order and unlocks are data (`data/regions.json`): the Sótanos are open from the start; the Bosque opens once the Mayordomo is beaten (Cañaverales will too); later regions use `cleared_any` / `cleared_count`. Beating a region's boss at any difficulty counts (`GameState.regions_cleared`). The hub lists locked regions greyed out with the reason; a region still being built (`wip`) shows only in debug builds.

- Region order target:
  1. Sotanos
  2. Canaverales / Bosque (player choice)
  3. Pueblo Fantasma
  4. Ruinas Volcanicas
  5. Portal sequence

- Enemy stat scaling per tier (P9-98, 2026-12-23; `data/progression.json`, PV / damage / stress; accuracy and ailment resist +3 / +10% on Veterano, +6 / +20% on Campeón): Aprendiz ×0.8 / ×0.8 / ×0.8, Veterano ×1.73 / ×1.5 / ×1.72, Campeón ×2.15 / ×1.78 / ×2.03.
- On top, +15% / +9% / +10% per region level, and each region's own factor (`difficulty_mods` in its file), which keeps the regions level with each other for the parties that reach them:

| Region | Aprendiz | Veterano | Campeón |
|---|---|---|---|
| Sótanos | ×0.97 / ×0.97 / ×0.97 | ×0.82 / ×0.85 / ×0.85 | ×0.95 / ×0.95 / ×0.95 |
| Bosque | ×1.08 / ×1.06 / ×1.06 | ×0.97 / ×0.97 / ×0.85 | — |
| Cañaverales | ×0.95 / ×0.95 / ×0.95 | ×1.02 / ×1.02 / ×1.02 | ×1.06 / ×1.06 / ×1.06 |
| Pueblo Fantasma | ×1.28 / ×1.15 / ×1.15 | ×1.1 / ×1.09 / ×1.09 | ×1.03 / ×1.02 / ×1 |
| Ruinas | ×1.22 / ×1.17 / ×1.17 | ×0.94 / ×0.94 / ×0.94 | ×0.91 / ×0.93 / ×0.93 |
| Portón | ×1.4 / ×1.32 / ×1.32 | — | ×0.98 / ×0.95 / ×0.99 |

## 5) Narrative Integration Hooks

- Every boss defeat unlocks:
  - Grandfather memory fragment
  - One new hacienda event type
  - New enemy mutation set in previously cleared regions

**Built (P6-40, 2026-12-17):** `data/story.json`, rules in `scripts/domain/story.gd`.
- **Diario del abuelo** (hub banner button, "N nuevos" while unread): the current chapter, the grandfather's letter (*Carta del abuelo*, from the start) and one memory per region boss, found the first time that boss falls (`GameState.story_flags` `frag_<region>`). Memories not found show who keeps them. The victory card names the new memory and chapter.
- **Chapters** by regions cleared: I *La herencia* (0), II *Lo que guardaba la bodega* (1), III *Las deudas del abuelo* (3), IV *El Portón* (4: the reveal that leads to the Portal key, P6-41). The memories set up the three notarios and the pact for the final arc without telling its ending.
- **Mutations**: each boss's defeat spreads one, and in every region already cleared it changes that family's enemies:
  - *Agua estancada* (Mayordomo): penados +10% PV.
  - *Niebla que se pega* (Segua): espantos +6 esquiva.
  - *Ceniza en la sangre* (Capataz): bestias +2 velocidad.
  - *La lista de la campanera* (Campanera): culto +10% daño.
  - *Hierro del cráter* (Herrero): infernales +10 protección.
  
  The enemy panel shows "mutación: …"; the diary lists the ones in force. Regions not cleared yet have none.
- **"One new hacienda event type" per boss** is P6-30's.
- **Save:** v22 (`story_flags`, `journal_read`). Older saves find the memories of bosses already beaten, unread.

**Personal quests (P9-30):** every class has a story in one of the five regular regions, played as its own mission (doc 03 "Las historias de cada oficio", doc 13 §3.10). They use the region's ordinary enemies and elites; the Montador hunts a named bull (*Tercer Aviso*, a Buey de Ceniza). They clear nothing and don't touch the main story.

- Final arc conditions:
  - Minimum 4 regional apex clears
  - Portal key assembled from 3 ritual components
  - Story lock opens final mission chain

**Built (P6-41, 2026-12-17):** `story.json` `portal`, rules in `scripts/domain/story.gd`.
- **The three ritual components**, each given the first time its boss falls on Veterano or harder (`story_flags` `comp_<id>`):
  - *Página del contrato*: the Segua or the Capataz.
  - *Badajo de la campana*: the Campanera.
  - *Llave sin dientes*: the Herrero.
- **The key and the unlock:** with all three, the *Llave del Portón* is complete (`porton_key`). The key plus 4 region bosses beaten opens the final arc (`final_arc_open`; `GameState.final_arc_open()`). P6-42 builds the missions behind it.
- **What the player sees:**
  - The Diario has a *Llave del Portón* section: what's found, and where and on which difficulty the rest are.
  - The victory card names the component, the finished key and the opening.
- **Old saves** get the components of bosses they already beat on Veterano or Campeón (`regions_cleared` keeps the difficulty).
- Nothing new in the save shape (all in `story_flags`, v22).

## 6) El Pozo sin Fondo: the descent (P9-12b)

**What it is.** After the ending (any of the three, also in saves won before it existed) the hub's mission board shows *Debajo de todo*: the well of the hacienda's yard, dry since the night of the ending, with a staircase nobody remembers and floors without end. Nothing in it is needed for the story, and the week's three offers, the region clears and the story flags never notice it. A descent takes the week, like any expedition.

**A floor** is a small map (7–9 rooms) of one of the five regions, with that region's hazards, curios and traps. Its places (§1.6) and announced attacks (§2.9) come with it: a fight on a floor may be in one of its region's two places, whoever is fighting there, and elites and guardians announce. The order of the regions changes every week, and each lap starts one further on. Its fights mix in *strangers*: enemies of the other regions, and from floor 6 those of the Portón. Somewhere at a dead end are the stairs.

| Every | What |
|---|---|
| floor | The **descanso** at the stairs: go down, leave with everything, or stay to finish the floor. Whoever goes down finds 4 gallo pinto and 1 candela |
| 3 floors | A **fogata** room, with the leña for it |
| 5 floors | A **guardián**: the boss of that floor's region holds the stairs |

**Harder and harder.** Floor n has its own difficulty instead of the one picked in the hub (`data/descent.json` `growth`): enemy PV, damage, stress, accuracy and resistances grow with n, a little faster each time. From floor 6 bosses, drops and elites are Veterano's, from floor 11 Campeón's. There is no resolve limit and no penalty for coming too green or too experienced: the first floors are for anyone. Seasons, the town event and the campaign's clauses (doc 04 §10) apply as everywhere.

**The bank.** Reaching a floor's stairs writes its pay (colones, XP, Reliquias; more on a guardian's floor) in the *guardado*. It is collected **only by leaving on a landing**. Falling, or giving up between landings, loses the whole of it; what fights and curios gave stays, as in any expedition. Never Fragmentos: those are for region bosses (doc 04 §1.3).

**What carries on** from floor to floor: PV, stress, statuses, Luz, hunger, the alforja. No roaming mini-boss follows the party in.

**The mark** is the deepest floor finished, with the four who did it, kept in `Records`: it outlives the campaign and is the same for the three slots. A party that falls on floor 9 has still finished floor 8. The hub shows it on the board, the landing says when it is beaten, the Bitácora and the graves say the floor.

**How far parties get:** `docs/playtests/2026-12-22-p9-after.md`. Aim: a party of new hires turns back around floor 3, a trained one (resolve 3) around floor 5–6, and one at the top around floor 9, with nobody going on for ever.
