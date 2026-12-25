"""Original against recovered: the compiled Pascal routines of the mixed build.

    python3 tools/differential.py ORIGINAL.EXE [--unit 1994] [--rounds N] [--save SAVE1.1-0 --league ENGL-94.DAT]

ORIGINAL is the owner's 1-095.EXE or build/1-095.EXE, which has the same program image. The
recovered routines run from the mixed build, compiled and at other addresses. Before every call
both programs stand in the same world (tools/world.py); after it these must be equal: the result, SP,
BP, DS, SS and DF; the whole data segment, the heap with the screen pages, the interrupt vectors and
the BIOS clock; the ports used and the polls for a key, in order. Equal random seeds mean equally many draws.

Large units are shared out to several processes. Replaced by the harness for unit 1994: reading a key returns at once,
and the timer interrupt is one step of the delay at each poll for a key. For unit 231A: keyboard, clock, display BIOS,
printer and DOS files are scripted (tools/devices.py), everything asked of them is compared in order with the bytes
passed, and the display at each poll for a key; after a Halt the registers are not compared. Exempt: the addresses of the interrupt handlers and the exit
procedure, which each program has its own.
"""
import argparse
import multiprocessing
import random
import struct
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import career_cases  # noqa: E402
import compet_cases  # noqa: E402
import datatypes  # noqa: E402
import devices  # noqa: E402
import emu  # noqa: E402
import finance_cases  # noqa: E402
import helper_cases  # noqa: E402
import library_cases  # noqa: E402
import match_cases  # noqa: E402
import matchday_cases  # noqa: E402
import mz  # noqa: E402
import runtime_cases  # noqa: E402
import savefile  # noqa: E402
import start_cases  # noqa: E402
import season_cases  # noqa: E402
import stubs  # noqa: E402
import studio_cases  # noqa: E402
import unpack  # noqa: E402
import world as worlds  # noqa: E402

RUN_TIME = 0x26B9        # Borland's Dos and Crt are compared with it; no coverage: the game uses little of the three
UNITS = {0x0000: (0x50, start_cases), 0x2306: (0x10, start_cases), 0x2307: (0x130, start_cases), 0x0005: (0x1E90, career_cases), 0x01EE: (0x4F60, season_cases), 0x06E4: (0x3D10, finance_cases), 0x0AB5: (0xEDF0, matchday_cases), 0x1994: (0x1BD0, match_cases), 0x1B51: (0x7B50, compet_cases), 0x231A: (0x1300, helper_cases), 0x24AC: (0x1FC0, library_cases), RUN_TIME: (0x19B0, runtime_cases)}     # segment: (size, its cases)
# Instructions no call of the game can reach. A run that reaches one, or misses another, fails.
UNREACHABLE = {0x0005: {
    0x0018: "a new name longer than 12; the one caller passes an empty one",
    **dict.fromkeys((0x0067, 0x006A, 0x006B, 0x006C, 0x006F, 0x0070, 0x0071, 0x0073, 0x0078), "row 0; the one caller passes 23"),
    **dict.fromkeys((0x00FF, 0x0102, 0x0105, 0x0109, 0x010B), "a nation given; the one caller passes 0"),
    0x0355: "the first week behind the last one of its page", 0x087C: "behind a constant False", 0x0881: "behind a constant False",
    0x08FD: "a flag that is never set", 0x0902: "a flag that is never set", 0x0904: "a flag that is never set",
    0x0C66: "the first line behind the last one of its page", 0x0C88: "a line number above 65535",
    0x14F8: "a file name longer than 12; its parts have 8, 1 and 2 characters"}, 0x06E4: {
    0x010B: "the high word of a counter up to 20", 0x069D: "no managers", 0x260A: "no managers",
    0x33AB: "the squad he just joined is empty", 0x3A3E: "a count of 0, tested before"}, 0x01EE: {
    0x1851: "behind the jump out of the loop", **dict.fromkeys((0x1A03, 0x1EC1, 0x3B76, 0x40B4, 0x40CD, 0x4318, 0x4331), "an empty range between constants"),
    0x3A85: "no managers"}, 0x0AB5: {
    **dict.fromkeys((0x041E, 0x0A03), "a comment without a text"), **dict.fromkeys((0x06EA, 0x0B5E), "no comment yet; the kick-off is one"),
    **dict.fromkeys((0x070C, 0x0711), "the end mark before the last comment"), 0x09DE: "the end mark; the callers look first",
    **dict.fromkeys((0x1487, 0x1782, 0x239E, 0x253E, 0x3196, 0x82A8), "an empty range between constants"), 0x2A32: "he passes to himself, but not along the pitch",
    0x40D3: "his opponent is a goalkeeper; the one caller has tested it", **dict.fromkeys((0x382A, 0x498F, 0xC297), "follows a jump"),
    **dict.fromkeys((0x43A5, 0x43A8, 0x43AA, 0x43AD, 0x43B1, 0x43B2, 0x43B3, 0x43B4, 0x43B7, 0x43B9, 0x43BB, 0x43BC, 0x43BF, 0x43C0, 0x43C3, 0x43C4, 0x43C6), "a high ball; OwnerClears has dealt with it"),
    0x4A02: "a sum of two words is negative", **dict.fromkeys((0x4DC4, 0x4DC6, 0x4DC7, 0x4DC8, 0x4DC9, 0x4DCC), "his own ball; the one caller has tested it"),
    **dict.fromkeys((0x5979, 0x597C, 0x597D, 0x597F, 0x5983, 0x5985, 0xB86A, 0xB86C, 0xB86F), "ten men who cannot play; the match would hang at 1D3A"),
    0x6146: "a twelfth player", 0x6322: "he left the pitch before; nobody does twice",
    **dict.fromkeys((0x8E55, 0x8E58, 0x8E5C, 0x8E5E), "behind a constant False"), **dict.fromkeys((0x9D2C, 0x9E0E), "14 players or fewer; tested before"),
    0xA8B4: "no bench; it ends at 14 or 20", **dict.fromkeys((0xB13D, 0xB13F, 0xB142, 0xB146, 0xB147, 0xB148, 0xB14D), "a goalkeeper or sweeper; the line is not offered to them"),
    0xD98F: "no chances; the callers pass 3 to 11", 0xDE4C: "more than 15 goals; there are at most 11 chances"}, 0x1B51: {
    0x006B: "a file name longer than 20; it has 11 characters", 0x02BF: "a pattern longer than 12; it is a constant", 0x0557: "a pattern longer than 12; it is a constant",
    0x03DF: "follows Halt", 0x061F: "follows Halt", 0x0649: "the first line behind the last one of its page", 0x42D6: "the first line behind the last one of its page",
    0x2D3F: "no club; the one caller has tested it", 0x4BC3: "a sixteenth of at most 256 above 16", 0x5670: "a squad of none; SquadLimits has no zero",
    0x6E36: "a text longer than 80", 0x75DC: "an empty range between constants", 0x75F5: "an empty range"}, 0x24AC: {
    0x06EE: "follows Halt", 0x06EF: "follows Halt",
    **dict.fromkeys((0x1958, 0x195A, 0x195D, 0x1960, 0x1961, 0x1962, 0x1967), "the library's timer is never started"),
    **dict.fromkeys((0x1E00, 0x1E03, 0x1E04, 0x1E05, 0x1E06), "no 386; the emulator has one")}, 0x231A: {
    0x0820: "follows StopProgram, which ends the program", 0x0821: "follows StopProgram",
    0x08C7: "an empty range of rows; the one caller of PrintScreen passes 1..24",
    0x11D6: "follows Halt",
    0x129A: "a file name longer than 80; the two callers of LoadFile pass constants"}}
MASK = {"byte": (0xFF, 0), "word": (0xFFFF, 0), "long": (0xFFFF, 0xFFFF), None: (0, 0)}
NOISE = random.Random(4).randbytes(emu.STACK_TOP)
VECTORS = b"".join(struct.pack("<2H", 0x1234 + 5 * n, 0xF000 + n) for n in range(256))


def original_symbols():
    """Names and labels of the original's addresses, as the linker's map gives them for a build."""
    out = {name: analyze.address(a) for a, name, *_ in datatypes.table("config/symbols.tsv")}
    out["DATA_BASE"] = (0x2854, 0)
    return out


def built_symbols(path):
    return emu.symbols(path)


def stage(module, symbols):
    s = worlds.Stage(module, symbols)
    devices.attach(s, symbols, PAGE, LAST_KEY)
    names = {n for _, m in UNITS.values() for n in getattr(m, "STUBS", {})}
    stubs.attach(s, symbols, sorted(names), worlds.HEAP, LAST_KEY)

    def tick(machine):
        if s.devices is not None and not s.devices.keyboard:
            s.devices.real_poll(machine, PENDING_KEY)
        elif s.devices is not None:
            s.devices.key_pressed(machine, PAGE)
        else:
            s.polls += 1
        delay = machine.peek(DELAY)
        if delay:
            machine.poke(DELAY, delay - 1)
    s.machine.on_entry(*symbols["KeyPressed"], tick)
    s.machine.on_entry(*symbols["ReadKey"], lambda m: s.devices is None and (s.stubs.append("ReadKey"), m.return_far()))
    return s


def variable(name):
    return next(i.offset for i in datatypes.DataMap(0x2854).items.values() if i.name == name)


DELAY, PAGE, LAST_KEY, PENDING_KEY = variable("MatchDelay"), variable("VisiblePage"), variable("LastKey"), variable("PendingKey")


# Where the address of a handler ends up; each program has its own.
HANDLERS = (("TimerTick", "low", 0x70), ("StudioTick", "low", 0x70), ("KeyboardTick", "low", 0x24), ("StudioExit", "data", variable("ExitProc")))
# Borland's units note these for themselves and nothing of the game reads them: the list of free blocks, text files,
# Crt's variables for Delay, keyboard, snow and modes. Our own run-time has no such things.
BORLANDS_OWN = [(variable(n), size) for n, size in (("FreeList", 4), ("HeapRequest", 2), ("InputFile", 256), ("OutputFile", 256), ("CheckBreak", 6), ("DelayCount", 7))]
SEED_POINTER = variable("StudioSeedPtr")      # set to the program's own RandSeed by Studio_Init


def run(s, world, case):
    name, args, pokes, options = case
    vectors = bytearray(VECTORS.ljust(0x500, b"\0"))
    struct.pack_into("<I", vectors, 0x46C, options.get("ticks", 0x12345))
    vectors[0x449:0x449 + len(options.get("bios", b""))] = options.get("bios", b"")      # the BIOS's data of the display
    s.reset(world, pokes, bytes(vectors))
    far = lambda space, at: (s.machine.ds, at) if space == "ds" else (worlds.HEAP + at // 16, at % 16)
    words = [w for a in args for w in (far(*a) if isinstance(a, tuple) else (a,))]
    script = options.get("devices")
    s.devices = None if script is None else devices.Devices(**script)
    s.stubbed, s.answers = options.get("stubs", {}), random.Random(options.get("answers"))
    interrupt = options.get("interrupt", False)
    s.machine.inputs = options.get("inputs", {})
    s.uc.mem_write(16 * s.machine.ss, NOISE)            # no routine may lean on what an earlier call left there
    forgets = options.get("forgets")                    # an address that never holds what is written to it
    if forgets:
        s.uc.ctl_flush_tb()                             # blocks translated before know nothing of the hook
    if options.get("ticking"):                          # the clock's tick goes on each time it is read
        s.uc.ctl_flush_tb()
        ticking = s.uc.hook_add(emu.UC_HOOK_MEM_READ, lambda uc, *_: uc.mem_write(0x46C, bytes([(uc.mem_read(0x46C, 1)[0] + 1) & 0xFF])), None, 0x46C, 0x46C)
    hook = forgets and s.uc.hook_add(emu.UC_HOOK_MEM_READ, lambda uc, *_: uc.mem_write(forgets, b"\0"), None, forgets, forgets)
    try:
        r = s.machine.call(*s.at[name], *words, interrupt=interrupt,
                           flags=0x602 if options.get("df") else 0x202, limit=options.get("limit", emu.LIMIT))
    except (RuntimeError, emu.UcError) as error:
        s.damaged()
        return dict(crashed=str(error))
    finally:
        if options.get("ticking"):
            s.uc.hook_del(ticking)
            s.uc.ctl_flush_tb()
        if hook:
            s.uc.hook_del(hook)
            s.uc.ctl_flush_tb()
    if s.damaged():
        return dict(crashed="It wrote over its own code")
    low, high = MASK[options.get("result")]
    out = {k: r[k] for k in ("sp", "bp", "ds", "ss", "df")}
    out.update(ax=r["ax"] & low, dx=r["dx"] & high, kept=r["kept"] if interrupt else None, **s.state(world))
    if r["stopped"]:                    # Halt was reached at any depth of the stack
        out = dict(ended=True, **s.state(world))
    for at, size in BORLANDS_OWN:
        out["data"] = out["data"][:at] + bytes(size) + out["data"][at + size:]
    out["events"] = s.devices.log if s.devices else None
    for handler, part, at in HANDLERS:
        seg, off = s.at[handler]
        if out[part][at:at + 4] == struct.pack("<2H", off, emu.LOAD_SEGMENT + seg):
            out[part] = out[part][:at] + b"%-4s" % handler[:4].encode() + out[part][at + 4:]
    if options.get("ticking"):          # Crt waits for the clock and takes INT 1Bh, which cannot happen under the game's keyboard handler
        out["low"] = out["low"][:0x6C] + bytes(4) + out["low"][0x70:0x46C] + bytes(4) + out["low"][0x470:]
    if out["data"][SEED_POINTER:SEED_POINTER + 4] == struct.pack("<2H", 0xA51C, s.machine.ds):
        out["data"] = out["data"][:SEED_POINTER] + b"seed" + out["data"][SEED_POINTER + 4:]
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


def compare_unit(unit, old, new, world, rounds, seed=95, part=0, parts=1):
    """(calls by routine, first mismatch or None). Of all cases, those whose number leaves `part` when divided by `parts`."""
    calls = Counter()
    table = stubs.make(getattr(UNITS[unit][1], "STUBS", {}))
    for number, case in enumerate(UNITS[unit][1].cases(world, random.Random(seed), rounds)):
        if number % parts != part:
            continue
        if case[3].get("stubs") is True:
            case[3]["stubs"] = table
        results = [run(s, world, case) for s in (old, new)]
        calls[case[0]] += 1
        if "crashed" in results[0]:
            raise SystemExit(f"This case crashes the original: {case[0]} {case[1]} {case[3]}: {results[0]['crashed']}")
        if set(results[0]) == set(results[1]):
            found = difference(world, *results)
        else:
            found = dict(outcome=[r.get("crashed") or ("halted" if "ended" in r else "returned") for r in results])
        if found:
            return calls, dict(routine=case[0], call=number + 1, arguments=case[1], difference=found)
    return calls, None


def watch(s, unit):
    """The set that collects the basic blocks of an original unit as they run, as (offset, length)."""
    seen, base = set(), 16 * (emu.LOAD_SEGMENT + unit)
    s.uc.hook_add(emu.UC_HOOK_BLOCK, lambda u, a, n, d: seen.add((a - base, n)), None, base, base + UNITS[unit][0] - 1)
    return seen


def missed(module, unit, seen):
    """Instructions of a unit that never ran, as (offset, text)."""
    from x86text import render
    p = analyze.Program(module).run([(analyze.address(r[0]), r[1]) for r in datatypes.table("config/roots.tsv")])
    all_ = {o: i for (s, o), i in p.ins.items() if s == unit}
    seen = {o for start, n in seen for o in range(start, start + n)}
    return len(all_), [(o, render(i)) for o, i in sorted(all_.items()) if o not in seen]


def load(path):
    data = Path(path).read_bytes()
    return unpack.recover(data) if data[28:32] == b"LZ91" else mz.parse(data)


PARTS = {0x0AB5: 8, 0x1B51: 4, 0x01EE: 3, 0x06E4: 2, 0x1994: 2, 0x231A: 2, 0x24AC: 2}         # processes a large unit's calls are shared out to


ROUNDS_ON_THE_SAVE = {0x0AB5: 5}           # whole matches take long; the random world has them all


def compare_part(job):
    """One process's share: (calls by routine, first mismatch or None, basic blocks of the original that ran)."""
    a, unit, source, part, parts = job
    module, built = load(a.original), a.built
    old, new = stage(module, original_symbols()), stage(mz.parse(built.read_bytes()), built_symbols(built.with_suffix(".map")))
    seen = watch(old, unit)
    world = worlds.World(0x2854)
    if source != "random world":
        world = worlds.World(0x2854, seed=1)
        world.load(savefile.blocks(analyze.load_program(a.original)), a.save.read_bytes(), a.league.read_bytes())
        a.rounds = min(a.rounds, ROUNDS_ON_THE_SAVE.get(unit, a.rounds))
    try:
        calls, bad = compare_unit(unit, old, new, world, a.rounds, part=part, parts=parts)
    except SystemExit as error:
        calls, bad = Counter(), dict(crash=str(error))
    return calls, bad, seen


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("--built", type=Path, default=ROOT / "build/1-095-mixed.EXE")
    ap.add_argument("--unit", type=lambda x: int(x, 16), choices=sorted(UNITS), help="only this unit")
    ap.add_argument("--quick", action="store_true", help="only this unit's calls in the random world, no coverage")
    ap.add_argument("--rounds", type=int, default=25)
    ap.add_argument("--save", type=Path)
    ap.add_argument("--league", type=Path)
    a = ap.parse_args()
    module, built, at = load(a.original), mz.parse(a.built.read_bytes()), built_symbols(a.built.with_suffix(".map"))
    home = original_symbols()
    calls, bad = studio_cases.compare(emu.Machine(module, 0x2854), emu.Machine(built, at["DATA_BASE"][0]), home, at)
    if bad:
        raise SystemExit(f"FIRST MISMATCH {bad}")
    if a.quick:
        if a.unit == RUN_TIME:
            calls, bad = runtime_cases.compare(module, built, home, at)
            if bad:
                raise SystemExit(f"FIRST MISMATCH {bad}")
        calls, bad = compare_unit(a.unit, stage(module, home), stage(built, at), worlds.World(0x2854), a.rounds)
        raise SystemExit(f"FIRST MISMATCH {bad}" if bad else 0)
    print(f"EQUAL: {calls} calls of the studio library's random numbers")
    if a.unit in (None, RUN_TIME):
        calls, bad = runtime_cases.compare(module, built, home, at)
        if bad:
            raise SystemExit(f"FIRST MISMATCH {bad}")
        print(f"EQUAL: {calls} calls of the run-time's division, notes, start, end and handlers")
    sources = ["random world"]
    if a.save and a.league and a.save.exists():
        sources.append("the owner's save")
    units = sorted(UNITS) if a.unit is None else [a.unit]
    jobs = [(a, unit, source, part, PARTS.get(unit, 1)) for unit in units for source in sources for part in range(PARTS.get(unit, 1))]
    jobs.sort(key=lambda job: -UNITS[job[1]][0] // job[4])
    with multiprocessing.Pool() as pool:
        results = dict(zip([job[1:4] for job in jobs], pool.map(compare_part, jobs, chunksize=1)))
    failed = False
    for unit in units:
        seen = set()
        for source in sources:
            parts = [results[unit, source, part] for part in range(PARTS.get(unit, 1))]
            calls = Counter()
            for by_routine, bad, ran in parts:
                calls.update(by_routine)
                seen |= ran
            bad = min((bad for _, bad, _ in parts if bad), key=lambda b: b.get("call", 0), default=None)
            if bad:
                print(f"FIRST MISMATCH in {source}, unit {unit:04X}: {bad}")
                failed = True
            else:
                print(f"EQUAL: {sum(calls.values())} calls of {len(calls)} routines of unit {unit:04X}, {source}")
        if unit == RUN_TIME:
            continue
        total, rest = missed(module, unit, seen)
        known = UNREACHABLE.get(unit, {})
        failed |= {o for o, _ in rest} != set(known)
        print(f"COVERAGE: {total - len(rest)} of {total} instructions of the original unit {unit:04X} ran")
        for o, text in rest:
            print(f"  not reached {unit:04X}:{o:04X} {text}: {known.get(o, 'A GAP IN THE CASES')}")
        for o in known.keys() - {o for o, _ in rest}:
            print(f"  {unit:04X}:{o:04X} ran, although it is listed as unreachable")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
