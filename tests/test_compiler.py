"""Taking the compiler from the user's own copy, with made-up files in the place of Borland's."""
import hashlib
import shutil
import unittest
import zipfile
from pathlib import Path

from tests.support import temporary
import unpack_compiler

CONTENT = {"TPC.EXE": b"the compiler", "TURBO.TPL": b"its library"}
WANTED = {name: hashlib.sha256(data).hexdigest() for name, data in CONTENT.items()}


class Compiler(unittest.TestCase):
    def setUp(self):
        self.source, self.target = Path(temporary(self)), Path(temporary(self)) / "tp"

    def taken(self):
        unpack_compiler.take(self.source, self.target, WANTED)
        return {f.name: f.read_bytes() for f in self.target.iterdir()}

    def test_the_right_files_are_found_among_others(self):
        for folder, name, data in (("a", "TPC.EXE", b"an old one"), ("b/BIN", "tpc.exe", CONTENT["TPC.EXE"]), ("c", "Turbo.tpl", CONTENT["TURBO.TPL"])):
            (self.source / folder).mkdir(parents=True)
            (self.source / folder / name).write_bytes(data)
        self.assertEqual(self.taken(), CONTENT)

    def test_another_version_is_refused_and_nothing_copied(self):
        (self.source / "TPC.EXE").write_bytes(CONTENT["TPC.EXE"])
        (self.source / "TURBO.TPL").write_bytes(b"another version")
        with self.assertRaisesRegex(unpack_compiler.Refused, "TURBO.TPL.*another version"):
            self.taken()
        self.assertFalse(self.target.exists())

    @unittest.skipUnless(shutil.which("7z"), "7z is not installed")
    def test_an_archive_in_an_archive(self):
        inner = self.source / "TURBO.ZIP"
        with zipfile.ZipFile(inner, "w") as z:
            for name, data in CONTENT.items():
                z.writestr(name, data)
        outer = Path(temporary(self)) / "tp7.zip"
        with zipfile.ZipFile(outer, "w") as z:
            z.write(inner, "disk1/TURBO.ZIP")
        self.source = outer
        self.assertEqual(self.taken(), CONTENT)


if __name__ == "__main__":
    unittest.main()
