import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
for p in (str(ROOT / "tools"), str(ROOT)):
    if p not in sys.path:
        sys.path.insert(0, p)
ORIGINAL = ROOT / os.environ.get("ORIGINAL", ".cache/orig/1-095.EXE")
needs_nasm = unittest.skipUnless(shutil.which("nasm"), "nasm is not installed")
needs_original = unittest.skipUnless(ORIGINAL.exists(), "the private 1-095.EXE is not available")
needs_fpc = unittest.skipUnless((ROOT / ".cache/fpc/units/system.ppu").exists(), "run `make bootstrap-pascal`")
LAYOUT = dict(order=["ONE", "TWO", "DATA", "STACK"], insert_before="DATA", discard_classes=["DWARF"],
              data="DATA", entry="start", stack="STACK", heap_min_paragraphs=0, heap_max_paragraphs=16)
STACK = "segment STACK align=16 class=STACK\nresb 0x4000\n"


def assemble(folder, name, text):
    source, out = Path(folder) / f"{name}.asm", Path(folder) / f"{name}.obj"
    source.write_text(text)
    subprocess.run(["nasm", "-f", "obj", "-I", f"{ROOT}/src/include/", "-I", f"{ROOT}/src/asm/", "-I", f"{ROOT}/src/gen/", "-o", out, source],
                   check=True, capture_output=True, text=True)
    return out


def temporary(test):
    folder = tempfile.TemporaryDirectory()
    test.addCleanup(folder.cleanup)
    return folder.name
needs_turbo = unittest.skipUnless((ROOT / ".cache/tp7/tp/TPC.EXE").exists() and shutil.which("dosbox"), "needs the owner's Turbo Pascal 7.0 and DOSBox")
