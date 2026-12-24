"""Checks on the owner's executable. Skipped, visibly, when it is absent."""
import json
import struct
import unittest
from pathlib import Path

from tests.support import ORIGINAL, ROOT, needs_nasm, needs_original, assemble, temporary
import analyze
import generate
import mz
import omflink
import unpack
import verify


@needs_original
class Original(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = ORIGINAL.read_bytes()
        cls.module = unpack.recover(cls.data)

    def test_target(self):
        self.assertEqual(unpack.report(self.data, self.module), json.loads((ROOT / "target.json").read_text()))

    def test_three_startup_edges_after_loading(self):
        for segment in (0x0100, 0x1234):
            image = mz.load(self.module, segment)
            calls = [struct.unpack_from("<BHH", image, 5 * i) for i in range(3)]
            self.assertEqual(calls, [(0x9A, o, segment + s) for s, o in
                                     ((0x26B9, 0x0000), (0x24AC, 0x1EEE), (0x244A, 0x000D))])

    def test_stack_default_and_heap_maximum(self):
        h = self.module.header
        self.assertEqual(h["minalloc"], h["ss"] + h["sp"] // 16 - len(self.module.image) // 16)
        self.assertEqual((h["maxalloc"] - h["minalloc"]) * 16, 655360)

    @needs_nasm
    def test_generated_source_rebuilds_the_program(self):
        p = analyze.load_program(ORIGINAL)
        self.assertEqual(p.conflicts, [])
        for recovered in (True, False):
            folder = Path(temporary(self))
            g = generate.Generator(p, folder, recovered).run()
            self.assertEqual(g.fallback, [])
            if recovered:
                for f in folder.glob("*.asm"):
                    self.assertEqual(f.read_text(), (ROOT / "src/gen" / f.name).read_text(), f"{f.name}: run `make analyze`")
            objects = [assemble(folder, f.stem, f.read_text()) for f in sorted(folder.glob("*.asm"))]
            objects.append(assemble(folder, "stack_segment", (ROOT / "src/asm/stack.asm").read_text()))
            exe, _ = omflink.link(objects, json.loads((ROOT / "config/link.json").read_text()))
            wrong, _ = verify.compare(mz.parse(exe), json.loads((ROOT / "target.json").read_text()))
            self.assertEqual(wrong, {})


if __name__ == "__main__":
    unittest.main()
