"""Original against recovered: the compiled Pascal routines of the mixed build.

    python3 tools/differential.py ORIGINAL.EXE [--unit 1994] [--rounds N] [--save SAVE1.1-0 --league ENGL-94.DAT]

ORIGINAL is the owner's 1-095.EXE or build/1-095.EXE, which has the same program image. The
recovered routines run from the mixed build, compiled and at other addresses. Before every call
both programs stand in the same world (tools/world.py); after it these must be equal: the result, SP,
BP, DS, SS and DF; the whole data segment, the heap with the screen pages, the interrupt vectors and
the BIOS clock; the ports used and the polls for a key, in order. Equal random seeds mean equally many draws.

The units are compared one after the other. Replaced by the harness for unit 1994: reading a key returns at once,
and the timer interrupt is one step of the delay at each poll for a key. For unit 231A: keyboard, clock, display BIOS,
printer and DOS files are scripted (tools/devices.py), everything asked of them is compared in order with the bytes
passed, and the display at each poll for a key; after a Halt the registers are not compared. Exempt: the address of the timer handler itself, which each program has its own.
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
import devices  # noqa: E402
import emu  # noqa: E402
import helper_cases  # noqa: E402
import match_cases  # noqa: E402
import mz  # noqa: E402
import savefile  # noqa: E402
import studio_cases  # noqa: E402
import unpack  # noqa: E402
import world as worlds  # noqa: E402

UNITS = {0x1994: (0x1BD0, match_cases), 0x231A: (0x1300, helper_cases)}     # segment: (size, its cases)
# Instructions no call of the game can reach. A run that reaches one, or misses another, fails.
UNREACHABLE = {0x231A: {
    0x0820: "follows StopProgram, which ends the program", 0x0821: "follows StopProgram",
    0x08C7: "an empty range of rows; the one caller of PrintScreen passes 1..24",
    0x11D6: "follows Halt",
    0x129A: "a file name longer than 80; the two callers of LoadFile pass constants"}}
KEY_PRESSED, READ_ANY_KEY = (0x24AC, 0x0C58), (0x24AC, 0x0C17)
MASK = {"byte": (0xFF, 0), "word": (0xFFFF, 0), "long": (0xFFFF, 0xFFFF), None: (0, 0)}
NOISE = random.Random(4).randbytes(emu.STACK_TOP)
VECTORS = b"".join(struct.pack("<2H", 0x1234 + 5 * n, 0xF000 + n) for n in range(256))


def original_symbols():
    """Names and labels of the original's addresses, as the linker's map gives them for a build."""
    out = {name: analyze.address(a) for a, name, *_ in datatypes.table("config/symbols.tsv")}
    out["DATA_BASE"] = (0x2854, 0)
    out["KeyPressed"], out["ReadAnyKey"] = KEY_PRESSED, READ_ANY_KEY
    return out


def built_symbols(path):
    out = emu.symbols(path)
    out["KeyPressed"], out["ReadAnyKey"] = out["STUDIO_0C58"], out["STUDIO_0C17"]
    return out


def stage(module, symbols):
    s = worlds.Stage(module, symbols)
    devices.attach(s, symbols, PAGE, LAST_KEY)

    def tick(machine):
        if s.devices is not None:
            s.devices.key_pressed(machine, PAGE)
            return
        s.polls += 1
        delay = machine.peek(DELAY)
        if delay:
            machine.poke(DELAY, delay - 1)
    s.machine.on_entry(*symbols["KeyPressed"], tick)
    s.machine.on_entry(*symbols["ReadKey"], lambda m: s.devices is None and (s.stubs.append("ReadKey"), m.return_far()))
    return s


def variable(name):
    return next(i.offset for i in datatypes.DataMap(0x2854).items.values() if i.name == name)


DELAY, PAGE, LAST_KEY = variable("MatchDelay"), variable("VisiblePage"), variable("LastKey")


def run(s, world, case):
    name, args, pokes, options = case
    vectors = bytearray(VECTORS.ljust(0x500, b"\0"))
    struct.pack_into("<I", vectors, 0x46C, options.get("ticks", 0x12345))
    s.reset(world, pokes, bytes(vectors))
    pool = world.blocks["PlayerNamePool"][0]
    far = lambda space, at: (s.machine.ds, at) if space == "ds" else (pool, at - 16 * (pool - worlds.HEAP))
    words = [w for a in args for w in (far(*a) if isinstance(a, tuple) else (a,))]
    script = options.get("devices")
    s.devices = None if script is None else devices.Devices(**script)
    interrupt = options.get("interrupt", False)
    s.uc.mem_write(16 * s.machine.ss, NOISE)            # no routine may lean on what an earlier call left there
    try:
        r = s.machine.call(*s.at[name], *words, limit=60_000_000, interrupt=interrupt,
                           flags=0x602 if options.get("df") else 0x202)
    except (RuntimeError, emu.UcError) as error:
        return dict(crashed=str(error))
    low, high = MASK[options.get("result")]
    out = {k: r[k] for k in ("sp", "bp", "ds", "ss", "df")}
    out.update(ax=r["ax"] & low, dx=r["dx"] & high, kept=r["kept"] if interrupt else None, **s.state(world))
    if r["stopped"]:                    # Halt was reached at any depth of the stack
        out = dict(ended=True, **s.state(world))
    out["events"] = s.devices.log if s.devices else None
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
        elif key == "events":
            pairs = zip(a[key] + [("nothing more",)], b[key] + [("nothing more",)])
            n, (x, y) = next((n, p) for n, p in enumerate(pairs) if p[0] != p[1])
            out[key] = dict(number=n, original=str(x)[:60], recovered=str(y)[:60])
        else:
            out[key] = dict(original=a[key], recovered=b[key])
    return out


def compare_unit(unit, old, new, world, rounds, seed=95):
    """(calls by routine, first mismatch or None)"""
    calls = Counter()
    for case in UNITS[unit][1].cases(world, random.Random(seed), rounds):
        results = [run(s, world, case) for s in (old, new)]
        calls[case[0]] += 1
        if "crashed" in results[0]:
            raise SystemExit(f"This case crashes the original: {case[0]} {case[1]} {case[3]}: {results[0]['crashed']}")
        if set(results[0]) == set(results[1]):
            found = difference(world, *results)
        else:
            found = dict(outcome=[r.get("crashed") or ("halted" if "ended" in r else "returned") for r in results])
        if found:
            return calls, dict(routine=case[0], call=sum(calls.values()), arguments=case[1], difference=found)
    return calls, None


def watch(s, unit):
    """The set that collects the offsets of an original unit's instructions as they run."""
    seen, base = set(), 16 * (emu.LOAD_SEGMENT + unit)
    s.uc.hook_add(emu.UC_HOOK_CODE, lambda u, a, n, d: seen.add(a - base), None, base, base + UNITS[unit][0] - 1)
    return seen


def missed(module, unit, seen):
    """Instructions of a unit that never ran, as (offset, text)."""
    from x86text import render
    p = analyze.Program(module).run([(analyze.address(r[0]), r[1]) for r in datatypes.table("config/roots.tsv")])
    all_ = {o: i for (s, o), i in p.ins.items() if s == unit}
    return len(all_), [(o, render(i)) for o, i in sorted(all_.items()) if o not in seen]


def load(path):
    data = Path(path).read_bytes()
    return unpack.recover(data) if data[28:32] == b"LZ91" else mz.parse(data)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("--built", type=Path, default=ROOT / "build/1-095-mixed.EXE")
    ap.add_argument("--unit", type=lambda x: int(x, 16), choices=sorted(UNITS), help="only this unit")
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
    units = [a.unit] if a.unit else sorted(UNITS)
    seen = {unit: watch(old, unit) for unit in units}
    world = worlds.World(0x2854)
    sources = [("random world", world, a.rounds)]
    if a.save and a.league and a.save.exists():
        real = worlds.World(0x2854, seed=1)
        real.load(savefile.blocks(analyze.load_program(a.original)), a.save.read_bytes(), a.league.read_bytes())
        sources.append(("the owner's save", real, a.rounds))
    gaps = 0
    for unit in units:
        for label, w, rounds in sources:
            calls, bad = compare_unit(unit, old, new, w, rounds)
            if bad:
                raise SystemExit(f"FIRST MISMATCH in the {label}: {bad}")
            print(f"EQUAL: {sum(calls.values())} calls of {len(calls)} routines of unit {unit:04X}, {label}")
        total, rest = missed(module, unit, seen[unit])
        known = UNREACHABLE.get(unit, {})
        gaps += {o for o, _ in rest} != set(known)
        print(f"COVERAGE: {total - len(rest)} of {total} instructions of the original unit {unit:04X} ran")
        for o, text in rest:
            print(f"  not reached {unit:04X}:{o:04X} {text}: {known.get(o, 'A GAP IN THE CASES')}")
        for o in known.keys() - {o for o, _ in rest}:
            print(f"  {unit:04X}:{o:04X} ran, although it is listed as unreachable")
    if gaps:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
