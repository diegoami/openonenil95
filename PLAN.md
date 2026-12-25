# Roadmap

The only roadmap of this repository. Issues hold the status of each milestone; figures are in
[inventory/progress.json](inventory/progress.json). The end state:

```sh
make bootstrap && make build && make verify      # build/1-095.EXE, no original needed to build
```

| | Milestone | Deliverable | Depends on |
| --- | --- | --- | --- |
| [R0](https://github.com/diegoami/openonenil95/issues/1) | Binary analysis and reproducible toolchain | verified image, pinned tools | |
| [R1](https://github.com/diegoami/openonenil95/issues/2) | Complete disassembly and executable reassembly | `build/1-095.EXE` from generated source | R0 |
| [R2](https://github.com/diegoami/openonenil95/issues/3) | Symbol, type, record and run-time recovery | typed data source, named routines | R1 |
| [R3](https://github.com/diegoami/openonenil95/issues/4) | Incremental high-level decompilation with mixed builds | `build/1-095-mixed.EXE` with whole units in Pascal | R1; types from R2 as needed |
| [R4](https://github.com/diegoami/openonenil95/issues/5) | Match, player and management routines | the game units as source | R2, R3 |
| [R5](https://github.com/diegoami/openonenil95/issues/6) | Complete source-based reconstruction | the executable built from recovered source only | R4 |
| [R6](https://github.com/diegoami/openonenil95/issues/7) | Verification and frozen release | release candidate and coverage report | R5 |

## R0 Binary analysis and reproducible toolchain

- [x] `make unpack` reproduces every value in `target.json`; an independent unpacker gives the same image and relocations.
- [x] Header, relocations, entry registers, stack, data segment and calling conventions documented with evidence and discrepancies ([docs/r0-binary.md](docs/r0-binary.md)).
- [x] Compiler family identified with stated confidence; open tools selected and pinned.
- [x] Relocation decoding tested on synthetic files, two load segments and out-of-range entries included.

## R1 Complete disassembly and executable reassembly

- [x] `make analyze build verify`: image, relocations, entry, stack and allocation identical, with no raw binary inclusion.
- [x] Every instruction is assembler text; `db` is left for constants only, and is counted.
- [x] The rebuilt executable plays a match week in DOSBox like the original.
- [ ] The 421 unclassified constant bytes in code segments are explained or typed (Borland real constants, vector list, emulator code).
- [ ] Offsets that code keeps as plain numbers are symbolic, shown by a build with padding inserted inside every unit that still passes `make run-compare`.
- [x] The original's uninitialised data is laid out as variables, not as address labels ([config/data.tsv](config/data.tsv); 6,111 of 22,096 bytes are declared as not understood).

## R2 Symbol, type, record and run-time recovery

- [ ] The 42,288 bytes of initialised data become typed declarations; strings and tables regenerate byte for byte. *All but 282 bytes; 2,069 bytes have an inferred extent ([docs/r2-data.md](docs/r2-data.md)).*
- [x] Player, team, competition and save records declared once, sizes and offsets checked against 95 code and a 95 save (`make check-records`).
- [ ] Every record field has a meaning shown on 95, or a stated reason why not. *See `record_fields_understood` in progress.json.*
- [ ] Every run-time and studio-library routine the game calls is named, with its contract. *The studio library's are, and what the Pascal source needs of Borland's; the compiler's own helpers (string loads, sets, Real) keep their addresses as names. Borland's run-time is replaced by our own code in the mixed build, see the decision below.*
- [ ] `inventory/findings.tsv`: no `unverified` entry for any finding the source relies on.

## R3 Incremental high-level decompilation with mixed builds

- [x] First routines compiled from Pascal, linked at another address and equal to the original in register, memory and side-effect comparisons, with a failing control.
- [x] The first whole unit, `MATCHAUX` (7,120 bytes, 51 routines), in Pascal, its generated source removed from the mixed build ([docs/r3-matchaux.md](docs/r3-matchaux.md)).
- [x] The second, `HELPERS` (4,864 bytes, 49 routines), called by every other game unit ([docs/r3-helpers.md](docs/r3-helpers.md)).
- [ ] Every routine moved to Pascal has a differential case set; `make differential` finds them from the configuration. *True of all 829; the units and their cases are still named in the tool. Every original instruction that can run must run, and `make mutate` tests the cases.*
- [x] `CAREER` (7,824 bytes, 25 routines): the main menu and the manager's desk ([docs/r3-units.md](docs/r3-units.md)).
- [x] `FINANCE` (15,632 bytes, 77 routines), the main program, `EMPTYU` and `SMALLU`.
- [x] `SEASON` (20,320 bytes, 87 routines).
- [x] `COMPET` (31,568 bytes, 181 routines).
- [x] The last game unit: `MATCH` (60,912 bytes, 271 routines), in two Pascal units.
- [x] The studio library (24AC, 7,646 bytes, 85 routines).
- [x] Borland's run-time (8,086 bytes) replaced by our own code in the mixed build ([docs/r3-units.md](docs/r3-units.md)).
- [x] A skill of an over-confident player in a side that is not boastful: the original reads an uninitialised variable (0AB5:1B34), and two of three played seasons go another way for it. The Free Pascal build keeps 0 (owner decision, 2026-12-25); `src/tp7` has the original's code.
- [x] Every unit matches the original's bytes under Turbo Pascal 7.0: the whole program does, 207,472 bytes ([docs/r3-turbo.md](docs/r3-turbo.md)).

## R4 Match, player and management routines

- [x] `MATCH`, `MATCHAUX`: quick match and watched match, with the ordered random draws equal to the original's from fixed seeds on 95. *One uninitialised variable excepted, see [docs/r3-units.md](docs/r3-units.md).*
- [x] `SEASON`, `CAREER`, `FINANCE`, `COMPET`: a season's weeks give the same save files as the original: eight scripted managers for 60 weeks each ([docs/r3-units.md](docs/r3-units.md)). *With the variable of 0AB5:1B34 set to 0 in the original too.*
- [ ] First divergence reported for every comparison; truncated traces rejected.

## R5 Complete source-based executable reconstruction

- [x] The build does not open the original: `make build verify` passes in a clean checkout.
- [ ] Generated source in `progress.json` is zero: every module of `src/gen` is replaced by recovered source, apart from data files the player supplies.
- [ ] That fully recovered executable boots, loads a 95 save, plays and saves.

## R6 Binary and behavioural verification, frozen release

- [ ] Reported apart: matching the unpacked program, matching the packed file, matching behaviour.
- [ ] Held-out differential scenarios with denominators; known gaps listed.
- [ ] The packed file: an LZEXE 0.91 compressor that reproduces the 106,784 bytes, or a statement that it is out of scope.
- [ ] Tracked files audited for private material; release notes and tag proposed to the owner.

## Owner decisions

**Decided 2026-12-24:** the generated disassembly, with the game's code, texts and tables, is committed in
`src/gen`. Executables, data files, saves and screenshots stay out.

**Decided 2026-12-25:** the units are rewritten for Turbo Pascal 7.0, which the owner supplied privately, until they match the
original's bytes ([docs/r3-turbo.md](docs/r3-turbo.md)). The compiler stays out of the repository.

**Decided 2026-12-25:** the tables, texts and stored screens stand in the Pascal source, `src/tp7`, so that the program builds without
the disassembly.

**Decided 2026-12-25:** the variable the original reads at 0AB5:1B34 without setting it stays 0 in the Free Pascal build. What it holds is
left over from earlier calls, in one place an address that depends on where DOS loaded the program.

**Decided 2026-12-25:** Borland's run-time (`CRT`, `DOSUNIT`, `SYSTEM`) is replaced by our own code. Its disassembly stays in `src/gen`
for the exact build only.

Needed:

None open.
