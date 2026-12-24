"""The unit at 1994 in Pascal against the rebuilt original, in a random world. No private file is needed."""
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

    def test_the_generated_unit_is_not_linked(self):
        table = (ROOT / "build/1-095-mixed.map").read_text()
        self.assertNotIn("MATCHAUX.obj", table)
        self.assertIn("MATCHAUX_TEXT matchaux.o", table)

    def test_mistakes_are_noticed(self):
        """One mutant each of a draw's order, a limit and a stored value."""
        import mutate
        source = (ROOT / "src/pas/matchaux.pas").read_text()
        found = mutate.mutants(source)
        args = type("Args", (), dict(original=ROOT / "build/1-095.EXE", rounds=25))
        chosen = [next(m for m in found if text in m[1]) for text in
                  ("Loss -> Gain: Loss := Random(8)", "18 -> 19: if (P^.Age < 18)", "- -> +: NumberText(S, Scorer^.Minute - 128)")]
        with ThreadPoolExecutor(3) as pool:
            verdicts = list(pool.map(lambda m: mutate.trial(args, "matchaux.pas", m)[0], chosen))
        self.assertEqual(verdicts, ["noticed"] * 3)


if __name__ == "__main__":
    unittest.main()
