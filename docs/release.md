# v1.0: the source of One-Nil 95

The DOS game *One-Nil 95* as Pascal source that compiles to the original program, and as a second version that needs no private
compiler. [Released](https://github.com/diegoami/openonenil95/releases/tag/v1.0) by the owner; no executable is attached.

## v1.0.1

[Released](https://github.com/diegoami/openonenil95/releases/tag/v1.0.1) by the owner on 2026-12-26. The program is that of v1.0. In `src/tp7` one comment is corrected; `src/pas`, `src/asm` and `src/gen` are the same files. What is said below about v1.0 holds for it too. New:

- a licence for this project's own work ([LICENSE.md](../LICENSE.md)); none is claimed for the game;
- [how the game works](architecture.md);
- `make compiler SOURCE=...`, which takes Turbo Pascal 7.0 from the user's own copy;
- the public tests on GitHub, for every pull request;
- a shorter README.

Corrected: the notes on the very confident player at 0AB5:1B34 had the condition the wrong way round, and named the wrong division.

## What matches, and what does not

Three things are often called "matching". They are kept apart here:

| | State |
| --- | --- |
| **The unpacked program** | Reproduced. `src/tp7` with Turbo Pascal 7.0: all 207,472 bytes of the load image, 2,649 relocations, entry, stack and heap limits. The same from `src/gen` with NASM, without a private compiler |
| **The packed file** `1-095.EXE`, 106,784 bytes | Not reproduced, and out of scope. The makers packed the program with LZEXE 0.91, another author's tool; it adds nothing of the game. With it the order of the relocations in the file was lost, and the header's padding |
| **Behaviour** | The mixed build, `src/pas` with Free Pascal and our own run-time, has other bytes and plays the same, with the one exception below |

## What is in it

| | |
| --- | --- |
| `src/tp7` | the program for Turbo Pascal 7.0: eleven units and the main program, 829 routines, with all tables, texts and 132 stored screens |
| `src/pas`, `src/asm` | the same program for Free Pascal, and our own replacement of Borland's run-time |
| `src/gen` | generated disassembly; builds the program byte for byte with free tools. Not recovered source |
| `config`, `inventory` | names, types and evidence; measured figures |
| `tools`, `tests` | analysis, linker, builds, comparisons |

## Not in it

- The game's data files, saved games and executables. To play, the player's own files are needed: league files, palette, font.
- Turbo Pascal 7.0. Without it `make turbo` cannot run; everything else can.
- A licence to the game: its code, texts and screens are its makers' work. This project's own work is under the MIT licence since v1.0.1
  ([LICENSE.md](../LICENSE.md)).

## How behaviour was compared

| Comparison | Extent |
| --- | --- |
| Routine by routine in the emulator, `make differential` | 829 of 829 routines, 59,694 calls. 58,517 of 58,656 instructions of the original ran; the other 139 are listed with the reason why nothing can reach them |
| Whole seasons in the emulator, seeds 1 to 8, used while the tool was written | 8 of 8 managers equal, 60 weeks each, 743 saved games |
| **Held out:** seeds 101 to 108, not tried before, run once with the programs of this release | 8 of 8 equal: seven for 60 weeks, one for 21, when he had no team left to field. 450,652 keys with their displays, 679 saved games. Seeds 102, 105 and 108 began new games, 108 with two human managers |
| In DOSBox, `make run-compare` and with `src/tp7` | a match week, a watched match, a new game, the desk and all screens: original, rebuilt, mixed |
| The program moved in memory, `tools/turbo.py --padded` | every unit's code, constants and variables at other addresses: a match week and a new game in DOSBox equal to the original, screen by screen, and the save |

Deliberate mistakes show that the comparisons can fail: twelve in the exact source, one changed byte of a table in the season test, and those of `make mutate`.

## Known gaps

- **One value differs in the mixed build.** At 0AB5:1B34 the original reads a variable it never set, for a very confident player of some
  computer-run sides. The mixed build has 0 there (owner decision, 2026-12-25), and the comparisons set the original to 0 as well. Without that, two of three seasons
  went another way. `src/tp7` has the original's behaviour.
- 281 initialised bytes of the data segment have no known use: no code refers to them. In the uninitialised part it is 6,202 bytes.
- 186 of 190 record fields have a known meaning; [PLAN.md](../PLAN.md) gives the reasons for the others.
- Names and comments are ours, not the makers'.
- Two human managers were played for one whole season only; printing was compared routine by routine, without a printer.
- The original's start fails on fast computers with run-time error 200, which is Borland's `Crt`. So does `src/tp7`; the mixed build does not.

## Audit for private material

- Tracked files: `make check-private` finds no 48 bytes shared with the owner's files outside `src/gen/*.asm` and `src/tp7/*.pas`, which the owner allowed.
- The whole git history, 490 versions of other files, against the game's files, the unpacked program and the private compiler: one shared text, a message
  of the game in an earlier `src/pas/career.pas`. No file of the game, no saved game, no picture and no part of the compiler was ever committed.
- No credentials. Commits carry the owner's name and address and the assistant's.

## Reproduce

```bash
make bootstrap build verify test                  # public
make turbo                                        # with Turbo Pascal 7.0 and DOSBox
make bootstrap-pascal build-mixed differential    # with the owner's 1-095.EXE and save; ten minutes
python3 tools/season.py .cache/orig/1-095.EXE .cache/orig --players 8 --weeks 60 --seed 101
```
