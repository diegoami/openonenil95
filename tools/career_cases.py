"""Test calls for the unit at 0005: its three far routines, driven by scripted keys. See helper_cases.py.

STUBS are the screens of units that are not compared here (tools/stubs.py); drawing and text routines run.
When the keys are used up the run ends there: the main menu never returns.
"""
import struct

STUBS = {
    "ShowTransferMarket": "", "ShowSquad": "w", "UseScout": "", "ShowStatistics": "", "StartAtClub": "w", "ShowNewStaff": "",
    "TakeJob": "ww", "ShowLeagueResults": "wb", "ShowLeagueTables": "b", "ShowCupResults": "", "DrawClubList": "w", "PlayWeek": "",
    "ShowTeamHistory": "w", "EditTactics": "w", "DrawTeamSheet": "wb", "ShowSkills": "pb", "ManageSquad": "b", "SaveGame": "",
    "QuitGame": "", "ChooseNation": "b:0,1,77", "DrawClubView": "wb", "ShowCashflow": "", "ShowWeekFixtures": "w",
    "WouldEmploy": "ww:b", "LoadSeason": "s",
}
ESC, ENTER, SWITCH, UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN, INSERT = 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13
MOVES = (UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN)


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def state(manager=None, clubs=None, week=None):
        """The desk of a game in play: who sits there, a tidy list of clubs, seasons and transfers."""
        nations = [rng.choice((1, 1, 1, 5, 9)) for _ in range(176)]
        order = list(range(1, 177))
        if rng.random() < 0.5:
            rng.shuffle(order)
        for i in range(80):
            nations[order[i] - 1] = 1 if rng.random() < 0.9 else 2
        clubs = clubs or (rng.choice((0, 17, order[rng.randrange(176)])), rng.choice((0, 33, order[rng.randrange(80)])))
        count = rng.choice((1, 2))
        out = [poke(rng.choice((25, 24)), "TextRows"), poke(80 * 24 + 1, "BottomLine"), poke(80, "TextColumns"), poke(0, "ReportsFiles"), poke(rng.randrange(65536), "KeyCopy"),
               ("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["VisiblePage"][0])),
               ("data", data["ClubOrder"], bytes(order)), poke(1, "LeagueNation"), poke(1994, "LeagueYear"),
               ("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes(nations)),
               poke(clubs[0], "ManagerClubs", 1), poke(clubs[1], "ManagerClubs", 2),
               poke(manager or rng.choice((1, count)), "GameState", "ActiveManager"), poke(count, "GameState", "ManagerCount"),
               poke(rng.randrange(1, 9), "GameState", "Season"),
               poke(rng.choice((0, 14, 15, 16, 31, 32, 47, 48, 57)) if week is None else week, "GameState", "Week"),
               poke(rng.choice((0, order[3])), "GameState", "JobOffers", 1), poke(rng.choice((0, order[5])), "GameState", "JobOffers", 2),
               poke(rng.choice((0, 0, 0, 1)), "ArchiveOpen"), poke(rng.choice((2, 3, 9)), "PointsForWin"), poke(rng.randrange(1, 4), "ClubView")]
        for m in (1, 2):
            out += [poke(rng.randrange(1, 1000), "GameState", "ManagerStaff", m), poke(rng.randrange(-10 ** 7, 10 ** 7), "Managers", m, "Funds")]
        out += [poke(rng.randrange(2), "GameState", "Options", i) for i in range(1, 5)] + [poke(rng.randrange(2), "GameState", "WatchMatch")]
        path = b"\x09GAME1.1-0"
        return out + [("data", data["GamePath"] + 69, path)]

    def seasons(full):
        out = []
        for i in range(1, 31):
            out.append(poke(int(i <= full) * rng.randrange(1, 177), "SeasonRecords", i, "TopThree", 0, 1))
            out.append(poke(1994 + i, "SeasonRecords", i, "Year"))
            for cup in range(3, 9):
                for side in (0, 1):
                    out.append(poke(rng.choice((17, 33, rng.randrange(1, 177))), "SeasonRecords", i, "Finalists", cup, side))
            for m in (1, 2):
                out += [poke(rng.choice((0, 17, 33)), "SeasonRecords", i, "Own", m, "Club"),
                        poke(rng.randrange(5), "SeasonRecords", i, "Own", m, "Division")]
                out += [poke(rng.choice((0, 7, 8, 9, 10, rng.randrange(1, 11), 5, 6)), "SeasonRecords", i, "Own", m, "CupStages", c) for c in range(3, 9)]
        return out

    def transfers(lines):
        out = []
        for m in (1, 2):
            for i in range(1, 501):
                out.append(poke(int(i <= lines) * rng.randrange(1, 9), "ManagerBlocks", m, i, "Season"))
                if i <= lines + 7:
                    out += [poke(rng.choice((14, 15, 15, 30, 0)), "ManagerBlocks", m, i, "AgeThen"), poke(rng.choice((0, 0, 7, 13)), "ManagerBlocks", m, i, "Position"),
                            poke(rng.choice((0, 1)), "ManagerBlocks", m, i, "Kind"), poke(rng.randrange(1, 3921), "ManagerBlocks", m, i, "Player"),
                            poke(rng.randrange(1, 177), "ManagerBlocks", m, i, "Club"), poke(rng.randrange(10 ** 7), "ManagerBlocks", m, i, "Price"),
                            poke(rng.choice((0, 1, 300)), "ManagerBlocks", m, i, "Games"), poke(rng.choice((0, 1, 99)), "ManagerBlocks", m, i, "Goals")]
        return out

    def fixtures(club):
        out = []
        for w in range(1, 59):
            out += [poke(rng.choice((0x00, 0x01, 0x10, 0x11, 0x20, 0x21, 0x40, 0x41, 0x41, 0x40)), "Fixtures", club, w, "Venue"),
                    poke(rng.choice((0, 99, 176)), "Fixtures", club, w, "Opponent"), poke(rng.choice((0, 1)), "WeekKinds", w)]
            for m in (1, 2):
                out.append(poke(rng.choice((0, 0, club)), "ManagerLogs", m, w, "Club"))
        return out + [poke(rng.choice((0, 1)), "Clubs", club, "Marked")]

    def case(name, args, pokes, *keys, **devices):
        return name, list(args), state() + list(pokes), dict(
            devices=dict(keys=[(rng.choice((0, 1)), ord(k) if isinstance(k, str) else k) for k in keys], end=True, **devices),
            stubs=True, answers=rng.randrange(1 << 30), ticks=rng.randrange(1 << 20), df=rng.random() < 0.3)

    # ---- the browser ----
    for mode in (0, 1, 2, 3, 4, 5, 6):
        for key in (*MOVES, ENTER, INSERT, SWITCH, " ", "s", "m", "y", 0xD2, 0xCB, 0xCF, "q"):
            yield case("BrowseClubs", (mode,), [poke(rng.choice((1, 17, 33, 49)), "FixtureStart")], key, *([ESC] if rng.random() < 0.9 else []))
        for _ in range(rounds):
            club = rng.randrange(1, 177)
            keys = [rng.choice((*MOVES, RIGHT, LEFT, ENTER, SWITCH, " ")) for _ in range(rng.randrange(1, 12))]
            yield case("BrowseClubs", (mode,), state(clubs=(club, 17), manager=1) + fixtures(club), *keys, ESC)
    for week in range(58):                              # every page of the fixture list, played and to come
        yield case("BrowseClubs", (2,), state(1, (17, 33), week) + fixtures(17), PAGE_DOWN, PAGE_DOWN, PAGE_UP, PAGE_DOWN, PAGE_DOWN, PAGE_UP, ESC)
    for clubs in ((17, 17), (17, 33), (0, 0)):          # the same team, chosen or refused; no club found
        for manager in (1, 2):
            yield case("BrowseClubs", (0,), state(manager, clubs), ENTER, "x", DOWN, ENTER, "x", ESC)
    for _ in range(3 * rounds):                         # looking for a job: refused, offered, declined, taken
        s = state(1, (rng.choice((0, 17)), 33))
        order = next(p[2] for p in s if p[:2] == ("data", data["ClubOrder"]))
        first, line = rng.choice((0, 1, 4)), rng.randrange(1, 17)
        club = order[16 * first + line - 1]
        s += [poke(rng.choice((club, 0)), "GameState", "JobOffers", m) for m in (1, 2)]
        yield case("BrowseClubs", (5,), s + [poke(0, "ArchiveOpen")], *([HOME] + [RIGHT] * first + [PAGE_UP] + [DOWN] * (line - 1)), ENTER, rng.choice("yn"), "x", ESC)
        yield case("BrowseClubs", (5,), s + [poke(0, "ArchiveOpen"), poke(club, "GameState", "Targets", 1, "Value")], ENTER, "y", "x", ESC)
    s = state(1, (99, 33), 5)
    for place in (1, 2, 16, 17, 176):
        yield case("BrowseClubs", (0,), s + [("data", data["ClubOrder"], bytes([1] * (place - 1) + [99] + [1] * (176 - place))),
                                             ("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes([1] * 176))], ESC)
    yield case("BrowseClubs", (0,), s + [("data", data["ClubOrder"], bytes([1] * 176))], ESC)
    yield case("BrowseClubs", (0,), s + [poke(77, "LeagueNation")], ESC)
    yield case("BrowseClubs", (0,), s + [("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes([1] * 176))], ESC)

    # ---- the start of a game ----
    for count in (1, 2):
        for name in ("a manager", "Bob Q", " x", "J", "no  blank", "thirteen long"):
            yield case("StartManagers", (), state(1, (0, 0)) + [poke(count, "GameState", "ManagerCount")],
                       ENTER, *name, ENTER, DOWN, ENTER, *name, ENTER)
    yield case("StartManagers", (), state(1, (0, 0)), ESC, ESC)

    # ---- the main menu ----
    history = transfers(9) + seasons(3)
    for line in range(1, 19):
        for clubs in ((17, 33), (0, 0), (0, 40), (40, 0)):
            for manager in (1, 2):
                yield case("MainMenu", (), history + state(manager, clubs) + fixtures(clubs[0] or 17) + [poke(line, "MenuLine")], ENTER, ESC, ESC, UP, 0x0106)
    for line in (1, 2, 3, 18):
        for key in (" ", 0xD2, 0xCF, INSERT, "t", "T", UP, DOWN, HOME, END, "u"):
            for club in (0, 17):
                yield case("MainMenu", (), history + state(rng.choice((1, 2)), (club, club)) + [poke(line, "MenuLine")], key, ESC)
    for division in range(7):
        yield case("MainMenu", (), history + state(1, (17, 33), 4) + [poke(99, "Fixtures", 17, 5, "Opponent"), poke(division, "Clubs", 99, "Division"),
                                                            poke(rng.randrange(16), "Fixtures", 17, 5, "Venue")], ESC)
    for lines in (0, 1, 6, 7, 8, 13, 14, 15, 30, 500):
        for keys in ((), (DOWN, DOWN, UP), (END, UP, PAGE_UP, PAGE_UP), (PAGE_DOWN, PAGE_DOWN, PAGE_DOWN, HOME), (DOWN,) * 3 + (PAGE_UP, ENTER, ESC, 0)):
            yield case("MainMenu", (), history + state(1, (17, 33)) + transfers(lines) + [poke(14, "MenuLine")], ENTER, *keys, ESC)
    for line in range(1, 7):
        yield case("MainMenu", (), history + state(1) + [poke(17, "MenuLine"), poke(line, "SwitchLine")], ENTER, ENTER, DOWN, ENTER, ENTER, UP, UP, ESC)
    for full in (0, 1, 2, 5, 30):
        for _ in range(6):
            yield case("MainMenu", (), history + state(rng.choice((1, 2)), (17, 33)) + seasons(full) + [poke(15, "MenuLine")],
                       ENTER, DOWN, DOWN, UP, END, ENTER, "x", ESC)
    stored = {f"GAME1.{y:02}": b"" for y in range(100)}
    for line in range(1, 8):
        for club in (0, 17):
            for key in (ENTER, INSERT, DOWN, "q"):
                yield case("MainMenu", (), history + state(1, (club, 33)) + seasons(3) + [poke(15, "MenuLine"), poke(line, "ArchiveLine")],
                           ENTER, ENTER, key, ESC, ESC, ESC, ESC, ESC, files=stored)
