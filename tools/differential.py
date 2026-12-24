"""Original against recovered: the compiled Pascal routines of the mixed build.

    python3 tools/differential.py 1-095.EXE [--built build/1-095-mixed.EXE --map build/1-095-mixed.map]

The original machine code runs from the owner's executable; the recovered routines run from the
mixed build, where they are compiled Pascal at other addresses. Compared after every call: result
(AX, or AL for a one-byte result), SP, BP, DS, SS, DF and every write outside the stack. The seed is not
reset inside a sequence, so the order of draws is compared too.
"""
import argparse
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import emu  # noqa: E402
import mz  # noqa: E402
import unpack  # noqa: E402

ORIGINAL = {"Studio_NextRandom": (0x24AC, 0x0CDC), "Studio_Random": (0x24AC, 0x0D01),
            "Studio_OneIn": (0x24AC, 0x0D1C), "Studio_CoinFlip": (0x24AC, 0x0D3F),
            "Pitch_Within39x9": (0x1994, 0x081B), "Pitch_Within37x8": (0x1994, 0x084B),
            "Clamp1To32": (0x1994, 0x0DAE), "DATA_BASE": (0x2854, 0)}
BYTE_RESULT = {"Studio_OneIn", "Studio_CoinFlip", "Pitch_Within39x9", "Pitch_Within37x8", "Clamp1To32"}
SEED, SEED_PTR, OTHER = 0xA51C, 0xDE84, 0xF000   # OTHER: a scratch seed in unused storage
EDGES = (0, 1, 2, 3, 0x7F, 0x80, 0xFF, 0x100, 0x7FFF, 0x8000, 0xFFFE, 0xFFFF)


def cases(count):
    rng = random.Random(95)
    for seed in EDGES:
        for n in EDGES:
            yield seed, n
    for _ in range(count):
        yield rng.randrange(65536), rng.choice((rng.randrange(65536), rng.randrange(1, 101)))


def argument_words():
    """One-word arguments for the pure helpers: every byte pair near a limit, then every byte."""
    near = [b & 0xFF for b in (-128, -127, -40, -39, -38, -37, -36, -10, -9, -8, -7, -1, 0, 1, 2, 7, 8, 9, 10, 31, 32,
                               33, 36, 37, 38, 39, 40, 126, 127)]
    yield from (a | b << 8 for a in near for b in near)
    yield from range(256)


def compare(old, new, old_at, new_at, count=1500):
    """The number of calls compared, and the first mismatch or None."""
    calls = 0
    for name in ("Pitch_Within39x9", "Pitch_Within37x8", "Clamp1To32"):
        for w in argument_words():
            got = [m.call(*at[name], w) for m, at in ((old, old_at), (new, new_at))]
            for r in got:
                r["ax"] &= 0xFF
            calls += 1
            if got[0] != got[1]:
                return calls, dict(routine=name, argument=w, original=got[0], recovered=got[1])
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("--built", type=Path, default=ROOT / "build/1-095-mixed.EXE")
    ap.add_argument("--map", type=Path, default=ROOT / "build/1-095-mixed.map")
    a = ap.parse_args()
    module, built = unpack.recover(a.original.read_bytes()), mz.parse(a.built.read_bytes())
    at = emu.symbols(a.map)
    calls, bad = compare(emu.Machine(module, ORIGINAL["DATA_BASE"][0]),
                         emu.Machine(built, at["DATA_BASE"][0]), ORIGINAL, at)
    if bad:
        print("FIRST MISMATCH", bad)
        raise SystemExit(1)
    print(f"EQUAL: {calls} calls of {len(ORIGINAL) - 1} routines, original machine code against {a.built.name} "
          f"(NextRandom at {at['Studio_NextRandom'][0]:04X}:{at['Studio_NextRandom'][1]:04X}).")


if __name__ == "__main__":
    main()
