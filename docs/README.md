# Tico Gothic Roguelike — Design Package

Index of design documents implementing the Tico Gothic Roguelike plan. Do not edit the external plan file in `.cursor/plans/`; maintain specs in this folder.

| Doc | Contents |
|-----|----------|
| [01-core-systems-spec.md](01-core-systems-spec.md) | Loop, combat, stress/afflictions, map/camp, missions, rewards |
| [02-hacienda-hub-design.md](02-hacienda-hub-design.md) | Hacienda as Darkest Dungeon hub mirror, buildings, upgrades |
| [03-class-roster-v1.md](03-class-roster-v1.md) | 16 hireable Costa Rican jobs, roles, signature skills |
| [04-economy-progression-balance.md](04-economy-progression-balance.md) | Currencies, costs, rewards, pacing, sinks/faucets |
| [05-regions-enemies-bosses.md](05-regions-enemies-bosses.md) | Regions, enemy families, boss ladder, narrative hooks |
| [06-production-roadmap.md](06-production-roadmap.md) | Phases, milestones, exit criteria, risks, KPIs |
| [07-expedition-events-and-taxonomy.md](07-expedition-events-and-taxonomy.md) | Map node taxonomy, curio/trap/event tables |
| [08-content-standards-satire.md](08-content-standards-satire.md) | Satirical folkloric tone guardrails |
| [09-paper-prototype-playtest.md](09-paper-prototype-playtest.md) | Prep → mission → recover → upgrade paper loop |
| [10-implementation-notes.md](10-implementation-notes.md) | Runtime tuning (luz / low-light stress) |
| [11-stable-diffusion-pipeline.md](11-stable-diffusion-pipeline.md) | Local SD workflow, folders, prompts, `tools/sd_export.py` |
| [13-architecture.md](13-architecture.md) | Code layers, save system, encounter flow, status engine, data file schemas |
| [14-release-process.md](14-release-process.md) | Versions, changelog, release candidate, 72-hour hotfix, save compatibility, rollback, content patches |
| [15-feedback-triage.md](15-feedback-triage.md) | Player reports, issue forms, severity S1–S4, labels, weekly triage, reports → plan tasks |
| [16-english-glossary.md](16-english-glossary.md) | English translation: fixed terms, what stays in Spanish, voice, how to fill `locale/en.po` |
| [17-cuentas-pendientes.md](17-cuentas-pendientes.md) | Settle ghosts instead of only killing them: the Sótanos prototype (built, in no release), the playtest, the ideas that wait on it |
| [12-phase-plan.md](12-phase-plan.md) | **Working backlog**: agent-sized tasks per phase, status, acceptance |
| [HANDOFF.md](HANDOFF.md) | **Handoff log**: newest entry = current state + next step |

Read order: `01` → `02` → `03` → `04` → `05` → `06`; use `07`–`09` for content and playtesting; `10`–`11` and `13` for implementation and art; `14`–`15` for releases and player feedback. Agents: start with [../AGENTS.md](../AGENTS.md) → [HANDOFF.md](HANDOFF.md) → [12-phase-plan.md](12-phase-plan.md).
