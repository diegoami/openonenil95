"""The Pascal of src/tp7 against the rebuilt original. The compiler is private; the first test needs none."""
import contextlib
import io
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from tests.support import ROOT, needs_turbo  # noqa: E402  sets the path
import turbo  # noqa: E402


class Tool(unittest.TestCase):
    def test_public_routines_are_those_of_the_interface(self):
        source = "unit A;\ninterface\n{ procedure No; }\nprocedure B(X: Word);\nfunction C: Word;\nimplementation\nprocedure D; begin end;\nend."
        self.assertEqual(turbo.public_routines(source), ["B", "C"])


@needs_turbo
class Match(unittest.TestCase):
    def setUp(self):
        quiet = contextlib.redirect_stdout(io.StringIO())
        quiet.__enter__()
        self.addCleanup(quiet.__exit__, None, None, None)

    def check(self, units, unit=None, old="", new=""):
        """The mismatches of `units`, with `old` replaced in the source of `unit`."""
        original = turbo.mz.parse((ROOT / "build/1-095.EXE").read_bytes())
        with tempfile.TemporaryDirectory() as folder:
            for file in (ROOT / "src/tp7").glob("*.pas"):
                text = file.read_text()
                if file.stem.upper() == unit:
                    self.assertIn(old, text)
                    text = text.replace(old, new, 1)
                (Path(folder) / file.name).write_text(text)
            compiled = turbo.compile_units(original, ROOT / ".cache/tp7/tp", Path(folder), Path(folder) / "work")
            return {**{name: turbo.compare(name, original, compiled, 5) for name in units}, "constants": turbo.constants(original, compiled)}

    def test_every_unit_is_the_original(self):
        self.assertEqual(self.check(turbo.UNITS), {**{name: [] for name in turbo.UNITS}, "constants": []})

    # unit, what is right, what is wrong instead
    MISTAKES = (
        ("STUDIO", "Mouse.Delay := 5", "Mouse.Delay := 6"),                                     # a constant
        ("STUDIO", "+ Low - 1", "+ Low + 1"),                                                   # a sign
        ("STUDIO", "LastKey := PendingKey", "KeyCopy := PendingKey"),                           # a variable of the same size
        ("STUDIO", "GetIntVec(9, OldKeyboardVector)", "SetIntVec(9, OldKeyboardVector)"),       # a routine of the run-time
        ("STUDIO", "  Countdown: Word;\n", "  Countdown: LongInt;\n"),                          # a variable moved
        ("COMPET", "PriceAges[Ord(OwnPosition = 0)] < Age", "NewAges[Ord(OwnPosition = 0)] < Age"),     # another table
        ("COMPET", "TopTotal, Player, CareerGoals", "MostGames, Player, CareerGoals"),          # a field of the same type
        ("COMPET", "MarkNextClub(Cup: ShortInt)", "MarkNextClub(Cup: Byte)"),                   # signedness
        ("constants", "{$CONSTANTS 0D90 132E}", "{$CONSTANTS 0D90 0E6A}\n  Extra: Word = 1;\n  {$CONSTANTS 0E6A 132E}"))

    def test_mistakes_are_found(self):
        def found(mistake):
            where, old, new = mistake
            unit = "COMPET" if where == "constants" else where
            return self.check([unit], unit, old, new)[where]
        with ThreadPoolExecutor(4) as pool:                     # each compiles in a folder of its own
            for mistake, wrong in zip(self.MISTAKES, pool.map(found, self.MISTAKES)):
                self.assertTrue(wrong, mistake)


if __name__ == "__main__":
    unittest.main()
