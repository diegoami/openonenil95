"""Compile the program in src/tp7 with Turbo Pascal 7.0 and compare it with the original, byte for byte.

    python3 tools/turbo.py [--original build/1-095.EXE] [--compiler .cache/tp7/tp] [--show N]

The compiler is Borland's and proprietary: the owner supplies TPC.EXE and TURBO.TPL privately. It runs in DOSBox with
only build/tp7 mounted and writes build/tp7/ONENIL95.EXE. The values of tables and screens come from the listing of the
data segment, through build/1-095.EXE, which `make build` makes from this repository.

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


# ---- Data. A source may leave it to config/data.tsv and the listing of the data segment: ----
#   Name: type = DATA($A340);          the value the original has at that address
#   {$CONSTANTS 8606 A2A6}             all items of that range, with their values
#   {$VARIABLES D790 DD56}             all items of that range

def initialiser(types, kind, raw):
    """`raw` as the initialiser of a typed constant."""
    kind = types.resolve(kind)
    char = lambda b: f"'{chr(b)}'" if 32 < b < 127 and b != 39 else f"#{b}"
    if kind[0] == "screen" or kind[0] == "raw":
        return "(" + ", ".join(map(str, raw)) + ")" if len(raw) > 1 else str(raw[0])
    if kind[0] == "ordinal" and kind[1] == "char":
        return char(raw[0])
    if kind[0] == "ordinal" and kind[1] == "boolean":
        return str(bool(raw[0]))
    if kind == ("ordinal", "pointer") or kind[0] == "pointer":
        if any(raw):
            raise ValueError("a pointer that is not nil")
        return "nil"
    if kind[0] == "ordinal":
        return str(int.from_bytes(raw, "little", signed=kind[1] in ("shortint", "integer", "longint")))
    if kind[0] == "string":
        text = raw[1:raw[0] + 1]
        return "".join(char(b) if b != 32 else "#32" for b in text).replace("''", "") or "''"
    if kind[0] == "set":
        return "[" + ", ".join(f"#{n}" for n in range(256) if raw[n // 8] >> n % 8 & 1) + "]"
    parts, at = [], 0
    fields = kind[1] if kind[0] == "record" else [("", kind[3])] * (len(raw) // types.size(kind[3]))
    for name, field in fields:
        n = types.size(field)
        value = initialiser(types, field, raw[at:at + n])
        parts.append(f"{name}: {value}" if name else value)
        at += n
    return "(" + ("; " if kind[0] == "record" else ", ").join(parts) + ")"


def wrap(text, width=110):
    """Breaks after commas and semicolons: Turbo Pascal reads lines of up to 126 characters."""
    out = []
    while len(text) > width:
        cut = max(text.rfind(", ", 0, width), text.rfind("; ", 0, width)) + 1
        cut = cut or text.rfind("'", 0, width - 1)
        out.append(text[:cut])
        text = "    " + text[cut:].lstrip()
    return "\n".join([*out, text])


# Index ranges the matching code shows; config/data.tsv has another for the Free Pascal units.
RANGES = {"StaffKind": "shortint", "CommentaryLast": "integer", "FirstSide": "shortint", "Ball": "TBall", "LabelStyle": "^Byte",
          "KitColours": "array[1..176, 1..3] of byte", "DigitSegments": "array[1..7, '0'..'9'] of byte",
          "LineEnd": "array[1..2] of char", "ReservePositions": "array[0..13] of string[7]",
          **dict.fromkeys(("MatchView", "PitchView", "KeptView", "StatisticsPage"), "PPitch")}


def fill(source, original, item_map):
    """A source with its data put in."""
    types = item_map.types
    data = original.image[16 * DATA:]
    def size(i):
        if i.kind[0] != "screen":
            return types.size(i.kind)
        end = datatypes.records.screen_end(data, i.offset)
        following = item_map.items.get(end)         # a byte is not aligned: the free one before it is the screen's
        return end + (following is not None and following.name.startswith("pad_")) - i.offset

    def name(i):
        text = re.sub(r"raw\[(\d+)\]", lambda m: f"array[1..{m[1]}] of Byte" if m[1] != "1" else "Byte", RANGES.get(i.name, i.type_text))
        text = f"array[1..{size(i)}] of Byte" if i.kind[0] == "screen" else text
        return f"  {i.name}: " + re.sub(r"\bset\b", "set of Char", text)

    def items(m):
        low, high = int(m[2], 16), int(m[3], 16)
        chosen = [i for o, i in sorted(item_map.items.items()) if low <= o < high and not i.name.startswith("pad_")]
        if m[1] == "VARIABLES":
            return "\n".join(name(i) + ";" for i in chosen)
        kind = lambda i: types.parse(RANGES[i.name]) if i.name in RANGES and "'" not in RANGES[i.name] else i.kind
        return "\n".join(wrap(f"{name(i)} = {initialiser(types, kind(i), data[i.offset:i.offset + size(i)])};") for i in chosen)

    def value(m):
        text = m[2]
        for alias, meaning in re.findall(r"^  (\w+) = ((?:array|string|set)\b.*?);", source, re.M):
            text = re.sub(rf"\b{alias}\b", meaning, text)
        for pattern, plain in ((r"\bset of Char\b", "set"), (r"\bString(\d+)\b", r"string[\1]"), (r"\[Boolean\b", "[0..1")):
            text = re.sub(pattern, plain, text, flags=re.I)
        kind = types.parse(text)
        at = int(m[3], 16)
        return wrap(f"{m[1]}: {m[2]} = {initialiser(types, kind, data[at:at + types.size(kind)])};")
    source = re.sub(r"^ *\{\$(CONSTANTS|VARIABLES) (\w+) (\w+)\}", items, source, flags=re.M)
    return re.sub(r"^( *\w+): (.*?) = DATA\(\$(\w+)\);", value, source, flags=re.M)


def shared_types():
    """The record types of src/pas/gamedata.pas for Turbo Pascal: without comments and Free Pascal's directives."""
    text = re.sub(r"\{.*?\}", "", (ROOT / "src/pas/gamedata.pas").read_text(), flags=re.S)
    return "\n".join(line.rstrip() for line in text.splitlines() if line.strip())


def compile_program(original, compiler, sources=ROOT / "src/tp7", work=WORK):
    """The bytes of the program and {unit: (start, length)} in its load image."""
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    for name in ("TPC.EXE", "TURBO.TPL"):
        shutil.copy(compiler / name, work / name)
    texts = {file.stem.upper(): fill(file.read_text(), original, datatypes.DataMap(DATA)) for file in sources.glob("*.pas")}
    texts["GAMEDATA"] = shared_types()
    for name, text in texts.items():
        (work / f"{name}.PAS").write_bytes(text.replace("\n", "\r\n").encode("latin-1"))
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
    a = ap.parse_args()
    if not (a.compiler / "TPC.EXE").exists():
        raise SystemExit(f"Turbo Pascal 7.0 (TPC.EXE, TURBO.TPL) is not in {a.compiler}; it is not part of this repository.")
    original = mz.parse(a.original.read_bytes())
    try:
        compiled = compile_program(original, a.compiler)
    except CompileError as error:
        raise SystemExit(str(error))
    raise SystemExit(bool(compare(original, compiled, a.show)))


if __name__ == "__main__":
    main()
