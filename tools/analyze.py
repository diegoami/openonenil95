"""Find code, routines, references and data in the unpacked One-Nil 95 module.

Everything is derived from the owner's executable. Addresses are SEGMENT:OFFSET with SEGMENT the
paragraph in the unrelocated module. How a byte became code is recorded per root:

  entry / far / near   reached by control flow from the entry point (`near` includes jumps)
  handler / fragment / dead   a reviewed address in config/roots.tsv
  prologue             an unreferenced routine recognised by its prologue
"""
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import mz  # noqa: E402
import unpack  # noqa: E402
from x86text import disassembler, near_target, split_prefix  # noqa: E402

DATA_SIZE = 0xFB80  # stack segment minus data segment: 380C - 2854 paragraphs


def rows(path):
    for line in Path(path).read_text().splitlines():
        if line.strip() and not line.startswith("#"):
            yield [c.strip() for c in line.split("\t")]


def address(text):
    s, o = text.split(":")
    return int(s, 16), int(o, 16)


class Program:
    def __init__(self, module):
        self.mz = module
        self.image = module.image
        self.relocs = set(module.reloc_linear)
        self.entry = (module.header["cs"], module.header["ip"])
        self.md = disassembler()
        far = {self.entry[0]}
        for a in self.relocs:
            if a >= 3 and self.image[a - 3] in (0x9A, 0xEA):
                far.add(self.word(a))
        # Turbo Pascal's System initialisation starts `mov dx, DATA / mov ds, dx`.
        e = 16 * self.entry[0] + self.entry[1]
        system = 16 * self.word(e + 3) + self.word(e + 1)
        if self.image[system] != 0xBA or self.image[system + 3:system + 5] != b"\x8e\xda" \
                or system + 1 not in self.relocs:
            raise ValueError("The first call does not load a relocated data segment")
        self.ds = self.word(system + 1)
        far.discard(self.ds)
        code = sorted(far)
        self.segments = [(s, 16 * ((code[i + 1:] + [self.ds])[0] - s)) for i, s in enumerate(code)]
        self.size = dict(self.segments)
        self.ins = {}     # (seg, off) -> instruction
        self.owner = {}   # linear byte -> start of its instruction (linear)
        self.roots = {}   # (seg, off) -> set of reasons
        self.jumps = set()
        self.conflicts = []

    def word(self, a):
        return struct.unpack_from("<H", self.image, a)[0]

    def decode(self, seg, off):
        a = 16 * seg + off
        return next(self.md.disasm(self.image[a:min(a + 15, 16 * seg + self.size[seg])], off, 1), None)

    def follow(self, seg, off, why):
        self.roots.setdefault((seg, off), set()).add(why)
        todo = [(seg, off)]
        while todo:
            seg, off = todo.pop()
            while off < self.size[seg]:
                a = 16 * seg + off
                if a in self.owner:
                    if self.owner[a] != a:
                        self.conflicts.append((seg, off))
                    break
                i = self.decode(seg, off)
                if i is None or any(b in self.owner for b in range(a, a + i.size)):
                    self.conflicts.append((seg, off))
                    break
                self.ins[seg, off] = i
                for b in range(a, a + i.size):
                    self.owner[b] = a
                _, op = split_prefix(bytes(i.bytes))
                off += i.size
                if op[0] in (0x9A, 0xEA) and a + 3 in self.relocs:
                    t = (self.word(a + 3), self.word(a + 1))
                    new = t not in self.roots
                    self.roots.setdefault(t, set()).add("far")
                    if new:
                        todo.append(t)
                t = near_target(i)
                if t is not None and t < self.size[seg]:
                    if op[0] == 0xE8:
                        self.roots.setdefault((seg, t), set()).add("near")
                    else:
                        self.jumps.add((seg, t))
                    todo.append((seg, t))
                if op[0] in (0xEA, 0xE9, 0xEB, 0xC2, 0xC3, 0xCA, 0xCB, 0xCF) or \
                        (op[0] == 0xFF and (op[1] >> 3 & 7) in (4, 5)):
                    break

    def run(self, listed=()):
        """`listed` is (address, kind) pairs from config/roots.tsv."""
        self.follow(*self.entry, "entry")
        for a, kind in listed:
            self.follow(*a, kind)
        for seg, size in self.segments:
            off = 0
            while off < size:
                a = 16 * seg + off
                head = self.image[a:a + 4]
                if a not in self.owner and len(head) == 4 and (head[:3] in (b"\x55\x89\xe5", b"\x55\x8b\xec") or
                                            (head[0] == 0xC8 and head[3] == 0)):
                    self.follow(seg, off, "prologue")
                off += 1
        return self

    def gaps(self):
        for seg, size in self.segments:
            off = 0
            while off < size:
                start = off
                while off < size and 16 * seg + off not in self.owner:
                    off += 1
                if off > start:
                    yield seg, start, off
                off += 1

    def routines(self):
        """(seg, start, end) of routines: to the next routine, run-time fragment or data."""
        plain = {"entry", "far", "near", "prologue", "handler"}
        for seg, size in self.segments:
            stops = sorted(o for (s, o), why in self.roots.items() if s == seg and why != {"dead"})
            starts = [o for o in stops if self.roots[seg, o] & plain]
            for o in starts:
                end = o
                limit = next((x for x in stops if x > o), size)
                while end < limit and 16 * seg + end in self.owner:
                    end += self.ins[seg, end].size
                yield seg, o, end


def load_program(path):
    expected = json.loads((ROOT / "target.json").read_text())
    data = Path(path).read_bytes()
    module = unpack.recover(data)
    if unpack.report(data, module) != expected:
        raise SystemExit("Not the pinned One-Nil 95 executable. Check target.json.")
    listed = [(address(r[0]), r[1]) for r in rows(ROOT / "config/roots.tsv")]
    return Program(module).run(listed)


if __name__ == "__main__":
    p = load_program(sys.argv[1])
    print("segments", [(f"{s:04X}", n) for s, n in p.segments], "data", f"{p.ds:04X}")
    print("instructions", len(p.ins), "code bytes", len(p.owner), "roots", len(p.roots), "conflicts", p.conflicts)
    for seg, a, b in p.gaps():
        raw = p.image[16 * seg + a:16 * seg + b]
        print(f"{seg:04X}:{a:04X}-{b:04X} {len(raw):4} {raw[:24].hex(' ')}  {''.join(chr(c) if 32 <= c < 127 else '.' for c in raw[:50])}")
