"""The data segment as config/data.tsv declares it: names, types, references and NASM source."""
import bisect
import re
import struct
import sys
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import records  # noqa: E402
from records import ORDINAL  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SIZE = 0xFB80
FORMAT = {"byte": "B", "boolean": "B", "char": "B", "shortint": "b", "word": "H", "integer": "h", "longint": "i"}
DIRECTIVE = {1: "db", 2: "dw", 4: "dd"}


def table(path):
    """The rows of one of the tab-separated files, comments dropped."""
    return [line.split("\t") for line in (ROOT / path).read_text().splitlines()
            if line.strip() and not line.startswith("#")]


@dataclass
class Item:
    offset: int
    name: str
    type_text: str
    provenance: str
    base: int
    evidence: str
    kind: tuple
    size: int = 0

    @property
    def generic(self):
        return self.name.split("_")[0] in ("g", "raw", "pad", "Screen")


def rows(path):
    for n, line in enumerate(Path(path).read_text().splitlines(), 1):
        if line.strip() and not line.startswith("#"):
            fields = line.split("\t")
            if len(fields) != 6:
                raise ValueError(f"{path}:{n}: {len(fields)} fields, 6 expected")
            yield fields


def quote(raw):
    out, text = [], ""
    for b in raw:
        if 32 <= b < 127 and b != 0x27:
            text += chr(b)
        else:
            out += [f"'{text}'"] if text else []
            text = ""
            out.append(str(b) if b < 10 else f"0x{b:02X}")
    return ",".join(out + ([f"'{text}'"] if text else []))


class DataMap:
    def __init__(self, segment, path=ROOT / "config/data.tsv", types=None):
        self.segment, self.types = segment, types or records.game_types()
        self.items = {}
        names = set()
        for offset, name, kind, provenance, base, evidence in rows(path):
            item = Item(int(offset, 16), name, kind, provenance, int(base), evidence, self.types.parse(kind))
            if name in names or item.offset in self.items:
                raise ValueError(f"{offset} {name} is declared twice")
            names.add(name)
            self.items[item.offset] = item
        self.starts = sorted(self.items)

    def check(self, data):
        """Sizes, and exact coverage of the segment. Screens take their size from `data`."""
        at = 0
        for o in self.starts:
            item = self.items[o]
            item.size = records.screen_end(data, o) - o if item.kind[0] == "screen" else self.types.size(item.kind)
            if o != at:
                raise ValueError(f"{item.name} starts at {o:04X}, expected {at:04X}: a gap or an overlap")
            at += item.size
        if at != SIZE:
            raise ValueError(f"The declarations end at {at:04X}, not {SIZE:04X}")

    def width(self, kind):
        """Bytes of the numbers in an array of numbers; None for anything else."""
        while kind[0] == "array":
            kind = self.types.resolve(kind[3])
        return ORDINAL[kind[1]] if kind[0] == "ordinal" else None

    def reference(self, value, indexed, width=None):
        """(item, text) for an address in the segment. Indexed code may use a base below its array;
        `width` is the size of the access, which tells two arrays apart that share such a base."""
        i = bisect.bisect(self.starts, value) - 1
        item = self.items[self.starts[i]]
        if indexed:
            for o in self.starts[i + 1:i + 41]:
                other = self.items[o]
                fits = width is None or self.width(self.types.resolve(other.kind)) in (None, width)
                if o - other.base <= value < o and fits:
                    item = self.items[o]
                    break
        delta = value - item.offset
        return item, item.name + (f"{delta:+d}" if delta else "")

    def values(self, kind, raw):
        """`raw` as NASM lines for one value of `kind`; None when the type cannot express it."""
        kind = self.types.resolve(kind)
        if kind[0] == "pointer" or kind == ("ordinal", "pointer"):
            return ["dw {}, {}".format(*struct.unpack("<2H", raw))]
        if kind[0] == "ordinal":
            v = struct.unpack("<" + FORMAT[kind[1]], raw)[0]
            if kind[1] == "boolean" and v > 1:
                return None
            return [f"{DIRECTIVE[len(raw)]} {v}"]
        if kind[0] == "string":
            n = raw[0]
            if n > kind[1] or any(raw[n + 1:]):
                return None
            return [f"PSTR {kind[1]}" + (f", {quote(raw[1:n + 1])}" if n else "")]
        if kind[0] in ("raw", "set"):
            return ["db " + ",".join(f"0x{b:02X}" for b in raw[i:i + 16]) for i in range(0, len(raw), 16)]
        if kind[0] == "record":
            out, at = [], 0
            for _, field in kind[1]:
                n = self.types.size(field)
                part = self.values(field, raw[at:at + n])
                if part is None:
                    return None
                out, at = out + part, at + n
            return out
        inner = self.types.resolve(kind[3])
        n = self.types.size(inner)
        parts = [raw[i:i + n] for i in range(0, len(raw), n)]
        if inner[0] == "ordinal" and inner[1] != "pointer":
            vals = [str(struct.unpack("<" + FORMAT[inner[1]], p)[0]) for p in parts]
            return [f"{DIRECTIVE[n]} " + ", ".join(vals[i:i + 16]) for i in range(0, len(vals), 16)]
        out = []
        for p in parts:
            part = self.values(inner, p)
            if part is None:
                return None
            out += part
        return out

    @staticmethod
    def screen(raw):
        position, rows_, columns = struct.unpack_from("<HBB", raw)
        out = [f"SCREEN {(position - 1) // 80}, {(position - 1) % 80}, {rows_}, {columns}"]
        at, text, last = 4, "", 0
        for _ in range(rows_):
            cells, parts, chars, seen = 0, [], b"", ""

            def flush():
                nonlocal chars
                if chars:
                    parts.append(quote(chars))
                    chars = b""
            while cells < columns:
                code = raw[at]
                if code == 0xFF:
                    flush()
                    parts.append(f"ATTR 0x{raw[at + 1]:02X}")
                    at += 2
                elif code == 0:
                    flush()
                    parts.append(f"REP {raw[at + 1]}")
                    cells, seen, at = cells + raw[at + 1], seen + chr(last) * raw[at + 1], at + 2
                else:
                    chars, last = chars + bytes([code]), code
                    cells, seen, at = cells + 1, seen + chr(code), at + 1
            flush()
            shown = bytes(ord(c) for c in seen).decode("cp437")
            text = "".join(c if c.isprintable() else "." for c in shown).rstrip()
            out.append(f"db {','.join(parts)}" + (f"  ; |{text}|" if text else ""))
        return out

    def emit(self, data, counts):
        self.check(data)
        lines = []
        for o in self.starts:
            item = self.items[o]
            stored = o < len(data)
            if stored and o + item.size > len(data):
                raise ValueError(f"{item.name} crosses the end of the initialised data")
            comment = f"  ; {o:04X} {item.type_text}"
            if not stored:
                lines.append(f"{item.name}: resb {item.size}{comment}")
                continue
            raw = data[o:o + item.size]
            body = self.screen(raw) if item.kind[0] == "screen" else self.values(item.kind, raw)
            if body is None:
                raise ValueError(f"{item.name}: its bytes are not a {item.type_text}")
            counts["data_untyped_bytes" if item.kind[0] == "raw" and not item.name.startswith("pad_")
                   else "data_padding_bytes" if item.name.startswith("pad_")
                   else "data_screen_bytes" if item.kind[0] == "screen"
                   else "data_extent_inferred_bytes" if "extent to the next item" in item.evidence
                   else "data_typed_bytes"] += item.size
            lines.append(f"{item.name}:{comment}")
            lines += [f"    {x}" for x in body]
        return lines


def nasm_records():
    """The record types of src/pas/gamedata.pas as NASM equates: TRecord.Field and TRecord_size."""
    types = records.game_types()
    out = ["; Generated by tools/generate.py from src/pas/gamedata.pas: do not edit."]
    for name in types.names:
        kind = types.resolve(("name", name))
        if kind[0] == "record":
            shown = types.declared[name]
            out += [""] + [f"{shown}.{f} equ {at}" for f, at, _ in types.layout(name)]
            out.append(f"{shown}_size equ {types.size(kind)}")
    return "\n".join(out) + "\n"


def pascal_variables(data_map):
    """The segment's variables as a Pascal unit of external declarations."""
    def text(item):
        if item.kind[0] == "screen":
            return "Byte"
        kind = re.sub(r"raw\[(\d+)\]", lambda m: f"array[0..{int(m[1]) - 1}] of Byte", item.type_text)
        return re.sub(r"\bset\b", "array[0..31] of Byte", kind)
    out = ["{ Generated by tools/generate.py from config/data.tsv: do not edit.",
           "  The original's data segment, for units compiled from Pascal. A screen is declared as its first byte. }",
           "unit GameVars;", "{$mode fpc}", "interface", "", "uses", "  GameData;", "", "var"]
    for o in data_map.starts:
        item = data_map.items[o]
        if item.name.split("_")[0] not in ("raw", "pad"):
            out.append(f"  {item.name}: {text(item)}; external name '{item.name}';")
    return "\n".join([*out, "", "implementation", "", "end."]) + "\n"


def whole_units(rows_, sizes):
    """{segment: file} of the units a row of config/recovered.tsv replaces completely in the mixed build."""
    out = {}
    for start, end, file, method, *_ in rows_:
        segment, offset = (int(x, 16) for x in start.split(":"))
        if method in ("pascal", "own") and offset == 0 and int(end, 16) == sizes[segment]:
            out[segment] = file
    return out
