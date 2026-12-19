# EscortWarning: notes for agents

- Issues, pull requests, commit messages and comments are in English. In-game strings have English and French versions (`EscortWarning/Locales.lua`).
- `SPEC.md` is the source of truth for behaviour: update it in the same PR as the change.
- One file per job (see SPEC.md "Implementation notes"); put new code in the file of its feature, not in `Core.lua`.
- Keep logic without the game API in `Detect.lua` / `Readiness.lua` (`Summarize`), with busted tests in `spec/`. Call game APIs through `ns.Try` (Forever blocks some of them).
- The test stub (`spec/helpers.lua`) is strict: a widget method it does not know is missing, like on a plain frame of the game. Add a real game method to its no-op list or implement it; never make unknown methods succeed silently.
- Run `tools/check.sh` before pushing. Bump `## Version` in `EscortWarning/EscortWarning.toc` with every change to `EscortWarning/` (the CI checks it).
- Pull requests are squash-merged.
