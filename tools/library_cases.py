"""Test calls for the studio library at 24AC. See helper_cases.py for the keys; option "inputs" is what a port answers.

Texts and blocks stand in the names pool, dots of the graphics page in the blocks of the game's records, which this
unit does not use itself. SegA000 and SegB800 point there too, so what is drawn is compared.
"""
import struct

import runtime_cases

ESC, ENTER, UP, DOWN, LEFT, RIGHT = 1, 2, 5, 6, 7, 8
SCANS = (0, 1, 2, 28, 29, 30, 42, 44, 50, 54, 56, 57, 58, 69, 70, 71, 72, 82, 83, 84, 86, 87, 88, 127)


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    segment = lambda name: world.blocks[name][0]
    base = lambda name: 16 * (segment(name) - worlds.HEAP)
    BUFFER, OTHER, FREE = base("PlayerNamePool"), base("PlayerNamePool") + 0x400, base("PlayerNamePool") + 0x2000
    DOTS = worlds.HEAP                                      # a graphics page of 64 KB
    heap = lambda at: ("heap", at)
    ds = lambda name, more=0: ("ds", data[name] + more)

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def text(value, at=BUFFER):
        value = value.encode("latin-1") if isinstance(value, str) else value
        return "heap", at, bytes([len(value)]) + value

    def words(n=None, most=80):
        n = rng.choice((0, 1, 2, 8, 9, rng.randrange(most + 1), most)) if n is None else n
        return bytes(rng.choice(b"abyzAZ`{ .:\\*?09#\xe1") for _ in range(n))

    def raw(at, value):
        return "heap", at, value

    far = lambda at: struct.pack("<2H", at % 16, worlds.HEAP + at // 16)
    plain = [poke(25, "TextRows"), poke(80, "TextColumns"), poke(1921, "BottomLine"), poke(1, "KeepsBottomLine"), poke(1, "ReportsFiles"), poke(0, "IsLowResolution"), poke(1, "ClockRate"),
             poke(segment("StatisticsPage"), "SegB800"), poke(DOTS, "SegA000"), poke(0x40, "Seg0040"), poke(0, "QueuedKeys"), poke(0, "PendingKey"), poke(5, "FileHandle"), poke(0, "DiskError"),
             ("data", data["BiosTicks"], struct.pack("<2H", 0x6C, 0x40)), ("data", data["DisplayPage"], struct.pack("<2H", 0, segment("VisiblePage"))), ("data", data["GraphicsPage"], struct.pack("<2H", 0, DOTS)),
             ("data", data["FontRows"], bytes(4)), ("data", data["SmallFont"], bytes(4)), poke(16, "FontHeight"), poke(bytes(8), "Mouse"), poke(bytes(20), "KeyQueue")]
    fonts = [("data", data["FontRows"], far(base("Players"))), ("data", data["SmallFont"], far(base("Players") + 8000)),
             raw(base("Players") + 8000, bytes(x for _ in range(256) for x in (rng.choice((1, 3, 5, 8, 9)), *rng.randbytes(8))))]
    low = [poke(1, "IsLowResolution"), poke(40, "TextRows"), poke(40, "TextColumns"), poke(24 * 40 + 1, "BottomLine")]
    high = [poke(30, "TextRows"), poke(80, "TextColumns"), poke(16, "FontHeight")]

    def case(name, args=(), pokes=(), result=None, **more):
        """With the scripted keyboard, or keyboard=False the unit's own."""
        extra = {k: more.pop(k) for k in ("ticks", "interrupt", "inputs", "forgets") if k in more}
        keys = [(rng.choice((0, 2)), ord(k) if isinstance(k, str) else k) for k in more.pop("keys", ())]
        return name, list(args), [*plain, *pokes], dict(devices=dict(keys=keys, **more), result=result, df=rng.random() < 0.3, **extra)

    # ---- blocks and texts ----
    screens = [n for n, i in world.by_name.items() if n.startswith("Screen_")]
    for name in screens:
        yield case("UnpackScreen", (heap(base("WorkPage")), ds(name)))
    for n in range(4 * rounds):
        count = rng.choice((1, 2, 3, 17, 80, 255, 256, 999))
        yield case("MoveBytes", (heap(BUFFER + 1000), heap(BUFFER + 1000 + rng.choice((-1000, -2, -1, 0, 1, 2, 7, 1000))), rng.choice((0, count))))
        yield case("SwapBytes", (heap(BUFFER), heap(BUFFER + rng.choice((1, 2, 1000))), count))
        yield case("FillBytes", (heap(BUFFER), rng.choice((0, count)), rng.randrange(65536)))
        yield case("FillWords", (heap(BUFFER), rng.choice((0, count)), rng.randrange(65536)))
        s = text(words())
        yield case("PutText", (heap(BUFFER), heap(OTHER)), [s])
        yield case("PutTextBack", (heap(BUFFER), heap(OTHER + 600)), [s])
        yield case("FillColour", (heap(OTHER), rng.randrange(256), rng.choice((0, 1, 80, 300))))
        yield case("UpperText", (heap(OTHER), heap(BUFFER)), [text(words(most=255))])
        for name in ("PaddedText", "CentredText"):
            yield case(name, (heap(OTHER), heap(BUFFER), rng.choice((0, 1, 40, 79, 80, 81))), [text(words(most=rng.choice((80, 90))))])
        yield case("RepeatedChar", (heap(OTHER), rng.randrange(256), rng.randrange(81)))
        yield case("LongText", (heap(OTHER), *struct.unpack("<2H", struct.pack("<i", rng.choice((0, -1, 2 ** 31 - 1, -2 ** 31, rng.randrange(-10 ** 6, 10 ** 6)))))[::-1]))
        yield case("LastPlace", (rng.choice(b"ab\\."), heap(BUFFER)), [text(words(most=255))], "byte")
        yield case("RemoveChar", (rng.choice(b"ab\\."), heap(BUFFER)), [text(words(most=255))])
    for bit in range(0, 34):
        for value in (0x8421, 0x7BDE, 0xFFFF, 0):
            yield case("BitSet", (bit, value), result="byte")

    # ---- numbers ----
    edges = (0, 1, 2, 5, 0x7F, 0x80, 0xFF, 0x7FFF, 0x8000, 0xFFFE, 0xFFFF)
    for n in range(12 * rounds):
        a, b, c, d = (rng.choice(edges) if rng.random() < 0.7 else rng.randrange(65536) for _ in range(4))
        value = raw(BUFFER, struct.pack("<H", a))
        yield case("LimitInteger", (heap(BUFFER), b, c), [value])
        yield case("LimitByte", (heap(BUFFER), b & 0xFF, c & 0xFF), [value])
        yield case("StepWord", (heap(BUFFER), b, c, d), [value])
        yield case("StepAround", (heap(BUFFER), b & 0xFF, c & 0xFF, d), [value])
        for name in ("Max", "Min"):
            yield case(name, (a, b, *rng.choice(((a, b), (a, c), (c, d)))), result="long")
        yield case("Studio_NextRandom", (heap(BUFFER), b), [value], "word")
        yield case("Studio_Random", (b,), [poke(a, "RandSeed")], "word")
        yield case("Studio_OneIn", (rng.choice((1, 2, 3, b)),), [poke(a, "RandSeed")], "byte")
        yield case("Studio_CoinFlip", (), [poke(a, "RandSeed")], "byte")

    # ---- the display ----
    for n in range(3 * rounds):
        mode = ([], low, low + fonts, high, high + fonts)[n % 5]
        cell = rng.randrange(1, 900)
        yield case("WriteAt", (heap(BUFFER), rng.randrange(256), cell), [*mode, text(words(rng.choice((0, 1, 10, 40, 80))))])
        yield case("DrawInGraphics", (heap(BUFFER), rng.randrange(256), rng.randrange(256), rng.randrange(100), rng.randrange(40)), [*mode, text(words())])
        yield case("DrawLowResolution", (heap(BUFFER), rng.randrange(256), rng.randrange(256), rng.randrange(100), rng.randrange(300), rng.choice((0, 8, 200, 320))), [*mode, text(words())])
        yield case("ClearRows", (rng.randrange(100), rng.randrange(100), rng.randrange(256)), mode)
        yield case("ClearDisplay", (), mode)
        yield case("PlaceCursor", (rng.randrange(256), rng.randrange(256)))
        line = [poke(rng.choice((0, 1, 1)), "KeepsBottomLine")]
        yield case("SaveLine", (), [*mode, *line])
        yield case("RestoreLine", (), [*mode, *line])
        for name in ("Tell", "TellError", "ShowMessage", "StopProgram"):
            yield case(name, (heap(BUFFER),), [*mode, *line, text(words(most=rng.choice((70, 80, 90))))], keys=(rng.choice((ENTER, "x")),))
        yield case("ReportError", (n % 2, heap(BUFFER)), [*mode, text(words())], "byte", keys=(ENTER,))
        yield case("Ask", (heap(BUFFER),), [*mode, *line, text(words())], "byte", keys=("x", ENTER, 0x159, rng.choice(("y", "Y", "n", "N", ESC, 0x179, 0x14E))) if n % 2 else (rng.choice(("y", "Y", "n", "N", ESC)),))
    for name in ("SetTextMode", "SetUpColours", "AllowPalette", "ResetClock"):
        yield case(name)
    yield case("SetPalette", (heap(BUFFER),))
    yield case("ShowDisplay", (0,))
    yield case("ShowDisplay", (1,))
    yield case("SetClock", (0x1234,))

    # ---- mouse and keyboard ----
    places = (0, 69, 70, 79, 80, 100, 120, 121, 130, 131, 639)
    mouse = lambda present=1, buttons=None, delay=None: [poke(struct.pack("<lBBBB", rng.choice((0, 0x12345 - 1, 0x12345 - 4, 0x12345 - 5, 0x12345 - 6, 0x20000)), 3, rng.randrange(8) if buttons is None else buttons,
                                                                   rng.choice((0, 1, 5)) if delay is None else delay, present), "Mouse")]
    for n in range(12 * rounds):
        look = (rng.choice(places), rng.choice(places), rng.choice((0, 0, 1, 2, 4, 3, 7, 0x101)))
        yield case("ReadMouse", (ds("Mouse"),), mouse(n % 9 != 0, look[2] & 0xFF if n % 2 else None) + [poke(rng.choice((1, 1, 4)), "ClockRate")], mouse=[look])
    yield case("InitMouse", (ds("Mouse"),))
    yield case("InitMouse", (ds("Mouse"),), mouse=[(100, 100, 0)])
    yield case("PlaceMouse", (12, 345, ds("Mouse")))
    queue = lambda n: [poke(n, "QueuedKeys"), poke(struct.pack("<10H", *range(0x101, 0x10B)), "KeyQueue")]
    for n in range(12):
        yield case("QueueKey", (rng.randrange(65536),), queue(n))
        yield case("KeyPressed", (), queue(n % 3) + [poke(n // 3 % 2, "PendingKey")], "byte", keyboard=False)
        yield case("ReadAnyKey", (), queue(n) if n < 11 else [], keyboard=False, pending={1 + n % 5: 0x141})
        yield case("ReadAnyKey", (), mouse(), keyboard=False, mouse=[(100, 100, 0)] * n + [(140, 100, 0)])
        yield case("WaitSeconds", (n % 4,), [poke(rng.choice((1, 1, 3)), "ClockRate")], keyboard=False, pending={} if n % 3 else {20: 5}, ticks=rng.choice((0, 0x12345, 0x1FFF0)))
    yield case("WaitSeconds", (3641,), [poke(255, "ClockRate")], keyboard=False, step=700)
    for scan in SCANS:
        for release in (0, 0x80):
            for n in range(8):
                held = bytearray(86)
                for key in (29, 42, 54, 56):
                    held[key - 1] = rng.random() < 0.3
                locks = [poke(rng.randrange(2), lock) for lock in ("CapsLock", "NumLock", "InsertLock", "ScrollLock")]
                yield case("KeyboardTick", (), [poke(bytes(held), "KeysDown"), *locks], interrupt=True, inputs={0x60: scan | release, 0x61: rng.choice((0, 0x33, 0xB3))})
    for ticks in (0, 1, 0x10000, 0x7FFFFFFF, 0x80000000, 0xFFFFFFFF):
        for divider in (0, 1, 63, 64, 65, 0xFFFF):
            yield case("StudioTick", (), [poke(divider, "StudioTicks"), poke(rng.randrange(3), "Countdown")], interrupt=True, ticks=ticks)

    # ---- files ----
    there = {"C:\\GAMES\\A.DAT": bytes(range(200)), "EMPTY": b""}
    quiet = lambda: poke(rng.choice((0, 1)), "ReportsFiles")
    for code in (*range(0, 12), 29, 37, 50, 99, 100, 101, 102, 149, 150, 151, 152, 153, 154, 155, 156, 157, 159, 160, 161, 162, 255, 256, 65535):
        yield case("TellDiskError", (heap(BUFFER), code), [text(words())], keys=(ENTER,))
        yield case("TellDiskError", (heap(BUFFER), code), [text(words()), poke(0, "ReportsFiles")])
    for n in range(2 * rounds):
        name = text(rng.choice(("C:\\GAMES\\A.DAT", "EMPTY", "NONE", "", "X" * 80, "Y" * 90)))
        more = dict(files=there, keys=tuple(rng.choice(("y", "n", ENTER)) for _ in range(9)))
        yield case("OpenFile", (heap(BUFFER),), [name, quiet()], "byte", **more)
        yield case("CreateFile", (heap(BUFFER),), [name, quiet()], "byte", **more)
        yield case("ReadWholeFile", (heap(BUFFER), heap(OTHER), rng.choice((0, 1, 100, 200, 300))), [name, quiet()], "byte", **more)
        for fault in (0x98, 5):
            yield case("OpenFile", (heap(BUFFER),), [name, quiet()], "byte", **more, faults={0x3D: fault})
        yield case("ReadWholeFile", (heap(BUFFER), heap(OTHER), 100), [name, quiet()], "byte", **more, faults={0x3F: 5})
        handle = [poke(rng.choice((0, 4, 5)), "FileHandle")]
        yield case("WriteBytes", (heap(BUFFER), rng.choice((0, 1, 300))), handle, short=rng.choice((0, 0, 1)), faults=rng.choice(({}, {}, {0x40: 5})))
        yield case("ReadBytes", (heap(OTHER), rng.choice((0, 1, 300))), handle, faults=rng.choice(({}, {0x3F: 6})))
        yield case("CloseFile", (), handle)
    for keys in (("y", "y", "n"), ("n", "n"), (ESC,)):      # a new file on a drive that is not ready: asked until it is
        yield case("CreateFile", (heap(BUFFER),), [text("NEW")], "byte", faults={0x3C: 0x98}, keys=keys, end=True)
    for status in range(256):
        yield case("PrinterReady", (), result="byte", printer=status, keys=(ENTER,))
    for drive in (0, 1, 2, 25):
        yield case("IsOnFloppy", (), result="byte", drive=drive)
        yield case("CurrentFolder", (heap(OTHER),), drive=drive)
    current = [("data", data["CurrentPath"], b"\x09C:\\GAMES\\" + bytes(59) + b"\x03*.*" + bytes(9))]
    names = ["", "*", "A", ".", ".DAT", "A.", "ABCDEFGHIJ", "ABCDEFGHIJ.TEXT", "ABCDEFGH.TXT", "ABCDEFGHI.T", "A.B.C", "a b.c", "*.*", "?*.X", "A:B", ":", "abc.dat"]
    folders = ["", "\\", "C:", "C:\\", "c:x\\", "D:", "D:\\", "D:Y\\", "X\\", "X\\Y\\", "\\X\\", "C:\\X\\\\", "C:\\X\\Y\\\\Z\\", "\\\\", "C:\\\\X\\", "D:\\*X?\\", "C::\\", "C:\\X\\Y\\\\\\Z\\\\", "\\\\\\\\", "X\\\\Y\\\\"]
    paths = [f + n for f in folders for n in names] + ["Q" * 80, "Q" * 70 + "\\" + "R" * 9, "\\" * 9 + "A"]
    paths += [words(most=30) for _ in range(12 * rounds)]
    for path in paths:
        yield case("SplitPath", (heap(BUFFER), heap(OTHER)), [*current, text(path), poke(rng.choice((b"\0\0\0\0", b"\0\0\0\0", b"\x03DAT")), "DefaultExtension")])

    # ---- memory, start and end ----
    block = worlds.HEAP + FREE // 16
    memory = lambda size: ("data", data["HeapStart"], struct.pack("<8H", 0, block, 0, block, 0, block + size, 0, block))
    # the heap error routine the run-time installs: XOR AX,AX / RETF 2
    empty = [raw(FREE, bytes(16)), raw(OTHER, bytes.fromhex("31C0CA0200")), ("data", data["HeapError"], far(OTHER))]
    for size, wanted in ((0x100, 4000), (0x100, 4096), (0x100, 4097), (0x100, 0), (0x100, 1), (0x10, 256), (0x10, 257)):
        yield case("ReserveMemory", (heap(BUFFER), wanted), [memory(size), *empty], keys=(ENTER,))
    plain += runtime_cases.output(data, poke)
    for parameter in ("", " BAMI", " BAM", " BAMIX", " XAMI", " BXMI", " BAXI", " BAMX", " bami"):
        psp = raw(FREE + 0x80, bytes([len(parameter)]) + parameter.encode() + b"\r")
        for copyright in ("", "(c)"):
            s = [poke(block, "PrefixSeg"), psp, ("data", data["Copyright"], bytes([len(copyright)]) + copyright.encode())]
            yield case("StudioExit", (), [*s, poke(len(parameter) % 2, "RestoresTimer")])
    yield case("LeaveScreen")
    for present in ((), [(100, 100, 0)]):
        yield case("Studio_Init", (), [memory(0x400), *empty], mouse=present)
        yield case("Studio_Init", (), [memory(0x100), *empty], mouse=present, drive=0)
    yield case("Studio_Init", (), [memory(0x400), *empty], forgets=16 * DOTS + 0xFF00, keys=(ENTER,))      # no VGA
