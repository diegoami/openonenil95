# One-Nil 95 executable reference

Recover compilable routines from the owner-supplied DOS executable, then compare their effects with the same build. This repository is independent of [onenil](https://github.com/diegoami/onenil) and [onenil-archaeology](https://github.com/diegoami/onenil-archaeology).

## First run

With Python 3.10+ and a private copy of 1-095.EXE, run from the root

    python3 -m unittest -v
    mkdir -p .cache
    python3 unpack.py /private/1-095.EXE .cache/image.bin

Omit the output argument for verification only. Output creation refuses to overwrite a file. Use rclone copyto from a configured private Drive path if needed. Keep both inputs and generated images out of Git.

## R0 observations

The MZ file has an LZ91 marker. The decoder produced 207,472 bytes before relocation. See target.json for both hashes and register pairs. The first three direct far calls at the recovered entry point target 26B9:0000, 24AC:1EEE, 244A:000D relative to the load module. These are investigation leads. The image is neither a runnable EXE nor a relocated memory snapshot.

Check tools/static/unlzexe.py and docs/artifacts.md in onenil-archaeology. F40 is for the 96 edition. Re-establish every address and test vector on 95. Start with one deterministic player or team calculation.

See [the roadmap](PLAN.md) and [first session](CLAUDE.md).
