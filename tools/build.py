"""Assemble and link build/1-095.EXE from source. Never opens the original executable.

    python3 tools/build.py [--mixed]

Reads src/gen (generated once from the owner's executable by `make analyze`, and committed) and the
hand-written files in src/asm and src/pas.
"""
import argparse
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
FPC = ROOT / ".cache/fpc"
sys.path.insert(0, str(ROOT / "tools"))
import datatypes  # noqa: E402


def run(command):
    done = subprocess.run([str(c) for c in command], cwd=ROOT, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"{command[0]} failed:\n{done.stdout}{done.stderr}")


def replaced_units():
    """Names of the units whose Pascal version stands in for the whole generated file."""
    units = {int(r[0], 16): r[1] for r in datatypes.table("config/units.tsv")}
    segments = json.loads((ROOT / "src/gen/generate.json").read_text())["segments"]
    sizes = {s: int(segments[f"{s:04X}"]) for s, name in units.items() if name not in ("DATA", "STACK")}
    return [units[s] for s in datatypes.whole_units(datatypes.table("config/recovered.tsv"), sizes)]


def replaced_options():
    return [x for name in replaced_units() for x in ("--replaced", name)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mixed", action="store_true", help="link the Pascal versions of recovered routines")
    mixed = ap.parse_args().mixed
    tag = "-mixed" if mixed else ""
    sources = sorted((ROOT / "src/gen").glob("*.asm"))
    if not sources:
        raise SystemExit("src/gen is empty: restore it from git, or run `make analyze`.")
    replaced = []
    if mixed:
        replaced = replaced_units()
        sources = [s for s in sources if s.stem not in replaced]
        sources += [ROOT / "src/asm/fpc_support.asm", ROOT / "src/asm/tp_glue.asm", ROOT / "src/asm/interrupts.asm"]
    sources.append(ROOT / "src/asm/stack.asm")
    exe = BUILD / f"1-095{tag}.EXE"
    exe.unlink(missing_ok=True)         # a failed build must not leave an older program to verify
    objects = BUILD / f"obj{tag}"
    objects.mkdir(parents=True, exist_ok=True)
    for old in objects.iterdir():
        old.unlink()
    targets = [objects / (s.stem + ".obj") for s in sources]
    with ThreadPoolExecutor() as pool:
        list(pool.map(lambda st: run(["nasm", "-f", "obj", *(["-DMIXED"] if mixed else []), "-I", "src/include/", "-I", "src/asm/", "-I", "src/gen/",
                                      "-o", st[1], st[0]]), zip(sources, targets)))
    if mixed:
        if not (FPC / "ppcross8086").exists():
            raise SystemExit("The mixed build needs Free Pascal for i8086: run `make bootstrap-pascal`.")
        for unit in sorted((ROOT / "src/pas").glob("*.pas")):
            run([FPC / "ppcross8086", "-n", "-Tmsdos", "-Cp80286", "-WmLarge", "-O2", f"-Fu{FPC / 'units'}",
                 "-Fusrc/pas", "-Fusrc/gen", f"-FE{objects}", unit])
            if (objects / (unit.stem + ".o")).exists():       # a unit of declarations has none
                targets.append(objects / (unit.stem + ".o"))
    run([sys.executable, "tools/omflink.py", "config/link.json", exe, *targets, "--map",
         BUILD / f"1-095{tag}.map", *(replaced_options() if mixed else [])])
    print(f"{exe.relative_to(ROOT)}: {exe.stat().st_size} bytes")


if __name__ == "__main__":
    main()
