"""Compile the Pascal of src/tp7 with Turbo Pascal 7.0 and compare the code with the original, byte for byte.

    python3 tools/turbo.py [--original build/1-095.EXE] [--compiler .cache/tp7/tp] [--show N] [UNIT...]

The compiler is Borland's and proprietary: the owner supplies TPC.EXE and TURBO.TPL privately. It runs in DOSBox
with only build/tp7 mounted. A small program that refers to every public routine of a unit makes the linker keep it all.

A unit matches when its segment has the original's length and every byte is equal except where the linker writes an
address: segments of far calls, and offsets in the data segment, which depend on what else is linked. Those are
compared by meaning. A far call must reach the routine config/symbols.tsv names there; a data address must always
stand for the same address of the original, and distances inside one unit's variables must be equal.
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

# The unit's segment and the ranges of its constants and variables in the data segment.
UNITS = {"STUDIO": (0x24AC, (0xA334, 0xA4E2), (0xDE1A, 0xF924)),
         "HELPERS": (0x231A, (0xA2A6, 0xA334), (0xDD58, 0xDE06))}
WORK = ROOT / "build/tp7"
DATA = 0x2854
RUN_TIME = {"System": 0x26B9, "Dos": 0x26A8, "Crt": 0x244A}
MODE = Cs(CS_ARCH_X86, CS_MODE_16)
MODE.detail = True


class CompileError(Exception):
    pass


def public_routines(source):
    """Names of the procedures and functions of the interface."""
    text = re.sub(r"\{.*?\}|\(\*.*?\*\)", " ", source, flags=re.S)
    part = re.split(r"\bimplementation\b", re.split(r"\binterface\b", text, flags=re.I)[1], flags=re.I)[0]
    return re.findall(r"\b(?:procedure|function)\s+(\w+)", part, re.I)


def compile_units(compiler, sources=ROOT / "src/tp7"):
    """(module, {segment name: (start, length)}) of a program that keeps all of every unit."""
    shutil.rmtree(WORK, ignore_errors=True)
    WORK.mkdir(parents=True)
    for name in ("TPC.EXE", "TURBO.TPL"):
        shutil.copy(compiler / name, WORK / name)
    for file in sources.glob("*.pas"):
        (WORK / file.name.upper()).write_bytes(file.read_text().replace("\n", "\r\n").encode("cp437"))
    keep = "".join(f"  P := @{unit}.{n};\r\n" for unit in UNITS for n in public_routines((sources / f"{unit.lower()}.pas").read_text()))
    (WORK / "KEEP.PAS").write_text(f"program Keep;\r\nuses Dos, Crt, {', '.join(UNITS)};\r\nvar P: Pointer;\r\nbegin\r\n{keep}end.\r\n")
    (WORK / "GO.BAT").write_text("TPC /B /GD KEEP.PAS > OUT.TXT\r\n")
    subprocess.run(["dosbox", "-c", "mount c .", "-c", "c:", "-c", "call GO.BAT", "-c", "exit"], cwd=WORK, timeout=60,
                   env=dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy"), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    exe = WORK / "KEEP.EXE"
    if not exe.exists():
        raise CompileError((WORK / "OUT.TXT").read_text(errors="replace"))
    table = (WORK / "KEEP.MAP").read_text(errors="replace")
    segments = {m[3]: (int(m[1], 16), int(m[2], 16)) for m in re.finditer(r"^ ([0-9A-F]{5})H [0-9A-F]{5}H ([0-9A-F]{5})H (\w+)", table, re.M)}
    module = mz.parse(exe.read_bytes())
    return module, segments


def words(module):
    """The set of addresses the linker relocates."""
    return {r if isinstance(r, int) else 16 * r[0] + r[1] for r in module.relocs}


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
    """Print the places where the instructions differ."""
    starts = sorted((o, n) for n, (s, o) in ((r[1], analyze.address(r[0])) for r in datatypes.table("config/symbols.tsv")) if s == segment)
    a, b = listing(old), listing(new)
    blocks = [x for x in difflib.SequenceMatcher(None, [x[2] for x in a], [x[2] for x in b], autojunk=False).get_opcodes() if x[0] != "equal"]
    for _, i, j, k, l in blocks[:show]:
        where = a[min(i, len(a) - 1)][0]
        name = next((n for o, n in reversed(starts) if o <= where), "?")
        print(f"-- {name} {where:04X}")
        for x in range(max(j - i, l - k)):
            left = f"{a[i + x][0]:04X} {a[i + x][1].hex()} {a[i + x][2]}" if i + x < j else ""
            right = f"{b[k + x][0]:04X} {b[k + x][1].hex()} {b[k + x][2]}" if k + x < l else ""
            print(f"   {left:58}| {right}")
    return len(blocks)


def original_code(module, cache={}):
    """{segment: [instruction]} of the original; what lies between them is constants."""
    if not cache:
        program = analyze.Program(module).run([(analyze.address(r[0]), r[1]) for r in datatypes.table("config/roots.tsv")])
        for (segment, _), i in sorted(program.ins.items()):
            cache.setdefault(segment, []).append(i)
    return cache


def compare(unit, original, compiled, show=20):
    """A list of mismatches; empty when the unit is the original's."""
    segment, *own = UNITS[unit]
    size = {int(r[0], 16): None for r in datatypes.table("config/units.tsv")}
    following = min(s for s in size if s > segment)
    module, segments = compiled
    by_segment = {start // 16: name for name, (start, _) in segments.items()}
    start, length = next(v for k, v in segments.items() if k.upper() == unit)
    new = module.image[start:start + length]
    old = original.image[16 * segment:16 * following]
    if any(old[length:]) or len(old) - length > 15 or len(old) < length:
        print(f"{unit}: {length} bytes instead of {len(old.rstrip(bytes(1)))} or a little more")
        report(segment, old, new, show)
        return ["length"]
    old = old[:length]
    here, there = words(original), words(module)
    wrong, data, at = [], {}, 0
    ours = next(k for k, v in segments.items() if k.upper() == unit)
    seg_of = {**{RUN_TIME[k]: k for k in RUN_TIME}, **{v: next((k for k in segments if k.upper() == n), None) for n, (v, *_) in UNITS.items()}, DATA: "DATA"}
    fixed = set()
    for p in range(length - 1):                     # segments the linker writes
        x, y = 16 * segment + p in here, start + p in there
        if x != y:
            wrong.append(f"{p:04X}: a segment address in one program only")
        elif x:
            fixed |= {p, p + 1}
            s, t = int.from_bytes(old[p:p + 2], "little"), int.from_bytes(new[p:p + 2], "little")
            if seg_of.get(s) != by_segment.get(t):
                wrong.append(f"{p:04X}: segment {s:04X} became {by_segment.get(t)}")
            elif seg_of[s] in RUN_TIME and old[p - 3] == 0x9A:
                fixed |= {p - 2, p - 1}             # the offset in Borland's unit: the linker leaves out other parts of it
                data.setdefault(("far", s, old[p - 2] + 256 * old[p - 1]), set()).add((t, new[p - 2] + 256 * new[p - 1]))
    code = original_code(original)[segment]
    covered = {o for i in code for o in range(i.address, i.address + i.size)}
    wrong += [f"{p:04X}: constant {old[p]:02X} became {new[p]:02X}" for p in range(length) if p not in covered and old[p] != new[p]]
    for i in code:
        n = i.size
        a, b = old[i.address:i.address + n], new[i.address:i.address + n]
        places = [k for k in range(n) if a[k] != b[k] and i.address + k not in fixed]
        operand = None                              # where the instruction has an address in the data segment
        if i.disp_size == 2 and not (i.modrm & 0xC0 and i.modrm & 7 == 6):      # not [bp + word]
            operand = i.disp_offset
        elif i.mnemonic == "mov" and i.op_str.startswith(("di, 0x", "ax, 0x")) and i.imm_size == 2:
            operand = i.imm_offset
        if operand and i.address + operand not in fixed and not set(places) - {operand, operand + 1} and a[operand] + 256 * a[operand + 1] >= 0x80:
            if places or a[operand] + 256 * a[operand + 1] > 0x2000:
                data.setdefault(("data", a[operand] + 256 * a[operand + 1]), set()).add(b[operand] + 256 * b[operand + 1])
                at += 1
        elif places:
            wrong.append(f"{i.address:04X}: {a.hex()} {i.mnemonic} {i.op_str} became {b.hex()}")
    for key, values in data.items():
        if len(values) > 1:
            wrong.append(f"{key[-1]:04X} stands for {len(values)} addresses: {sorted(map(str, values))}")
    pairs = sorted((k[1], min(v)) for k, v in data.items() if k[0] == "data")
    item = datatypes.DataMap(DATA)
    for low, high in own:
        shifts = {}
        for o, n in pairs:
            if low <= o < high:
                shifts.setdefault((o - n) & 0xFFFF, o)
        if len(shifts) > 1:
            wrong.append("distances of variables differ from " + ", ".join(f"{o:04X} ({item.reference(o, False)[1]})" for o in list(shifts.values())[1:]) + " on")
    print(f"{unit}: {length} bytes, {len(wrong)} wrong; {len(fixed) // 2} segments and {at} data addresses compared by meaning ({len(pairs)} different ones)")
    for line in wrong[:show]:
        print("  ", line)
    if wrong:
        report(segment, old, new, show)
    return wrong


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("units", nargs="*")
    ap.add_argument("--original", type=Path, default=ROOT / "build/1-095.EXE")
    ap.add_argument("--compiler", type=Path, default=ROOT / ".cache/tp7/tp")
    ap.add_argument("--show", type=int, default=20)
    a = ap.parse_args()
    if not (a.compiler / "TPC.EXE").exists():
        raise SystemExit(f"Turbo Pascal 7.0 (TPC.EXE, TURBO.TPL) is not in {a.compiler}; it is not part of this repository.")
    original = mz.parse(a.original.read_bytes())
    failed = False
    try:
        compiled = compile_units(a.compiler)
    except CompileError as error:
        raise SystemExit(str(error))
    for unit in a.units or UNITS:
        failed |= bool(compare(unit.upper(), original, compiled, a.show))
    raise SystemExit(failed)


if __name__ == "__main__":
    main()
