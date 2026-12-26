# Content Standards: Satirical Folkloric Tone

The game uses **satire** and **Costa Rican tropes** for humor and identity. This document keeps writing consistent and avoids harmful punch-down humor.

## 1) Goals

- Celebrate recognizable Tico settings (hacienda, buses, cafetal, folklore) without mocking marginalized groups as the joke.
- Horror and comedy share the same rule: **characters have dignity** even when absurd.

## 2) Voice

- Narrator may be arch and melodramatic (Darkest Dungeon lineage).
- Hero barks: short, spoken-aloud lines; mix Spanish with light code-switching only when natural.
- UI copy: clear first, joke second.

### 2.1 Hero lines (P9-11, `data/barks.json`)

Text only, no audio. A line shows in a bubble over the hero and in the log.

- At most **60 characters**: at the largest text size the bubble is one line across the heroes' half of the stage.
- It must read as something said out loud, there and then. One idea; the joke, if any, comes last.
- **Both sexes:** heroes of either sex say the same lines, so a line never gives the speaker's away (not "estoy cansado"); if it has to, write an `m` line and an `f` line. The same goes for the fallen in `ally_dead`: only `{name}`.
- Deaths are not a joke on the dead. The humour is in what is left undone ("Ay, {name}… y ni almorzó").
- A Quebranto is a frightened or furious person, not a diagnosis: no jokes about mental illness.
- **Broken heroes** (P4-04d): a class has one voice for fear (Paranoia, Cobardía, Nervios), one for giving up (Desesperanza, Fatalismo) and one for shouting (Ira ciega, Bravata), so its line has to fit every Quebranto of its list. The class's trade stays; its jokes mostly don't.
- Every class has at least **5 lines of its own for every moment** (owner 2026-12-26), about its trade and in Tico Spanish; the validator checks.
- Write at least 2 lines per trigger a hero can say (the validator checks), so none repeats back to back.

## 3) Satire guardrails

- **Punch up or sideways**: institutions, traffic, bureaucracy, coffee snobbery, overwork — fair game.
- **Avoid**: slurs, caricature of Afro-Costa Rican communities, disability as punchline, sexual violence played for laughs.
- **Folklore**: treat legendary figures as **story antagonists** with motive and rules, not as disposable ethnic jokes.

## 4) Stereotype usage

- Stereotypes may appear as **in-world beliefs** (NPCs, pamphlets) that the game can contradict or punish.
- Player-aligned text should not endorse bigotry; villains may embody it for narrative conflict.

## 5) Consistency checklist (per string)

- [ ] Is the joke about behavior or situation, not innate identity?
- [ ] Would this line work if read aloud to a mixed CR audience?
- [ ] Does the enemy or hero still read as a character, not a slur with stats?

## 6) Review

- Flag lines that reference real groups for **cultural review** before ship.
- Keep an alternate **serious** flavor line for sensitive markets if needed.
