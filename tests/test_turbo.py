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
    def test_a_changed_byte_is_found(self):
        original = turbo.mz.Mz({f: 0 for f in turbo.mz.FIELDS}, bytes(range(256)) * 2, [(0, 4)])
        data = {**original.header, "ss": 1}
        changed = turbo.mz.Mz(data, original.image[:-1] + b"\0", [(0, 6)])
        self.assertEqual(turbo.differences(original, original), [])
        self.assertEqual(turbo.differences(original, changed), ["ss", "relocations"])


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
            return turbo.compare(original, turbo.compile_program(original, ROOT / ".cache/tp7/tp", Path(folder), Path(folder) / "work"), 5)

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
        ("compet", "{$CONSTANTS 0D90 132E}", "{$CONSTANTS 0D90 0E6A}\n  Extra: Word = 1;\n  {$CONSTANTS 0E6A 132E}", "DATA"))

    def test_mistakes_are_found(self):
        with ThreadPoolExecutor(4) as pool:                     # each compiles in a folder of its own
            for mistake, wrong in zip(self.MISTAKES, pool.map(lambda m: self.check(*m[:3]), self.MISTAKES)):
                self.assertIn(mistake[3], wrong, mistake)


if __name__ == "__main__":
    unittest.main()
