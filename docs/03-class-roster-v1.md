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
| *Pieza Marcada* | Fichado | Pistero de Motocross: Llave de Cruz | +8% crit |
| *Blanco Quieto* | Atarantado | Cazador de Cerro: Disparo de Sendero | +10% damage, +20% crit |
| *Madera Curada* | Salado | Artesano de Sarchí: Mazazo de Taller | +35% damage |
| *Poda de Raíz* | Sangrado | Cafetalero: Tajo de Podadera | +35% damage |
| *Pez en la Red* | Amarrado | Pescador del Pacífico: Garfiazo | +35% damage |
| *Olor a Carnada* | Sangrado | Pescador del Pacífico: Corte de Escama | +30% damage |
| *Res Enlazada* | Amarrado | Sabanero de Guanacaste: Garrochazo | +35% damage |
| *Toro Vencido* | Atarantado | Sabanero de Guanacaste: Espuela Corta | +20% damage, +8% crit |

## Los caminos (P9-31): two paths per class

From Resolución 4 a hero takes one of the two paths of their class at the Casa Comunal, free and for good (rules in doc 01 §6.4). A path rewrites one or two of the class's skills and adds a small stat bonus; it never adds a skill, and skill ids stay the same. The two paths of a class pull in different directions (hit harder or look after the cuadrilla, take the blows or control). Numbers are in `data/specializations.json`; each was tuned to within ±8 points of the median of all 32 (`docs/playtests/2026-12-21-p9-31.md`).

| Class | Path | Bonus | Skills it changes |
|---|---|---|---|
| Campesino Machetero | **Filo de jornal** | +4 crítico · +1 precisión · +1 daño | *Machetazo*: De lado a lado, como chapeando parejo: golpea a las posiciones 1 y 2.<br>*Golpe de Faena*: Golpe pesado de jornada larga. Más daño, menos precisión. Casi siempre lo deja sangrando feo. |
|  | **Lomo de peón** | +8 PV · +8 protección | *Aguante de Campo*: Se planta delante de un compañero: lo cura, le da ánimo y recibe sus golpes por 2 turnos.<br>*Trabajo Duro*: Se aguanta el cansancio: alivia su propio estrés. Queda chiva: +15% de daño y +15 protección por 3 turnos. |
| Abuela Sabia | **La olla grande** | +3 PV · +10 % resist. estrés | *Sopa Milagrosa*: Una olla para todos, y con culantro: cura y calma a toda la cuadrilla. Deja a todos sobados: +2 PV por turno durante 3 turnos.<br>*Cataplasma Casero*: Hojas machacadas y mucha fe: cura muy bien al aliado elegido. Le quita lo salado y el veneno. |
|  | **La chancleta** | +2 precisión · +1 daño | *Cucharonazo*: Un cucharonazo con toda la autoridad: casi nunca falla, puede dejarlo atarantado y le quita las ganas de pegar (salado, -15% de daño).<br>*Regaño Santo*: Un regaño de abuela que endereza a cualquiera: alivia mucho estrés al aliado elegido y le quita el susto. Lo deja chiva: +20% de daño por 3 turnos. |
| Tecnólogo Errante | **Dron con colmillos** | +4 crítico · +1 precisión | *Exploit Zero-Day*: Una falla que nadie parchó, explotada con saña. Ignora el 40% de la protección y le hace +75% de daño a fichados; puede dejarlo salado (menos esquiva y protección). |
|  | **Soporte técnico** | +2 velocidad · +4 esquiva | *Firewall Humano*: Se pone en medio y calma al aliado elegido: alivia estrés, lo cura y le quita lo atarantado. Lo deja santiguado: bloquea el próximo golpe.<br>*Dron Casero*: El dron le zumba en la cara al enemigo. Preciso. Lo deja fichado y lo puede dejar salado: -8 precisión. |
| Montador de Toros | **Ocho segundos** | +6 PV · +5 protección | *No Me Tumban*: Grito de toro que levanta a todos: alivia estrés a toda la cuadrilla. El montador queda respondón y chiva, +15 protección por 3 turnos. |
|  | **Toro suelto** | +2 velocidad · +4 crítico · +1 daño | *Entrada Brava*: Embestida de montador con todo el peso: fuerte y a donde duele.<br>*Patada de Corral*: Patada de corral a cualquiera de los dos de adelante: lo manda una posición para atrás y lo puede dejar atarantado. |
| Guachimán Jubilado | **Portón cerrado** | +5 PV · +6 protección | *Escudo de Barrio*: Se planta delante de un compañero por 3 turnos: recibe los golpes dirigidos a él y queda chiva, con mucha más protección. El aliado queda santiguado: bloquea el próximo golpe. |
|  | **Ronda de madrugada** | +2 precisión · +4 crítico | *Ronda Nocturna*: Linterna a la cara y golpe certero: +40% de daño a fichados y puede aturdir.<br>*Silbatazo*: Pitazo y bastonazo con ganas: casi nunca falla. El pitazo deja al enemigo fichado. |
| Médica Josefina | **Sala de emergencias** | +3 velocidad · +3 PV · +10 % resist. estrés | *Triage Urbano*: Atención de emergencia: cura muchísimo al aliado elegido y lo deja sobado, +3 PV por turno durante 3 turnos, y santiguado: bloquea el próximo golpe.<br>*Desfibrilar*: Devuelve a la vida al que está Al Borde: lo cura bien y lo calma. Le quita lo atarantado y el susto. |
|  | **Brigada de salud** | +4 PV · +10 % resist. estrés | *Triage Urbano*: Atención para toda la fila: cura a toda la cuadrilla y la deja sobada, +1 PV por turno durante 3 turnos.<br>*Antibiótico de Guardia*: Una pastilla para cada uno: quita sangrado y veneno a toda la cuadrilla, la cura un poco y la calma. |
| Curandero Nicoyano | **Rezo de novena** | +3 PV · +10 % resist. estrés | *Rezo de Nicoya*: Un rezo largo y sin apuro: cura y calma a toda la cuadrilla. Deja a todos sobados: +1 PV por turno durante 2 turnos. |
|  | **Cobros del más allá** | +2 precisión · +7 crítico · +2 daño · +3 PV · +10 % resist. estrés | *Deuda Espiritual*: Cobra la deuda con intereses. Le cuesta un poquito de estrés; si con eso lo tumba, se cura y se calma. Lo puede dejar envenenado y salado (menos precisión y daño).<br>*Rezo de Nicoya*: Reza rapidito y con el cuaderno de cuentas abierto: lo que le cobró al espanto se reparte. Cura a toda la cuadrilla y la calma un poco. |
| Exorcista de Barrio | **Exorcismo mayor** | +4 crítico · +1 daño | *Expulsión*: ¡Fuera de aquí! Golpe santo, con daño sagrado, que puede aturdir.<br>*Liturgia de Hierro*: Rosario de hierro en la mano, rezo en la boca: daño sagrado. +40% de daño a fichados. |
|  | **Rosario en familia** | +3 PV · +10 % resist. estrés | *Círculo de Tiza*: Tiza bendita en el piso y todos adentro: alivia el estrés de la cuadrilla, le quita el susto y la deja chiva, +8 protección por 3 turnos.<br>*Sal de Protección*: Un círculo de sal alrededor del aliado elegido: queda en guardia y mucho más tranquilo. Además lo deja santiguado: bloquea el próximo golpe. |
| Chamán Bribri | **La voz de la montaña** | +2 precisión · +3 crítico | *Raíces Vivas*: Las raíces del monte salen del suelo, lo jalan hacia adelante y lo pueden dejar amarrado y envenenado.<br>*Susurro de Sibú*: El monte habla por su boca, y el espanto oye. Daño sagrado, +45% a fichados; lo puede dejar atarantado. |
|  | **La palabra de los mayores** | +4 PV · +10 % resist. estrés | *Llamado Ancestral*: Llama a los que cuidaron estas montañas antes: la cuadrilla se calma, pierde el susto y queda chiva, +12 protección por 3 turnos. |
| Maestra de Escuela Rural | **El lapicero rojo** | +2 precisión · +1 daño | *Tarea Pendiente*: Tarea larguísima y para mañana temprano: queda salado, -10 precisión y -15% de daño por 3 turnos.<br>*Regla en Mano*: Un reglazo de madera en la mano, como en los tiempos de antes: puede dejarlo atarantado, y seguido. |
|  | **El cuadro de honor** | +2 velocidad · +10 % resist. estrés | *Clase de Repaso*: Repasan juntos lo que ya saben hacer bien: la cuadrilla se calma y queda chiva, +6 precisión, +10% de daño y +3% de crítico por 3 turnos.<br>*Lista de Asistencia*: ¡Presente! Pasa lista y nadie se queda atrás: toda la cuadrilla se calma y queda chiva, +3 velocidad y +4 esquiva por 3 turnos. |
| Pistero de Motocross | **Curva cerrada** | +4 crítico · +1 velocidad | *Derrape*: Mete el derrape bien cerrado y entra de frente: golpea donde duele, puede dejarlo sangrando y avanza una posición. |
|  | **Nube de polvo** | +4 esquiva · +10 % resist. estrés | *Patinazo*: Pega y se tira para atrás en un patinazo que embarra a los dos de adelante: retrocede una posición y pueden quedar salados, -8 precisión.<br>*Pita de Aviso*: Pita dos veces y levanta el polvo: la cuadrilla queda chiva, +2 velocidad y +7 esquiva por 3 turnos. |
| Cazadora de Cerro | **Ojo de tigrillo** | +4 crítico · +2 precisión | *Disparo de Sendero*: Un tiro limpio con la escopeta vieja, sin apuro: muy preciso, y +25% de daño a fichados.<br>*Marca de Presa*: Le apunta a la presa y ya no le quita el ojo: queda fichado, y quien apunta queda chiva, +12% crítico y +10% de daño por 3 turnos. |
|  | **Monte cerrado** | +4 esquiva · +1 velocidad | *Trampa de Lazo*: Lazo de alambre y estacas debajo de la hojarasca: casi siempre queda amarrado y sangrando feo.<br>*Vista de Águila*: Se sube a una piedra y dice por dónde pisar: la cuadrilla queda chiva, +5 precisión y +5 esquiva por 3 turnos, y por 3 peleas tiene 40% de ver las salas de más allá al entrar a una nueva. |
| Artesano de Sarchí | **El taller de carretas** | +4 PV · +10 % resist. estrés | *Herramienta Fina*: Reparte las gubias finas y remienda los cueros: la cuadrilla queda chiva, +4 precisión y +10 protección por 3 turnos, y por 3 peleas desarma trampas con +25%.<br>*Pulido de Reliquia*: Le saca brillo a los chunches del compañero con cera y un trapito: lo calma y sus accesorios rinden el doble por 3 turnos. |
|  | **El mazo pesado** | +3 daño · +6 crítico · +3 PV | *Mazazo de Taller*: El mazo grande, el de las ruedas, a dos manos o por el aire: ignora parte de la protección y lo puede dejar atarantado.<br>*Brochazo de Carreta*: Le tira el tarro entero, rojo y amarillo con flores: queda fichado y salado, -8 esquiva. Así no hay quien lo pierda de vista. |
| Cafetalera | **Café de altura** | +1 velocidad · +10 % resist. estrés | *Café Chorreado*: Café de altura chorreado ahí mismo: la cuadrilla se calma y queda chiva, +3 velocidad, +10% de daño y -20% estrés recibido por 3 turnos.<br>*Mano Firme*: Con la misma mano que escoge el grano bueno: cura y calma al aliado elegido y le quita sangrado, veneno, quemaduras, lo salado, el amarre y el susto. |
|  | **La cosecha grande** | +5 crítico · +3 daño · +3 PV | *Tajo de Podadera*: La podadera de los cafetos, afilada para la temporada y amarrada a una vara: casi siempre lo deja sangrando.<br>*Cajuelazo*: Le tira una cajuela llena de café maduro, bien colmada: lo puede dejar atarantado. |
| Pescador del Pacífico | **Marea roja** | +4 crítico · +2 precisión · +1 daño | *Corte de Escama*: El corte rápido del muelle, pero hondo: casi siempre lo deja sangrando feo.<br>*Garfiazo*: El garfio con que sube los pargos a la lancha, y al sacarlo es peor: puede dejarlo sangrando. |
|  | **Nudo marinero** | +3 PV · +4 protección | *Anzuelo Profundo*: Tira la cuerda con el anzuelo grande y la asegura: lo jala dos posiciones hacia adelante, queda fichado y puede quedar amarrado y salado, -8 precisión.<br>*Churchill del Paseo*: Churchills del Paseo para todos, con doble leche en polvo: alivia el estrés de la cuadrilla y la deja chiva, +2 velocidad y +6 protección por 3 turnos. |
| Sabanero de Guanacaste | **Doma brava** | +4 crítico · +1 precisión | *Espuela Corta*: Una patada con la espuela por donde no hay cuero: ignora el 80% de la protección, y +30% de daño a enemigos grandes.<br>*Garrochazo*: La garrocha de arrear ganado, punta de hierro por delante: +25% de daño a las bestias y a los enemigos grandes. |
|  | **El canto de la bajura** | +1 velocidad · +3 PV | *Canto de Arreo*: El canto largo con que se arrea el ganado al corral, y todos lo siguen: la cuadrilla se calma y queda chiva, +15% de daño y +3 precisión por 4 turnos.<br>*Lazo de Sabana*: Lo enlaza como a novillo en la bajura: lo jala una posición hacia adelante y casi siempre lo deja amarrado. |

## Las historias de cada oficio (P9-30)

From Resolución 4 (`quests.min_level`) a hero has something to tell. The town shows a note until it is read; the card is also in the hero sheet and on the mission board. The story is one short mission of its own (rooms, choices and names that belong to that class; doc 13 §3.10), with the hero in the party, and it ends in a choice. Data: `data/class_quests.json`. Texts are Spanish, right for a man or a woman (doc 08), with `{name}` for the hero.

- **Once per hero, not per campaign.** Two Campesinos each live the story, may end it differently, and each get their own copy of what it leaves. It is the hero's story, not the class's.
- **The memento** is an accessory only that class can wear (`class_only`), one of these per hero at a time. It has no price: never sold, stolen, dropped, given or found. It is put on at once if there is a free place, else it waits for one or for room in the alforja. A dismissed hero leaves it in the hacienda, where another of the class can wear it. It is about as strong as a good Feria trinket plus a small twist that fits the ending.
- **Not finished** (abandoned, the party fell, or the one they were bringing back was lost): it can be tried again after 3 full weeks (`quests.retry_weeks`), as often as needed. The wait is set when the party leaves, so every way home is covered.
- **The hero dies**: the story ends there. If the others finish the mission anyway they are paid, and there is no memento. Brought back by the Día de los Difuntos, a hero keeps their story as it was, memento included.
- A story never clears a region, gives a memory or replaces the week's offers.

| Class | Quest | The story | The choice | a: first ending | b: second ending |
|---|---|---|---|---|---|
| Campesino Machetero | *La cuenta de los jornales* (Sótanos de la Hacienda) | Nine peons who died unpaid still work under the hacienda. The hero kept the tally of their days for years. | Pay the nine dead one by one and let them rest, or take the envelopes up to their widows while they keep digging. | **Cuaderno saldado**: Las cuentas claras pesan menos: +4 PV y +10% de resistencia al estrés; empieza cada pelea con ánimo (+4% protección, 2 turnos). | **Sobre de jornales**: Sin abrir. Hay cosas por las que se sigue volteando tierra: +2 daño y +10% de resistencia al golpe de gracia. |
| Abuela Sabia | *Uno, dos, tres por Nachito* (Bosque Nuboso Maldito) | Raised seven, says seven, sets eight plates. The eighth is Nachito, lost forty years ago in a game of hide and seek nobody ever ended. | Take him home (he walks with the party and can run off) still not knowing, or tell him the truth and stay until he sleeps. | **Bolincha de Nachito**: Rueda sola hacia donde hay peligro: +2 velocidad y +3 esquiva. | **Cobija de retazos**: Ocho retazos, uno por cada quien: +5 PV y +12% de resistencia al estrés; protege del hielo. |
| Tecnólogo Errante | *Tiquete 4471* (Pueblo Fantasma de Cartago Viejo) | Closed ticket 4471 as "could not reproduce": the old exchange still connects the dead at 3 a.m. Now it is the hero's mother calling. | Say goodbye and pull the breaker, or fight the Escribano for the switchboard and leave one line open from 7 to 8. | **Fusible de la central**: Quemado por una buena causa: +2 crítico y +2 daño; protege del rayo. | **Teléfono de disco**: Siempre hay alguien del otro lado que avisa: +2 precisión y +8% de resistencia al estrés; le cuenta los secretos de los enemigos. |
| Montador de Toros | *Siete segundos y pico* (Cañaverales Profanados) | The night Chispa died it was the hero's turn to ride; they said it was the knee. The bull still circles in the cane, short of the eighth second. | Ride him to eight in the turn that was theirs, or open the gate nobody ever opened for him. | **Espuela de Chispa**: Ocho segundos completos: +2 daño y +2 crítico. | **Cencerro del Tercer Aviso**: Ya no suena, y así se anda mejor: +4 PV, +3% protección y +40% de resistencia a los empujones. |
| Guachimán Jubilado | *Sin novedad* (Sótanos de la Hacienda) | Thirty-one years of night shifts and the relief never signed: Chalo went down to check a noise at three and the hero wrote "nothing to report" and went home. | Sign the relief and let Chalo keep the post for ever, or cross out "nothing to report", write the truth and let Chalo clock out. | **Linterna del relevo**: Alumbra parejo, como quien ya cumplió: +3 precisión y +12% de resistencia al estrés. | **Libro de novedades**: Todo anotado, con hora y firma. A quien sabe lo que viene no lo agarran: +5% protección, +2 PV y +25% de resistencia a quedar atarantado. |
| Médica Josefina | *Cupo para las seis* (Pueblo Fantasma de Cartago Viejo) | Don Rafael queued from four in the morning and was told "tomorrow" nine times. It was treatable. He is still first in a line of forty at a clinic closed thirty years ago. | Give him the full hour he never had, truth included, or see all forty for two minutes each, him among them. | **Expediente de don Rafael**: Nunca más un «mañana»: +3 velocidad, +3 PV y +5% de resistencia al estrés. | **Ficha número uno**: Dos minutos bien usados: +5 PV y +2% crítico; empieza cada pelea con pie firme (+2 velocidad, 2 turnos). |
| Curandero Nicoyano | *Agua milagrosa* (Cañaverales Profanados) | The Agua Milagrosa was guaro with cinnamon, and doña Amparo left her blood pressure pills for it. The dead now sell it in the cane, with the hero's face on the label. | Tell doña Amparo there never was a recipe, or cook a real remedy with her and let her believe the first one only lacked something. | **Botella vacía**: Sin etiqueta y sin mentira. Pesa menos: +15% de resistencia al estrés, +3 PV y +25% de resistencia al susto. | **Recetario de Amparo**: Para la tos, y para nada más. Bueno, para el veneno también: inmune al veneno, +2 precisión y +3 PV. |
| Exorcista de Barrio | *Tres golpecitos* (Pueblo Fantasma de Cartago Viejo) | The first door the hero ever sealed had don Memo, from the hardware shop, on the wrong side: he had brought them coffee. He has played dominoes with the demon for twenty years. | Open, and fight what comes out with him, or seal it properly at his own request, with a small hole for the thermos. | **Doble seis de don Memo**: La ficha que cierra el juego: +2 daño y +2 crítico; protege de la oscuridad. | **Tiza del buen sello**: Un círculo sin un solo error: empieza cada pelea en estado santiguado; +4 PV y +8% de resistencia al estrés. |
| Maestra de Escuela Rural | *Quedamos en la M* (Bosque Nuboso Maldito) | Three night pupils who were never on the register: a duende who copies, a howler monkey who shouts the vowels and a peon dead since 1911 who signs with a cross. The Ministry closed the school at the letter M. | Hand out the diplomas so they can fend for themselves, or make them repeat the year and keep the school open. | **Diploma en blanco**: Para quien haga falta: +2 velocidad, +2 precisión y +5% de resistencia al estrés. | **Campana de recreo**: Cuando suena, todos a sus puestos: +4 PV y +10% de resistencia al estrés; empieza cada pelea con impulso (+4 esquiva, 2 turnos). |
| Pistero de Motocross | *Once minutos* (Ruinas Volcánicas) | A medicine for Karol's father arrived eleven minutes late because the hero stopped to race for one kilometre. And won. The bag was never delivered. | Tell Karol about the race, or let her keep believing the road was bad and carry it alone. | **Casco abollado**: Se le ven todas las caídas, y la que más pesa no fue de la moto: +4% protección, +4 PV y +6% de resistencia al golpe de gracia. | **Bombillo del corredor**: Alguien dejó la luz encendida: +2 velocidad, +2 esquiva y +5% de resistencia al estrés. |
| Cazadora de Cerro | *Catorce trampas* (Bosque Nuboso Maldito) | Fourteen traps laid for a landowner's money; twelve taken back. The old wildcat she once let go is in the last one. | Open the iron by hand so he lives on three legs, or end it with one good shot, as she was taught. | **Mechón del Manchado**: Tres patas, y nadie lo alcanza: +2 velocidad y +4 esquiva. | **Cartucho sin usar**: Uno solo, y bien puesto: +3 crítico y +2 precisión. |
| Artesano de Sarchí | *La rueda sin firma* (Pueblo Fantasma de Cartago Viejo) | The Carreta sin Bueyes limps through town on the best wheel the hero ever made, unsigned because the cedar was stolen from the church. | Mend it and sign it in front of everyone, or take it apart and give the cedar back as a plain bench nobody will know is theirs. | **Pincel de la firma**: Quien firma responde: +3 precisión y +2 crítico. | **Astilla de cedro**: Madera devuelta. Aguanta callada: +4% protección, +10% de resistencia al estrés y +20% de resistencia a lo salado. |
| Cafetalera | *Doble fondo* (Ruinas Volcánicas) | At nine the hero saw the false bottom in the measuring box, and was given a mint to say nothing. The pickers have been trying to fill it for forty harvests. | Put the basket on Baltasar until he gives back the last grain, or break the box and let everyone go, him too. | **Cajuelita cabal**: Mide lo que mide, ni un grano menos: +2 daño, +2 precisión y +2 PV. | **Confite de menta**: Nadie se lo va a comer: +15% de resistencia al estrés y +4 PV; protege del fuego. |
| Pescador del Pacífico | *La suerte prestada* (Sótanos de la Hacienda) | The hero's luck was lent by a well-spoken red snapper, and it was everyone else's. Now there is sea water under the hacienda. | Carry don Pargo to the river in a bucket and learn to fish like anybody, or take on the job of handing the luck round and never have any. | **Escama de don Pargo**: No da suerte. Es de recuerdo: +1 daño y +3 PV; protege del agua. | **Cuerda de los treinta y siete nudos**: Un nudo por cada quien: +3% protección y +2 PV; empieza cada pelea con ganas (+2 velocidad, 2 turnos). |
| Sabanero de Guanacaste | *La pieza sin terminar* (Cañaverales Profanados) | "I'll be right back, I'm going to tie up the horse": nineteen years ago, in the middle of a dance with Chayo. The marimba still plays the first half of the piece. | Dance to the last note and let Chayo rest, or call for another one and have a dance every year. | **Baqueta de marimba**: Marca el compás hasta la última nota: +2 velocidad y +1 daño; empieza cada pelea con ritmo (+3 precisión, 2 turnos). | **Flor de Chayo**: No se marchita mientras haya baile pendiente: +4 PV, +8% de resistencia al estrés y +8% de resistencia al golpe de gracia. |
| Chamán Bribri | *Las estacas* (Bosque Nuboso Maldito) | Sixty years ago the hacienda moved its boundary stakes at night and kept a piece of forest the hero's family looked after. Seven times the grandmother went to complain; seven times she was given an appointment. | The community talks it over and asks what the party will keep to: come and look after the forest with them, with no line, or sign the paper that gives the land back. | **Jícara para el cacao**: Se comparte, y se devuelve el sábado: +15% de resistencia al estrés, +4 PV y +20% de resistencia al susto. | **Mapa corregido**: La línea, donde siempre fue: +2 precisión, +2 velocidad y +15% de resistencia a las trampas. |

**For cultural review (doc 08 §6):** the Chamán Bribri's story, *Las estacas*, has to be read by a Bribri reader before release. It is about land, water and neighbours: it shows no ceremony and invents none, the cacao is only a drink that is shared, the hacienda is the one at fault, and the decision belongs to the community, not to the hero or the party.

## Voices (P9-11b)

How each class talks in `data/barks.json` (87 lines each since P4-04d, at least 5 for every moment, on top of the shared ones). Rules for the lines: doc 08 §2.1. Usted unless noted.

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

**Signature skills** (P4-04d, `signatures` in `data/barks.json`): using the skill a class is known for may get a line of its own. Campesino Machetero: *Golpe de Faena* · Abuelo Sabio: *Sopa Milagrosa* · Tecnólogo Errante: *Dron Casero* · Montador de Toros: *Entrada Brava* · Guachimán Jubilado: *Escudo de Barrio* · Médico Josefino: *Triage Urbano* · Curandero Nicoyano: *Rezo de Nicoya* · Exorcista de Barrio: *Círculo de Tiza* · Chamán Bribri: *Raíces Vivas* · Maestro de Escuela Rural: *Lista de Asistencia* · Pistero de Motocross: *Derrape* · Cazador de Cerro: *Marca de Presa* · Artesano de Sarchí: *Brochazo de Carreta* · Cafetalero: *Café Chorreado* · Pescador del Pacífico: *Churchill del Paseo* · Sabanero de Guanacaste: *Canto de Arreo*.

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
