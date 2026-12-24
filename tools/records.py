"""Types of the program's data: Pascal declarations read from src/pas/gamedata.pas.

parse_types() understands the subset that file uses: constants, packed records, arrays, strings and the
standard ordinal types. size() and fields() give the layout; `raw[n]`, `screen` and `set` are the extra
types of config/data.tsv (n bytes not understood; a stored screen; a 32-byte set).
"""
import re
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ORDINAL = {"byte": 1, "shortint": 1, "char": 1, "boolean": 1, "word": 2, "integer": 2, "longint": 4, "pointer": 4}


class Types:
    def __init__(self, text):
        text = re.sub(r"\{.*?\}", " ", text, flags=re.S)
        text = text.split("interface", 1)[1].split("implementation", 1)[0]
        self.constants = {m[1].lower(): int(m[2]) for m in re.finditer(r"(\w+)\s*=\s*(\d+)\s*;", text)}
        self.names, self.declared, at = {}, {}, 0
        types = text[re.search(r"\btype\b", text).end():]
        while m := re.compile(r"\s*(\w+)\s*=\s*").match(types, at):
            at = m.end()
            record = re.compile(r"packed\s+record(.*?)\bend\s*;", re.S).match(types, at)
            if record:
                body = [f.split(":", 1) for f in record[1].split(";") if f.strip()]
                kind = ("record", [(n.strip(), self.parse(t)) for names, t in body for n in names.split(",")])
                at = record.end()
            else:
                end = types.index(";", at)
                kind, at = self.parse(types[at:end]), end + 1
            self.names[m[1].lower()], self.declared[m[1].lower()] = kind, m[1]
        if types[at:].strip():
            raise ValueError(f"Cannot parse: {types[at:].strip()[:60]!r}")

    def number(self, text):
        value = 0
        for sign, item in re.findall(r"([+-]?)\s*(\w+)", text):
            n = int(item) if item.isdigit() else self.constants[item.lower()]
            value += -n if sign == "-" else n
        return value

    def parse(self, text):
        text = text.strip()
        low = text.lower()
        if low in ORDINAL:
            return ("ordinal", low)
        if low in ("screen", "set"):
            return (low,)
        if m := re.fullmatch(r"(string|raw)\[(\w+)\]", low):
            return (m[1], self.number(m[2]))
        if m := re.fullmatch(r"array\s*\[(.*?)\]\s*of\s+(.*)", text, re.S | re.I):
            kind = self.parse(m[2])
            for bounds in reversed(m[1].split(",")):
                low_bound, high = (self.number(b) for b in bounds.split(".."))
                if high < low_bound:
                    raise ValueError(f"Empty array: {text}")
                kind = ("array", low_bound, high, kind)
            return kind
        if text.startswith("^"):
            self.resolve(("name", text[1:].lower()))
            return ("pointer", text[1:].lower())
        if low in self.names:
            return ("name", low)
        raise ValueError(f"Unknown type: {text}")

    def resolve(self, kind):
        while kind[0] == "name":
            kind = self.names[kind[1]]
        return kind

    def size(self, kind):
        kind = self.resolve(kind)
        what = kind[0]
        if what == "ordinal":
            return ORDINAL[kind[1]]
        if what == "pointer":
            return 4
        if what == "string":
            return kind[1] + 1
        if what == "raw":
            return kind[1]
        if what == "set":
            return 32
        if what == "array":
            return (kind[2] - kind[1] + 1) * self.size(kind[3])
        if what == "record":
            return sum(self.size(t) for _, t in kind[1])
        raise ValueError(f"{what} has no fixed size")

    def layout(self, name):
        """[(field, offset, type)] of a record type."""
        out, at = [], 0
        for field, kind in self.resolve(("name", name.lower()))[1]:
            out.append((field, at, kind))
            at += self.size(kind)
        return out

    def element(self, name):
        """(record name, stride) of an array-of-record type; the lowest index is given third."""
        kind = self.resolve(("name", name.lower()))
        if kind[0] != "array":
            return None
        inner = kind[3]
        return (inner[1] if inner[0] == "name" else None), self.size(inner), kind[1]


@lru_cache
def game_types():
    return Types((ROOT / "src/pas/gamedata.pas").read_text())


def screen_end(data, at):
    """End of a stored screen: position word, rows, columns, then FF attribute, 00 count, or a character."""
    position, rows, columns = int.from_bytes(data[at:at + 2], "little"), data[at + 2], data[at + 3]
    if not (1 <= position <= 2000 and 1 <= rows <= 25 and 1 <= columns <= 80
            and (position - 1) % 80 + columns <= 80 and (position - 1) // 80 + rows <= 25):
        raise ValueError(f"No screen at {at:04X}")
    at += 4
    for _ in range(rows):
        cells = 0
        while cells < columns:
            code = data[at]
            cells += data[at + 1] if code == 0 else 0 if code == 0xFF else 1
            at += 2 if code in (0, 0xFF) else 1
        if cells != columns:
            raise ValueError("A run leaves its row")
    return at
