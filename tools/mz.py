"""Parse and build DOS MZ executables; LZEXE 0.91 relocation and header recovery.

Written for this repository. The stream format facts (stub words, 0x158 relocation table) are
public LZEXE 0.91 documentation; onenil-archaeology's independent unlzexe.py is compared against
this module's results by tools/compare_unpackers.py, not imported.
"""
import struct
from dataclasses import dataclass, field

FIELDS = ("magic cblp cp crlc cparhdr minalloc maxalloc ss sp csum ip cs lfarlc ovno").split()
STUB_RELOCS = 0x158
MAX_RELOCS = 65535


@dataclass
class Mz:
    header: dict
    image: bytes
    relocs: list = field(default_factory=list)  # (segment, offset) in table order

    @property
    def reloc_linear(self):
        return [16 * s + o for s, o in self.relocs]


def parse_header(data):
    if len(data) < 28 or data[:2] != b"MZ":
        raise ValueError("Expected MZ")
    return dict(zip(FIELDS, struct.unpack_from("<14H", data)))


def parse(data):
    h = parse_header(data)
    total = h["cp"] * 512 - (512 - h["cblp"] if h["cblp"] else 0)
    start = h["cparhdr"] * 16
    if not start <= total <= len(data):
        raise ValueError("Header sizes exceed the file")
    if h["lfarlc"] + 4 * h["crlc"] > start:
        raise ValueError("Relocation table exceeds the header")
    image = data[start:total]
    relocs = [(s, o) for o, s in struct.iter_unpack("<HH", data[h["lfarlc"]:h["lfarlc"] + 4 * h["crlc"]])]
    check_relocs(relocs, len(image))
    return Mz(h, image, relocs)


def check_relocs(relocs, size):
    seen = set()
    for s, o in relocs:
        a = 16 * s + o
        if a + 2 > size:
            raise ValueError(f"Relocation {s:04X}:{o:04X} is outside the image")
        if a in seen:
            raise ValueError(f"Duplicate relocation at {a:05X}")
        seen.add(a)


def build(image, relocs, *, entry, stack, minalloc, maxalloc):
    """entry and stack are (segment, offset). The header is padded to a paragraph."""
    if len(relocs) > MAX_RELOCS:
        raise ValueError("Too many relocations")
    check_relocs(relocs, len(image))
    para = (28 + 4 * len(relocs) + 15) // 16
    total = 16 * para + len(image)
    head = struct.pack("<14H", 0x5A4D, total % 512, (total + 511) // 512, len(relocs), para,
                       minalloc, maxalloc, stack[0], stack[1], 0, entry[1], entry[0], 28, 0)
    head += b"".join(struct.pack("<HH", o, s) for s, o in relocs)
    return head.ljust(16 * para, b"\0") + image


def load(mz, segment):
    """The module as DOS places it at `segment`: every relocated word plus `segment`, mod 2^16."""
    out = bytearray(mz.image)
    for a in mz.reloc_linear:
        struct.pack_into("<H", out, a, (struct.unpack_from("<H", out, a)[0] + segment) & 0xFFFF)
    return bytes(out)


def lz91_relocations(data, image_size):
    """The packed relocation table of an LZEXE 0.91 file, as (segment, offset), offset < 16."""
    h = parse_header(data)
    pos = 16 * (h["cparhdr"] + h["cs"]) + STUB_RELOCS

    def take(n):
        nonlocal pos
        if pos + n > len(data):
            raise ValueError("Truncated relocation table")
        pos += n
        return int.from_bytes(data[pos - n:pos], "little")

    at, out = 0, []
    while True:
        span = take(1)
        if span == 0:
            span = take(2)
            if span == 0:
                at += 0xFFF0
                continue
            if span == 1:
                break
        at += span
        out.append((at >> 4, at & 15))
    check_relocs(out, image_size)
    return out


def lz91_allocation(data):
    """(minalloc, maxalloc) of the program before packing.

    LZEXE adds the paragraphs by which the module grows when unpacked (stub word 5) plus the
    paragraphs of its own stub (stub word 6, in bytes) plus 9 (its 0x80-byte stack and one spare).
    """
    h = parse_header(data)
    stub = 16 * (h["cparhdr"] + h["cs"])
    growth, stub_bytes = struct.unpack_from("<2H", data, stub + 10)
    added = growth + (stub_bytes + 15) // 16 + 9
    low = h["minalloc"] - added
    if low < 0:
        raise ValueError("Packed minalloc is smaller than LZEXE's addition")
    high = h["maxalloc"] if h["maxalloc"] == 0xFFFF else h["maxalloc"] - added
    return low, high
