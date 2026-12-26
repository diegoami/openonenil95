"""Compile the program in src/tp7 with Turbo Pascal 7.0 and compare it with the original, byte for byte.

    python3 tools/turbo.py [--original build/1-095.EXE] [--compiler .cache/tp7/tp] [--show N]

The compiler is Borland's and proprietary: the owner supplies TPC.EXE and TURBO.TPL privately. It runs in DOSBox with
only build/tp7 mounted and writes build/tp7/ONENIL95.EXE. Nothing but src/tp7 goes into the program; build/1-095.EXE is
only compared. The sources are UTF-8 here and are written for the compiler in code page 437, that of the DOS screen.

Everything the original program holds is compared, without exceptions: the whole load image with Borland's units, entry
point, stack, heap limits and the places the loader relocates. The order in which the file lists those places is not:
it is lost in the original, which is packed with LZEXE.
"""
import argparse
import difflib
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import analyze  # noqa: E402
import datatypes  # noqa: E402
import mz  # noqa: E402
from capstone import CS_ARCH_X86, CS_MODE_16, Cs  # noqa: E402

WORK = ROOT / "build/tp7"
DATA = 0x2854
MODE = Cs(CS_ARCH_X86, CS_MODE_16)


class CompileError(Exception):
    pass


def compile_program(compiler, sources=ROOT / "src/tp7", work=WORK):
    """The bytes of the program and {unit: (start, length)} in its load image."""
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    for name in ("TPC.EXE", "TURBO.TPL"):
        shutil.copy(compiler / name, work / name)
    for file in sources.glob("*.pas"):
        (work / f"{file.stem.upper()}.PAS").write_bytes(file.read_text().replace("\n", "\r\n").encode("cp437"))
    (work / "GO.BAT").write_text("TPC /B /L /GS ONENIL95.PAS > OUT.TXT\r\n")        # /L: link on disk, memory is too small
    subprocess.run(["dosbox", "-c", "core dynamic", "-c", "cycles max", "-c", "mount c .", "-c", "c:", "-c", "call GO.BAT", "-c", "exit"], cwd=work, timeout=60,
                   env=dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    exe = work / "ONENIL95.EXE"
    if not exe.exists():
        text = (work / "OUT.TXT").read_text(errors="replace")
        raise CompileError(text[max(0, text.rfind("\n", 0, text.find("Error"))) if "Error" in text else 0:].strip())
    table = (work / "ONENIL95.MAP").read_text(errors="replace")
    segments = {m[3].upper(): (int(m[1], 16), int(m[2], 16)) for m in re.finditer(r"^ ([0-9A-F]{5})H [0-9A-F]{5}H ([0-9A-F]{5})H (\w+)", table, re.M)}
    return exe.read_bytes(), segments


def padded(text):
    """A unit with 7 bytes of code in its first routine, and before its first public constant and variable: what follows moves."""
    head, body = text.split("\nimplementation\n", 1)
    head = re.sub(r"\nconst\n", "\nconst\n  PadBytes: array[1..7] of Byte = (1, 2, 3, 4, 5, 6, 7);\n", head, count=1)
    head = re.sub(r"\nvar\n", "\nvar\n  PadWords: array[1..5] of Word;\n", head, count=1)
    body = re.sub(r"^begin\n", "begin\n  inline($90/$90/$90/$90/$90/$90/$90);\n", body, count=1, flags=re.M)
    return head + "\nimplementation\n" + body


def build_padded(compiler, work=ROOT / "build/padded"):
    """Every unit moved: what still works does not lean on an address."""
    with tempfile.TemporaryDirectory() as folder:
        for file in (ROOT / "src/tp7").glob("*.pas"):
            text = file.read_text()
            (Path(folder) / file.name).write_text(padded(text) if "\nunit " in "\n" + text and file.stem != "gamedata" else text)
        return compile_program(compiler, Path(folder), work)


def listing(code):
    """[(offset, bytes, text)], texts with addresses taken out, so that a shift does not make every line differ."""
    out = []
    for i in MODE.disasm(code, 0):
        text = f"{i.mnemonic} {i.op_str}"
        if i.mnemonic[0] == "j" or i.mnemonic in ("call", "loop", "lcall"):
            text = i.mnemonic + (" " + i.op_str if "[" in i.op_str else "")
        text = re.sub(r"(ds:)?\[(0x)?[0-9a-f]{1,4}\]", "[data]", text)
        text = re.sub(r"(es:)?\[(di|si|bx) [+-] 0x[0-9a-f]{2,4}\]", lambda m: m[0] if m[1] else f"[{m[2]} + data]", text)
        text = re.sub(r"\b(mov (?:di|ax|dx), )(0x)?[0-9a-f]{1,4}$", r"\1ADDRESS", text)
        out.append((i.address, bytes(i.bytes), text))
    return out


def report(segment, old, new, show):
    """Print the places where the instructions differ; when only addresses do, those."""
    starts = sorted((o, n) for n, (s, o) in ((r[1], analyze.address(r[0])) for r in datatypes.table("config/symbols.tsv")) if s == segment)
    a, b = listing(old), listing(new)
    blocks = [x for x in difflib.SequenceMatcher(None, [x[2] for x in a], [x[2] for x in b], autojunk=False).get_opcodes() if x[0] != "equal"]
    blocks = blocks or [("address", i, i + 1, i, i + 1) for i in range(len(a)) if a[i][1] != b[i][1]]
    for _, i, j, k, l in blocks[:show]:
        where = a[min(i, len(a) - 1)][0]
        name = next((n for o, n in reversed(starts) if o <= where), "?")
        print(f"-- {name} {where:04X}")
        for x in range(max(j - i, l - k)):
            left = f"{a[i + x][0]:04X} {a[i + x][1].hex()} {a[i + x][2]}" if i + x < j else ""
            right = f"{b[k + x][0]:04X} {b[k + x][1].hex()} {b[k + x][2]}" if k + x < l else ""
            print(f"   {left:58}| {right}")


HEADER = "cblp cp crlc cparhdr minalloc maxalloc ss sp cs ip lfarlc ovno".split()
# The units by the names of config/units.tsv, when Turbo Pascal's file has another.
FILES = {"MAIN": "ONENIL95", "EMPTYU": "SCREENS", "SMALLU": "WORLD", "DOSUNIT": "DOS"}


def differences(original, new):
    """The header fields that differ, and `relocations` when the loader changes other places."""
    wrong = [f for f in HEADER if original.header[f] != new.header[f]]
    return wrong + ["relocations"] * (sorted(original.reloc_linear) != sorted(new.reloc_linear))


def compare(original, compiled, show=20):
    """The names of what differs: header fields, `relocations`, units; empty when the program is the original's."""
    data, segments = compiled
    new = mz.parse(data)
    wrong = differences(original, new)
    for f in wrong:
        print(f"{f} differs")
    units = [(int(r[0], 16), r[1]) for r in datatypes.table("config/units.tsv") if r[2] != "stack"]
    for (segment, name), (following, _) in zip(units, units[1:] + [(len(original.image) + 15 >> 4, "")]):
        start, length = segments[FILES.get(name, name)]
        old = original.image[16 * segment:16 * following]
        mine = new.image[start:start + len(old)] if start == 16 * segment else new.image[start:start + length]
        bad = sum(x != y for x, y in zip(old, mine)) + abs(len(old) - len(mine))
        print(f"{name:9}{len(old):7} bytes, {bad} different" + ("" if start == 16 * segment else f"; begins at {start >> 4:04X}, not {segment:04X}"))
        if bad or start != 16 * segment:
            wrong.append(name)
            if bad and name != "DATA":
                report(segment, old, mine, show)
            elif bad:
                at = next((i for i, (x, y) in enumerate(zip(old, mine)) if x != y), min(len(old), len(mine)))
                print(f"-- from {at:04X} ({datatypes.DataMap(DATA).reference(at, False)[1]}) on")
    print(f"{len(original.image)} bytes in the program; " + (f"different: {', '.join(wrong)}" if wrong else "every one is the original's"))
    return wrong


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--original", type=Path, default=ROOT / "build/1-095.EXE")
    ap.add_argument("--compiler", type=Path, default=ROOT / ".cache/tp7/tp")
    ap.add_argument("--show", type=int, default=20)
    ap.add_argument("--padded", action="store_true", help="build a program with padding in every unit instead, to be played")
    a = ap.parse_args()
    if not (a.compiler / "TPC.EXE").exists():
        raise SystemExit(f"Turbo Pascal 7.0 (TPC.EXE, TURBO.TPL) is not in {a.compiler}; it is not part of this repository. From your own copy: make compiler SOURCE=file")
    if a.padded:
        size = len(build_padded(a.compiler)[0])
        print(f"build/padded/ONENIL95.EXE: {size} bytes, every unit moved; play it with tools/run_dosbox.py")
        return
    original = mz.parse(a.original.read_bytes())
    try:
        compiled = compile_program(a.compiler)
    except CompileError as error:
        raise SystemExit(str(error))
    raise SystemExit(bool(compare(original, compiled, a.show)))


if __name__ == "__main__":
    main()
