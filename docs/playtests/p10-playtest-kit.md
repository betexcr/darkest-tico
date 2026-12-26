# P10 · Playtest kit for the Sótanos prototype (P10-07, P10-08)

For the owner, or whoever sits with a tester. The why is in [doc 17 §7](../17-cuentas-pendientes.md). Five to ten people who have not seen the game, one at a time, about an hour each.

## Before

1. The build: `betomm/cuentas-pendientes`. On the owner's PC, `tools\play_prototype.cmd` plays it from the checkout with a user folder of its own (`%USERPROFILE%\DarkestTicoCuentas`), so the real saves are safe. **Never open this branch any other way on a PC with a real campaign:** it writes save v26, and 0.8.3-beta refuses to load those.
2. A clean start for every tester: move that folder away (keep it, it holds the last tester's telemetry) before the next one sits down.
3. Say this and nothing more: *"Es un juego de cuadrillas por turnos, en beta. Juegue dos o tres expediciones en los Sótanos, como le dé la gana. Pregunte por los controles si se pierde; de lo demás no le puedo contar nada."* Do not say the test is about ghosts, accounts or settling.

## During

Don't help, except with controls. Write down, with the expedition number:

- the first time they read the ledger badge or the last button, and what they say;
- the first ghost they settle, and whether they meant to;
- anything they say out loud about who the enemies are.

## After: three questions, in this order, in their own words

1. *¿Cómo le describiría este juego a un amigo?*
2. *Cuénteme de una pelea de la que se acuerde.*
3. *¿Hubo algún enemigo que decidió no matar? ¿Por qué?*

Only after the three: what annoyed them, and whether hearing the same kind of ghost again got boring.

## The numbers

```
python tools/telemetry_report.py "%USERPROFILE%\DarkestTicoCuentas\Godot\app_userdata\Darkest Tico\telemetry.jsonl"
```

The part *Ghosts with an account* gives met, heard, settled and killed per expedition and per kind, and the first one settled. A tester on their own PC sends the zip of Ajustes → *Reportar problema*, which has the same file.

*Settled* can be more than *heard*: the Mandador's ledger and a second servant need no hearing. *Met* counts a ghost again when the party comes back to a room it left, and leaves out the servants a boss calls during the fight.

## One row per person

Save the answers as `docs/playtests/<date>-p10-08.md`. No names, only a number.

| # | Plays this kind of game? | Q1 | Q2 | Q3 | Met / settled / killed, last expedition | First settled | Notes |
|---|---|---|---|---|---|---|---|
| 1 | | | | | | | |

## What the result means

The table in doc 17 §7 decides, not the average: at least half bring up the ghosts or the debts by themselves in question 1 or 2, **and** most both killed and settled in their last expedition → version 0.9.0 and changes 2 and 3. If they always settle or never do → change the price or the interest and test with new people. If they describe Darkest Dungeon in Costa Rica → stop.
