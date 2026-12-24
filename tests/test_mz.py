import struct
import unittest

from tests import support  # noqa: F401
import mz


def packed(spans, minalloc=0x200, maxalloc=0xFFFF, growth=0x100, stub=0x158):
    """An LZEXE-shaped file with an empty stream: header, stub words and a relocation table."""
    head = struct.pack("<14H", 0x5A4D, 0, 0, 0, 2, minalloc, maxalloc, 0, 0x80, 0, 0xE, 0, 0x1C, 0) + b"LZ91"
    body = struct.pack("<8H", 0, 0, 0, 0, 0, growth, stub, 0).ljust(mz.STUB_RELOCS, b"\0")
    return head + body + spans


class Relocations(unittest.TestCase):
    def test_short_long_and_segment_spans(self):
        table = bytes([3, 255, 0, 0, 2, 0, 0, 0, 5, 0, 1, 0])
        at = [16 * s + o for s, o in mz.lz91_relocations(packed(table), 0x20000)]
        self.assertEqual(at, [3, 258, 258 + 512, 258 + 512 + 0xFFF0 + 5])

    def test_out_of_range_is_refused(self):
        with self.assertRaises(ValueError):
            mz.lz91_relocations(packed(bytes([200, 0, 1, 0])), 201)   # the word ends at 202
        self.assertEqual(len(mz.lz91_relocations(packed(bytes([200, 0, 1, 0])), 202)), 1)

    def test_truncated_table_is_refused(self):
        with self.assertRaises(ValueError):
            mz.lz91_relocations(packed(bytes([3])), 100)

    def test_two_load_segments(self):
        image = bytearray(b"\x9a\x34\x12\x02\x00" + bytes(27))      # call far 0002:1234
        struct.pack_into("<H", image, 10, 0xFFF0)
        m = mz.parse(mz.build(bytes(image), [(0, 3), (0, 10)], entry=(0, 0), stack=(2, 0x80), minalloc=8, maxalloc=9))
        for segment in (0x0100, 0x1000):
            got = mz.load(m, segment)
            self.assertEqual(struct.unpack_from("<BHH", got), (0x9A, 0x1234, segment + 2))
            self.assertEqual(struct.unpack_from("<H", got, 10)[0], (0xFFF0 + segment) & 0xFFFF)
            changed = {i for i in range(32) if got[i] != image[i]}
            self.assertLessEqual(changed, {3, 4, 10, 11})

    def test_duplicate_relocation_is_refused(self):
        with self.assertRaises(ValueError):
            mz.check_relocs([(0, 16), (1, 0)], 64)

    def test_allocation(self):
        self.assertEqual(mz.lz91_allocation(packed(b"")), (0x200 - 0x100 - 0x16 - 9, 0xFFFF))
        self.assertEqual(mz.lz91_allocation(packed(b"", 0x200, 0x300)), (0xE1, 0x1E1))


class Header(unittest.TestCase):
    def test_round_trip(self):
        for size in (1, 511, 512, 513):
            m = mz.parse(mz.build(bytes(size), [], entry=(1, 2), stack=(3, 4), minalloc=5, maxalloc=6))
            self.assertEqual((len(m.image), m.header["cs"], m.header["ip"], m.header["ss"], m.header["sp"]),
                             (size, 1, 2, 3, 4))


if __name__ == "__main__":
    unittest.main()
