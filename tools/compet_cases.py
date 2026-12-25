"""Test calls for the unit at 1B51. See helper_cases.py for the keys. It calls no other unit of the game that
could stand in; only the block for the surnames is not reserved again."""
import struct

STUBS = {"ReserveMemory": "pw"}
ESC, ENTER, UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN, INSERT, DELETE = 1, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14
NAMES = {19: "NIRE", 62: "USA-", 46: "ELSA"}               # how nations with points and blanks name their league files


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    base = lambda name: 16 * (world.blocks[name][0] - worlds.HEAP)
    SPARE = base("ManagerBlocks") + 12000                   # room for a string result or a variable

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def text(value, size=16):
        value = value.encode("latin-1") if isinstance(value, str) else value
        return bytes([len(value)]) + value.ljust(size - 1, b"\0")

    def state(clubs=None, week=None):
        order = list(range(1, 177))
        rng.shuffle(order)
        ranks = list(range(1, 177))
        rng.shuffle(ranks)
        clubs = clubs or (rng.randrange(1, 177), rng.choice((0, rng.randrange(1, 177))))
        out = [poke(25, "TextRows"), poke(80 * 24 + 1, "BottomLine"), poke(80, "TextColumns"), poke(0, "ReportsFiles"), poke(rng.choice((0, 1)), "KeepsBottomLine"),
               ("data", data["DisplayPage"], struct.pack("<2H", 0, world.blocks["VisiblePage"][0])),
               ("data", data["ClubOrder"], bytes(order)), poke(clubs[0], "ManagerClubs", 1), poke(clubs[1], "ManagerClubs", 2),
               poke(rng.choice((1, 2)), "GameState", "ActiveManager"), poke(rng.randrange(1, 58) if week is None else week, "GameState", "Week"),
               poke(rng.randrange(65536), "RandSeed"), poke(rng.choice((2, 3)), "PointsForWin"), poke(rng.choice((9, 9, 5)), "LeagueNation"), poke(1994, "LeagueYear"),
               poke(rng.randrange(65536), "LastKey"), poke(0, "KeyCopy"), poke(rng.choice((0, 1)), "ResetSkills"),
               ("data", data["GamePath"], text("C:\\GAMES\\", 69) + text("SAVE1.1-0", 13)), ("data", data["SavePath"], text("C:\\GAMES\\SAVE1.1-0", 81))]
        out += [poke(r, "Clubs", c + 1, "Rank") for c, r in enumerate(ranks)]
        out += [poke(rng.choice((9, 9, 9, rng.randrange(1, 40))), "ClubNations", c) for c in clubs if c]
        for m in (1, 2):
            out += [poke(rng.choice((-1, 1)) * rng.randrange(10 ** rng.randrange(1, 8)), "Managers", m, f) for f in ("Funds", "Contracts", "PlayersBought", "PlayersSold")]
            out += [poke(rng.randrange(1, 1001), "GameState", "ManagerStaff", m)]
        out += [poke(rng.randrange(2), "GameState", "Options", i) for i in range(1, 5)]
        return out

    def players(club, squads=()):
        """A squad of twenty with all sorts of players, some places empty."""
        out = []
        places = [("Clubs", club, "Squad")] + [("GameState", "SecondSquad", m) for m in squads]
        full = rng.random() < 0.4
        for k, place in enumerate(places):
            for i in range(1, 21):
                n = 20 * club + 40 * k + i
                there = full or rng.random() < 0.85
                out += [poke(n if there else 0, *place, i), poke(rng.choice((15, 17, 18, 19, 21, 24, 27, 30, 33, 38)), "Players", n, "Age"), poke(club, "Players", n, "Club"),
                        poke(rng.randrange(14), "Players", n, "OwnPosition"), poke(rng.randrange(14), "Players", n, "Position"), poke(rng.randrange(1, 17), "Players", n, "Nature"),
                        poke(rng.randrange(80, 256), "Players", n, "Skill"), poke(rng.choice((0, 0, 1, 1, 30)), "PlayerRecords", n, "ContractWeeks"),
                        poke(rng.randrange(4), "PlayerRecords", n, "ContractStatus"), poke(rng.choice((0, 5, 20, 32)), "PlayerRecords", n, "Energy"),
                        poke(rng.choice((0, 0, 0, 1, 1, rng.randrange(256))), "PlayerRecords", n, "Flags"), poke(rng.choice((1, 16, 32)), "PlayerRecords", n, "Confidence")]
        out.append(poke(rng.choice((14, 16, 18, 20, 25)), "Clubs", club, "SquadCount"))
        return out

    def case(name, args=(), pokes=(), result=None, keys=(), **more):
        devices = dict(keys=[(rng.choice((0, 1)), ord(k) if isinstance(k, str) else k) for k in keys], end=True, **more)
        return name, list(args), list(pokes), dict(devices=devices, stubs=True, result=result, answers=1, ticks=rng.randrange(1 << 20), df=rng.random() < 0.3)

    spare = ("heap", SPARE)
    club = lambda: rng.randrange(1, 177)
    player = lambda: rng.randrange(1, 3921)
    many = range(4 * rounds)
    few = range(rounds)

    def player_state(n):
        return [poke(rng.randrange(256), "Players", n, "PeakSkill"), poke(rng.randrange(1, 17), "Players", n, "Nature"), poke(rng.choice((2, 253, 255, rng.randrange(256))), "Players", n, "Skill"),
                poke(rng.choice((14, 16, 17, 18, 20, 21, 22, 24, 25, 28, 29, 31, 32, 34, 36, 40, 47)), "Players", n, "Age"), poke(rng.randrange(14), "Players", n, "Position"),
                poke(rng.randrange(14), "Players", n, "OwnPosition"), poke(rng.choice((0, 1, 1, 15, 32, 60)), "PlayerRecords", n, "Energy"),
                poke(rng.choice((0, 0, 0, 1, rng.randrange(256))), "PlayerRecords", n, "Flags"), poke(rng.choice((1, 20, 31, 32, 32)), "PlayerRecords", n, "Confidence"),
                poke(rng.choice((0, 9, 100, 700)), "PlayerRecords", n, "CareerGoals"), poke(rng.choice((0, 9, 100, 700)), "PlayerRecords", n, "CareerGames"),
                poke(rng.randrange(65536), "RandSeed"), poke(rng.randrange(7), "Clubs", 1 + n % 176, "Division"), poke(rng.choice((0, 1 + n % 176)), "Players", n, "Club")]

    # ---- numbers without a screen ----
    for n in range(256):
        yield case("NationRating", (n,), result="word")
    for name in ("Hardness", "IsRightFooted", "IsOutOfPosition", "CannotPlay", "SkillGuess"):
        for _ in many:
            n = player()
            yield case(name, (n,), player_state(n), "byte")
    yield case("CannotPlay", (0,), result="byte")
    for name in ("HeightOf", "Leadership", "WageOf", "PriceOf"):
        for _ in many:
            n = rng.randrange(257) if name == "WageOf" else player()
            yield case(name, (n,), player_state(n), "long" if name in ("WageOf", "PriceOf") else "word")
    for name in ("MoveSkill", "GiveSafeOrders", "SetPlayerInstructions", "RestPlayer", "SetContract", "ErasePlayer"):
        for _ in many:
            n = player()
            yield case(name, (n,), player_state(n))
    for _ in many:
        n = player()
        yield case("PlayerStrength", (n, rng.randrange(2)), player_state(n), "word")
        yield case("NameColour", (n, rng.randrange(14)), player_state(n), "byte")
        yield case("GiveContract", (n, rng.randrange(256), rng.randrange(256), rng.randrange(2)))
        yield case("AddToList", (n,), [poke(rng.choice((0, 7, 398, 399, 400, 401)), "TransferCount")])
        c = club()
        s = state() + [poke(rng.choice((0, 1, 3, 4, 16)), "Clubs", c, "Place")]
        yield case("IsAboveClub", (n, c), s + [poke(rng.randrange(256), "Players", n, "Skill")], "byte")
        yield case("IsTooGood", (n, c), s + [poke(rng.randrange(256), "Players", n, "Skill")], "byte")
        for name, result in (("Strength", "word"), ("ClubTarget", "word"), ("GroundCosts", "long"), ("StartingFunds", "long"), ("OverdraftLimit", "long"),
                             ("DirectorsGift", "long"), ("CoachingBonus", "word"), ("ClubColour", "byte"), ("IsManaged", "byte"), ("InLeagueNation", "byte")):
            yield case(name, (c,), s, result)
        yield case("ChangeStaffRatings", (c, rng.randrange(-200, 200) & 0xFFFF), s + [poke(rng.choice((0, 5)), "Clubs", c, "Staff", rng.randrange(2))])
        yield case("RaiseRating", (c, rng.randrange(10)), s)
        staff = rng.randrange(1, 1001)
        yield case("WouldEmploy", (staff, c), s + [poke(rng.choice((0, c)), "Staff", staff, "LastClub"), poke(rng.randrange(1, 177), "Staff", staff, "Ability")], "byte")
        yield case("IsFreeWeek", (c, rng.randrange(1, 59)), s, "byte")
        yield case("ReplacementsLeft", (rng.randrange(2),), [("data", data["SubstitutesLeft"], bytes([rng.randrange(4), rng.randrange(4)])), poke(rng.randrange(2), "Competitive"),
                                                              ("data", data["KeeperReplaced"], bytes([rng.randrange(2), rng.randrange(2)]))], "word")
    def near_limit(c, spare_money):
        """Funds that far above the overdraft of a club."""
        ability, rank, place = rng.randrange(1, 177), rng.randrange(1, 150), rng.randrange(1, 17)
        limit = int((ability + 193 - rank - place) / 2) * 20000
        return [poke(900, "Clubs", c, "Staff", 4), poke(ability, "Staff", 900, "Ability"), poke(rank, "Clubs", c, "Rank"), poke(place, "Clubs", c, "Place"), poke(spare_money - limit, "Managers", 1, "Funds"),
                *[poke(0, "Managers", 1, f) for f in ("Contracts", "PlayersBought", "PlayersSold")]]

    for more in (-30000, -1, 0, 1, 30000):
        for _ in range(4):
            c = club()
            yield case("IsOverdrawn", (1,), state((c, 0)) + near_limit(c, more), "byte")
            yield case("IsMoneyRefused", (1, 0, 5000), state((c, 0)) + near_limit(c, more - 15000), "byte", keys=(ESC,))
            yield case("ShowCashflow", (), state((c, 0)) + near_limit(c, 500000 + more) + [poke(1, "GameState", "ActiveManager"), poke(0, "Managers", 1, "ExtensionWeeks"), poke(80, "GroundSizes", c)],
                       keys=(INSERT, DOWN, ENTER, ESC, ESC))
    for _ in many:
        c = club()
        s = state((c, club())) + players(c, (1, 2))
        yield case("SquadSlot", (20 * c + rng.randrange(1, 30), ("heap", base("Clubs") + 62 * (c - 1))), s, "word")
        yield case("FreeSlot", (("heap", base("Clubs") + 62 * (c - 1)),), s, "word")
        yield case("DropPlayer", (("heap", base("Clubs") + 62 * (c - 1)), rng.randrange(1, 21)), s)
        yield case("BestReserve", (("heap", base("Clubs") + 62 * (c - 1)), rng.choice((11, 12, 16, 20)), rng.randrange(14)), s, "word")
        yield case("AddUpTeam", (c, rng.randrange(2), rng.randrange(2)), s + [poke(rng.choice((0, 1)), "Clubs", c, "Division")])
        yield case("IsSquadFull", (rng.choice((1, 2)),), s, "byte", keys=(ESC,))
        yield case("IsOverdrawn", (rng.choice((1, 2)),), s, "byte")
        yield case("IsMoneyRefused", (1, *divmod(rng.randrange(10 ** rng.randrange(3, 8)), 65536)), s, "byte", keys=(ESC,))
        yield case("HasEnoughPlayers", (1,), s + [poke(rng.choice((25, 60)), "Players", 20 * c + 40 * k + i, "Age") for k in (0, 1) for i in range(1, 21) if rng.random() < 0.8]
                   + [poke(rng.choice((1, 1, 1, 0)), "PlayerRecords", 20 * c + 40 * k + i, "ContractWeeks") for k in (0, 1) for i in range(1, 21)], "byte")
        yield case("PickTeam", (("heap", base("Clubs") + 62 * (c - 1)), rng.choice((c, 0, 5))), s)
        yield case("CheckRecords", (20 * c + 3, c, rng.randrange(2), rng.choice((1, 2)), club()), s + player_state(20 * c + 3)
                   + [poke(rng.choice((0, 10, 60000)), "ClubHistories", c, f, "Count") for f in ("TopSeason", "TopTotal", "MostGames")])
        yield case("AddTransfer", (20 * c + 3, rng.choice((c, 5)), 1, club()), s)

    # ---- results ----
    for turn in range(12 * rounds):
        c, other, week, second = club(), club(), rng.randrange(1, 58), rng.randrange(1, 58)
        s = state((c, rng.choice((0, other))), week=week) + [poke(rng.choice((0, 0x11, 0x21, 0x12, 0x32, 0x23, rng.randrange(256))), "Results", x, w) for x in (c, other) for w in (week, second)]
        for w in (week, second):
            away = rng.randrange(2)
            s += [poke(other, "Fixtures", c, w, "Opponent"), poke(c, "Fixtures", other, w, "Opponent"), poke(rng.choice((0, 4, 8, 1)) * 16 + away, "Fixtures", c, w, "Venue"),
                  poke(rng.choice((0, 4, 8)) * 16 + 1 - away, "Fixtures", other, w, "Venue")]
        s += [poke(rng.choice((0, 3, 5)), "WeekKinds", week)]
        yield case("IsWinner", (c, week), s, "byte")
        yield case("IsDraw", (c, week), s, "byte")
        yield case("IsGroupWeek", (week,), s, "byte")
        yield case("AddLegs", (c, week, second, spare), s)
        yield case("IsLevelOnAwayGoals", (c, week, second), s, "byte")
        yield case("IsAggregateWinner", (c, week, second), s, "byte")
        if turn % 3 == 0:
            yield case("DrawGame", (c, week, rng.randrange(1, 25), 39), s)
            yield case("DrawTwoLegs", (c, week, second, spare, 39), s + [("heap", SPARE, bytes([rng.randrange(2, 23), 0]))])
            yield case("DrawResult", (rng.randrange(256), rng.randrange(1, 25), rng.randrange(8, 70)), s)
            if c != other:
                runs = [poke(rng.randrange(12), "ClubHistories", x, f, i) for x in (c, other) for f in ("Wins", "Defeats", "WithoutWin", "WithoutDefeat") for i in (0, 1)]
                runs += [poke(rng.randrange(12), "GameState", "FormGames", d, k) for d in range(5) for k in range(1, 5)] + [poke(rng.randrange(5), "Clubs", x, "Division") for x in (c, other)]
                yield case("CountLeagueGame", (c, week), s + runs)
                group = [c, other] + [x for x in range(1, 177) if x not in (c, other)][:6]
                rng.shuffle(group)
                yield case("CountGroupGame", (c, week), s + [("data", data["GroupClubs"], bytes(group))])
            yield case("ToggleMarked", (rng.choice((c, club())),), s + [poke(week - 1, "GameState", "Week"), poke(rng.choice((17, c)), "ManagerClubs", 1)])
        yield case("PayCupPrize", (rng.choice((1, 2)), week, kind := rng.randrange(3, 9)), s + [poke(rng.choice((kind, 3)), "Fixtures", x, week, "Kind") for x in (c, other)])
    for kind in range(11):
        for week in range(1, 59):
            yield case("CupTitle", (spare, kind, week))
            for own in (5, kind):
                yield case("CompetitionText", (spare, kind, week), [poke(own, "WeekKinds", week)])
    for year in (0, 5, 9, 10, 95, 99, 100, 1994, 1999, 2005):
        yield case("ShortYear", (spare, year))
    for n in range(0, 10):
        for value in (10 ** n, 10 ** n - 1, -10 ** n, 1234567890 // 10 ** n, -1234567890 // 10 ** n):
            words = value >> 16 & 0xFFFF, value & 0xFFFF
            yield case("MoneyText", (spare, *words))
            yield case("DrawMoney", (*words, rng.randrange(1, 26), 60), [poke(rng.randrange(256), "TextColour")])
            for whole in (0, 1, 3, 700):
                yield case("PercentString", (spare, *words, 0, whole))
    for name in ("SAVE1.1-0", "A.1-0", "LONGNAME.95"):
        yield case("BaseName", (spare,), [("data", data["GamePath"] + 69, text(name, 13))])
    for _ in few:
        yield case("PlayerName", (spare, player()))

    # ---- names on a page ----
    for _ in many:
        s = state()
        row, column = rng.randrange(1, 26), rng.randrange(20, 60)
        yield case("DrawClubName", (rng.choice((0, club())), row, column), s)
        yield case("DrawClubRight", (rng.choice((0, club())), row, column), s)
        n = rng.choice((958, rng.randrange(1, 1001)))
        s += [poke(rng.choice((0, 1, 8, 9, 16, 17, 176, 177, 255, rng.randrange(1, 177))), "Staff", n, "Ability"), poke(rng.randrange(5), "Staff", n, "Kind"),
              ("heap", base("StaffNames") + 11 * n, text("Ferguson"[:rng.randrange(1, 9)], 11))]
        for name in ("DrawStaffRating", "DrawStaffRight", "DrawStaffName"):
            yield case(name, (n, row, column), s)
        n = player()
        s += player_state(n)
        yield case("DrawListedPlayer", (rng.choice((0, n, n)), row, column), s)
        yield case("DrawPlayerRecord", (rng.choice((0, n, n)),), s)
        yield case("DrawStrength", (n, row, 20), s)
        yield case("DrawPerformance", (rng.choice((-300, -51, -50, -1, 0, 19, 20, 39, 40, 79, 80, 149, 150, 299, 300, 9000)) & 0xFFFF, row, 20), s)
        yield case("DrawWeekDate", (rng.randrange(1, 59), row, column), s)
        c = club()
        s = state((c, rng.choice((0, club()))))
        for i in range(1, 12):
            s += player_state(20 * c + i) + [poke(20 * c + i if rng.random() < 0.9 else 0, "Clubs", c, "Squad", i)]
        for m in (1, 2):
            s.append(poke(rng.choice((0, c)), "GameState", "JobOffers", m))
        s += [poke(rng.randrange(256), "Clubs", c, "Tactics"), poke(rng.choice((0, 5, 900)), "Clubs", c, "Staff", rng.randrange(5)), poke(rng.randrange(1, 5), "ClubView")]
        shown = rng.choice((c, c, club()))
        yield case("ShowTeamView", (c,), s)
        strong = [poke(v, *f) for i in range(1, 12) for v, f in ((5, ("Players", 20 * c + i, "Position")), (6, ("Players", 20 * c + i, "OwnPosition")), (255, ("Players", 20 * c + i, "Skill")),
                                                                  (32, ("PlayerRecords", 20 * c + i, "Energy")), (31, ("PlayerRecords", 20 * c + i, "Confidence")), (0, ("PlayerRecords", 20 * c + i, "Flags")))]
        yield case("ShowTeamView", (c,), s + strong)
        yield case("DrawClubView", (c, 0), s + [poke(1, "ClubView"), poke(c, "ManagerClubs", 2), poke(rng.choice((c, 5)), "ManagerClubs", 1)])
        yield case("DrawClubView", (shown, rng.randrange(2)), s + [poke(rng.randrange(20), "Clubs", shown, "Place")] + [("heap", base("StaffNames") + 11 * k, text("Ferguson", 11)) for k in range(1001)])
    for _ in few:
        yield case("NextClubView", (), [poke(rng.randrange(1, 4), "ClubView")])
        keys = [rng.choice((UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN, "x")) for _ in range(rng.randrange(0, 40))]
        yield case("ChooseNation", (rng.choice((0, 1, 16, 17, 113, 128)),), state(), "byte", keys=(*keys, ENTER))
    yield case("ChooseNation", (0,), state(), "byte", keys=(*[DOWN] * 140, *[UP] * 140, *[PAGE_DOWN] * 9, *[PAGE_UP] * 9, ENTER))

    # ---- money, ground and crowd ----
    for _ in many:
        c, other, week = club(), club(), rng.randrange(1, 58)
        s = state((c, rng.choice((0, other, other, club()))), week=week)
        s += [("data", data["MatchClubs"], struct.pack("<2H", other, c)), poke(rng.choice((0, 1, 1)), "Competitive"), poke(rng.randrange(20, 250), "Support", c), poke(rng.randrange(20, 250), "Support", other),
              poke(rng.choice((0, 1, 1, 2)), "Fixtures", c, week, "Venue"), poke(rng.randrange(9), "Fixtures", c, week, "Kind"), poke(rng.randrange(2, 100), "GroundSizes", c)]
        s += [poke(rng.randrange(1, 17), "Clubs", x, "Place") for x in (c, other)]
        if rng.random() < 0.2:                          # as many as can come
            s += [poke(255, "Support", x) for x in (c, other)] + [poke(1, "Clubs", x, "Place") for x in (c, other)] + [poke(1, "Competitive"), poke(rng.choice((1, 3, 4, 6)), "Fixtures", c, week, "Kind")]
        yield case("CountCrowd", (), s)
        yield case("SettleDebt", (1,), s + players(c, (1,)), keys=("x", ESC))
    yield case("SettleDebt", (1,), state((17, 0)) + [poke(0, "Clubs", 17, "Squad", i) for i in range(1, 21)] + [poke(0, "GameState", "SecondSquad", 1, i) for i in range(1, 21)], keys=(ESC,))
    for _ in few:
        yield case("GrowGrounds", (), state())
    for turn in range(10 * rounds):
        c = club()
        active = rng.choice((1, 2))
        s = state((c, rng.choice((0, club())))) + [poke(active, "GameState", "ActiveManager"), poke(rng.choice((0, 0, 0, 1, 2, 9)), "Managers", active, "ExtensionWeeks"),
                                                    poke(rng.randrange(40), "Managers", active, "GroundExtension"), poke(rng.choice((20, 149, 150, 151, 80)), "GroundSizes", c)]
        s += [poke(rng.choice((-10 ** 7, 0, 10 ** 6, 10 ** 7, 9 * 10 ** 7)), "Managers", active, "Funds")]
        s += [("heap", base("StaffNames") + 11 * k, text("Ferguson", 11)) for k in range(1001)]
        keys = [rng.choice((UP, DOWN, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN)) for _ in range(rng.randrange(8))]
        yield case("ShowCashflow", (), s, keys=(rng.choice((INSERT, INSERT, ESC)), *keys, rng.choice((ENTER, ESC)), ESC, ESC))

    # ---- games ----
    for _ in few:
        c, other = club(), club()
        for week, kind in ((25, 3), (26, 3), (41, 4), (42, 4), (56, 6), (57, 6), (47, 7), (48, 7), (57, 0), (48, 8)):
            yield case("SetGame", (c, other, week, kind, rng.choice((0, 4, 8))))
        yield case("SetUpLeague", (), state())
        for _ in range(3):
            week = rng.randrange(1, 58)
            s = state((c, rng.choice((0, club()))), week=week)
            s += [poke(0 if rng.random() < 0.8 else club(), "Fixtures", x, week, "Opponent") for x in range(1, 177)] + [poke(i // 25, "Clubs", x, "Division") for i, x in enumerate(range(1, 177))]
            yield case("ArrangeFriendlies", (week,), s, keys=("x", *[ESC] * 6))
    names = [("heap", base("ClubNames") + 16 * i, text("".join(rng.choice("abAB ") for _ in range(rng.randrange(0, 7))))) for i in range(176)]
    for turn in range(3 * rounds):
        week = rng.randrange(1, 59)
        pairs = list(range(1, 177))
        rng.shuffle(pairs)
        games = [0, 3, 30, 88][turn % 4]
        s = state(week=rng.randrange(1, 57)) + names + [poke(rng.choice((0, 5)), "WeekKinds", min(week, 58))]
        s += [poke(0, "Fixtures", x, week, "Opponent") for x in range(1, 177)]
        for i in range(games):
            a, b = pairs[2 * i], pairs[2 * i + 1]
            s += [poke(b, "Fixtures", a, week, "Opponent"), poke(a, "Fixtures", b, week, "Opponent"), poke(0x41, "Fixtures", a, week, "Venue"), poke(rng.choice((0x40, 0x40, 0x81)), "Fixtures", b, week, "Venue")]
        yield case("ListGames", (week,), s)
        s += [poke(rng.randrange(1, 177), "Entrants", i) for i in range(1, 177)]
        if games >= 40:                                 # five divisions of eight games
            yield case("PrepareResults", (week,), s)
            keys = [rng.choice((UP, DOWN, DOWN, HOME, END, PAGE_UP, PAGE_DOWN, ENTER)) for _ in range(rng.randrange(20))]
            yield case("ShowWeekFixtures", (week,), s, keys=(*keys, ESC))
        elif week < 58:
            yield case("ShowWeekFixtures", (week,), s + [poke(5, "WeekKinds", week)], keys=(DOWN, ENTER, ESC))
        first = rng.choice((1, 17, 33, 49, 65))
        s = state((club(), club())) + [("heap", SPARE, struct.pack("<H", first))]
        yield case("FindTopScorers", (spare,), s + [poke(rng.randrange(5), "Clubs", x, "Division") for x in range(1, 177)] + [poke(rng.choice((0, 0, 1, 7, 20)), "PlayerRecords", n, "SeasonGoals") for n in range(3921)])

    # ---- squads ----
    for turn in range(8 * rounds):
        c = club()
        s = state((c, rng.choice((0, club())))) + players(c, (1, 2)) + [poke(1, "GameState", "ActiveManager"), poke(rng.randrange(6), "Clubs", c, "Division")]
        s += [poke(rng.randrange(1, 177), "Clubs", c, "Feeders", i) for i in (1, 2, 3)]
        taken = rng.choice((0.97, 0.97, 0.99, 0.5))     # some free numbers, or the search never ends
        s += [poke(rng.randrange(1, 177) if rng.random() < taken else 0, "Players", n, "Club") for n in range(3921)]
        s += [poke(0, "Players", n, "Club") for n in (rng.randrange(1, 3521), rng.randrange(3521, 3921))]
        yield case("CreatePlayer", (c, rng.randrange(1, 21), rng.randrange(14)), s)
        yield case("LeaveSquad", (1,), s)
        few_left = [poke(0, *place, i) for place in (("Clubs", c, "Squad"), ("GameState", "SecondSquad", 1)) for i in range(1, 21) if rng.random() < 0.7]
        yield case("LeaveSquad", (1,), s + few_left + [poke(rng.randrange(6, 12), "Clubs", c, "SquadCount")])
        yield case("OfferForSale", (rng.choice((0, *range(20 * c + 1, 20 * c + 6))),), s, keys=(rng.choice("yn"), ESC, ESC))
        keys = [rng.choice((UP, DOWN, HOME, END)) for _ in range(rng.randrange(15))]
        s += [poke(rng.randrange(1, 15), "TrialistLine")]
        if turn % 5 == 0:
            s += [poke(3, "PlayerRecords", 20 * c + i, "ContractStatus") for i in range(1, 21)]
        yield case("TakeTrialist", (1, c), s, keys=(*keys, rng.choice((ENTER, ENTER, ENTER, ESC)), ESC))
        yield case("TakeTrialist", (1, c), s + [poke(rng.choice((0, 7)), *place, i) for place in (("Clubs", c, "Squad"), ("GameState", "SecondSquad", 1)) for i in range(1, 21)], keys=(*keys, ENTER, ESC))
        nations = [poke(rng.choice((9, 5, 7)), "PlayerNations", 20 * c + i) for i in range(1, 61)]
        strong = [poke(rng.randrange(170, 256), "Players", 20 * c + i, "Skill") for i in range(1, 61)]
        yield case("EverySixthWeek", (), s + nations + strong)
    for empty in (1, 2):                                # one of the two squads is full
        full = [poke(7, *(("Clubs", 17, "Squad") if empty == 2 else ("GameState", "SecondSquad", 1)), i) for i in range(1, 21)]
        free = [poke(0, *(("Clubs", 17, "Squad") if empty == 1 else ("GameState", "SecondSquad", 1)), i) for i in range(1, 21)]
        yield case("TakeTrialist", (1, 17), state((17, 0)) + full + free + [poke(1, "PlayerRecords", 7, "ContractStatus"), *[poke(0, "Players", n, "Club") for n in range(3600, 3700)], poke(1, "GameState", "ActiveManager")], keys=(DOWN, ENTER))
    for turn in range(3):
        ages = [poke(rng.choice((0, 17, 25, 35)), "Players", n, "Age") for n in range(3921)]
        yield case("SetUpPlayers", (), state() + ages + [poke(rng.randrange(1, 27), "ClubFormations", x) for x in range(1, 177)])

    # ---- honours ----
    for turn in many:
        c, other = club(), club()
        week = rng.choice((37, 51, 48, 53, 57, 5))
        s = state((rng.choice((c, 5)), rng.choice((0, other))), week=week)
        for w in {week, 48, 53}:
            s += [poke(rng.choice((0x11, 0x21, 0x12)), "Results", x, w) for x in (c, other)]
            s += [poke(other, "Fixtures", c, w, "Opponent"), poke(c, "Fixtures", other, w, "Opponent"), poke(rng.choice((0x40, 0x41, 0x80)), "Fixtures", c, w, "Venue")]
            s += [poke(rng.choice((3, 4, 6, 7, 8)), "Fixtures", x, w, "Kind") for x in (c, other)]
        yield case("AwardCup", (c, week), s, keys=(ESC, ESC))
        division, before = rng.randrange(6), rng.randrange(5)
        s += [poke(rng.choice((division, before)), "Clubs", x, "Division") for x in (c, other, 5)] + [poke(rng.choice((1, 1, 2)), "Clubs", x, "Place") for x in (c, other, 5)]
        s += [poke(before, "SeasonRecords", 1, "Own", m, "Division") for m in (1, 2)]
        yield case("ShowHonours", (1, rng.choice((0, 0, 0, rng.randrange(3, 9)))), s, keys=(ESC,))
        names = [("heap", base("StaffNames") + 11 * k, text("Ferguson", 11)) for k in range(1001)]
        yield case("EveryNinthWeek", (), s + names + [poke(rng.randrange(1, 40), "Clubs", x, "RecentPoints") for x in range(1, 177)], keys=(ESC,))
        cups = [poke(rng.choice((6, 7, 8, 9, 9, 9)), "Clubs", x, "EuropeanCup") for x in range(1, 177)]
        order = next(p[2] for p in s if p[:2] == ("data", data["ClubOrder"]))
        cups += [poke(rng.choice((6, 7, 8, 9)), "Clubs", order[k], "EuropeanCup") for k in (16, 17)]
        cups += [poke(rng.choice((order[16], order[20], club())), "SeasonRecords", 1, "Finalists", k, i) for k in (3, 4) for i in (0, 1)]
        yield case("MarkEuropeanClubs", (), s + cups)

    # ---- files ----
    pool = 28000
    blob = lambda n: rng.randbytes(n)

    def league_file(nation, year=1994):
        """The size of each block is the program's; the contents are noise where nothing depends on them."""
        out = bytes([nation]) + struct.pack("<H", year) + bytes([2]) + struct.pack("<H", pool - 1)
        out += b"".join(text(f"Division {i}") for i in range(7)) + b"".join(text(f"Club {i}") for i in range(176))
        out += blob(176) + bytes(range(1, 177)) + blob(1001) + b"".join(text("Smith", 11) for _ in range(1001)) + blob(1001)
        return out + blob(pool) + blob(7844) + blob(3921) + blob(3921) + bytes(1 + i % 26 for i in range(176)) + blob(176) + blob(528) + blob(176) + blob(2 * 3920)

    def saved_game(nation=9, year=1994):
        return bytes([nation]) + struct.pack("<H", year) + blob(230000)

    leagues = {n: league_file(n) for n in (2, 9, 25)}
    files = {"ENGL-94.DAT": leagues[9], "SCOT-94.DAT": leagues[25], "TRIA-94.DAT": leagues[2], "SAVE1.1-0": saved_game(), "OLD.1-0": saved_game(25)}
    games = {f"GAME{i}.1-0": saved_game(9 if i % 2 else 25) for i in range(12)}
    prefixed = lambda table: {**table, **{f"C:\\GAMES\\{k}": v for k, v in table.items()}}
    fresh = [poke(1, "HeaderOnly"), poke(1, "SavesLine"), poke(1, "SavesTop"), poke(1, "LeaguesLine"), poke(1, "LeaguesTop"), poke(0, "GameState", "ManagerCount")]
    folder = lambda table: dict(files=prefixed(table))
    for table in (files, {**files, **games}):
        for _ in range(3):
            keys = [rng.choice((UP, DOWN, DOWN, END, HOME)) for _ in range(rng.randrange(8))]
            yield case("OpenGame", (), state() + fresh, "byte", keys=("y", *keys, ENTER, ESC, ESC), **folder(table))
            yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "a", "b", ENTER, *keys, ENTER, DOWN, UP, DOWN, "x", ENTER), **folder(table))
    many_files = {f"F{i:02d}.1-0": saved_game() for i in range(41)}
    lists = {f"L{i:02d}.DAT": leagues[9][:3] for i in range(41)}
    yield case("OpenGame", (), state() + fresh, "byte", keys=("y", END, ENTER), **folder({**many_files, "ENGL-94.DAT": leagues[9]}))
    yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "q", ENTER, END, ENTER, ENTER), **folder({"ENGL-94.DAT": leagues[9], **lists}))
    for table in ({"ENGL-94.DAT": leagues[9], "SAVE1.1-0": saved_game()}, {"SAVE1.1-0": saved_game()}, {"ENGL-94.DAT": leagues[9]}, {}):
        yield case("OpenGame", (), state() + fresh, "byte", keys=("y", ENTER, ESC, ENTER, ESC, ENTER, ESC), **folder(table))
        yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "a", ENTER, ENTER, ESC, ESC), **folder(table))
        yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "a", ENTER, ENTER, ENTER, ENTER), **folder(table))
    for keys in (("y", "y", ENTER, "y", ESC, "n", ESC), ("y", ESC, "n"), ("y", ESC, "y", ESC, "y", ESC, "n")):       # a file that cannot be opened
        for faults in ({0x3D: 5}, {0x3F: 5}):
            yield case("OpenGame", (), state() + fresh, "byte", keys=keys, faults=faults, **folder({"SAVE1.1-0": saved_game()}))
    for opens in (1, 2, 3, 4):                          # the file is gone after the league was read
        for keys in (("y", ESC, "n"), ("y", ESC, "y", ESC, "y", ESC, "n"), ("y", "y", "y", "n")):
            yield case("OpenGame", (), state() + fresh, "byte", keys=keys, opens=opens, **folder({"SAVE1.1-0": saved_game(), "ENGL-94.DAT": leagues[9]}))
    yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "a", ENTER, DOWN, ESC), **folder({"ENGL-94.DAT": leagues[9]}))
    for nation, name in NAMES.items():
        yield case("OpenGame", (), state() + fresh, "byte", keys=("n", "a", ENTER, ENTER), **folder({"X.DAT": league_file(nation), name + "-94.DAT": leagues[9]}))
    for name in ("SaveGame", "SaveSeason", "QuitGame"):
        for more in ({}, {}, dict(break_at=1), dict(break_at=5), dict(short=1), dict(faults={0x3C: 3})):
            for blocked in (0, 1):
                yield case(name, (), state() + [poke(blocked, "KeyCopy"), poke(rng.randrange(1, 12), "GameState", "Season")], keys=("y", rng.choice("yn"), "y", ESC, "n", ESC, "n"), **more)
        yield case(name, (), state(), keys=("n", "n"))
    for name in ("OLD.1-0", "SAVE1.95", "NONE.1-0", "LONGERNAME.1-0"):
        old = [("heap", SPARE, text(name))]
        yield case("LoadSeason", (spare,), state() + old + [poke(0, "HeaderOnly")], keys=("y", ESC, "n"), **folder({**files, "SAVE1.95": saved_game()}))
    for drive in (0, 1, 2, 3):
        yield case("InitGameFiles", (), state(), keys=(ESC,), drive=drive)

    # ---- limits the draws above seldom hit; at the end, so that those stay the same ----
    for n in (0, 1):                        # nobody, and a fit first player
        yield case("CannotPlay", (n,), [poke(32, "PlayerRecords", n, "Energy"), poke(0, "PlayerRecords", n, "Flags")], "byte")
    for _ in few:
        c, week = club(), rng.randrange(2, 57)
        behind = world.where("Clubs", c, "Squad", 20)[1] + 2                    # the word behind the squad does not count
        yield case("SquadSlot", (3999, ("heap", base("Clubs") + 62 * (c - 1))), [("heap", behind, struct.pack("<H", 3999))], "word")
        for near in (week - 1, week, week + 1):
            yield case("DrawWeekDate", (near, 5, 20), state(week=week))
