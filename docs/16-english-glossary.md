# English glossary (P9-90a)

Fixed terms and voice for `locale/en.po`. The Spanish text in the code and `data/` is the source; doc 08 sets the tone in both languages. If a term is not here, look for it in `en.po` first (`grep -i -B1 -A1`), then choose and add a row. Never translate the same term two ways.

## 1. How to translate

1. `python3 tools/check_translation.py` shows what is left per file (`code` = scripts and scenes, the rest = `data/<file>.json`).
2. `python3 tools/check_translation.py --todo items --out /tmp/b.json --limit 200 > /tmp/b.txt` writes a numbered batch, grouped by id. Fuzzy entries show a guess after `->`; answer them too.
3. Answer in a text file, same numbers: `12 | Holy water`. One line each, `\n` for a line break, ` || ` between the two forms of a plural. Leave out what you can't settle.
4. `python3 tools/check_translation.py --merge /tmp/b.json /tmp/answers.txt` fills `en.po` and refuses broken placeholders. Commit only `locale/en.po`.

Rules the checker enforces: the same `%d` / `%s` / `%%` **in the same order** (GDScript can't reorder them, so turn the sentence around: "%s's skills (Resolve %d)"), the same `{balance.path}` numbers and `[b]` tags, spaces and line breaks at both ends, a title line before `\n`, both plural forms.

## 2. Voice

- Dry, dark, short. The narrator is tired and has seen worse. No exclamation marks unless the Spanish shouts.
- **Second person** to the player ("Your crew", "You bought…"). Spanish *usted* and *vos* are both "you". The crew is "they". An unknown hero is "they / them / their", never "he or she".
- Clear first, joke second. If a pun dies in English, write another joke about the same thing, or none. Never explain the joke.
- Natural English over literal: *¡Qué nivel!* is "Now that is class!", not "What a level!".
- No Darkest Dungeon lines or coinages: not "Death's Door", "Deathblow", "Affliction", "Afflicted", "Resolute", "Stalwart", "torchlight", "hamlet", "stagecoach", "trinket", and nothing that echoes its narrator ("Remind yourself that overconfidence…").
- American spelling (armor, gray, color). Sentence case in text and buttons ("New campaign"); **Title Case** for proper names: items, skills, enemies, buildings, classes, statuses, upgrades, traits, places.
- Straight quotes " " for speech (Spanish « »). Keep `—`, `·`, `₡`, `×` as they are. No `¿ ¡`.
- Fit the space: buttons and chips no longer than the Spanish where possible. Use the short stats of §4.
- Dignity rules of doc 08 §3 apply. Bribri, Afro-Caribbean and rural people are never the joke.

## 3. What stays in Spanish

| Keep | Notes |
|---|---|
| Folklore with a name of its own: **Cadejo, Segua, Llorona, Tulevieja, duende** | Gloss once, in the description or the Glossary, in a few words ("the Cadejo, the black dog that follows drunks home"). Adjectives around the name are translated: Black Cadejo, The Segua of the Mist, La Llorona of the River, Cellar Duende |
| Folklore whose name is a plain phrase | **Translated**: The Oxless Cart, The Headless Priest, The Old Man of the Woods, The Faceless Bell Ringer |
| Food and drink: **gallo pinto, guaro, agua dulce, tamal, chicharrón, cajeta, resbaladera, guarapo, Churchill** | Gloss in the item's description only ("guaro, cane liquor"). Plain things are translated: coconut water (*agua de pipa*), hand-poured coffee (*café chorreado*), linden tea (*té de tilo*) |
| Objects with no English word: **chonete, marimba** | Everything with an English word is translated: scapular (*escapulario*), rope (*mecate*), odds and ends (*chunches*) |
| Places: **hacienda, pulpería, cantina, barrio**, EBAIS, all towns, volcanoes, rivers and institutions (ICE, OIJ, San Juan de Dios) | *pulpería* = corner store, *EBAIS* = neighborhood health post; gloss in the Glossary and the building text |
| **colones** / ₡, **Pura Vida** mode, "Darkest Tico", hero names | |
| **la Negrita** | "la Negrita, the little black Virgin of Cartago"; always respectful |
| *sabanero* | Guanacaste cowhand; the class keeps the word |

Everything else, monsters' skills included, is translated. Skill puns get an English line in the same spirit (*La cuenta, por favor* → "The Bill, Please").

## 4. Core terms

| Spanish | English | | Spanish | English |
|---|---|---|---|---|
| el abuelo | Grandfather (a name, capital) | | la abuela (objects) | Grandma |
| cuadrilla | crew | | héroe | hero |
| expedición | expedition | | encargo / objetivo | job / objective |
| alforja | saddlebag | | espacio | slot |
| Luz | Light | | candela (carried) | candle |
| fogata, acampar | campfire, make camp | | leña | firewood |
| puntos de respiro | respite points | | emboscada | ambush |
| estrés | stress | | aliviar estrés | relieve stress |
| Quebranto, salir del quebranto | Breakdown, get over their breakdown | | Virtud | Virtue |
| Colapso | Collapse | | Resolución (level) | Resolve |
| Al Borde | On the Brink ("is On the Brink") | | Golpe de gracia | Last Breath (the survival roll) |
| posición | position | | rango (skill, gear) | rank |
| Guardia, ponerse en guardia | Guard, go on guard | | Moverse / Pasar / Retirada | Move / Pass / Retreat |
| empujar / jalar / revolver | push / pull / shuffle | | Empujones (resistance) | Shoves |
| golpe crítico | critical hit, crit | | turno / ronda | turn / round |
| rasgo bueno / malo | good / bad trait | | enfermedad | illness |
| fijar (a trait) | lock in | | fijar (a camp skill) | pin |
| Reliquias del Abuelo | Grandfather's Relics; short: Relics | | Fragmentos Infernales | Infernal Shards; short: Shards |
| arma / armadura / accesorio | weapon / armor / accessory | | consumible | consumable |
| curiosidad | curio | | lugar extraño | strange place |
| trampa, desarmar | trap, disarm | | botín | loot |
| jefe, mini-jefe, élite | boss, mini-boss, elite | | mejora | upgrade |
| goma | hangover | | salado (adj.) | jinxed |
| el Portón, Llave del Portón | the Gate, Gate Key | | el pacto / el trato | the pact / the deal |
| la bodega (hacienda) | the cellar | | zafra / trapiche | cane harvest / sugar mill |
| espanto | haunt (noun) | | penado | condemned |
| Glosario / Diario del abuelo | Glossary / Grandfather's Journal | | temporada | season |

**Stats** (full, short): PV → HP (Max HP) · Precisión → Accuracy, Acc · Esquiva → Dodge · Velocidad → Speed, Spd · Crítico → Critical, Crit · Protección → Protection, Prot · Daño → Damage · Estrés recibido → stress taken · Resist. → Resist / resistance · trampa (skill) → trap disarming · botín % → loot · explorar salas → room scouting.

**Percent:** "+5% damage", no space. Code glues numbers to `% daño` labels; the rule entry `i18n:percent` removes the space, so labels stay as "% damage".

**Pieces the code joins:** a label like `de daño máximo` follows a number ("+1 maximum damage"); status names are lower-cased inside sentences ("is no longer dazed"), so **a status name must work as a predicate**: "X is ___".

## 5. Statuses

| Spanish | English | | Spanish | English |
|---|---|---|---|---|
| Sangrado | Bleeding | | Al cuido | Guarded |
| Envenenado | Poisoned (resistance: Poison) | | Cuidando | Guarding |
| Quemado | Burning | | Respondón | Talking Back |
| Atarantado | Dazed | | Sobado | Mending |
| Espabilado | Wide Awake | | Santiguado | Warded (the act: "makes the sign of the cross") |
| Salado | Jinxed | | Agazapado | Lying Low |
| Fichado | Marked | | Amarrado | Tied Down |
| Susto | Spooked | | Embargado | Repossessed |
| Chiva | Fired Up | | En guardia | On Guard |
| Encarrerado | On a Roll | | Al Borde / Convaleciente | On the Brink / Convalescent |

**Breakdowns:** Paranoia, Cowardice (Cobardía), Blind Rage (Ira ciega), Bravado (Bravata), Despair (Desesperanza), Nerves (Nervios), Fatalism (Fatalismo).
**Virtues:** Serenity (Serenidad), Grit (Firmeza), Courage (Valentía), Sharp Eye (Puntería), Hope (Esperanza), Vigor, Selflessness (Abnegación).

## 6. Levels, Light, elements, families

- **Resolve levels:** Novato Greenhorn · Aprendiz Apprentice · Baquiano Pathfinder · Veterano Veteran · Maestro Master · Campeón Champion · Leyenda Legend.
- **Difficulties:** Apprentice · Veteran · Champion. Boss variants: "Veteran variant", "Champion variant".
- **Light tiers:** Radiante Bright · Tenue Dim · Penumbra Gloom · Oscuro Dark · Negro Pitch Black.
- **Elements:** Fuego Fire · Hielo Ice · Rayo Lightning · Agua Water · Tierra Earth · Viento Wind · Sagrado Holy · Oscuridad Darkness. "Weak to / Resists / Immune to".
- **Families** (name; in a sentence): Espanto folclórico → Folk Haunt; haunts · Culto del Portón → Cult of the Gate; the Cult of the Gate · Bestia maldita → Cursed Beast; beasts · Penado de la hacienda → Condemned of the Hacienda; the condemned · Ente infernal → Infernal; infernals.

## 7. Places

| Spanish | English | Short |
|---|---|---|
| Hacienda del Abuelo | Grandfather's Hacienda | the hacienda |
| Iglesia Vieja | Old Church | the church |
| Casa Comunal de Oficios | Trades Hall | |
| Clínica de Espantos | Clinic of Frights | the Clinic; its ward for wounds is the EBAIS |
| Terminal de Buses de Sarchí | Sarchí Bus Terminal | the terminal |
| Taller de Herrería y Carretas | Smithy and Cart Workshop | the workshop |
| Pulpería La Hacienda | Pulpería La Hacienda | the pulpería |
| Cantina del Centro | Downtown Cantina | the cantina |
| Feria Nocturna | Night Market | the Market |
| Guardabosques del Arenal | Arenal Rangers | the rangers |

Upgrades named in UI text: Maestría de Oficio Trade Mastery · Forja de Machetes Machete Forge · Chapería de Armaduras Armor Plating · Fragua Infernal Infernal Forge · Puesto de Medianoche Midnight Stall · Sala de Pacientes Patients' Ward. Building names appear after "the" ("at the Old Church"), so they carry no article.

**Regions:** Sótanos de la Hacienda Hacienda Cellars · Bosque Nuboso Maldito Cursed Cloud Forest · Cañaverales Profanados Profaned Cane Fields · Pueblo Fantasma de Cartago Viejo Ghost Town of Old Cartago · Ruinas Volcánicas Volcanic Ruins · El Portón del Pacto The Gate of the Pact.

**Bosses** (article "The", which the code lower-cases mid-sentence): The Sunken Butler · The Segua of the Mist · The Ash Foreman · The Faceless Bell Ringer · The Crater Smith · Grandfather's Pact. The three notaries: The Notary of the Ink / the Seal / the Signature.

## 8. Classes

| Spanish (m / f) | English (m / f) |
|---|---|
| Campesino Machetero / Campesina Machetera | Machete Farmhand |
| Abuelo Sabio / Abuela Sabia | Wise Abuelo / Wise Abuela |
| Tecnólogo / Tecnóloga Errante | Wandering Techie |
| Montador / Montadora de Toros | Bull Rider |
| Guachimán Jubilado / Guachimana Jubilada | Retired Watchman / Retired Watchwoman |
| Médico Josefino / Médica Josefina | San José Medic |
| Curandero Nicoyano / Curandera Nicoyana | Nicoya Healer |
| Exorcista de Barrio | Barrio Exorcist |
| Chamán / Chamana Bribri | Bribri Shaman |
| Maestro / Maestra de Escuela Rural | Country Schoolteacher |
| Pistero / Pistera de Motocross | Motocross Racer |
| Cazador / Cazadora de Cerro | Hill Hunter |
| Artesano / Artesana de Sarchí | Sarchí Artisan |
| Cafetalero / Cafetalera | Coffee Grower |
| Pescador / Pescadora del Pacífico | Pacific Fisher |
| Sabanero / Sabanera de Guanacaste | Guanacaste Sabanero / Guanacaste Sabanera |

## 9. Recurring questions

- **Item names:** English word order, Title Case: Holy Water, Carnival Firecracker (*bombeta de turno*; *turno* = village fair), Rue Bundle, Cadejo Fang, Grandfather's Pocket Watch, Machete of Cartago, Gate Dagger. *De Zarcero*, *del Irazú* and the like go in front: Zarcero Poncho, Irazú Knife.
- **Grandfather's Spectacles** (*Lentes del abuelo*) is named by the enemy panel: use exactly that.
- **Enemy skill names** are what the player reads in the log: "%s uses %s." Two or three words, no final period.
- **Descriptions** start with a capital and end with a period, no subject when the Spanish has none ("Removes jinxed.").
- **Summon and phase texts** in `enemies.json` that follow a name ("%s %s: %s arrives.") are third-person verb phrases, lower case.
- **Side-effect texts** (`%s vuelve en paz…`) keep `%s` first when they can; it is the hero's name, so use "they".
- **Curio choices** are short imperatives ("Drink from it", "Leave it alone"); outcomes are past or present to match the Spanish.
- **Real saints and prayers:** the usual English names (Saint Isidore, Our Father, rosary, novena).
- **Money:** "250 ₡", number first, as in Spanish.

## 10. Terms added while translating the data (P9-90b)

| Spanish | English | Notes |
|---|---|---|
| mandador / capataz | overseer / foreman | Mandador en pena → Restless Overseer; El Capataz de Ceniza → The Ash Foreman. *Mandador* as an object is a whip |
| peón, penado (enemy name) | peon, Condemned … | Peón penado → Condemned Peon; class names say Farmhand |
| … del Portón (enemies) | Gate … | Gate Altar Boy, Gate Lookout, Gate Prayer Leader, Gate Brother, Gate Warden; but The Heart of the Gate |
| Enemies named in the plural | a singular group | Granary Rat Pack, Cane Rat Pack, May Leafcutter Swarm, Belfry Bat Swarm, Crater Imp Gang, Ash Vulture Flock, so "%s uses %s." reads right |
| los de adelante | the front row | |
| queda chiva / sangrando / fichado… | leaves them fired up / bleeding / marked… | statuses are lower case inside sentences, except On the Brink |
| … a fichados | … to marked enemies | |
| Un compañero / Compañeros / Cuadrilla / Propio (camp skills) | One crewmate / Crewmates / Crew / Self | |
| quita todo mal | removes every ailment | |
| embargo, embargar | repossession, repossess | |
| la romería | the pilgrimage | to the Basilica in Cartago |
| ruda / sábila / guayabo / pejibaye | rue / aloe / guava wood / peach palm | |
| boyero, chuzo | oxherd, goad | |
| ánimas | souls | Procession of Souls, Brotherhood of Souls |
| cupo (activities) | place | |
| chances, pegar el chance | the numbers, hit the numbers | the illegal lottery |
| cimarrona | brass band | |
| danta / mono congo / zompopa | tapir / howler monkey / leafcutter ant | *tigrillo* stays |

## 11. World and story terms (P9-90c)

Curios, traps, town events, regions, story, hints and the Glossary.

| Spanish | English | | Spanish | English |
|---|---|---|---|---|
| libreta del abuelo | Grandfather's notebook | | Página del contrato | Page of the Contract |
| Badajo de la campana | Bell Clapper | | Llave sin dientes | Toothless Key |
| Los Tres Notarios del Pacto | The Three Notaries of the Pact | | El Corazón del Portón | The Heart of the Gate |
| patrón (said to Grandfather) | patrón | | candela, vela | candle |
| el jefe errante | the roaming boss | | se crece (Virtue) | rises to it |
| encargo (the pay) | the job (the pay for the job) | | amuleto maldito | cursed charm |
| la Caja (health service) | Social Security | | ley seca | dry law |
| limpia (con ruda) | cleansing (with rue) | | botija | jar of gold |
| tapa de dulce | block of raw sugar | | libro de fiados | credit ledger |
| promesa (to a saint) | vow | | peones (in prose) | farmhands, hands |
| cabildo | town hall | | atrio | churchyard |
| nicho / campanario | niche / belfry | | cañal, surco | cane field, furrow |
| galera de peones | harvesters' bunkhouse | | bahareque | wattle and daub |
| rebozo | shawl | | jicotes | wild bees |

- **Sentence case** for rooms, traps, hazards, curios, town events and the titles of hints and Glossary entries ("Hidden snare", "Truckers' strike"). **Title Case** for story chapters, memories, mutations, endings, act names, and the named effects curios and traps leave on a hero ("Rue Cleansing", "Twisted Ankle").
- **UI names quoted in a text** must be the button's own words in `en.po` ("Short run", "Explore everything", "Set out on an expedition", "Snuff the candle").
- **Buildings in short form are lower case** mid-sentence: the church, the cantina, the terminal, the workshop, the pulpería. The Clinic and the Market keep their capital.
- The crew in curio outcomes is "they"; the single unlucky hero is "someone".

## 12. Terms of the P9 texts (P9-90e)

UI and rules:

| Spanish | English | | Spanish | English |
|---|---|---|---|---|
| encargo (mission) | job; "%s job" for a type | | tablero de encargos | the job board; map letter J |
| Corta / Media / Larga | Short / Medium / Long | | partida, espacio | save, slot |
| combo de cuadrilla | crew combo | | ataque anunciado, prepara | announced attack, "is winding up" |
| lugar con maña | place with a trick | | maña | trick |
| camino del oficio | trade path, path | | vínculos | Bonds |
| compadres, comadres | stay in Spanish | | pleito (bond) | feud |
| Archivo Familiar | Family Archive | | Bitácora / libro de novedades | Logbook / duty log |
| Bestiario / Logros | Bestiary / Achievements | | Cementerio, lápida | Hacienda Cemetery, stone |
| recuerdo (quest reward) | keepsake | | vecino | neighbor; townsfolk |
| rebaja / vale | discount / IOU | | mirador | lookout |
| altar profanado / santo de madera | profaned altar / wooden saint | | espanto suelto, rastro | haunt on the loose, tracks |
| building states | Run-down / Back on its feet / In its prime | | ficha (queue), cupo | ticket, slot |

After the campaign: *Otra vuelta* → Another round (a new campaign with clauses) · *cláusula* → clause · *condena* → sentence (the notaries' word, and the number) · *El Pozo sin Fondo* → The Bottomless Well · *piso* → floor · *descanso* → landing · *guardado* (the pay of a floor) → banked · *marca* → record.

| Clause | English | | Clause | English |
|---|---|---|---|---|
| Otra vuelta (the mode) | Another round | | Condena (the number) | Sentence |
| Candelas racionadas | Rationed Candles | | Cuartos clausurados | Sealed Rooms |
| Viático recortado | Reduced Per Diem | | Precio de turista | Tourist Prices |
| Doble diezmo | Double Tithe | | Reliquias en custodia | Relics in Custody |
| Notificación nocturna | Notice Served by Night | | Vigencia prolongada | Extended Validity |
| Cobro por la fuerza | Collection by Force | | Sin apelación | No Appeal |

Gamepad: *mando* → gamepad · *cruceta* → D-pad · *palanca* → stick · *gatillos* → triggers · *Vista* → View; the action ids (`pad_x`, `ui_accept`, `move`) in `en.po` stay as they are.

- **`{he|she}` forms.** Texts about one hero may hold `{word for a man|word for a woman}`: epitaphs, the resident texts that name a fallen hero, and personal quests (`EpitaphsScript.gendered`). The Spanish and English forms need not match in number; `{name}` must appear as often as in the Spanish (the checker counts it). **Hero lines (`barks.json`) only know `{name}`**: write them so they fit anyone. Everywhere else an unknown hero is "they".
- **Hero lines** are at most 60 characters, spoken, one breath. *Mae* stays, for the Techie and the Racer only, once per line at most; *diay*, *pura vida*, *juepucha*, *uepa*, *güipipía* and *uyuyuy, bajura* stay as shouts. The Fisher's *primo* is "cousin", the Watchman's *jefe* is "chief", the Abuela's *mis amores* "my loves".
- **The townsfolk.** Danilo dry, Nury warm ("sweetheart"), Don Arcadio few words, Zobeida sly ("darling"), the Doctor clinical, Zulay in announcements. "I'm not one to gossip" (*no es por contar*), "Let the minutes show" (*consta en actas*). *Don*, *Doña*, *Tata* stay before names.
- **Titles:** Priest of the Old Church, Barkeep of the Downtown Cantina, Shopkeeper of the Pulpería La Hacienda, Dispatcher of the Bus Terminal, Blacksmith of the Smithy and Cart Workshop, President of the Development Association, Doctor of the EBAIS and the Clinic of Frights, Ranger at the Arenal Post, Stallholder at the Night Market, Gravedigger of the Hacienda Cemetery.
- **Animals and food:** coati (*pizote*), paca (*tepezcuintle*), thrush (*yigüirro*), beef stew (*olla de carne*); *jocotes*, *rosquilla*, *casado* and *tigrillo* stay.
- **Saints:** Isidore, Blaise, Roch, Barbara, Cajetan, Jude.

**Personal quests** (story · keepsakes)

| Class | Story | Keepsakes |
|---|---|---|
| Machete Farmhand | The Account of the Day's Wages | Settled Ledger, Wage Envelope |
| Wise Abuela | One, Two, Three on Nachito | Nachito's Marble, Patchwork Blanket |
| Wandering Techie | Ticket 4471 | Exchange Fuse, Rotary Phone |
| Bull Rider | Seven Seconds and Change | Chispa's Spur, Third Warning's Cowbell |
| Retired Watchman | Nothing to Report | Relief Flashlight, Duty Log |
| San José Medic | The Six O'Clock Slot | Don Rafael's File, Ticket Number One |
| Nicoya Healer | Miracle Water | Empty Bottle, Amparo's Recipe Book |
| Barrio Exorcist | Three Little Knocks | Don Memo's Double Six, Chalk of the Good Seal |
| Country Schoolteacher | As Far as the M | Blank Diploma, Recess Bell |
| Motocross Racer | Eleven Minutes | Dented Helmet, Porch Bulb |
| Hill Hunter | Fourteen Traps | Tuft of the Spotted One, Unfired Cartridge |
| Sarchí Artisan | The Unsigned Wheel | The Signing Brush, Cedar Splinter |
| Coffee Grower | False Bottom | Honest Measuring Box, Mint Candy |
| Pacific Fisher | Borrowed Luck | Don Pargo's Scale, Line of Thirty-Seven Knots |
| Guanacaste Sabanero | The Unfinished Tune | Marimba Mallet, Chayo's Flower |
| Bribri Shaman | The Boundary Stakes | Gourd Cup for Cacao, Corrected Map |

**Prey of the hunting jobs:** The Collecting Shade, Overseer Filadelfo, The Crowned Tapir, Tata Barbas, Lucero the Ox, The Tulevieja of the Drain, The Priest of the Crooked Mass, Saint Nobody, Candelillo the Bull, The Underslept Colossus; in the quests, Third Warning (a bull) and the Visitor.

**Trade paths**

| Class | First path | Second path |
|---|---|---|
| Machete Farmhand | Day Laborer's Edge | Laborer's Back |
| Bull Rider | Eight Seconds | Loose Bull |
| Retired Watchman | Closed Gate | Three A.M. Rounds |
| Wise Abuela | The Big Pot | The Flip-Flop |
| San José Medic | Emergency Room | Health Brigade |
| Nicoya Healer | Novena | Collections from Beyond |
| Bribri Shaman | The Mountain's Voice | The Word of the Elders |
| Country Schoolteacher | The Red Pen | The Honor Roll |
| Barrio Exorcist | Major Exorcism | Family Rosary |
| Wandering Techie | Drone with Fangs | Tech Support |
| Motocross Racer | Hairpin Curve | Cloud of Dust |
| Hill Hunter | Eye of the Tigrillo | Deep Brush |
| Sarchí Artisan | The Cart Workshop | The Heavy Mallet |
| Coffee Grower | Highland Coffee | The Big Harvest |
| Pacific Fisher | Red Tide | Sailor's Knot |
| Guanacaste Sabanero | Rough Breaking | Song of the Lowlands |

**Combos:** Marked for the Machete, Bundled Cane, Salt to Taste, Salted Current, Dizzy Bull, The Usual Suspect, Field Surgery, Blood Debt, Blessed Salt, The Mountain Answers, Wasn't Paying Attention, To the Principal's Office, Marked Piece, Still Target, Cured Wood, Root Pruning, Fish in the Net, Smell of Bait, Roped Steer, Beaten Bull.
**Places with a trick:** Rotten Floor, Knee-Deep Water, Fog, Muddy Ground, Cane Field on Fire, Wind in the Cane, Tolling Bells, Echo in the Square, Lava Nearby, Rain of Ash.
**New enemies:** Bedeviled Wood Stove, Hoofed Dancer, Horned Gatekeeper, Front Man of the Pact, The Wicked Monkey (*El Mico Malo*).
