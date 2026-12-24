"""Compare build/1-095.EXE with the pinned original: the unpacked program, not the LZEXE file.

    python3 tools/verify.py [BUILT.EXE] [--original 1-095.EXE]

Digests in target.json decide, so the original is not needed. With --original the first
differences are located. Exit status 1 on any mismatch.
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import mz  # noqa: E402
import unpack  # noqa: E402


def compare(module, target):
    h = module.header
    got = dict(image_size=len(module.image), image_sha256=hashlib.sha256(module.image).hexdigest(),
               entry=f"{h['cs']:04X}:{h['ip']:04X}", stack=f"{h['ss']:04X}:{h['sp']:04X}",
               relocations=len(module.relocs), relocations_sha256=unpack.reloc_digest(module.relocs),
               minalloc=h["minalloc"], maxalloc=h["maxalloc"])
    return {k: (v, target[k]) for k, v in got.items() if v != target[k]}, len(got)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("exe", nargs="?", type=Path, default=ROOT / "build/1-095.EXE")
    ap.add_argument("--original", type=Path)
    a = ap.parse_args()
    if not a.exe.exists():
        raise SystemExit(f"{a.exe} does not exist: run `make build` first.")
    module = mz.parse(a.exe.read_bytes())
    wrong, total = compare(module, json.loads((ROOT / "target.json").read_text()))
    for k, (got, want) in wrong.items():
        print(f"MISMATCH {k}: built {got}, original {want}")
    if wrong and a.original:
        image = unpack.recover(a.original.read_bytes()).image
        bad = [i for i, (x, y) in enumerate(zip(module.image, image)) if x != y]
        print(f"{len(bad)} differing bytes in the common length; first at", [f"{i:05X}" for i in bad[:8]])
    if wrong:
        raise SystemExit(1)
    print(f"MATCH: {total} of {total} properties of the unpacked program "
          f"({len(module.image)} image bytes, {len(module.relocs)} relocations, entry, stack, allocation).")
    print("Not compared: the original MZ header padding (lost by LZEXE) and the packed distribution file.")


if __name__ == "__main__":
    main()
