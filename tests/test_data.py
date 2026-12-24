"""Record types, the data segment's declarations, stored screens and field names."""
import subprocess
import unittest
from pathlib import Path
from types import SimpleNamespace

from tests.support import ROOT, assemble, needs_fpc, needs_nasm, temporary
import datatypes
import fields
import omflink
import records
import x86text

SEGMENT = 0x2854


class Records(unittest.TestCase):
    def test_sizes_the_code_uses_as_strides(self):
        types = records.game_types()
        for name, size in dict(TPlayer=8, TPlayerRecord=15, TClub=62, TTableRow=12, TFixture=3, TClubFixtures=174,
                               TClubResults=58, TGameState=247, TManager=94, TStaff=4, TClubHistory=46,
                               TMatchPlayer=25).items():
            self.assertEqual(types.size(("name", name.lower())), size, name)
        self.assertEqual({f: at for f, at, _ in types.layout("TClub")}["Division"], 0x37)
        self.assertEqual({f: at for f, at, _ in types.layout("TGameState")}["WatchMatch"], 0xF2)

    def test_bad_declarations_are_refused(self):
        for text in ("T = array[3..2] of Byte;", "T = Missing;", "T = packed record A: Byte end; junk"):
            with self.subTest(text), self.assertRaises((ValueError, KeyError)):
                records.Types(f"unit X; interface type {text} implementation end.")

    @needs_fpc
    def test_free_pascal_checks_the_sizes(self):
        folder = Path(temporary(self))
        source = (ROOT / "src/pas/gamedata.pas").read_text()

        def compiles(text):
            (folder / "gamedata.pas").write_text(text)
            return subprocess.run([ROOT / ".cache/fpc/ppcross8086", "-n", "-Tmsdos", "-WmLarge", "-Cp80286",
                                   f"-Fu{ROOT / '.cache/fpc/units'}", f"-FE{folder}", folder / "gamedata.pas"],
                                  capture_output=True).returncode == 0
        self.assertTrue(compiles(source))
        self.assertFalse(compiles(source.replace("Age: Byte;", "Age: Word;")))


def data_map(folder, *rows):
    path = Path(folder) / "data.tsv"
    path.write_text("".join("\t".join(r) + "\n" for r in rows))
    return datatypes.DataMap(SEGMENT, path)


def row(offset, name, kind, base="0"):
    return offset, name, kind, "95-direct", base, "test"


class Segment(unittest.TestCase):
    def test_gap_overlap_and_length_are_refused(self):
        folder = temporary(self)
        rest = lambda at: row(f"{at:04X}", "rest", f"raw[{datatypes.SIZE - at}]")
        data_map(folder, row("0000", "a", "word"), rest(2)).check(b"")
        for second in (rest(1), rest(3), row("0002", "rest", "raw[5]")):
            with self.subTest(second), self.assertRaises(ValueError):
                data_map(folder, row("0000", "a", "word"), second).check(b"")

    def test_indexed_code_may_point_below_an_array(self):
        m = data_map(temporary(self), row("0000", "flag", "byte"), row("0001", "pad_0001", "raw[1]"),
                     row("0002", "Table", "array[1..4] of byte", "1"), row("0006", "Next", "word"))
        self.assertEqual(m.reference(1, True)[1], "Table-1")
        self.assertEqual(m.reference(1, False)[1], "pad_0001")
        self.assertEqual(m.reference(4, True)[1], "Table+2")

    def test_values_must_fit_their_type(self):
        m = data_map(temporary(self), row("0000", "a", "byte"))
        value = lambda text, raw: m.values(m.types.parse(text), raw)
        self.assertEqual(value("string[5]", b"\x02ok\0\0\0"), ["PSTR 5, 'ok'"])
        self.assertEqual(value("array[0..1] of integer", b"\xff\xff\x01\0"), ["dw -1, 1"])
        for text, raw in (("string[5]", b"\x02okx\0\0"), ("string[2]", b"\x03ab"), ("boolean", b"\x02")):
            self.assertIsNone(value(text, raw), text)

    @needs_nasm
    def test_committed_data_module_is_the_declared_segment(self):
        segments, _ = omflink.read_object(assemble(temporary(self), "data", (ROOT / "src/gen/DATA.asm").read_text()))
        data = next(s for s in segments if s.name == "DATA")
        self.assertEqual(len(data.data), datatypes.SIZE)
        m = datatypes.DataMap(SEGMENT)
        counts = __import__("collections").Counter()
        text = "\n".join(m.emit(bytes(data.data[:data.filled]), counts))
        self.assertIn(text, (ROOT / "src/gen/DATA.asm").read_text())
        self.assertEqual(sum(counts.values()), data.filled)
        self.assertEqual(datatypes.nasm_records(), (ROOT / "src/gen/records.inc").read_text())


@needs_nasm
class Screens(unittest.TestCase):
    RAW = bytes([81, 0, 2, 5, 0xFF, 7, 0xC9, 0xCD, 0, 3, 0x41, 0x27, 0xFF, 2, 0x20, 0, 2])

    def test_round_trip(self):
        self.assertEqual(records.screen_end(self.RAW + b"zz", 0), len(self.RAW))
        lines = datatypes.DataMap.screen(self.RAW)
        self.assertEqual(lines[0], "SCREEN 1, 0, 2, 5")
        self.assertIn("|╔════|", lines[1])
        segments, _ = omflink.read_object(assemble(temporary(self), "s", '%include "data.inc"\nsegment D\n' + "\n".join(lines)))
        self.assertEqual(bytes(segments[0].data), self.RAW)

    def test_a_run_may_not_leave_its_row(self):
        with self.assertRaises(ValueError):
            records.screen_end(bytes([1, 0, 1, 5, 0x41, 0, 9]), 0)


class Fields(unittest.TestCase):
    CLUBS = 0xD7C2

    def names(self, code):
        md, ins, off = x86text.disassembler(), {}, 0
        for i in md.disasm(bytes.fromhex(code), 0):
            ins[1, i.address], off = i, i.address + i.size
        self.assertEqual(off, len(bytes.fromhex(code)))
        program = SimpleNamespace(ins=ins, routines=lambda: [(1, 0, off)])
        return list(fields.find(program, datatypes.DataMap(SEGMENT)).values())

    LES, USE = "c43ec2d7 01c7", "268a45f9"          # les di,[Clubs]; add di,ax; mov al,es:[di-7]

    def test_a_field_reached_from_the_pointer(self):
        self.assertEqual(self.names(self.LES + self.USE), ["TClub.Division-TClub_size"])
        self.assertEqual(self.names(self.LES + "81c7c2ff 268a4537"), ["TClub.Division"])
        self.assertEqual(self.names(self.LES + "897efc 8c46fe b80000 c47efc" + self.USE), ["TClub.Division-TClub_size"])

    def test_no_name_when_the_pointer_is_uncertain(self):
        for doubt in ("e80000", "8bf8", "eb00", "8ec0", "c47e06"):   # call, mov di,ax, branch target, mov es,ax, les
            self.assertEqual(self.names(self.LES + doubt + self.USE), [], doubt)
        twice = "897efc 8c46fe"
        self.assertEqual(self.names(self.LES + twice + self.LES + twice + "c47efc" + self.USE), [])


if __name__ == "__main__":
    unittest.main()
