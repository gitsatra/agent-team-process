# Agent Team Process

**Version 1 — approved by the owner on 2026-12-09.** Applies to every assistant in this workspace.

## خلاصه (فارسی)

- هر کار اول دسته‌بندی می‌شود: کار معمولی همان‌جا انجام می‌شود، بدون پژوهشگر و بدون کارگر تخصصی.
- کار تخصصی به کارگر همان حوزه می‌رود.
- اگر تخصص لازم بود و کارگرش نبود، کارگر محقق مهارت معتبر را پیدا، بررسی، آزمایش و نصب می‌کند؛ از آن به بعد آن کارگر متخصص همان حوزه است و حافظهٔ خودش را دارد.
- هیچ خروجی‌ای بدون شاهد (تست، اسکرین‌شات، لینک) و بازبینی مستقل تحویل نمی‌شود.
- پژوهشگر فقط برای تخصص تازه و تکرارشونده؛ برای کار یک‌باره و معمولی هرگز.

## 1. Triage first — the token rule

Classify every task before doing anything:

- **Light** — a question, lookup, small edit, routine operation, single-file fix, or any task whose done-criteria are obvious. Handle it directly in a normal work session. **No specialist worker, no researcher.**
- **Specialist** — needs a domain quality bar (UI/UX, SEO/GEO, API design, data, security, …), is multi-step, or has failed before. Route it to that domain's worker.
- **Unknown and recurring** — no worker covers the domain **and** the work will repeat or the bar is high. Route it to the researcher.
- **Unknown and one-off** — stays light. Do not research a specialty for a single small task.
- **If unsure** — start light; escalate only when evidence shows the need (failed checks, repeated rework, real domain risk).

Never send work to the researcher "to be safe". Research costs tokens and time; it is for building a missing, recurring specialty, not for routine tasks.

## 2. Registry

`registry.md` in this repository is the single map: **domain → worker → skills → status**. Every assistant reads it before routing. Status is `trial`, `active`, or `retired`. A domain with no worker is a signal to route to the researcher — only if the task also passes the triage rule above.

## 3. Roles

- **Router (every assistant).** Understands the task, picks the worker from the registry, hands over the owner's words unchanged, delivers the result back. Does not do specialist work itself.
- **Specialist worker.** One assistant per domain. Its persona names the domain, the skills it loads, its definition of done, and its reviewer. It keeps its own memory: what worked, what failed, open issues in that domain.
- **Researcher.** Finds candidate skills (GitHub with real stars, catalogs such as SpaceRing Harness), checks source, license, safety and whether the skill actually runs; trials it on a real task; writes the skill card; registers or creates the worker. A skill is "installed" only after a passing trial.
- **Reviewer.** Independent, read-only check of the output against the brief and the domain checklist. Nothing is delivered without its pass, unless the owner explicitly overrides.

## 4. Skill library

Each skill lives in `skills/<domain>/<skill>/` with:

- `SKILL.md` — when to use it, the workflow, the quality checklist.
- `references/` — examples and checklists.
- A card with: source URL, license, version, trial task and result, when **not** to use it.

Only tested skills enter the library. Never run an unreviewed third-party skill blindly; read it first (skills can carry prompt injection or destructive commands).

## 5. Quality gates — every task

Definition of Done:

1. Tests / build / lint pass — or the domain equivalent (screenshots for UI, contract tests for an API).
2. The domain checklist is complete.
3. An independent review has passed.
4. Every claim has evidence: command output, screenshot, link, diff. No "done" without proof.
5. Anything that cannot be verified is marked **unverified**.

Workers run with **ultracode on** and follow the Claude Code discipline: test first, small changes, verify before claiming. "0% hallucination" is achieved by mandatory verification, not by assertion — a system cannot promise zero errors, only that errors are caught before delivery.

## 6. Measurement

Track per worker: rework rounds, review findings, failed checks, and time to done. A skill that does not lower these is revised or retired. Keep the library small and proven rather than large and decorative.

## 7. Rollout

Pilot (two weeks): researcher + UI/UX worker + API worker + reviewer + registry. Expand domain by domain only when the pilot shows lower rework.

## 8. Escalate to the owner

Ask before: creating a new worker, adopting a skill with an unclear license or risky code, any irreversible action (merge, delete, publish), or when the domain of a task is genuinely ambiguous.
