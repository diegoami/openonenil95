"""A reading aid: the routines of a segment as typed, structured pseudo-Pascal.

    python3 tools/read_unit.py ORIGINAL.EXE SEGMENT [OFFSET ...]

Expressions are folded, addresses become variables and record fields, calls get their arguments, forward jumps
become blocks. The output is not source and not compiled: widths, signs and evaluation order have to be checked
against the disassembly, and tools/differential.py decides. aNN is a parameter at BP+NN, vNN a local at BP-NN,
up.vNN a variable of the enclosing procedure.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import datatypes  # noqa: E402
from capstone import x86  # noqa: E402
from x86text import near_target, split_prefix  # noqa: E402

NEGATE = {"=": "<>", "<>": "=", "<": ">=", ">=": "<", ">": "<=", "<=": ">"}
JUMPS = {"je": "=", "jne": "<>", "jb": "<", "jae": ">=", "ja": ">", "jbe": "<=", "jl": "<", "jge": ">=", "jg": ">", "jle": "<="}
SIGNED = {"jl", "jge", "jg", "jle"}
UNSIGNED = {"jb", "jae", "ja", "jbe"}
SMALL = {"byte": 1, "shortint": 1, "boolean": 1, "char": 1}


def s16(v):
    v &= 0xFFFF
    return v - 0x10000 if v & 0x8000 else v


class Lin:
    """Sum of atoms times constants. base: what it is an offset into (a pointer's name and type)."""
    def __init__(self, terms=(), const=0, kind=None, base=None, hi=None, call=None):
        self.terms, self.const, self.kind, self.base, self.hi, self.call = tuple(terms), const, kind, base, hi, call

    @property
    def text(self):
        if self.base:
            return self.base.address(self)
        out = ""
        for atom, k in self.terms:
            sign = "-" if k < 0 else "+"
            part = atom if abs(k) == 1 else f"{atom}*{abs(k)}"
            out += part if not out and k > 0 else f"{sign}{part}" if not out else f" {sign} {part}"
        c = s16(self.const)
        if not out:
            return str(c) if -256 <= c <= 1000 else f"${c & 0xFFFF:X}"
        return out + (f" {'+' if c > 0 else '-'} {abs(c)}" if c else "")

    def atom(self):
        return self.text if len(self.terms) + bool(self.const) <= 1 and not (self.terms and self.terms[0][1] != 1) else f"({self.text})"

    def plus(self, other, sign=1):
        terms = dict(self.terms)
        for a, k in other.terms:
            terms[a] = terms.get(a, 0) + sign * k
        return Lin([(a, k) for a, k in terms.items() if k], self.const + sign * other.const, self.kind if self.terms else other.kind,
                   self.base or other.base)

    def times(self, n):
        return Lin([(a, s16(k * n)) for a, k in self.terms], self.const * n, self.kind)

    @property
    def number(self):
        return s16(self.const) if not self.terms and not self.base else None


def atom(text, kind=None, **more):
    return Lin([(text, 1)], 0, kind, **more)


class Base:
    def __init__(self, reader, text, kind=None, what="far"):
        self.r, self.text, self.kind, self.what = reader, text, kind, what

    def place(self, lin, size=None):
        """(text, type) of the variable at this offset."""
        if self.what == "frame":
            return self.r.local(lin, size)
        if self.what == "up":
            t, k = self.r.local(lin, size)
            return "up." + t, k
        if self.what == "ds":
            return self.r.glob(lin, size)
        if self.what == "cs":
            return self.r.constant(lin), None
        found = self.r.descend(self.kind, lin, size) if self.kind else None
        if found:
            return self.text + "^" + found[0], found[1]
        rest = Lin(lin.terms, lin.const)
        return (f"{self.text}^" if not rest.terms and not rest.const else f"{self.text}^{{{rest.text}}}"), None

    def address(self, lin):
        text = self.place(lin)[0]
        if self.what == "cs":
            return text
        return text[:-1] if text.endswith("^") else "@" + text


class Reader:
    def __init__(self, path):
        self.p = analyze.load_program(path)
        self.map = datatypes.DataMap(self.p.ds)
        self.image = self.p.image
        self.map.check(bytes(self.image[16 * self.p.ds:]))
        self.types = self.map.types
        self.names = {analyze.address(a): n for a, n, *_ in datatypes.table("config/symbols.tsv")}
        self.units = {int(r[0], 16): r[1] for r in datatypes.table("config/units.tsv")}
        self.ends = {(s, o): e for s, o, e in self.p.routines()}
        self.shapes = {}

    # ---- names ----

    def name(self, a):
        return self.names.get(a) or f"{self.units[a[0]]}_{a[1]:04X}"

    def shape(self, a):
        """(words popped, returns a string, near)"""
        if a not in self.shapes:
            pops, near, top = 0, False, 0
            o = a[1]
            while o < self.ends.get(a, 0) and (a[0], o) in self.p.ins:
                i = self.p.ins[a[0], o]
                if i.mnemonic in ("ret", "retf"):
                    pops, near = (i.operands[0].imm if i.operands else 0), i.mnemonic == "ret"
                if i.mnemonic in ("les", "lds") and i.operands[1].mem.base in (x86.X86_REG_BP, x86.X86_REG_BX):
                    top = max(top, s16(i.operands[1].mem.disp))
                o += i.size
            framed = (4 if near else 6) if a[0] != 0x26B9 else 6
            self.shapes[a] = pops // 2, top >= framed + pops and a[0] != 0x26B9, near
        return self.shapes[a]

    def constant(self, lin):
        a = 16 * self.seg + (lin.const & 0xFFFF)
        n = self.image[a]
        raw = self.image[a + 1:a + 1 + n]
        if lin.terms:
            return f"cs[{lin.text}]"
        return "'" + "".join(chr(b) if 32 <= b < 127 else f"'#{b}'" for b in raw).replace("''", "''") + "'"

    def local(self, lin, size=None):
        v = s16(lin.const)
        name = f"a{v:X}" if v > 0 else f"v{-v:X}"
        rest = Lin(lin.terms).text if lin.terms else ""
        return (f"{name}[{rest}]" if rest else name), {1: "byte", 2: "word"}.get(size)

    def glob(self, lin, size=None, disp=None):
        item, _ = self.map.reference((lin.const if disp is None else disp) & 0xFFFF, bool(lin.terms), size)
        found = self.descend(item.kind, Lin(lin.terms, (lin.const & 0xFFFF) - item.offset), size)
        if found:
            return item.name + found[0], found[1]
        delta = s16((lin.const & 0xFFFF) - item.offset)
        rest = Lin(lin.terms, delta).text
        return item.name + ("" if rest == "0" else f"{{{rest}}}"), None

    def descend(self, kind, lin, size):
        """Path of an offset inside a type: ('[i].Field', type), or None."""
        if isinstance(kind, str):
            kind = ("name", kind)
        best = None
        for text, k, cost in self.paths(kind, dict(lin.terms), s16(lin.const), size, lin.const & 0xFFFF):
            if best is None or cost < best[2]:
                best = text, k, cost
        return best and best[:2]

    def paths(self, kind, terms, const, size, raw):
        kind = self.types.resolve(kind)
        what = kind[0]
        if what == "record":
            at = 0
            for field, k in kind[1]:
                n = self.types.size(k)
                if terms or at <= const < at + n:
                    for text, kk, cost in self.paths(k, terms, const - at, size, raw):
                        yield f".{field}{text}", kk, cost
                at += n
            if size is None and not terms and const == 0:
                yield "", kind, 0.5
            return
        if what == "array":
            n = self.types.size(kind[3])
            if size is None and not terms and const == 0:
                yield "", kind, 0.5
            own = {a: k // n for a, k in terms.items() if k % n == 0 and k}
            rest = {a: k for a, k in terms.items() if a not in own}
            shift, inner = divmod(const, n)
            if not own and not rest and not 0 <= shift <= kind[2] - kind[1]:
                return
            if own or not terms:
                index = Lin(own.items(), shift + kind[1])
                far = abs(shift + kind[1]) if own else 0
                # the index of an inner array may carry a negative constant: try the next element too
                for extra in ((0, 1) if rest else (0,)):
                    idx = Lin(own.items(), shift + kind[1] + extra)
                    for text, kk, cost in self.paths(kind[3], rest, inner - extra * n, size, raw):
                        yield f"[{idx.text}]{text}", kk, cost + (far if not extra else abs(shift + kind[1] + 1))
                del index
            return
        if terms:
            if what == "string" and all(k == 1 for k in terms.values()):
                yield f"[{Lin(terms.items(), const).text}]", ("ordinal", "char"), 1
            return
        n = self.types.size(kind) if what != "screen" else 0
        if const == 0 and (size is None or size == n or n == 0):
            yield "", kind, 0
        elif what == "string" and 0 <= const < n:
            yield f"[{const}]", ("ordinal", "char"), 0
        elif what == "ordinal" and 0 <= const < n:
            yield {(4, 0): "{lo}", (4, 2): "{hi}"}.get((n, const), f"{{+{const}}}"), kind, 0
        elif what == "pointer" and const == 2:
            yield "{seg}", kind, 0

    # ---- one routine ----

    def routine(self, a):
        self.seg, start = a
        end = self.ends[a]
        p, seg = self.p, self.seg
        code, o = [], start
        while o < end and (seg, o) in p.ins:
            code.append((o, p.ins[seg, o]))
            o += p.ins[seg, o].size
        targets = {}
        for o, i in code:
            t = near_target(i)
            if t is not None and i.mnemonic != "call":
                targets.setdefault(t, []).append(o)
        pops, isstr, near = self.shape(a)
        self.out, self.regs, self.stack, self.saved, self.alias = [], {}, [], {}, {}
        self.temp, self.params, self.calls = 0, {}, {}
        stores = {}
        for o, i in code:
            if i.operands and i.operands[0].type == x86.X86_OP_MEM and i.operands[0].mem.base == x86.X86_REG_BP and not i.operands[0].mem.index \
                    and i.mnemonic not in ("push", "cmp", "test"):
                d = s16(i.operands[0].mem.disp)
                stores[d] = stores.get(d, 0) + 1
        self.stores = stores
        flags, n = None, 0
        dead = False
        while n < len(code):
            o, i = code[n]
            if o in targets:
                states = [self.saved.get((f, o)) for f in targets[o]] + ([] if dead else [self.regs])
                if any(x is None for x in states):
                    self.regs = {}
                else:
                    first = states[0]
                    self.regs = {r: v for r, v in first.items() if all(r in x and x[r].text == v.text for x in states)}
                self.out.append(["label", o, None, None])
                if any(x is None or x is not None and x.get("ax") and x["ax"].text in ("0", "1") for x in states) and "ax" not in self.regs \
                        and all(x is not None and x.get("ax") is not None for x in states):
                    self.regs["ax"] = atom("flag", "boolean")
            dead = False
            m, ops = i.mnemonic, i.operands
            nxt = code[n + 1][1] if n + 1 < len(code) else None
            # value parameters copied by the callee
            if m == "mov" and i.op_str == "bx, ss" and nxt is not None and nxt.op_str == "es, bx":
                j, n0, dest, src, cap, count = n, n, None, None, 255, None
                while not (code[j][1].mnemonic == "mov" and code[j][1].op_str == "ds, bx"):
                    k = code[j][1]
                    if k.mnemonic == "lea":
                        dest = self.local(Lin((), k.operands[1].mem.disp))[0]
                    if k.mnemonic == "lds":
                        src = self.local(Lin((), k.operands[1].mem.disp))[0]
                    if k.mnemonic == "cmp" and "al" in k.op_str:
                        cap = k.operands[1].imm & 0xFF
                    if k.mnemonic == "mov" and k.op_str.startswith("cx,"):
                        count = k.operands[1].imm
                    if "movs" in k.mnemonic and dest:
                        self.emit(o, f"{dest} := {src}^" + ("" if count else f"   (string[{cap}] by value)") + (f"   ({count} bytes{' x2' if 'w' in k.mnemonic[-1] else ''} by value)" if count else ""))
                        dest, count, cap = None, None, 255
                    j += 1
                n = j + 1
                continue
            # a comparison's result as a value
            if m == "mov" and i.op_str == "al, 0" and nxt is not None and nxt.mnemonic in JUMPS and n + 2 < len(code) \
                    and code[n + 2][1].mnemonic == "inc" and flags:
                self.regs["ax"] = atom("(" + self.condition(flags, nxt.mnemonic, True) + ")", "boolean")
                n += 3
                targets.pop(code[n][0], None) if len(targets.get(code[n][0], ())) == 1 else None
                continue
            if m in JUMPS or m in ("jcxz", "loop", "js", "jns", "jo", "jno"):
                t = near_target(i)
                self.saved[o, t] = dict(self.regs)
                self.out.append(["if", o, self.condition(flags, m, False) if m in JUMPS else m, t])
            elif m == "jmp":
                t = near_target(i)
                if t is None:
                    self.emit(o, "jmp " + i.op_str)
                else:
                    self.saved[o, t] = dict(self.regs)
                    if self.regs.get("ax") is not None and self.regs["ax"].text in ("0", "1") and nxt is not None and code[n - 1][1].op_str in ("al, 0", "al, 1"):
                        self.emit(o, f"flag := {self.regs['ax'].text}")
                    self.out.append(["goto", o, None, t])
                dead = True
            elif m in ("cmp", "test") or (m == "or" and i.op_str.split(", ")[0] == i.op_str.split(", ")[1]):
                flags = (m, self.value(i, ops[0]), self.value(i, ops[1]))
            else:
                r = self.step(o, i, nxt)
                if r is not None:
                    flags = r
                if m == "mov" and i.op_str in ("al, 1", "al, 0") and nxt is not None and code[n + 1][0] in targets and code[n - 1][1].mnemonic == "jmp":
                    self.emit(o, f"flag := {i.op_str[-1]}")
                if m in ("ret", "retf"):
                    dead = True
            n += 1
        kind = "string function" if isstr else "routine"
        head = f"{seg:04X}:{start:04X} {self.name(a)}  {'near' if near else 'far'} {kind}, pops {pops} words; params " + \
            ", ".join(f"{k}:{v}" for k, v in sorted(self.params.items(), key=lambda x: -int(x[0][1:], 16)))
        return head + "\n" + "\n".join("  " + x for x in structure(self.merge()))

    def merge(self):
        """Long stores and long comparisons, written in halves, as one."""
        out = []
        for item in self.out:
            if item[0] == "s" and out and out[-1][0] == "s":
                x = re.fullmatch(r"(.*)\{hi\} := hi\((.*)\)", item[2])
                y = re.fullmatch(r"(.*)\{lo\} := (.*)", out[-1][2])
                if x and y and x[1] == y[1] and x[2] == y[2]:
                    out[-1][2] = f"{x[1]} := {x[2]}"
                    continue
                x = re.fullmatch(r"([av])([0-9A-F]+) := hi\((.*)\)", item[2])
                y = re.fullmatch(r"([av])([0-9A-F]+) := (.*)", out[-1][2])
                if x and y and x[3] == y[3] and abs(int(x[2], 16) - int(y[2], 16)) == 2:
                    out[-1][2] = f"{y[1]}{y[2]} := {y[3]}   (long)"
                    continue
            if item[0] == "if" and len(out) >= 2 and out[-1][0] == out[-2][0] == "if":
                h1, h2 = (re.fullmatch(r"hi\((.*)\) (<|>|<=|>=) (?:hi\((.*)\)|(\S+))", y[2] or "") for y in out[-2:])
                low = re.fullmatch(r"(.*) (<|>|<=|>=|=|<>) (.*)", item[2] or "")
                if h1 and h2 and low and h1[1] == h2[1] and {h1[2][0], h2[2][0]} == {"<", ">"}:
                    out[-2:] = []
                    item = ["if", item[1], f"{low[1]} {low[2]} {low[3]}  (long)", item[3]]
            out.append(item)
        return out

    def emit(self, o, text):
        self.out.append(["s", o, text, None])

    def condition(self, flags, jump, negate):
        op = JUMPS[jump]
        if negate:
            op = NEGATE[op]
        if not flags:
            return f"? {op}"
        m, a, b = flags
        note = ""
        if jump in SIGNED and not self.is_signed(a) and not self.is_signed(b) and not (a.kind in SMALL and b.kind in SMALL):
            note = "  {signed}"
        if m == "or" or m == "test":
            if m == "or" or a.text == b.text:
                b = Lin()
            else:
                return f"({a.text} and {b.text}) {op} 0"
        if m == "dec":
            return f"{a.text} {op} {b.text}"
        if a.kind == "boolean" and b.number in (0, 1) and op in ("=", "<>"):
            return a.text if (b.number == 1) == (op == "=") else f"not {a.atom()}"
        return f"{a.text} {op} {b.text}{note}"

    def is_signed(self, v):
        return v.kind in ("shortint", "integer", "longint")

    # ---- operands ----

    def reg(self, name):
        full = {"al": "ax", "ah": "ax", "bl": "bx", "bh": "bx", "cl": "cx", "ch": "cx", "dl": "dx", "dh": "dx"}.get(name, name)
        v = self.regs.get(full)
        if v is None:
            return atom(name)
        if v.call is not None:
            entry, text = v.call
            if entry in self.out:
                if self.out[-1] is entry:
                    self.out.pop()
                    v = Lin(v.terms, v.const, v.kind, v.base, v.hi)
                else:
                    self.temp += 1
                    entry[2] = f"t{self.temp} := {entry[2]}"
                    v = atom(f"t{self.temp}", v.kind)
                self.regs[full] = v
                if self.regs.get("dx") is not None and self.regs["dx"].hi == text:
                    self.regs["dx"] = atom(f"hi({v.text})", hi=v.text)
        return Lin([(f"Hi({v.text})", 1)]) if name in ("ah", "bh", "ch", "dh") else v

    def memory(self, i, op, size=None):
        """(text, type, alias) of a memory operand."""
        m = op.mem
        names = {x86.X86_REG_BP: "bp", x86.X86_REG_DI: "di", x86.X86_REG_SI: "si", x86.X86_REG_BX: "bx"}
        prefixes = split_prefix(bytes(i.bytes))[0]
        disp = Lin((), s16(m.disp))
        regs = [names[r] for r in (m.base, m.index) if r]
        size = size or op.size
        if "bp" in regs:
            lin = disp
            for r in regs:
                if r != "bp":
                    lin = lin.plus(self.reg(r))
            text, kind = self.local(lin, size)
            if not lin.terms and s16(lin.const) > 0:
                self.params[text] = max(self.params.get(text, 0), size)
            return text, kind, s16(lin.const) if not lin.terms else None
        lin = disp
        for r in regs:
            lin = lin.plus(self.reg(r))
        if 0x26 in prefixes:
            es = self.regs.get("es")
            base = lin.base or (es.base if es is not None else None) or Base(self, "es:" + (self.reg("es").text if es is not None else "?"))
            text, kind = base.place(lin, size)
            return text, kind, None
        if 0x36 in prefixes:
            text, kind = Base(self, "ss", what="up").place(Lin([t for t in lin.terms if t[0] != "a4"], lin.const), size)
            return text, kind, None
        if 0x2E in prefixes:
            return f"cs[{lin.text}]", None, None
        text, kind = self.glob(lin, size, m.disp if regs else None)
        return text, kind, None

    def value(self, i, op, size=None):
        size = size or op.size
        if op.type == x86.X86_OP_IMM:
            return Lin((), op.imm if size > 1 else op.imm & 0xFF)
        if op.type == x86.X86_OP_REG:
            return self.reg(i.reg_name(op.reg))
        text, kind, slot = self.memory(i, op, size)
        if slot in self.alias:
            return self.alias[slot]
        plain = self.types.resolve(kind)[1] if isinstance(kind, tuple) and kind[0] in ("ordinal",) else kind if isinstance(kind, str) else None
        if text.endswith("{lo}") and size == 2:
            return atom(text[:-4], "longint")
        if text.endswith("{hi}"):
            return atom(f"hi({text[:-4]})", hi=text[:-4])
        return atom(text, plain)

    def widen(self, v, signed):
        """A byte as a word."""
        if v.number is not None:
            return v
        if signed != (v.kind == "shortint") and v.kind is not None and not (not signed and v.kind in SMALL and v.kind != "shortint"):
            return atom(f"{'ShortInt' if signed else 'Byte'}({v.text})", "shortint" if signed else "byte")
        if len(v.terms) + bool(v.const) > 1:
            return atom(f"{'ShortInt' if signed else 'Byte'}({v.text})", "shortint" if signed else "byte")
        return v

    def arguments(self, words):
        """Pushed words as arguments: far pointers and longs take two."""
        out, k = [], 0
        while k < len(words):
            v = words[k]
            if v.kind == "segment" and k + 1 < len(words):
                w = words[k + 1]
                out.append(w.text)
                k += 2
            elif k + 1 < len(words) and v.hi is not None and v.hi == words[k + 1].text:
                out.append(v.hi)
                k += 2
            elif k + 1 < len(words) and v.number == 0 and words[k + 1].kind == "wide":
                out.append(words[k + 1].text)
                k += 2
            else:
                out.append(v.text)
                k += 1
        return out

    # ---- instructions ----

    def step(self, o, i, nxt):
        m, ops = i.mnemonic, i.operands
        regs = self.regs
        name = lambda op: i.reg_name(op.reg)
        full = lambda r: {"al": "ax", "bl": "bx", "cl": "cx", "dl": "dx"}.get(r, r)
        if m in ("enter", "leave", "cld", "nop"):
            return
        if m in ("ret", "retf"):
            v = regs.get("ax")
            if v is not None:
                self.emit(o, f"exit   (ax = {self.reg('ax').text}" + (f", dx = {regs['dx'].text}" if "dx" in regs else "") + ")")
            else:
                self.emit(o, "exit")
            return
        if m == "push":
            if ops[0].type == x86.X86_OP_REG and name(ops[0]) in ("bp", "cs", "ds", "ss", "es"):
                r = name(ops[0])
                if r == "bp" and nxt is not None and nxt.mnemonic == "mov" and nxt.op_str == "bp, sp":
                    return
                self.stack.append(Lin((), 0, "segment", None, None) if r != "bp" else atom("<frame>"))
                self.stack[-1].seg = r
            else:
                v = self.value(i, ops[0], 2 if ops[0].type == x86.X86_OP_IMM else None)
                if self.stack and self.stack[-1].kind == "segment" and not v.base:
                    s = self.stack[-1].seg
                    if s in ("cs", "ds", "ss"):
                        v = Lin(v.terms, v.const, None, Base(self, s, what={"ss": "frame"}.get(s, s)))
                        if self.stack[-1].seg == "ss" and v.terms and v.terms[0][0].startswith("<frame>"):
                            v = Lin(v.terms[1:], v.const, None, Base(self, "ss", what="frame"))
                self.stack.append(v)
            return
        if m == "pop":
            regs[name(ops[0])] = self.stack.pop() if self.stack else atom("popped")
            return
        if m == "mov":
            if i.op_str == "bp, sp" or i.op_str == "sp, bp":
                return
            if ops[0].type == x86.X86_OP_REG:
                r = name(ops[0])
                if r == "ah" or r in ("bh", "ch", "dh"):
                    regs[full(r[0] + "l")] = atom(f"[{r}={self.value(i, ops[1]).text}, {r[0]}l={self.reg(r[0] + 'l').text}]")
                    return
                if ops[1].type == x86.X86_OP_REG and name(ops[1]) in ("ds", "ss", "cs"):
                    regs[r] = Lin((), 0, "segment")
                    regs[r].seg = name(ops[1])
                    return
                regs[full(r)] = self.value(i, ops[1])
                return
            text, kind, slot = self.memory(i, ops[0])
            v = self.value(i, ops[1])
            if ops[1].type == x86.X86_OP_REG and name(ops[1]) == "es" or v.kind == "segment":
                if slot is not None and slot - 2 in self.alias:
                    return
            if v.base and slot is not None and self.stores.get(slot) == 1 and v.base.what != "frame":
                self.alias[slot] = v
                if self.out and False:
                    pass
                self.emit(o, f"{text} := {v.text}   (alias)")
                return
            self.emit(o, f"{text} := {v.text}")
            return
        if m == "lea":
            v = self.memory_lin(i, ops[1])
            regs[name(ops[0])] = v
            return
        if m in ("les", "lds"):
            text, kind, slot = self.memory(i, ops[1], 4)
            if slot in self.alias:
                v = self.alias[slot]
            else:
                target = kind[1] if isinstance(kind, tuple) and kind[0] == "pointer" and len(kind) == 2 else None
                v = Lin((), 0, None, Base(self, text, target))
            regs[name(ops[0])] = v
            regs["es" if m == "les" else "dsreg"] = Lin((), 0, "segment", v.base)
            regs["es" if m == "les" else "dsreg"].seg = "far"
            return
        if m in ("cbw", "cwde"):
            regs["ax"] = self.widen(self.reg("ax"), True)
            return
        if m in ("cwd", "cdq"):
            v = self.reg("ax")
            regs["dx"] = atom(f"hi({v.text})", hi=v.text)
            return
        if m in ("xor", "sub") and i.op_str.split(", ")[0] == i.op_str.split(", ")[1]:
            r = name(ops[0])
            if r == "ah":
                regs["ax"] = self.widen(self.reg("ax"), False)
            elif r in ("bh", "ch", "dh"):
                regs[r[0] + "x"] = self.widen(self.reg(r[0] + "x"), False)
            elif r == "dx" and "ax" in regs and nxt is not None and not (nxt.mnemonic == "mov" and nxt.op_str.startswith("cx")) and self.reg("ax").number != 0:
                v = self.reg("ax")
                regs["dx"] = atom(f"hi({v.text})", hi=v.text)
            else:
                regs[r] = Lin()
            return
        if m in ("add", "sub", "adc", "sbb", "and", "or", "xor", "inc", "dec", "shl", "shr", "sar", "not", "neg"):
            size = ops[0].size
            other = self.value(i, ops[1], size) if len(ops) > 1 else Lin((), 1)
            memory = ops[0].type == x86.X86_OP_MEM
            if memory:
                text, kind, slot = self.memory(i, ops[0])
                sym = {"add": "+", "sub": "-", "and": "and", "or": "or", "xor": "xor", "shl": "shl", "shr": "shr", "adc": "+c", "sbb": "-c", "sar": "sar"}
                if m in ("inc", "dec"):
                    self.emit(o, f"{m.capitalize()}({text})")
                elif m in ("not", "neg"):
                    self.emit(o, f"{text} := {m} {text}")
                else:
                    self.emit(o, f"{text} := {text} {sym[m]} {other.atom()}")
                return ("dec", atom(text, "byte" if size == 1 else None), Lin()) if m in ("dec", "sub", "inc", "and", "add") else None
            r = full(name(ops[0]))
            v = self.reg(name(ops[0]))
            if m in ("adc", "sbb"):
                low = self.reg("ax")
                regs[r] = atom(f"hi({low.text})", hi=low.text)
            elif m in ("add", "inc"):
                regs[r] = v.plus(other)
            elif m in ("sub", "dec"):
                regs[r] = v.plus(other, -1)
            elif m == "shl" and other.number is not None:
                regs[r] = v.times(1 << other.number)
            else:
                sym = {"and": "and", "or": "or", "xor": "xor", "shl": "shl", "shr": "shr", "sar": "sar"}
                regs[r] = atom(f"({m} {v.atom()})" if m in ("not", "neg") else f"({v.atom()} {sym[m]} {other.atom()})", v.kind)
            return ("dec", regs[r], Lin())
        if m == "imul" and len(ops) == 3:
            regs[name(ops[0])] = self.value(i, ops[1]).times(ops[2].imm)
            return
        if m in ("mul", "imul"):
            v, w = self.reg("ax"), self.value(i, ops[-1])
            regs["ax"] = v.times(w.number) if w.number is not None and m == "mul" else atom(f"({v.atom()} * {w.atom()})")
            regs["dx"] = atom(f"hi({regs['ax'].text})", hi=regs["ax"].text)
            return
        if m in ("div", "idiv"):
            v, w = self.reg("ax"), self.value(i, ops[0])
            regs["ax"], regs["dx"] = atom(f"({v.atom()} {m} {w.atom()})"), atom(f"({v.atom()} {'mod' if m == 'div' else 'imod'} {w.atom()})")
            return
        if m == "xchg" and ops[0].type == ops[1].type == x86.X86_OP_REG:
            a, b = name(ops[0]), name(ops[1])
            regs[a], regs[b] = self.reg(b), self.reg(a)
            return
        if m in ("call", "lcall"):
            t = near_target(i)
            if t is not None:
                a = (self.seg, t)
            elif len(ops) == 2 or ops and ops[0].type == x86.X86_OP_IMM:
                a = (ops[0].imm, ops[1].imm)
            else:
                self.emit(o, f"call {i.op_str}")
                regs.clear()
                return
            self.call(o, a, near=t is not None)
            return
        self.emit(o, f"asm {m} {i.op_str}")
        if ops and ops[0].type == x86.X86_OP_REG:
            regs.pop(full(name(ops[0])), None)

    def memory_lin(self, i, op):
        m = op.mem
        lin = Lin((), s16(m.disp))
        frame = False
        for r in (m.base, m.index):
            if r == x86.X86_REG_BP:
                frame = True
            elif r:
                lin = lin.plus(self.reg(i.reg_name(r)))
        if frame:
            return Lin(lin.terms, lin.const, None, Base(self, "ss", what="frame"))
        return lin

    def call(self, o, a, near):
        regs = self.regs
        pops, isstr, isnear = self.shape(a)
        name = self.name(a)
        if near and not isnear and self.stack and self.stack[-1].kind == "segment":
            self.stack.pop()                        # PUSH CS before a near call of a far routine
        system = a[1] if a[0] == 0x26B9 else None
        words = self.stack[len(self.stack) - pops:] if pops else []
        if pops:
            del self.stack[len(self.stack) - pops:]
        args = self.arguments(words)

        def text_result(text):
            if len(self.stack) >= 2:
                self.stack[-2:] = [Lin((), 0, "segment"), atom(text)]
                self.stack[-2].seg = "far"
            else:
                self.emit(o, f"<string> {text}")
            regs.clear()
        if system in (0x0A2A, 0x0A67):
            x, y = self.reg("ax"), self.reg("cx")
            t = f"({x.atom()} {'*' if system == 0x0A2A else 'div'} {y.atom()})"
            keep = {k: v for k, v in regs.items() if k in ("di", "es", "si")}
            regs.clear()
            regs.update(keep)
            regs["ax"], regs["dx"] = atom(t, "longint"), atom(f"hi({t})", hi=t)
            if system == 0x0A67:
                t = t.replace(" div ", " mod ")
                regs["cx"], regs["bx"] = atom(t, "longint"), atom(f"hi({t})", hi=t)
            return
        if system == 0x0B53:
            return text_result(args[0] if args else "?")
        if system == 0x0BD2:
            left = self.stack[-1].text if self.stack else "?"
            return text_result(f"{left} + {args[0]}")
        if system == 0x0C6F:
            return text_result(f"Chr({args[0]})")
        if system == 0x0B91:
            return text_result(f"Copy({', '.join(args)})")
        if system == 0x0B6D and len(args) == 3:
            self.emit(o, f"{args[1].lstrip('@')} := {args[0].lstrip('@')}   (string[{args[2]}])")
            regs.clear()
            return
        if system == 0x0A12 and len(args) == 3:
            self.emit(o, f"{args[1].lstrip('@')} := {args[0].lstrip('@')}   ({args[2]} bytes)")
            regs.clear()
            return
        if system == 0x0E1F:
            x = self.reg("ax").text
            di = regs.get("di")
            regs.clear()
            regs["ax"], regs["dx"] = atom(f"mask({x})"), atom(f"byteof({x})")
            if di is not None:
                regs["di"] = di
            return
        if system == 0x1986:
            regs["ax"] = atom(f"UpCase({args[0]})", "char")
            return
        if isstr:
            return text_result(f"{name}({', '.join(args)})")
        text = f"{name}({', '.join(args)})" if args else name
        self.calls[text] = self.calls.get(text, 0) + 1
        if self.calls[text] > 1 and "Random" in name:
            text += f"#{self.calls[text]}"          # two draws are not one value
        entry = ["s", o, text, None]
        self.out.append(entry)
        regs.clear()
        text = entry[2]
        regs["ax"] = atom(text, None, call=(entry, text))
        regs["dx"] = atom(f"hi({text})", hi=text)


def opposite(text):
    """The negation. Only a comparison outside all brackets is turned round."""
    if text.startswith("not (") and text.endswith(")"):
        return text[5:-1]
    depth, quoted = 0, False
    for n, c in enumerate(text):
        quoted ^= c == "'"
        if quoted:
            continue
        depth += (c in "([{") - (c in ")]}")
        if c == " " and depth == 0 and (m := re.match(r" (<>|<=|>=|=|<|>) ", text[n:])):
            return f"{text[:n]} {NEGATE[m[1]]} {text[n + len(m[0]):]}"
    return f"not ({text})"


def flatten(lines):
    """`else` followed by nothing but one `if` becomes `else if`."""
    n = 0
    while n < len(lines) - 1:
        line = lines[n]
        depth = len(line) - len(line.lstrip())
        if line.strip() == "else" and re.match(rf" {{{depth + 2}}}if .* then$", lines[n + 1]):
            end = n + 2
            inside = True
            while end < len(lines) and (d := len(lines[end]) - len(lines[end].lstrip())) > depth:
                if d == depth + 2 and not lines[end].strip().startswith("else"):
                    inside = False
                end += 1
            if inside:
                lines[n:end] = [" " * depth + "else " + lines[n + 1].strip()] + [x[2:] for x in lines[n + 2:end]]
                continue
        n += 1
    return lines


def structure(items):
    """Lines with blocks for forward jumps that nest, gotos for the rest, `for` where the compiler's pattern shows."""
    # invert `if c goto next; goto far; next:`
    out, k = [], 0
    while k < len(items):
        a = items[k]
        if a[0] == "if" and k + 2 < len(items) and items[k + 1][0] == "goto" and items[k + 2][0] == "label" and items[k + 2][1] == a[3]:
            out.append(["if", a[1], opposite(a[2]), items[k + 1][3]])
            k += 2
            continue
        out.append(a)
        k += 1
    items = out
    used = {}
    for it in items:
        if it[0] in ("if", "goto"):
            used[it[3]] = used.get(it[3], 0) + 1
    lines, depth, blocks = [], 0, []            # blocks: (end offset, kind)
    text = lambda s: lines.append("  " * depth + s)
    position = {it[1]: n for n, it in enumerate(items) if it[0] == "label"}
    n = 0
    while n < len(items):
        kind, o, body, target = items[n]
        if kind == "label":
            while blocks and blocks[-1] == o:
                blocks.pop()
                depth -= 1
                used[o] = used.get(o, 1) - 1
            if used.get(o, 0) > 0:
                lines.append("  " * depth + f"L{o:04X}:")
        elif kind == "s":
            text(body)
        elif kind == "goto":
            nextlabel = items[n + 1] if n + 1 < len(items) else None
            if nextlabel and nextlabel[0] == "label" and blocks and blocks[-1] == nextlabel[1] and target > o \
                    and (len(blocks) < 2 or target <= blocks[-2]):
                blocks.pop()
                used[nextlabel[1]] -= 1
                depth -= 1
                text("else")
                depth += 1
                blocks.append(target)
            else:
                text(f"goto L{target:04X}")
        else:
            flip = opposite(body)
            if target > o and target in position and (not blocks or target <= blocks[-1]):
                text(f"if {flip} then")
                depth += 1
                blocks.append(target)
            else:
                text(f"if {body} goto L{target:04X}")
        n += 1
    joined = "\n".join(lines)
    # for v := a to b: v := a; goto T; B: Inc(v); T: ... if v <> b goto B
    pattern = re.compile(r"^( *)(\S+) := ([^\n]*)\n *goto L(\w{4})\n *L(\w{4}):\n *(Inc|Dec)\((.*?)\)\n *L\4:\n", re.M)
    while m := pattern.search(joined):
        last = re.compile(rf"^( *)if (.*?) <> ([^\n]*?)(?:  \{{signed\}})? goto L{m[5]}\n?", re.M).search(joined, m.end())
        ok = last and last[2] == m[2] == m[7]
        if not ok:
            joined = joined[:m.start()] + joined[m.start():m.end()].replace(":= ", ":=  ", 1).replace("goto L", "goto  L", 1) + joined[m.end():]
            if pattern.search(joined, m.start()) and pattern.search(joined, m.start()).start() == m.start():
                break
            continue
        inner = "\n".join("  " + x for x in joined[m.end():last.start()].rstrip("\n").split("\n"))
        way = "to" if m[6] == "Inc" else "downto"
        joined = joined[:m.start()] + f"{m[1]}for {m[2]} := {m[3]} {way} {last[3]} do\n{inner}\n" + joined[last.end():]
    return flatten(joined.split("\n"))


def main():
    r = Reader(Path(sys.argv[1]))
    seg = int(sys.argv[2], 16)
    wanted = {int(x, 16) for x in sys.argv[3:]}
    for s, o in sorted(r.ends):
        if s == seg and (not wanted or o in wanted):
            print(r.routine((s, o)) + "\n")


if __name__ == "__main__":
    main()
