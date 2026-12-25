"""The units in Pascal against the rebuilt original, in a random world. No private file is needed."""
import subprocess
import sys
import unittest
from concurrent.futures import ThreadPoolExecutor

from tests.support import ROOT, needs_fpc, needs_nasm


def run(*command):
    return subprocess.run([sys.executable, *map(str, command)], cwd=ROOT, capture_output=True, text=True)


@needs_nasm
@needs_fpc
class MatchUnit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        for option in ([], ["--mixed"]):
            done = run("tools/build.py", *option)
            if done.returncode:
                raise AssertionError(done.stdout + done.stderr)

    def test_equal_and_every_original_instruction_reached(self):
        done = run("tools/differential.py", "build/1-095.EXE")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("COVERAGE: 2660 of 2660", done.stdout)
        self.assertIn("COVERAGE: 1947 of 1952", done.stdout)
        self.assertIn("COVERAGE: 2877 of 2901", done.stdout)
        self.assertIn("COVERAGE: 5679 of 5684", done.stdout)
        self.assertIn("COVERAGE: 7194 of 7203", done.stdout)
        self.assertIn("COVERAGE: 11528 of 11541", done.stdout)
        self.assertIn("COVERAGE: 23240 of 23309", done.stdout)
        self.assertIn("COVERAGE: 3254 of 3268", done.stdout)
        self.assertRegex(done.stdout, "EQUAL: [0-9]+ calls of 18 routines of unit 26B9")
        self.assertNotIn("GAP", done.stdout)

    def test_the_generated_units_are_not_linked(self):
        table = (ROOT / "build/1-095-mixed.map").read_text()
        for name in ("MATCHAUX", "HELPERS", "CAREER", "FINANCE", "SEASON", "COMPET", "MATCH", "STUDIO", "RUNTIME"):
            self.assertIn(f"{name}_TEXT {name.lower()}.o", table)
        for name in ("MATCHAUX", "HELPERS", "CAREER", "FINANCE", "SEASON", "COMPET", "MATCH", "STUDIO", "CRT", "DOSUNIT", "SYSTEM"):
            self.assertNotIn(f"{name}.obj", table)

    def test_mistakes_are_noticed(self):
        """Mutants of a draw's order, a limit and a stored value; of a wrap, a cursor and a scroll limit; of a menu line; of a hexadecimal digit."""
        import mutate
        wanted = {"matchaux.pas": ("Loss -> Gain: Loss := RandomNumber(8)", "18 -> 19: if (P^.Age < 18)",
                                   "- -> +: NumberText(S, Scorer^.Minute - 128)"),
                  "helpers.pas": ("1 -> 2: StepAround(Value, 1, Byte(Last), 1)", "Inc -> Dec: Inc(Cursor);",
                                  "- -> +: Move(Line, Word(Count - Lines + 1))"),
                  "career.pas": ("3 -> 4: MenuLine := 3;",), "runtime.pas": ("7 -> 8: Inc(Digit, 7)",)}
        args = type("Args", (), dict(original=ROOT / "build/1-095.EXE", rounds=25, limit=600))
        chosen = []
        for name, texts in wanted.items():
            found = mutate.mutants((ROOT / "src/pas" / name).read_text())
            chosen += [(name, next(m for m in found if text in m[1])) for text in texts]
        with ThreadPoolExecutor(3) as pool:
            verdicts = list(pool.map(lambda c: mutate.trial(args, *c)[0], chosen))
        self.assertEqual(verdicts, ["noticed"] * len(chosen))


if __name__ == "__main__":
    unittest.main()
