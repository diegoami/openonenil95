# R1: rebuilding the executable

```
1-095.EXE --analyze--> src/gen/*.asm --nasm--> objects --omflink--> build/1-095.EXE --verify--> target.json
 (private, once)        (committed)    src/asm, src/pas ---^
```

`tools/analyze.py` follows control flow from the entry point, then the reviewed addresses in
`config/roots.tsv`, then unreferenced prologues. `tools/generate.py` writes one NASM module per segment
with labels for calls, jumps, far calls, variables and addressed constants, and checks each instruction by
assembling it alone. `tools/omflink.py` places the segments, resolves the references and
writes the relocation table and header. `tools/build.py` never opens the original.

## What was achieved

| Kind of source | Amount |
| --- | --- |
| Raw binary inclusion (`incbin`) | none |
| Generated `db` directives | 42,288 bytes of data, 3,488 bytes of constants in code segments |
| Generated disassembly, reassembled | 62,218 instructions, 938 routines; 4,461 of the instructions through the `RR` macro |
| Hand-written matching assembly | 7 routines, 266 bytes |
| High-level source (Pascal), compiled | the same 7 routines; **none** matches byte for byte |
| Differentially verified high-level routines | 7 |

The rebuild proves that the analysis is complete enough to regenerate the program. It is not
recovered source: 99.87 % is a mechanical transcription of the original, committed by the owner's decision
of 2026-12-24.

## The seven routines

The studio's generator (24AC:0CDC NextRandom, 0D01 Random, 0D1C OneIn, 0D3F CoinFlip) and three pure
match helpers (1994:081B and 084B pitch bounds, 0DAE clamp to 1..32). `config/recovered.tsv` lists the
ranges. With `-DMIXED` a range is vacated: far callers link to the Pascal, near callers reach it
through a far jump, the rest is `INT3`. The Pascal units go before the data segment, which moves data and
stack, so the run also tests that references between segments are symbolic.

**First game routine for R4: Clamp1To32 (1994:0DAE).** It has one signed byte in, one out, no memory, no
random draw, and callers in both match units. For a routine with state, the next candidate is 1994:1B99 (54
bytes: is either club managed), which adds one far pointer and one record field.

## Comparisons

- `make differential`: 9,867 calls, original machine code against the compiled Pascal: result, SP, BP, DS, SS,
  direction flag and every write outside the stack. For one-byte results only AL
  is compared: the original leaves the draw's high byte in AH. On 95, 70 of the 75 far calls to these five routines
  are followed by an instruction that tests, widens or stores AL alone; the other five were not followed further.
- `make run-compare`: load the owner's save, switch Watch match off, play a week, refuse a transfer, save. Original,
  rebuilt and mixed show the same 28 screens and write the same 194,426-byte save.
- Controls: changing the Pascal increment from 1B0Fh to 1B11h fails the first differential call, and in DOSBox
  gives another match and another save.

## Limits

- The watched match was run but is not compared: its draws depend on the timer, and two runs of the original itself differ.
- The week run covers one save and one week. Whether it reaches the three match helpers was not traced; they rest on the differential.
- References inside a unit that the code keeps as numbers (vector handlers, run-time tables) are not symbolic, so code
  cannot yet be inserted *inside* a unit. Between units it can.
- Which plain immediates are addresses is decided by the compiler's push pattern. A wrong guess cannot
  change the bytes, only a label.

## What could be shared with opengoal2

Recorded only: there is no dependency in either direction, and opengoal2 was not read for this.

- Free of One-Nil details: `tools/mz.py`, `tools/x86text.py` with `src/include/encoding.inc`, `tools/omflink.py`, `tools/bootstrap_fpc.sh`,
  `src/asm/fpc_support.asm`, the `Machine` in `tools/emu.py`, and the scanner in `tools/check_private.py`.
- Generic once the names in `config/` are replaced: `tools/analyze.py` (it assumes Turbo Pascal's start-up and has the data size as a
  constant), `tools/generate.py`, `tools/verify.py`, `tools/run_dosbox.py`.
- Findings worth trying there: LZEXE's addition to minalloc, and the reviewed run-time addresses if its System unit is the same version.
