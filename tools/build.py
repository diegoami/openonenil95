"""Assemble and link build/1-095.EXE from source. Never opens the original executable.

    python3 tools/build.py [--mixed]

Reads the generated modules (build/gen, or build/gen-mixed) and src/. `make analyze` writes the
generated modules from the owner's executable.
"""
import argparse
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
FPC = ROOT / ".cache/fpc"


def run(command):
    done = subprocess.run([str(c) for c in command], cwd=ROOT, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"{command[0]} failed:\n{done.stdout}{done.stderr}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mixed", action="store_true", help="link the Pascal versions of recovered routines")
    mixed = ap.parse_args().mixed
    tag = "-mixed" if mixed else ""
    sources = sorted((BUILD / f"gen{tag}").glob("*.asm"))
    if not sources:
        raise SystemExit(f"build/gen{tag} is empty: run `make analyze` with the private 1-095.EXE first.")
    sources.append(ROOT / "src/asm/stack.asm")
    if mixed:
        sources.append(ROOT / "src/asm/fpc_support.asm")
    objects = BUILD / f"obj{tag}"
    objects.mkdir(parents=True, exist_ok=True)
    for old in objects.iterdir():
        old.unlink()
    targets = [objects / (s.stem + ".obj") for s in sources]
    with ThreadPoolExecutor() as pool:
        list(pool.map(lambda st: run(["nasm", "-f", "obj", "-I", "src/include/", "-I", "src/asm/",
                                      "-o", st[1], st[0]]), zip(sources, targets)))
    if mixed:
        if not (FPC / "ppcross8086").exists():
            raise SystemExit("The mixed build needs Free Pascal for i8086: run `make bootstrap-pascal`.")
        for unit in sorted((ROOT / "src/pas").glob("*.pas")):
            run([FPC / "ppcross8086", "-n", "-Tmsdos", "-Cp80286", "-WmLarge", "-O2", f"-Fu{FPC / 'units'}",
                 f"-FE{objects}", unit])
            targets.append(objects / (unit.stem + ".o"))
    exe = BUILD / f"1-095{tag}.EXE"
    run([sys.executable, "tools/omflink.py", "config/link.json", exe, *targets, "--map",
         BUILD / f"1-095{tag}.map"])
    print(f"{exe.relative_to(ROOT)}: {exe.stat().st_size} bytes")


if __name__ == "__main__":
    main()
