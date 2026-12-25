"""Run builds of the game side by side in DOSBox with the same keys and compare what they show.

    python3 tools/run_dosbox.py GAMEDIR --out build/dosbox NAME=EXE NAME=EXE ... --keys y Return ...

Each build gets a fresh private copy of GAMEDIR (the owner's data files) with its EXE as
1-095.EXE, its own X display and DOSBox. After start-up and after every key the frames of
one blink period are recorded (the game blinks some prompts); `wait:SECONDS` waits instead of
pressing, and `moving:KEY` presses while a match runs, where two runs never show the same frame: nothing is
recorded. A screen is equal when the two builds showed at least one identical complete frame.
Reported per build: screens equal to the first build's, and digests of files the game changed.
Exit status 1 when anything differs. Screenshots show the game: keep them private.
Needs dosbox, Xvfb, xdotool and ImageMagick's import.
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

CONFIG = """[sdl]
output=surface
[dosbox]
memsize=16
[cpu]
core=normal
cputype=386
cycles=fixed {cycles}
[mixer]
nosound=true
[autoexec]
mount c {folder}
c:
1-095.EXE
echo EXITED %ERRORLEVEL% > EXITED.TXT
"""


def digests(folder):
    return {p.name.upper(): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(folder.iterdir()) if p.is_file()}


def look(shot, env):
    """Digests of the frames seen during one blink period; the last frame is saved as `shot`."""
    seen = set()
    for i in range(5):
        raw = subprocess.run(["import", "-window", "root", "-depth", "8", "rgb:-"], env=env, check=True,
                             capture_output=True).stdout
        seen.add(hashlib.sha256(raw).hexdigest())
        time.sleep(0.15)
    subprocess.run(["convert", "-size", "800x600", "-depth", "8", "rgb:-", str(shot)], input=raw, check=True)
    return sorted(seen)


def play(name, exe, display, a):
    folder = Path(tempfile.mkdtemp(prefix=f"onenil95-{name}-"))
    for f in a.gamedir.iterdir():
        if f.is_file():
            shutil.copy(f, folder / f.name)
    shutil.copy(exe, folder / "1-095.EXE")
    before = digests(folder)
    config = folder.with_suffix(".conf")
    config.write_text(CONFIG.format(folder=folder, cycles=a.cycles))
    env = dict(os.environ, DISPLAY=f":{display}", SDL_AUDIODRIVER="dummy")
    quiet = dict(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    x = subprocess.Popen(["Xvfb", f":{display}", "-screen", "0", "800x600x24"], **quiet)
    shots = []
    try:
        time.sleep(1)
        box = subprocess.Popen(["dosbox", "-conf", str(config)], env=env, **quiet)
        try:
            time.sleep(a.start)
            for i, key in enumerate(["start", *a.keys]):
                if key.startswith("wait:"):
                    time.sleep(float(key[5:]))
                elif key != "start":
                    key, moving = key.removeprefix("moving:"), key.startswith("moving:")
                    subprocess.run(["xdotool", "keydown", key], env=env, **quiet)
                    time.sleep(0.08)
                    subprocess.run(["xdotool", "keyup", key], env=env, **quiet)
                    time.sleep(a.step)
                    if moving:
                        continue
                shots.append(look(a.out / f"{name}-{i:02}.png", env))
        finally:
            box.terminate()
            box.wait()
    finally:
        x.terminate()
        x.wait()
    after = digests(folder)
    return name, shots, {k: v for k, v in after.items() if before.get(k) != v}, str(folder)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("gamedir", type=Path)
    ap.add_argument("builds", nargs="+", help="NAME=EXE; the first is the reference")
    ap.add_argument("--keys", nargs="*", default=[])
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--start", type=float, default=6)
    ap.add_argument("--step", type=float, default=1.5)
    ap.add_argument("--cycles", type=int, default=20000)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    builds = [b.split("=", 1) for b in a.builds]
    with ThreadPoolExecutor() as pool:
        results = list(pool.map(lambda i: play(builds[i][0], builds[i][1], 100 + os.getpid() % 5000 * 4 + i, a), range(len(builds))))
    reference = results[0]
    ok = True
    report = {}
    for name, shots, changed, folder in results:
        same = [bool(set(x) & set(y)) for x, y in zip(shots, reference[1])]
        files = changed == reference[2]
        ok &= all(same) and files
        report[name] = dict(screens=shots, changed_files=changed, folder=folder)
        print(f"{name}: {sum(same)}/{len(same)} screens equal, first difference "
              f"{same.index(False) if False in same else None}; changed files {sorted(changed)} "
              f"{'equal' if files else 'DIFFERENT'}")
    (a.out / "report.json").write_text(json.dumps(report, indent=1))
    raise SystemExit(not ok)


if __name__ == "__main__":
    main()
