"""Test calls for the unit at 1994. Each case is (routine, arguments, pokes, options).

An argument is a word or ("ds", offset), a far pointer to a variable. Pokes change the world for one call.
Arguments cover each branch's limits on purpose; tools/differential.py reports the original's
instructions that no case reached.
"""
FIRST_LEG_WEEKS = (12, 22, 33, 43, 53)


def cases(world, rng, rounds):
    data = {n: i.offset for n, i in world.by_name.items()}

    def poke(value, name, *steps):
        space, at, kind = world.where(name, *steps)
        return space, at, world.pack(kind, value)

    def club():
        return rng.randrange(1, 177)

    def squad(c):
        """Defined values for the first eleven, with outfield players to score."""
        out = []
        for i in range(12, 21):             # the reserves: played or not, skill at the limit of its step
            n = 1 + (c * 20 + i) % 3920
            out += [poke(rng.choice((n, n, n, 0)), "Clubs", c, "Squad", i), poke(rng.choice((15, 19, 20, 33)), "Players", n, "Age"),
                    poke(rng.choice((0x50, 0x51, 0x52, 0x53, 200)), "Players", n, "Unknown04"),
                    poke(rng.randrange(8), "PlayerRecords", n, "Unknown0B"),
                    poke(rng.choice((0, 1, 2)), "PlayerRecords", n, "ContractWeeks")]
        for i in range(1, 12):
            n = 1 + (c * 20 + i) % 3920
            out += [poke(n, "Clubs", c, "Squad", i), poke(0 if i == 1 and rng.random() < 0.7 else rng.randrange(1, 14), "Players", n, "OwnPosition"),
                    poke(rng.randrange(1, 14), "Players", n, "Position"), poke(rng.choice((90, 200, 255, rng.randrange(1, 256))), "Players", n, "Unknown04"),
                    poke(rng.choice((15, 17, 18, 19, 20, 33)), "Players", n, "Age"),
                    poke(rng.choice((0, 254, 255)), "Players", n, "Unknown03")]
        return out

    def place(rows=9, columns=39):
        return (rng.randint(-rows, rows) & 0xFF) | (rng.randint(-columns, columns) & 0xFF) << 8

    def cell_at(page, p):
        row, column = ((p & 0xFF) ^ 0x80) - 0x80, ((p >> 8) ^ 0x80) - 0x80
        return page, 15 + row, 40 + column

    seed = lambda: poke(rng.randrange(65536), "RandSeed")
    marker = data["MatchPlayers"]
    parked, off_ball = 0x00F7, 0x000B

    def marker_pokes():
        now, shown = place(), place()
        if rng.random() < 0.2:
            shown = now
        if rng.random() < 0.15:
            now = off_ball
        if rng.random() < 0.15:
            shown = off_ball
        cell = rng.choice((0x0CFE, 0x0EFE, 0x0EAF, 0x0EAE, 0x0507, 0x0F07, 0x0F09, 0x1234))
        same = rng.choice((0x0720, 0x07DB))
        body = b"".join(w.to_bytes(2, "little") for w in (now, shown, rng.choice((0x0F07, 0x0EAE, 0x0CFE)))) + bytes([7])
        reach = rng.choice((1, 2, 500))
        body += b"".join((rng.randint(-reach, reach) & 0xFFFF).to_bytes(2, "little") for _ in range(2))
        body += rng.choice((0, 1, 2, 300)).to_bytes(2, "little") + bytes([rng.randrange(256), rng.choice((0, 1))])
        out = [("data", marker, body), poke(rng.choice((0, 0, 1)), "g_D074")]
        for page, value in (("MatchView", cell), ("PitchView", 0x0720)):
            out.append(poke(value.to_bytes(2, "little"), *cell_at(page, shown)))
        for page, value in (("MatchView", same), ("PitchView", rng.choice((same, 0x0720)))):
            if now != shown:
                out.append(poke(value.to_bytes(2, "little"), *cell_at(page, now)))
        return out

    sound = lambda: [poke(rng.choice((0, 1, 1, 1)), "GameState", "Unknown02"), poke(rng.choice((0, 0, 1)), "SoundOff"),
                     poke(rng.choice((0, 0, 0, 1)), "g_DE8C")]
    here = ("ds", marker)
    # every limit of the pure routines, once
    for week in (*range(1, 59), 256 + 12, 256 + 53):
        for kind in (5, 6, 7, 8, 9) if week in (11, 12, 13, 21, 22, 23, 32, 33, 34, 42, 43, 44, 52, 53, 54) else (6, 8):
            yield "IsSecondLeg", (9, week), [poke(kind, "Fixtures", 9, min(week, 58), "Kind")] if week < 59 else [], dict(result="byte")
    for name in ("Pitch_Within39x9", "Pitch_Within37x8"):
        for across in (0, 7, 8, 9, 10, 0x80, 0xF6, 0xF7, 0xF8, 0xF9):
            for along in (0, 36, 37, 38, 39, 40, 0x7F, 0x80, 0xD8, 0xD9, 0xDA, 0xDB, 0xDC):
                yield name, (along << 8 | across,), [], dict(result="byte")
    for shift in (2, 3, 4, 5, 14, 16):           # notes 9 and 7 plus this: 11 and 12, an octave on or not
        yield "PlayWhistle", (1,), \
            [poke(1, "GameState", "Unknown02"), poke(0, "SoundOff"), poke(1, "NoteTicks"), poke(shift, "NoteShift")], {}
    for value in (0, 1, 2, 31, 32, 33, 0x7F, 0x80, 0xFF):
        yield "Clamp1To32", (value,), [], dict(result="byte")
    for _ in range(rounds):
        yield "StartTimer", (), [], {}
        yield "StopTimer", (), [poke(rng.randbytes(4), "OldTimerVector")], {}
        yield "StopMatchTimer", (), [poke(rng.randbytes(4), "OldTimerVector")], {}
        yield "TimerTick", (), [poke(rng.choice((0, 1, 2, 0xFFFF)), "MatchDelay"), poke(rng.choice((0, 1, 63, 64, 65)), "TimerDivider")], \
            dict(interrupt=True, ticks=rng.choice((0, 1, 0xFFFF, 0x10000, 0x7FFFFFFF, 0x80000000, 0xFFFFFFFF)))
        yield "WaitTicks", (rng.choice((0, 1, 5)),), sound(), {}
        yield "Beep", (rng.choice((1, 18, 19, 440, 1000, 65535)), rng.choice((0, 3))), sound(), {}
        yield "PlayWhistle", (rng.choice((0, 1, 2)),), [*sound(), poke(rng.choice((1, 2)), "NoteTicks"),
                                                       poke(rng.randrange(0, 40), "NoteShift")], {}
        yield "FirstLegWeek", (rng.choice(FIRST_LEG_WEEKS),), [], dict(result="word")
        c, week = club(), rng.choice((*FIRST_LEG_WEEKS, rng.randrange(1, 59)))
        yield "IsSecondLeg", (c, week), [poke(rng.choice((5, 6, 7, 8, 9)), "Fixtures", c, week, "Kind")], dict(result="byte")
        goals = [poke(rng.choice((0, 0, 1, 9, 11)), "MatchGoals", i) for i in (0, 1)] + \
            [poke(rng.choice((0, 3, 255)), "HalfTimeGoals", i) for i in (0, 1)]
        yield "ShowScore", (("ds", data["WorkPage"]),), goals, {}
        a, b = club(), club()
        week = rng.choice(FIRST_LEG_WEEKS)
        stats = [*goals, poke(a, "MatchClubs", 0), poke(b, "MatchClubs", 1), poke(week, "GameState", "Week"),
                 poke(rng.choice((6, 7, 1)), "Fixtures", b, week, "Kind"),
                 poke(rng.choice((0, rng.randrange(1, 3921))), "ManOfTheMatch"), poke(rng.choice((0, 0, 1)), "g_D075"),
                 poke(rng.choice((0, 1)), "g_0D18"), poke(rng.randrange(1, 16), "SideColours", 0), poke(9, "SideColours", 1),
                 poke(rng.choice((0, rng.randrange(1, 2000))), "Possession", 0), poke(rng.choice((0, rng.randrange(1, 700))), "Possession", 1),
                 poke(rng.randrange(65536), "Territory", 0), poke(rng.randrange(1, 65536), "Territory", 1),
                 poke(rng.randbytes(20), "MatchCounts")]
        for side in (0, 1):
            for i in range(1, 12):
                n = rng.choice((0, 1, rng.randrange(1, 3921), rng.randrange(1, 3921)))
                stats += [poke(n, "MatchScorers", side, i, "Player"),
                          poke(rng.choice((1, 45, 128, 129, 200)), "MatchScorers", side, i, "Minute")]
                if n and rng.random() < 0.5:
                    stats.append(poke(n, "Clubs", (a, b)[side], "Squad", rng.randrange(12, 21)))
        yield "ShowMatchStatistics", (rng.choice((0, 1)), rng.choice((0, 1))), stats, {}
        for name in ("Pitch_Within39x9", "Pitch_Within37x8"):
            yield name, (rng.randrange(256) << 8 | rng.choice((0, 8, 9, 10, 0xF6, 0xF7, 0xF8, 0x80)),), [], dict(result="byte")
        yield "Clamp1To32", (rng.randrange(256),), [], dict(result="byte")
        for _ in range(4):
            yield "MoveMarker", (here,), marker_pokes(), {}
            yield "MoveBall", (here,), marker_pokes(), {}
        yield "HideMarker", (here,), marker_pokes(), {}
        yield "ResetMarker", (here,), marker_pokes(), {}
        yield "ResetBall", (here,), marker_pokes(), {}
        yield "PlaceMarker", (rng.choice((0x0EAE, 0x0EAF, 0x0CFE)), place(9, 38), here), marker_pokes(), {}
        yield "WeightedDistance", (here,), marker_pokes(), dict(result="word")
        yield "LastUsableSlot", (), [poke(rng.choice((0, 1)), "Competitive")], dict(result="word")
        whole = rng.choice((0, rng.randrange(1, 5000)))
        yield "ShowPercentage", (rng.choice((0, 1)), rng.randrange(0, whole + 1), whole, rng.randrange(1, 26), rng.randrange(12, 81)), \
            [poke(rng.randrange(1, 16), "TextColour")], {}
        for _ in range(4):
            c = club()
            yield "SetTeamInstructions", (c, rng.randrange(256)), \
                [seed(), poke(1, "Clubs", c, "Squad", 1), poke(0, "Clubs", c, "Squad", 2),
                 *(poke(rng.choice(v), "Players", n, f) for n in (0, 1)
                   for f, v in (("Age", (16, 22, 34)), ("Unknown05", range(1, 21)), ("Position", range(14)), ("OwnPosition", range(14))))], {}
        a, b = club(), club()
        yield "PrepareComputerTeams", (), [seed(), poke(a, "MatchClubs", 0), poke(b, "MatchClubs", 1), *squad(a), *squad(b),
                                           poke(rng.choice((0, a)), "ManagerClubs", 1), poke(rng.choice((0, b)), "ManagerClubs", 2)], {}
        yield "PriceStep", (rng.randrange(257),), [], dict(result="long")
        limits = (0, 4, 5, 54, 55, 74, 75, 94, 95, 134, 135, 204, 205, 354, 355, 5055, 5056,
                  10004, 10005, 10006, 10054, 10055, 10056, 10074, 10075, 10076)
        for equal in (0, 0, 0, 1):
            a, b = club(), club()
            b = a if equal else b
            marks = [poke(rng.choice(limits), "g_D148", s, i) for s in (0, 1) for i in range(1, 21)]
            yield "AfterMatchForm", (a, b), [seed(), *squad(a), *squad(b), *marks, poke(a, "MatchClubs", 0), poke(b, "MatchClubs", 1),
                                         poke(rng.choice((0, 0, 1, 5)), "g_D086"), poke(rng.choice((0, 0, 2, 5)), "g_D087"),
                poke(rng.choice((0, 3)), "Clubs", a, "Place"), poke(rng.choice((0, 3)), "Clubs", b, "Place"),
                *([poke(rng.choice((1, a)), "Clubs", a, "Squad", 1)] if rng.random() < 0.3 else []), poke(rng.randbytes(1), "Players", 1, "Unknown05"),
                                         *goals, poke(rng.choice((0, 1)), "Competitive"), poke(rng.choice((0, 0, 0, 1)), "g_D075"),
                                         poke(rng.choice((0, 1)), "Clubs", a, "Unknown3A"), poke(0, "Clubs", b, "Unknown3A"),
                                         *(poke(a if i % 2 else b, "Players", 1 + ((a if i % 2 else b) * 20 + 1 + i % 11) % 3920, "Club")
                                           for i in range(22))], {}
        n = rng.randrange(1, 3921)
        yield "StepPlayerFlags", (n,), [poke(rng.randrange(256), "PlayerRecords", n, "Unknown0B")], {}
        yield "Injure", (n,), [seed()], {}
        week = rng.randrange(1, 58)
        yield "RecoverIdleClubs", (), [seed(), poke(week, "GameState", "Week"), poke(rng.choice((0, 5)), "Fixtures", 1, week, "Opponent"),
                                       poke(0, "Fixtures", 176, week, "Opponent"), poke(1, "Clubs", 1, "Squad", 3),
                                       poke(0, "PlayerRecords", 1, "Unknown08"), poke(0, "PlayerRecords", 1, "Unknown0E")], {}
        c = club()
        m = rng.choice((1, 2))
        yield "StepSecondSquad", (m,), [seed(), poke(rng.choice((0, c, c, c)), "ManagerClubs", m),
                                        *(poke(rng.choice((15, 17, 18, 19)), "Players", rng.randrange(3921), "Age") for _ in range(800))], {}
        yield "CountGame", (n,), [poke(rng.choice((0, 1)), "Competitive"), poke(rng.choice((0, 65535)), "PlayerRecords", n, "CareerGames")], {}
        for _ in range(4):
            c = club()
            yield "StepSquad", (c, rng.choice((0, 1, 3, 7, 255, 255, 0xFFFF)), rng.choice((0, 1, 4))), \
                [seed(), *squad(c), poke(rng.choice((0, c, c)), "ManagerClubs", 1), poke(rng.choice((0, 1, 1)), "Competitive"),
                 poke(rng.choice((1, 1 + (c * 20 + 12) % 3920)), "Clubs", c, "Squad", 12)], {}
        yield "EitherManaged", (club(), club()), [], dict(result="byte")
