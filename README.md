# One-Nil 95 reconstruction

Recover human-readable, compilable source for the DOS game *One-Nil 95* (`1-095.EXE`) and rebuild a
working executable from it. The original executable is the oracle, not an ingredient: the end state
builds from this repository's source alone. No gameplay changes, no modernisation.

[onenil-archaeology](https://github.com/diegoami/onenil-archaeology) (research) and
[onenil](https://github.com/diegoami/onenil) (a modern engine) are separate, read-only references.

## Where it stands

| | |
| --- | --- |
| Rebuilt program | `build/1-095.EXE`: the unpacked program reproduced exactly (207,472 image bytes, 2,649 relocations, entry, stack, allocation). It runs in DOSBox with the original data |
| How | 62,335 instructions reassembled by NASM as text, none as bytes, linked by a linker in this repository |
| Committed source | 7 routines, 266 bytes, **0.13 %** of the program. Everything else is source *generated* from the private executable |
| High-level source | the same 7 routines in Pascal, compiled into a mixed build that plays a match week and writes the same save |
| Not reproduced | the LZEXE-packed distribution file; the original MZ header padding (LZEXE discards it) |

Current figures: [inventory/progress.json](inventory/progress.json). Work and its order: [PLAN.md](PLAN.md), the only roadmap.
Evidence: [docs/r0-binary.md](docs/r0-binary.md) (the binary, compiler, toolchain) and
[docs/r1-rebuild.md](docs/r1-rebuild.md) (the rebuild, its limits).

## Build

Python 3.10+, NASM 2.16 and the owner's private `1-095.EXE`.

```sh
make bootstrap        # check NASM, install capstone and unicorn at pinned versions
make fetch            # private Drive folder -> .cache/orig, or set ORIGINAL=/path/1-095.EXE
make analyze          # original -> private generated source in build/gen
make build            # source -> build/1-095.EXE; does not open the original
make verify           # against the digests in target.json
make test             # 23 public tests; 4 more run when the original is present
```

The mixed build with compiled Pascal, and its comparison with the original:

```sh
sudo apt install fp-compiler-3.2.2 fp-units-rtl-3.2.2 fp-units-base-3.2.2 fpc-source-3.2.2 \
    dosbox xvfb xdotool imagemagick
make bootstrap-pascal build-mixed
make differential     # original machine code against compiled Pascal, under Unicorn
make run-compare      # one match week in DOSBox: original, rebuilt, mixed
```

`make progress` measures the figures above again; `make check-private` refuses tracked game bytes.

## Layout

| Path | |
| --- | --- |
| `src/asm`, `src/pas` | hand-written recovered source: matching assembly, and Pascal |
| `config/` | segments, names with their evidence, reviewed code addresses, recovered ranges, link order |
| `inventory/` | measured progress, every routine, inherited findings by provenance, the 95/96 delta |
| `tools/` | analysis, source generator, OMF linker, verification, emulator and DOSBox comparison |
| `build/`, `.cache/` | private and ignored: they hold the game's code and data |

Addresses are `SEGMENT:OFFSET`, SEGMENT being the paragraph in the unrelocated module.
