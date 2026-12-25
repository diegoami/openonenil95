# R3: the first unit in Pascal

Unit 1994, the match helpers, is [src/pas/matchaux.pas](../src/pas/matchaux.pas): all 51 routines, 7,120 bytes of the original.
In the mixed build `src/gen/MATCHAUX.asm` is not linked at all; 34 far entry points take its place under the names in
`config/symbols.tsv`. The matching build still uses the generated module and stays byte-identical.

What is in it: the timer interrupt and the speaker, the match statistics page, the markers and the ball on the pitch, and a
player's week after a match: games, goals, recovery, fitness and form.

## How it is built

- The original's variables are declared in the generated `src/gen/gamevars.pas`, its other units by label in `matchaux.pas`.
- **Every procedure uses the `pascal` convention.** Under Free Pascal's default a caller expects SI and DI to survive, and Turbo
  Pascal's code does not keep them.
- `src/asm/tp_glue.asm` wraps what Free Pascal cannot express: functions returning strings, which leave the result's address on
  the stack. One expression in Borland's 6-byte Real, the pitch of a note, is a table in `runtime.pas`; all 192 notes were compared.
- Free Pascal's string constants belong to DGROUP. The linker puts them behind the original's variables, so DS stays right. 1,152 bytes
  are free there, this unit uses 20. The file grows because the uninitialised data before them is now stored.
- Free Pascal 3.2.2 fails with internal error 200309041 when a far array's index is read through another far pointer in some larger
  expressions. An index in a local variable avoids it.
- The compiled unit has 8,777 bytes. None of its routines matches the original's bytes.

## How it is checked

`make differential` runs original and compiled code in the same world: heap blocks, screen pages, vectors, BIOS clock. After every
call the result, the registers a caller relies on, the whole data segment, the heap, the ports used and the polls for a key must be
equal. The random seed is part of the data, so the number of draws is compared; their order shows in the results.

| Check | Result |
| --- | --- |
| Calls in a random world, and with the owner's save | 1,665 each, all equal |
| Instructions of the original unit that ran | 2,660 of 2,660; fewer is a failure |
| Mutants of the Pascal (`make mutate`) | 475 of 490 noticed; the other 15 are equivalent, see below |
| One match week in DOSBox | 28 of 28 screens and the save equal to the original's |
| Quick-result board at half-time in DOSBox | equal to the original's |

The survivors change nothing that can be observed: a bound overwritten with itself (`if x < 1 then x := 1` against `<=`), a
parameter the original never reads, 400 against 401 where everything from 300 on counts the same, and branches that
do the same when a difference is 0.

A random world needs no private file, so `make test` repeats the comparison and three mutants against the rebuilt
original wherever Free Pascal is present.

## Not covered

- **The watched match** plays in the mixed build under DOSBox, with clock, ball and the full statistics page, but by eye only: its
  timing differs between two runs of the original.
- In the emulator a poll for a key counts the delay down and a key press returns at once. The real timer ran in DOSBox only.
- `PlayTone(0)` divides by zero and ends the program in both; it is not run.
- `FirstLegWeek` returns whatever the stack held for a week that is no second leg. The caller here and
  the one at 0AB5:553D ask `IsSecondLeg` first; the one at 0AB5:D965 was not followed.
- Names describe what the code does. A player's fields were named later, from the scout and details screens of 95: confidence,
  fitness, energy, injury, orders and flags.
