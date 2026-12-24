"""Generate NASM source for the whole One-Nil 95 module from the owner's executable.

    python3 tools/generate.py 1-095.EXE OUTDIR [--no-recovered]

One file per original segment. `make analyze` writes src/gen, which is committed (owner decision,
2026-12-24): it reproduces the game's code, texts and tables and is not hand-recovered source. Ranges with a
Pascal version are conditional: assembled with -DMIXED they are vacated and link to the Pascal. Every instruction is rendered as text, assembled once by
NASM on its own and compared with the original bytes; one that NASM cannot reproduce falls back to
`db` and is counted. Hand-written files listed in config/recovered.tsv replace their range.
"""
import argparse
import json
import re
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import datatypes  # noqa: E402
import fields  # noqa: E402
from capstone import x86  # noqa: E402
from x86text import near_target, render, split_prefix  # noqa: E402

INCLUDE = ROOT / "src/include"


def probe(instructions, work):
    """Set of keys whose rendered text assembles to the original bytes."""
    lines = ["bits 16", "cpu 386", '%include "encoding.inc"']
    where = {}
    for key, ins in instructions.items():
        target = near_target(ins)
        near = None if target is None else f"$+{(target - key[1]) & 0xFFFF}" if target >= key[1] \
            else f"$-{key[1] - target}"
        text = render(ins, near=near)
        lines.append(text)
        where[len(lines)] = (key, bytes(ins.bytes))
    source, listing = work / "probe.asm", work / "probe.lst"
    good = set()
    while True:
        source.write_text("\n".join(lines) + "\n")
        done = subprocess.run(["nasm", "-w-all", "-f", "bin", "-I", f"{INCLUDE}/", "-l", str(listing), "-o",
                               str(work / "probe.bin"), str(source)], capture_output=True, text=True)
        if done.returncode == 0:
            break
        bad = {int(n) for n in re.findall(r"probe\.asm:(\d+): error", done.stderr)}
        if not bad:
            raise SystemExit(done.stderr)
        for n in bad:
            lines[n - 1] = ""
    got, current = defaultdict(str), 0
    for line in listing.read_text().splitlines():
        m = re.match(r"\s*(\d+)(?: [0-9A-F]{8} ([0-9A-F()\[\]]+)-?)?(?=\s|$)(\s+<\d+>)?", line)
        if m and not m[3]:       # a macro's expansion is numbered by its own file: keep the caller
            current = int(m[1])
        if m and m[2]:
            got[current] += re.sub(r"[^0-9A-F]", "", m[2])
    for n, (key, raw) in where.items():
        if lines[n - 1] and got[n] == raw.hex().upper():
            good.add(key)
    for f in (source, listing, work / "probe.bin"):
        f.unlink(missing_ok=True)
    return good


def quote(raw):
    """Bytes as NASM db operands: printable runs quoted, the rest hexadecimal."""
    out, text = [], ""
    for b in raw:
        if 32 <= b < 127 and b != 0x27:
            text += chr(b)
            continue
        if text:
            out.append(f"'{text}'")
            text = ""
        out.append(f"0x{b:02X}")
    if text:
        out.append(f"'{text}'")
    return ",".join(out)


class Generator:
    def __init__(self, program, out, recovered=True):
        self.p, self.out = program, out
        self.units = {int(r[0], 16): r[1:] for r in analyze.rows(ROOT / "config/units.tsv")}
        self.names = {}
        for addr, name, provenance, _ in analyze.rows(ROOT / "config/symbols.tsv"):
            if provenance not in ("95-direct", "95-revalid"):
                raise SystemExit(f"{addr} {name}: {provenance} evidence may not name 95 code")
            self.names[analyze.address(addr)] = name
        self.data_map = datatypes.DataMap(program.ds)
        self.recovered = []
        rows = [r for r in analyze.rows(ROOT / "config/recovered.tsv") if recovered]
        whole = datatypes.whole_units(rows, program.size)
        moved = {r[0] for r in rows if r[3] == "pascal" and analyze.address(r[0])[0] not in whole}
        for start, end, file, method, symbols in rows:
            s, a = analyze.address(start)
            if method == "asm":     # last field: a mixed build takes this range from Pascal
                self.recovered.append((s, a, int(end, 16), file, start in moved))
        self.counts = Counter()
        self.fallback = []
        self.code_refs = set()   # labels wanted in code segments
        self.data_refs = set()   # labels wanted in the data segment
        self.extern = defaultdict(set)

    def code_name(self, seg, off):
        return self.names.get((seg, off)) or f"{self.units[seg][0]}_{off:04X}"

    def data_name(self, off):
        """The name of the item that starts at `off`."""
        return self.data_map.items[off].name

    def pushes_address(self, seg, off, ins):
        """`mov di, imm16 / push cs|ds / push di`: the compiler's address of a constant or variable."""
        if ins.bytes[0] != 0xBF:
            return None
        one = self.p.ins.get((seg, off + 3))
        two = self.p.ins.get((seg, off + 4))
        if one and two and bytes(two.bytes) == b"\x57":
            return {b"\x0e": "cs", b"\x1e": "ds"}.get(bytes(one.bytes))
        return None

    def symbols(self, seg, off, ins):
        """Symbolic operands of an instruction: dict for render(), and references to record."""
        a, sym, refs = 16 * seg + off, {}, []
        prefixes, op = split_prefix(bytes(ins.bytes))
        t = near_target(ins)
        if t is not None:
            if t < self.p.size[seg]:
                away = any(r[0] == seg and r[1] <= t < r[2] and r[4] and not r[1] <= off < r[2]
                           for r in self.recovered)
                if away and not (ins.bytes[0] == 0xE8 and self.p.image[a - 1] == 0x0E):
                    raise SystemExit(f"{seg:04X}:{off:04X} enters a vacated range other than by PUSH CS / CALL NEAR")
                sym["near"] = self.code_name(seg, t) + ("_near" if away else "")
                refs.append((seg, t))
            return sym, refs
        at = [b for b in range(a, a + ins.size) if b in self.p.relocs]
        if op[0] in (0x9A, 0xEA):
            if at == [a + 3]:
                t = (self.p.word(a + 3), self.p.word(a + 1))
                sym["far"] = self.code_name(*t)
                refs.append(t)
            return sym, refs
        if at:
            if at != [a + ins.size - 2] or ins.imm_size != 2:
                raise SystemExit(f"Unexpected relocation in {seg:04X}:{off:04X}")
            sym["imm"] = f"seg {self.units[self.p.word(at[0])][0]}_BASE"
            refs.append((self.p.word(at[0]), None))
            return sym, refs
        kind = self.pushes_address(seg, off, ins)
        value = ins.operands[1].imm & 0xFFFF if kind else 0
        if kind == "cs" and value < self.p.size[seg]:
            sym["imm"] = self.code_name(seg, value)
            refs.append((seg, value))
        elif kind == "ds" and value < analyze.DATA_SIZE:
            item, sym["imm"] = self.data_map.reference(value, False)
            refs.append((self.p.ds, item.offset))
        elif ins.bytes[:2] == b"\x81\xc7" and self.p.ins.get((seg, off + 4)) \
                and bytes(self.p.ins[seg, off + 4].bytes) == b"\x1e" and self.p.image[a + 5] == 0x57 \
                and ins.operands[1].imm & 0xFFFF < analyze.DATA_SIZE:     # add di, item / push ds / push di
            item, sym["imm"] = self.data_map.reference(ins.operands[1].imm & 0xFFFF, True)
            refs.append((self.p.ds, item.offset))
        field = self.fields.get((seg, off))
        if field:
            sym["field"] = field
        for o in ins.operands:
            if o.type != x86.X86_OP_MEM or ins.disp_size != 2 or any(b in (0x26, 0x2E, 0x36) for b in prefixes):
                continue
            if o.mem.base in (x86.X86_REG_BP, x86.X86_REG_SP) or ins.mnemonic == "lea":
                continue
            value = o.mem.disp & 0xFFFF
            if value < analyze.DATA_SIZE:
                item, sym["disp"] = self.data_map.reference(value, bool(o.mem.base or o.mem.index), o.size)
                refs.append((self.p.ds, item.offset))
        return sym, refs

    def run(self):
        self.out.mkdir(parents=True, exist_ok=True)
        self.fields = fields.find(self.p, self.data_map)
        self.counts["record_field_operands"] = len(self.fields)
        good = probe(self.p.ins, self.out)
        text = {}
        wanted = defaultdict(set)     # seg -> offsets needing a label
        cross = defaultdict(set)      # seg -> offsets referenced from other segments
        bases = defaultdict(set)      # seg -> segments whose base symbol it needs
        inside = lambda s, o: next((r for r in self.recovered if r[0] == s and r[1] <= o < r[2]), None)
        for (seg, off), ins in sorted(self.p.ins.items()):
            hidden = inside(seg, off)
            if (seg, off) not in good:
                if any(b in self.p.relocs for b in range(16 * seg + off, 16 * seg + off + ins.size)):
                    raise SystemExit(f"Relocated instruction needs a fallback at {seg:04X}:{off:04X}")
                self.fallback.append((seg, off, bytes(ins.bytes).hex()))
                text[seg, off] = f"db {quote(bytes(ins.bytes))}  ; {render(ins)}"
                self.counts["fallback"] += not hidden
                continue
            sym, refs = self.symbols(seg, off, ins)
            text[seg, off] = render(ins, **sym)
            if not hidden:
                self.counts["macro" if text[seg, off].startswith("RR ") else "native"] += 1
            for s, o in refs:
                if o is None:
                    bases[seg].add(s)
                    continue
                wanted[s].add(o)
                if s != seg or bytes(ins.bytes)[0] in (0x9A, 0xEA):
                    cross[s].add(o)
                if s != seg:
                    self.extern[seg].add((s, o))
        for (s, o) in self.p.roots:
            wanted[s].add(o)
        for (s, o) in self.names:
            if s != self.p.ds:
                wanted[s].add(o), cross[s].add(o)
        for r in self.recovered:  # what hand-written source uses is declared by that source
            source = re.sub(r";.*", "", (ROOT / r[3]).read_text())
            known = {i.name: i.offset for i in self.data_map.items.values()}
            used = {known[w] for w in re.findall(r"\w+", source) if w in known}
            for o in used:
                wanted[self.p.ds].add(o), cross[self.p.ds].add(o)
                self.extern[r[0]].add((self.p.ds, o))
        # Free Pascal sources name data too, and the linker resolves it: every item is public.
        for item in self.data_map.items.values():
            if item.name.split("_")[0] not in ("raw", "pad"):
                wanted[self.p.ds].add(item.offset)
        for seg, size in self.p.segments:
            self.code(seg, size, text, wanted[seg], cross[seg], bases[seg], inside)
        self.data(wanted[self.p.ds])
        self.counts["recovered_asm_bytes"] = sum(r[2] - r[1] for r in self.recovered)
        (self.out / "generate.json").write_text(json.dumps(
            dict(counts=self.counts, segments={f"{s:04X}": n for s, n in self.p.segments}, fallback=[f"{s:04X}:{o:04X} {h}" for s, o, h in self.fallback]), indent=1))
        return self

    def header(self, seg, bases, cross):
        name, kind, evidence = self.units[seg]
        lines = [f"; {name} ({kind}), original segment {seg:04X}. GENERATED by tools/generate.py: do not edit.",
                 f"; {evidence}", "bits 16", "cpu 386", '%include "encoding.inc"', '%include "records.inc"']
        for s in sorted(bases - {seg}):
            lines.append(f"extern {self.units[s][0]}_BASE")
        for s, o in sorted(self.extern[seg]):
            lines.append("extern " + (self.data_name(o) if s == self.p.ds else self.code_name(s, o)))
        lines.append(f"segment {name} align=16 class={kind.upper()} use16")
        lines += [f"global {name}_BASE", f"{name}_BASE:"]
        gone = sorted(o for r in self.recovered if r[0] == seg and r[4]
                      for o in range(r[1], r[2]) if (seg, o) in self.p.roots)
        lines += [f"global {self.data_name(o) if seg == self.p.ds else self.code_name(seg, o)}"
                  for o in sorted(cross - set(gone))]
        if gone:        # near callers use NAME_near: the routine itself, or a jump to its Pascal version
            names = [self.code_name(seg, o) for o in gone]
            lines += ["%ifdef MIXED", *(f"extern {n}" for n in names), "%else"]
            lines += [x for n in names for x in (f"global {n}", f"%define {n}_near {n}")] + ["%endif"]
        return lines

    def code(self, seg, size, text, wanted, cross, bases, inside):
        lines = self.header(seg, bases, cross)
        inner = {}
        for o in sorted(wanted):   # labels that fall inside an instruction become expressions
            a = 16 * seg + o
            if self.p.owner.get(a, a) != a:
                inner[self.p.owner[a] - 16 * seg] = o
                self.counts["labels_inside_instructions"] += 1
        off = 0
        while off < size:
            r = inside(seg, off)
            if r:
                if off != r[1]:
                    raise SystemExit("A recovered range starts inside an item")
                include = f'%include "{Path(r[3]).name}"  ; {seg:04X}:{r[1]:04X}-{r[2]:04X}, hand-written'
                if r[4]:
                    # Near callers push CS themselves, so a far jump keeps the far routine's frame.
                    lines += ["", "%ifdef MIXED"]
                    starts = [o for o in range(r[1], r[2]) if (seg, o) in self.p.roots]
                    for o, end in zip(starts, starts[1:] + [r[2]]):
                        name = self.code_name(seg, o)
                        lines += [f"{name}_near: jmp far {name}", f"    times {end - o}-($-{name}_near) int3"]
                    lines += ["%else", include, "%endif", ""]
                else:
                    lines += ["", include, ""]
                off = r[2]
                continue
            if (seg, off) in self.p.roots:
                lines.append("")
            if off in wanted:
                lines.append(f"{self.code_name(seg, off)}:")
            ins = self.p.ins.get((seg, off))
            if ins:
                if off in inner:
                    lines.append(f"{self.code_name(seg, inner[off])} equ $+{inner[off] - off}")
                lines.append(f"    {text[seg, off]:<44}; {off:04X}")
                off += ins.size
                continue
            end = off + 1
            while end < size and 16 * seg + end not in self.p.owner and end not in wanted and end - off < 4096:
                end += 1
            raw = self.p.image[16 * seg + off:16 * seg + end]
            self.counts["code_segment_db_bytes"] += len(raw)
            while raw:             # length-prefixed strings one per line when they parse
                n = raw[0] + 1 if 0 < raw[0] < len(raw) else min(len(raw), 16)
                lines.append(f"    db {quote(raw[:n])}  ; {off:04X}")
                raw, off = raw[n:], off + n
        (self.out / f"{self.units[seg][0]}.asm").write_text("\n".join(lines) + "\n")

    def data(self, wanted):
        ds, base = self.p.ds, 16 * self.p.ds
        if any(a >= base for a in self.p.relocs):
            raise SystemExit("Relocated pointers in the data segment are not handled")
        lines = self.header(ds, set(), wanted)
        lines.insert(5, '%include "data.inc"')
        lines += self.data_map.emit(self.p.image[base:], self.counts)
        (self.out / f"{self.units[ds][0]}.asm").write_text("\n".join(lines) + "\n")
        lines = ["; Generated by tools/generate.py from the original and config/texts.tsv: do not edit.",
                 "; Long texts for the recovered Pascal. The matching build has them in their units.", "%ifdef MIXED", "bits 16",
                 "segment TEXTS align=16 class=CODE use16"]
        for where, name in datatypes.table("config/texts.tsv"):
            seg, off = analyze.address(where)
            at = 16 * seg + off
            lines += [f"global {name}", f"{name}:  ; {where}", f"    db {quote(self.p.image[at:at + self.p.image[at] + 1])}"]
        (self.out / "TEXTS.asm").write_text("\n".join([*lines, "%endif"]) + "\n")
        (self.out / "records.inc").write_text(datatypes.nasm_records())
        (self.out / "gamevars.pas").write_text(datatypes.pascal_variables(self.data_map))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("exe")
    ap.add_argument("out", type=Path)
    ap.add_argument("--no-recovered", action="store_true", help="generate every range")
    a = ap.parse_args()
    g = Generator(analyze.load_program(a.exe), a.out, not a.no_recovered).run()
    print(json.dumps(g.counts))
    if g.fallback:
        print("not reproduced by NASM:", *[f"{s:04X}:{o:04X} {h}" for s, o, h in g.fallback][:40], sep="\n  ")
