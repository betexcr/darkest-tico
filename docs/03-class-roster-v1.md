# Hireable Class Roster v1 (16 Jobs)

Role model follows DD tactical ranks and FF-style clarity.

## Role Taxonomy

- `Vanguard`: frontline tank/guard/disruption.
- `Sustain`: HP recovery, cleanse, stress support.
- `Control`: stun, pull/push, debuff, mark setup.
- `Striker`: burst damage and finisher execution.
- `Specialist`: scouting, economy, anti-trap, utility.

## Position Notation

- Starting rank preference shown as `[usable ranks]` (battlefield positions, 1 = front). In data: `ranks` per class in `data/heroes.json`, and `use_ranks` / `target_ranks` per skill in `data/skills.json` (P1-03a; rules in doc 01 §2.1).
- Skills listed as short identity anchors, not full balance sheets.
- **Basic attack** (owner 2026-11-11): every class has its own, with the weapon its battle sprite holds. It is the class's first skill in `data/heroes.json`, and no two classes share a skill.

---

## 1) Campesino Machetero

- Role: Vanguard / Bruiser
- Ranks: `[1,2]`
- Core identity: bleed cleave and self-sustain through grit.
- Signature skills:
  - `Machetazo Barrido`: front cleave, bleed.
  - `Trabajo Duro`: self buff (damage + bleed resist).
  - `Golpe de Faena`: bonus vs marked targets.
  - `Aguante de Campo`: guard ally, minor self-heal.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Chapea Rápida`: Machete bajito, como chapeando potrero: llega hasta la posición 3 y deja sangrando.
  - `Tamal de Reserva`: Saca el tamal que traía guardado en la alforja: se cura y se calma.
  - `Grito de Montaña`: Un grito de peón que retumba en la loma: poco daño, pero lo deja salado (menos precisión y daño).

## 2) Montador de Toros

- Role: Vanguard / Counter
- Ranks: `[1,2]`
- Core identity: momentum tank with retaliatory style.
- Signature skills:
  - `Mecatazo` (basic attack): lash with the lasso rope; may tangle (Salado, less dodge).
  - `Entrada Brava`: taunt + prot buff.
  - `Monta Firme`: gains riposte when hit.
  - `Patada de Corral`: push and stun chance. (Built, P1-03b: `move_target: 1`.)
  - `No Me Tumban`: death-save buff.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Lazo al Cuello`: Enlaza al que se esconde atrás y lo jala dos posiciones hacia adelante. Puede quedar enredado (menos esquiva).
  - `Rodeo`: Arranca la monta como en las fiestas de Zapote: toda la cuadrilla queda chiva, +3 velocidad por 3 turnos.
  - `Corneta de Corral`: Toca la corneta y señala al animal más bravo: casi nunca falla y lo deja fichado.

## 3) Guachiman Jubilado

- Role: Vanguard / Protector
- Ranks: `[1,2,3]`
- Core identity: guard, interrupt, order control.
- Signature skills:
  - `Silbatazo`: enemy accuracy down.
  - `Escudo de Barrio`: guard + block stacks.
  - `Ronda Nocturna`: reveals stealth and marks.
  - `Reten`: pull enemy forward. (Built, P1-03b: reaches enemy positions 2–3, `move_target: -1`.)

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Linterna en la Cara`: ¿Y usted quién es? Linternazo directo a los ojos: puede dejarlo atarantado.
  - `Libreta de Reportes`: Anota placa, hora y apellido, y después cobra: +75% de daño a fichados.
  - `Cafecito de Turno`: Un cafecito de termo para aguantar el turno: queda en guardia y se calma.

## 4) Abuela Sabia

- Role: Sustain / Stress Support
- Ranks: `[2,3,4]`
- Core identity: healing, comfort, anti-curse kitchen alchemy.
- Signature skills:
  - `Cucharonazo` (basic attack): wooden ladle; weak, accurate, may stun.
  - `Sopa Milagrosa`: party heal over time.
  - `Regaño Santo`: ally stress heal + resolve resist.
  - `Cataplasma Casero`: cure bleed/blight-like effects.
  - `Consejo Viejo`: buff resistances and speed.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Chancletazo`: La chancleta voladora que todo nieto conoce: poco daño, pero puede dejarlo atarantado.
  - `Café con Cuentos`: Café chorreado y cuentos de cuando ella era chiquita: alivia el estrés de toda la cuadrilla.
  - `Bendición de la Abuela`: «Dios me lo acompañe»: el aliado elegido queda encarrerado, con más críticos por 3 turnos.

## 5) Medica Josefina

- Role: Sustain / Precision Healer
- Ranks: `[3,4]`
- Core identity: targeted medicine, emergency stabilization.
- Signature skills:
  - `Triage Urbano`: strong single-target heal that also leaves the ally Sobado (regen 2 PV a turn for 3 turns; P7-07, so she can carry a Campeón party as its only healer).
  - `Desfibrilar`: emergency restore on Al Borde ally.
  - `Antibiotico de Guardia`: disease resist and cleanse.
  - `Protocolo Estricto`: stun heal target + self stress.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Vacuna de Refuerzo`: Pinchazo y a seguir: el aliado elegido queda chiva, +15 protección por 3 turnos.
  - `Suero Oral`: Sobrecitos de suero para todos: cura un poco a toda la cuadrilla.
  - `Receta Ilegible`: Le receta algo que nadie entiende: lo deja salado (menos precisión y velocidad).

## 6) Curandero Nicoyano

- Role: Sustain / Ritualist
- Ranks: `[2,3,4]`
- Core identity: high-variance heal and warding rituals.
- Signature skills:
  - `Rezo de Nicoya`: random heal range + stress reduction.
  - `Humo de Hierbas`: party debuff resist buff.
  - `Limpia de Mal de Ojo`: curse cleanse.
  - `Deuda Espiritual`: delayed big heal with drawback.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Guaro de Hierbas`: Un traguito de guaro curado con hierbas del monte: alivia mucho estrés al aliado elegido.
  - `Sobada de Hueso`: Una sobada como Dios manda: cura un poco y deja al aliado sobado, +3 PV por turno durante 3 turnos.
  - `Maldición del Guácimo`: Una maldición vieja, de las que se hacen debajo de un guácimo: lo envenena. Al curandero le cuesta estrés.

## 7) Shaman Bribri

- Role: Control / Hex
- Ranks: `[2,3,4]`
- Core identity: spirit marks and resistance shredding.
- Signature skills:
  - `Marca del Bosque`: mark + dodge down.
  - `Susurro de Sibú`: stress hit and fear chance.
  - `Raices Vivas`: root/pull.
  - `Llamado Ancestral`: team resist aura.

- **Built (P6-20, 2026-12-02)** as `chaman_bribri` ("Chamán Bribri" / "Chamana Bribri", art base sex m). Owner 2026-11-26: written and drawn respectfully, no caricature — a healer-guide (awá) of Talamanca who works with the forest, Sibú and cacao; plain Costa Rican first names; portraits and sprites ban headdresses, feathers and face paint. Basic attack *Marca del Bosque* (carved staff: fichado + Salado −8 esquiva); *Susurro de Sibú* (sagrado, may stun, +30% vs fichados); *Raíces Vivas* (pull 1, may root); *Llamado Ancestral* (party: quita susto, +8 protección). To learn: `Bendición del Cacao` (party heal + calm), `Lluvia de Talamanca` (agua, +40% vs fichados, from 3–4), `Ojo del Gavilán` (ally: +6 precisión, +5 crítico).

## 8) Maestra de Escuela Rural

- Role: Control / Support
- Ranks: `[2,3,4]`
- Core identity: discipline-based debuff and focus support.
- Signature skills:
  - `Lista de Asistencia`: speed up ally line.
  - `Regla en Mano`: stun chance vs low resolve enemies.
  - `Tarea Pendiente`: accuracy debuff and stress chip.
  - `Clase de Repaso`: party accuracy buff.

- **Built (P6-20, 2026-12-02)** as `maestra_rural` ("Maestra de Escuela Rural" / "Maestro de Escuela Rural", art base sex f; names "Niña …" / "Profe …"). Basic attack *Regla en Mano* (wooden ruler, may stun); *Lista de Asistencia* (party +2 velocidad); *Tarea Pendiente* (Salado −8 precisión); *Clase de Repaso* (party +6 precisión, calm). To learn: `Tiza Voladora` (+5 precisión, from 3–4), `Merienda del Comedor` (party heal + calm), `Nota para los Papás` (fichado + −15% daño). "Stun vs low resolve" has no enemy resolve to read, so the stun is a flat 20%.

## 9) Exorcista de Barrio

- Role: Control / Anti-Infernal
- Ranks: `[1,2,3]`
- Core identity: anti-demon toolkit and fear control.
- Signature skills:
  - `Sal de Proteccion`: anti-curse ward.
  - `Expulsion`: bonus damage and stun vs infernal.
  - `Circulo de Tiza`: guard zone aura.
  - `Liturgia de Hierro`: stress resist group buff.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Agua Bendita del Tubo`: Agua del tubo, pero bendecida en la parroquia: daño sagrado a cualquier enemigo.
  - `Rosario de Chayote`: Reparte rosarios de semilla de chayote: toda la cuadrilla queda chiva, +10 protección por 2 turnos.
  - `Exorcismo Exprés`: Sin misa ni sermón, directo al grano: daño sagrado, +50% a fichados.

## 10) Tecnologo Errante

- Role: Striker / Utility
- Ranks: `[2,3,4]`
- Core identity: gadget burst, trap hacking, mark exploitation.
- Signature skills:
  - `Corrientazo` (basic attack): the drone shocks with a stripped charger cable; bonus vs marked.
  - `Dron Casero`: backline strike + reveal.
  - `Exploit Zero-Day`: heavy bonus vs marked.
  - `Firewall Humano`: temporary block to ally.
  - `Interferencia`: enemy speed and accuracy down.

- Skills to learn at the Casa Comunal (P3-17, owner 2026-11-23; the hero brings 4 of 7):
  - `Reinicio Forzado`: Lo apaga y lo vuelve a prender: el enemigo queda en una posición al azar.
  - `Wifi del Vecino`: Se pega al wifi del vecino y comparte la señal: toda la cuadrilla queda chiva, +6 precisión por 3 turnos.
  - `Batería de Respaldo`: Un power bank y un cable pelado: cura al aliado elegido y le quita lo atarantado.

## 11) Pistero de Motocross

- Role: Striker / Mobile
- Ranks: `[1,2,3]`
- Core identity: rank-shifting combo chain.
- Signature skills:
  - `Derrape`: lunge forward attack.
  - `Patinazo`: retreat strike to back rank.
  - `Punto Ciego`: crit bonus after movement.
  - `Aceleracion`: self speed and dodge buff.

- **Built (P6-21, 2026-12-05)** as `pistero_motocross` ("Pistero de Motocross" / "Pistera de Motocross", art base sex m). Basic attack *Llave de Cruz* (the tire wrench he always carries); *Derrape* (from 2, hits then moves forward 1, `self_move: -1`; P7-07: was from 2–3 at 5–9, now 4–8: the lunge from position 3 made him the strongest front-liner in the parity sim); *Patinazo* (from 1–2, hits then steps back 1, Salado −6 precisión); *Pita de Aviso* (party +2 velocidad, +5 esquiva: the class's party skill, so it is among the four known at hire). To learn: `Punto Ciego` (+25% crítico, +20% daño if he moved since his last action, `after_move`), `Aceleración` (self +4 velocidad, +10 esquiva), `Polvazo` (hits positions 1–2, `target: "enemies"`, Salado −8 precisión).

## 12) Cazadora de Cerro

- Role: Striker / Scout
- Ranks: `[2,3,4]`
- Core identity: ranged pressure and ambush setup.
- Signature skills:
  - `Disparo de Sendero`: high accuracy ranged hit.
  - `Marca de Presa`: mark + crit setup.
  - `Trampa de Lazo`: root and bleed.
  - `Vista de Aguila`: scouting chance buff.

- **Built (P6-21, 2026-12-05)** as `cazadora_cerro` ("Cazadora de Cerro" / "Cazador de Cerro", art base sex f). Basic attack *Disparo de Sendero* (old hunting shotgun, +8 precisión, reaches 1–4); *Marca de Presa* (fichado, and herself +10% crítico); *Trampa de Lazo* (may root and bleed); *Vista de Águila* (party +5 precisión, and `expedition_buff` scout_pct 40 for 3 fights). To learn: `Tiro al Corazón` (+50% vs fichados, from 3–4), `Lluvia de Perdigones` (hits positions 1–2), `Silbido del Cerro` (party calm, quita susto, +5 esquiva). Camp skill *Leer las huellas* gives scout_pct 50 for 4 fights.

## 13) Artesano de Sarchi

- Role: Specialist / Economy
- Ranks: `[2,3,4]`
- Core identity: relic manipulation and team utility.
- Signature skills:
  - `Herramienta Fina`: trap disarm bonus.
  - `Pulido de Reliquia`: temporary trinket efficiency buff.
  - `Mano de Taller`: repair-like armor buff.
  - `Negocio Redondo`: post-fight loot bonus chance.

- **Built (P6-22, 2026-12-17)** as `artesano_sarchi` ("Artesano de Sarchí" / "Artesana de Sarchí", art base sex m). Basic attack *Mazazo de Taller* (the carver's mallet, may stun); *Brochazo de Carreta* (carreta paint: fichado and Salado −8 esquiva, reaches 1–4); *Herramienta Fina* (party +4 precisión, and `expedition_buff` trap_pct 25 for 3 fights); *Pulido de Reliquia* (ally, `trinket_boost_pct` 50 for 3 turns: the class's ally skill). To learn: `Mano de Taller` (ally +15 protección), `Negocio Redondo` (party `expedition_buff` loot_pct 25 for 3 fights), `Formón Certero` (`pierce_pct` 50). Camp skills *Revisar las trampas* (trap_pct 30) and *Regatear en la feria* (loot_pct 20).

## 14) Cafetalera

- Role: Specialist / Morale
- Ranks: `[2,3,4]`
- Core identity: stamina and stress tempo support.
- Signature skills:
  - `Cafe Chorreado`: speed and stress resist buff.
  - `Ronda de Termo`: small party stress heal.
  - `Mano Firme`: ally debuff cleanse.
  - `Cosecha Dura`: self buff, then single-target strike.

- **Built (P6-22, 2026-12-17)** as `cafetalera` ("Cafetalera" / "Cafetalero", art base sex f). Basic attack *Tajo de Podadera* (the curved pruning knife, may bleed); *Cajuelazo* (from 3–4, a full cajuela of coffee, may stun: known at hire so she can attack from position 4); *Café Chorreado* (party +3 velocidad, −15% estrés recibido); *Mano Firme* (ally: small heal, cures sangrado, veneno, quemado, salado, amarrado, susto). To learn: `Ronda de Termo` (party stress relief 6), `Cosecha Dura` (strike, then herself +15% daño), `Agua Dulce con Limón` (ally heal and stress relief).

## 15) Pescador del Pacifico

- Role: Specialist / Control
- Ranks: `[1,2,3]`
- Core identity: hook pulls, nets, attrition bleed.
- Signature skills:
  - `Anzuelo Profundo`: pull and mark.
  - `Red Enredada`: multi-target speed down.
  - `Corte de Escama`: bleed strike.
  - `Aguas Tranquilas`: self-heal on marked enemy kill.

- **Built (P6-23, 2026-12-17)** as `pescador_pacifico` ("Pescador del Pacífico" / "Pescadora del Pacífico", art base sex m). Basic attack *Garfiazo* (the gaff hook from the Puntarenas boats); *Anzuelo Profundo* (from 1–2 to 2–4: pulls 1 forward, fichado); *Corte de Escama* (80% bleed, 2 a turn); *Churchill del Paseo* (party stress relief 4, +2 velocidad: the class's party skill). To learn: `Red Enredada` (`target: "enemies"` on positions 1–3, Salado −4 velocidad −5 esquiva), `Aguas Tranquilas` (+30% vs fichados; `on_kill` heals 4–7 and relieves 6 stress when the kill was fichado), `Golpe de Remo` (50% stun).

## 16) Sabanero de Guanacaste

- Role: Specialist / Anti-Beast
- Ranks: `[1,2,3]`
- Core identity: rope control, anti-large prey finisher.
- Signature skills:
  - `Lazo de Sabana`: pull + immobilize.
  - `Espuela Corta`: armor pierce strike.
  - `Canto de Arreo`: party damage buff vs beasts.
  - `Domador`: strong bonus against size-2 enemies.

- **Built (P6-23, 2026-12-17)** as `sabanero_guanacaste` ("Sabanero de Guanacaste" / "Sabanera de Guanacaste", art base sex m). Basic attack *Garrochazo* (the herding pole, `vs_family` bestias +25%); *Lazo de Sabana* (from 1–2 to 2–4: pulls 1 forward, 70% Amarrado); *Espuela Corta* (`pierce_pct` 60); *Canto de Arreo* (party +10% daño for 3 turns: a general damage buff, since statuses can't carry a per-family bonus; the anti-beast part lives in his attacks). To learn: `Domador` (`vs_large_pct` 50 and bestias +25%), `Grito Sabanero` (party stress relief 4, +5 precisión), `Pie en el Estribo` (self respondón and +10 protección).

---

### Engine support for classes 11–16 (P6-04)

Skill keys in `data/skills.json` (rules in `scripts/combat/combat_controller.gd`, checks in `tools/validate_data.py`):
- `self_move`: −1 = lunge forward (Derrape), +1 = step back (Patinazo), after the attack. Amarrado holds it.
- `after_move` {crit, accuracy, dmg_pct}: added if the hero changed position since their last action (Punto Ciego).
- `target: "enemies"`: hits every enemy in `target_ranks`, one roll each (Red Enredada).
- `pierce_pct`: ignores part of the protection (Espuela Corta).
- `vs_large_pct`: bonus against size-2 enemies (Domador).
- `on_kill` {heal_min/max, stress_relief, marked_only} (Aguas Tranquilas).
- `trinket_boost_pct`: a Chiva worth part of the target's accessory bonuses (Pulido de Reliquia).
- `expedition_buff` {name, mods, fights}: a camp-style buff for a few fights. Its mods may include:
  - `trap_pct` (Herramienta Fina, added to Desarmar);
  - `loot_pct` (Negocio Redondo, enemy drop odds);
  - `scout_pct` (Vista de Águila: the chance, on entering a new room, to reveal the rooms beyond it; capped by `balance.json` `scouting.max_pct`).

## Class Combos (P9-20)

A companion leaves the status, this skill finishes the combo (rules in doc 01 §2.6). The data is `data/combos.json`; change numbers there and this table with them. Every class finishes at least one and can open one for a companion with the skills it knows at hire (the validator checks both).

| Combo | Opening | Finished by | Pays |
|---|---|---|---|
| *Machete al Señalado* | Fichado | Campesino Machetero: Golpe de Faena | +25% damage |
| *Caña Amarrada* | Amarrado | Campesino Machetero: Machetazo | +35% damage |
| *Sal al Gusto* | Salado | Abuelo Sabio: Cucharonazo | +30% damage, −2 stress for the party |
| *Corriente con Sal* | Salado | Tecnólogo Errante: Corrientazo | +30% damage |
| *Al Toro Mareado* | Atarantado | Montador de Toros: Entrada Brava | +30% damage |
| *Sospechoso de Siempre* | Fichado | Guachimán Jubilado: Ronda Nocturna | +20% damage, 30% Atarantado |
| *Cirugía de Campaña* | Sangrado | Médico Josefino: Bisturí | +25% damage, heals the worst-hurt hero 3–5 PV |
| *Deuda de Sangre* | Sangrado | Curandero Nicoyano: Deuda Espiritual | +15% damage, heals the worst-hurt hero 2–4 PV |
| *Sal Bendita* | Salado | Exorcista de Barrio: Liturgia de Hierro | +30% damage |
| *La Montaña Responde* | Sangrado | Chamán Bribri: Susurro de Sibú | +20% damage, −2 stress for the party |
| *No Puso Atención* | Atarantado | Maestro de Escuela Rural: Tarea Pendiente | +50% damage |
| *A la Dirección* | Fichado | Maestro de Escuela Rural: Regla en Mano | +25% damage |
| *Pieza Marcada* | Fichado | Pistero de Motocross: Llave de Cruz | +12% crit |
| *Blanco Quieto* | Atarantado | Cazador de Cerro: Disparo de Sendero | +10% damage, +20% crit |
| *Madera Curada* | Salado | Artesano de Sarchí: Mazazo de Taller | +35% damage |
| *Poda de Raíz* | Sangrado | Cafetalero: Tajo de Podadera | +35% damage |
| *Pez en la Red* | Amarrado | Pescador del Pacífico: Garfiazo | +35% damage |
| *Olor a Carnada* | Sangrado | Pescador del Pacífico: Corte de Escama | +30% damage |
| *Res Enlazada* | Amarrado | Sabanero de Guanacaste: Garrochazo | +35% damage |
| *Toro Vencido* | Atarantado | Sabanero de Guanacaste: Espuela Corta | +20% damage, +8% crit |

## Voices (P9-11b)

How each class talks in `data/barks.json` (15 lines each, on top of the shared ones). Rules for the lines: doc 08 §2.1. Usted unless noted.

| Class | Voice | Talks about |
|---|---|---|
| Campesino | Dry, slow, counts everything in day wages | Milpa, weeds, tamales, bad bosses |
| Abuela | Tender and scolding in the same breath | Soup, manners, sweaters, the chancleta |
| Tecnólogo | Vos and "mae"; light office English | Bugs, batteries, signal |
| Montador | Loud, plays to the stands, laughs at his own falls | Zapote, the ring, eight seconds |
| Guachimán | Formal, night-shift bureaucracy, "jefe" | Logbook, flashlight, parked cars |
| Médica | Dry clinical notes on her own disaster | EBAIS, prognosis, her handwriting |
| Curandero | Sly, half salesman | Guaro, ruda, cleansings and their price |
| Exorcista | Solemn, then practical | Chalk, tap holy water, doors |
| Chamán Bribri | Calm and brief; never the butt of the joke | The forest, cacao shared, what heals. No invented rituals; flag new lines for cultural review (doc 08 §6) |
| Maestra | Talks to everyone, monsters too, as to a class | Roll call, snack time, lining up |
| Pistero | Vos and "mae", in a hurry | Gas, curves, potholes |
| Cazadora | Three words where others use ten | Tracks, wind, silence |
| Artesano | Proud of the work, haggles | Cedar, the grain, wheels |
| Cafetalera | Tired, warm, always has coffee | Cajuela, dawn, bosses |
| Pescador | Easygoing, "primo" | Tides, the panga, churchill |
| Sabanero | Shouts to the plain, sayings of the bajura | Cattle, the lasso, marimba |

## Team Composition Guidelines

- Stable beginner teams:
  - 1 Vanguard + 1 Sustain + 1 Control + 1 Striker
- High-risk greed teams:
  - 1 Vanguard + 1 Sustain + 2 Strikers
- Long mission endurance teams:
  - 1 Vanguard + 2 Sustain/Control hybrids + 1 Specialist

## Unlock and Progression Notes

- 8 classes available at game start.
- Remaining 8 unlocked through:
  - Region quest chains
  - Building upgrade milestones
  - Story beats tied to grandfather's legacy logs

- **Built (P6-24, 2026-12-17)**: `unlock` on every class in `data/heroes.json`, rules in `scripts/domain/class_unlocks.gd` (worked out from the saved boss clears and building upgrades, so nothing new is saved; heroes already hired stay).
  - Open from the start: Campesino, Montador, Guachimán, Abuela, Médica, Curandero, Exorcista, Tecnólogo (the eight in the game before Phase 6).
  - Region clears: Cazadora de Cerro (Sótanos), Chamán Bribri (Bosque), Pistero de Motocross (Cañaverales), Sabanero de Guanacaste (Pueblo Fantasma), Pescador del Pacífico (any 3 regions).
  - Building upgrades (level 1): Maestra Rural (Plan de Formación, Casa Comunal), Artesano de Sarchí (Tamaño de Puestos, Feria), Cafetalera (Marimba de Planta, Cantina).
  - Story beats (the grandfather's logs) come with P6-40; the Pescador's "any 3 regions" stands in until then.
  - The Terminal lists the classes still to come and what brings each; the victory card and the upgrade message announce a new arrival.
