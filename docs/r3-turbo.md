# R3: Pascal that is the original byte for byte

`src/tp7` holds the units for Turbo Pascal 7.0, the compiler of the original. The owner supplied it privately; it is proprietary and not
in this repository. [tools/turbo.py](../tools/turbo.py) compiles the units in DOSBox, in one program that keeps every public routine, and
compares each with its segment.

```bash
python3 tools/turbo.py                    # needs .cache/tp7/tp/TPC.EXE and TURBO.TPL
```

A unit matches when its length and every byte are the original's, apart from what the linker writes: segment addresses, which must
lead to the same routine, and addresses of variables, which must always stand for the same variable at the same distances. Constants
between routines are compared as they are. The typed constants of all matching units, 0D18 to A4E2 in the data segment, must be the
original's 38,858 bytes without a gap.

| Segment | Unit | Bytes | Routines | State |
| --- | --- | --- | --- | --- |
| 24AC | `studio.pas` | 8,126 | 85 | **matches** |
| 231A | `helpers.pas` | 4,852 | 49 | **matches** |
| 2307 | `world.pas`: records and tables | 290 | 1 | **matches** |
| 2306 | `screens.pas`: the stored screens | 5 | 1 | **matches** |
| 1B51 | `compet.pas` | 31,567 | 181 | **matches** |
| 1994 | `matchaux.pas` | 7,119 | 51 | **matches** |
| 0AB5, 06E4, 01EE, 0005, 0000 | | about 104,700 | 461 | to do |

`python3 tools/turbo_routines.py COMPET -v` shows where a draft differs. `tools/to_turbo.py` makes the first draft from the unit in
`src/pas`. An earlier version of this page gave 75 matching routines for a draft of `compet.pas`; that version of the tool paired
routines loosely, and the true number was 41. It now pairs them by address. Record types come from `src/pas/gamedata.pas`, tables and screens from the listing of the data segment.

## What the match shows about the original source

- Compiler switches `{$G+,S-,R-,I-,B-,V-}`.
- The block moves of the library are `inline` statements: numbers from another assembler, which preferred other encodings of the same
  instructions. The random numbers and the drawing of text are inline assembly in Turbo Pascal's own syntax.
- `with` was used a good deal: it leaves a pointer on the stack.
- The line editor uses its parameter for the right edge as the width of the field. Several routines have variables nothing uses.
- The name the library sets after each write (24AC:11CC) is the field of a path record that nothing reads.
- `compet.pas` keeps an empty string before `OpenGame` that nothing uses. The source has an `if False` for it: a guess, any dead
  statement with an empty string gives the same bytes. The unused variables are guesses in the same way: their size is known, not their type.
- The match sees the text page from the centre spot, as `array[-14..10, -39..40]`.
- `matchaux.pas` owns the flags and the counts of the match (D074 to D1D3), and `RateForm` is declared inside `RateTeams`. Where its
  variables and constants begin is not known exactly: D074 and 0D18 are the lowest it uses.
- The initials of new players are one string of 21 letters, whose length is the range of the random number.

## Not done

The units are compared one by one, not linked into the original program. The Free Pascal units in `src/pas` stay: they need no private compiler.
