# Changelog

Every released version of Darkest Tico, newest first. **Para jugadores** is for players, in Costa Rican Spanish. **Dev notes** are for the team, in English. Versions follow semver; the save version is separate. Rules: [docs/14-release-process.md](docs/14-release-process.md) §1 and §3.

Add your lines under `## [Sin publicar]` in the same commit as the change.

## [Sin publicar]

### Para jugadores
- **Nuevo:** a varias ánimas de los Sótanos se les debe algo. Ahora se puede escuchar qué quieren y saldarles la cuenta en vez de matarlas: se van en paz y no vuelven. Las que matan sí vuelven, y con intereses. Busque la libretita sobre el ánima y el último botón de la barra (tecla 0).
- **Nuevo:** el Archivo Familiar tiene una página de Cuentas, con cada ánima que la familia dejó esperando.

### Dev notes
- P10-03 to P10-07 (doc 17): the Sótanos prototype, on `betomm/cuentas-pendientes` only. It becomes 0.9.0 if the owner approves it after the playtest (P10-08). Save version 26 (`records.accounts`; older saves load with no accounts).

## [0.8.3-beta] — 2026-12-26

Versión chica: dibujos nuevos en las expediciones y en la Pulpería, tarjetas más cortas en la pelea y héroes que hablan más. Las partidas de la 0.8.2 siguen sirviendo igual.

### Para jugadores
- **Nuevo:** cada trampa y cada curiosidad de las expediciones tiene su propio dibujo, al lado del texto.
- **Cambio:** las 36 cosas de la Pulpería tienen dibujo nuevo, con el mismo estilo del equipo, y ahora cada una muestra lo que es: los fósforos ya no son puros, el cable ya no es un mecate y el gallo pinto por fin lleva arroz.
- **Nuevo:** los héroes hablan mucho más y cada clase a su manera: más de mil frases nuevas. Ahora también dicen algo al empezar una pelea y al usar la habilidad que los distingue, y cada clase se quiebra, se encariña o se pelea con sus propias palabras.
- **Cambio:** en la pelea, pasar el mouse sobre una acción muestra solo el nombre y lo esencial, debajo del botón y sin tapar a nadie. Con clic derecho (o la T, o R3 con control) sale la tarjeta completa.
- **Cambio:** las habilidades que curan PV y también alivian estrés llevan los dos colores, verde y azul.
- **Arreglado:** con control, en la hoja de algunos héroes la cruceta se brincaba las habilidades. Ahora llega a todas.
- **Arreglado:** con teclado, si la primera opción de una curiosidad pedía algo que no llevan, Enter no hacía nada. Ahora queda marcada la primera que sí se puede.
- **Arreglado:** la tarjeta de una habilidad dice cuánto estrés le cuesta al héroe, y lo que le quita al enemigo ya no sale en rojo como si fuera malo para usted.
- **Arreglado:** si cae el héroe que carga al vecino, el encargo ya no sigue diciendo que lo lleva.

### Dev notes
- P8-15: 121 pictures (87 curios, 34 traps) in `assets/curios/` and `assets/traps/`; the event panel takes one (`_open_event(title, text, picture)`).
- P8-19: the 36 consumable icons, painted by `tools/sd_local.py` over the drawings in `tools/consumable_sketches.py`, like the equipment of P8-13.
- P8-17: the d-pad stays in a scroll box while it has a stop further up or down (`scripts/ui/pad_nav.gd`); before, down from a lone gear chip on the hero sheet went to "Cerrar". No data or balance change since 0.8.2-beta. Save version 25 (unchanged).
- P8-30: the actions of a fight show a short card on hover and the whole one with a right click, T or R3 (`scripts/ui/detail_card.gd`). P8-31: skills that heal PV and relieve stress (or boost) are half green, half blue (`SkillIcon.kind_of`).
- P4-04d: 1,157 hero lines (at least 5 per class and moment) in Spanish and English; triggers `fight_start` and `signature`, `signatures` per class in `data/barks.json`. Text only. No balance or save change.
- P8-29: the mission tracker redraws when a hero falls; it was also why `test_resume` failed now and then.
- P8-17: the event panel focuses the first choice that is not disabled (`_focus_first_choice` in `expedition_screen.gd`); found by `test_keyboard` on seed 351554.
- P8-17: six tests failed by themselves on some random seeds (keyboard, retreat, ui, gamepad, rename, resume); fixed, with `tests/map_walk.gd` for walking to a fight.
- P8-17: `test_final_arc` failed 1 time in 24 by itself (a fair shuffle may leave the party as it was); it now seeds the expedition's own dice.
- Verified (doc 14 §2): validator 0 errors, 2 known picture warnings; 75 tests with the fixed seed and with nine random seeds (300 runs on the final game code: 298 passed, the other 2 were `test_final_arc`, whose fix then passed on 50 seeds); performance probe within budget; soak 72 whole campaigns, 3,718 expeditions over every region and difficulty, 100% crash-free; screenshot diff against 0.8.2-beta: 27 of 29 screens the same, the Pulpería (new icons) and the Casa Comunal (two-colour skills) changed; UI audit at the largest text on 1280x800: only the known P8-16. Not verified: a real player save, a person playing the builds, a Bribri reader for the Chamán's 72 new lines (doc 08 §6).

## [0.8.2-beta] — 2026-12-25

Versión chica: solo cambian los dibujos del equipo. Las partidas de la 0.8.1 siguen sirviendo igual.

### Para jugadores
- **Arreglado:** los dibujos del equipo ahora muestran lo que es cada cosa. Las armaduras se ven vacías, colgadas de un gancho y no puestas en una persona; el remo ya no es un bote, la pala ya no es un martillo y cada accesorio se reconoce de un vistazo.

### Dev notes
- P8-08, P8-13: 144 item icons redrawn (40 armors, 41 weapons, 63 accessories), each painted by `tools/sd_local.py` over its own rough drawing in `tools/item_sketches.py`, `weapon_sketches.py` or `accessory_sketches.py`. How to add one: `.cursor/rules/stable-diffusion-assets.mdc`.
- P8-14: nothing else in the game changed since 0.8.1-beta: no code, no data. Save version 25 (unchanged).
- Verified (doc 14 §2): validator 0 errors, 2 known picture warnings; 74/74 tests with the fixed seed and 74/74 with random ones; performance probe within budget; soak 24 whole campaigns, 1,312 expeditions over every region and difficulty, 100% crash-free; screenshot diff against 0.8.1-beta: 27 of 29 screens the same, the Taller and the Feria changed (the new icons). Not verified: a real player save, a person playing the builds.

## [0.8.1-beta] — 2026-12-24

Segunda versión de prueba, con mucho nuevo: también hay versión para Mac, la expedición se guarda sola, se puede jugar con mando y todo está en inglés. Las partidas de la 0.8.0 siguen sirviendo; una partida abierta en esta versión ya no se abre en la anterior.

Sigue en construcción:

- La dificultad todavía se está ajustando. Contanos qué se siente muy fácil o muy difícil.
- La versión de Mac es nueva y casi nadie la ha probado.

### Para jugadores
- **Nuevo:** versión para Mac, con chip de Apple o Intel.
- **Nuevo:** ocho juegos de accesorios (antes había uno). Dos piezas distintas del mismo juego en un héroe dan un bono extra: Lagartero, Domingo de estadio, Cogida de café, Promesa de romero y más. Llegan cinco accesorios nuevos a la Feria Nocturna.
- **Nuevo:** diez accesorios malditos en la Feria Nocturna, con maldiciones que cambian las reglas: quien los lleva no puede ponerse en guardia, come por dos, no deja que la cuadrilla se retire o le pasa la factura al que ande cerca. La ficha dice exactamente qué hace cada una.
- **Nuevo:** cinco entes infernales en las Ruinas Volcánicas y el Portón: el Fogón endemoniado, el Bailarín de cascos, el Cachudo de la reja, el Testaferro del Pacto y El Mico Malo, que llega donde hay pleito y revuelca a la cuadrilla.
- **Nuevo:** las temporadas llegan al pueblo. Desde la semana 9 se turnan la Temporada de lluvias, la Feria de la calle y el Mes de los difuntos, cuatro semanas cada una y cuatro normales entre una y otra. El nombre sale arriba; pase el mouse por encima para ver qué cambia.
- **Arreglado:** los títulos largos en la expedición ya no empujan los botones fuera de la pantalla.
- **Archivo Familiar:** un botón nuevo en el pueblo (o F2) con los libros de la hacienda.
- **Bitácora:** cada expedición queda apuntada: semana, región, cuadrilla, cómo terminó, qué trajo y quién no volvió, con los totales de la campaña. La pantalla final muestra un resumen.
- **Cementerio de la Hacienda:** cada persona que cae tiene su tumba, con su epitafio, de dónde no volvió y qué se la llevó. Una vez por semana se pueden dejar flores: a la cuadrilla le baja un poco el estrés. Las partidas de antes conservan a sus muertos.
- **Bestiario:** una página por enemigo que se llena peleando: el retrato, las habilidades que ha usado, sus debilidades, lo que se cuenta de él y lo que suelta. Los jefes esconden sus mañas hasta que las muestran. Se abre en el Archivo o en plena pelea con B.
- El panel del enemigo ya no se sale de la escena con el texto grande.
- **Logros:** 37 cosas que vale la pena contar, 7 de ellas secretas. Valen para todas las partidas y se ven en el Archivo Familiar. Lo que una partida ya se había ganado se apunta al abrirla.
- **Póngale nombre a su gente:** el lápiz de la ficha del héroe le cambia el nombre, gratis y en el pueblo. El nombre nuevo sale en todo lado.
- **Caminos del oficio:** con Resolución 4, cada héroe escoge en la Casa Comunal uno de los dos caminos de su oficio. Es gratis y para siempre: cambia una o dos de sus habilidades y le mejora los números.
- **Treinta y dos caminos**, dos por oficio: la Abuela escoge entre *La olla grande* y *La chancleta*; el Montador, entre *Ocho segundos* y *Toro suelto*.
- Combos de cuadrilla: cuando un héroe le deja un estado a un enemigo (Fichado, Salado, Sangrado, Atarantado o Amarrado), un compañero puede rematar con una habilidad que lo aprovecha. Hay 20, al menos uno por clase; la habilidad lista sale con marco dorado y dos aros enlazados.
- Los jefes y los élites ahora avisan su ataque más fuerte un turno antes, con una señal de peligro encima. Póngase en Guardia (aquí también frena la magia), atarántelos, túmbelos o saque al blanco de donde alcanzan.
- Lugares con maña: algunas peleas pasan en un sitio con su propia regla, igual para los dos bandos (Neblina, Cañal en llamas, Piso podrido, Campanadas, Lava cerca y cinco más). El letrero de arriba dice qué hace y cómo sacarle provecho.
- La gente del pueblo ahora conversa: cada quien cuenta su historia de a poquitos, a lo largo de la campaña. Un globito con «!» sobre el edificio avisa cuando hay algo nuevo. Lo que usted conteste cambia lo que cuentan después, y a veces deja un favor.
- Diez vecinos, uno por edificio: el padre de las goteras, la cantinera del banco vacío, el pulpero que lleva cuentas desde 1957, la despachadora del bus que nunca llegó, el herrero de pocas palabras, la presidenta de una junta con difuntos, la doctora de los códigos, el guardabosques del radio, la vendedora de la Feria y el sepulturero.
- **Nuevo:** la expedición se guarda sola. Pueden cerrar el juego en cualquier cuarto, en la fogata o en plena pelea, y con *Continuar* la cuadrilla sigue donde quedó, con lo que traía y lo que ya le pasó. Una pelea a medias empieza de nuevo desde la primera ronda, con la misma suerte.
- **Nuevo:** botón *Menú* (o Esc) en la expedición, para volver al título o salir sin perder nada. La pantalla de título dice qué partida está en expedición y en cuál región.
- **Arreglado:** con la *Despensa Central* comprada, al cargar la partida ya no se pierde lo que iba en los campos extra de la alforja.
- **El pueblo cambia con usted.** Cada edificio arranca venido a menos, con tablas en las ventanas y maleza; con algunas mejoras queda en pie, y con casi todas luce pintura nueva, flores y todas las luces encendidas. El cambio se ve apenas usted sale del edificio.
- Cada región limpia trae algo a la plaza: bombillos, papel picado y vecinos que vuelven a salir.
- El Cementerio ya tiene su lugar pintado en el pueblo, y lo van arreglando conforme se limpian regiones.
- La barra de Mejoras de cada edificio dice cómo está y cuántas mejoras faltan para el próximo cambio.
- Los héroes tienen algo que contar: con Resolución 4, cada quien pide un encargo propio, con la historia de su oficio. El héroe tiene que ir en la cuadrilla y al final hay que escoger. Cada final deja un recuerdo que solo ese oficio puede llevar. Las primeras cuatro historias: Campesino, Abuela, Tecnólogo y Montador.
- Seis historias más de los héroes: Guachimán, Médica Josefina, Curandero, Exorcista, Maestra Rural y Pistero de Motocross, cada una con su encargo, su decisión y su recuerdo.
- **Mando:** todo el juego se puede jugar con un mando, sin teclado ni mouse. Los avisos cambian solos según lo que se use, y lo marcado enseña su tarjeta. En Ajustes, «Controles» dice qué hace cada botón.
- Con el mando se pone, se quita y se vende el equipo sin arrastrar: X sobre un artículo o un espacio abre sus opciones.
- La Casa Comunal de Oficios ya no se sale de su ventana.
- **Steam Deck:** el juego arranca con el texto grande y se juega entero con los controles de la consola. En Ajustes se cambia el tamaño.
- Las letras y la leyenda del mapa también crecen con «Tamaño del texto».
- **Otra vuelta:** quien ya terminó una campaña puede empezar otra con cláusulas nuevas en el contrato del abuelo. Hay diez y se firman una por una: menos Luz, precios de turista, espantos más duros, la muerte sin apelación. Cada una suma a la *Condena*, que queda anotada con el final. Necesita una partida libre y no se trae nada de la anterior.
- **El Pozo sin Fondo:** al terminar la campaña, el pozo del patio amanece seco y con escalera. Pisos sin fin, cada uno más duro, con espantos de todas las regiones: fogata cada tres, un jefe cuidando la escalera cada cinco. En cada descanso se decide: bajar más o salir con lo ganado. Si la cuadrilla cae, lo guardado se queda abajo. El piso más hondo queda de marca para todas las partidas. También sirve en campañas ya ganadas.
- Las últimas seis historias de los héroes: Cazadora de Cerro, Artesano de Sarchí, Cafetalera, Pescador del Pacífico, Sabanero de Guanacaste y Chamán Bribri. Ya los dieciséis oficios tienen la suya, cada una con dos finales.
- Los encargos quedaron más parejos: los cortos son los más seguros y pagan menos; los largos pagan más, pero traen más élites y piden más comida.
- Las provisiones recomendadas para encargos medianos y largos ahora sí alcanzan para el camino.
- «Sacar a un vecino»: el vecino aguanta más y lo persiguen menos guardianes.
- «Espanto suelto»: cada vez que se escapa queda más cansado y tarda más en volver a huir.
- **Inglés:** todo lo nuevo ya está traducido: encargos, vecinos, historias personales, frases de los héroes, rumbos, combinaciones, epitafios, Bestiario, Logros, Otra vuelta y el Pozo sin Fondo.
- Veterano y Campeón vuelven a costar: los enemigos aguantan y pegan más, para que los caminos, los combos y los compadres hagan falta de verdad. Aprendiz queda casi igual: el Bosque, el Pueblo Fantasma, las Ruinas y el Portón están un poco más duros; los Sótanos y los Cañaverales, un poco más suaves.
- La Campanera Sin Rostro en Campeón repica menos seguido y llama menos ánimas.
- Mes de los difuntos: los espantos traen un poco menos de PV extra.
- En Campeón, los encargos traen enemigos más duros (pagan lo mismo): siguen siendo más seguros que ir por el jefe, pero ya no son un paseo.
- **Arreglado:** los símbolos del juego (₡, ✔, ⚠, las flechas) se ven igual en todas las computadoras; ya no dependen de las letras instaladas en cada una.
- La Pistera y el Sabanero tienen poses de pelea nuevas, más parecidas a su retrato.
- **Arreglado:** cinco poses de pelea que salían con cosas raras (ropa suelta, sombras, objetos en el aire): la Cafetalera, el Cafetalero, la Artesana de Sarchí y la Pescadora.

### Dev notes
- P8-11: symbol font cut from DejaVu Sans (`assets/fonts/`, `tools/build_symbol_font.py`), behind Godot's default font.
- P6-22, P6-23: last five broken hero poses redrawn. `tools/sd_sprites.py`: `--cpu-bf16` (2 to 3 times faster on a CPU with AMX), `redo_reference_erase` in the manifest.
- P9-98b: `difficulty_mods` in `data/missions.json` (enemy factors of the encargos per difficulty; Campeón ×1.2), checked by the validator.
- P9-98: Veterano and Campeón enemies raised to the owner's bands for the whole P9 game, `difficulty_mods` in every region, bot checkpoints (`--checkpoints` / `--from`) and `mission_report.py --bands`.
- P8-12: macOS build (universal `.app`, ad-hoc signature, no notarization) in `export_presets.cfg`, `tools/build.sh` and `release.yml`, started on an Apple-chip and an Intel Mac; `import_etc2_astc` on in `project.godot`.
- Save v25 closes with this release: the next change of shape is v26, with a `save_v25.json` fixture first.
- P9-90e: English for all P9 texts (7,117 of 7,117); doc 16 §12; `ClassQuestsScript.fill(value, name, sex)` resolves `{he|she}` forms.
- P9-10e: the campaign bot plays every mission type and length (`--mission`, `--length`, `--tier`, `--rows`), `tools/mission_report.py` tabulates them against the boss hunt, and `data/missions.json` was tuned from it.
- P9-30c: the last six personal quests and 12 `class_only` accessories; guests with their own portrait and button.
- P9-12a: `data/clauses.json`, `clauses.gd`, `GameState.clauses` (saved in v25), Records `wins` / `round_open`, `playtest_campaign.gd --clauses`.
- P9-12b: the descent (`data/descent.json`, `descent.gd`, `descent_state.gd`, `descent_flow.gd`), `missions.json` `special`, `tools/sim_descent.gd`, `tools/sim_screen.gd`, `playtest_campaign.gd --fast`.
- Gamepad support (P9-81): `Gamepad` autoload, `PadHost` per screen, `tests/test_gamepad.gd`.
- Steam Deck pass (P9-91): `tools/ui_audit.gd -- --size 1280x800 --pad --min-cap 9`, first text size on a Deck, inputs released after a sleep.
- P9-30a: personal quests (`data/class_quests.json`, `scripts/domain/class_quests.gd`, `scripts/state/quest_state.gd`), `class_only` accessories, `check_class_quests` in the validator, `tests/test_class_quests.gd`.
- P9-30b: six more personal quests and 12 `class_only` accessories; `tests/test_quest_resume.gd`.
- P9-42: three states per town building and plaza decor (`town_growth.gd`, `town_look.gd`, `town_decor.gd`, `data/town_growth.json`), made by `tools/town_paint.py --states`; Cementerio painted in; `tools/validate_town.py`, `tests/test_town_look.gd`.
- Expedition in progress saved and resumed (P9-13): `run_state.gd`, `run_keeper.gd`, `Dice`, save keys `run` / `run_over` (v25), `combat_decided`, `tools/show_run.gd`, `tests/test_resume.gd`, validator `check_dice`.
- P9-41a: town residents (`data/residents.json`, `scripts/domain/residents.gd`, `GameState.residents`), `tools/validate_residents.py`.
- P9-41b: the other seven residents; `portrait_*` entries for all ten in the art manifest.
- P9-20: `data/combos.json` + `scripts/domain/combos.gd`; the validator checks that every class finishes one and can open one with its hire skills.
- P9-21: `telegraph` on bosses, elites and roaming enemies (`scripts/domain/telegraph.gd`, `balance.json telegraph.power_pct`).
- P9-22: `data/arenas.json` + `scripts/domain/arena.gd`, two places per regular region (validator), `balance.json arenas.chance`.
- Hero renaming (P9-32): `hero_names.gd`, `hero_name_row.gd`, `GameState.rename_hero`, `limits.hero_name_max`.
- Specializations (P9-31a): `data/specializations.json`, `specializations.gd`, `spec_box.gd`, hero key `spec`, `sim_combat.gd --spec`.
- The 32 paths balanced with `sim_combat.gd --spec` (P9-31b, `docs/playtests/2026-12-21-p9-31.md`).
- P9-83: `GameState.records` (saved in v25) and the Archivo Familiar dialog, one tab per book.
- P9-40: Cementerio building, causes of death (`RecordsScript.blame`), epitaphs in `data/epitaphs.json`, `art_fallback` in `data/town.json`.
- P9-60: Bestiario (`scripts/domain/bestiary.gd`, `data/bestiary.json`), saved in `records.bestiary`; enemies need a lore text.
- P9-82: `Achievements` autoload, `data/achievements.json`, stored in `Records`; signal `unlocked(id, store_id)` for a store.
- P9-50: eight trinket sets, five accessories, `sim_combat.gd --wear class=item+item`.
- P9-51: ten cursed trinkets with rule-changing `curse` keys (`scripts/domain/curse_rules.gd`, validator `CURSE_RULE_KEYS`).
- P9-61: five `infernales`, four authored squads, `sim_combat.gd --reform`.
- P9-03: seasons on in rotation (`rotation_gap_weeks`), Mes de los difuntos halved, `--season` / `--no-seasons` in the sim and the bot.
- Save v25: opened after 0.8.0-beta closed v24 (fixture `save_v24.json`).

## [0.8.0-beta] — 2026-12-22

Primera versión para descargar y probar. La campaña se puede jugar de principio a fin, pero sigue en construcción:

- Si cerrás el juego en media expedición, esa expedición se pierde. La hacienda y los héroes sí quedan guardados.
- Lo mejor es jugarla en español: en inglés todavía faltan los encargos, las frases de los héroes y otros textos.
- A los encargos les faltan unos dibujos y no están bien balanceados todavía. Contanos si se sienten muy fáciles o muy difíciles.

### Para jugadores
- **Nuevo:** versiones para Windows y Linux, listas para descargar y jugar sin instalar Godot.
- **Nuevo: Reportar problema.** En *Ajustes* (y en la pantalla de título si el juego se cerró de golpe) se guarda un .zip con la partida, el registro del juego y la versión, para adjuntarlo en la página de reportes. No se envía nada solo.
- **Arreglado:** una partida guardada con una versión más nueva del juego ya no se abre ni se sobreescribe en una versión vieja; el juego avisa y la guarda aparte si empezás otra campaña.
- **Mejorado: tamaño del texto.** Ahora agranda todo el texto del juego (barras, fichas, nombres en las peleas, botones) y cambia al instante, aunque haya una ventana abierta. Con letra grande la hacienda y las peleas se acomodan para que nada quede cortado ni fuera de la pantalla.
- **Mejorado:** retratos, dibujos de edificios, números de la ficha del héroe y la insignia de resolución explican qué son al pasar el ratón.
- **Arreglado:** la pantalla de victoria después de un jefe ya no deja el botón "Volver a la hacienda" fuera de la pantalla; se puede desplazar.
- **Mejorado:** el juego pesa mucho menos (el paquete de datos bajó de 115 MB a 35 MB) y ya no va acumulando memoria de video con cada expedición.
- **Nuevo: Idioma → English (prueba).** En *Ajustes* ya se puede escoger inglés. Casi todo está traducido; lo que falta sale en español.
- **Nuevo:** el juego tiene ícono propio (la cabeza del Cadejo negro) en la ventana, en la barra de tareas y en el .exe de Windows.
- **Nuevo: juegos de accesorios.** Algunos accesorios hacen juego: con la *Faja de sabanero* y el *Pañuelo rojo de sabanero* puestos, el héroe gana el *Atuendo de sabanero* (+1 Velocidad, +2 Precisión, +10% contra Atarantado). La tarjeta del accesorio y la del héroe lo muestran.

- **Nuevo: accesibilidad.** Se puede jugar todo con el teclado: Tab pasa de botón en botón (con un marco dorado) y recorre los edificios del pueblo, Enter aprieta, Esc cierra; en la pelea 1–4 son las habilidades, 5 Alforja, 6 Moverse, 7 Guardia, 8 Retirada, 9 Pasar, y con las flechas y Enter se escoge a quién. Nuevo ajuste *Reducir movimiento* (sin sacudidas ni respiración, destellos más cortos). Los estados, rasgos y salas del mapa llevan forma o letra además del color (▲ bueno, ▼ malo; P, T, C, F, J en el mapa), los retratos pequeños ya no parpadean, y "Resolución" ya no queda partida en la ficha de la expedición.
- **Arreglado:** con el texto "Muy grande", la pantalla del final ya no deja el botón "Volver a la hacienda" fuera de la pantalla (el dibujo se achica).
- **Arreglado:** una curiosidad o la recompensa por un espanto errante ya no regalan equipo infernal: ese solo se compra con Fragmentos Infernales.
- **Balance:** las regiones del fondo ya no son más fáciles que los Sótanos: en el Bosque, los Cañaverales, el Pueblo Fantasma, las Ruinas y el Portón los enemigos aguantan, pegan y asustan más según lo hondo de la región. Veterano pega más duro y en las Ruinas pide nivel 5, no 6. En Campeón la Campanera y la Segua llaman refuerzos y el Mayordomo se defiende mejor. Para los nuevos, los Sótanos en Aprendiz asustan un poco menos.
- **Balance:** los jefes en Veterano dan 2 Fragmentos Infernales (antes 1), en Campeón 3 (antes 2), y el espanto errante 2 (antes 1), para que el equipo infernal se pueda comprar.
- **Balance:** una semana en la hacienda sin salir también cura la mitad de la vida, no solo el estrés: una hacienda sin plata para el EBAIS ya no manda héroes con 1 PV.
- **Balance:** la Médica Josefina cura más con *Triage Urbano* (8–12) y calma más estrés con *Desfibrilar* y *Suero oral*.
- **Nuevo:** la tarjeta de provisiones avisa si lo recomendado no cabe en la alforja y cuántos espacios faltan.
- **Balance:** un héroe que ya creció demasiado para una dificultad la rechaza en todas las regiones: en el Pueblo Fantasma, las Ruinas y el Portón, Aprendiz llega hasta resolución 4, Veterano es para resolución 5 y con resolución 6 toca Campeón.
- **Balance:** Aprendiz en el Pueblo Fantasma y en el Portón cuesta un poco más (enemigos con más vida y daño); Campeón en el Portón es un poco más suave (15% menos vida y daño), porque ahora es el único camino para héroes de resolución 6. Veterano en el Bosque estresa un 15% menos.
- **Balance:** el *Derrape* del Pistero se usa solo desde la posición 2 y pega 4–8 (antes desde la 2 o la 3, 5–9), y su *Llave de Cruz* pega 4–7 (antes 4–8). El *Mazazo de Taller* del Artesano pega 4–7 y ataranta más seguido (25%), y su *Brochazo de Carreta* 2–4. La Médica Josefina cura más con *Triage Urbano* (10–14, y deja al aliado sobado: +2 PV por turno durante 3 turnos), *Desfibrilar* (5–8, y calma 12), *Antibiótico de Guardia* (3–5) y *Suero oral* (2–4, y calma 4).
- Inglés: todos los menús, botones, avisos y mensajes de pelea ya están traducidos. Los nombres y las descripciones de artículos, habilidades y enemigos vienen después.
- Los sucesos del pueblo dicen el nombre completo de la clase ("Campesino Machetero").
- Inglés: objetos, habilidades, estados, enemigos, rasgos, mejoras, actividades del pueblo y temporadas ya están traducidos.
- **Tres partidas:** la pantalla de título tiene tres espacios, cada uno con su semana, sus colones, las regiones limpiadas y la última vez que se jugó. La partida que ya existía pasa sola a la Partida 1.
- *Continuar* abre la última partida jugada. *Nueva campaña* ya no borra nada: usa un espacio vacío. Para liberar uno está *Borrar*, que pregunta antes.
- Una partida dañada o de una versión más nueva se muestra como tal y no afecta a las otras.
- El reporte de problemas incluye las tres partidas.
- Inglés: las curiosidades, trampas, eventos del pueblo, regiones, la historia del abuelo, los consejos y el Glosario ya están traducidos.
- **Nuevo: efectos de combate.** Cada elemento (fuego, hielo, rayo, agua, tierra, viento, sagrado y oscuridad) y cada tipo de habilidad tiene su propio efecto; también los estados, los críticos, las curas y las muertes. Con *Reducir movimiento* queda solo un brillo quieto.
- **Nuevo: cámara en los momentos fuertes.** La cámara se acerca y la pelea se detiene un instante con los golpes críticos, cuando un héroe cae Al Borde y cuando un jefe cambia de fase. Sigue la *velocidad de combate* y se apaga con *Reducir movimiento*.
- **Nuevo: la candela alumbra de verdad.** La luz titila y se va cerrando sobre la cuadrilla conforme baja la Luz: cada nivel se ve distinto.
- **Nuevo: clima en cada región.** Polvo en los Sótanos, neblina y garúa en el Bosque, ceniza en los Cañaverales, aguacero en el Pueblo Fantasma, chispas en las Ruinas y bruma roja en el Portón. En la *Temporada de lluvias* también llueve en el pueblo. *Reducir movimiento* lo deja todo quieto.
- **Mejorado:** los nombres y los textos sobre el fondo de la expedición se leen bien aunque el dibujo sea claro.
- Los héroes hablan: comentan los críticos, las muertes, el hambre, la fogata y sus propios Quebrantos en un globo sobre la cabeza y en el registro. Se apaga en Ajustes, *Frases de los héroes*.
- Cada oficio habla a su manera: 15 frases propias para cada una de las 16 clases.
- **Compadres y pleitos**: los héroes que pelean y acampan juntos pueden volverse compadres (se ayudan en la pelea y duermen mejor) o agarrarse en un pleito (se estorban). Si un compadre muere, el otro lo sufre. Los pleitos se arreglan en la Iglesia, en la Cantina o cuidándose en la fogata. Los vínculos se ven en la ficha de cada héroe.
- **Encargos.** Cada semana llegan tres encargos a la hacienda, además de los jefes de cada región: cortos, medianos o largos, con su paga, su experiencia y las provisiones que conviene llevar.
- **Reconocer el terreno**: hay que dejar la región en el mapa. Desde un mirador se ven varios cuartos sin pisarlos.
- Al cumplir el encargo, la cuadrilla escoge: volver y cobrar, o seguir explorando y arriesgarlo todo. También después de vencer a un jefe.
- **Limpiar los altares**: mientras un altar siga en pie, la candela se gasta más rápido. Agua bendita, golpes o un rezo al revés.
- **Los santos robados**: hay que cargar los santos de la ermita en la alforja. Pesan, ocupan campo y atraen visitas.
- **Espanto suelto**: uno de los grandes anda por la libre. Hay que leerle el rastro, ponerle un cebo o llamarlo a gritos, y vencerlo antes de que se escape.
- **Sacar a un vecino**: hay gente que no volvió. Hay que encontrarla y traerla con vida hasta la entrada, a pie o a cuestas, con los guardianes detrás.

### Dev notes
- P8-09: release builds on GitHub (`.github/workflows/release.yml`: both builds, the `.exe` smoke-tested on Windows, a draft release), `tools/release_notes.py`, `tools/build.sh` also runs in Git Bash on Windows. Save version 24. Sizes: Windows zip 78 MB, Linux tar.gz 68 MB.
- P9-10a: missions framework (`data/missions.json`, `scripts/domain/missions.gd`, `scripts/state/mission_state.gd`, doc 13 §3.9), mission lengths, the hub's board, the objective tracker, *Reconocer el terreno*.
- P9-10b: mission types `altares` and `santos` (type keys `light_tax`, `carry_slots`, `chase`).
- P9-10c: mission type `caza` (`prey`), built on the roaming mini-boss's hooks.
- P9-10d: mission type `vecino` (`guest`; `GameState.guest_draws_attack` / `hit_guest` in the combat controller).
- Written hero lines (P9-11a): `data/barks.json`, `scripts/domain/barks.gd`, `scripts/ui/bark_layer.gd`, setting `hero_barks`, validator `check_barks`.
- 240 class lines in `data/barks.json` (P9-11b); the validator requires 12 per class and sex.
- Bonds between heroes (P9-11c): `scripts/domain/bonds.gd`, `balance.json bonds.*`, `GameState.bonds` (saved in v24), `sim_combat.gd --bonds`.
- P9-70: data-driven combat effects (`data/combat_fx.json`, `scripts/combat/combat_fx.gd`, code-painted textures in `scripts/ui/fx_textures.gd`), checked by `tools/validate_fx.py`.
- P9-71: combat camera (`scripts/combat/combat_camera.gd`, numbers in `data/combat_fx.json` `camera`).
- P9-72: candlelight and weather (`data/atmosphere.json`, `scripts/ui/atmosphere.gd`, `scripts/ui/weather_layer.gd`, `scripts/hacienda/town_weather.gd`), contrast over the scenery tested in `tests/test_atmosphere.gd`; `tools/screens.gd` runs with reduced motion.
- P9-90c: English for curios, traps, town events, regions, story, hints and glossary (1,295 entries); world and story terms in doc 16 §11.
- P9-80: three save slots (`save_1.json` to `save_3.json`), crash-safe move of `save.json`, `SafeFile`, `Records` autoload, `slot` in telemetry. Save version 24 (unchanged by this task).
- P9-90b: English for nine data files (1,427 texts) and 18 more glossary rows in doc 16.
- P9-90a: English glossary (doc 16), every UI string in `en.po`, `tools/check_translation.py` (progress, batch translation, placeholder and plural checks in the validator), `--lang` in `tools/ui_audit.gd`.
- P9-02a: Save code out of `game_state.gd` into `scripts/state/campaign_save.gd`; doc 13 §1.1 and §2, doc 14 §1.
- P9-02b: Expedition code out to `scripts/state/expedition_state.gd`; `smoke_check.gd` looks for `DEFAULT_REGION_PATH` there.
- P9-02c: Hacienda code out to `scripts/state/hacienda_state.gd`; doc 13 §1.1 finished.
- P7-07: balance pass #2 (`docs/playtests/2026-12-21-p7-07.md`). `progression.json`: `max_level_cap` (Aprendiz 4, Veterano 5; validator, `ResolveSystem.expedition`). A region file may carry `difficulty_mods` {difficulty: {enemy_hp, enemy_dmg, enemy_stress}} (`ResolveSystem.expedition(id, rl, mods)`, `GameState.region_difficulty_mods`; validator: known tier, factors 0.5–2): Pueblo Fantasma Aprendiz ×1.2 / ×1.1 / ×1.1, Portón Aprendiz ×1.1, Portón Campeón ×0.85 / ×0.85 / ×0.9, Bosque Veterano enemy_stress ×0.85. Skills: Derrape `use_ranks` [2], 4–8; Llave de Cruz 4–7; Triage Urbano 10–14 + `applies` sobado 2 × 3 turns; Mazazo de Taller 4–7, stun 0.25; Brochazo de Carreta 2–4; Desfibrilar relief 12 (heal 5–8); Antibiótico de Guardia 3–5; Suero oral 2–4, relief 4. Campaign bot: `--reserve` (2000), `--roster` (8), `--rotate` (2), hires the class it has fewest of, upgrades worn weapon/armor on the week's stock (`GEAR_UPGRADE_RATIO` 1.5); the P6-52 bot is `--reserve 1000 --roster 6 --rotate 0`. Test `test_progression` (caps, mods). Save version unchanged.
- P6-52: balance pass #1 (`docs/playtests/2026-12-19-p6-52.md`). `progression.json`: `region_scaling` 0.15 / 0.09 / new `enemy_stress` 0.10; a difficulty may carry its own `region_scaling` (none set yet), `min_level_cap` (Veterano 5), `min_enemy_region_level` (Campeón 1); Aprendiz enemy stress 0.8; Veterano ×1.2 / ×1.12; Fragmentos 0 / 2 / 3. `balance.json`: `fragmentos.roaming_kill` 2, new `hub.idle_hp_relief_pct` 50. Boss tiers: Campanera and Segua summon on Campeón, Mayordomo Campeón +25 prot and a phase at 35%; Mayordomo 50 PV. Médica Josefina: Triage 8–12, Desfibrilar 8 stress relief, Suero oral 3. `GameState.provisions_slots_short` + the alforja line on the provisions card. Bot: hires a healer per 4 heroes; sim/bot `--gear` skip infernal and typed weapons. Tests pinned to old numbers: `test_fragmentos` (0/1/2 → 0/2/3), `test_boss_tiers` (Campeón phases), `test_hub` (a week at home also heals). Save version unchanged.
- P7-08: QA regression suite. Tests run seeded (`tests/run_tests.gd -- --seed N|random`, `SaveService.seed_from_args`); `--long` adds a 2-session crash soak and `tools/perf_probe.gd`; UI smoke tests per screen (`tests/test_screens_title.gd`, `_hub.gd`, `_expedition.gd`, helpers `tests/screens_lib.gd`: press every button, close, no orphan nodes); screenshot regression set `tools/screens.gd` (28 screens into `build/screens`, not committed) + `tools/screens_diff.py`; `tools/ui_audit.gd` covers the town-event card and the ending screen. Flaky `test_upgrades` fixed at the source (curio gifts could be infernal gear). Doc 10 "QA", doc 14 §2 step 4. Save version unchanged.
- P7-10: accessibility pass. `scripts/ui/contrast.gd` + `tests/test_contrast.gd` (WCAG on theme, chips, badges, icons, every log colour), visible focus ring (`UiTheme.FOCUS`), keyboard play (`expedition_screen._keyboard`, hub building focus, `tests/test_keyboard.gd`), `Settings` key `reduced_motion`, colour-blind marks (▲/▼, map letters, skill kind marks, target ×/+/▼), portrait mipmaps (`data/perf_budget.json`, `TooltipCard.small_picture`), Glosario `teclado`, `tools/screens/a11y_screenshot.gd`. Doc 10 "Accessibility". Save version unchanged.
- P7-05a: localization-ready text. Player-facing strings in `scripts/` go through `tr()` / `I18n.t()` (`scripts/domain/i18n.gd`) with the Spanish text as the key; `tools/extract_strings.py` writes `locale/messages.pot` and the identity `locale/es_CR.po` (registered in `project.godot`, fallback `es_CR`, exported via `locale/*.po`); `validate_data.py` lints UI sinks for raw literals; `Settings` key `language` + *Idioma* in Ajustes (Spanish only until P7-05b adds a catalog). The game looks the same. Test `tests/test_i18n.gd`, doc 10 "Localization". Save version unchanged.
- P7-05b: data texts in the catalog. Names, descriptions and flavor in `data/*.json` and `data/regions/*.json` are translated where they load (`I18n.keep` for cached trees, re-translated in place on a language change; `I18n.localize` for one-off reads), msgid = the Spanish, msgctxt = `data:<file>:<path>:<field>`; `tools/extract_strings.py` adds them (2,793 entries), plurals (`I18n.tn` / `tr_n`, `Plural-Forms` header) and contexts (`I18n.tc`), and merges every other `locale/*.po`. `locale/en.po` stub registered (38 strings). Plural and gender suffix hacks → full-sentence plural pairs; the article helpers read a translatable rule (`I18n.mid_sentence`, `I18n.to_name`); result-card tones are tagged by the code that writes the line (`ResultTone`, no keyword matching); `ClassUnlocks` builds its sentence from `RegionProgress.lock_parts`. Spanish output unchanged (a few result lines now get a tone where the old keyword guess had none: a hero falling, a mental collapse, resisting a status, a good status landing). Save version unchanged.
- P7-06: performance and memory budget. `data/perf_budget.json` + `tools/perf_probe.gd` (load and frame time, counts per screen, leaks over 10 expeditions, late-campaign save, imported pictures, `.pck`; `--textures` texture audit), `tests/test_perf_budget.gd`, `tools/texture_import.py` (per-folder import settings, run by `tools/build.sh`: mipmaps only for item icons, lossy WebP q0.85 for the opaque paintings, sprites ≤ 512 px). Leaks fixed: `GameState._tex_cache` (now WeakRefs for unimported PNGs only) and the hub's unparented `Ground` node. Linux `.pck` 115 → 35 MB. Doc 13 §7. Save version unchanged.
- P8-01: `export_presets.cfg` (Windows Desktop, Linux; x86_64, no signing), `tools/build.sh` (templates cached, outputs in `build/`, git-ignored), and the `-- --smoke` check (`scripts/bootstrap/smoke_check.gd`). 0.7.0-beta sizes: Windows 217 MB, Linux 183 MB. macOS is left out (doc 10 "Builds"). Save version 23 (unchanged).
- P7-04: `TooltipCard.set_font_size` / `fit_font_size` / `rescale_fonts` (one font-size path, Settings rescales the open tree), `tools/ui_audit.gd` + `tools/ui_audit_lib.gd` (report `docs/playtests/2026-12-19-ui-audit.md`), `tests/test_ui_audit.gd`. Expedition `Skills` row is now an HFlowContainer; alforja grid 6 columns. Save version unchanged.
- P8-02: `BugReport` autoload (`scripts/autoload/bug_report.gd`: `user://session.lock` unclean-exit check, `crash_detected` telemetry event, the report zip in `user://reports/` + desktop copy), cards in `scripts/ui/report_card.gd`, "Reportar problema" in Ajustes, Godot file logging to `user://logs/` in `project.godot`, and the newer-save guard in `SaveService` (`newer_save_version`, `save.newer-v<N>.json`). Test `tests/test_reports.gd`. Save version 23 (unchanged).
- P8-06: live-ops framework. Seasons (event modifiers): `data/modifiers.json` (3 examples, all `enabled: false`: `temporada_de_lluvias`, `feria_de_la_calle`, `mes_de_los_difuntos`), rules `scripts/domain/modifiers.gd`, `GameState.active_modifier()`; the active one follows `GameState.week` (no save change). Hooks: Luz drain, drop chance, colones found, stress (`StressSystem.season_mult`), shop prices, town-event gold, Reliquias per grant, enemy PV by family. Chip on the town banner and the expedition top bar. Trinket sets: `data/item_sets.json` + `set` on accessories, rules `scripts/domain/item_sets.gd`, summed in `recompute_stats`; first set `sabanero`. Validator `check_modifiers` / `check_item_sets`, test `tests/test_modifiers.gd`, Glosario `temporadas` / `juegos`, doc 14 §6.1–6.2. Save version 23 (unchanged).

## [0.7.0-beta] — 2026-12-19

Primera Beta. La campaña se puede jugar de principio a fin, pero todavía hay contenido en revisión, dibujos pendientes y números por ajustar.

### Para jugadores
- **Nuevo: pantalla de título.** Trae *Continuar*, *Nueva campaña*, *Ajustes* y *Créditos*, con la versión en una esquina. En *Ajustes* están el volumen, la pantalla completa, la velocidad de las peleas, el tamaño del texto y la sacudida de pantalla.
- **Nuevo: Glosario.** Con el botón "?" o la tecla F1, en la hacienda, el mapa y las peleas. Explica estados, elementos, Luz, hambre, estrés y edificios.
- **La hacienda:**
  - En la Terminal de Buses contratás gratis; el límite son las camas: 16 al inicio, hasta 40.
  - La Pulpería vende provisiones.
  - El Taller de Herrería y Carretas vende las armas y armaduras de la semana, y afila y refuerza tu equipo.
  - La Feria Nocturna vende accesorios. A veces trae una baratija maldita.
  - En la Casa Comunal se suben rangos y se aprenden habilidades: 7 por clase, y cada héroe lleva 4.
  - La Iglesia, la Cantina y el EBAIS curan el estrés y las heridas.
  - Los edificios se mejoran con Reliquias del Abuelo, Fragmentos Infernales y plata.
  - Hay eventos del pueblo y el Modo Pura Vida.
- **16 clases ticas**, cada una en versión de hombre y de mujer. 8 están abiertas desde el inicio y las otras se ganan avanzando. A las nuevas todavía les faltan algunos dibujos.
- **6 regiones:** los Sótanos de la Hacienda, el Bosque Nuboso Maldito, los Cañaverales Profanados, el Pueblo Fantasma de Cartago Viejo, las Ruinas Volcánicas y el Portón del Pacto, con el arco final y sus finales.
  - Tres dificultades: Aprendiz, Veterano y Campeón. Los jefes tienen versiones más duras en Veterano y Campeón.
  - Tres jefes errantes: el Cadejo, el Monje del Filo y el Recolector de Diezmos.
- **Expediciones:**
  - La Luz tiene 5 niveles: entre más oscuro, más peligro y más botín.
  - El grupo come gallo pinto cada pocos pasos.
  - Hay campamento, más de 120 trampas y curiosidades, y botín propio de cada enemigo.
- **Peleas:**
  - Posiciones del 1 al 4, Guardia y retirada.
  - 21 estados con nombre tico y 8 elementos.
  - Estrés, Quebrantos y Virtudes. Al Borde y el Golpe de gracia.
  - Si la pelea se alarga, el estrés sube.
- **Historia:** la carta del abuelo, un recuerdo por cada jefe y la llave del Portón.
- **Sonido:** hay efectos. **Todavía no hay música ni voces.**
- **Partidas:** el juego guarda con una copia de respaldo. Si la partida se daña, carga la copia.

### Dev notes
- Engine Godot 4.7, GDScript. **Save version 22.** Fixtures v3–v21 (v14 never released) load in `tests/test_save_migration.gd`. The next bump (P7-02 hints) must add `tests/fixtures/save_v22.json` first.
- Content in data:
  - 16 classes (8 open, unlocks P6-24);
  - 64 enemies across 5 families;
  - 153 items;
  - 37 quirks;
  - 121 dungeon events (87 curios, 34 traps) and 63 town events;
  - 21 statuses and 8 elements.
- New in this version:
  - P7-01: title screen, the `Settings` autoload (`user://settings.cfg`) and `application/config/version`.
  - P7-03: Glosario (`data/glossary.json`, `scripts/ui/glossary_card.gd`).
  - P8-03 / P8-05: `docs/14-release-process.md`, `docs/15-feedback-triage.md`, this file and the GitHub issue forms.
- Still `review` (needs an owner look or playtest):
  - P6-01, P6-04, P6-05;
  - the region art and balance tasks P6-10b/c to P6-13b/c;
  - P6-14, P6-20, P6-24;
  - P6-40, P6-41, P6-42 (story and endings);
  - P6-50 (meta progression);
  - P7-01, P7-03.
- Still in progress: the sprites of the newer classes (P6-21, P6-22, P6-23) and the face pass (P6-25).
- Not started:
  - the whole-campaign bot, balance pass #1 and the soak (P6-51–53);
  - the tutorial hints (P7-02) and the rest of P7;
  - export builds (P8-01) and report zips (P8-02).
- Music (P4-04b) and voices (P4-04c) are the owner's.
- Telemetry stays local (`user://telemetry.jsonl`). Nothing is sent anywhere.
- No exported build exists yet (P8-01). This version is the repo state at the tag, run from the Godot editor.
