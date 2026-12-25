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
    def check(self, unit, old="", new=""):
        source = (ROOT / f"src/tp7/{unit.lower()}.pas").read_text()
        self.assertIn(old, source)
        with tempfile.TemporaryDirectory() as folder:
            for file in (ROOT / "src/tp7").glob("*.pas"):
                (Path(folder) / file.name).write_text(file.read_text())
            (Path(folder) / f"{unit.lower()}.pas").write_text(source.replace(old, new, 1) if old else source)
            original = turbo.mz.parse((ROOT / "build/1-095.EXE").read_bytes())
            with contextlib.redirect_stdout(io.StringIO()):
                return turbo.compare(unit, original, turbo.compile_units(original, ROOT / ".cache/tp7/tp", Path(folder)), 5)

    def test_every_unit_is_the_original(self):
        for unit in turbo.UNITS:
            self.assertEqual(self.check(unit), [], unit)

    def test_mistakes_are_found(self):
        """A constant, a sign, another variable of the same size, another routine of the run-time, a variable moved."""
        for old, new in (("Mouse.Delay := 5", "Mouse.Delay := 6"), ("+ Low - 1", "+ Low + 1"), ("LastKey := PendingKey", "KeyCopy := PendingKey"),
                         ("GetIntVec(9, OldKeyboardVector)", "SetIntVec(9, OldKeyboardVector)"), ("  Countdown: Word;\n", "  Countdown: LongInt;\n")):
            self.assertTrue(self.check("STUDIO", old, new), old)


if __name__ == "__main__":
    unittest.main()
