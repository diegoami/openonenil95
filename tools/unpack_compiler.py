"""Take TPC.EXE and TURBO.TPL from your own copy of Turbo Pascal 7.0 into .cache/tp7/tp, which git ignores.

    python3 tools/unpack_compiler.py SOURCE

SOURCE is a folder, a disk image (.img, .ima), an installer (.msi) or an archive (.zip, .7z, ...); archives and images inside
are opened too. Taken are only files with the digests below: the compiler that gives the original program. Needs 7z for
archives, mcopy (mtools) for disk images, msiextract (msitools) for installers; nothing for a folder with the two files.
"""
import argparse
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = {"TPC.EXE": "72211facc2159c758fd6db2a6076517568d82654f1a6b92539745af50274e3f0",
         "TURBO.TPL": "025cf348b34b737f7db84e98b77041d25c7d62e6210e2c410e660f5149c05896"}
DISKS, ARCHIVES = (".img", ".ima"), (".zip", ".7z", ".rar", ".cab", ".arj", ".lzh")
DEEPEST = 3                         # an archive in a disk image in an archive


class Refused(Exception):
    pass


def opened(source, folder):
    """Unpack one file into `folder`."""
    kind = source.suffix.lower()
    command = (["mcopy", "-s", "-n", "-i", source, "::*", folder] if kind in DISKS else
               ["msiextract", "-C", folder, source] if kind == ".msi" else ["7z", "x", "-y", f"-o{folder}", source])
    if not shutil.which(command[0]):
        package = {"mcopy": "mtools", "msiextract": "msitools", "7z": "7zip or p7zip-full"}[command[0]]
        raise Refused(f"{command[0]} is needed to open {source.name}: install {package}")
    done = subprocess.run(command, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace")
    if done.returncode and not any(folder.rglob("*")):
        raise Refused(f"{command[0]} cannot open {source.name}")


def candidates(source, work, depth=0):
    """Every file with one of the two names, archives inside included."""
    if source.is_dir():
        for file in sorted(f for f in source.rglob("*") if f.is_file() and not f.is_symlink()):
            if file.name.upper() in FILES:
                yield file
            elif file.suffix.lower() in (*DISKS, *ARCHIVES, ".msi") and depth < DEEPEST:
                try:
                    yield from candidates(file, work, depth + 1)
                except Refused as problem:
                    print(problem, file=sys.stderr)
    elif source.name.upper() in FILES:
        yield source
    else:
        folder = Path(tempfile.mkdtemp(dir=work))
        opened(source, folder)
        yield from candidates(folder, work, depth + 1)


def take(source, target, wanted=FILES):
    """Copy the two files to `target`, or raise Refused and copy none."""
    with tempfile.TemporaryDirectory() as work:
        found, others = {}, []
        for file in candidates(source, Path(work)):
            name, digest = file.name.upper(), hashlib.sha256(file.read_bytes()).hexdigest()
            if digest == wanted[name]:
                found.setdefault(name, file.read_bytes())
            else:
                others.append(f"{name} {digest}")
        missing = [name for name in wanted if name not in found]
        if missing:
            text = f"not found in {source}: {', '.join(missing)}"
            raise Refused(text + (f". There, but another version than the one that gives the original: {'; '.join(others)}" if others else ""))
    target.mkdir(parents=True, exist_ok=True)
    for name, data in found.items():
        (target / name).write_bytes(data)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("source", type=Path)
    ap.add_argument("--target", type=Path, default=ROOT / ".cache/tp7/tp")
    a = ap.parse_args()
    if not a.source.exists():
        raise SystemExit(f"{a.source} does not exist")
    try:
        take(a.source, a.target)
    except Refused as problem:
        raise SystemExit(str(problem))
    print(f"TPC.EXE and TURBO.TPL are in {a.target}. Next: make turbo")


if __name__ == "__main__":
    main()
