# EasyTradeGuard contributor guidance

- Work only in this repository on a dedicated branch. Target Forever 16001 and Lua 5.1. Write original dependency-free code. Consult Forever UI and generated documentation for API contracts.
- Observe trade events and readable data only. Guard secret values before use. Treat failed or restricted reads as unknown. Exclude enchant slot 7 from transferred goods.
- Never inspect forbidden frames, hook or modify protected controls, block or automate trades, capture hidden input, collect chat or transmit records. Keep export explicit and local.
- Acceptance and closure do not prove completion. Require explicit verification for bookkeeping. Avoid safety, fraud or market value claims.
- Run `luac5.1 -p *.lua tests/*.lua` and `lua5.1 tests/run.lua`. Follow the README two-player checklist and disclose any unverified behavior.
- Obtain explicit owner approval before pushing main, opening PRs, tagging, adding a license or publishing any release including CurseForge.
