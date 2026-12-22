# 15 — Community and feedback triage

How player reports reach the repo, how bad each one is, and how they become plan tasks or balance changes. Task P8-05 (doc 06 §5: "Community channels and feedback triage board live"). The fix and release side, including the 72-hour hotfix checklist, is in [14-release-process.md](14-release-process.md).

## 0. Where reports come in

- **GitHub issues** on the game's repo, through three forms in `.github/ISSUE_TEMPLATE/`:
  - `bug_report.yml` — *Reportar un problema*. Asks for the report zip, the version, the OS and the steps.
  - `balance.yml` — *Balance*. Too hard, too easy, a class or item out of line.
  - `feedback.yml` — *Comentarios e ideas*.
  Blank issues are off (`config.yml`), so every report starts from a form. The forms are in Spanish; labels and triage are in English.
- **In-game link** (P8-02, built). *Reportar problema* in Ajustes (title screen and the hub's pause card), and the title screen's card after an unclean exit, write the report zip and show its path with **Abrir carpeta** and **Abrir página de reportes**, which opens:

      https://github.com/betexcr/darkest-tico/issues/new/choose

  The URL is `BugReport.ISSUES_URL` in `scripts/autoload/bug_report.gd`. It is a placeholder: the owner confirms the public URL before launch. If the code repo stays private, players need a public issue tracker, and the link and the forms move there.
- **Other channels** the owner opens (a Discord, store reviews, email). The owner or an agent copies anything actionable into an issue, so there is one queue.

The report zip (P8-02, `reporte-<date>.zip` in the game's `reports/` folder and on the desktop) holds:
- the three save slots (`save_1.json` to `save_3.json`) with their `.bak`, any broken or newer-version copies, and `records.json`;
- `telemetry.jsonl`;
- the newest 2 Godot logs;
- `settings.cfg`;
- `info.txt`: the game and save version, a line per save slot, the OS, locale and screen.

Nothing is sent automatically. The player attaches the zip to the issue. Full list: doc 14 §4 step 1.

---

## 1. Severity

| Level | Meaning | Examples in this game | Response |
|---|---|---|---|
| **S1 — critical** | The player loses progress or can't play | The game crashes on start or on *Continuar*. A save slot is lost or reset. A save won't load after an update. A migration drops the roster or the colones. The game crashes when a fight ends. A fight that can never end (no one can act or hit; the stall rules don't kick in). | **72 hours** to a published fix (doc 14 §4). First reply the same day. |
| **S2 — major** | A main feature is broken, with a workaround | A fight softlock the player can escape by retreating or quitting to the title (S1 if it eats the save or the hero). A building page that won't open. Wrong rewards for a boss. A hero who can't be equipped. The ending screen doesn't show. A crash in one rare event. | Next planned patch, at most two weeks. Treat it like S1 if many players hit it. |
| **S3 — minor** | Works, but wrong or unfair | Balance: a class far behind, a boss that wipes every party on Aprendiz, prices that bankrupt the hacienda. A tooltip with the wrong number. Sounds missing. A hint that fires twice. | Batched into a balance micro-patch or a later release. |
| **S4 — cosmetic** | Doesn't change play | A typo or a mistranslated line. Text that overflows a card. A portrait that doesn't match a sprite. Ideas and wishes (they get `feedback`, not a severity). | Whenever it is cheap. Typos go in the next patch. |

When in doubt, pick the higher level and lower it after reproducing. A tone or sensitivity complaint about a line (doc 08 §3) is at least **S3**. If the line punches down, it is **S2**: it gets fixed in the next patch, and the owner sees it.

---

## 2. Labels

The forms apply the first two labels. Triage adds the rest. Each issue gets one label from each group.

| Group | Labels |
|---|---|
| Type | `bug`, `balance`, `feedback`, `question` |
| Severity (bugs and balance) | `S1`, `S2`, `S3`, `S4` |
| Area | `area:combat`, `area:map`, `area:hub`, `area:save`, `area:ui`, `area:text`, `area:art`, `area:audio`, `area:build` |
| State | `needs-triage` (the forms add it), `needs-repro`, `confirmed`, `in-plan`, `fixed-next`, `duplicate`, `wontfix` |

The owner creates the labels once on GitHub:
- Settings → Labels; or
- `gh api repos/<owner>/<repo>/labels -f name=S1 -f color=b60205`, once per label.

The forms name labels that may not exist yet. GitHub skips a missing label without an error.

---

## 3. Weekly triage routine

Once a week, and every day while an S1 is open. An agent can do steps 1–5 and leave the owner a summary. Only the owner (or a setup the owner approves) posts on GitHub.

1. **New issues.** Open everything with `needs-triage`. For each one:
   - set type, severity and area;
   - close duplicates with a link to the original (`duplicate`);
   - ask for the report zip if a bug has none (`needs-repro`).
2. **S1 first.** Any new S1 starts the 72-hour checklist (doc 14 §4) right away. Don't wait for the weekly pass.
3. **Reproduce.** Try every `needs-repro` bug that has a zip with the player's save (doc 14 §4, step 2). If it reproduces, set `confirmed`. If it doesn't after two tries and one question to the player, leave it open for 30 days, then close it with a kind note.
4. **Into the plan.** Every `confirmed` S1–S3 bug becomes a plan task (§5) and gets `in-plan`.
5. **Balance digest.** Group the week's `balance` issues and write them into `docs/playtests/` (§4).
6. **Close the loop.**
   - When a release ships, issues fixed in it get "Arreglado en X.Y.Z" and are closed.
   - Fixed but not yet released: `fixed-next`.
7. **Summary for the owner.** A few lines in the handoff: new issues by severity, what's in the plan, what's waiting for a decision.

---

## 4. Balance feedback → `docs/playtests/`

Balance complaints are opinions about numbers. One player's bad run is not enough to change `data/balance.json`.

1. Each weekly pass writes `docs/playtests/YYYY-MM-DD-community.md`:
   - every `balance` issue that week, grouped by topic (class, boss, region, economy, stress, Luz, hunger);
   - the version and difficulty each was on;
   - the report zip's telemetry, when attached.
2. A topic is a **signal** when it comes from several players, or one detailed report with telemetry. Check it against:
   - `tools/telemetry_report.py` on the attached telemetry;
   - `tools/sim_combat.gd` / `tools/playtest_campaign.gd` against the newest baseline in `docs/playtests/`;
   - the Beta targets in doc 06 §4 (P7-09).
3. A confirmed signal becomes a plan task (§5) with the numbers it will change and the sim run that will check it. It ships as a balance micro-patch (doc 14 §7). The report it came from is linked in the dev notes.
4. Feedback that is about a design choice ("I want no permadeath") goes to the owner. It is not a balance change.

---

## 5. From issue to plan task

1. **ID.** Use the next free ID in the current phase of `docs/12-phase-plan.md` (AGENTS §2). After launch, hotfixes use `P8-H<n>` in the P8 section.
2. **The task**, in the plan's usual shape:
   - `Status:` (`todo`, or `in-progress` for an S1 someone has taken);
   - `Spec:` the issue link plus the design doc it touches;
   - a one-line description of the bug as the player saw it, and the cause if known;
   - `Done when:` reproduced; fixed; regression test; changelog line.
3. **On the issue.** A comment with the task ID, and the `in-plan` label.
4. **Commits.** Start with the task ID, as always (`P8-H03: …`), and mention the issue (`#42`).
5. **When it ships.** The CHANGELOG's dev notes list the task and the issue. The issue is closed per §3 step 6.

Feature ideas from `feedback` don't become tasks on their own. They are collected in the weekly summary. The owner picks what goes into the plan, usually with the doc 06 §5 cadence (every 4–6 weeks a modifier, a trinket set and a balance micro-patch).

---

## 6. Replying to players

- Spanish, warm and short; the doc 08 voice for UI copy: clear first, joke second.
- Thank them, say what happens next, and never promise a date for S2–S4.
- For S1, give the 72-hour window.
- Never ask for personal data. The report zip holds only the game's own files.
- Before a player's save goes into the repo as a test fixture, they must agree (the bug form asks).
