# 14 — Release, patch and hotfix process

How a version of Darkest Tico goes from the repo to players, and how a broken release gets fixed within 72 hours (doc 06 §5). Task P8-03; the content-patch checklist is for P8-06. Triage of player reports (severity levels, labels, the weekly routine) is in [15-feedback-triage.md](15-feedback-triage.md).

Some of the tools named here are still being built. They are marked with their task:
- export builds: P8-01, `tools/build.sh` (built; see [doc 10 "Builds"](10-implementation-notes.md#builds-p8-01-2026-12-19));
- the report zip: P8-02, "Reportar problema" (built; `scripts/autoload/bug_report.gd`);
- the bot campaign soak runner: P6-51 / P6-53, under `tools/`.

Until they land, do that step by hand or note it as skipped in the release notes.

---

## 1. Versions

There are two version numbers. They are independent.

| | Game version | Save version |
|---|---|---|
| Where | `application/config/version` in `project.godot` | `const SAVE_VERSION` in `scripts/state/campaign_save.gd` |
| Format | Semver `MAJOR.MINOR.PATCH[-pre]`, e.g. `0.7.0-beta`, `1.0.0-rc.1`, `1.0.0` | A plain integer, e.g. `22` |
| Who sees it | Players: the title screen corner (P7-01), the changelog, the store page, bug reports | Nobody in the UI; it is written into every save slot |
| Changes when | A build is released | The save's shape changes |

Rules:
- The game version is read through `ProjectSettings` (`SettingsCard.version()`), never typed twice. The title screen, the report zip and the build script all read it from `project.godot`.
- A released game version is never reused. If `0.7.1-beta` turned out broken, the fix is `0.7.2-beta`, even if it only reverts.
- A save version is never reused either. `v14` was never released and stays skipped. Bump by one.
- Pre-release suffixes: `-beta` during Beta (P7), `-rc.N` for launch candidates, none from launch (`1.0.0`, P8-07) on.

### 1.1 What bumps what

| Change | Game version | Save version | Changelog |
|---|---|---|---|
| Hotfix (crash, softlock, save bug, wrong text) | PATCH (`1.0.0` → `1.0.1`) | Only if the fix changes the save shape (avoid it in a hotfix) | Yes |
| Balance micro-patch (`data/balance.json`, enemy or skill numbers) | PATCH | No | Yes, with before/after numbers in the dev notes |
| Content patch (event modifier, trinket set, new events; data only, §6) | MINOR (`1.0.x` → `1.1.0`) | No (if it needs a save change, it is a feature release) | Yes |
| Feature release (new system, class or region pack, challenge mode) | MINOR | Often | Yes |
| Leaving Beta (launch) | `1.0.0` | — | Yes |
| A deliberate break of old saves | Never planned. If it ever happens: MAJOR, and the owner decides | — | — |
| Docs, tools, tests only | None | No | No (not player-facing) |

Work that lands between releases goes under `## [Sin publicar]` in `CHANGELOG.md` (§3). The version is set when the release candidate is cut.

---

## 2. Release candidate checklist

An agent prepares the candidate; the owner tests and publishes it (§8). Do the steps in order and write the result of each in the release's dev notes.

1. **Pick the version.** Use §1.1. Set `application/config/version` in `project.godot`. Commit: `<task or REL>: version X.Y.Z`.
2. **Changelog.** Rename `## [Sin publicar]` to `## [X.Y.Z] — YYYY-MM-DD` and add an empty `## [Sin publicar]` above it. Check that every player-facing change since the last release has a Spanish line (§3).
3. **Validator.** `python3 tools/validate_data.py` exits 0. Known picture warnings are fine; new ones need a line in the dev notes.
4. **Import and tests.** `godot --headless --path . --import`, then `godot --headless --path . -s tests/run_tests.gd`. Every file passes and nothing prints `SCRIPT ERROR`. This includes `tests/test_save_migration.gd`, which loads every fixture in `tests/fixtures/`. Then run it once with `-- --long` (P7-08: adds a short crash soak and the performance probe) and once with `-- --seed random` (the seed is printed; a failure there is a flaky test and needs a fix before the release). Then the **screenshot diff** against the last release ([doc 10 "QA"](10-implementation-notes.md#qa-p7-08-2026-12-19)): `tools/screens.gd` on the release tag into `build/screens_baseline` and on the candidate into `build/screens`, then `python3 tools/screens_diff.py build/screens_baseline build/screens --diff-dir build/screens_diff`. Look at every flagged screen and list the intended changes in the dev notes.
5. **Save fixtures.** If `SAVE_VERSION` changed since the last release, the outgoing version's fixture is in `tests/fixtures/` (§5). Also load one real save from the last public build (the owner keeps one per release).
6. **Soak.** Run the bot campaign soak runner (P6-53) over every region and difficulty. Target: crash-free ≥ 98% (doc 12, P6-53), no `SCRIPT ERROR`. Summarise with `python3 tools/telemetry_report.py <log>`. A balance release also runs `tools/sim_combat.gd` and `tools/playtest_campaign.gd` and compares with the newest baseline in `docs/playtests/`.
7. **Builds.** Push the candidate as `release/X.Y.Z`: `.github/workflows/release.yml` (P8-09) runs `tools/build.sh`, starts the Linux build and, on a Windows machine, the zipped `.exe` and, on an Apple-chip and an Intel Mac, the zipped `.app` (P8-12) with `-- --smoke`, and leaves the three downloads in a **draft** release `vX.Y.Z` with the notes from `CHANGELOG.md` (`tools/release_notes.py`). A new push replaces the draft; a published version is refused. By hand: `tools/build.sh` (P8-01, Linux or Git Bash on Windows; how it works, the filters and the sizes are in [doc 10 "Builds"](10-implementation-notes.md#builds-p8-01-2026-12-19)) exports Windows, Linux and macOS into `build/` and runs the build of the system it is on headless with `-- --smoke`, which must end in `SMOKE PASS`. Note the build sizes in the dev notes.
8. **Owner smoke.** The owner downloads the Windows zip from the draft release and opens it: the title shows the new version and their campaigns in the three slots; *Continuar* loads the last one; one expedition and one week change work.
9. **Merge and publish.** The owner merges the release branch into `main` with a merge commit, then presses **Publish release** on the draft. GitHub creates the tag `vX.Y.Z` on the commit that was built. From then on that save version is closed: the next change of shape bumps it (§5).

A candidate that fails a step is fixed and the steps run again from step 3. The version number does not change until something is published.

---

## 3. `CHANGELOG.md`

One file at the repo root, newest version first.

```markdown
## [Sin publicar]

## [1.0.1] — 2027-01-12

### Para jugadores
- **Arreglado:** el juego ya no se cae al huir de una emboscada nocturna.
- **Balance:** el Cadejo pega un poco menos en Aprendiz.

### Dev notes
- P8-H01 (#42): null check in `combat_controller.gd` retreat path; regression test `tests/test_retreat.gd`.
- `data/balance.json` `drops.*` unchanged. Save version 22 (unchanged).
- Verified: validator 0 errors, 41/41 tests, soak 50 sessions 100% crash-free.
```

Conventions:
- **Para jugadores** is Costa Rican Spanish, short and plain, within doc 08's tone ("UI copy: clear first, joke second"). Start each line with **Nuevo**, **Cambio**, **Balance** or **Arreglado**. Say what the player notices, not the file. No task IDs here.
- **Dev notes** are English: task IDs, issue numbers, files or data that changed, the save version (and "unchanged" when it is), what was verified and what was not.
- Each agent adds its lines under `## [Sin publicar]` in the same commit as the change. The release step (§2.2) only renames the heading.
- Don't overclaim. Something still in `review` in the plan may be listed, but say it is Beta or unfinished.
- Dates are `YYYY-MM-DD`.

---

## 4. The 72-hour hotfix checklist

For S1 issues (doc 15 §1: save loss, crash, a fight that can't end). The clock starts when the owner or an agent first sees the report. S2 issues use the same steps but go into the next planned patch unless they block many players.

| By | Step |
|---|---|
| T + 4 h | 1. Triage |
| T + 24 h | 2. Reproduce, 3. Fix |
| T + 48 h | 4. Regression test, 5. Build the candidate |
| T + 72 h | 6. Publish, 7. Announce |

**1. Triage.**
- Read the issue and download the report zip (P8-02, *Reportar problema* in Ajustes, or the title screen's card after a crash). `reporte-<date>.zip` holds:
  - every save slot (P9-80): `save_1.json` to `save_3.json`, their `.bak` (and a `.tmp` left by a crash), any `save_<n>.broken-*.json` and `save_<n>.newer-v*.json`; `save.json` and its copies from builds before the slots; `records.json`;
  - `telemetry.jsonl` (and `telemetry.jsonl.1` when it rotated), with a `crash_detected` line after every unclean exit;
  - `logs/`: the newest 2 Godot logs (`user://logs/`; the current session's `godot.log` and the one before, which is the crashed session when the report came from the crash card);
  - `settings.cfg`;
  - `info.txt`: game version, `SAVE_VERSION`, OS name and version, locale, screen and window size, video adapter, campaign week, the open slot and a line per slot, the date, and the crashed session's version and start time when there was one.
- Confirm severity with doc 15 §1. Label it `S1` and `confirmed` or `needs-repro`.
- Reply to the player the same day, in Spanish: "Lo estamos revisando".
- Add a plan task: the next free ID in the current phase (or `P8-H<n>` after launch), `Spec:` the issue link, status `in-progress`.

**2. Reproduce with the player's save.**
- Use a build of the **same game version** as the report (check out the tag `vX.Y.Z`).
- Never overwrite your own saves. Copy the player's `save_<n>.json` files (and `.bak`) into the dev user folder of a scratch profile; `info.txt` says which slot was open:
  - Windows `%APPDATA%\Godot\app_userdata\Darkest Tico\`
  - Linux `~/.local/share/godot/app_userdata/Darkest Tico/`
  - macOS `~/Library/Application Support/Godot/app_userdata/Darkest Tico/`
- Read the log's last lines and the telemetry's last `mission_end` / `session` / `crash_detected` lines. They say where the player was.
- If it only happens in a fight or on the map, try to cut it down to a headless script: `GameState.apply_save_data(JSON)` and then the step that breaks. Tests run with `SaveService` off, so they never touch the real save.

**3. Fix.**
- The smallest change that removes the cause. A hotfix is not the place for refactors or balance changes.
- Avoid save-shape changes in a hotfix. If one is unavoidable, follow §5 in full (fixture first).
- If the player's save is already damaged, the fix also repairs it on load (a migration-style cleanup in `apply_save_data`). The player should not have to start over.

**4. Regression test.**
- Add a test that fails before the fix and passes after: a new block in the closest `tests/test_*.gd`, or a new file.
- If the player agreed (the bug form asks), keep their save as `tests/fixtures/reports/issue_<n>.json` and load it in the test. Strip nothing; saves hold hero names, not personal data. Without consent, rebuild the case by hand.

**5. Build the candidate.** Run the release checklist (§2) with a PATCH bump. A shorter soak is fine for a hotfix (a few sessions), but the full test suite is not optional.

**6. Publish.** The owner uploads the builds and tags `vX.Y.Z`.

**7. Announce.**
- The Spanish note goes wherever the game is published, and in the issue.
- Close the issue with "Arreglado en X.Y.Z".
- Mark the plan task `done` and write the handoff.

If the deadline slips, the owner posts a short Spanish update in the issue before T + 72 h saying what is known and when to expect the fix.

---

## 5. Save compatibility

Saves are a campaign of many hours (doc 06 risk register: "Save corruption in long campaigns"). The rules:

1. **Never break an old save.** Every save version from v3 on must still load with today's code (`tests/test_save_migration.gd` checks it).
2. **Every bump has a fixture and a migration.** Before changing the save shape:
   1. Make the outgoing version's fixture, `tests/fixtures/save_v<N>.json`, with `tools/dump_save.gd` from that version's commit. Add its row to `tests/fixtures/README.md` (the steps are there).
   2. Bump `SAVE_VERSION` by one.
   3. In `apply_save_data`, read the new keys with a safe default for older saves, with a `# v<N+1>` comment that says what older saves get.
3. **Add, don't rename.** Never rename or remove a save key or a content id (item, skill, class, enemy, region) without a migration that maps old to new. A removed item in an old save must turn into something harmless, never a crash.
4. **The save is written safely.** `SaveService` (through `scripts/data/safe_file.gd`) writes a temp file, keeps the previous good save of each slot as `save_<n>.json.bak` and copies an unreadable save aside (`save_<n>.broken-<time>.json`) before falling back to the `.bak`. Don't bypass it.
   - **A file is never overwritten or dropped by a move.** Renaming or relocating saves goes through `SafeFile.move_set`, and `tests/test_save_slots.gd` must cut it off after every step (P9-80 moved the single `save.json` to slot 1 this way; doc 13 §2).
5. **Write the save version in the changelog's dev notes** on every release, even when it is unchanged.

### 5.1 Rolling back a bad release

- **Preferred: fix forward.** Ship a new PATCH version that reverts or fixes the bad change (`git revert`, never a force-push or a moved tag).
- **Re-publishing an older build** is safe only if the bad release did **not** bump `SAVE_VERSION`. A build from the first release after 0.7.0-beta on (P8-02) refuses a newer save instead of loading it: `SaveService` never loads or overwrites it, and its slot on the title screen says *"Está a salvo, pero esta versión del juego no la puede abrir"*, with a card that explains what to do (it shows by itself when it is the campaign played last). The player can wait for the fix or play in another slot. *Borrar* on that slot moves the save aside as `save_<n>.newer-v<N>.json` (and `.bak`). Builds older than that guard silently drop the keys they don't know. So if the bad release bumped the save version:
  - don't roll back the build;
  - fix forward;
  - if a rollback is unavoidable, the announcement tells players that the older build won't open those campaigns, and to leave them in their slots until the fix is out. When the fixed version is out, *Continuar* works again. A save that was moved aside comes back by renaming `save_<n>.newer-v<N>.json` to `save.json`: the next start puts it in the first free slot.
- **Rolling back to a build from before the slots** (0.7.0-beta or older) hides every campaign: those builds only look at `save.json`, find none and start a new one. The saves stay on the disk. Going forward again shows them all, and the campaign the old build made goes to the next free slot (or waits if there is none).
- A release tag stays where it is. The rolled-back version gets a changelog line: "Retirada: usá la X.Y.Z".

Resolved (P8-02, 2026-12-19; per slot since P9-80): the newer-save guard above, tested in `tests/test_reports.gd` and `tests/test_save_slots.gd` with a fake v999 save.

---

## 6. Content-patch checklist (P8-06)

A content patch adds cadence content (doc 06 §5: an event modifier, a trinket set, events, a balance micro-patch) **as data only**. P8-06 built the framework: seasons (event modifiers) in `data/modifiers.json` (rules in `scripts/domain/modifiers.gd`), trinket sets in `data/item_sets.json` with accessories that share a `set` id (rules in `scripts/domain/item_sets.gd`). §6.1 and §6.2 say how to add each.

1. **Data only.** The diff touches `data/*.json`, new art with its `.metadata.json`, `CHANGELOG.md` and docs. A change under `scripts/` makes it a feature release instead.
2. **No save change.** The new ids must load in an old save and an old save must load with them. If the content needs new saved state, it is a feature release (§1.1).
3. **Validator passes:** `python3 tools/validate_data.py` exits 0. Content rules from AGENTS §4 apply:
   - new accessories have Tico names and are sold only where their shop says;
   - cursed trinkets come only from the Feria;
   - no infernal gear in drops;
   - enemies keep their 3 drops, elements and family.
4. **Texts:** Costa Rican Spanish, checked against doc 08 §5. New terms get a Glosario entry (`data/glossary.json`, P7-03).
5. **Tests:** the full suite passes. Add a test block if the content uses a rule in a new way, e.g. a modifier that touches drops.
6. **Balance:** a modifier or set that changes combat numbers gets a `tools/sim_combat.gd` before/after. A short soak shows no crash.
7. **Version and notes:** MINOR bump. A Spanish **Nuevo** line per piece of content. Dev notes list the data ids added.
8. **Release:** §2 from step 3.

### 6.1 Turning on, turning off or adding a season (event modifier)

A season holds for whole campaign weeks. Nothing about it is saved: which one is active follows `GameState.week` only, so turning one on or off never breaks a save.

1. Add an entry to `data/modifiers.json` `modifiers` (or reuse a shipped one): `id`, `name` and `desc` in Costa Rican Spanish (doc 08), `enabled`, `weeks`, optional `start_week`, and `effects` with only these keys (the validator rejects others):
   - `light_decay_pct`, `drop_pct`, `loot_pct`, `stress_pct`, `event_gold_pct`: whole %, −100 or more;
   - `price_pct` {`consumable` | `healing` | `weapon` | `armor` | `accessory`: %}, the same categories as town events;
   - `enemy_hp_pct` {family: %}: `espantos`, `culto`, `bestias`, `penados`, `infernales`;
   - `reliquias_bonus`: +N Reliquias on every grant.
2. Pick how it runs with the file's `selection`:
   - `first_enabled`: the first enabled entry whose weeks hold the current week is active. `start_week` defaults to 1; `weeks` 0 means to the end of the campaign. To run a season for the whole patch, set `enabled: true` and `weeks: 0`.
   - `rotation`: the enabled entries take turns in file order from `rotation_start_week`, each for its `weeks` (1 or more) followed by `rotation_gap_weeks` normal weeks, and the cycle repeats. The base game ships this one (P9-03): the three seasons from week 9, with 4 normal weeks after each.
3. Set `enabled: true` on the one(s) the patch ships. A new entry joins the rotation after the last one, which moves the later turns of campaigns already under way; to run only one season for a while, set the others to `false`.
4. Effects stack with the week's town event: price % adds, multipliers multiply.
5. Check it in the game: the town banner and the expedition top bar show a chip with the season's name; its tooltip lists the effects and the weeks left.
6. Tests: `tests/test_modifiers.gd` checks every shipped example with `ModifiersScript.set_override([...])` (the override counts from week 1 as `first_enabled`) and the order of the shipped rotation. A new effect key is a code change (a feature release): add it to `EFFECT_KEYS` in `modifiers.gd`, `MODIFIER_EFFECT_KEYS` in the validator, `effect_lines`, the hook in `GameState` and a test.

### 6.2 Adding a trinket set

1. Add the set to `data/item_sets.json` `sets`: `id`, `name` and `desc` in Costa Rican Spanish, `pieces: 2` (a hero wears 2 accessories), and the bonus as `bonus` (gear stat keys: damage, accuracy, crit, dodge, speed, hp_max, prot, stress_resist), `status_resist` (categories in `data/statuses.json`) and/or `resist` {element: multiplier}.
2. Mark each piece in `data/items.json` with `"set": "<id>"`. Pieces are ordinary accessories: the Feria Nocturna sells them, they are not cursed and not infernal (the validator checks). New pieces follow the accessory rules in AGENTS §4: Tico names, a price, and an icon with its `.metadata.json` (a missing icon is only a validator warning).
3. Two copies of the same piece do not make a set; the bonus needs different pieces.
4. Check it in the game: the item card lists "Juego: … (pieces)" and the 2-piece bonus; the hero card shows "Juego: X (1/2)", green at (2/2).
5. Keep the bonus around one ordinary accessory's worth (doc 04 §9), and run `tools/sim_combat.gd --gear` before/after.

---

## 7. Balance micro-patches

- Numbers live in `data/balance.json` and the data files, never in scripts (AGENTS §2).
- Each change has a before/after from `tools/sim_combat.gd` and, for economy, `tools/playtest_campaign.gd`. Write the report in `docs/playtests/` and link it from the dev notes.
- Player balance feedback reaches this step through doc 15 §4. One report is a signal, not a reason to change a number.
- PATCH bump. No save change.

---

## 8. Who does what

| Step | Agent | Owner |
|---|---|---|
| Triage, labels, first reply on an issue | Drafts the labels and the reply | Posts or approves (agents only post if the owner set that up) |
| Reproduce, fix, regression test | Yes | Reviews `review` tasks |
| Changelog lines | Yes, with every change | Reads the Spanish |
| Version bump, release candidate, builds | Yes (§2 steps 1–7) | — |
| Smoke test on a real window | — | Yes (§2.8) |
| Tag, upload, store page, announcement | Prepares the text | **Publishes** (only the owner) |
| Rollback decision | Recommends | Decides |
| Deliberate save break | Never | Decides, if ever |
