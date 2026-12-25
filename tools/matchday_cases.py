"""Test calls for the unit at 0AB5, the match. See helper_cases.py for the keys. No unit of the game stands in: whole
matches are played by both programs, from the same seed, with the same keys, down to every cell of the display."""
import struct

STUBS = {"ReserveMemory": "pw"}
ESC, ENTER, UP, DOWN, LEFT, RIGHT, HOME, END, PAGE_UP, PAGE_DOWN, INSERT, DELETE, SPACE = 1, 2, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 32
FORMATIONS = ((0, 1, 2, 2, 3, 4, 7, 8, 10, 11, 13), (0, 2, 2, 3, 4, 5, 6, 7, 8, 12, 13), (0, 2, 2, 2, 3, 3, 4, 6, 6, 13, 13), (0, 1, 1, 2, 5, 7, 7, 8, 9, 11, 12), (0, 3, 3, 4, 4, 9, 9, 10, 10, 13, 13))


SEARCHED_MOVES = (177579, 137665, 199987, 2404, 18236, 75841, 2144, 3692, 4488, 10388, 8338, 81146, 50705, 42626, 53919, 200128)      # found by trying many: each reaches what the others do not
SEARCHED = (1595, 220, 880, 4060, 372, 464, 640, 1720, 2706, 2942, 28, 16)


def cases(world, rng, rounds):
    import world as worlds
    data = {n: i.offset for n, i in world.by_name.items()}
    base = lambda name: 16 * (world.blocks[name][0] - worlds.HEAP)
    SPARE = base("ManagerBlocks") + 12000                   # room for a string result or a variable

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def pages():
        """The match has no pages of its own but one: InitMatchPages."""
        far = lambda name: struct.pack("<2H", 0, world.blocks[name][0])
        return [("data", data[p], far(q)) for p, q in (("MatchView", "VisiblePage"), ("CommentaryView", "VisiblePage"), ("StatisticsPage", "WorkPage"),
                                                       ("KeptView", "KeptScreen"), ("DisplayPage", "VisiblePage"))]

    def squad(club, first, seconds=0, skill=(100, 256), able=False, energy=(8, 33), nature=(1, 17), orders=0.2, bench=0.95, sure=(1, 28), empty=0.0, formation=None):
        """Twenty players from number `first` on, in a formation, with substitutes of all kinds. able: the eleven can play."""
        out = []
        positions = list(formation or rng.choice(FORMATIONS)) + [0, 2, 8, 13, 3, 4, 7, 10, 11]
        for i in range(1, 21):
            n, p = first + i, positions[i - 1]
            own = p if rng.random() < 0.9 else rng.randrange(1, 14) if p else 0
            fit = able and i < 12 or rng.random() < bench
            there = i < 12 or rng.random() >= empty
            out += [poke(n if there else 0, "Clubs", club, "Squad", i), poke(club, "Players", n, "Club"), poke(p, "Players", n, "Position"), poke(own, "Players", n, "OwnPosition"),
                    poke(rng.choice((17, 18, 19, 22, 25, 28, 31)), "Players", n, "Age"), poke(rng.randrange(*skill), "Players", n, "Skill"), poke(rng.randrange(*nature), "Players", n, "Nature"),
                    poke(rng.choice((0, 3, 50, 200)), "PlayerRecords", n, "CareerGames"), poke(rng.randrange(*sure), "PlayerRecords", n, "Confidence"), poke(rng.randrange(8, 33), "PlayerRecords", n, "Fitness"),
                    poke(rng.randrange(*energy) if fit else 0, "PlayerRecords", n, "Energy"), poke(rng.choice((0, 0, 0, 1, 1, 0x10, rng.choice((2, 0x80)) if i > 11 else 0)), "PlayerRecords", n, "Flags"),
                    poke(rng.randrange(256) if rng.random() < orders else 0, "PlayerRecords", n, "Orders"), poke(rng.choice((0, 10, 60, 100)), "PlayerRecords", n, "ContractWeeks")]
        for i in range(1, 21):
            if seconds:
                n = first + 20 + i
                out += [poke(n if i < 9 else 0, "GameState", "SecondSquad", seconds, i), poke(club, "Players", n, "Club"), poke(rng.choice((16, 17, 19, 23)), "Players", n, "Age"),
                        poke(rng.choice((0, 10, 60)), "PlayerRecords", n, "ContractWeeks")]
        return out + [poke(20, "Clubs", club, "SquadCount"), poke(rng.randrange(256), "Clubs", club, "Tactics"), poke(rng.randrange(1, 5), "Clubs", club, "Division")]

    # The players used here are taken from their clubs of the save: a club of men without skill never scores its goals, 1994:1B00.
    others = [poke(2000 + 20 * (c - 6) + i, "Clubs", c, "Squad", i) for c in range(6, 40) if c != 17 for i in range(1, 21)]
    others += [poke(0, "Players", n, "Club") for n in range(3600, 3700)] + pages() + [poke(bytes(174), "Fixtures", c) for c in range(1, 177)]

    def match(managed=(1, 0), kind=0, tie=0, home=1, week=None, delay=0, minute=4, watch=1, legs=0x11, own={}, other={}, **more):
        """Two clubs and their fixture; the only one of the week. Club 17 is the first, club 40 the second."""
        week = week or rng.randrange(3, 40)
        first = {12: 10, 22: 20, 33: 27, 43: 39, 53: 48}.get(week)
        clubs = (17, 40)
        out = others + [poke(rng.randrange(12, 21), "Clubs", c, "SquadCount") for c in range(1, 177)] + [("data", data["ClubOrder"], bytes(rng.sample(range(1, 177), 176)))]
        for i, c in enumerate(clubs):
            out += squad(c, 100 * i + 100, 1 + (managed[0] and i) if managed[i] else 0, **{**more, **(own if managed[i] else other), "able": managed[i]})
            if first and tie:                               # the first leg
                out += [poke(kind, "Fixtures", c, first, "Kind"), poke(clubs[1 - i], "Fixtures", c, first, "Opponent"), poke(0x40 | int((i == 0) != home), "Fixtures", c, first, "Venue"),
                        poke(legs if i == 0 else (legs >> 4 | legs << 4) & 0xFF, "Results", c, first)]
            out += [poke(kind, "Fixtures", c, week, "Kind"), poke(clubs[1 - i], "Fixtures", c, week, "Opponent"), poke(tie << 4 | (home if i == 0 else 1 - home), "Fixtures", c, week, "Venue"),
                    poke(0, "Results", c, week), poke(rng.randrange(1, 6), "ClubHistories", c, "RecordWin", "Unknown03")]
        out.append(poke(rng.randrange(5), "ClubHistories", 1, "RecordWin", "Unknown03"))
        out += [poke(int(c in clubs and managed[clubs.index(c)]), "Clubs", c, "Marked") for c in range(1, 177)]
        managers = [c for i, c in enumerate(clubs) if managed[i]] + [0, 0]
        out += [poke(managers[0], "ManagerClubs", 1), poke(managers[1], "ManagerClubs", 2), poke(1, "GameState", "ActiveManager"), poke(week, "GameState", "Week"),
                poke(rng.randrange(1, 9), "GameState", "Season"), poke(delay, "GameState", "MatchDelay"), poke(watch, "GameState", "WatchMatch"), poke(rng.randrange(65536), "RandSeed"),
                poke(minute, "MinuteLength"), poke(25, "TextRows"), poke(0, "MatchStarted"), poke(0, "IsMatchOn"), poke(0, "IsMatchOver"), poke(kind, "WeekKinds", week),
                poke(0, "OtherPlayerView"), poke(rng.randrange(2), "GameState", "Options", 4), poke(9, "LeagueNation")]
        return week, out

    def case(name, args=(), pokes=(), result=None, keys=(), **more):
        devices = dict(keys=[(k[0], ord(k[1]) if isinstance(k[1], str) else k[1]) if isinstance(k, tuple) else (rng.choice((0, 1)), ord(k) if isinstance(k, str) else k) for k in keys], **more)
        return name, list(args), list(pokes), dict(devices=devices, stubs=True, result=result, answers=1, limit=60, ticks=rng.randrange(1 << 20), df=rng.random() < 0.3)

    ENTER_ = (0, ENTER)
    long = dict(polls=150000, looks=5, idle=True)

    # ---- one move from any situation: what whole matches reach seldom or never ----
    place = lambda along=37, across=8: struct.pack("<2b", rng.randint(-across, across), rng.randint(-along, along))

    def situation():
        """Twenty-two players, a ball and all that a match remembers, in the middle of it."""
        level = rng.choice((0, 1, 1))
        managed = rng.choice(((1, 0), (0, 1), (1, 1)))
        _, s = match(managed, kind=0, nature=rng.choice(((1, 17), (1, 5))), orders=rng.choice((0, 0.5)), bench=rng.choice((0.7, 0.95)), energy=(1, 33), delay=0)
        byte = lambda value, name, *steps: s.append(poke(value, name, *steps))
        far = lambda name, more=0: struct.pack("<2H", (base(name) + more) % 16, worlds.HEAP + (base(name) + more) // 16)
        near = rng.random() < 0.5                           # everybody and the ball in front of a goal
        goal = rng.choice((-1, 1))
        spot = lambda: struct.pack("<2b", rng.randint(-4, 4), goal * rng.randint(28, 37)) if near else place()
        ball = rng.choice((spot(), spot(), struct.pack("<2b", rng.choice((-1, 0, 0, 1)), goal * 37), struct.pack("<2b", rng.choice((-8, 8)), rng.randint(-37, 37))))
        s += [poke(17, "MatchClubs", 1), poke(40, "MatchClubs", 0), poke(rng.choice((0, 0, 1)), "IsTimeUp"), poke(int(rng.random() < 0.15), "IsPenalty"), poke(int(rng.random() < 0.8), "IsInPlay"),
              poke(int(rng.random() < 0.1), "IsOwnGoal"), poke(level, "Competitive"), poke(rng.randrange(2), "HomeAdvantage"), poke(1, "MatchStarted"), poke(1, "IsMatchOn"),
              poke(rng.choice((0, 0, 0, 1)), "IsHidden"), poke(rng.randrange(92), "MinutesLeft"), poke(rng.randrange(6), "InjuryTime"), poke(rng.choice((45, 0, 15)), "PeriodEnd"), poke(rng.randrange(1, 130), "Minute"),
              poke(5, "MinuteRounds"), poke(rng.randrange(12), "KickKind"), poke(rng.randrange(2), "IsReady"), poke(rng.randrange(2), "IsOnTarget"), poke(0, "IsHeader"), poke(0, "IsResultAsked"),
              poke(int(rng.random() < 0.2), "IsSubstitutionAsked"), poke(0, "IsStopped"), poke(0, "IsFlagUp"), poke(rng.randrange(2), "IsFlagTold"), poke(rng.choice((0, 0, rng.randrange(1, 23))), "OffsidePlayer"),
              poke(rng.choice((0, rng.randrange(1, 23))), "ThrowInTaker"), poke(int(managed != (0, 0)), "HasManager"), poke(rng.randrange(1, 256), "DiceNext"), poke(bytes(rng.randrange(16) for _ in range(256)), "Dice"),
              poke(place(), "SpotPlace"), poke(place(), "OffsidePlace"), poke(place(), "BallTarget"), poke(rng.randrange(1, 200), "UnreadCount"), poke(bytes(rng.randrange(1, 16) for _ in range(2)), "SideColours"),
              poke(bytes(rng.randrange(1, 16) for _ in range(2)), "KeeperColours"), poke(bytes((1, 1)), "IsBoastful"), poke(bytes(rng.randrange(4) for _ in range(20)), "MatchCounts"), poke(bytes(66), "MatchScorers"),
              poke(bytes(rng.randrange(12) for _ in range(2)), "GoalsListed"), poke(bytes(rng.choice((0, 1, 2, 5, 14, 15)) for _ in range(2)), "MatchGoals"), poke(bytes(rng.randrange(4) for _ in range(2)), "SubstitutesLeft"),
              poke(bytes(rng.randrange(2) for _ in range(2)), "KeeperReplaced"), poke(struct.pack("<2H", rng.randrange(1, 130), rng.randrange(1, 130)), "SideStrengths"), poke(bytes(rng.randrange(1, 33) for _ in range(40)), "KeptConfidence"),
              poke(struct.pack("<40H", *[rng.randrange(40, 90) for _ in range(40)]), "Marks"), poke(0, "HasAttacked"), poke(0, "HasDefended"), ("data", data["LabelStyle"], far("ClubHistories", 23)), poke(5, "CommentaryLast"),
              poke(b"".join(struct.pack("<B2Hb", rng.randrange(68), rng.randrange(101, 112), rng.randrange(101, 112), rng.randrange(2)) for _ in range(5)) + b"\xff" * 6 * 1695, "Commentary"),
              poke(25, "TextRows")]
        owner = rng.randrange(1, 23)
        s += [poke(owner, "Owner"), poke(rng.choice((0, 0, rng.randrange(1, 23), owner)), "Receiver")]
        for side in (0, 1):
            start = 11 * (1 - side)
            s += [poke(start + rng.randrange(1, 12), "Nearest", side), poke(rng.choice((0, start + rng.randrange(1, 12))), "NearestBehind", side), poke(struct.pack("<2b2bHB", 8 * (2 * side - 1), goal * rng.randrange(38), 8, 0, 0x5FE, 0), "Linesmen", side)]
            first = 100 if side else 200
            s += [poke(first + rng.choice((1, rng.randrange(1, 12), rng.randrange(1, 21))), "SetPieceTakers", side, kind) for kind in range(1, 6)]
        s += [poke(struct.pack("<2b2bHBhhHBB", *struct.unpack("<2b", ball), *struct.unpack("<2b", place()), 0xFE0, 0, rng.randint(-1, 1), rng.randint(-2, 2), rng.choice((0, 0, 1, 2, 5, 12)), rng.choice((0, 1, 1)), rng.randrange(2)), "Ball"),
              poke(struct.pack("<2b2bHB2b", 1, 3, 1, 3, 0x5FE, 0, 0, 0), "Referee"), poke(struct.pack("<2b2bHB", 1, 3, 1, 3, 0x5FE, 0), "SignalFlag")]
        if rng.random() < 0.1:
            s.append(poke(0, "PlayerRecords", rng.choice((101, 201)), "Energy"))
        if rng.random() < 0.1:                              # a second man in goal, and not a good one
            for first, side in ((100, 1), (200, 0)):
                s += [poke(0, "Players", first + 2, "Position"), poke(10, "Marks", side, 2), poke(20, "MinutesLeft")]
        task = rng.choice((0, 5, 5, 5, 5, 6, 7, 8, 9, 10, 11))
        for i in range(1, 23):
            here = ball if rng.random() < 0.25 else spot()
            mine, theirs = (100, 200) if i < 12 else (200, 100)
            s.append(poke(struct.pack("<4bHBB6bHBBBBHBH", *struct.unpack("<2b", here), *struct.unpack("<2b", here if rng.random() < 0.9 else b"\x0b\x00"), 0x701, rng.randrange(2), i, *struct.unpack("<2b", here if rng.random() < 0.4 else spot()),
                                               rng.randint(-7, 7), rng.randint(-37, 0), rng.randint(-3, 3), rng.randint(-5, 30), mine + (i - 1) % 11 + 1, 5, rng.choice((0, 0, 1, 9)), rng.randrange(60),
                                               task if rng.random() < 0.85 else 13, 0 if i in (1, 12) else rng.choice((0, theirs + rng.randrange(2, 12))), rng.random() < 0.1, rng.randrange(40)), "MatchPlayers", i))
        return s

    men = lambda i: ("ds", data["MatchPlayers"] + 25 * (i - 1))
    kept = rng.getstate()

    def move(n):
        """Always the same case for a number."""
        rng.seed(n)
        name = ("ActPlayer", "FlyBall")[n % 2] if n % 8 else ("SendOff", "InjureNumber", "Celebrate", "MoveReferee")[n // 8 % 4]
        s = situation()
        if name == "MoveReferee":                           # letters on the empty pitch are taken for men
            s.append(("heap", base("PitchView"), bytes(x for _ in range(2000) for x in (rng.choice((32, 32, 65)), 7))))
        keys = [(rng.choice((0, 5, 60)), rng.choice((ENTER, ESC, UP, DOWN, INSERT, SPACE, "C", "C"))) for _ in range(rng.choice((0, 0, 3, 5)))]
        who = rng.choice((1, 12, *range(1, 23)))
        args = (rng.randrange(2), ("ds", data["Referee"])) if name == "MoveReferee" else (("ds", data["Ball"]),) if name == "FlyBall" else (men(who),)
        return case(name, args, s, keys=keys, **long)

    for n in [*range(80 * rounds), *SEARCHED_MOVES]:
        yield move(n)
    rng.setstate(kept)

    # ---- what seldom happens on the pitch: matches from seeds that were searched for it ----
    rng.seed(1)
    kept = rng.getstate()
    for seed in SEARCHED:
        rng.seed(seed)
        n, fits = rng.randrange(3), rng.choice((0.5, 0.95))
        uneven = rng.choice((dict(), dict(), dict(own=dict(skill=(0, 60)), other=dict(skill=(200, 256))), dict(other=dict(skill=(0, 60)), own=dict(skill=(200, 256)))))
        kind = rng.choice((0, 0, 3))
        week, s = match(((1, 0), (0, 1), (1, 1))[n], kind=kind, tie=int(kind == 3), minute=rng.choice((1, 2, 3)), nature=rng.choice(((1, 17), (1, 5))), orders=rng.choice((0, 1)), bench=fits,
                        energy=rng.choice(((8, 33), (1, 6))), **uneven)
        hands = rng.choice(([], [(rng.randrange(40, 400), rng.choice((INSERT, "C", 90))) for _ in range(100)]))
        answers = [(10 ** 9, ENTER)] * 40
        yield case("PlayGames", (week,), s, keys=[ENTER, *(hands or answers)], **long)
    rng.setstate(kept)

    # ---- whole matches: the dialog's third line starts them, Escape leaves everything after that ----
    rng.seed(2)
    for n in range(rounds):
        kind = rng.choice((0, 0, 0, 1, 2, 9, 3, 6))
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], kind=kind, home=rng.randrange(2), delay=n % 9 == 0, minute=rng.choice((1, 2, 4)), watch=n % 4 != 3,
                        energy=rng.choice(((8, 33), (1, 6))), nature=rng.choice(((1, 17), (1, 4), (13, 17))), orders=rng.choice((0, 0.2, 1)), bench=rng.choice((0.4, 0.95)))
        yield case("PlayGames", (week,), s, keys=(ENTER,), **long)
    for n in range(rounds):                                 # ties, down to the last penalty
        kind, week = rng.choice(((3, 30), (4, 31), (6, 57), (7, 48), (6, 12), (6, 22), (7, 33), (8, 43), (8, 53)))
        legs = rng.choice((0x00, 0x11, 0x12, 0x21))
        weak = (100, 110)
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], kind=kind, tie=1, week=week, legs=legs, minute=1, watch=n % 5 != 4, skill=weak, bench=1.0)
        # keys no poll finds: they answer the dialogs, and name the takers of the penalties
        answers = [(10 ** 9, k) for k in ([ENTER] * 40 if n % 3 else [ENTER] * 5 + [rng.choice((ENTER, ENTER, ENTER, UP, DOWN, INSERT, ESC)) for _ in range(20)] + [ENTER] * 30)]
        if n % 3 == 1:                                      # one that waits when the last taker is named
            answers[16:16] = [(0, DOWN), (0, DOWN)]
        yield case("PlayGames", (week,), s, keys=[ENTER, *answers], **long)
    # ---- the same with somebody at the keyboard ----
    rng.seed(3)
    later = lambda *keys: [(10 ** 9, ord(k) if isinstance(k, str) else k) for k in keys]        # keys no poll finds
    MOVES = (UP, DOWN, UP, DOWN, LEFT, RIGHT, ENTER, ENTER, ENTER, SPACE, SPACE, ESC, ESC, INSERT)
    LETTERS = "RCSUTNFHPYr"

    def fingers(n, waits=(0,), letters=0.2):
        return [(rng.choice(waits), ord(rng.choice(LETTERS)) if rng.random() < letters else rng.choice(MOVES)) for _ in range(n)]

    for n in range(rounds):
        kind = rng.choice((0, 0, 0, 1, 3))
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], kind=kind, tie=int(kind == 3), delay=rng.choice((0, 0, 0, 1, 2)), minute=rng.choice((1, 2)), bench=rng.choice((0.4, 1.0)),
                        empty=rng.choice((0, 0.3)), energy=rng.choice(((8, 33), (1, 6))), nature=rng.choice(((1, 17), (1, 4), (13, 17))))
        before = fingers(rng.choice((0, 0, 0, 8)))
        during = []
        for _ in range(rng.randrange(1, 8)):
            during.append((rng.choice((5, 60, 600, 2000)), rng.choice((ENTER, ENTER, SPACE, LEFT, RIGHT, UP, DOWN, 0xD1, ord("R") if n % 4 == 0 else ENTER))))
            during += [(0, rng.choice((SPACE, UP, DOWN, ENTER, HOME, END, PAGE_UP, PAGE_DOWN)))] * rng.randrange(3) + fingers(rng.randrange(20))
        yield case("PlayGames", (week,), s, keys=before + [ESC, ENTER, ENTER, *during], **long)
    for n in range(rounds):                                 # requests, and what is done at the next stop
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], minute=2, bench=1.0)
        ask = [(rng.choice((100, 900)), ENTER), SPACE, ENTER, ESC, ESC]
        change = [(0, ENTER), SPACE, *[DOWN] * rng.randrange(11), ENTER, *[DOWN] * rng.randrange(1, 10), ENTER, ENTER, *[UP] * rng.randrange(1, 6), ENTER, ESC, ESC, ESC]
        yield case("PlayGames", (week,), s, keys=[ENTER, *ask, *change, *ask, *change, *ask, *change], **long)
    for _ in range(6):
        week, s = match(minute=2)
        yield case("PlayGames", (week,), s, keys=[ENTER, (900, 0xD2)], **long)
    for n in range(12):                                     # after the last whistle: paper, comments, statistics
        week, s = match((1, n % 2), minute=(1, 5)[n % 2])
        paper = (("P",), ("P", "Y"), ("P", "N"))[n % 3]
        yield case("PlayGames", (week,), s, keys=[ENTER, *later(ESC, ESC, *paper, SPACE, UP, PAGE_UP, PAGE_UP, HOME, DOWN, PAGE_DOWN, END, ESC, *paper, ENTER, SPACE, ESC, ESC, "x")],
                   printer=(0x90, 0x10, 0)[n // 2 % 3], break_at=(0, 0, 3, 9)[n % 4], **long)
    for n in range(rounds):                                 # half time: the squad, the tactics, the men to mark, substitutes
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], minute=1, bench=rng.choice((0.6, 1.0)), empty=rng.choice((0, 0.2)))
        s += [poke(rng.choice((1, 5)), "OrdersLine")]
        man = lambda: [*[DOWN] * rng.randrange(1, 12), "T", *[ENTER] * rng.randrange(1, 14), rng.choice((ESC, INSERT))]
        swap = lambda: [SPACE, *[DOWN] * rng.randrange(11), ENTER, *[DOWN] * rng.randrange(1, 14), ENTER, ENTER, ESC, ESC]
        yield case("PlayGames", (week,), s, keys=[ENTER, *later(ESC, *rng.choice(([SPACE, *man(), *man(), ESC], swap() + swap() + swap(), ["T", DOWN, ENTER, UP, ENTER, ESC, SPACE, "r", "R", "C", "H", ESC], [k[1] for k in fingers(30, letters=0.4)])),
                                                                          ESC, ESC, ESC, ESC, ENTER, ENTER)], **long)
    for n in range(rounds // 2):                            # asked for a taker
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], minute=2, bench=1.0, kind=rng.choice((0, 3)), nature=(1, 5), orders=1)
        s.append(poke(int(n % 6 == 0), "GameState", "Options", 4))
        yield case("PlayGames", (week,), s, keys=[ENTER, *[(rng.choice((20, 100, 170, 300)), rng.choice((ENTER, ESC, DOWN, UP, INSERT, SPACE, "C", "c", 90))) for _ in range(60)]], **long)

    # ---- no pitch: many matches with rough players, tired ones and too few of them ----
    rng.seed(4)
    for n in range(3 * rounds):
        league = n % 8 != 7                                 # a club without a league is never boastful: see docs/r3-units.md
        uneven = dict(own=dict(skill=(0, 60)), other=dict(skill=(200, 256))) if n % 3 == 0 else dict(other=dict(skill=(0, 60)), own=dict(skill=(200, 256))) if n % 3 == 1 else {}
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 4 % 3], kind=rng.choice((0, 0, 0, 3, 6, 1)), watch=0, nature=rng.choice(((1, 17), (1, 5))) if league else (9, 13), orders=rng.choice((0, 1)), bench=rng.choice((0.4, 0.6, 0.95)),
                        energy=rng.choice(((8, 33), (1, 5))), **(uneven if league else dict(skill=(0, 1), sure=(28, 60))))
        if not league:
            s += [poke(0, "Clubs", c, "Division") for c in (17, 40)]
        s += [poke(rng.randrange(1, 4), "KitColours", c, k) for c in (17, 40) for k in range(3)]
        yield case("PlayGames", (week,), s, keys=(ENTER,), **long)
    for n in range(4):                                      # as many goals as there can be
        if n % 2 == 0:
            rng.seed((1013, 1041)[n // 2])
        week, s = match((1, 0), kind=7 * (n % 2), tie=n % 2, week=(5, 12)[n % 2], legs=rng.choice((0x0F, 0x0E, 0xF0)), minute=8, **(dict(own=dict(skill=(250, 256)), other=dict(skill=(0, 3)))))
        yield case("PlayGames", (week,), s, keys=(ENTER,), **long)
    for n in range(4):
        week, s = match((1, 0), minute=3, skill=(0, 1), sure=(28, 60), nature=(9, 13))
        yield case("PlayGames", (week,), s + [poke(0, "Clubs", c, "Division") for c in (17, 40)], keys=(ENTER,), **long)

    # ---- teams that may not start ----
    rng.seed(5)
    for n in range(3 * rounds):
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], bench=0.9)
        for c in (100, 200):
            fault = rng.randrange(5)
            if fault == 0:
                s.append(poke(0, "Clubs", 17 if c == 100 else 40, "Squad", rng.randrange(1, 12)))
            elif fault == 1:
                s += [poke(rng.randrange(1, 14), "Players", c + i, "Position") for i in range(1, 12)]
            elif fault == 2:
                line = rng.randrange(14)
                s += [poke(line, "Players", c + i, "Position") for i in rng.sample(range(2, 12), 4)]
            elif fault == 3:
                s.append(poke(2, "PlayerRecords", c + rng.randrange(1, 12), "Flags"))
        yield case("PlayGames", (week,), s, keys=[ENTER] * 6, end=True)

    for n in range(14):                                     # the printer runs out of paper at every line
        week, s = match(minute=1)
        yield case("PlayGames", (week,), s, keys=[ENTER, *later(ESC, ESC, SPACE, 0, UP, ESC, "P", ESC, ESC, "x")], break_at=(30, 23, *range(1, 25, 2))[n], **long)
    for n in range(rounds // 2):                            # keys in the ten seconds for a taker, a pending one after everything else
        week, s = match(((1, 0), (0, 1), (1, 1))[n % 3], minute=2, bench=1.0, orders=1)
        s.append(poke(0, "GameState", "Options", 4))
        one = lambda: rng.choice(([(170, SPACE), (0, ESC)], [(170, "C")], [(170, INSERT)], [(170, DOWN), (0, "C")], [(60, DOWN), (0, ENTER)]))
        change = [SPACE, *[DOWN] * rng.randrange(1, 11), ENTER, *[DOWN] * rng.randrange(1, 11), ENTER, ENTER]
        yield case("PlayGames", (week,), s, keys=[ENTER, *[k for _ in range(12) for k in one()], *later(ESC, *change, *change[1:], ESC, ESC), *[k for _ in range(40) for k in one()]], **long)
    for n in range(rounds // 2):                            # every man of the pitch against every one of the bench, goalkeepers too
        week, s = match(minute=1, bench=rng.choice((0.6, 1.0)))
        out, back = rng.choice((0, rng.randrange(11))), rng.choice((11, 11, rng.randrange(12, 14)))
        yield case("PlayGames", (week,), s, keys=[ENTER, *later(ESC, SPACE, *[DOWN] * out, ENTER, *[DOWN] * (back - out), ENTER, ENTER, UP, ESC, ESC, ESC)], **long)
    for n in range(3):                                      # every opponent to mark in turn; the result asked for when it is on the way
        week, s = match(minute=1, bench=1.0)
        yield case("PlayGames", (week,), s + [poke(5, "OrdersLine")], keys=[ENTER, *later(ESC, SPACE, *[DOWN] * (n + 3), "T", *[ENTER] * 25, ESC, ESC, ESC, ESC)], **long)
        yield case("PlayGames", (week,), s + [poke(0, "GameState", "WatchMatch")], keys=[ENTER, (10, "R"), (5, "R")], **long)
    for n in range(6):                                      # goalkeeper and both substitutes, then no more; or nobody on the bench
        week, s = match(minute=1, bench=1.0, empty=n % 2)
        yield case("PlayGames", (week,), s, keys=[ENTER, *later(ESC, SPACE, *[k for _ in range(3) for k in (ENTER, *[DOWN] * 11, ENTER, *[DOWN] * 4)], ENTER, DOWN, ESC, ESC, ESC)], **long)
    for n in range(4):                                      # a marked game without a manager, a week without games, two managers in two games
        week, s = match((0, 0), minute=1)
        yield case("PlayGames", (week,), s + [poke(1, "Clubs", c, "Marked") for c in (17, 40)], keys=(ENTER,), **long)
        yield case("PlayGames", (week,), s + [poke(bytes(174), "Fixtures", c) for c in (17, 40)] + [poke(n % 2, "WeekKinds", week)])
        week, s = match((1, 1), minute=1, week=9)
        for a, b, first in ((17, 100, 500), (40, 120, 600)):
            s += squad(b, first) + [poke(0, "Clubs", b, "Marked")]
            for c, d, home in ((a, b, 1), (b, a, 0)):
                s += [poke(0, "Fixtures", c, week, "Kind"), poke(d, "Fixtures", c, week, "Opponent"), poke(home, "Fixtures", c, week, "Venue")]
        yield case("PlayGames", (week,), s, keys=(ENTER, *later(ESC, ESC, ESC, ESC, ENTER)), **long)

    # ---- a whole week of other games ----
    rng.seed(6)
    for n in range(rounds):
        week = rng.choice((5, 10, 12, 20, 22, 25, 30, 33, 43, 48, 53, 57))
        first = {12: 10, 22: 20, 33: 27, 43: 39, 53: 48}.get(week)
        _, s = match((0, 0), week=week)
        kind = rng.choice((0, 0, 1, 5, 6)) if first is None else rng.choice((0, 5))
        s.append(poke(kind, "WeekKinds", week))
        order = rng.sample(range(1, 177), 60)
        s += [poke(c, "GroupClubs", i + 1) for i, c in enumerate(order[:8])]
        for a, b in zip(order[::2], order[1::2]):
            game = 0 if kind == 0 else rng.choice((3, 4, 6) if week == 57 else (3, 4, 7) if week == 48 else (6, 7, 8) if week in (12, 22) else (7, 8) if first else (3, 4))
            if kind == 5 and 22 < week < 57 and a in order[:8]:
                game = 6
            tie = int(game > 0 and rng.random() < 0.7)
            for c, d, venue in ((a, b, 1), (b, a, 0)):
                s += [poke(game, "Fixtures", c, week, "Kind"), poke(d, "Fixtures", c, week, "Opponent"), poke(tie << 4 | venue, "Fixtures", c, week, "Venue"), poke(rng.choice((0, 0, 1, 4)), "Clubs", c, "Division")]
                if first and tie:
                    s += [poke(game, "Fixtures", c, first, "Kind"), poke(d, "Fixtures", c, first, "Opponent"), poke(0x40 | (1 - venue), "Fixtures", c, first, "Venue"), poke(0x11, "Results", c, first)]
        yield case("PlayGames", (week,), s, keys=(ESC,) if n % 3 == 0 else (), **long)

    # ---- single screens ----
    rng.seed(7)
    club = lambda: ("heap", base("Clubs") + 62 * 16)        # club 17
    few = range(rounds)

    def office(**more):
        """The manager of club 17 between the games."""
        _, s = match(**{"bench": 0.8, "empty": rng.choice((0, 0.2)), **more})
        rich = rng.choice((-10 ** 7, 0, 10 ** 6, 10 ** 8))
        return s + [poke(rich, "Managers", 1, "Funds"), poke(0, "NewTrialist"), poke(rng.randrange(1, 21), "SkillsLine"), poke(rng.randrange(1, 9), "PlayerMenuLine"), poke(rng.randrange(1, 6), "OrdersLine"),
                    poke(rng.randrange(1, 9), "TacticsLine"), poke(rng.randrange(1, 5), "TrialLine"), poke(rng.randrange(17), "Clubs", 17, "Place"), poke(rng.randrange(1, 177), "Clubs", 17, "Rank")]

    yield case("InitMatchPages", (), pages())
    for n in few:
        yield case("EditTactics", (17,), office(), keys=fingers(20, letters=0) + [ESC], **{**long, "looks": 1})
        yield case("DrawTeamSheet", (17, n % 2), office())
        yield case("ShowSkills", (club(), n % 3), office(), keys=fingers(12, letters=0) + [ESC], **long)
        yield case("FindReserve", (rng.randrange(101, 121), club()), office() + [("data", data["ReserveByPosition"], bytes(rng.choice((0, rng.randrange(12, 21))) for _ in range(14)))], "word")
    for n in range(4 * rounds):
        player = rng.randrange(101, 121) if n % 3 else rng.randrange(1, 3921)
        flags = [poke(rng.randrange(256), "PlayerRecords", player, "Flags"), poke(rng.choice((1, 16, 31, 32, 40, 120)), "PlayerRecords", player, "Confidence"), poke(rng.choice((22, 25, 30)), "Players", player, "PeakAge"),
                 poke(rng.choice((0, 0, 9)), "PlayerRecords", player, "Energy"), poke(rng.randrange(40), "PlayerRecords", player, "Injury")]
        running = [poke(n % 2, "MatchStarted"), poke(n % 2, "IsMatchOn"), poke(rng.randrange(2), "IsQuickResult"), poke(17, "MatchClubs", rng.randrange(2)), poke(40, "MatchClubs", 0), poke(17, "MatchClubs", 1)]
        for i in range(1, 23):
            running += [poke(rng.choice((0, 0, rng.randrange(201, 212))), "MatchPlayers", i, "Marked")]
        running += [poke(rng.choice((55, 60, 90, 10055, 0)), "Marks", side, i) for side in (0, 1) for i in range(1, 21)] + [poke(player, "SetPieceTakers", rng.randrange(2), 1)]
        yield case("DrawPlayerPanel", (player if n % 9 else 0,), office() + flags + running + [poke(int(n % 5 == 0), "OtherPlayerView")])
    for n in range(4 * rounds):
        s = office()
        player = rng.randrange(101, 121) if n % 3 else rng.randrange(1, 3921)
        s += [poke(rng.choice((17, 18, 25, 33)), "Players", player, "Age"), poke(rng.choice((100, 181, 250)), "Players", player, "Skill"), poke(rng.choice((8, 3)), "Players", player, "Nature")]
        years = [rng.choice((UP, DOWN, LEFT, RIGHT)) for _ in range(rng.randrange(3))]
        wage = [rng.choice((LEFT, RIGHT, UP, DOWN, PAGE_UP, PAGE_DOWN))] * rng.choice((0, 5, 60))
        fee = [rng.choice((LEFT, RIGHT, UP, DOWN, PAGE_UP, PAGE_DOWN, HOME, END)) for _ in range(rng.choice((0, 8, 40)))]
        offer = [*years, ENTER, *wage, ENTER, *[LEFT] * rng.randrange(3), ENTER, *fee, ENTER, *[ESC, ENTER] * rng.randrange(2), *[INSERT] * rng.randrange(2), ENTER]
        yield case("MakeContract", (player if n % 11 else 0, 0, rng.choice((0, 50000))), s, "byte" if n % 11 else None, keys=(offer + [ENTER]) * 6 if n % 7 else [ENTER, ESC, ESC, ESC], **{**long, "looks": 1})
    for n in range(8 * rounds):
        second = [poke(2, "GameState", "ActiveManager"), poke(17, "ManagerClubs", 2), poke(0, "ManagerClubs", 1), poke(10 ** 7, "Managers", 2, "Funds"),
                  *[poke(120 + i if i < 9 else 0, "GameState", "SecondSquad", 2, i) for i in range(1, 21)]] if n % 5 == 0 else []
        if n % 10 < 2:                                      # out with him
            yield case("ManageSquad", (1,), office() + second, keys=[*[DOWN] * rng.randrange(20), rng.choice("FU"), "Y", "Y", SPACE, "U", rng.choice("FU"), "Y", "Y", ESC, ESC, ESC], **{**long, "looks": 1})
        yield case("ManageSquad", (rng.choice((1, 2)),), office() + second, keys=fingers(rng.choice((10, 40, 80)), letters=0.4) + [ESC] * 4, **{**long, "looks": 1})
