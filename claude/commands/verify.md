---
description: Run the project checks and record evidence before claiming done
allowed-tools: Bash
---

Run the project's verification and report only what actually happened.

Resolve process paths against KIT ROOT: in a project install
`.agent-team/kit`, globally `~/.agent-team/kit`; if the entry file declares
KIT ROOT, use it.

1. If `<KIT ROOT>/scripts/verify.sh` exists, run it. Otherwise detect:
   - `pnpm` → `pnpm lint . && pnpm test`
   - `npm` → `npm run lint --if-present && npm test --if-present`
   - `cargo` → `cargo check && cargo test`
2. Record each run with `scripts/evidence.sh "<label>" -- <command>` when that
   script exists.
3. Report a table: check, command, exit code, key output line.
4. If a check fails, include the failing output and stop. Do not summarize it
   as a success.
5. If a check cannot run, say why and mark it `UNVERIFIED`.

Do not claim any check passed unless it ran in this session.
