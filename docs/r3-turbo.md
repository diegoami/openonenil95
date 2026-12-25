# R3: Pascal that is the original byte for byte

`src/tp7` holds the units for Turbo Pascal 7.0, the compiler of the original. The owner supplied it privately; it is proprietary and not
in this repository. [tools/turbo.py](../tools/turbo.py) compiles the units in DOSBox, in one program that keeps every public routine, and
compares each with its segment.

```bash
python3 tools/turbo.py                    # needs .cache/tp7/tp/TPC.EXE and TURBO.TPL
```

A unit matches when its length and every byte are the original's, apart from what the linker writes: segment addresses, which must
lead to the same routine, and addresses of variables, which must always stand for the same variable at the same distances. Constants
between routines are compared as they are.

| Segment | Unit | Bytes | Routines | State |
| --- | --- | --- | --- | --- |
| 24AC | `studio.pas` | 8,126 | 85 | **matches** |
| 231A | `helpers.pas` | 4,852 | 49 | **matches** |
| 2307 | `world.pas`: records and tables | 290 | 1 | **matches** |
| 2306 | `screens.pas`: the stored screens | 5 | 1 | **matches** |
| 1B51 | `compet.pas` | 31,568 | 181 | draft; 75 routines have the original's instructions |
| 1994, 0AB5, 06E4, 01EE, 0005, 0000 | | 111,848 | 512 | to do |

`python3 tools/turbo_routines.py COMPET -v` shows where a draft differs. `tools/to_turbo.py` makes the first draft from the unit in
`src/pas`. Record types come from `src/pas/gamedata.pas`, tables and screens from the listing of the data segment.

## What the match shows about the original source

- Compiler switches `{$G+,S-,R-,I-,B-,V-}`.
- The block moves of the library are `inline` statements: numbers from another assembler, which preferred other encodings of the same
  instructions. The random numbers and the drawing of text are inline assembly in Turbo Pascal's own syntax.
- `with` was used a good deal: it leaves a pointer on the stack.
- The line editor uses its parameter for the right edge as the width of the field. Several routines have variables nothing uses.
- The name the library sets after each write (24AC:11CC) is the field of a path record that nothing reads.

## Not done

The units are compared one by one, not linked into the original program. Constants no routine of their own unit refers to are
put in, but not compared yet. The Free Pascal units in `src/pas` stay: they need no private compiler.
