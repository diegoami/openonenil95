"""Test calls for the studio library's random numbers, 24AC:0CDC-0D5E.

Compared after every call: result (AX, or AL for a one-byte result), SP, BP, DS, SS, DF and every write outside
the stack. The seed is not reset inside a sequence, so the order of draws is compared too.
"""
import random

BYTE_RESULT = {"Studio_OneIn", "Studio_CoinFlip"}
SEED, SEED_PTR, OTHER = 0xA51C, 0xDE84, 0xF000   # OTHER: a scratch seed in unused storage
EDGES = (0, 1, 2, 3, 0x7F, 0x80, 0xFF, 0x100, 0x7FFF, 0x8000, 0xFFFE, 0xFFFF)


def cases(count):
    rng = random.Random(95)
    for seed in EDGES:
        for n in EDGES:
            yield seed, n
    for _ in range(count):
        yield rng.randrange(65536), rng.choice((rng.randrange(65536), rng.randrange(1, 101)))


def compare(old, new, old_at, new_at, count=1500):
    """The number of calls compared, and the first mismatch or None."""
    calls = 0
    for m in (old, new):
        m.poke(SEED_PTR, SEED, m.ds)
    for seed, n in cases(count):
        plan = [("Studio_NextRandom", OTHER, n), ("Studio_Random", n), ("Studio_OneIn", n), ("Studio_CoinFlip",)]
        for m in (old, new):
            m.poke(SEED, seed, 0x1234)
            m.poke(OTHER, seed ^ 0x5555)
        for name, *args in plan:
            got = []
            for m, at in ((old, old_at), (new, new_at)):
                words = [m.ds, *args] if name == "Studio_NextRandom" else args
                r = m.call(*at[name], *words)
                if name in BYTE_RESULT:
                    r["ax"] &= 0xFF
                got.append(r)
            calls += 1
            if got[0] != got[1]:
                return calls, dict(routine=name, seed=seed, n=n, original=got[0], recovered=got[1])
    return calls, None
