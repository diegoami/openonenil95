# openonenil95

A decompilation of *One-Nil 95*, the DOS football management game of 1995: readable Pascal source, recovered from the program, that compiles to the
original again, byte for byte. The original is the measure, not an ingredient. Nothing is improved or modernised.

- **[How the game works](docs/architecture.md)**: the calendar, clubs and players, money, the match engine, random numbers, and what to know before porting it
- **[Release v1.0](https://github.com/diegoami/openonenil95/releases/tag/v1.0)**, and [what matches, how it was tested, and what is not known](docs/release.md)

[onenil](https://github.com/diegoami/onenil), a modern engine, and [onenil-archaeology](https://github.com/diegoami/onenil-archaeology), research on the game, are separate projects.

## State

**The source is complete.** All 829 routines the makers wrote are Pascal, with their tables, texts and 132 screens. There are two versions:

| | Compiler | Result |
| --- | --- | --- |
| `src/tp7` | Turbo Pascal 7.0, that of the original; from your own copy | **the original program**: all 207,472 bytes and 2,649 relocations are equal |
| `src/pas` | Free Pascal, with a run-time written for this project | another program that **plays the same**: whole seasons equal in every display and every saved game, but for [one value](docs/release.md#known-gaps) the original never sets |

| File in `src/tp7` | Segment | What |
| --- | --- | --- |
| `onenil95.pas` | 0000 | the main program |
| `career.pas` | 0005 | main menu, the manager's desk, past seasons |
| `season.pas` | 01EE | a week and a season, tables, scout, staff, jobs |
| `finance.pas` | 06E4 | money, cup draws, transfers, the turn of the year |
| `match.pas` | 0AB5 | the match and its engine, squads, tactics, contracts |
| `matchaux.pas` | 1994 | match statistics, form and fitness |
| `compet.pas` | 1B51 | clubs, players, results, crowds, saved games |
| `screens.pas`, `world.pas` | 2306, 2307 | the stored screens; the records and shared tables |
| `helpers.pas`, `studio.pas` | 231A, 24AC | keys, lists and files; the makers' library |
| `gamedata.pas` | | the types of the records |

The segment is where a unit stands in the original. The comment before a routine gives its offset there.

Names and comments are ours: a compiled program does not keep the makers'. The file that was sold is packed with LZEXE; the unpacked program is reproduced, not the packed file.

## Use

Python 3.10+ and NASM 2.16. The original program is not needed.

```sh
make bootstrap                      # check NASM, install two Python packages
make build verify                   # build/1-095.EXE with free tools, from a disassembly; checked by digests
make test                           # tests that need private files are skipped without them
```

From the Pascal source, with your own copy of Turbo Pascal 7.0 and DOSBox:

```sh
make compiler SOURCE=tp7.zip        # once; a folder, disk image, installer or archive
make turbo                          # build/tp7/ONENIL95.EXE, compared byte for byte
```

From the Pascal source with free tools only:

```sh
sudo apt install fp-compiler-3.2.2 fp-units-rtl-3.2.2 fp-units-base-3.2.2 fpc-source-3.2.2
make bootstrap-pascal build-mixed   # build/1-095-mixed.EXE
```

**To play**, copy one of these programs into a folder with your own One-Nil 95 files (league files, palette, font) and start it in DOSBox.

<details>
<summary>With the original program as well, to check and to go on</summary>

```sh
make fetch            # the owner's private Drive folder -> .cache/orig, or set ORIGINAL=/path/1-095.EXE
make analyze          # original -> src/gen; `git diff` stays empty
make differential     # original machine code against compiled Pascal, routine by routine; ten minutes
make season           # whole seasons by a scripted manager, both programs in the emulator; three minutes
make run-compare      # matches, a new game and all screens in DOSBox; needs dosbox xvfb xdotool imagemagick
make mutate           # would the comparison notice a mistake? takes hours
make check-records    # record types against the code and a saved game
make progress         # measure inventory/progress.json again
```

</details>

GitHub runs the public tests on every pull request, and compares the Free Pascal build with the original's code.

## Layout

| Path | |
| --- | --- |
| `src/tp7` | **the source** |
| `src/pas`, `src/asm` | the same program for Free Pascal, with our own run-time |
| `src/gen` | generated disassembly, for the build without a private compiler. Not recovered source, not edited by hand |
| `config/` | names, data and types with their evidence |
| `inventory/` | measured figures, every routine, findings taken over from research |
| `tools/`, `tests/` | analysis, linker, builds, comparisons |
| `build/`, `.cache/` | ignored: executables, screenshots, private files |

Further reading: the [exact source](docs/r3-turbo.md) and what it shows about the original; the [binary](docs/r0-binary.md), the [rebuild](docs/r1-rebuild.md), the [data](docs/r2-data.md);
the units one by one ([1](docs/r3-matchaux.md), [2](docs/r3-helpers.md), [3](docs/r3-units.md)). [PLAN.md](PLAN.md) is the roadmap, all of it done; [CLAUDE.md](CLAUDE.md) has the working rules.

## Licence

[LICENSE.md](LICENSE.md). The game is its makers', and no licence to it is given here. The tools, the tests, the documentation, our own run-time, and the names and
comments added to the source are under the MIT licence. No executable is included, and none may be added.
