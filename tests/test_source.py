"""Instruction text, the linker, and the hand-written sources, on synthetic programs."""
import json
import struct
import subprocess
import unittest
from pathlib import Path

from tests.support import LAYOUT, ROOT, STACK, assemble, needs_fpc, needs_nasm, temporary
import emu
import generate
import mz
import omflink
import verify
import x86text

ENCODINGS = """89e5 8bec 03f8 01c7 33c0 31c0 8ad0 668bca 86c4 87de 91 c8000100 c8020000 c8041f00 6a02 6aff 68feff
83c004 83e8ff 81c30100 050100 3d0100 80fc39 c6461002 c746100200 c706345678ab 8b460a 8b860a00 8b05 8b8534f2 268b05
268b4504 2ea11818 26a10200 a10200 36c47f04 c51d c43e84de ac 2eac f3a4 f3a5 f3ab f3a7 f2ae aa d1e0 c1e804 d3e8 f7e3
f766f6 f72e3412 6bc00a 69c0ae00 6bfa19 fe06d0d6 ff76fe ff361234 cd21 e460 e643 ec ee 9c 9d 98 99 c9 cb c3 ca0600
c20200 cf 0fa4c203 0facd008 66c1e210 66d3ea e2ee e3ec 74fe 7502 ebee e9fd7f e80300 0f84fe00 ff1e3412 ff2e3412
8edb 8cd3 d7 f8 f5 fc fd fa fb 90 60 61""".split()


@needs_nasm
class Text(unittest.TestCase):
    def test_every_encoding_survives_the_assembler(self):
        md = x86text.disassembler()
        listed = {}
        for i, code in enumerate(ENCODINGS):
            ins = next(md.disasm(bytes.fromhex(code), 0x100, 1))
            self.assertEqual(ins.size, len(code) // 2, code)
            listed[i, 0x100] = ins
        good = generate.probe(listed, Path(temporary(self)))
        bad = [(ENCODINGS[k[0]], x86text.render(v)) for k, v in listed.items() if k not in good]
        self.assertEqual(bad, [])

    def test_probe_reports_a_wrong_encoding(self):
        ins = next(x86text.disassembler().disasm(bytes.fromhex("81c00100"), 0, 1))   # add ax, 1 the long way
        self.assertEqual(generate.probe({(0, 0): ins}, Path(temporary(self))), set())


@needs_nasm
class Linker(unittest.TestCase):
    ONE = """segment ONE align=16 class=CODE
global start
extern far_routine, value
start: call far far_routine
    mov ax, seg value
    mov ds, ax
    mov ax, [value]
    retf
"""
    TWO = "segment TWO align=16 class=CODE\nglobal far_routine\n    nop\nfar_routine: retf\n"
    DATA = "segment DATA align=16 class=DATA\nglobal value\n    dw 7\nvalue: dw 0x1234\n    resb 100\n"

    def build(self, **parts):
        folder = temporary(self)
        texts = dict(one=self.ONE, two=self.TWO, data=self.DATA, stack=STACK) | parts
        return omflink.link([assemble(folder, k, v) for k, v in texts.items()], LAYOUT)

    def test_program(self):
        exe, listing = self.build()
        m = mz.parse(exe)
        self.assertEqual(m.image[:5], b"\x9a\x01\x00\x01\x00")
        self.assertEqual(m.relocs, [(0, 3), (0, 6)])
        self.assertEqual(len(m.image), 48)                        # uninitialised data is not stored
        self.assertEqual((m.header["ss"], m.header["sp"]), (9, 0x4000))
        self.assertEqual(m.header["minalloc"], 6 + 0x400)
        self.assertIn("0002:0002 value", listing)

    def test_inserted_segment_moves_data_and_its_references(self):
        m = mz.parse(self.build(extra="segment EXTRA align=16 class=CODE\ntimes 33 nop\n")[0])
        r = emu.Machine(m, 5).call(0, 0)
        self.assertEqual(r["ax"], 0x1234)

    def test_a_replaced_segment_may_be_missing(self):
        folder = temporary(self)
        rest = [assemble(folder, k, v) for k, v in dict(one=self.ONE, data=self.DATA, stack=STACK).items()]
        other = assemble(folder, "other", "segment OTHER class=CODE\nglobal far_routine\nfar_routine: retf\n")
        exe, _ = omflink.link([*rest, other], LAYOUT, ["TWO"])
        self.assertEqual(emu.Machine(mz.parse(exe), 2).call(0, 0)["ax"], 0x1234)
        with self.assertRaisesRegex(omflink.LinkError, "Replaced"):
            omflink.link([*rest, assemble(folder, "two", self.TWO)], LAYOUT, ["TWO"])

    FAR = ("segment TWO align=16 class=CODE\nglobal far_routine\nfar_routine: mov bx, constant\n"
           "    mov dx, seg constant\n    mov cx, DGROUP\n{extra}    retf\n"
           "segment rodata align=2 class=DATA\nconstant: dw 0x7777\n"
           "segment data align=2 class=DATA\n    dw 0x5555\ngroup DGROUP rodata data\n")

    def constants(self, extra):
        exe, listing = self.build(two=self.FAR.format(extra=extra))
        ds = next(int(line[:4], 16) for line in listing if line.endswith("DATA data.obj"))
        m = emu.Machine(mz.parse(exe), ds)
        m.call(0, 0)
        reg = m.uc.reg_read
        bx, cx, dx = (reg(r) for r in (emu.X.UC_X86_REG_BX, emu.X.UC_X86_REG_CX, emu.X.UC_X86_REG_DX))
        self.assertEqual(cx, m.ds)
        self.assertEqual(bytes(m.uc.mem_read(16 * dx + bx, 2)), b"\x77\x77")
        self.assertTrue(any(line.startswith("dropped 00002 data") for line in listing))
        return m.ds, bx, dx

    def test_free_pascal_constants_join_the_data_segment(self):
        near = "    mov ax, [constant]\n"                         # one access through DS, as for a set
        ds, bx, dx = self.constants(near)
        self.assertEqual((bx, dx), (104, ds))                     # behind the 104 bytes of DATA
        with self.assertRaisesRegex(omflink.LinkError, "64 KiB"):
            self.build(two=self.FAR.format(extra=near).replace("dw 0x7777", "times 8 dw 1"), data=self.DATA.replace("resb 100", "resb 0xFFF8"))

    def test_free_pascal_constants_behind_far_addresses_leave_the_data_segment(self):
        ds, bx, dx = self.constants("")
        self.assertEqual(bx, 0)
        self.assertNotEqual(dx, ds)

    def test_refusals(self):
        cases = {"Unresolved": dict(two="segment TWO class=CODE\nnop\n"),
                 "twice": dict(extra="segment X class=CODE\nglobal value\nvalue: nop\n"),
                 "near reference": dict(two=self.TWO + "extern value\ncall near value\n"),
                 "missing": dict(data="segment D class=DATA\nglobal value\nvalue: dw 1\n")}
        for message, change in cases.items():
            with self.subTest(message), self.assertRaisesRegex(omflink.LinkError, message):
                self.build(**change)


@needs_nasm
class Rebuild(unittest.TestCase):
    def test_committed_source_builds_the_pinned_program(self):
        """No original needed: the digests in target.json decide."""
        folder = temporary(self)
        files = sorted((ROOT / "src/gen").glob("*.asm")) + [ROOT / "src/asm/stack.asm"]
        layout = json.loads((ROOT / "config/link.json").read_text())
        target = json.loads((ROOT / "target.json").read_text())
        exe, _ = omflink.link([assemble(folder, f.stem, f.read_text()) for f in files], layout)
        self.assertEqual(verify.compare(mz.parse(exe), target)[0], {})
        broken = bytearray(exe)
        broken[-1] ^= 1
        self.assertIn("image_sha256", verify.compare(mz.parse(bytes(broken)), target)[0])


def draw(seed, n):
    seed = (seed * 0x7ABD + 0x1B0F) & 0xFFFF
    return seed, ((seed * n >> 16) + 1) & 0xFFFF


class Routines:
    """The contract of the recovered routines, checked on whichever source `program` links."""
    @classmethod
    def machine(cls):
        folder = cls.folder.name
        names = "Studio_NextRandom Studio_Random Studio_OneIn Studio_CoinFlip Pitch_Within39x9 Pitch_Within37x8 Clamp1To32"
        objects = [assemble(folder, "one", "segment ONE align=16 class=CODE\nglobal start\nstart: retf\n"),
                   assemble(folder, "data", "segment DATA align=16 class=DATA\nglobal StudioSeedPtr\n"
                                            "StudioSeedPtr: dw 8, 0\n    resw 8\n"),
                   assemble(folder, "stack", STACK), *cls.objects(folder, names)]
        exe, listing = omflink.link(objects, LAYOUT)
        table = Path(folder) / "map"
        table.write_text("\n".join(listing))
        cls.at = emu.symbols(table)
        cls.m = emu.Machine(mz.parse(exe), cls.at["StudioSeedPtr"][0])
        cls.m.poke(0, 8, cls.m.ds)

    @classmethod
    def setUpClass(cls):
        import tempfile
        cls.folder = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.folder.cleanup)
        cls.machine()

    def call(self, name, *args):
        r = self.m.call(*self.at[name], *args)
        self.assertEqual((r["sp"], r["bp"], r["ds"], r["ss"], r["df"]), (emu.STACK_TOP, 0x5A5A, 0, 0, 0), name)
        return r

    def test_random(self):
        for seed in (0, 1, 0x7FFF, 0x8000, 0xFFFF, 12345):
            for n in (0, 1, 2, 100, 0x8000, 0xFFFF):
                after, value = draw(seed, n)
                self.m.poke(8, seed)
                r = self.call("Studio_Random", n)
                self.assertEqual((r["ax"], r["writes"]), (value, [(8, 2, after)]))
                self.m.poke(8, seed)
                self.assertEqual(self.call("Studio_OneIn", n)["ax"] & 0xFF, value == 1)
                self.m.poke(8, seed)
                self.assertEqual(self.call("Studio_CoinFlip")["ax"] & 0xFF, draw(seed, 2)[1] == 1)
                self.m.poke(12, seed)
                self.assertEqual(self.call("Studio_NextRandom", self.m.ds, 12, n)["ax"], value)
                self.assertEqual(self.m.peek(12), after)

    def bounds_and_clamp(self):
        signed = lambda b: b - 256 if b > 127 else b
        for along in (0, 36, 37, 38, 39, 40, 127, 128, 129, 216, 217, 218, 219, 220, 255):
            for across in (0, 7, 8, 9, 10, 127, 128, 246, 247, 248, 249, 255):
                for name, w, h in (("Pitch_Within39x9", 39, 9), ("Pitch_Within37x8", 37, 8)):
                    want = abs(signed(along)) <= w and abs(signed(across)) <= h
                    r = self.call(name, along << 8 | across)
                    self.assertEqual((r["ax"] & 0xFF, r["writes"]), (want, []), (name, along, across))
        for b in range(256):
            self.assertEqual(self.call("Clamp1To32", b)["ax"] & 0xFF, min(32, max(1, signed(b))))


@needs_nasm
class AssemblySource(Routines, unittest.TestCase):
    def test_bounds_and_clamp(self):
        self.bounds_and_clamp()

    @staticmethod
    def objects(folder, names):
        includes = "".join(f'%include "{f}"\n' for f in ("studio_random.asm", "match_bounds.asm", "match_clamp.asm"))
        return [assemble(folder, "two", "bits 16\nextern StudioSeedPtr\nsegment TWO align=16 class=CODE\n"
                         + "".join(f"global {n}\n" for n in names.split()) + includes)]


@needs_nasm
@needs_fpc
class PascalSource(Routines, unittest.TestCase):
    @staticmethod
    def objects(folder, names):
        fpc = ROOT / ".cache/fpc"
        out = [assemble(folder, "two", "segment TWO align=16 class=CODE\nnop\n"),
               assemble(folder, "support", (ROOT / "src/asm/fpc_support.asm").read_text())]
        for unit in [ROOT / "src/pas/studran.pas"]:     # the unit at 1994 needs the whole game: tests/test_match.py
            subprocess.run([fpc / "ppcross8086", "-n", "-Tmsdos", "-Cp80286", "-WmLarge", "-O2", f"-Fu{fpc / 'units'}",
                            f"-FE{folder}", unit], check=True, capture_output=True)
            out.append(Path(folder) / f"{unit.stem}.o")
        return out


if __name__ == "__main__":
    unittest.main()
