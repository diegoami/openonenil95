"""Play the original and the mixed build through whole seasons in the emulator and compare them.

    python3 tools/season.py 1-095.EXE GAMEDIR [--built build/1-095-mixed.EXE] [--weeks 58] [--players 4]

Each program starts at its entry point, as DOS starts it, loads the saved game of GAMEDIR, or begins a
new one for every third player, and is played from the main
menu by the same scripted manager: he saves the game after every week, visits other screens and answers what he is
asked at random, from a seed, and looks only at the display and at the game's own records. Compared are every key with
the whole display at that moment, everything asked of DOS and the BIOS, and every byte of every saved game. Every
routine of the program is its own; the script is the keyboard. The files stay in memory. One thing is changed in the original: the variable that 0AB5:1B34 reads and nothing has set is 0, as in the
Pascal (docs/r3-units.md); --wild leaves it. Different players of --players are different seeds, each with its own weeks.
"""
import argparse
import multiprocessing
import random
import struct
import sys
import time
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import analyze  # noqa: E402
import devices  # noqa: E402
import differential  # noqa: E402
import emu  # noqa: E402
import mz  # noqa: E402
import savefile  # noqa: E402
import world as worlds  # noqa: E402
from unicorn import x86_const as X  # noqa: E402

PREFIX = emu.LOAD_SEGMENT - 16              # the program's prefix; its word at 2 is the end of memory
ESC, ENTER, UP, DOWN, LEFT, RIGHT, INSERT, SPACE, QUICK, SAVE, QUIT, STEP, HOME = 1, 2, 5, 6, 7, 8, 13, 32, 82, 207, 210, 114, 9
MOST = 60                                   # keys on one screen of the menu; then he leaves
SEASON = 58


class Manager(devices.Devices):
    """The scripted manager at the keyboard."""

    def __init__(self, stage, names, files, seed, weeks):
        super().__init__(files=files, keyboard=False)
        self.stage, self.names, self.rng, self.weeks = stage, names, random.Random(seed), weeks
        self.plan, self.saves, self.played, self.visits, self.since, self.quiet = [], [], 0, 0, 0, 0
        self.last_week, self.repairs, self.repaired, self.dialog = None, 0, False, 0
        self.handles, self.places, self.new = {}, {}, seed % 3 == 0
        self.unset = self.nonzero = self.steps = 0

    # ---- what he sees ----

    def bytes(self, name, *steps):
        """A variable of the game, or a part of it; pointers are followed."""
        uc, known = self.stage.uc, self.places.get((name, steps))
        if known:
            return bytes(uc.mem_read(*known))
        item, base = self.names.by_name[name], self.stage.base
        at, kind = base + item.offset, item.kind
        if kind[0] == "pointer":
            offset, segment = struct.unpack("<2H", uc.mem_read(at, 4))
            at, kind = 16 * segment + offset, ("name", kind[1])
        more, kind = self.names.path(kind, steps)
        self.places[name, steps] = at + more, self.names.types.size(kind)       # the blocks stay where they are
        return bytes(uc.mem_read(*self.places[name, steps]))

    def value(self, name, *steps):
        return int.from_bytes(self.bytes(name, *steps), "little")

    def page(self):
        offset, segment = struct.unpack("<2H", self.stage.uc.mem_read(self.stage.base + differential.PAGE, 4))
        return bytes(self.stage.uc.mem_read(16 * segment + offset, 4000))

    # ---- what he does ----

    def able(self, player):
        flags = self.value("PlayerRecords", player, "Flags")
        return player and 0 < self.value("PlayerRecords", player, "Energy") < 128 and not flags & 0b10100110

    def repair(self):
        """Keys for one change in the squad screen towards a team that may play: men who can play, one goalkeeper and
        at most three of a position. None when nothing is left to do."""
        started = self.value("MatchStarted")
        manager = max(1, self.value("GameState", "ActiveManager"))
        club = self.value("ManagerClubs", manager)
        squad = [self.value("Clubs", club, "Squad", i) for i in range(1, 21)]
        place = [self.value("Players", n, "Position") if n else 99 for n in squad]
        able = [self.able(n) for n in squad]
        bench = [i for i in range(11, 20) if able[i]]
        swap = lambda a, b: [("line", a + 1), ENTER, ("line", b + 1), ENTER]
        keepers = [i for i in range(11) if able[i] and place[i] == 0]
        out = [i for i in range(11) if not able[i]]
        if out and bench and not started:
            wanted = [b for b in bench if (place[b] == 0) == (not keepers)] or bench
            return swap(out[0], min(wanted, key=lambda b: place[:11].count(place[b])))
        if not started and not bench and (out or len(keepers) > 1):     # a youth from the second squad, or a new one
            second = [self.value("GameState", "SecondSquad", manager, i) for i in range(1, 21)]
            spare = [i for i in range(20) if self.able(second[i])]
            hole = out[0] if out else keepers[1]
            if spare:
                return [RIGHT, ("line", spare[0] + 1), ENTER, RIGHT, ("line", hole + 1), ENTER]
            return [ord("h"), *[DOWN] * self.rng.randrange(1, 12), ENTER, ENTER, RIGHT]
        field = [i for i in range(11) if able[i] and self.value("Players", squad[i], "OwnPosition")]
        if not keepers and field:
            spare = [b for b in bench if place[b] == 0]
            if spare and not started:
                return swap(max(field, key=lambda i: place[:11].count(place[i])), spare[0])
            return [("line", max(field, key=lambda i: place[i]) + 1), STEP]
        if len(keepers) > 1:
            for i in keepers:
                if i in field:
                    return [("line", i + 1), STEP]
            spare = [b for b in bench if place[b]]
            if spare and not started:
                return swap(keepers[1], spare[0])
        for i in field:
            if place[:11].count(place[i]) > 3:
                return [("line", i + 1), STEP]

    def think(self, text):
        """The next key."""
        rng = self.rng
        self.since += 1
        if self.plan:
            step = self.plan[0]
            if isinstance(step, tuple):             # to a line of a list
                name, last = ("SkillsLine", 20) if step[0] == "line" else ("MenuLine", 18)
                now = self.value(name)
                self.steps += 1
                if self.steps > 25:                    # this is not the screen he took it for
                    self.plan, self.steps = [], 0
                    return ESC
                if now != step[1]:
                    return DOWN if (step[1] - now) % last <= last // 2 else UP
                self.plan.pop(0)
                self.steps = 0
                return self.think(text)
            return self.plan.pop(0)
        if self.repairs and "FIRST TEAM" in text and "SUBS" in text:
            self.repairs -= 1
            self.plan = self.repair()
            if self.plan:
                return self.think(text)
            self.repairs, self.plan = 0, []
            return ESC
        if "commentary" in text and "speed" in text:
            return QUICK
        if "sure you want to quit" in text:
            return ord("y" if self.played >= self.weeks else "n")
        if "want to save this game" in text and self.played >= self.weeks:
            return ord("n")
        if "load a saved game" in text:
            return ord("n" if self.new else "y")
        if "(Y/N)" in text and any(w in text for w in ("Get rid of", "agree to sell", "want to join")):
            return ord("n")
        if "contract" in text[-80:] and "(Y/N)" in text:
            return ord("y")
        if "PLAYER CONTRACT" in text and rng.random() < .7:     # a little more pay, then the offer
            self.plan = [RIGHT] * rng.randrange(0, 4) + [ENTER] + [UP] * rng.randrange(0, 30) + [ENTER] * 4
            return self.think(text)
        if "(Y/N)" in text or "?" in text[-80:]:
            return rng.choice((ord("y"), ord("n"), ord("y")))
        if "GAME NAME" in text and "Transfer market" in text:
            return self.menu()
        if ("PLAY GAME" in text or "CONTINUE" in text) and "SPACEBAR" in text[-80:]:    # before a match, or during one
            self.dialog += 1
            if self.dialog > 90:                        # and the game lets nobody out of here without a team
                self.stage.machine.stop()
                self.log.append(("no team",))
                return ENTER
            if self.dialog % 20 == 10:                  # perhaps he may not start with this team
                clubs = [self.bytes("ClubNames", c)[1:].decode("cp437") for c in self.bytes("ManagerClubs") if c]
                self.repairs = 40
                self.plan = [SPACE] if text[:15] in clubs else [HOME, ENTER, SPACE]
                return self.think(text)
            if self.dialog % 20 > 10 or rng.random() < .3:
                self.plan = [HOME, DOWN, DOWN, ENTER]
                return self.think(text)
        if self.since > MOST:
            return rng.choice((ESC, ESC, ENTER, ord("n")))
        return rng.choices((ENTER, ESC, UP, DOWN, LEFT, RIGHT, SPACE, INSERT, ord("n")), (8, 0 if self.last_week is None else 4, 1, 3, 1, 1, 1, .3, .5))[0]

    def menu(self):
        """At the main menu: save after a week, look at some screens, then on to the next week."""
        rng, week = self.rng, (self.value("GameState", "Season"), self.value("GameState", "Week"))
        self.since = self.dialog = 0
        if week != self.last_week:
            if self.last_week is not None:
                self.played += 1
            self.last_week, self.visits = week, rng.choice((0, 0, 1, 1, 2, 3))
            return SAVE
        if self.played >= self.weeks:
            return QUIT
        if self.visits:
            self.visits -= 1
            self.plan = [ENTER]
            self.plan.insert(0, ("menu", rng.choice([n for n in range(3, 19)])))
            return self.think("")
        self.quiet = rng.choice((0, 0, 0, 0, 0, 0, 0, 0, 50, 50, 400, 400, 1 << 30))     # looks at the match before he asks for the result; the last is never
        if self.value("ManagerClubs", 1) and not self.repaired:
            self.repairs, self.repaired, self.plan = 40, True, [("menu", 3), ENTER]
            return self.think("")
        self.plan, self.repaired = [("menu", 1), ENTER], False
        return self.think("")

    # ---- the devices ----

    def text(self, page):
        return page[::2].decode("cp437")

    # The game's own KeyPressed and ReadAnyKey run; a key arrives as the keyboard's interrupt brings it, in PendingKey.

    def press(self, m):
        if not self.value("PendingKey"):
            m.poke(differential.PENDING_KEY, self.think(self.text(self.page())))

    def real_poll(self, m, pending_key):
        """Before KeyPressed runs. The clock goes on; now and then he presses something, but not into a running match."""
        self.polls += 1
        ticks = int.from_bytes(m.uc.mem_read(0x46C, 4), "little") + 5
        m.uc.mem_write(0x46C, (ticks & 0xFFFFFFFF).to_bytes(4, "little"))
        if self.polls % 7 == 0:
            self.log.append(("poll", zlib.crc32(self.page())))
        ready = self.rng.random() < .3
        if self.value("MatchStarted") and not self.value("IsStopped") and not self.value("IsMatchOver"):
            self.quiet -= 1
            ready = ready and self.quiet < 0
        if ready:
            self.press(m)

    def read_any_key(self, m):
        self.taken += 1
        shown = zlib.crc32(self.page())
        queued = self.value("QueuedKeys")
        if not queued:
            self.press(m)
        self.log.append(("key", "queued" if queued else self.value("PendingKey"), shown, self.last_week))

    def service(self, m, number, ah):
        if number == 0x21 and ah == 0x44:       # Borland's run-time asks whether its text files are the console
            m.uc.reg_write(X.UC_X86_REG_DX, 0x80D3)
            return True
        return super().service(m, number, ah)

    def dos(self, m, ah, ax, bx, cx, memory, put):
        if ah == 0x3C:
            name = memory("DS", "DX", 80).split(b"\0")[0].decode("latin-1").upper()
            self.files[name.split("\\")[-1]] = b""
        if ah in (0x3C, 0x3D):
            name = memory("DS", "DX", 80).split(b"\0")[0].decode("latin-1").upper()
            self.files.setdefault(name, self.files.get(name.split("\\")[-1])) if name.split("\\")[-1] in self.files else None
        super().dos(m, ah, ax, bx, cx, memory, put)
        if ah in (0x3C, 0x3D) and self.open:
            self.handles[max(self.open)] = name.split("\\")[-1], bytearray(), ah
        if ah == 0x40 and bx in self.handles:
            self.handles[bx][1].extend(memory("DS", "DX", cx))
            self.log[-1] = ("write", bx, zlib.crc32(memory("DS", "DX", cx)))
        if ah == 0x3E and bx in self.handles:
            name, data, how = self.handles.pop(bx)
            if data:
                self.files[name] = bytes(data)
                for other in list(self.files):
                    if other.endswith("\\" + name):
                        self.files[other] = bytes(data)
                self.saves.append((self.last_week, name, bytes(data)))
            self.open.pop(bx, None)


def play(job):
    """One program's whole run: (log, saves, how it ended, seconds)."""
    path, symbols, files, seed, weeks, limit, tame = job
    names = worlds.World(0x2854)
    s = differential.stage(differential.load(path), symbols)
    m, uc = s.machine, s.uc
    s.devices = manager = Manager(s, names, files, seed, weeks)
    vectors = bytearray(b"".join(struct.pack("<2H", 0x1234 + 5 * n, 0xF000 + n) for n in range(256)).ljust(0x500, b"\0"))
    struct.pack_into("<I", vectors, 0x46C, 0x12345)
    uc.mem_write(0, bytes(vectors))
    uc.mem_write(16 * PREFIX, struct.pack("<2H", 0x20CD, 0xA000).ljust(0x80, b"\0") + b"\0\r")

    def prefix(machine):
        uc.reg_write(X.UC_X86_REG_ES, PREFIX)
        uc.reg_write(X.UC_X86_REG_DS, PREFIX)
    m.on_entry(*symbols["Program_Entry"], prefix)
    m.on_entry(*symbols["ReadAnyKey"], lambda _: manager.read_any_key(m))
    clock = lambda ticks: uc.mem_write(0x46C, struct.pack("<I", ticks & 0xFFFFFFFF))
    if "StopAt" not in symbols:                 # Borland's Crt measures its Delay by the clock, which nothing else moves here
        for at in (0x7B, 0x2CE):
            m.on_entry(symbols["Crt_Init"][0], at, lambda _: clock(struct.unpack("<I", uc.mem_read(0x46C, 4))[0] + 1))
        def confident(machine):                 # 1B34 adds 32 to a variable never set: what an earlier call left. Ours has 0
            at = 16 * uc.reg_read(X.UC_X86_REG_SS) + uc.reg_read(X.UC_X86_REG_BP) - 4
            manager.unset += 1
            manager.nonzero += any(uc.mem_read(at, 2))
            if tame:
                uc.mem_write(at, b"\0\0")
        m.on_entry(0x0AB5, 0x1B34, confident)
    m.on_entry(*symbols["InitHelpers"], lambda _: clock(0x12345))
    began = time.time()
    try:
        end = m.call(*symbols["Program_Entry"], limit=limit)
        end = "halted" if end["stopped"] else "returned"
    except (RuntimeError, emu.UcError) as error:
        end = f"{error}; {manager.log[-3:]}"
    return manager.log, manager.saves, end, time.time() - began, manager.played, manager.unset, manager.nonzero


def game_files(folder):
    """What the game reads: league files, palette, font and saved game."""
    return {f.name.upper(): f.read_bytes() for f in folder.iterdir() if f.suffix.upper() in (".DAT", ".PAL", ".TFN") or f.name.upper().endswith(".1-0")}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("folder", type=Path)
    ap.add_argument("--built", type=Path, default=ROOT / "build/1-095-mixed.EXE")
    ap.add_argument("--weeks", type=int, default=SEASON)
    ap.add_argument("--players", type=int, default=2)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--limit", type=int, default=900, help="seconds for one run")
    ap.add_argument("--wild", action="store_true", help="leave the original's unset variable as it is")
    a = ap.parse_args()
    files = game_files(a.folder)
    programs = ((a.original, differential.original_symbols()), (a.built, differential.built_symbols(a.built.with_suffix(".map"))))
    seeds = range(a.seed, a.seed + a.players)
    jobs = [(path, symbols, files, seed, a.weeks, a.limit, not a.wild) for seed in seeds for path, symbols in programs]
    with multiprocessing.Pool(min(len(jobs), multiprocessing.cpu_count())) as pool:
        runs, failed = pool.imap(play, jobs, chunksize=1), False
        for seed in seeds:
            old, new = next(runs), next(runs)
            equal, text = report(seed, old, new, lambda *files: place(a.original, *files))
            failed |= not equal
            print(text, flush=True)
    raise SystemExit(failed)


def report(seed, old, new, where):
    """(both ran to their end and nothing differs, a line about it) for the runs of one player."""
    if old[:3] == new[:3] and old[2] == "halted":
        keys = sum(e[0] == "key" for e in old[0])
        games = sum(name.endswith(".1-0") for _, name, _ in old[1])
        end = "; then he had no team to field" if ("no team",) in old[0][-3:] else ""
        return True, (f"EQUAL: player {seed}, {old[4]} weeks, {keys} keys with their displays, {len(old[0])} events, {games} saved games"
                      f"{end}; the unset variable was read {old[5]} times, {old[6]} of them not 0; {old[3]:.0f} and {new[3]:.0f} s")
    n = next((i for i, (x, y) in enumerate(zip(old[0], new[0])) if x != y), None)
    k = next((i for i, (x, y) in enumerate(zip(old[1], new[1])) if x != y), None)
    if k is not None and n is None:
        week, name, data = old[1][k]
        return False, f"FIRST MISMATCH: player {seed}, {name} after {week}: {where(data, new[1][k][2])}"
    if n is not None:
        text = f"FIRST MISMATCH: player {seed}, event {n}: {str(old[0][n])[:100]} became {str(new[0][n])[:100]} after {str(old[0][n - 1])[:100]}"
        return False, text + (f"; {old[1][k][1]}: {where(old[1][k][2], new[1][k][2])}" if k is not None else "")
    return False, f"NOT FINISHED: player {seed}, equal for {min(old[4], new[4])} weeks; {old[2][:200]} / {new[2][:200]}"


def place(original, a, b):
    """Where two saved games differ first, by the block of the save."""
    at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), None)
    if at is None:
        return f"{len(a)} bytes became {len(b)}"
    start, items = 0, worlds.World(0x2854).map.items
    for offset, _, size in savefile.blocks(analyze.load_program(original)):
        if start <= at < start + size:
            return f"{items[offset].name}+{at - start}: {a[at]} became {b[at]}"
        start += size
    return f"byte {at}"


if __name__ == "__main__":
    main()
