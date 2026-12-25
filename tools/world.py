"""A game world for the emulator: the original's heap blocks, screen pages and variables.

The same bytes at the same absolute addresses for every program under test, so that far pointers and
results can be compared as they are. Two sources: random but well-formed records (public), or the owner's save
and league file. Addresses come from config/data.tsv and src/pas/gamedata.pas.
"""
import random
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import datatypes  # noqa: E402
import emu  # noqa: E402
import records  # noqa: E402

HEAP = 0x5400               # above both programs and their stacks
POOL = 30000                # bytes for the players' surnames
PAGES = ("VisiblePage", "WorkPage", "MatchView", "PitchView", "StatisticsPage", "KeptView")


class World:
    def __init__(self, segment, seed=0):
        self.map = datatypes.DataMap(segment)
        self.types = self.map.types
        self.by_name = {i.name: i for i in self.map.items.values()}
        self.blocks, self.known, at = {}, {}, HEAP
        for item in self.map.items.values():
            if item.kind[0] == "pointer" and len(item.kind) == 2:
                size = self.types.size(("name", item.kind[1]))
                self.blocks[item.name] = (at, size)
                at += (size + 15) // 16 + 1
        self.blocks["PlayerNamePool"] = (at, POOL)
        self.end = at + POOL // 16 + 1
        self.seed, self.end = self.end, self.end + 1        # the random seed, at one address for all programs
        if self.end > 0xA000:
            raise ValueError("The world does not fit below A000")
        self.heap = bytearray(16 * (0xA000 - HEAP))     # to the end of memory: a wild index must not find old bytes
        self.data = {}                                  # offset in the data segment -> bytes
        for name, (segment_, _) in self.blocks.items():
            self.data[self.by_name[name].offset] = struct.pack("<2H", 0, segment_)
        self.data[self.by_name["StudioSeedPtr"].offset] = struct.pack("<2H", 0, self.seed)
        self.data[self.by_name["BiosTicks"].offset] = struct.pack("<2H", 0x6C, 0x40)
        self.fill(random.Random(seed))

    # ---- addresses ----

    def path(self, kind, steps):
        at = 0
        for step in steps:
            kind = self.types.resolve(kind)
            if isinstance(step, str):
                at, kind = next((at + o, t) for f, o, t in self._fields(kind) if f == step)
            else:
                at, kind = at + (step - kind[1]) * self.types.size(kind[3]), kind[3]
        return at, kind

    def _fields(self, kind):
        at = 0
        for name, t in kind[1]:
            yield name, at, t
            at += self.types.size(t)

    def where(self, name, *steps):
        """('heap' or 'data', offset, type) of a variable or a part of it; pointers are followed."""
        known = self.known.get((name, steps))
        if known is None:
            known = self.known[name, steps] = self._where(name, *steps)
        return known

    def _where(self, name, *steps):
        item = self.by_name[name]
        if name == "RandSeed":
            return "heap", 16 * (self.seed - HEAP), ("ordinal", "word")
        if name in self.blocks and name != "PlayerNamePool":
            at, kind = self.path(("name", item.kind[1]), steps)
            return "heap", 16 * (self.blocks[name][0] - HEAP) + at, kind
        at, kind = self.path(item.kind, steps)
        return "data", item.offset + at, kind

    def pack(self, kind, value):
        kind = self.types.resolve(kind)
        if isinstance(value, bytes):
            return value
        n = self.types.size(kind)
        return (value & ((1 << 8 * n) - 1)).to_bytes(n, "little")

    def set(self, value, name, *steps):
        space, at, kind = self.where(name, *steps)
        raw = self.pack(kind, value)
        if space == "heap":
            self.heap[at:at + len(raw)] = raw
        else:
            self.data[at] = raw

    # ---- contents ----

    def fill(self, rng):
        self.heap[:] = rng.randbytes(len(self.heap))
        letters = b"abcdefghijklmnopqrstuvwxyz"
        for page in PAGES:                              # text cells
            at = 16 * (self.blocks[page][0] - HEAP)
            self.heap[at:at + 4000] = bytes(rng.choice((0x20, 0xDB, 7, 9, 0xFE)) if i % 2 == 0 else rng.randrange(16)
                                            for i in range(4000))
        s = self.set
        ages, own = list(range(15, 38)), list(range(14))
        for n in range(3921):
            s(rng.randrange(1, 177), "Players", n, "Club")
            s(rng.choice(ages), "Players", n, "Age")
            s(rng.randrange(22, 33), "Players", n, "PeakAge")
            s(rng.choice(own), "Players", n, "Position")
            s(rng.choice(own), "Players", n, "OwnPosition")
            s(rng.randrange(1, 33), "PlayerRecords", n, "Confidence")
            s(rng.randrange(1, 33), "PlayerRecords", n, "Fitness")
            s(rng.choice((0, 0, 1, 20, 32)), "PlayerRecords", n, "Energy")
            s(rng.randrange(0, 40), "PlayerRecords", n, "Injury")
            s(rng.randrange(4), "PlayerRecords", n, "ContractStatus")
            s(rng.choice(letters.upper()), "PlayerInitials", n)
            s(n * 7, "PlayerNameOffsets", n)
        s(3921 * 7, "PlayerNameOffsets", 3921)
        at = 16 * (self.blocks["PlayerNamePool"][0] - HEAP)
        self.heap[at:at + POOL] = bytes(rng.choice(letters) for _ in range(POOL))
        for n in range(1001):
            s(rng.randrange(1, 177), "Staff", n, "Club")
            s(rng.randrange(5), "Staff", n, "Kind")
        for c in range(1, 177):
            for i in range(1, 21):
                s(rng.randrange(1, 3921) if i < 12 or rng.random() < 0.8 else 0, "Clubs", c, "Squad", i)
            for i in range(5):
                s(200 * i + rng.randrange(1, 201), "Clubs", c, "Staff", i)
            s(rng.randrange(17), "Clubs", c, "Place")
            s(rng.randrange(7), "Clubs", c, "Division")
            s(rng.choice((0, 0, 1)), "Clubs", c, "Marked")
            name = f"Club {c}".encode()
            s(bytes([len(name)]) + name.ljust(15, b"\0"), "ClubNames", c)
            s(rng.randrange(1, 27), "ClubFormations", c)
            s(rng.randrange(1, 100), "GroundSizes", c)
            s(rng.randrange(1, 250), "Support", c)
            for w in range(1, 59):
                s(rng.randrange(11), "Fixtures", c, w, "Kind")
                s(rng.choice((0, rng.randrange(1, 177))), "Fixtures", c, w, "Opponent")
        for i in range(7):
            name = f"Division {i}".encode()
            s(bytes([len(name)]) + name.ljust(15, b"\0"), "DivisionNames", i)
        for m in (1, 2):
            for i in range(1, 21):
                s(rng.choice((0, rng.randrange(1, 3921))), "GameState", "SecondSquad", m, i)
        s(1, "GameState", "ActiveManager")
        s(rng.randrange(1, 58), "GameState", "Week")
        s(1, "GameState", "MatchDelay")
        s(17, "ManagerClubs", 1)
        s(0, "ManagerClubs", 2)

    def load(self, data_map_blocks, save, league):
        """Replace the records by those of a save and its league file."""
        at = 0
        for offset, through, size in data_map_blocks:
            raw, at = save[at:at + size], at + size
            item = self.map.items[offset]
            if item.name in self.blocks:
                base = 16 * (self.blocks[item.name][0] - HEAP)
                self.heap[base:base + size] = raw
            elif not through:
                self.data[offset] = raw
        pool = struct.unpack_from("<H", league, 4)[0] + 1
        at = 118
        for name, size in (("ClubNames", 2816), ("ClubNations", 176)):
            base = 16 * (self.blocks[name][0] - HEAP)
            self.heap[base:base + size] = league[at:at + size]
            at += size
        at = 16299
        for name, size in (("PlayerNamePool", pool), ("PlayerNameOffsets", 7844)):
            base = 16 * (self.blocks[name][0] - HEAP)
            self.heap[base:base + size] = league[at:at + size]
            at += size
        self.data[self.by_name["ClubFormations"].offset] = bytes(
            1 + c % 26 for c in range(176))             # drawn by the game when a league is opened


class Stage:
    """A program under test standing in a world."""
    def __init__(self, module, symbols):
        self.at = symbols
        self.machine = emu.Machine(module, symbols["DATA_BASE"][0], log_writes=False)
        self.uc = self.machine.uc
        self.base = 16 * self.machine.ds
        self.clean = bytes(self.uc.mem_read(self.base, datatypes.SIZE))
        self.stubs = []
        self.polls = 0
        self.code = bytes(self.uc.mem_read(16 * emu.LOAD_SEGMENT, self.base - 16 * emu.LOAD_SEGMENT))
        self.digest = zlib.crc32(self.code)

    def reset(self, world, pokes, vectors=b""):
        data = bytearray(self.clean)
        for at, raw in world.data.items():
            data[at:at + len(raw)] = raw
        heap = bytearray(world.heap)
        for space, at, raw in pokes:
            (heap if space == "heap" else data)[at:at + len(raw)] = raw
        self.uc.mem_write(0, vectors.ljust(0x500, b"\0"))
        self.uc.mem_write(self.base, bytes(data))
        self.uc.mem_write(16 * HEAP, bytes(heap))
        self.stubs, self.polls = [], 0
        return heap

    def damaged(self):
        """Did the last run write over the program's code? If so it is put back."""
        start = 16 * emu.LOAD_SEGMENT
        if zlib.crc32(self.uc.mem_read(start, len(self.code))) == self.digest:
            return False
        self.uc.mem_write(start, self.code)
        return True

    def state(self, world):
        return dict(low=bytes(self.uc.mem_read(0, 0x500)), data=bytes(self.uc.mem_read(self.base, datatypes.SIZE)),
                    heap=bytes(self.uc.mem_read(16 * HEAP, len(world.heap))), ports=list(self.machine.ports),
                    stubs=list(self.stubs), polls=self.polls)
