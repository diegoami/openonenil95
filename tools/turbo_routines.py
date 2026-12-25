"""Compare each routine of a unit in src/tp7 with the original's, and show where the instructions differ.

    python3 tools/turbo_routines.py UNIT [FIRST LAST] [-v]

A routine is found by the comment `{ XXXX }` in front of it, its address in the original, and by the line numbers in the
compiler's map. FIRST and LAST limit the list to these addresses; -v shows the instructions. Addresses in the data segment
are not compared here, tools/turbo.py does that and decides whether a unit matches.
"""
import difflib
import re
import sys

import analyze
import datatypes
import mz
import turbo

HEADING = re.compile(r"^ *(?:procedure|function|constructor|destructor) +(\w+)", re.I)


def routines(source, table, unit):
    """[(address in the original, name, address in the compiled unit)]"""
    lines = source.splitlines()
    part = re.search(rf"^Line numbers for {unit}\(.*?\n(.*?)(?=^\w|\Z)", table, re.M | re.S | re.I)
    at = {}
    for number, offset in re.findall(r"(\d+) [0-9A-F]{4}:([0-9A-F]{4})", part[1]):
        at.setdefault(int(number), int(offset, 16))
    out, stack, address = [], [], None
    inside = False
    for n, line in enumerate(lines, 1):
        inside = inside or line.strip().lower() == "implementation"
        if not inside:
            continue
        found = re.match(r"^ *\{ ([0-9A-F]{4})\b", line)
        if found:
            address = int(found[1], 16)
        heading = HEADING.match(line)
        if heading and not re.search(r"\bforward;", line):
            stack.append((address, heading[1], len(line) - len(line.lstrip())))
            address = None
        elif re.match(r"^ *(begin|asm)\b", line, re.I):
            indent = len(line) - len(line.lstrip())
            if stack and stack[-1][2] == indent:
                where, name, _ = stack.pop()
                start = next((at[k] for k in range(n, n + 12) if k in at), None)
                out.append((where, name, start))
            elif not stack and indent == 0:
                out.append((address, "initialisation", at.get(n, next((at[k] for k in range(n, n + 12) if k in at), None))))
    return out


def body(code, start):
    """The instructions from `start` to the routine's return."""
    out = []
    for i in turbo.MODE.disasm(code[start:], start):
        out.append(i)
        if i.mnemonic in ("ret", "retf", "iret"):
            break
    return out


def shape(i, target):
    text = f"{i.mnemonic} {i.op_str}".replace("ptr ", "")
    if i.mnemonic == "lcall":
        return "CALL " + target(i)
    if i.mnemonic == "call":
        return "call " + target(i)
    if i.mnemonic[0] == "j" or i.mnemonic == "loop":
        return i.mnemonic
    text = re.sub(r"\[bp( \+ \w\w)? [+-] \w+\]", lambda m: f"[bp{m[1] or ''}?]", text)
    text = re.sub(r"(?<!es:)\[(0x)?[0-9a-f]{1,4}\]", "[data]", text)
    if "es:" not in text and "ss:" not in text:
        text = re.sub(r"\[(di|si|bx)( [+-] \w+)?\]", r"[\1 data]", text)
    if i.bytes[0] == 0xBF:
        return "mov di, ADDRESS"
    text = re.sub(r"\b(mov (?:di|ax|dx), )(0x[0-9a-f]{2,4})$", lambda m: m[1] + ("ADDRESS" if i.bytes[0] >= 0xB8 and int(m[2], 16) >= 0 and m[1][4:6] != "dx" else m[2]), text)
    text = re.sub(r"(add di, )0x[0-9a-f]{3,4}$", r"\1N", text)
    return re.sub(r"enter \w+", "enter N", text)


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    unit, shown = sys.argv[1].upper(), "-v" in sys.argv
    limits = [int(x, 16) for x in sys.argv[2:] if x != "-v"]
    low, high = (limits + [limits[0]])[:2] if limits else (0, 0xFFFF)
    original = mz.parse((turbo.ROOT / "build/1-095.EXE").read_bytes())
    try:
        module, segments = turbo.compile_units(original, turbo.ROOT / ".cache/tp7/tp")
    except turbo.CompileError as error:
        raise SystemExit(str(error))
    start, length = next(v for k, v in segments.items() if k.upper() == unit)
    segment = turbo.ALL[unit][0]
    code = turbo.original_code(original)[segment]
    names = {analyze.address(r[0])[1]: r[1] for r in datatypes.table("config/symbols.tsv") if analyze.address(r[0])[0] == segment}
    table = (turbo.WORK / "KEEP.MAP").read_text(errors="replace")
    found = routines((turbo.WORK / f"{unit}.PAS").read_text(encoding="latin-1"), table, unit)
    ours = {s: a for a, _, s in found}
    far = {(v[0] // 16): k.upper() for k, v in segments.items()}
    units = {v[0]: k for k, v in turbo.ALL.items()} | {v: k.upper() for k, v in turbo.RUN_TIME.items()}

    def old_target(i):
        if i.mnemonic == "call":
            return i.op_str if "[" in i.op_str else f"{int(i.op_str, 16):04X}"
        s, o = i.bytes[3] + 256 * i.bytes[4], i.bytes[1] + 256 * i.bytes[2]
        return f"{units.get(s, hex(s))}" + (f":{o:04X}" if s not in turbo.RUN_TIME.values() else "")

    def new_target(i):
        if i.mnemonic == "call":
            t = int(i.op_str, 16) if "[" not in i.op_str else None
            return i.op_str if t is None else f"{ours[t] or 0:04X}" if t in ours else "?"
        s, o = i.bytes[3] + 256 * i.bytes[4], i.bytes[1] + 256 * i.bytes[2]
        return f"{far.get(s, hex(s))}" + (f":{o:04X}" if far.get(s) in turbo.ALL else "")
    new = module.image[start:start + length]
    same, listed = 0, []
    order = sorted(names)
    seen = {a for a, _, _ in found}
    for address, name, at in sorted(found, key=lambda x: (x[0] is None, x[0])):
        if address is None or address not in names:
            listed.append(f"== {name}: no address ({address})")
            continue
        end = next((a for a in order if a > address), 0xFFFF)
        a = [i for i in code if address <= i.address < end]
        b = body(new, at) if at is not None else []
        x, y = [shape(i, old_target) for i in a], [shape(i, new_target) for i in b]
        places, stack = [], {}
        for tag, i, j, k, l in difflib.SequenceMatcher(None, x, y, autojunk=False).get_opcodes():
            if tag != "equal":
                places.append((i, j, k, l))
                continue
            for p, q in zip(a[i:j], b[k:l]):
                one, two = (re.findall(r"\[bp(?: \+ \w\w)? ([+-] \w+)\]", z.op_str) or ([z.op_str] if z.mnemonic == "enter" else []) for z in (p, q))
                if one != two:
                    stack.setdefault(two[0], set()).add(one[0])
        if not places and not stack:
            same += 1
            continue
        if not low <= address <= high:
            continue
        listed.append(f"== {address:04X} {names[address]} ({name}): {len(places)} places"
                      + ("; stack " + ", ".join(f"{k} is {'/'.join(sorted(v))}" for k, v in stack.items()) if stack else ""))
        if shown:
            for i, j, k, l in places:
                for n in range(max(j - i, l - k)):
                    left = f"{a[i + n].address:04X} {a[i + n].mnemonic} {a[i + n].op_str}" if i + n < j else ""
                    right = f"{b[k + n].mnemonic} {b[k + n].op_str}" if k + n < l else ""
                    left, right = (re.sub(r"(?<=[a-z] )ptr ", "", z) for z in (left, right))
                    print_line = f"{left:46}| {right}".rstrip()
                    listed.append("   " + print_line)
                listed.append("   -")
    print(f"{unit}: {length} bytes; {same} of {len(names)} routines have the original's instructions and stack")
    missing = [f"{a:04X} {names[a]}" for a in order if a not in seen]
    if missing:
        print("not in the source: " + ", ".join(missing))
    print("\n".join(listed))


if __name__ == "__main__":
    main()
