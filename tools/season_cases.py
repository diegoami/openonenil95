"""Test calls for the unit at 01EE. See career_cases.py for the keys and the stand-ins of other units' screens."""
import struct

STUBS = {"DrawPlayerPanel": "w", "MakeContract": "www:b", "AskAboutPlayer": "ppw:b", "OfferTrialContract": "w:b", "RemovePlayer": "ww",
         "CheckRecords": "wwbww", "CloseWeek": "", "SellListed": "", "DrawDomesticCup": "bb", "DrawEuropeanCup": "wb", "ShowCup": "bb",
         "ShowWeekGames": "wbb", "ShowTwoWeeks": "bb", "RecordSeason": "", "StartFixtures": "", "StartNewOrder": "", "AgePlayers": "",
         "SetUpLeague": "", "SetUpPlayers": "", "LeaveSquad": "w", "EverySixthWeek": "", "ShowHonours": "wb", "EveryNinthWeek": "",
         "SaveSeason": "", "SettleDebt": "w", "IsOverdrawn": "w:b", "PlayGames": "w", "ArrangeFriendlies": "w", "RecoverIdleClubs": "",
         "StepSecondSquad": "w", "IsMoneyRefused": "www:0,0,1", "IsSquadFull": "w:0,0,0,1", "HasEnoughPlayers": "w:0,0,0,1", "WouldEmploy": "ww:0,0,0,0,0,0,0,0,0,0,0,1",
         "ShowSkills": "pb:k", "System_Randomize": "", "PrepareResults": "w"}
ESC, ENTER, UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN, INSERT, DELETE, BACKSPACE = 1, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    base = lambda name: 16 * (world.blocks[name][0] - worlds.HEAP)

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    # staff as a game has it: two hundred of a kind, 176 of them with a club
    staff = []
    for kind in range(5):
        for i in range(1, 201):
            n = 200 * kind + i
            staff.append(("heap", base("Staff") + 4 * n, bytes([i if i <= 176 else 0, rng.choice((0, 17, 33, i % 177)), rng.randrange(1, 177), kind])))
            if i <= 176:
                staff.append(poke(n, "Clubs", i, "Staff", kind))

    def state(clubs=None, week=None, count=None, season=None):
        order = list(range(1, 177))
        rng.shuffle(order)
        nations = [0] * 176
        for i, club in enumerate(order):
            # no more than 100 clubs of the league's nation: 2B18 has room for 100, of another nation for 20
            nations[club - 1] = 1 if i < 80 or i < 100 and rng.random() < 0.6 else rng.randrange(2, 40)
        clubs = clubs or (order[rng.randrange(80)], rng.choice((0, order[rng.randrange(80)])))
        ranks = list(range(1, 177))
        rng.shuffle(ranks)
        out = staff + [
            poke(25, "TextRows"), poke(80 * 24 + 1, "BottomLine"), poke(80, "TextColumns"), poke(0, "ReportsFiles"), poke(0, "ArchiveOpen"),
            ("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["VisiblePage"][0])),
            ("data", data["ClubOrder"], bytes(order)), poke(1, "LeagueNation"), poke(1994, "LeagueYear"), ("heap", base("ClubNations"), bytes(nations)),
            poke(clubs[0], "ManagerClubs", 1), poke(clubs[1], "ManagerClubs", 2), poke(rng.choice((1, 2)), "GameState", "ActiveManager"),
            poke(count or rng.choice((1, 2)), "GameState", "ManagerCount"), poke(season or rng.randrange(1, 9), "GameState", "Season"),
            poke(rng.randrange(1, 59) if week is None else week, "GameState", "Week"), poke(rng.randrange(65536), "RandSeed"),
            poke(rng.randrange(2), "OtherPlayerView"), poke(rng.randrange(177), "GameState", "ManagerStaff", 1), poke(rng.randrange(177), "GameState", "ManagerStaff", 2)]
        out += [poke(r, "Clubs", c + 1, "Rank") for c, r in enumerate(ranks)]
        out += [poke(min(i // 16, 5) if nations[c - 1] == 1 or i < 80 else 6, "Clubs", c, "Division") for i, c in enumerate(order)]
        out += [poke(rng.randrange(1, 177), "GroupClubs", i) for i in range(1, 9)] + [poke(i, "GroupOrder", i) for i in range(1, 9)]
        for m in (1, 2):
            out += [poke(rng.randrange(2), "GameState", "ScoutSearch", m, i) for i in range(1, 38)] + [poke(0, "GameState", "JobOffers", m)]
            out += [poke(rng.randrange(-10 ** 6, 10 ** 6), "Managers", m, f) for f in ("Funds", "Contracts", "PlayersBought", "PlayersSold")]
        out += [poke(rng.randrange(2), "GameState", "Options", i) for i in range(1, 5)]
        return out

    def order_of(s):
        return next(p[2] for p in s if p[:2] == ("data", data["ClubOrder"]))

    def players(clubs, listed=0.3):
        """Squads that own their players, some of them for sale, some at the end of a contract."""
        out = []
        for c in clubs:
            for i in range(1, 21):
                n = 20 * c + i
                there = rng.random() < 0.9
                out += [poke(n if there else 0, "Clubs", c, "Squad", i), poke(c, "Players", n, "Club"), poke(rng.randrange(14), "Players", n, "OwnPosition"),
                        poke(rng.randrange(14), "Players", n, "Position"), poke(rng.choice((16, 17, 18, 21, 24, 27, 30, 33, 38)), "Players", n, "Age"),
                        poke(rng.choice((0, 1, 2)) if rng.random() < listed else 1, "PlayerRecords", n, "ContractStatus"),
                        poke(rng.choice((0, 0, 1, 1, 2, 10, 11, 11, 40)), "PlayerRecords", n, "ContractWeeks"), poke(rng.choice((-1, 0, 1, 9)), "PlayerRecords", n, "Energy"),
                        poke(rng.randrange(1, 33), "PlayerRecords", n, "Confidence"), poke(rng.choice((8, 9, 10, 32)), "PlayerRecords", n, "Fitness"),
                        poke(rng.choice((1, 1, 5)), "PlayerNations", n), poke(rng.randrange(80, 200), "Players", n, "Skill")]
            out.append(poke(rng.choice((11, 14, 15, 18, 19, 20)), "Clubs", c, "SquadCount"))
        return out

    def case(name, args, pokes, *keys):
        return name, list(args), list(pokes), dict(
            devices=dict(keys=[(rng.choice((0, 1)), ord(k) if isinstance(k, str) else k) for k in keys], end=True),
            stubs=True, answers=rng.randrange(1 << 30), ticks=rng.randrange(1 << 20), df=rng.random() < 0.3)

    some = lambda n: [rng.randrange(1, 177) for _ in range(n)]
    nobody = [("heap", base("Clubs") + 62 * c, bytes(40)) for c in range(176)]          # empty squads

    # ---- the market and the scout ----
    for turn in range(3 * rounds):
        clubs = [rng.choice((0, 17, 17)), rng.choice((0, 33, 33))]
        s = state(clubs) + (nobody if rng.random() < 0.6 else []) + players({17, 33, *some(12)})
        keys = [rng.choice((DOWN, DOWN, UP, END, HOME, PAGE_DOWN, PAGE_UP, ENTER, ENTER, INSERT, LEFT, RIGHT, "y")) for _ in range(rng.randrange(1, 25))]
        yield case("ShowTransferMarket", (), s, *keys, ESC, ESC, "n", ESC, ESC, ESC)
    for club in (17, 33, 99):
        for active in ((17, 33), (0, 33), (33, 0)):
            for open_ in (0, 1):
                s = state(active) + players((17, 33, 99)) + [poke(open_, "ArchiveOpen"), poke(rng.choice((1, 5, 20)), "SkillsLine"), poke(rng.randrange(80, 250), "Players", 20 * club + 5, "Skill")]
                offer = [rng.choice(range(5, 13)) for _ in range(12)]
                yield case("ShowSquad", (club,), s, UP, ENTER, *offer, INSERT, ENTER, RIGHT, ENTER, "y", ENTER, "n", ESC, ENTER, ESC, ESC, ESC, ESC)
    for turn in range(10 * rounds):         # offers for players of both managers, of strong and weak clubs, bought into full and free squads
        club = rng.choice((33, 33, 99, 120))
        active = rng.choice((1, 2))
        s = state((17, 33) if active == 1 else (33, 17)) + players((17, 33, 99, 120)) + [poke(0, "ArchiveOpen"), poke(5, "SkillsLine"), poke(active, "GameState", "ActiveManager")]
        n = 20 * club + 5
        s += [poke(n, "Clubs", club, "Squad", 5), poke(rng.randrange(80, 256), "Players", n, "Skill"), poke(rng.choice((14, 20)), "Clubs", club, "SquadCount"),
              poke(rng.choice((0, 1, 2)), "PlayerRecords", n, "ContractStatus")]
        if club == 33 and rng.random() < 0.4:
            s += [poke(0, "Clubs", club, "Squad", 5), poke(n, "GameState", "SecondSquad", 3 - active, 2), poke(6, "SkillsLine"), poke(n, "Clubs", 33, "Squad", 6)]
        if rng.random() < 0.4:
            s += [poke(20 * 17 + i, "Clubs", 17, "Squad", i) for i in range(1, 21)]
        keys = [rng.choice((6, 8, 9, 10, 10, 11, 11, 12, 5, 7)) for _ in range(rng.randrange(1, 9))]
        yield case("ShowSquad", (club,), s, ENTER, *keys, ENTER, rng.choice("yn"), *[rng.choice((11, ENTER, "y")) for _ in range(12)], ESC, ESC, ESC)
    for step in (HOME, END) * 6:                    # a hundred thousand up or down at a time, to the ends of the offer
        yield case("ShowSquad", (99,), state((17, 33)) + players((99,)) + [poke(1, "SkillsLine"), poke(1981, "Clubs", 99, "Squad", 1)], ENTER, *[step] * 390, UP, DOWN, ESC, ESC)
        near = [poke(1, "SkillsLine"), poke(1981, "Clubs", 99, "Squad", 1), poke(255, "Players", 1981, "Skill"), poke(5, "Players", 1981, "OwnPosition"), poke(20, "Players", 1981, "Age"),
                poke(22, "Players", 1981, "PeakAge"), poke(0, "Clubs", 99, "Division")]
        yield case("ShowSquad", (99,), state((17, 33)) + players((99,)) + near, ENTER, *[step] * (1010 if step == HOME else 390), UP, DOWN, ESC, ESC)
    alone = nobody + [poke(0, "GameState", "SecondSquad", m, i) for m in (1, 2) for i in range(1, 21)]
    yield case("ShowTransferMarket", (), state((17, 33)) + alone, ENTER, DOWN, LEFT, INSERT, ESC)
    for turn in range(60):                      # from the other manager's second squad
        n = 20 * 33 + 5
        s = state((17, 33)) + alone + [poke(n, "GameState", "SecondSquad", 2, 2), poke(33, "Players", n, "Club"), poke(2, "PlayerRecords", n, "ContractStatus"), poke(25, "Players", n, "Age"),
                                       poke(1, "GameState", "ActiveManager"), poke(1, "Clubs", 17, "Division"), poke(2, "Clubs", 33, "Division")]
        if turn % 2:
            s += [poke(9, "Clubs", 17, "Squad", i) for i in range(1, 21)]
        yield case("ShowTransferMarket", (), s, ENTER, ENTER, "y", ENTER, "y", ESC, ESC, ESC)
    for turn in range(4 * rounds):
        clubs = (rng.choice((0, 17, 17, 17)), rng.choice((0, 33)))
        s = state(clubs) + nobody + players({17, 33, *some(10)}) + [poke(rng.choice((0, 617, 633)), "Clubs", c, "Staff", 3) for c in (17,)]
        s += [poke(rng.choice((0, 20 * i + 3)), "GameState", "SecondSquad", m, i) for m in (1, 2) for i in range(1, 21)]
        generous = rng.random() < 0.6
        for m in (1, 2):
            s += [poke(1 if generous else rng.randrange(2), "GameState", "ScoutSearch", m, i) for i in range(1, 38)]
        keys = [rng.choice((UP, DOWN, LEFT, RIGHT, ENTER, ENTER, HOME, END)) for _ in range(rng.randrange(0, 20))]
        yield case("UseScout", (), s, *keys, *([HOME] + [DOWN] * 28), ENTER, *[rng.choice((UP, DOWN, INSERT, PAGE_DOWN, END, ENTER)) for _ in range(5)], ESC, ESC, "x", ESC, ESC, ESC)
    for line in range(1, 38):
        for on in (0, 1):
            s = state((17, 33)) + [poke(1, "GameState", "ScoutSearch", m, i) for m in (1, 2) for i in range(1, 38)] + [poke(on, "GameState", "ScoutSearch", m, line) for m in (1, 2)]
            yield case("UseScout", (), s, HOME, *([DOWN] * (line - 1)), ENTER, ENTER, LEFT, RIGHT, ESC, ESC)

    # ---- statistics and tables ----
    def table():
        out = []
        for c in range(1, 177):
            points, goals = rng.choice((0, 3, 4, 4, 4, 7, rng.randrange(100))), rng.choice((1, 5, 5, 9))
            out += [poke(points, "LeagueTable", c, "Points"), poke(goals, "LeagueTable", c, "GoalsFor"), poke(rng.choice((1, 5, 5, 9, 300)), "LeagueTable", c, "GoalsAgainst")]
        for g in range(1, 9):
            out += [poke(rng.choice((0, 3, 3, 4)), "GroupTables", g, "Points"), poke(rng.choice((1, 5, 5, 9)), "GroupTables", g, "GoalsFor"), poke(rng.choice((1, 5, 5)), "GroupTables", g, "GoalsAgainst")]
        return out + [poke(rng.choice((0, 0, c)), "GameState", "FormClubs", d, i) for d in range(5) for i in range(1, 5) for c in (rng.randrange(1, 177),)]
    for week in (0, 8, 9, 30):
        for clubs in ((17, 33), (0, 0), (0, 9)):
            for keys in ((), (ENTER, DELETE, BACKSPACE, UP, DOWN, PAGE_DOWN, HOME, END, "x")):
                yield case("ShowStatistics", (), state(clubs, week) + table() + players(some(8)), *keys, ESC)
    for browse in (0, 1):
        for keys in ((ESC,), (INSERT, ESC), (DOWN, ENTER, UP, PAGE_UP, DELETE, INSERT, END, ESC), ("x",)):
            for clubs in ((17, 33), (0, 0)):
                yield case("ShowLeagueTables", (browse,), state(clubs) + table(), *keys, ESC)
                for kind in (0, 0, 3):
                    s = state(clubs) + [poke(kind, "WeekKinds", 7)]
                    s += [("data", data["Entrants"], bytes(order_of(s)))]
                    for c in range(1, 177):
                        s += [poke(rng.choice((0, 0, 1)), "Fixtures", c, 7, "Kind"), poke(rng.choice((0x41, 0x40, 0x01)), "Fixtures", c, 7, "Venue"), poke(rng.randrange(1, 177), "Fixtures", c, 7, "Opponent")]
                    yield case("ShowLeagueResults", (7, browse), s, *keys, ESC)
    for week in (0, 7, 8, 11, 12, 21, 22, 23, 40):
        for keys in ((DOWN,) * 12, (UP,) * 12, ("l", "f", "U", "c", "E", "x"), (END, PAGE_DOWN, HOME, PAGE_UP, INSERT, ENTER, DELETE)):
            s = state(week=week) + table() + ([poke(0, "GroupClubs", 1)] if rng.random() < 0.3 else [])
            yield case("ShowCupResults", (), s, *keys, ESC)
    for first in (1, 17, 65, 81, 145, 161):
        yield case("DrawClubList", (first,), state())

    # ---- divisions, staff, jobs ----
    for season in (1, 2):
        for turn in range(rounds):
            s = state(season=season)
            order = order_of(s)
            for i in range(80):
                if rng.random() < 0.15:
                    s.append(poke(rng.choice((0, 1, 2, 3, 4, 5)), "Clubs", order[i], "Division"))
            few = {}
            for i, c in enumerate(order):       # no more than six move from one division to another
                pass
            yield case("SetDivisions", (), limit(s, order, poke, few), INSERT, ESC, ENTER)
    for manager in (1, 2):
        for club in (5, 50, 176):
            s = state((17, 33)) + players((club, 17, 33)) + [poke(rng.randrange(1, 200), "GameState", "ManagerStaff", manager)]
            yield case("StartAtClub", (manager,), state((club, club)) + players((club,)) + [poke(rng.randrange(-128, 128), "PlayerRecords", 20 * club + i, "Confidence") for i in range(1, 21)])
            yield case("LeaveClub", (manager,), s)
            for old in ((17, 33), (0, 0)):
                yield case("TakeJob", (manager, club), state(old) + [poke(17 if manager == 1 else 33, "GameState", "ManagerStaff", manager),
                                                                     poke(rng.choice((1, 176)), "Staff", 200 + club, "Ability"), poke(80, "Staff", club, "Ability"),
                                                                     poke(170, "Staff", 217, "Ability"), poke(170, "Staff", 233, "Ability"), poke(rng.choice((0, 217)), "Clubs", 17, "Staff", 1)])
    yield case("TakeJob", (1, 99), state((17, 33)) + [poke(0, "Clubs", 99, "Staff", 0)])
    # one unemployed manager only, before the random place the search starts at
    yield case("LeaveClub", (1,), state((17, 33)) + [poke(9 if i != 5 else 0, "Staff", i, "Club") for i in range(1, 201)])
    for turn in range(3 * rounds):
        s = state((17, 33)) + [poke(rng.randrange(1, 4), "StaffKind"), poke(rng.choice((1, 1, 170, 181)), "StaffTop"), poke(rng.randrange(1, 21), "StaffLine")]
        s += [poke(rng.choice((0, 17, 17, 33)), "Staff", rng.randrange(201, 801), "LastClub") for _ in range(300)]
        s += [poke(rng.choice((0, 217, 233)), "Clubs", c, "Staff", 1) for c in (17,)]
        keys = [rng.choice((UP, DOWN, DOWN, END, HOME, PAGE_DOWN, PAGE_UP, ENTER, ENTER, ENTER, LEFT, RIGHT, INSERT, DELETE, BACKSPACE, "y", "y", "n")) for _ in range(rng.randrange(1, 25))]
        yield case("ShowNewStaff", (), s, *keys, ESC, ESC, ESC, ESC)
    for own in (1, 2, 3):                    # sack one's own man, then hire another
        s = state((17, 33)) + [poke(own, "StaffKind"), poke(1, "StaffTop"), poke(1, "StaffLine"), poke(1, "GameState", "ActiveManager"), poke(2, "Clubs", 17, "Rank"), poke(1, "Clubs", 99, "Rank")]
        s += [poke(177, "Clubs", c, "Rank") for c in ()]
        yield case("ShowNewStaff", (), s, DOWN, ENTER, "y", ENTER, "y", ENTER, "n", DOWN, ENTER, "y", ESC, ESC, ESC)

    # ---- a new game and a week ----
    for turn in range(4):
        yield case("SetUpNewGame", (), state(season=turn % 2 or 255 if turn < 2 else rng.randrange(2, 9)) + ([poke(0, "GameState", "Season")] if turn == 0 else []), *([ESC] * 9))
    for season in (0, 1):                   # foreign clubs in front, and clubs without a chairman
        s = state(season=season or 1) + [poke(season, "GameState", "Season")]
        order = order_of(s)
        s += [poke(7, "ClubNations", c) for c in order[1:16:2]] + [poke(1, "Clubs", c, "Staff", 4) for c in ()]
        yield case("SetUpNewGame", (), s, *([ESC] * 9))
    for week in (24, 30, 36, 47):           # a computer club takes a manager's assistant
        s = state((17, 33), week) + nobody
        order = bytearray(order_of(s))
        order[32:48], order[48:64], order[64:80] = bytes([17] * 16), bytes([33] * 16), bytes([17] * 16)
        s += [("data", data["ClubOrder"], bytes(order))] + [poke(1, "Staff", n, "Ability") for n in range(1, 377)] + [poke(176, "Staff", n, "Ability") for n in (217, 233)]
        yield case("PlayWeek", (), s, *([ESC, "y", ESC, "n"] * 12))
    yield case("PlayWeek", (), state((17, 33), 57, season=3) + nobody + [poke(0, "Clubs", c, "Staff", 4) for c in range(1, 177, 5)], *([ESC, "y", ESC, "n"] * 12))
    for turn in range(80):                  # managers without a club, and offers from every place of the list
        yield case("PlayWeek", (), state((0, 0), rng.randrange(1, 48), 2) + nobody, *([ESC, "y", ESC, "n"] * 6))
    weeks = [w for w in range(58) for _ in range(3)] + [57] * 12
    for week in weeks:
        s = state((rng.choice((0, 17, 17)), rng.choice((0, 33, 33))), week) + nobody + players({17, 33, *some(10)}, 0.6) + table()
        s += [poke(rng.choice((0, 0, 20 * 17 + 3, 20 * 33 + 4)), "MenOfTheMatch", m) for m in (1, 2)]
        for m in (1, 2):
            s += [poke(rng.choice((0, 0, 9, 66)), "GameState", "JobOffers", m), poke(rng.choice((0, 19, 20, 20)), "GameState", "Targets", m, "Weeks"),
                  poke(rng.choice((week + 1, 3)), "GameState", "Targets", m, "Week"), poke(rng.choice((1, 60, 100)), "GameState", "Targets", m, "Value")]
            s += [poke(rng.choice((0, 0, 9 * i + m)), "GameState", "SecondSquad", m, i) for i in range(1, 21)]
        s += [poke(rng.choice((1, 3, 4, 16)), "Clubs", c, "Place") for c in (17, 33)] + [poke(rng.choice((1, 1, 5)), "Clubs", 33, "Division")]
        s += [poke(rng.choice((150, 176)), "Staff", n, "Ability") for n in range(1, 178)] + [poke(1, "GameState", "Options", 1)] * (rng.random() < 0.8)
        keys = [rng.choice((ESC, ESC, "y", "n", ENTER, INSERT)) for _ in range(12)]
        yield case("PlayWeek", (), s, *keys, *([ESC, "y", ESC, "n"] * 8))


def limit(pokes, order, poke, seen):
    """Leaves at most six clubs that come from or go to any division: the original has room for six."""
    old = {}
    where = {poke(0, "Clubs", c, "Division")[1]: c for c in order}
    for space, at, raw in pokes:
        if space == "heap" and at in where and len(raw) == 1:
            old[where[at]] = raw[0]
    out = list(pokes)
    for i, c in enumerate(order):
        new = i // 16 if i < 80 else None
        if new is None:
            out.append(poke(old.get(c, 6) if old.get(c, 6) >= 5 else 6, "Clubs", c, "Division"))
        elif old[c] != new:
            key = ("up", new) if old[c] > new else ("down", old[c])
            seen[key] = seen.get(key, 0) + 1
            if seen[key] > 6:
                out.append(poke(new, "Clubs", c, "Division"))
    return out
