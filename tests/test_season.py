"""Both programs played by the same scripted manager from their entry point. Whole seasons: tools/season.py."""
import tempfile
import unittest
from pathlib import Path

from tests.support import ORIGINAL, ROOT, needs_original
import season  # noqa: E402

MIXED = ROOT / "build/1-095-mixed.EXE"
CLEAN = [("key", 1, 5, (1, 0)), ("end",)]


class Report(unittest.TestCase):
    def run_of(self, log=CLEAN, saves=(), end="halted", weeks=3):
        return list(log), list(saves), end, 1.0, weeks, 0, 0

    def test_a_manager_without_a_team_is_reported(self):
        log = [CLEAN[0], ("no team",), CLEAN[0]]
        self.assertIn("no team to field", season.report(1, self.run_of(log), self.run_of(log), None)[1])

    def test_only_two_finished_equal_runs_are_equal(self):
        good, save = self.run_of(), [((1, 0), "SAVE1.1-0", b"abc")]
        cases = ((good, good, True, "EQUAL"), (good, self.run_of(log=CLEAN[:1] + [("other",)]), False, "MISMATCH"),
                 (self.run_of(saves=save), self.run_of(saves=[(*save[0][:2], b"abd")]), False, "MISMATCH"),
                 (self.run_of(end="No return"), self.run_of(end="No return"), False, "NOT FINISHED"),
                 (good, self.run_of(log=CLEAN[:1]), False, "NOT FINISHED"))
        for old, new, equal, word in cases:
            result = season.report(1, old, new, lambda a, b: "somewhere")
            self.assertEqual(result[0], equal, word)
            self.assertIn(word, result[1])


@needs_original
@unittest.skipUnless(MIXED.exists() and (ORIGINAL.parent / "SAVE1.1-0").exists(), "needs the mixed build and the owner's save")
class Season(unittest.TestCase):
    def test_weeks_are_equal_and_a_changed_table_is_found(self):
        symbols = season.differential.built_symbols(MIXED.with_suffix(".map"))
        files = season.game_files(ORIGINAL.parent)
        with tempfile.TemporaryDirectory() as folder:
            changed, data = Path(folder) / "changed.EXE", bytearray(MIXED.read_bytes())
            header = 16 * int.from_bytes(data[8:10], "little")
            data[header + 16 * symbols["DATA_BASE"][0] + season.differential.variable("ScoringResistance") + 24] ^= 1     # of strikers: 51, not 50
            changed.write_bytes(data)
            original = season.play((ORIGINAL, season.differential.original_symbols(), files, 2, 7, 60, True))
            for path, equal in ((MIXED, True), (changed, False)):
                built = season.play((path, symbols, files, 2, 7, 60, True))
                self.assertEqual(season.report(2, original, built, lambda a, b: "")[0], equal, path.name)


if __name__ == "__main__":
    unittest.main()
