"""The Pascal of src/tp7 against the rebuilt original. The compiler is private; the first test needs none."""
import contextlib
import io
import tempfile
import unittest
from pathlib import Path

from tests.support import ROOT, needs_turbo  # noqa: E402  sets the path
import turbo  # noqa: E402


class Tool(unittest.TestCase):
    def test_public_routines_are_those_of_the_interface(self):
        source = "unit A;\ninterface\n{ procedure No; }\nprocedure B(X: Word);\nfunction C: Word;\nimplementation\nprocedure D; begin end;\nend."
        self.assertEqual(turbo.public_routines(source), ["B", "C"])


@needs_turbo
class Match(unittest.TestCase):
    def check(self, units, unit=None, old="", new=""):
        """The mismatches of `units`, with `old` replaced in the source of `unit`."""
        original = turbo.mz.parse((ROOT / "build/1-095.EXE").read_bytes())
        with tempfile.TemporaryDirectory() as folder, contextlib.redirect_stdout(io.StringIO()):
            for file in (ROOT / "src/tp7").glob("*.pas"):
                text = file.read_text()
                if file.stem.upper() == unit:
                    self.assertIn(old, text)
                    text = text.replace(old, new, 1)
                (Path(folder) / file.name).write_text(text)
            compiled = turbo.compile_units(original, ROOT / ".cache/tp7/tp", Path(folder))
            return {name: turbo.compare(name, original, compiled, 5) for name in units}

    def test_every_unit_is_the_original(self):
        self.assertEqual(self.check(turbo.UNITS), {name: [] for name in turbo.UNITS})

    def test_mistakes_are_found(self):
        """A constant, a sign, another variable of the same size, another routine of the run-time, a variable moved."""
        for old, new in (("Mouse.Delay := 5", "Mouse.Delay := 6"), ("+ Low - 1", "+ Low + 1"), ("LastKey := PendingKey", "KeyCopy := PendingKey"),
                         ("GetIntVec(9, OldKeyboardVector)", "SetIntVec(9, OldKeyboardVector)"), ("  Countdown: Word;\n", "  Countdown: LongInt;\n")):
            self.assertTrue(self.check(["STUDIO"], "STUDIO", old, new)["STUDIO"], old)


if __name__ == "__main__":
    unittest.main()
