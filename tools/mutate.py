"""Does the differential notice mistakes? Change the Pascal in one place, rebuild, compare; repeat.

    python3 tools/mutate.py ORIGINAL.EXE src/pas/UNIT.pas [--sample N] [--rounds N] [--jobs N]

A mutant changes one number, comparison, sign or Boolean operator below `implementation`. Survivors are
printed: each is a gap in the unit's cases or a change without effect. The unchanged build is compared first:
it must be equal, and a mutant that takes far longer than it is counted as "never returned". Works in a temporary directory;
the source and the build are not touched. Needs `make build-mixed` first.
"""
import argparse
import random
import re
import subprocess
import sys
import tempfile
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build  # noqa: E402

UNITS = {"runtime.pas": "26B9", "studio.pas": "24AC", "start.pas": "0", "career.pas": "0005", "finance.pas": "6E4", "season.pas": "1EE", "compet.pas": "1B51", "match.pas": "AB5", "matchday.pas": "AB5", "matchaux.pas": "1994", "helpers.pas": "231A"}
SWAP = {"<": "<=", "<=": "<", ">": ">=", ">=": ">", "<>": "=", "+": "-", "-": "+", "and": "or", "or": "and",
        "True": "False", "False": "True", "Inc": "Dec", "Dec": "Inc", "Gain": "Loss", "Loss": "Gain"}
TOKEN = re.compile(r"\$[0-9A-Fa-f]+|\b\d+\b|<=|>=|<>|(?<!:)[<>]|(?<![(,=] )[+-](?= )|\b(?:and|or|True|False|Inc|Dec|Gain|Loss)\b")


def mutants(source):
    """[(line number, description, mutated source)]"""
    start = source.index("implementation")
    blank = re.sub(r"\{.*?\}", lambda m: re.sub(r"[^\n]", " ", m[0]), source, flags=re.S)
    out, inside = [], False
    at = 0
    for number, line in enumerate(blank.splitlines(keepends=True), 1):
        begin, at = at, at + len(line)
        if re.match(r"\s*begin\b", line):
            inside = True
        if re.match(r"(function|procedure|const|var|type)\b", line):
            inside = False
        if begin < start or not inside:
            continue
        for m in TOKEN.finditer(line):
            old = m[0]
            if old in SWAP:
                new = SWAP[old]
            elif old.startswith("$"):
                new = f"${(int(old[1:], 16) + 1) & 0xFFFF:X}"
            else:
                new = str(int(old) + 1)
            a = begin + m.start()
            out.append((number, f"{old} -> {new}: {source[begin:at].strip()}", source[:a] + new + source[a + len(old):]))
    return out


def trial(args, name, mutant):
    number, what, text = mutant
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder)
        (folder / name).write_text(text)
        fpc = ROOT / ".cache/fpc"
        done = subprocess.run([fpc / "ppcross8086", "-n", "-Tmsdos", "-Cp80286", "-WmLarge", "-O2", f"-Fu{fpc / 'units'}",
                               f"-Fu{ROOT}/src/pas", f"-Fu{ROOT}/src/gen", f"-FE{folder}", folder / name], capture_output=True)
        if done.returncode:
            return "does not compile", number, what
        objects = [folder / o.name if o.stem == Path(name).stem else o for o in sorted((ROOT / "build/obj-mixed").iterdir())
                   if o.suffix in (".obj", ".o")]
        link = subprocess.run([sys.executable, ROOT / "tools/omflink.py", ROOT / "config/link.json", folder / "m.exe", *objects,
                               "--map", folder / "m.map", *build.replaced_options()], capture_output=True, text=True)
        if link.returncode:
            return "does not link", number, what
        try:
            run = compare(args, name, folder / "m.exe", args.limit)
        except subprocess.TimeoutExpired:
            return "never returned", number, what
        return ("SURVIVED" if run.returncode == 0 else "noticed"), number, what


def compare(args, name, built, limit=None):
    return subprocess.run([sys.executable, ROOT / "tools/differential.py", args.original, "--built", built,
                           "--rounds", str(args.rounds), "--unit", UNITS[name], "--quick"], capture_output=True, text=True, timeout=limit)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("source", type=Path)
    ap.add_argument("--sample", type=int, default=0, help="this many mutants, chosen by a fixed seed; 0 = all")
    ap.add_argument("--lines", type=int, nargs="*", help="only mutants of these source lines")
    ap.add_argument("--rounds", type=int, default=25)
    ap.add_argument("--jobs", type=int, default=4)
    args = ap.parse_args()
    found = mutants(args.source.read_text())
    if args.lines:
        found = [m for m in found if m[0] in args.lines]
    if args.sample:
        found = sorted(random.Random(95).sample(found, min(args.sample, len(found))))
    began = time.monotonic()
    clean = compare(args, args.source.name, ROOT / "build/1-095-mixed.EXE")
    if clean.returncode:
        raise SystemExit("the unchanged build differs already: " + clean.stdout + clean.stderr)
    args.limit = 60 + 4 * (time.monotonic() - began)     # they share the computer
    counts = Counter()
    with ThreadPoolExecutor(args.jobs) as pool:
        for verdict, number, what in pool.map(lambda m: trial(args, args.source.name, m), found):
            counts[verdict] += 1
            if verdict == "SURVIVED":
                print(f"SURVIVED line {number}: {what}", flush=True)
    print(f"{len(found)} mutants: {dict(counts)}")


if __name__ == "__main__":
    main()
