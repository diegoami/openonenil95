"""Test calls for our own run-time (src/pas/runtime.pas, src/asm/interrupts.asm) against Borland's units 26A8 and 26B9.

cases(): the routines both programs have as far routines with the same arguments, in the worlds of the other units.
compare(): what those worlds cannot hold: division, the notes, the start, the end and the interrupt handlers.
Only what the game can ask for is compared. See helper_cases.py for the keys.
"""
import random
import struct

import emu
from unicorn import x86_const as X


def output(data, poke):
    """Borland's Output as Crt leaves it in the original: a buffer behind the record, routines of 244A, the display itself."""
    record, crt = data["OutputFile"], emu.LOAD_SEGMENT + 0x244A
    return [("data", record, struct.pack("<16H", 0, 0xD7B2, 128, 0, 0, 0, record + 128, emu.LOAD_SEGMENT + 0x2854, 0x367, crt, 0x44C, crt, 0x44C, crt, 0x47D, crt)),
            poke(1, "DirectVideo"), poke(0, "CheckSnow"), poke(0, "InOutRes"), poke(0, "WindowLeft"), poke(0, "WindowTop"), poke(79, "WindowRight"), poke(24, "WindowBottom")]


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    base = lambda name: 16 * (world.blocks[name][0] - worlds.HEAP)
    BUFFER, OTHER, FREE = base("PlayerNamePool"), base("PlayerNamePool") + 0x400, base("PlayerNamePool") + 0x2000
    PAGE = base("VisiblePage")
    heap = lambda at: ("heap", at)
    raw = lambda at, value: ("heap", at, value)

    def poke(value, name):
        space, at, kind = world.where(name)
        return space, at, world.pack(kind, value)

    def text(value, at=BUFFER):
        return raw(at, bytes([len(value)]) + value)

    def words(most=80, letters=b"ab. :\\Zz{`\xe1"):
        return bytes(rng.choice(letters) for _ in range(rng.choice((0, 1, 2, rng.randrange(most + 1), most))))

    def case(name, args=(), pokes=(), result=None, ticking=False, bios=b"", **more):
        return name, list(args), list(pokes), dict(devices=more, result=result, df=not ticking and rng.random() < 0.3, ticking=ticking, bios=bios)

    index = lambda: rng.choice((-32768, -1, 0, 1, 2, 3, rng.randrange(1, 90), 254, 255, 256, 32767)) & 0xFFFF
    for c in range(256):
        yield case("UpperLetter", (c,), result="byte")
    for n in range(40 * rounds):
        s = words(rng.choice((5, 80, 255)))
        inside = rng.randrange(len(s) + 1)
        part = rng.choice((s[inside:inside + rng.randrange(4)], words(3), s, (s + b"a")[:255], b"aa", b"b"))
        yield case("TextPos", (heap(OTHER), heap(BUFFER)), [text(s), text(part, OTHER)], "word")
        if inside:                      # what follows the end of a text is not searched
            yield case("TextPos", (heap(OTHER), heap(BUFFER)), [raw(BUFFER, bytes([inside]) + s), text(s[inside - 1:inside + 2], OTHER)], "word")
        yield case("CopyString", (heap(OTHER), heap(BUFFER), index(), index()), [text(s)])
        yield case("DeleteText", (heap(BUFFER), index(), index()), [text(s)])
        yield case("InsertText", (heap(OTHER), heap(BUFFER), rng.choice((5, 20, 80, 255)), index()), [text(s), text(part, OTHER)])
        value = rng.choice((0, 9, 10, -1, -10, 2 ** 31 - 1, -2 ** 31, rng.randrange(-2 ** 31, 2 ** 31), rng.randrange(-999, 9999)))
        low, high = struct.unpack("<2H", struct.pack("<i", value))
        yield case("StrLong", (high, low, rng.choice((0, 0, 1, 2, 5, 11, 12, 40, -3 & 0xFFFF)), heap(BUFFER), rng.choice((3, 10, 15, 20, 255))))
    for n in range(4 * rounds):
        line = b"".join(rng.choice((b" ", b"\t", b"  ", b"A", b"BAMI", b"x.y", b"")) for _ in range(rng.randrange(9)))
        prefix = [poke(worlds.HEAP + FREE // 16, "PrefixSeg"), raw(FREE + 0x80, bytes([len(line)]) + line + b"\r")]
        for number in (1, 2, 3, 7):
            yield case("ParameterText", (heap(OTHER), number), prefix)
    for drive in (0, 1, 2, 3, 26):
        for high in (3, 5, 68, 255):
            yield case("GetDir", (drive, heap(BUFFER), high), drive=rng.randrange(26), faults=rng.choice(({}, {}, {0x47: 15})))
    yield case("System_Randomize")
    names = {n: b"" for n in ("A.SAV", "ABCDEFGH.SAV", "X.DAT", "LONGNAME.DAT", "Y.SAV")}
    for pattern in (b"*.SAV", b"*.DAT", b"*.X", b"", b"Q" * 78 + b".Y", b"Q" * 90):
        for left in (b"", b"x" * 13):
            search = [text(pattern), raw(OTHER, bytes(30) + left)]
            yield case("FindFirst", (heap(BUFFER), rng.choice((0, 0x20, 0x3F)), heap(OTHER)), search, files=names)
    for number in (0, 9, 0x1C, 0x24, 255):
        yield case("GetIntVec", (number, heap(BUFFER)))
        yield case("SetIntVec", (number, rng.randrange(65536), rng.randrange(65536)))
    for n in range(4 * rounds):         # every register in and out; the mouse and the printer answer in some
        registers = lambda ax: raw(BUFFER, struct.pack("<10H", ax, *(rng.randrange(65536) for _ in range(9))))
        yield case("MsDos", (heap(BUFFER),), [registers(rng.choice((0x1900, 0x2C00, 0x3500 + rng.randrange(256))))], drive=rng.randrange(26))
        for number, ax in ((0x33, rng.choice((0, 1, 2, 3))), (0x17, 0x200), (0x21, 0x1900), (0x10, 0x0200)):
            yield case("Intr", (number, heap(BUFFER)), [registers(ax)], mouse=[(n, 7, 1)], printer=rng.randrange(256))

    block = worlds.HEAP + FREE // 16
    pointer = struct.Struct("<2H").pack
    for n in range(12 * rounds):
        at, offset = block + rng.randrange(8), rng.choice((0, 8))
        left = rng.choice((0, 1, 2, 0x100, 0xFFF, 0x1000, 0x1001, 0x2000))
        memory = [("data", data["HeapStart"], pointer(0, block)), ("data", data["HeapPtr"], pointer(offset, at)), ("data", data["HeapEnd"], pointer(0, at + left + 1)),
                  ("data", data["FreeList"], pointer(offset, at)), raw(FREE + 16 * (at - block) + offset, bytes(8)),
                  ("data", data["HeapError"], pointer(0, block - 0x100)), raw(FREE - 0x1000, bytes.fromhex("31C0CA0200"))]     # XOR AX,AX / RETF 2
        yield case("MemoryLeft", (), memory, "long")
        most = 16 * left + 16 - offset
        size = rng.choice((0, 1, 7, 8, 9, 15, 16, 17, most, most - 8, rng.randrange(65536)))
        if size <= min(most, 65528):    # above that Borland's rounding wraps round; the largest block is 65,520
            yield case("TakeMemory", (size,), memory, "long")

    plain = [poke(world.blocks["VisiblePage"][0], "SegB800"), poke(world.blocks["WorkPage"][0], "SegB000"), poke(0x40, "Seg0040"), poke(0, "InOutRes")]
    for mode in (0, 1, 2, 3, 4, 7, 0x12, 0x13):            # the start of Crt
        for rows in (0, 24, 27, 49):
            yield case("Crt_Init", (), plain, mode=mode, rows=rows, colour=rng.randrange(256), ticking=True)

    plain += [*output(data, poke), poke(25, "TextRows"), poke(80, "TextColumns"), ("data", data["DisplayPage"], pointer(0, world.blocks["PitchView"][0]))]
    for n in range(8 * rounds):                         # the closing line, from any place of the display on, with wrapping and scrolling
        left, top, right, bottom = rng.choice(((0, 0, 79, 24), (0, 0, 79, 24), (0, 0, 39, 24), (3, 2, 20, 7)))
        row, column, columns = rng.choice((bottom, rng.randint(top, bottom))), rng.choice((right, rng.randint(left, right))), rng.choice((right + 1, 80))
        bios = struct.pack("<BHHHBB17xH", rng.choice((3, 3, 7)), columns, 0, 0, column, row, rng.choice((0x3D4, 0x3B4)))
        line = words(80, b"abc (c)19")
        yield case("LeaveScreen", (), [*plain, ("data", data["Copyright"], bytes([len(line)]) + line), poke(rng.randrange(256), "CrtColour"), poke(left, "WindowLeft"),
                                       poke(top, "WindowTop"), poke(right, "WindowRight"), poke(bottom, "WindowBottom")], bios=bios)


# ---- what needs its own preparation ----

SCRATCH = 0x9000                # a segment for a few instructions
OLD_DIVISION = "5589E5 8B4606 8B5608 8B4E0A 8B5E0C 9A{:04X}{:04X} 5D CA0800"     # arguments to registers, a far call, RETF 8


class Dos:
    """Answers what the start and the end of a program ask, and collects what it writes and its code."""
    def __init__(self, machine):
        self.machine, self.text, self.code = machine, b"", None
        machine.service = self

    def __call__(self, number, ah):
        uc = self.machine.uc
        if number == 0x21 and ah == 6:
            self.text += bytes([uc.reg_read(X.UC_X86_REG_DL)])
        elif number == 0x21 and ah == 0x4C:
            self.code = uc.reg_read(X.UC_X86_REG_AL)
            self.machine.stop()
        return True


def far_code(machine, code):
    machine.uc.mem_write(16 * SCRATCH, code)
    machine.uc.ctl_flush_tb()
    return SCRATCH - emu.LOAD_SEGMENT, 0


def compare(module, built, home, at):
    """(number of calls, first mismatch or None)"""
    old, new = emu.Machine(module, home["DATA_BASE"][0], log_writes=False), emu.Machine(built, at["DATA_BASE"][0], log_writes=False)
    machines, rng, calls = (old, new), random.Random(95), 0
    swap = lambda n: n >> 8 | (n & 0xFF) << 8

    # LongInt division
    seg, off = home["DivideLong"]
    old_division = bytes.fromhex(OLD_DIVISION.format(swap(off), swap(seg + emu.LOAD_SEGMENT)))
    old.poke(home_offset("Test8086"), 2)
    edges = [s * n for n in (1, 2, 3, 9, 10, 100, 255, 256, 1000, 32767, 32768, 65535, 65536, 65537, 10 ** 6, 2 ** 24 + 1, 2 ** 31 - 1) for s in (1, -1)] + [-2 ** 31]
    pairs = [(a, b) for a in edges + [0] for b in edges if (a, b) != (-2 ** 31, -1)]
    any_long = lambda: rng.randrange(-2 ** 31, 2 ** 31) >> rng.randrange(31)
    pairs += [(a, b) for a, b in ((any_long(), any_long()) for _ in range(6000)) if b]
    where = far_code(old, old_division), at["fpc_div_longint"]
    for dividend, divisor in pairs:
        low, high = struct.unpack("<2H", struct.pack("<i", divisor)), struct.unpack("<2H", struct.pack("<i", dividend))
        got = [m.call(*w, low[1], low[0], high[1], high[0]) for m, w in zip(machines, where)]
        calls += 1
        if any(got[0][k] != got[1][k] for k in ("ax", "dx", "sp", "bp", "ds", "ss")):
            return calls, dict(routine="division", dividend=dividend, divisor=divisor, original=got[0], recovered=got[1])

    # the notes: the original's instructions 1994:017C-01CE in a far routine of the same parameters
    unit = 16 * (emu.LOAD_SEGMENT + home["PlayNote"][0])
    formula = bytes.fromhex("5589E5") + bytes(old.uc.mem_read(unit + 0x17C, 0x1CF - 0x17C)) + bytes.fromhex("89EC5DCA0400")
    place = far_code(old, formula)
    for octave in range(16):
        for note in range(12):
            got = old.call(*place, octave, note), new.call(*at["NoteDivisor"], octave, note)
            calls += 1
            if any(got[0][k] != got[1][k] for k in ("ax", "sp", "bp", "ds", "ss")):
                return calls, dict(routine="NoteDivisor", octave=octave, note=note, original=got[0], recovered=got[1])

    # The start: DOS's vectors saved and replaced, variables cleared, the heap behind the stack. The prefix is segment 0 here.
    services = [Dos(m) for m in machines]
    start, end = home_offset("SavedVectors"), 0xFB80
    vectors = b"".join(struct.pack("<2H", 0x1111 + n, 0x9FFF - n) for n in range(256))
    for m in machines:
        m.uc.mem_write(0, vectors)
        m.uc.mem_write(16 * m.ds + 0xA530, b"\xCC" * (end - 0xA530))
    behind = bytes(new.uc.mem_read(16 * new.ds + end, 64))
    for m, names in zip(machines, (home, at)):
        m.call(*names["System_Init"])
        if m.peek(home_offset("HeapEnd")) or m.peek(home_offset("HeapEnd") + 2) != 0x9FFF or m.peek(home_offset("PrefixSeg")):
            return calls, dict(routine="System_Init", heap_end=m.peek(home_offset("HeapEnd") + 2))
        calls += 1
    variables = bytes(new.uc.mem_read(16 * new.ds + 0xA530, start - 0xA530))
    heap = new.peek(home_offset("HeapPtr") + 2) - new.ss, new.peek(home_offset("HeapPtr"))
    if any(variables) or heap != (0x400, 0) or bytes(new.uc.mem_read(16 * new.ds + end, 64)) != behind:
        return calls, dict(routine="System_Init", heap=heap, cleared=not any(variables))
    for number in range(256):
        kept = [bytes(m.uc.mem_read(4 * number, 4)) == vectors[4 * number:4 * number + 4] for m in machines]
        if kept[1] != (kept[0] or number == 0x3F):      # 3Fh is for overlays, which the game does not have
            return calls, dict(routine="System_Init", vector=number)

    # The end, by Halt and by the handlers of INT 0 and INT 23h: message, code, vectors as before.
    system = home["DivideLong"][0]
    # A note too high for a Real ends the program, too; its address is the routine's own.
    ends = [("NoteDivisor", lambda m: m.call(*(far_code(m, formula) if m is old else at["NoteDivisor"]), 16, 3))]
    ends += [("Halt", lambda m, code=code: m.call(*far_code(m, b"\xB8" + struct.pack("<H", code) + b"\x9A" + struct.pack("<2H", home["System_Halt"][1], emu.LOAD_SEGMENT + system))) if m is old
             else m.call(*at["System_Halt"], code)) for code in (0, 1, 255, 256)]
    ends += [(name, lambda m, name=name, o=o: m.call(*((system, o) if m is old else at[name]), interrupt=True))
             for name, o in (("DivideError", 0x010C), ("BreakRequest", 0x0113))]
    for name, run, prefix in [(name, run, prefix) for name, run in ends for prefix in (0x0ABC, 0x0153, 0x5401, 0x3322)]:
        got = []
        for m, service, names in zip(machines, services, (home, at)):
            m.uc.mem_write(0, vectors)
            m.call(*names["System_Init"])
            m.poke(home_offset("ExitProc"), 0, 0)
            m.poke(home_offset("PrefixSeg"), prefix)
            service.text, service.code = b"", None
            run(m)
            text = service.text[:20] if name == "NoteDivisor" else service.text
            got.append((text, service.code, bytes(m.uc.mem_read(0, 1024)) == vectors))
        calls += 1
        if got[0] != got[1] or got[0][1] is None or not got[0][2]:
            return calls, dict(routine=name, original=got[0], recovered=got[1])

    # INT 24h: back to the caller of DOS with carry and the error in AX, its other registers as they were
    for function in (0, 0x0E, 0x38, 0x39, 0x3D, 0x40, 0xFF):
        caller = [0x202, emu.RETURN[0], emu.RETURN[1], 0xE5E5, 0xD5D5, 0xB9B9, 0xD1D1, 0x5151, 0xDDDD, 0xCCCC, 0xBBBB, function << 8 | 0x12]
        got = []
        for m, place in zip(machines, ((system, 0x00DB), at["DeviceError"])):
            r = m.call(*place, *caller, interrupt=True)
            read = lambda n: m.uc.reg_read(getattr(X, f"UC_X86_REG_{n}"))
            got.append([read(n) for n in ("AX", "BX", "CX", "DX", "SI", "DI", "BP", "DS", "ES", "SP")] + [read("EFLAGS") & 1])
        calls += 1
        if got[0] != got[1] or got[0][-1] != 1:
            return calls, dict(routine="DeviceError", function=function, original=got[0], recovered=got[1])
    return calls, None


def home_offset(name):
    import datatypes
    return next(i.offset for i in datatypes.DataMap(0x2854).items.values() if i.name == name)
