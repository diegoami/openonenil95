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
| 0005 `career.pas` | 7,824 | 25 | 924 each | 2,877 of 2,901 | see below | desk 57 of 57, new game 40 of 40 screens |
| 06E4 `finance.pas` | 15,632 | 77 | 1,357 each | 5,679 of 5,684 | see below | match week 28 of 28 screens and the save |
| 0000, 2306, 2307 `start.pas` | 400 | 3 | 14 each | 138 of 138 | | every run above starts here |

## CAREER, unit 0005

The main menu, the start of a game for each manager, the club browser in six modes, transfer and season histories, a stored
season, the game configuration. Reading it gave the layout of three records: a manager's transfers, his week log and a finished season.

- The 24 instructions that cannot run stand behind constants: a flag never set, a file name never that long, parameters
  whose only caller passes 0.
- The main menu never returns. The comparison ends when its keys are used up.
- `BrowseClubs` has branches for S, M, Y, F10 and two more keys that do nothing. They are not in the Pascal.
- A finished season was compared in the emulator only: the owner's save has none.

## FINANCE, unit 06E4

The week's cash flow, the draws of the domestic and European cups and their screens, the club history, the records of a
finished season, promotion and relegation, contracts, and the week's transfers. The screens name the fields: cash flow,
club history and transfer news were read off them.

Quirks kept as they are, each marked in the source:

- When two European finalists stand at two places that change by promotion, only the first is followed (06E4:281B).
- After a season the second squad of the *active* manager is checked for records once for each manager (06E4:2782).
- Funds above 99 million are booked as sundries (06E4:04BD).
- `SecondLegWeek` returns what the stack held for a week without a second leg; no caller passes one.

## The start, segments 0000, 2306 and 2307

The main program with the initialisation calls Turbo Pascal puts in front, an empty unit, and the reservation of the records. The
program entry of the mixed build is compiled Pascal. Borland's run-time still initialises itself.

## What the comparison itself got wrong

Found while adding units, and fixed for all of them:

- The pointer to the random seed was not set in the simulated world, so every case drew the same numbers. Results were equal, but they
  covered less than claimed until 06E4 was added. All units were compared again with seeds that vary.
- A case could write over the program's code or read memory a former case had left. Both are detected or reset now.
