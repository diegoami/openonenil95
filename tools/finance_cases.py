"""Test calls for the unit at 06E4. See career_cases.py for the keys and the stand-ins of other units' screens."""
import struct

STUBS = {"ShowCashflow": "", "DrawPlayerPanel": "w", "MakeContract": "www:b", "ArrangeFriendlies": "w", "CreatePlayer": "wwb",
         "MoveSkill": "w", "SetContract": "w", "FindReserve": "wp:0,12,13,14", "IsOverdrawn": "w:b"}
ESC, ENTER, UP, DOWN, PAGE_UP, PAGE_DOWN, INSERT, DELETE, BACKSPACE = 1, 2, 5, 6, 11, 12, 13, 14, 15


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def address(name, *steps):
        return ("heap" if world.where(name, *steps)[0] == "heap" else "ds"), world.where(name, *steps)[1]

    def state(clubs=None, week=None, count=2):
        order = list(range(1, 177))
        rng.shuffle(order)
        nations = [0] * 176
        for i, club in enumerate(order):
            nations[club - 1] = 1 if i < 96 and rng.random() < 0.95 or rng.random() < 0.1 else rng.randrange(2, 40)
        clubs = clubs or (order[rng.randrange(80)], rng.choice((0, order[rng.randrange(80)])))
        out = [poke(25, "TextRows"), poke(80 * 24 + 1, "BottomLine"), poke(80, "TextColumns"), poke(0, "ReportsFiles"), poke(0, "ArchiveOpen"),
               ("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["VisiblePage"][0])),
               ("data", data["KeptScreen"], struct.pack("<2H", 0, world.blocks["MatchView"][0])),
               ("data", data["ClubOrder"], bytes(order)), poke(1, "LeagueNation"), poke(1994, "LeagueYear"),
               ("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes(nations)),
               poke(clubs[0], "ManagerClubs", 1), poke(clubs[1], "ManagerClubs", 2),
               poke(rng.choice((1, 2)), "GameState", "ActiveManager"), poke(count, "GameState", "ManagerCount"), poke(rng.randrange(1, 9), "GameState", "Season"),
               poke(rng.randrange(1, 59) if week is None else week, "GameState", "Week"), poke(rng.randrange(65536), "RandSeed"),
               poke(rng.choice((0, 0, 1)), "DrawingCup"), poke(rng.randrange(2), "OtherPlayerView")]
        out += [poke(rng.randrange(177), "GameState", "EuroFinalists", i) for i in range(1, 7)]
        out += [poke(rng.randrange(1, 177), "GameState", "CupFinalists", i) for i in range(1, 5)]
        out += [poke(rng.randrange(1, 177), "GroupClubs", i) for i in range(1, 9)]
        out += [poke(i, "GroupOrder", i) for i in range(1, 9)]
        return out

    def case(name, args, pokes, *keys, result=None):
        return name, list(args), list(pokes), dict(
            devices=dict(keys=[(rng.choice((0, 1)), ord(k) if isinstance(k, str) else k) for k in keys], end=True),
            stubs=True, answers=rng.randrange(1 << 30), ticks=rng.randrange(1 << 20), df=rng.random() < 0.3, result=result)

    def fixture(club, week, kind=None, opponent=None, venue=None):
        out = []
        for value, field in ((kind, "Kind"), (opponent, "Opponent"), (venue, "Venue")):
            if value is not None:
                out.append(poke(value, "Fixtures", club, week, field))
        return out

    # ---- keys, tables ----
    for key in (*range(17), 0x0102, "x"):
        yield case("ReadPageKey", (), state(), key)
    for week in (8, 14, 18, 23, 25, 29, 31, 35, 41, 46):
        yield case("NextCupWeek", (week,), [], result="word")
    for n in range(1, 1000, 41):
        yield case("StaffSalary", (n,), [], result="long")

    # ---- the week's cash flow ----
    for turn in range(12 * rounds):
        club, week = rng.randrange(1, 177), rng.choice((1, 6, 12, 57, 58, 58, rng.randrange(1, 59)))
        s = state((club, rng.choice((0, 17, 33))), week, rng.choice((1, 2)))
        s += fixture(club, week, rng.choice((0, 0, 0, 1, 2, 3, 9, 10)), rng.choice((0, 9, 99, 99)), rng.choice((0x41, 0x80, 0x10)))
        s += [poke(rng.choice((0x01, 0x10, 0x11, 0x32)), "Results", club, week), poke(rng.randrange(7), "Clubs", club, "Division"),
              poke(rng.choice((1, 2, 3, 4, 16)), "Clubs", club, "Place"), poke(rng.choice((0, 801, 802)), "Clubs", club, "Staff", 4)]
        s += [poke(rng.choice((100, 170, 176)), "Staff", n, "Ability") for n in (801, 802)]
        for m in (1, 2):
            funds = rng.choice((0, -1, 1, -659, -660, -661, -10 ** 6, 5 * 10 ** 6, 99 * 10 ** 6, 99 * 10 ** 6 + 1, 98999999, 2 * 10 ** 8))
            s += [poke(funds, "Managers", m, "Funds")]
            s += [poke(rng.randrange(-1000, 10 ** 6), "Managers", m, f) for f in (
                "Gate", "PrizeMoney", "PlayersSold", "PlayersBought", "Contracts", "HandOut", "Sundries", "TotalIn", "Interest")]
        for i in range(1, 21):
            s += [poke(rng.choice((0, 7 * i)), "GameState", "SecondSquad", 1, i)]
        yield case("CloseWeek", (), s)

    # ---- cup draws and screens ----
    for turn in range(5):
        for cup, weeks in ((3, (8, 14, 18, 25, 31, 37)), (4, (23, 29, 35, 41, 46, 51))):
            for week in weeks:
                s = state()
                for c in range(1, 177):         # most clubs played the round before
                    for w in weeks:
                        s += fixture(c, w, rng.choice((cup, cup, 1)), rng.choice((0, c % 176 + 1, c % 176 + 1)))
                yield case("DrawDomesticCup", (week, cup), s, INSERT, ESC)
        for cup, weeks in ((6, (20, 27, 57)), (7, (20, 27, 39, 48)), (8, (20, 27, 39, 48))):
            for week in weeks:
                s = state()
                for c in range(1, 177):
                    for w in (10, 12, 20, 22, 27, 33, 39, 43, 48, 53):
                        # no more than eight clubs can win a group place: the original has room for eight
                        s += fixture(c, w, rng.choice((cup, cup, cup, 1)) if cup != 6 or w != 20 or c % 22 == 5 else 1, rng.choice((0, c % 176 + 1, c % 176 + 1)))
                s += [poke(rng.randrange(0, 13), "GroupTables", i, "Points") for i in range(1, 9)]
                yield case("DrawEuropeanCup", (week, cup), s, ENTER)
        for season in (1, 2) * 12:
            s = state() + [poke(season, "GameState", "Season")]
            s += [poke(rng.choice((0, 0, 0, 0, 0, 6, 7, 8)), "Clubs", c, "EuropeanCup") for c in range(1, 177)]
            yield case("StartFixtures", (), s)
    s = state() + [("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes([1] * 90 + [2] * 40 + [3] * 46))]
    yield case("StartFixtures", (), s)          # too few nations: a second pass without the limit
    for cup in (3, 4, 6, 7, 8):
        for week in (0, 11, 12, 13, 14, 18, 21, 22, 23, 29, 31, 32, 33, 34, 41, 42, 43, 46, 52, 53, 57, 58):
            clubs = {rng.randrange(1, 177) for _ in range(20)}
            s = state(week=week) + [poke(rng.choice((0, 1)), "DrawingCup"), poke(rng.choice((0, 5)), "WeekKinds", week)]
            for c in range(1, 177):
                for w in (14, 18, 20, 25, 27, 29, 31, 35, 37, 39, 41, 46, 48, 51, 57):
                    s += fixture(c, w, cup if c in clubs else 1)
                    if c in clubs:
                        s += fixture(c, w, None, rng.choice((0, 9, 77, rng.choice(sorted(clubs)))), rng.choice((0, 1, 2, 0x41, 0x40, 0x42)))
            if rng.random() < 0.3:
                s += [poke(0, "GroupClubs", i) for i in (1, 5)]
            yield case("ShowCup", (cup, rng.choice((0, 1, 1))), s, INSERT, ENTER)
    for wait in (0, 1):
        for many in (0, 1):
            s = state()
            for c in range(1, 177):
                for w in (10, 12, 30):
                    s += fixture(c, w, 7 if many and c < 60 or c % 9 == 0 else 1, None, rng.choice((0x41, 0x01, 0x40)))
            yield case("ShowWeekGames", (30, 7, wait), s, ENTER)
            yield case("ShowTwoWeeks", (7, wait), s, INSERT, INSERT, ESC)

    # ---- histories and records ----
    for club in range(1, 177, 9):
        for managers in ((club, 9), (9, club), (9, 5)):
            s = state(managers)
            for field in ("RecordWin", "RecordDefeat"):
                s += [poke(rng.choice((0, 9, 176)), "ClubHistories", club, field, "Opponent"), poke(rng.randrange(7), "ClubHistories", club, field, "Division")]
            for field in ("TopSeason", "TopTotal", "MostGames"):
                s += [poke(rng.choice((0, 1, 30, 65000)), "ClubHistories", club, field, "Count"), poke(rng.randrange(14), "ClubHistories", club, field, "Position"),
                      poke(rng.randrange(1, 3921), "ClubHistories", club, field, "Player")]
            empty = rng.random() < 0.2          # nobody to break a record of 0
            s += [poke(rng.choice((0, 5 * i)) * (not empty), "Clubs", club, "Squad", i) for i in range(1, 21)]
            if empty:
                s += [poke(0, "ClubHistories", club, f, "Count") for f in ("TopSeason", "TopTotal", "MostGames")]
                s += [poke(0, "GameState", "SecondSquad", m, i) for m in (1, 2) for i in range(1, 21)]
            yield case("ShowTeamHistory", (club,), s)
    for turn in range(rounds):
        s = state((rng.choice((0, 17)), rng.choice((0, 33))), 58, rng.choice((1, 2)))
        s += [poke(rng.randrange(1, 177), "GameState", "EuroFinalists", i) for i in range(1, 7)]
        for c in range(1, 177, 3):
            points, goals = rng.randrange(120), rng.randrange(150)
            s += [poke(points, "LeagueTable", c, "Points"), poke(points + rng.choice((-1, 0, 1)), "ClubHistories", c, "MostPoints"),
                  poke(goals, "LeagueTable", c, "GoalsFor"), poke(goals + rng.choice((-1, 0, 1)), "ClubHistories", c, "MostGoals")]
        space, at, _ = world.where("Clubs", 1, "Division")
        s.append((space, at - 62 + 65536, bytes([3])))      # club 0, by wrapping round: the loser's place stays empty when both sides won
        yield case("RecordSeason", (), s)
    for turn in range(3 * rounds):
        s = state(week=58)
        order = next(p[2] for p in s if p[:2] == ("data", data["ClubOrder"]))
        division = {c: min(i // 16, 5) if i < 80 else rng.choice((0, 5, 6)) for i, c in enumerate(order)}
        s += [poke(rng.choice((0, 0, 1, division[c])) if i < 17 and rng.random() < 0.1 else division[c], "Clubs", c, "Division") for i, c in enumerate(order)]
        finalists = [rng.choice((0, order[rng.randrange(90)], order[rng.choice((0, 13, 14, 15, 32, 34, 31, 29))])) for _ in range(6)]
        s += [poke(f, "GameState", "EuroFinalists", i + 1) for i, f in enumerate(finalists)]
        yield case("StartNewOrder", (), s)

    # ---- squads ----
    squad_at = lambda club: address("Clubs", club, "Squad")
    for club in (1, 17, 176):
        for slot in (1, 11, 20):
            yield case("SignPlayer", (99, club, slot, squad_at(club)), state())
    for turn in range(12 * rounds):
        club, count = rng.randrange(1, 177), rng.choice((13, 14, 14, 15, 18, 20))
        slot = rng.randrange(1, count + 1)
        s = state() + [poke(count, "Clubs", club, "SquadCount"), poke(rng.randrange(7), "Clubs", club, "Division")]
        for i in range(1, 21):
            n = 100 * i + 7
            s += [poke(n if i <= count and (i == slot or rng.random() < 0.95) else 0, "Clubs", club, "Squad", i),
                  poke(rng.choice((0, 0, 1, 5, 13)), "Players", n, "OwnPosition"), poke(rng.choice((0, 1, 5, 13)), "Players", n, "Position")]
        yield case("RemovePlayer", (100 * slot + 7, club), s)
    for answer in ("y", "n", "Y", "N", ESC):
        yield case("AskAboutPlayer", (("ds", data["NoLongerYouthScreen"]), ("ds", data["OfferContractLine"]), 77), state(), "a", INSERT, INSERT, "q", answer, result="byte")
    for turn in range(4):
        managers = ((17, 33), (17, 0), (0, 0), (0, 99))[turn]
        s = state(managers)
        for c in {17, 33, 99, *range(1, 177, 11)}:
            for i in range(1, 21):
                n = 20 * c + i
                peak = rng.randrange(22, 32)
                s += [poke(n if rng.random() < 0.9 else 0, "Clubs", c, "Squad", i), poke(c, "Players", n, "Club"), poke(peak, "Players", n, "PeakAge"),
                      poke(rng.choice((peak + 4, peak + 5, peak + 6, peak + 3, 16, 17, 18, 25)), "Players", n, "Age"),
                      poke(rng.choice((0, 1, 1, 2)), "PlayerRecords", n, "ContractStatus")]
        for m in (1, 2):
            s += [poke(rng.choice((0, 9 * i + m)), "GameState", "SecondSquad", m, i) for i in range(1, 21)]
        keys = [rng.choice(("y", "n", INSERT, ESC, "z")) for _ in range(250)]
        yield case("AgePlayers", (), s, *keys)
    for status in (0, 1, 2):
        for price in (0, 1, 1000, 999999999, -8, 750001):
            yield case("RaisePrice", (77, address("Managers", 1, "Funds")), state() + [poke(price, "Managers", 1, "Funds"), poke(status, "PlayerRecords", 77, "ContractStatus")])
    for skill in (0, 1, 20, 80, 160, 250, 255):
        for keys in ((ESC,), (ENTER, "x", ESC), (UP,) * 9 + (ENTER, "x"), (DOWN,) * 9 + (INSERT, ENTER, "x", ESC), (INSERT, 7, 8, 9, 10, "q", UP, ENTER, "x", ESC)):
            yield case("OfferTrialContract", (77,), state() + [poke(skill, "Players", 77, "Skill")], *keys, result="byte")
    for turn in range(12 * rounds):
        club = rng.randrange(1, 177)
        s = state((club, 33), rng.choice((1, 4, 5, 30)))
        n = rng.choice((0, 1, 5, 14, 20))
        s.append(poke(n, "TransferCount"))
        s += [poke(rng.choice((14, 15, 18, 19)), "Clubs", c, "SquadCount") for c in range(1, 177)]
        for i in range(1, n + 1):
            player, seller = 40 * i + 3, rng.choice((club, 33, 9 * i))
            slot = rng.randrange(1, 15)
            p = rng.randrange(14)
            s += [poke(player, "TransferList", i), poke(seller, "Players", player, "Club"), poke(p, "Players", player, "OwnPosition"),
                  poke(rng.randrange(80, 256), "Players", player, "Skill"), poke(rng.choice((0, 1, 9)), "PlayerRecords", player, "ContractWeeks"),
                  poke(rng.choice((0, 1, 2)), "PlayerRecords", player, "ContractStatus")]
            if rng.random() < 0.7:
                s.append(poke(player, "Clubs", seller, "Squad", slot))
            elif seller in (club, 33):
                s.append(poke(player, "GameState", "SecondSquad", 1 if seller == club else 2, slot))
        keys = [rng.choice(("y", "n", INSERT, ESC, "x", "Y", "N")) for _ in range(60)]
        yield case("SellListed", (), s, *keys)
    for turn in range(3):                       # a week with more sales than TRANSFER NEWS has lines
        s = state((17, 33), 30) + [poke(40, "TransferCount"), ("heap", 16 * (world.blocks["ClubNations"][0] - worlds.HEAP), bytes([1] * 176))]
        for c in range(1, 177):
            s += [poke(14, "Clubs", c, "SquadCount"), poke(107, "Clubs", c, "Rank")]
            s += [poke(20 * c + i, "Clubs", c, "Squad", i) for i in range(1, 15)] + [poke(5, "Players", 20 * c + i, "OwnPosition") for i in range(1, 15)]
        for i in range(1, 41):
            n = 20 * (4 * i + 1) + 13
            s += [poke(n, "TransferList", i), poke(4 * i + 1, "Players", n, "Club"), poke(rng.choice((9, 0)), "Players", n, "OwnPosition"), poke(150, "Players", n, "Skill")]
        yield case("SellListed", (), s, *("y" * 30))
    for _ in range(3):                                      # the contracts of a whole squad run out, some are not renewed
        s = state((17, 33))
        for n in range(341, 361):
            s += [poke(n, "Clubs", 17, "Squad", n - 340), poke(17, "Players", n, "Club"), poke(30, "Players", n, "PeakAge"), poke(24, "Players", n, "Age"), poke(1, "PlayerRecords", n, "ContractStatus")]
        yield case("AgePlayers", (), s, *[rng.choice(("y", "y", "n", ESC)) for _ in range(250)])
