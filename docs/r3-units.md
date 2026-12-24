# R3: the other game units in Pascal

After [the match helpers](r3-matchaux.md) and [the helpers](r3-helpers.md), the units follow one pattern. This page keeps the results.

## The pattern

1. `tools/read_unit.py` prints a unit as typed pseudo-Pascal: folded expressions, record fields, call arguments, blocks. It is a
   reading aid; its output is not source. Names, types and structure are chosen while reading.
2. The routines are written in `src/pas/UNIT.pas`. Units that are still machine code are declared in `src/pas/gameunits.pas`.
3. `tools/differential.py` runs original and compiled code in the same world with the same scripted keys. Screens of other units are
   replaced by stand-ins (`tools/stubs.py`): each logs its arguments and a digest of all data and heap at that moment, so what was
   done before the call is compared too, and returns a scripted result.
4. Every original instruction runs, or is listed in the tool with the reason why it cannot. `tools/mutate.py` tests the cases.
5. A key script runs original and mixed program side by side in DOSBox.

## Results

| Unit | Bytes | Routines | Calls equal, random world and save | Instructions run | Mutants noticed | In DOSBox |
| --- | --- | --- | --- | --- | --- | --- |
| 0005 `career.pas` | 7,824 | 25 | 842 each | 2,877 of 2,901 | @CAREER@ | desk 57 of 57, new game 40 of 40 screens |

## CAREER, unit 0005

The main menu, the start of a game for each manager, the club browser in six modes, transfer and season histories, a stored
season, the game configuration. Reading it gave the layout of three records: a manager's transfers, his week log and a finished season.

- The 24 instructions that cannot run stand behind constants: a flag never set, a file name never that long, parameters
  whose only caller passes 0.
- The main menu never returns. The comparison ends when its keys are used up.
- `BrowseClubs` has branches for S, M, Y, F10 and two more keys that do nothing. They are not in the Pascal.
- A finished season was compared in the emulator only: the owner's save has none.
