"""Test calls for the unit at 231A. Each case is (routine, arguments, pokes, options), as in match_cases.py.

Text, numbers and lists stand in the block of the players' names, which this unit does not use itself. Its rest
is the free memory InitHelpers reserves from. option "devices" holds the keys, files and faults of tools/devices.py.
"""
import struct

BUFFER = 0x000          # offsets in the block
TEXT = 0x400
OTHER = 0x600
FREE = 0x1000
UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN = 5, 6, 7, 8, 9, 10, 11, 12
INSERT, DELETE, BACKSPACE, PRINT = 13, 14, 15, 0xCD
MOVES = (UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN)


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    block = world.blocks["PlayerNamePool"][0]
    base = 16 * (block - worlds.HEAP)
    page = lambda: ("ds", data[rng.choice(("VisiblePage", "WorkPage"))])
    visible, work = ("ds", data["VisiblePage"]), ("ds", data["WorkPage"])

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def at(offset):
        return "heap", base + offset

    def raw(offset, value):
        return "heap", base + offset, bytes(value)

    def text(value, offset=TEXT):
        """A string with noise behind it: nothing may read past its end unless the original does."""
        value = value.encode("latin-1")
        return raw(offset, bytes([len(value)]) + value + rng.randbytes(255 - len(value)))

    def word(value, offset):
        return raw(offset, struct.pack("<H", value & 0xFFFF))

    def words(n):
        return "".join(rng.choice("abcXYZ 019.?") for _ in range(n))

    def keys(*codes, wait=(0, 1, 2, 3, 7)):
        return [(rng.choice(wait), ord(c) if isinstance(c, str) else c) for c in codes]

    def case(name, args=(), pokes=(), result=None, df=None, ticks=None, **devices):
        bottom = [poke(rng.choice((0, 1, 1)), "KeepsBottomLine"), poke(rng.choice((25, 25, 24)), "TextRows"), poke(80 * 24 + 1, "BottomLine"),
                  poke(80, "TextColumns"), ("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["VisiblePage"][0]))]
        return name, list(args), bottom + list(pokes), dict(
            result=result, devices=devices, df=rng.random() < 0.3 if df is None else df,
            ticks=rng.choice((0x12345, 0xFFFD, 0x1FFFE, rng.randrange(1 << 20))) if ticks is None else ticks)

    byte = lambda: rng.choice((0, 1, 2, 0x7F, 0x80, 0xFF, rng.randrange(256)))
    colour = lambda: poke(rng.choice((6, 7, 0x8E, 0x1234, 0xFF80)), "TextColour")

    # ---- bits, nibbles, chance, speaker ----
    for bit in (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 16, 17, 18, 32, 33, 34, 0xFFFF):
        for value in (0, 0xFF, 0x55, rng.randrange(256)):
            for name in ("SetBit", "ClearBit", "ToggleBit"):
                yield case(name, (bit, at(BUFFER)), [raw(BUFFER, [value])])
            for state in (0, 1, 2):
                yield case("AssignBit", (bit, at(BUFFER), state), [raw(BUFFER, [value])])
    for value in (0, 0x0F, 0xF0, 0x1234, 0xFFFF, 0x0A05, *(rng.randrange(65536) for _ in range(6))):
        yield case("PackNibbles", (value, at(BUFFER)))
        yield case("UnpackNibbles", (value & 0xFF, at(BUFFER)))
        yield case("RandomNumber", (value,), [poke(rng.randrange(65536), "RandSeed")], "word")
    for off in (0, 1, 2, 255):
        for name in ("SpeakerOff", "SpeakerOn", "ToggleSound"):
            yield case(name, (), [poke(off, "SoundOff")])

    # ---- numbers and keys put back ----
    for value in (0, 1, -1, 9, 10, 99999, 2147483647, -2147483648, rng.randrange(1 << 31), -rng.randrange(1 << 31)):
        yield case("NumberString", (at(BUFFER), value >> 16 & 0xFFFF, value & 0xFFFF))
    for waiting in (0, 5, 9, 10, 11):
        yield case("PutKey", (byte(),), [poke(waiting, "QueuedKeys")])

    for _ in range(rounds):
        # ---- cells ----
        yield case("FillCells", (at(BUFFER), rng.choice((0, 1, 80, 300)), rng.randrange(65536)))
        row, column = rng.randrange(1, 26), rng.randrange(1, 80)
        yield case("Highlight", (row, column, rng.choice((0, 1, 2, 80 - column))))
        first = rng.choice((1, 2, 0x7FFF, 0x8000, 0xFFFE))
        yield case("ShowMoreMarks", ((first + rng.choice((-1, 0, 1))) & 0xFFFF, first, (first + rng.choice((-1, 0, 1, 2))) & 0xFFFF, row, column))
        n = rng.choice((0, 1, 2, 17, 40, 80))
        row, start = rng.randrange(1, 26), rng.randrange(1, 82 - max(n, 1))
        for name, col in (("DrawText", start), ("DrawTextIn", start), ("DrawRight", start + n - 1), ("DrawRightIn", start + n - 1)):
            yield case(name, (*([byte()] if name.endswith("In") else []), at(TEXT), row, col, page()), [colour(), text(words(n))])
        left, top = rng.randrange(1, 81), rng.randrange(1, 26)
        right, bottom = rng.randrange(left - 1, 81), rng.randrange(top - 1, 26)
        yield case("ClearBoxIn", (byte(), left, right, top, bottom, page()))
    yield case("ClearBoxIn", (byte(), 1, 80, 25, 0, visible))
    long_ = "".join(chr(rng.randrange(33, 127)) for _ in range(255))
    for name in ("DrawText", "DrawTextIn", "DrawRight", "DrawRightIn"):
        yield case(name, (*([7] if name.endswith("In") else []), at(TEXT), 12, 40, visible), [colour(), text(long_)])
    screens = [i.name for i in world.map.items.values() if i.kind[0] == "screen"]
    for name in screens:
        yield case("DrawScreen", (("ds", data[name]), page()))
    yield case("ShowHangOn")

    # ---- prompts ----
    prompts = ["x", " x", " ", "Loading ..", "Sure? (Y/N)", "Well..? (Y/N)", "? (Y/N)", "a? (Y/N)b? (Y/N)", "." * 3, "? (y/n)",
               "k" * 77, "k" * 78, "k" * 79, "k" * 80, " " + "k" * 79, long_, "k" * 71 + "? (Y/N)", "k" * 73 + "? (Y/N)"]
    for prompt in prompts + [words(rng.randrange(1, 81)) for _ in range(rounds)]:
        yield case("DrawPrompt", (rng.choice((1, 25, 13)), at(TEXT), page()), [text(prompt), poke(byte(), "PromptColour"), poke(byte(), "AnswerColour")])
    yes_no = ("y", "Y", "n", "N", 1, 0x1559, 0x4E, 0x1501)
    for answer in yes_no:
        for prompt in ("Really", "Really ..", "q" * 80, words(20)):
            yield case("Confirm", (at(TEXT),), [text(prompt)], "byte", keys=keys("a", 2, 0, answer))
    allowed = lambda chosen: raw(BUFFER, sum(1 << ord(c) if isinstance(c, str) else 1 << c for c in chosen).to_bytes(32, "little"))
    for chosen in ((1, 2), ("a", 1), (255, 1, 0), (128, 127, 1)):
        yield case("WaitForKey", (at(BUFFER),), [allowed(chosen)], keys=keys(5, "b", 0x0361, 254, 129, 255, 2, 1))
    for report in (0, 1, 2, 255):
        for message in ("", "Something is wrong", "m" * 80, long_):
            yield case("ReportIf", (report, at(TEXT)), [text(message)], "byte", keys=keys("z"))
    for message in ("Bye", "", long_):
        yield case("StopWithMessage", (at(TEXT),), [text(message)], keys=keys(2))

    # ---- keys, and printing the page ----
    for code in (2, 0, 0x01CD, 0xCE, 0xCC, 0x02FF):
        yield case("ReadKey", (), [poke(200, "TextRows")], keys=keys(code, "a"))
    page_pokes = lambda: [("heap", 16 * (world.blocks["WorkPage"][0] - worlds.HEAP), bytes(
        rng.choice((0x1F, 0x20, 0x21, 0x41, 0x7F, 0x80, 0x81, 0xFF)) if i % 2 == 0 else 7 for i in range(4000)))]
    plain = [poke(25, "TextRows"), poke(0x77, "FileHandle"), poke(3, "DiskError"), poke(0, "ReportsFiles")]
    for printer in (0x90, 0x10, 0xD0, 0xB0, 0x98):
        yield case("ReadKey", (), plain + page_pokes(), keys=keys(PRINT, "y", "q"), printer=printer)
    for lines in (200, 199, 201, 25):
        yield case("ReadKey", (), plain + [poke(lines, "TextRows")], keys=keys(PRINT, "n", PRINT, "y", "q"))
    yield case("ReadKey", (), plain, keys=keys(PRINT, "y", "k", "q"), faults={0x40: 5})
    yield case("ReadKey", (), plain, keys=keys(PRINT, "y", "k", "q"), short=1)
    yield case("ReadKey", (), plain, keys=keys(PRINT, "y", "k", "q"), break_at=1)
    for break_at in (2, 3, 81, 82, 83, 1969, 1970):
        yield case("ReadKey", (), plain + page_pokes(), keys=keys(PRINT, "y", "k", "q"), break_at=break_at)

    # ---- values moved by the arrow keys ----
    for key in (*MOVES, 0, 4, 13, 0x0105, 0x0106, 0x8009, 0x010A):
        for last in (0, 1, 2, 7, 127, 128, 255, 256, 0x8000, 0xFFFF):
            for value in {0, 1, 2, max(0, (last & 0xFF) - 1), last & 0xFF, 255}:
                for name in ("StepByte", "StepByteRound"):
                    if name == "StepByteRound" and not 1 <= last <= 255:
                        continue
                    yield case(name, (at(BUFFER), last), [raw(BUFFER, [value]), poke(key, "LastKey")])
            for value in {0, 1, 2, (last - 1) & 0xFFFF, last, (last + 1) & 0xFFFF, 0x8000, 0x7FFF}:
                yield case("StepInteger", (at(BUFFER), last), [word(value, BUFFER), poke(key, "LastKey")])
        yield case("ShowAndStep", (at(BUFFER), 9), [raw(BUFFER, [rng.randrange(1, 10)])], keys=keys(key))

    # ---- lists ----
    def scroll(line, top, lines, count, key):
        return case("ScrollList", (at(BUFFER), at(OTHER), lines & 0xFFFF, count & 0xFFFF),
                    [raw(BUFFER, [line]), word(top, OTHER), poke(key, "LastKey")])
    for key in (*MOVES, 0, 0x0106, 0x7705):
        for lines, count in ((9, 0), (9, 1), (9, 8), (9, 9), (9, 10), (9, 18), (9, 19), (9, 40), (20, 300), (1, 5), (300, 1000)):
            tops = {1, 2, lines - 1, lines, lines + 1, lines + 2, count - lines, count - lines + 1, count - 2 * lines, count - 2 * lines + 1, count}
            for top in sorted(t for t in tops if t >= 0):
                for line in {1, 2, min(lines, 255), rng.randrange(1, min(lines, 255) + 1)}:
                    yield scroll(line, top, lines, count, key)
        for _ in range(rounds):
            yield scroll(byte(), rng.randrange(65536), rng.choice((9, 0x7FFF, 0x8000, 0xFFFF)), rng.randrange(65536), key)

    # ---- files ----
    files = {"SAVE1.1-0": rng.randbytes(700)}
    quiet = [poke(0, "ReportsFiles")]
    for name in ("SAVE1.1-0", "NONE.DAT", "n" * 80, long_):
        for faults in ({}, {0x3C: 5, 0x3D: 5}, {0x3D: 0x98, 0x3C: 3}):
            for loud in (0, 1):
                p = [text(name), poke(loud, "ReportsFiles")]
                yield case("OpenNamedFile", (at(TEXT),), p, "byte", files=files, faults=faults if 0x98 not in faults.values() or loud else {}, keys=keys("n", "n"))
                yield case("CreateNamedFile", (at(TEXT),), p, "byte", files=files, faults=faults, keys=keys("n", "n"))
    for handle in (0, 5):
        for count in (0, 1, 256):
            for old in (0, 7):
                for faults in ({}, {0x3F: 6, 0x40: 6}):
                    p = [poke(handle, "FileHandle"), poke(old, "DiskError")]
                    yield case("WriteBlock", (at(BUFFER), count), p, "byte", faults=faults)
                    yield case("WriteBlock", (at(BUFFER), count), p, "byte", faults=faults, short=1)
                    yield case("ReadBlock", (at(BUFFER), count), p, faults=faults)
    for error in (0, 1, 2, 254, 255, 256, 0x98):
        for stop in (0, 1, 2):
            for answer in ("y", "n", 1):
                yield case("RetryAfterError", (stop,), [poke(error, "DiskError")], "byte", keys=keys(answer))

    # ---- the start ----
    font, palette = rng.randbytes(4096), rng.randbytes(768)
    heap = [("data", data["HeapStart"], struct.pack(
        "<8H", 0, block + FREE // 16, 0, block + FREE // 16, 0, block + 0x700, 0, block + FREE // 16)),
        # what the run-time installs as heap error routine: XOR AX,AX / RETF 2
        ("data", data["HeapError"], struct.pack("<2H", OTHER, block)), raw(OTHER, bytes.fromhex("31C0CA0200"))]
    pages = [("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["MatchView"][0])),
             ("data", data["SparePage"], struct.pack("<2H", 0, world.blocks["PitchView"][0]))]
    for there in ({"1-0.TFN": font, "1-0.PAL": palette}, {"1-0.TFN": font}, {"1-0.PAL": palette}, {}):
        yield case("InitHelpers", (), quiet + heap + pages, files=there)

    # ---- the line editor ----
    def edit(value, high, left, right, row, *codes, insert=None, tail=(2,)):
        return case("EditLine", (at(TEXT), high, left, right, row), [text(value), poke(rng.randrange(2) if insert is None else insert, "InsertMode")],
                    keys=keys(*codes, *tail, wait=(0, 0, 0, 1, 4)))
    for insert in (0, 1):
        for last in (1, 2, 0x1C02):
            tail = (last,)
            yield edit("Old name", 20, 30, 45, 12, insert=insert, tail=tail)
            yield edit("Old name", 20, 30, 45, 12, *"new", insert=insert, tail=tail)
            yield edit("", 20, 30, 45, 12, *"de la x", insert=insert, tail=tail)
            yield edit("ends   ", 20, 30, 45, 12, insert=insert, tail=tail)
            yield edit("     ", 20, 30, 45, 12, RIGHT, insert=insert, tail=tail)
            yield edit("abc def", 10, 30, 38, 25, RIGHT, RIGHT, "x", END, "y", LEFT, LEFT, "z", insert=insert, tail=tail)
            yield edit("abcdef", 8, 30, 34, 25, END, *"ghijk", BACKSPACE, "l", HOME, DELETE, "m", insert=insert, tail=tail)
            yield edit("abcdef", 6, 30, 34, 25, END, "z", RIGHT, "q", HOME, "p", LEFT, BACKSPACE, insert=insert, tail=tail)
            yield edit("ab", 9, 30, 36, 25, END, RIGHT, RIGHT, RIGHT, LEFT, LEFT, LEFT, LEFT, LEFT, "c", insert=insert, tail=tail)
            yield edit("ab", 9, 30, 36, 25, 0, END, INSERT, " ", "c", INSERT, "d", HOME, "e", "f", insert=insert, tail=tail)
            yield edit("ab", 9, 30, 36, 25, 0x1F, 0x7F, 0x7E, 0x20, 0x7D, "{", "`", "z", 0xFF, insert=insert, tail=tail)
            yield edit("a" * 80, 80, 36, 45, 25, END, "b", LEFT, "c", HOME, *([RIGHT] * 9), "d", insert=insert, tail=tail)
            yield edit("w" * 255, 255, 1, 80, 2, END, "b", LEFT, "c", BACKSPACE, "e", "f", insert=insert, tail=tail)
            yield edit("longer than high", 5, 10, 20, 3, END, "b", LEFT, "c", "d", "e", "f", insert=insert, tail=tail)
    codes = [LEFT, RIGHT, HOME, END, INSERT, DELETE, BACKSPACE, LEFT, RIGHT, END, 0, UP, 0x0108, *"abc zZ  Mn."]
    for _ in range(4 * rounds):
        high = rng.choice((1, 2, 5, 12, 40))
        left = rng.randrange(1, 40)
        value = words(rng.choice((0, 1, high - 1, high, rng.randrange(high + 1))))
        yield edit(value, high, left, left + rng.choice((1, 4, 11, 40)), rng.randrange(1, 26),
                   *(rng.choice(codes) for _ in range(rng.randrange(1, 30))), tail=(rng.choice((1, 2)),))
