# R3: Pascal that is the original byte for byte

`src/tp7` is One-Nil 95 for Turbo Pascal 7.0, the compiler of the original. Compiled, it is the original program: all 207,472 bytes of the
load image, the 2,649 places the loader relocates, entry point, stack and heap limits. The owner supplied the compiler privately; it is
proprietary and not in this repository.

```bash
make compiler SOURCE=file     # once: a folder, disk image, installer or archive of your own copy; checks the version
make turbo                    # needs DOSBox
```

[tools/turbo.py](../tools/turbo.py) compiles the program in DOSBox and compares it with `build/1-095.EXE`, the rebuild whose digests are
those of the unpacked original. It allows no exceptions. When something differs it names the routine and shows both instructions.

| Segment | Source | Bytes | Routines |
| --- | --- | --- | --- |
| 0000 | `onenil95.pas`: the program | 80 | 1 |
| 0005 | `career.pas` | 7,824 | 25 |
| 01EE | `season.pas` | 20,320 | 87 |
| 06E4 | `finance.pas` | 15,632 | 77 |
| 0AB5 | `match.pas` | 60,912 | 271 |
| 1994 | `matchaux.pas` | 7,120 | 51 |
| 1B51 | `compet.pas` | 31,568 | 181 |
| 2306 | `screens.pas`: the stored screens | 16 | 1 |
| 2307 | `world.pas`: records and tables | 304 | 1 |
| 231A | `helpers.pas` | 4,864 | 49 |
| 24AC | `studio.pas`: the makers' library | 8,128 | 85 |
| 244A, 26A8, 26B9 | Borland's `Crt`, `Dos` and `System`, linked from `TURBO.TPL` | 8,416 | |
| 2854 | the data segment | 42,288 | |

Bytes include the padding to the next segment.

## The data

The tables, texts and screens are in the units that own them, with their types and values. Nothing of `src/gen` or `config/data.tsv`
goes into the program: the comparison tests every value as it tests the code. What the source does not have are Borland's three units,
which come from the compiler's library, and the player's own data files, which the game reads when it runs.

- A stored screen is written as it looks, one source line for each row: characters with the box characters of the DOS screen, `#255`
  and a colour, `#0` and a number of spaces. `screens.pas` has 129; a few more are in the units that use them.
- The sources are UTF-8. `tools/turbo.py` gives them to the compiler in code page 437 with DOS line ends; that is all it changes.
- `gamedata.pas` repeats the records of `src/pas/gamedata.pas`. A test keeps the two equal.
- Items called `raw_` or `Unknown` have no known use. The names of the others are ours, except in `config/data.tsv`
  those of Borland's own variables.

## What the match shows about the original source

- Compiler switches `{$G+,S-,R-,I-,B-,V-}`, standard stack and heap.
- The players, the ball, the referee, the linesmen and the flag are **objects** with static methods. A player and the referee inherit
  from what can be drawn on the pitch, the ball from a sign that moves.
- The program uses `Crt` and calls nothing of it: `KeyPressed` is the library's own.
- The match sees the text page from the centre spot, as `array[-14..10, -39..40]`.
- The block moves of the library are `inline` statements: numbers from another assembler, which preferred other encodings of the same
  instructions. The random numbers and the drawing of text are inline assembly in Turbo Pascal's own syntax.
- `with` was used a good deal: it leaves a pointer on the stack.
- The line editor uses its parameter for the right edge as the width of the field. Several routines have variables nothing uses.
- The name the library sets after each write (24AC:11CC) is the field of a path record that nothing reads.
- The initials of new players are one string of 21 letters, whose length is the range of the random number.
- Before `FixtureStart`, `OrdersLine`, `SavesLine` and `PlayersAsked` is a free byte that a new `const` explains; other declarations could
  give the same.

## What the bytes do not decide

Names and comments are ours. So is the type of what nothing uses: local variables, 160 bytes of `helpers.pas` and two at 0CD6; only the
size is known. Two empty strings that nothing refers to, before `OpenGame` and before `ShowSkills`, are written as a statement after
`if False`; any dead statement with an empty string gives the same bytes.

## Checks

`python3 tools/turbo.py --padded` builds the program with extra code, constants and variables in every unit, so that everything has another address.
In DOSBox a match week and a new game are the original's, screen by screen: nothing leans on an address.

`tests/test_turbo.py` compiles the program as it is, and twelve times with one mistake: another constant, variable, table, direction,
condition, signedness, library routine, unit order, text or screen. Each is found in the unit where it is. Without the compiler these tests are skipped.

An earlier version of this page gave 75 matching routines for a draft of `compet.pas`; the true number was 41, because the tool of that
time paired routines loosely. That tool is gone: the program is compared as a whole.
