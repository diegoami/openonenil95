"""Refuse tracked files that are, or embed, original game bytes.

    python3 tools/check_private.py [GAMEDIR]

Always: no tracked path under build/, private/ or .cache, and no game file type. With the owner's
files present: no tracked file shares WINDOW raw bytes with one of them or with the unpacked image,
nor HEX_WINDOW bytes written in hexadecimal. Exempt from this content scan only are src/gen/*.asm, the
generated disassembly, and src/tp7/*.pas, the program with its tables, texts and screens: the owner allowed
them in the public repository on 2026-12-24 and 2026-12-25. Nothing else is.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
WINDOW, HEX_WINDOW = 48, 24
ALLOWED = re.compile(r"src/gen/[A-Z]+\.asm|src/tp7/[a-z0-9]+\.pas")
NAMES = re.compile(r"(^|/)(build|private|\.cache)(/|$)|\.(exe|dat|pal|tfn|pif|obj|o|bin|sav|1-0|png)$", re.I)


def windows(blobs, size):
    return {b[i:i + size] for b in blobs for i in range(len(b) - size + 1) if len(set(b[i:i + size])) > 6}


def scan(files, blobs):
    raw, hexed = windows(blobs, WINDOW), windows(blobs, HEX_WINDOW)
    bad = []
    for name, data in files.items():
        if any(data[i:i + WINDOW] in raw for i in range(len(data) - WINDOW + 1)):
            bad.append(f"{name}: {WINDOW} original bytes")
        for run in re.findall(rb"(?:(?:0x)?[0-9A-Fa-f]{2}[ ,]*){%d,}" % HEX_WINDOW, data):
            value = bytes.fromhex(re.sub(rb"0x|[ ,]", b"", run).decode()[: len(re.sub(rb"0x|[ ,]", b"", run)) // 2 * 2])
            if any(value[i:i + HEX_WINDOW] in hexed for i in range(len(value) - HEX_WINDOW + 1)):
                bad.append(f"{name}: {HEX_WINDOW} original bytes in hexadecimal")
                break
    return bad


def main():
    tracked = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True, check=True).stdout
    names = [n for n in tracked.decode().split("\0") if n]
    bad = [f"{n}: private path or file type" for n in names if NAMES.search(n)]
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / ".cache/orig"
    blobs = [f.read_bytes() for f in sorted(folder.iterdir()) if f.is_file()] if folder.is_dir() else []
    if (folder / "1-095.EXE").exists():
        import unpack
        blobs.append(unpack.recover((folder / "1-095.EXE").read_bytes()).image)
    if blobs:
        bad += scan({n: (ROOT / n).read_bytes() for n in names
                     if (ROOT / n).is_file() and not ALLOWED.fullmatch(n)}, blobs)
    if bad:
        raise SystemExit("\n".join(bad))
    print(f"{len(names)} tracked files clean" + (f" against {len(blobs)} private files" if blobs else
                                                " by name only: the private files are absent"))


if __name__ == "__main__":
    main()
