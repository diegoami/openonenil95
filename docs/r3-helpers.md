# R3: the helper unit in Pascal

Unit 231A is [src/pas/helpers.pas](../src/pas/helpers.pas): all 49 routines, 4,864 bytes of the original. Every other game unit
calls it. In the mixed build `src/gen/HELPERS.asm` is not linked; the matching build still uses it and stays byte-identical.

What is in it: text, boxes and prompts on a page, `? (Y/N)`, the line editor, values and lists moved by the arrow keys, printing the
page, files, the speaker, bits and nibbles, and the font and palette loaded at the start.

## How it is built

As the [first unit](r3-matchaux.md), with these additions:

- Borland's Dos and System units are declared once, in `src/pas/borland.pas`. They are still the original's machine code.
- Strings are value parameters where the original copies them. The comparison showed the difference: the copy clears the
  direction flag, which the text routine leaves alone for an empty string.
- Three routines of the original's run-time need wrappers in `src/asm/tp_glue.asm`: `Copy`, `Halt`, and `NumberString`, a string function
  whose result address stays on the stack. Free Pascal's string assignment and concatenation are written there too.
- Free Pascal puts jump tables of `case` in the same segment as its type records. The linker keeps that segment now and leaves
  links between type records empty: no code uses them.
- 248 of the 1,152 free bytes of DGROUP are used now. The compiled unit has 5,584 bytes; no routine was shown to match the original's bytes.

## How it is checked

`make differential` runs both programs in the same world, as for unit 1994. Here keyboard, clock, display BIOS, printer
and DOS files are scripted ([tools/devices.py](../tools/devices.py)). Whatever the program asks of them is compared in order, with the bytes it
passes: the font, the printed characters, the file names. At every poll for a key the whole display page is compared, so
the blinking cursor is too. The stack is filled with noise before each call.

| Check | Result |
| --- | --- |
| Calls in a random world, and with the owner's save | 7,287 each, all equal |
| Instructions of the original unit that ran | 1,947 of 1,952 |
| Mutants of the Pascal (`make mutate`) | 245 of 258 noticed; the other 13 are equivalent, see below |
| New game in DOSBox: name typed and edited, lists, clubs, squad | 40 of 40 screens equal to the original's |
| One match week in DOSBox | 28 of 28 screens and the save equal to the original's |

The other five instructions cannot run and are listed with the reason in `tools/differential.py`: two follow a `Halt`, three
need an argument the only callers never pass. A sixth, or one of the five running, is a failure.

The survivors change nothing that can be observed: a width of 0 or 1 for a number, a blank replaced by a blank, an empty text
drawn or not, a byte behind the end of a buffer, and limits where both branches give the same place. Two of the first run did show
gaps in the harness, not in the Pascal: port reads that never varied, and stack contents left by earlier calls. Both are fixed.

## Not covered

- Printing on a real or emulated printer, and disk errors in DOSBox: scripted in the emulator only.
- `DrawPrompt` with an empty text tests a byte its stack held. The four outside callers pass texts, and `Confirm` always adds one.
- The studio library was run on 25 lines or fewer. Its other branch, for more lines, has cases of its own ([r3-units.md](r3-units.md)).
- The keyboard routines of 24AC are replaced by the script in the emulator; DOSBox ran the real ones.
