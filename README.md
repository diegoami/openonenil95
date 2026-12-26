# One-Nil 95 reconstruction

Recover human-readable, compilable source for the DOS game *One-Nil 95* (`1-095.EXE`) and rebuild a
working executable from it. The original executable is the oracle, not an ingredient: the end state
builds from this repository's source alone. No gameplay changes, no modernisation.

[onenil-archaeology](https://github.com/diegoami/onenil-archaeology) (research) and
[onenil](https://github.com/diegoami/onenil) (a modern engine) are separate, read-only references.

## Where it stands

Release: [v1.0](https://github.com/diegoami/openonenil95/releases/tag/v1.0).

| | |
| --- | --- |
| Rebuilt program | `build/1-095.EXE`: the unpacked program reproduced exactly (207,472 image bytes, 2,649 relocations, entry, stack, allocation). It runs in DOSBox with the original data |
| How, without a private compiler | 62,335 instructions reassembled by NASM as text, none as bytes, linked by a linker in this repository |
| Its source | complete enough to build without the original. **0.13 %** is hand-written (7 routines, 266 bytes); the rest is disassembly *generated* from the executable, committed in `src/gen`. This row is about the build with NASM; the Pascal below has none of it |
| Data | the whole data segment is declared and typed: screens and texts are readable, 281 initialised bytes are not understood; record types in Pascal, checked on the code and a save |
| High-level source | everything the game's makers wrote: ten game units and their studio library, 829 routines, 97 % of the code bytes, are Pascal. Compiled into a mixed build together with our own run-time instead of Borland's: no disassembled code is left in it. Every routine equals the original machine code in 59,694 differential calls (those of the run-time included), whole matches among them; the mixed build starts a new game, plays quick and watched matches and writes the same save. It needs no private compiler, and its bytes are not the original's |
| Byte-matching source | **all of it**: `src/tp7`, compiled by the original's compiler, Turbo Pascal 7.0, is the original program. Its tables, texts and screens are in the source; nothing comes from the disassembly. Every one of its 207,472 bytes is equal, Borland's units included, and so are entry, stack, heap limits and relocations ([docs/r3-turbo.md](docs/r3-turbo.md)). The compiler is private and not in this repository |
| Whole seasons | sixteen scripted managers play original and mixed build in the emulator, most for 60 weeks: every display and every saved game equal, but for one value the original never sets ([docs/release.md](docs/release.md)) |
| Not reproduced | the LZEXE-packed distribution file; the original MZ header padding (LZEXE discards it) |

Current figures: [inventory/progress.json](inventory/progress.json). Work and its order: [PLAN.md](PLAN.md), the only roadmap.
**[How the game works](docs/architecture.md)**: the calendar, clubs and players, money, the match engine, random numbers, and what to know before porting it.
Evidence: [docs/r0-binary.md](docs/r0-binary.md) (the binary, compiler, toolchain),
[docs/r1-rebuild.md](docs/r1-rebuild.md) (the rebuild, its limits), [docs/r2-data.md](docs/r2-data.md) (data and records),
[docs/release.md](docs/release.md) (the release: what matches, how it was tested, known gaps), [docs/r3-turbo.md](docs/r3-turbo.md) (the exact source),
[docs/r3-matchaux.md](docs/r3-matchaux.md), [docs/r3-helpers.md](docs/r3-helpers.md) and [docs/r3-units.md](docs/r3-units.md) (the units in Pascal).

## Build

Python 3.10+ and NASM 2.16. The original executable is not needed:

```sh
make bootstrap        # check NASM, install capstone and unicorn at pinned versions
make build            # source -> build/1-095.EXE
make verify           # against the digests in target.json
make test             # public tests; the ones on the original skip without it
```

With Turbo Pascal 7.0's own `TPC.EXE` and `TURBO.TPL` in `.cache/tp7/tp`, and DOSBox:

```sh
make turbo            # src/tp7 -> build/tp7/ONENIL95.EXE, compared byte for byte
```

To play, copy `build/1-095.EXE` into a folder with your own One-Nil 95 data files and start it in DOSBox.

With the owner's private `1-095.EXE`, the generated source can be derived again:

```sh
make fetch            # private Drive folder -> .cache/orig, or set ORIGINAL=/path/1-095.EXE
make analyze          # original -> src/gen; `git diff` stays empty
make check-records    # record types against the code and a 95 save
```

The mixed build with compiled Pascal, and its comparison with the original:

```sh
sudo apt install fp-compiler-3.2.2 fp-units-rtl-3.2.2 fp-units-base-3.2.2 fpc-source-3.2.2 \
    dosbox xvfb xdotool imagemagick
make bootstrap-pascal build-mixed
make differential     # original machine code against compiled Pascal, under Unicorn; ten minutes
make season           # whole seasons by a scripted manager, both programs in the emulator; three minutes
make mutate           # would the comparison notice a mistake? takes hours
make run-compare      # matches, a new game and all screens in DOSBox: original, rebuilt, mixed
```

GitHub runs the public tests on every pull request, the full comparison of the Free Pascal build among them ([.github/workflows/test.yml](.github/workflows/test.yml)).

`make progress` measures the figures above again; `make check-private` refuses tracked game bytes.

## Layout

| Path | |
| --- | --- |
| `src/tp7` | the program in Pascal for Turbo Pascal 7.0: the original byte for byte |
| `src/asm`, `src/pas` | hand-written recovered source: matching assembly, and the same program for Free Pascal, with our own run-time |
| `src/gen` | generated disassembly, one module per original segment; not edited by hand |
| `config/` | segments, the data segment item by item (`data.tsv`), names with their evidence, reviewed code addresses, recovered ranges, link order |
| `inventory/` | measured progress, every routine, inherited findings by provenance, the 95/96 delta |
| `tools/` | analysis, source generator, OMF linker, verification, emulator and DOSBox comparison |
| `build/`, `.cache/` | ignored: executables, screenshots and the private originals |

Addresses are `SEGMENT:OFFSET`, SEGMENT being the paragraph in the unrelocated module.

## Licence

[LICENSE.md](LICENSE.md). The game is its makers', and no licence to it is given here. The tools, the tests, the documentation, our own run-time, and the names and
comments added to the source are under the MIT licence. No executable is included, and none may be added.
