"""The Pascal of src/tp7 against the rebuilt original. The compiler is private; the first test needs none."""
import contextlib
import io
import re
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from tests.support import ROOT, needs_turbo  # noqa: E402  sets the path
import turbo  # noqa: E402


class Tool(unittest.TestCase):
    def test_a_changed_byte_is_found(self):
        original = turbo.mz.Mz({f: 0 for f in turbo.mz.FIELDS}, bytes(range(256)) * 2, [(0, 4)])
        data = {**original.header, "ss": 1}
        changed = turbo.mz.Mz(data, original.image[:-1] + b"\0", [(0, 6)])
        self.assertEqual(turbo.differences(original, original), [])
        self.assertEqual(turbo.differences(original, changed), ["ss", "relocations"])


class Sources(unittest.TestCase):
    def test_the_compiler_can_read_them(self):
        for file in (ROOT / "src/tp7").glob("*.pas"):
            text = file.read_text()
            text.encode("cp437")
            self.assertLessEqual(max(map(len, text.splitlines())), 126, file.name)
            self.assertNotRegex(text, r"= DATA\(|\{\$(CONSTANTS|VARIABLES|I |INCLUDE|L )", file.name)

    def test_the_records_are_those_of_free_pascal(self):
        def declarations(path):
            text = re.sub(r"\{.*?\}", "", (ROOT / path).read_text(), flags=re.S)
            return re.sub(r"\bpacked\b", "", re.split(r"\bimplementation\b", text)[0]).split()
        self.assertEqual(declarations("src/tp7/gamedata.pas"), declarations("src/pas/gamedata.pas"))


@needs_turbo
class Match(unittest.TestCase):
    def setUp(self):
        quiet = contextlib.redirect_stdout(io.StringIO())
        quiet.__enter__()
        self.addCleanup(quiet.__exit__, None, None, None)

    def check(self, unit=None, old="", new=""):
        """What differs from the original, with `old` replaced in the source of `unit`."""
        original = turbo.mz.parse((ROOT / "build/1-095.EXE").read_bytes())
        with tempfile.TemporaryDirectory() as folder:
            for file in (ROOT / "src/tp7").glob("*.pas"):
                text = file.read_text()
                if file.stem == unit:
                    self.assertIn(old, text)
                    text = text.replace(old, new, 1)
                (Path(folder) / file.name).write_text(text)
            return turbo.compare(original, turbo.compile_program(ROOT / ".cache/tp7/tp", Path(folder), Path(folder) / "work"), 5)

    def test_the_program_is_the_original(self):
        self.assertEqual(self.check(), [])

    # source, what is right, what is wrong instead, where it must show
    MISTAKES = (
        ("studio", "Mouse.Delay := 5", "Mouse.Delay := 6", "STUDIO"),                                   # a constant
        ("studio", "LastKey := PendingKey", "KeyCopy := PendingKey", "STUDIO"),                         # a variable of the same size
        ("studio", "GetIntVec(9, OldKeyboardVector)", "SetIntVec(9, OldKeyboardVector)", "STUDIO"),     # a routine of the run-time
        ("studio", "  Countdown: Word;\n", "  Countdown: LongInt;\n", "ss"),                            # a variable moved
        ("compet", "PriceAges[Ord(OwnPosition = 0)] < Age", "NewAges[Ord(OwnPosition = 0)] < Age", "COMPET"),   # another table
        ("compet", "MarkNextClub(Cup: ShortInt)", "MarkNextClub(Cup: Byte)", "COMPET"),                 # signedness
        ("match", "Ball.AlongStep := DownUp[CoinFlip]", "Ball.AcrossStep := DownUp[CoinFlip]", "MATCH"),        # the other direction
        ("match", "GameData, Studio, Helpers,", "GameData, Studio, Crt, Helpers,", "MATCH"),            # KeyPressed of Crt
        ("onenil95", "if not OpenGame", "if OpenGame", "MAIN"),                                         # a condition
        ("compet", "  NationRatings: ", "  Extra: Word = 1;\n  NationRatings: ", "DATA"),                 # a table moved
        ("world", "'below par'", "'below bar'", "DATA"),                                                # a text
        ("screens", "'WHICH POSITION ? '", "'WHICH POSITION ! '", "DATA"))                              # a screen

    def test_mistakes_are_found(self):
        with ThreadPoolExecutor(4) as pool:                     # each compiles in a folder of its own
            for mistake, wrong in zip(self.MISTAKES, pool.map(lambda m: self.check(*m[:3]), self.MISTAKES)):
                self.assertIn(mistake[3], wrong, mistake)


if __name__ == "__main__":
    unittest.main()
