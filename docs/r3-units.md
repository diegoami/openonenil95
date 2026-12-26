# R3: the other units in Pascal

After [the match helpers](r3-matchaux.md) and [the helpers](r3-helpers.md), the units follow one pattern. This page keeps the results.

## The pattern

1. `tools/read_unit.py` prints a unit as typed pseudo-Pascal: folded expressions, record fields, call arguments, blocks. It is a
   reading aid; its output is not source. Names, types and structure are chosen while reading.
2. The routines are written in `src/pas/UNIT.pas`.
3. `tools/differential.py` runs original and compiled code in the same world with the same scripted keys. Screens of other units are
   replaced by stand-ins (`tools/stubs.py`): each logs its arguments and a digest of all data and heap at that moment, so what was
   done before the call is compared too, and returns a scripted result.
4. Every original instruction runs, or is listed in the tool with the reason why it cannot. `tools/mutate.py` tests the cases.
5. A key script runs original and mixed program side by side in DOSBox.

## Results

| Unit | Bytes | Routines | Calls equal, random world and save | Instructions run | Mutants noticed | In DOSBox |
| --- | --- | --- | --- | --- | --- | --- |
| 0005 `career.pas` | 7,824 | 25 | 924 each | 2,877 of 2,901 | 414 of 439, with an older case set | desk 57 of 57, new game 40 of 40 screens |
| 06E4 `finance.pas` | 15,632 | 77 | 1,545 each | 5,679 of 5,684 | 142 of 148 | match week 28 of 28 screens and the save |
| 01EE `season.pas` | 20,320 | 87 | 1,163 each | 7,194 of 7,203 | 141 of 150 | match week, and 48 of 48 screens of its own |
| 1B51 `compet.pas` | 31,568 | 181 | 14,590 each | 11,528 of 11,541 | 143 of 145 | all five scripts: 209 of 209 screens and the saves |
| 0AB5 `match.pas`, `matchday.pas` | 60,912 | 271 | 2,969 random world, 667 save | 23,240 of 23,309 | 101 of 117 | a watched match: 36 of 36 screens and the save |
| 24AC `studio.pas` | 7,646 | 85 | 7,971 each | 3,254 of 3,268 | 133 of 143 | all five scripts |
| 244A, 26A8, 26B9 replaced by `runtime.pas` | | | 7,560 each, 7,400 more | not counted | 134 of 149 | all five scripts: 209 of 209 screens and the saves |
| 0000, 2306, 2307 `start.pas` | 400 | 3 | 14 each | 138 of 138 | | every run above starts here |

Mutants are samples (`make mutate`). Those of 0AB5 ran on an eighth of its cases, for time; the 16 that survived stand on lines
read again against the instructions, or change nothing: a comparison with 0 that cannot be 0, a table row that is never used. The ten that survived in 24AC change nothing the original could show either:
a sub-function byte that DOS and the BIOS ignore, a limit no value reaches, the second of two equal backslashes. The same holds for the
15 in the run-time and the 2 in 1B51. An earlier count for 1B51 was void: the tool gave up after 90 seconds, which that unit needs without any
mistake, and called it noticed. It times the unchanged build first now. Three mistakes in 1B51 had shown gaps in its cases, now closed.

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

## SEASON, unit 01EE

The week that menu line 1 plays, the start of a season, league and group tables, the transfer market, the scout, staff, sackings,
job offers, and the ratings and ranks of the clubs. The scout screen names three fields of a player: hardness, confidence and
fitness. The league table screen names all of its row.

Quirks kept as they are, each marked in the source:

- Goal difference is compared as a signed byte, so a difference beyond 127 counts as the opposite (01EE:43AF).
- When a manager is sacked, the ability of an unrelated member of staff is halved: a staff number is used where a club number was meant (01EE:2A87).
- After a transfer between two managers from the second squad, the seller's place there stays filled: the buyer's squad is searched
  instead (01EE:0AC7).
- The table of a nation's clubs has room for 100, of a foreign nation's for 20. A league file with more would overrun it (01EE:2B18).

`PlayWeek` was compared with the match itself replaced by a stand-in. The played week in DOSBox runs everything.

## COMPET, unit 1B51

What the other units stand on: league files and saved games, names, money and results on the screen, the views of a club, grounds
and crowds, the fixtures of a season, prices, a team's strength, squads, new players, contracts, honours. It calls no other game
unit, so nothing had to be replaced by a stand-in; DOS files and the directory are scripted (`tools/devices.py`).

The details screen of a player (0AB5:8D6F) names more fields: energy, leadership, height, foot, and the flags international,
suspended, injured, substituted, booked, sent off.

Quirks kept as they are:

- A final has a name only for competition 7. Congratulations for the other cups end after the cup's name (1B51:11F3).
- A win in the group stage gives two points, whatever the league gives (1B51:2535).
- A player's height differs by a letter from the pool of surnames, taken at his own number (1B51:4D3B).
- Leadership is a signed remainder. With a peak skill below `Nature` it is a very large number (1B51:4E1F).
- An over-confident outfield player gains nothing from his confidence, a goalkeeper gains or loses (1B51:4B12).
- Before the first table a club's place is taken from its first player's `Nature` (1B51:25D5).
- A player without a club takes his division from memory behind the clubs (1B51:4863). The comparison found this one.

## MATCH, unit 0AB5

The match itself and the day around it, 60,912 bytes. Compiled it is larger than a segment, so it is two Pascal units:
`match.pas` has the play on the pitch (0000..8972), `matchday.pas` the rest: a player's details, the squad screen with contracts,
the team dialog, the computer's teams and tactics, substitutions, results without a pitch, and the games of a week.

How a match runs: 22 players take turns; everyone has a task and a target and moves one cell of the text page. The ball flies in between, more
often the faster it is. A skill on the day is one of 22 numbers for position and `Nature`, scaled by the player's strength, his
confidence and energy (`SkillOf`, 1AE2). An attempt succeeds when it beats a random number up to the other side's strength
(`Succeeds`, 1BD6). A match without a pitch draws a whole result anew each minute and takes a goal from it when the goal's
minute is now (`PlayHiddenMinute`, DCFC). Other clubs' games are eight chances for each side (`DrawResultOnly`, E8ED).

No unit of the game is replaced for this comparison. It has two kinds of cases. Whole matches are played by both programs from the same seed with the same
keys: league, cup, extra time, penalties, half time, orders, substitutions, refused teams. Equal are all random draws, the display at every
fifth poll for a key, all data and all records at the end. And single moves of a player, the ball or the referee start from
random situations with 22 men, because some events are too rare for whole matches: while looking for cases that reach
them, 800,000 such moves were compared and none differed; a few dozen that never ended in either program were left out.

A watched match also ran in DOSBox. Frames of a running match are not compared, two runs of the original do not show the
same ones; the statistics, the commentary, every screen before and after and the save are.

**Not reproduced: one uninitialised variable.** For a player whose confidence is 32 or more, in a side that is not "boastful", the
original adds 32 to a variable it never set (1B34). A side is not boastful when the computer runs it, it plays in the Super League
(division 0), and a manager's club is the opponent. The value is what an earlier call left on the stack; in one place it is a segment
address, which depends on where DOS loaded the program. The Pascal takes it as 0 (owner decision, 2026-12-25). The matches with such sides are compared with players whose
skill is 0, where the value has no effect.

Quirks kept as they are:

- The captain is the first with the highest leadership, but a leadership below 0 is compared as a large number and stored as a small one, so
  the next player always replaces him (13B8).
- Every match starts by setting the random seed from season and week (19CA). A week played again from the same save, with the same
  teams and keys, gives the same match.
- The match screen's label style is kept in a spare byte of the first club's history, and so in the saved game (86E9).
- A computer's substitute is compared with the first club's player of that slot, for either side (A8A0).
- A free kick is judged with the taker's position set to sweeper for a moment, so that he may shoot from further away (5FAB).
- The shoot-out changes `PeriodEnd` to turn both sides towards one goal (8354).
- `FindOwner` (1D3A) never ends when nobody of a side but the goalkeeper can play. Clubs that short of men stay out of the cases.
- `MakeContract` returns an unset result for an empty place in the squad (C0A3). Its callers ignore it.

## The studio library, unit 24AC

`studio.pas`: 85 routines the game shares with other programs of its makers. Stored screens, block moves, small arithmetic, messages on the bottom
line, mouse and keyboard, random numbers, files and paths, a timer, colours, text in graphics, start and end of the program.
What it and the game call of Borland's run-time is in our own `runtime.pas`, see below.

- Its interrupt handlers and start-up run too: scan codes, mouse positions, BIOS calls and the clock are scripted, and what is
  drawn in graphics goes to memory that is compared.
- The block moves are inline assembly, as in the original. Moving to a higher address leaves the direction flag set, and
  callers see that, so it is compared after every call.
- No font is ever loaded and no routine starts the library's own timer. That code is in the Pascal and has cases; the game never
  gets there. The original's test for a missing 386 could not be made to fail in the emulator, the one for a missing VGA could.
- The mouse is a key pad: every look moves it back to the middle, and how far it had gone counts as an arrow key (098F).
- Reading nothing at all from a file counts as having read everything (11E1).
- Started with the parameter `BAMI`, the game leaves the screen as it is at the end (1E8A).
- `OneIn` and `CoinFlip` define only AL. The original leaves the draw's high byte in AH; no caller looks at it.

## The start, segments 0000, 2306 and 2307

The main program with the initialisation calls Turbo Pascal puts in front, an empty unit, and the reservation of the records. The
program entry of the mixed build is compiled Pascal.

## Borland's run-time, segments 244A, 26A8 and 26B9

Replaced, not recovered (owner decision, 2026-12-25). Borland's Crt, Dos and System units are 8,086 bytes of code; the recovered
source needs 18 of their routines, their Real arithmetic for one sum, text output for one line, the start and the end. [src/pas/runtime.pas](../src/pas/runtime.pas) and [src/asm/interrupts.asm](../src/asm/interrupts.asm)
do that work with code written here. The mixed build links nothing of Borland's any more; the exact build still needs the disassembly.

`python3 tools/differential.py build/1-095.EXE --unit 26B9` compares each routine with Borland's: strings, numbers as text, memory, DOS calls with every
register, a search for files, the parameters, LongInt division (7,000 pairs), all 192 notes (Borland's 6-byte Real there, a table here), the
start with the vectors it takes over, the end by `Halt`, by a division by zero and by Ctrl-C with the message, the exit code and the vectors
put back, and the handler for a device that failed. The closing line on the screen is compared with the studio library, wrapped and scrolled too.
It reports no coverage: most of Borland's code is never used.

Different on purpose, none of it visible in the game:

- No measuring of the computer's speed. Borland's Crt does that at the start for `Delay`, which the game never calls, and stops with
  run-time error 200 on a fast computer. The original has that defect; the mixed build does not.
- No list of free memory: the game never gives memory back. A run-time error 203 cannot happen, the library asks how much is left first.
- No handler for Ctrl-Break: the game's own keyboard handler never calls the BIOS, which would raise it.
- No numeric coprocessor and overlay vectors: only the interrupts 0, 23h and 24h are taken over and put back.

## Whole seasons

`make season`, or `python3 tools/season.py 1-095.EXE GAMEDIR --players N --weeks W`, starts the original and the mixed build at their entry points in the
emulator, as DOS starts them, and lets the same scripted manager play both. He loads the owner's saved game or begins a new one,
saves after every week, changes teams, contracts and tactics, visits screens of the menu, moves and answers
at random from a seed, takes other clubs' offers, and asks for the result of most matches and watches some. Everything runs: the start, the library's keyboard, the
matches, the files. Only the interrupts behind them are stand-ins: a key arrives in `PendingKey`, the clock goes on at each look at the
keyboard, files are in memory. Compared are all 4,000 bytes of the display at every key, everything asked of DOS and the BIOS, and
every byte of every file written.

**Result: eight managers, seeds 1 to 8, 60 weeks each, past the end of the first season. All equal.** Six went on from the
owner's save, two began a new game (3 and 6). Together 553,872 keys with their displays and 743 saved games.

Found on the way:

- **The unset variable of 1B34 decides matches.** Five of the eight managers met it, up to 2,855 times, and it was never 0. Left alone, two of three seasons
  went another way after it (seeds 1 and 4, first in week 21 of seed 1), one did not (seed 2). So the comparison sets it to 0 in the original too, at that one instruction;
  `--wild` leaves it. The program from `src/tp7` has the original's code and so its behaviour.
- A manager who lets too many players go cannot field eleven, and the dialog before a match has no way out: the game can only
  be switched off. Both programs do this. A run that comes to it ends there, and the report says so.

`tests/test_season.py` plays seven weeks and shows that one changed byte of a table is found.

## What the comparison itself got wrong

Found while adding units, and fixed for all of them:

- The pointer to the random seed was not set in the simulated world, so every case drew the same numbers. Results were equal, but they
  covered less than claimed until 06E4 was added. All units were compared again with seeds that vary.
- A case could write over the program's code or read memory a former case had left. Both are detected or reset now.
