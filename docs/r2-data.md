# R2: the data segment and the records

Segment 2854 is declared item by item in [config/data.tsv](../config/data.tsv), all 64,384 bytes of it, and the
record types in [src/pas/gamedata.pas](../src/pas/gamedata.pas). `make analyze` writes `src/gen/DATA.asm` from the
declarations, and the program still has to come out byte for byte. A gap, an overlap or a value its type cannot hold stops
the generator.

| Initialised data | Bytes |
| --- | --- |
| 130 stored screens, as readable rows | 29,386 |
| Typed, shape from strings or from the code's strides | 10,477 |
| Typed, but the array's extent is inferred: it runs to the next item | 2,069 |
| Alignment | 107 |
| Not understood (`raw`) | 249 |

Of the 22,096 uninitialised bytes 6,111 are `raw`. **A type is not a meaning**: of 841 items 97 have names, the others are
called after their offset.

## How types were established

- **Screens.** 24AC:0000 decodes them: position, rows, columns, then characters, `FF` colour, `00` repeat count. The 130 screens
  parse to exactly the start of the next item, give or take one alignment byte.
- **Strings.** Length-prefixed, zero-filled, with the stride the code multiplies by. Every element of every table fits.
- **Numbers.** Element size, signedness and stride from the instructions that index them. The compiler aligns items larger than a
  byte to even addresses, and addresses an array from below when its lower bound is not 0: `[di+FormationPositions-14]`.
  The `base` column records that distance.
- **Heap blocks.** 2307:0000 reserves 22 of them and 1B51:091D saves 28 blocks, both with literal sizes. All 50 sizes agree with the
  declared types.

## Records

Field names need evidence from 95. `make check-records` reads the sizes from the code and tests these on a save:

| Field | Evidence on 95 |
| --- | --- |
| `TPlayer.Club`, `TClub.Squad`, `SquadCount` | the 176 squads and the players' club bytes agree exactly |
| `TPlayer.Position`, `OwnPosition` | index `PositionNames`; Schmeichel goalkeeper, Irwin left back, Giggs left winger |
| `TPlayer.Age`, `TPlayerRecord.CareerGames`, `CareerGoals` | plausible for every Manchester Utd player; not tested by a rule. The weakest names here |
| `TPlayerRecord.ContractWeeks` | one less for all 18 Manchester Utd players after a played week |
| `TPlayerRecord.ContractStatus` | indexes contracted, none, listed, on trial; the bid in the played week was for a listed player |
| `TClub.Staff`, `TStaff.Club`, `Kind`, `TGameState.ManagerStaff` | 880 of 880 entries name their club and slot |
| `TClub.Place`, `Division` | 1 to 16 in each of five divisions; `Division` indexes `DivisionNames` |
| `TFixture` | 3,424 of 3,424 are mutual, with one side at home; the played one has 4 in the high nibble |
| `TClubResults` | 14h after the 4-1 win |
| `TManager.Funds`, once `Money[21]` | 462,400 before and 463,781 after the week, as on the screen |
| `TGameState.Week`, `WatchMatch` | 0 to 1 after the week; 1 to 0 after switching Watch match off |

Porting the units (R3) named more: finished seasons, transfers, week logs, club histories and the cash flow, each from the screen that
shows it; the comments in `src/pas/gamedata.pas` give the address. `inventory/progress.json` counts what is left.

When this page was written 35 of 71 fields were `UnknownNN` or only grouped. The rows of the league table are among them: the saves at hand have no league match
played. The archaeology has readings of 96 for most of them, to be tested here one by one.

## In the disassembly

`tools/fields.py` follows a pointer from `LES DI, [variable]` inside a routine and names the field when nothing else can have
changed it: 1,417 operands, such as `mov al, byte [es:byte di+TClub.Division]`. It gives up at calls and branch targets, so a
missing name says nothing.

## Not done

- The meaning of most small tables and match variables.
- `TMatchPlayer` has a size, not fields.
- The types are Pascal; the initial values are still generated assembler. Compiling them from Pascal belongs to R3.
