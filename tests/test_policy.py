import unittest

from tests.support import ROOT
import analyze
import check_private
import datatypes


class Policy(unittest.TestCase):
    def test_names_rest_on_95_evidence(self):
        for address, name, provenance, evidence in analyze.rows(ROOT / "config/symbols.tsv"):
            self.assertIn(provenance, ("95-direct", "95-revalid"), name)
            self.assertTrue(evidence, name)
            analyze.address(address)

    def test_data_names_rest_on_95_evidence(self):
        for offset, name, _, provenance, _, evidence in datatypes.rows(ROOT / "config/data.tsv"):
            self.assertIn(provenance, ("95-direct", "95-revalid"), name)
            self.assertTrue(evidence, name)

    def test_findings_are_classified(self):
        classes = {"95-direct", "shared-confirmed", "96-only", "unverified", "corrected"}
        self.assertLessEqual({r[1] for r in analyze.rows(ROOT / "inventory/findings.tsv")}, classes)

    def test_recovered_files_exist_and_both_versions_cover_one_range(self):
        ranges = {}
        for start, end, file, method, symbols in analyze.rows(ROOT / "config/recovered.tsv"):
            self.assertTrue((ROOT / file).is_file(), file)
            ranges.setdefault(start, set()).add((end, symbols))
        self.assertTrue(all(len(v) == 1 for v in ranges.values()))

    def test_only_the_listing_and_the_program_are_exempt(self):
        for name in ("src/gen/DATA.asm", "src/gen/SYSTEM.asm", "src/tp7/screens.pas"):
            self.assertTrue(check_private.ALLOWED.fullmatch(name))
        for name in ("src/gen/x/DATA.asm", "src/gen/generate.json", "src/asm/DATA.asm", "docs/src/gen/DATA.asm", "src/pas/screens.pas",
                     "src/tp7/x/screens.pas", "src/tp7/screens.txt"):
            self.assertFalse(check_private.ALLOWED.fullmatch(name))

    def test_private_bytes_are_found(self):
        secret = bytes(range(7, 107))
        files = {"raw": b"x" * 9 + secret[10:70], "hex": b"db " + secret[5:40].hex(" ").encode(),
                 "nasm": ",".join(f"0x{b:02X}" for b in secret[5:40]).encode(), "clean": b"mov ax, 1\n" * 40}
        found = " ".join(check_private.scan(files, [secret]))
        self.assertTrue(all(n in found for n in ("raw", "hex", "nasm")))
        self.assertNotIn("clean", found)


if __name__ == "__main__":
    unittest.main()
