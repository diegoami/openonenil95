# R0: the binary, its compiler and the toolchain

Everything here was read from or run on `1-095.EXE` (SHA-256 in [target.json](../target.json)) unless
marked *inferred* or *inherited*. Reproduce with `make unpack` and `python3 tools/analyze.py .cache/orig/1-095.EXE`.

## File and header

| | Packed file | Program after LZEXE |
| --- | --- | --- |
| Size | 106,784 bytes, `LZ91` at 1Ch | 207,472-byte image |
| Entry, stack | 1947:000E, 3382:0080 (LZEXE's stub) | 0000:0000, 380C:4000 |
| Relocations | 0 | 2,649, all in code segments, ascending |
| minalloc, maxalloc | 23A9h, C3A9h | 0965h, A965h |

- The allocation values are recovered by subtracting what LZEXE adds: the growth (1972h paragraphs), its
  stub (C90h bytes, C9h paragraphs) and 9. They are then exactly the paragraphs of uninitialised data and
  stack, and a maximum 655,360 bytes above it: the compiler's default `{$M 16384,0,655360}`.
- LZEXE discards the rest of the original header (padding, checksum, table order). The rebuilt header
  is padded to a paragraph; its own bytes cannot be compared with anything.

## Segments

`SEGMENT:OFFSET` names a place in the unrelocated module; image offset = 16·SEGMENT + OFFSET; at run
time DOS adds the load segment to SEGMENT and to each relocated word. Bounds come from the segments
named by relocated far calls. Units and evidence: [config/units.tsv](../config/units.tsv).

- 0000 the main program; 0005–2307 and 231A eight game units and helpers; 244A Crt; 24AC the studio's library; 26A8 Dos; 26B9 System.
- 2854 data: 42,288 initialised bytes in the file, 64,384 (FB80h) in all. 380C stack, 16,384 bytes.

## Start-up

DOS enters at 0000:0000 with DS = ES = PSP. The first eight far calls initialise the units: 26B9:0000 (System), 24AC:1EEE
(studio), 244A:000D (Crt), then 231A:12C0, 2307:0000, 2306:0000, 1B51:7B1F, 0AB5:ED89. All three
expected targets are confirmed, before relocation and after loading at two segments.

System sets DS to 2854 with a relocated `MOV DX`, stores the PSP, clears BP, tests the processor, puts the
heap after the stack, saves 19 interrupt vectors (00 02 1B 21 23 24 34–3F 75), installs handlers for
00, 23, 24 and 3F, and opens Input and Output. The program ends in 26B9:0116 with exit code 0.

## Conventions

- Arguments pushed left to right, removed by the callee (`RETF n`, `RET n`); results in AX, DX:AX, or AL. DS is preserved, BP is the frame.
- Procedures visible outside a unit return far; the unit itself calls them with `PUSH CS / CALL NEAR`. Nested procedures return near and receive the enclosing BP as last argument.
- Frames use `ENTER`/`LEAVE` (587 of 744 game routines); a function's result is written to a local and read back.
- Strings are length-prefixed. Literals lie in the code segment before their routine, passed as `MOV DI, ofs / PUSH CS / PUSH DI`.

## Compiler

**Turbo Pascal 7 or Borland Pascal 7, real mode: high confidence.** The language is Pascal: unit
initialisation chain, string layout, nested frames, callee clean-up. The generation is 7: the
1983,92 notice, 19 saved vectors including INT 21h, a processor test with 386 paths for 32-bit shifts,
`Dos` and `Crt` as separate units. The copyright string alone would only date the library.
Switches: `{$G+}` (286 instructions) and `{$S-}` (no stack check on entry) from the code; `{$M}` as above.

**Confirmed on 2026-12-25** with a compiler the owner supplied privately: `TPC` "Version 7.0, Copyright (c) 1983,92". It is proprietary and
not in this repository. Compiled with `/$G+ /$S- /$R-`:

- its `Crt` (662 instructions) and `Dos` (162) are the original's 244A and 26A8, except for the addresses of variables;
- the studio library's random numbers (24AC:0CDC-0D5E, four routines, 131 bytes) come out identical from Pascal, except for the
  address of one variable. `NextRandom` is an inline assembly block; `OneIn` and `CoinFlip` call it, not `StudioRandom`.

`System` was not compared to the end: the linker leaves out what a program does not use. 7.01 was not tried.
Whole units compiled this way: [r3-turbo.md](r3-turbo.md).

| Tool | Finding |
| --- | --- |
| Turbo/Borland Pascal 7 | the original's compiler; proprietary, not distributed here; needed only for byte-matching high-level source |
| Turbo C, Borland C++ | excluded by start-up, strings and calling convention |
| **NASM 2.16.01** | selected: reproduces every instruction. Register-to-register load forms need the `RR` macro |
| **Free Pascal 3.2.2, i8086** | selected for high-level source: built from distribution sources in seconds, writes OMF objects, uses the same far Pascal convention. For small functions its code is close to the original's, not equal |
| Open Watcom | no Pascal and not packaged here; not tried |
| Ghidra | onenil-archaeology has a decompile of 96 with it; not needed for reassembly. A reading aid for R4 |
| capstone 5.0.9, unicorn 2.1.4 | decoding and execution comparisons, the versions the archaeology uses |
| DOSBox 0.74-3 | whole-program runs |

## Against the existing research

The archaeology's `unlzexe.py` was run beside `unpack.py`: same image, same relocation table in the same
order. Two of its claims are wrong for 95:

- its unpacked header keeps LZEXE's own D2h paragraphs in minalloc and maxalloc (0A37h instead of 0965h);
- F02 says Turbo Pascal's `Random` is not linked because 08088405h appears nowhere. It is linked, at
  26B9:1785, 17A2 and 17E2, with the factor split into a multiply by 8405h and shifts. No direct call
  reaches it, so F02's conclusion stands: the game draws from the studio's 16-bit generator.

Classification of inherited findings: [inventory/findings.tsv](../inventory/findings.tsv). A
95/96 routine alignment made here from both executables gives 907 routines with identical code, 33 with other
operands and 5 changed ([inventory/edition-delta.tsv](../inventory/edition-delta.tsv)). Identical code
is where a 96 reading can be tried first; it does not turn a 96 capture into 95 evidence.
