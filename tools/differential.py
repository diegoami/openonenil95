"""Original against recovered: the compiled Pascal routines of the mixed build.

    python3 tools/differential.py ORIGINAL.EXE [--rounds N] [--save SAVE1.1-0 --league ENGL-94.DAT]

ORIGINAL is the owner's 1-095.EXE or build/1-095.EXE, which has the same program image. The
recovered routines run from the mixed build, compiled and at other addresses. Before every call
both programs stand in the same world (tools/world.py); after it these must be equal: the result, SP,
BP, DS, SS and DF; the whole data segment, the heap with the screen pages, the interrupt vectors and
the BIOS clock; the ports used and the polls for a key, in order. Equal random seeds mean equally many draws.

Replaced by the harness: reading a key returns at once, and the timer interrupt is one step of the delay at
each poll for a key. Exempt: the address of the timer handler itself, which each program has its own.
"""
import argparse
import random
import struct
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import datatypes  # noqa: E402
import emu  # noqa: E402
import match_cases  # noqa: E402
import mz  # noqa: E402
import savefile  # noqa: E402
import studio_cases  # noqa: E402
import unpack  # noqa: E402
import world as worlds  # noqa: E402

UNIT, UNIT_SIZE = 0x1994, 0x1BD0
KEY_PRESSED, READ_KEY = (0x24AC, 0x0C58), (0x231A, 0x099B)
MASK = {"byte": (0xFF, 0), "word": (0xFFFF, 0), "long": (0xFFFF, 0xFFFF), None: (0, 0)}
VECTORS = b"".join(struct.pack("<2H", 0x1234 + 5 * n, 0xF000 + n) for n in range(256))


def original_symbols():
    """Names and labels of the original's addresses, as the linker's map gives them for a build."""
    out = {name: analyze.address(a) for a, name, *_ in datatypes.table("config/symbols.tsv")}
    out["DATA_BASE"] = (0x2854, 0)
    out["KeyPressed"], out["ReadKey"] = KEY_PRESSED, READ_KEY
    return out


def built_symbols(path):
    out = emu.symbols(path)
    out["KeyPressed"], out["ReadKey"] = out["STUDIO_0C58"], out["HELPERS_099B"]
    return out


def stage(module, symbols):
    s = worlds.Stage(module, symbols)

    def tick(machine):
        s.polls += 1
        delay = machine.peek(DELAY)
        if delay:
            machine.poke(DELAY, delay - 1)
    s.machine.on_entry(*symbols["KeyPressed"], tick)
    s.machine.on_entry(*symbols["ReadKey"], lambda m: (s.stubs.append("ReadKey"), m.return_far()))
    return s


DELAY = next(i.offset for i in datatypes.DataMap(0x2854).items.values() if i.name == "MatchDelay")


def run(s, world, case):
    name, args, pokes, options = case
    vectors = bytearray(VECTORS.ljust(0x500, b"\0"))
    struct.pack_into("<I", vectors, 0x46C, options.get("ticks", 0x12345))
    s.reset(world, pokes, bytes(vectors))
    words = [w for a in args for w in ((s.machine.ds, a[1]) if isinstance(a, tuple) else (a,))]
    interrupt = options.get("interrupt", False)
    r = s.machine.call(*s.at[name], *words, limit=60_000_000, interrupt=interrupt)
    low, high = MASK[options.get("result")]
    out = {k: r[k] for k in ("sp", "bp", "ds", "ss", "df")}
    out.update(ax=r["ax"] & low, dx=r["dx"] & high, kept=r["kept"] if interrupt else None, **s.state(world))
    seg, off = s.at["TimerTick"]
    own = struct.pack("<2H", off, emu.LOAD_SEGMENT + seg)
    if out["low"][0x70:0x74] == own:
        out["low"] = out["low"][:0x70] + b"tick" + out["low"][0x74:]
    return out


def difference(world, a, b):
    """The first differing part in words a person can use."""
    out = {}
    for key in a:
        if a[key] == b[key]:
            continue
        if key in ("data", "heap", "low"):
            at = next(i for i, (x, y) in enumerate(zip(a[key], b[key])) if x != y)
            place = f"{at:05X}"
            if key == "data":
                place = world.map.reference(at, False)[1]
            elif key == "heap":
                place = next(f"{n}+{at - 16 * (s - worlds.HEAP)}" for n, (s, size) in world.blocks.items()
                             if 0 <= at - 16 * (s - worlds.HEAP) < size + 32)
            out[key] = dict(at=place, original=a[key][at], recovered=b[key][at],
                            bytes=sum(x != y for x, y in zip(a[key], b[key])))
        else:
            out[key] = dict(original=a[key], recovered=b[key])
    return out


def compare_match(old, new, world, rounds, seed=95):
    """(calls by routine, first mismatch or None)"""
    calls = Counter()
    for case in match_cases.cases(world, random.Random(seed), rounds):
        results = [run(s, world, case) for s in (old, new)]
        calls[case[0]] += 1
        found = difference(world, *results)
        if found:
            return calls, dict(routine=case[0], call=sum(calls.values()), arguments=case[1], difference=found)
    return calls, None


def watch(s):
    """The set that collects the offsets of the original unit's instructions as they run."""
    seen, base = set(), 16 * (emu.LOAD_SEGMENT + UNIT)
    s.uc.hook_add(emu.UC_HOOK_CODE, lambda u, a, n, d: seen.add(a - base), None, base, base + UNIT_SIZE - 1)
    return seen


def missed(module, seen):
    """Instructions of the unit that never ran, as (offset, text)."""
    from x86text import render
    p = analyze.Program(module).run([(analyze.address(r[0]), r[1]) for r in datatypes.table("config/roots.tsv")])
    unit = {o: i for (s, o), i in p.ins.items() if s == UNIT}
    return len(unit), [(o, render(i)) for o, i in sorted(unit.items()) if o not in seen]


def load(path):
    data = Path(path).read_bytes()
    return unpack.recover(data) if data[28:32] == b"LZ91" else mz.parse(data)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("--built", type=Path, default=ROOT / "build/1-095-mixed.EXE")
    ap.add_argument("--rounds", type=int, default=25)
    ap.add_argument("--save", type=Path)
    ap.add_argument("--league", type=Path)
    a = ap.parse_args()
    module, built, at = load(a.original), mz.parse(a.built.read_bytes()), built_symbols(a.built.with_suffix(".map"))
    home = original_symbols()
    calls, bad = studio_cases.compare(emu.Machine(module, 0x2854), emu.Machine(built, at["DATA_BASE"][0]), home, at)
    if bad:
        raise SystemExit(f"FIRST MISMATCH {bad}")
    print(f"EQUAL: {calls} calls of the studio library's random numbers")
    old, new = stage(module, home), stage(built, at)
    seen = watch(old)
    world = worlds.World(0x2854)
    sources = [("random world", world, a.rounds)]
    if a.save and a.league and a.save.exists():
        real = worlds.World(0x2854, seed=1)
        real.load(savefile.blocks(analyze.load_program(a.original)), a.save.read_bytes(), a.league.read_bytes())
        sources.append(("the owner's save", real, a.rounds))
    for label, w, rounds in sources:
        calls, bad = compare_match(old, new, w, rounds)
        if bad:
            raise SystemExit(f"FIRST MISMATCH in the {label}: {bad}")
        print(f"EQUAL: {sum(calls.values())} calls of {len(calls)} routines of unit 1994, {label}")
    total, rest = missed(module, seen)
    print(f"COVERAGE: {total - len(rest)} of {total} instructions of the original unit ran")
    for o, text in rest:
        print(f"  not reached {UNIT:04X}:{o:04X} {text}")
    if rest:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
