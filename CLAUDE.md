# Working rules

Read [README.md](README.md), [PLAN.md](PLAN.md) and the milestone's issue. The goal is source that
rebuilds One-Nil 95, `1-095.EXE`; research serves that goal.

1. **The edition is 95.** One-Nil 96 (`1-0.EXE`) and its findings, F40 included, are leads. A 96
   finding enters this repository as code or a name only after it is re-established on 95; its class
   goes in `inventory/findings.tsv`, and in `config/symbols.tsv` (code) or `config/data.tsv` (data). A record
   field without 95 evidence stays `UnknownNN` in `src/pas/gamedata.pas`.
2. **The original decides.** `make verify` must keep passing: generated and hand-written assembly
   reproduces the unpacked program byte for byte. High-level source that does not match bytes goes in
   the mixed build and needs a differential run against the original machine code.
3. **Say what a thing is.** Raw binary, `db` directives, generated disassembly, hand-written assembly,
   high-level source, differentially verified: they are counted apart. A listing or decompiler output
   is not recovered source, and neither is `src/gen`, although it is committed and builds the program.
   Never edit `src/gen` by hand: change the configuration or the recovered source and run `make analyze`.
4. **Preserve** integer widths, overflow, record layouts, calling conventions, random-number
   consumption, event order, timing and quirks. No fixes, no speculative football rules.
5. **Private stays private.** The repository is public. Never commit or print game files, saves,
   screenshots, memory dumps, built executables, credentials or a proprietary compiler. The exceptions
   are the generated disassembly in `src/gen/*.asm` (owner decision, 2026-12-24) and the program's tables, texts and
   screens in `src/tp7/*.pas` (owner decision, 2026-12-25).
   Never change the Drive folder. Run `make check-private` before pushing; name every path in `git add`.
6. **Tests.** Public tests need no private file. Say which private checks ran. Show that a new
   comparison can fail.
7. Do not modify onenil, onenil-archaeology or opengoal2, and do not depend on them at build time.
8. One milestone task per branch and PR, with exact reproduction commands. Merge a pull request to `main` once its
   checks pass (owner decision, 2026-12-24). Do not tag.
