"""Render a capstone 16-bit instruction as NASM source that keeps the original encoding.

NASM chooses one encoding when several exist. Displacement and immediate widths are pinned with
`word`/`byte`/`strict`; the register-to-register load form (opcode bit 1 set, mod 3) has no NASM
2.16 spelling, so it is written through the RR macro of src/include/encoding.inc.
"""
import capstone
from capstone import x86

SIZES = {1: "byte", 2: "word", 4: "dword"}
STRING = {"movsb", "movsw", "lodsb", "lodsw", "stosb", "stosw", "scasb", "scasw", "cmpsb", "cmpsw"}
RENAME = {"cwde": "cbw", "cdq": "cwd", "pushal": "pusha", "popal": "popa"}
SEGMENT_PREFIX = {0x26: "es", 0x2E: "cs", 0x36: "ss", 0x3E: "ds"}
ALU = {"add", "or", "adc", "sbb", "and", "sub", "xor", "cmp", "mov"}
BRANCH = (x86.X86_GRP_CALL, x86.X86_GRP_JUMP)


def disassembler():
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_16)
    md.detail = True
    return md


def split_prefix(raw):
    n = 0
    while raw[n] in (0x26, 0x2E, 0x36, 0x3E, 0x66, 0x67, 0xF0, 0xF2, 0xF3):
        n += 1
    return raw[:n], raw[n:]


def is_branch(ins):
    return any(g in ins.groups for g in BRANCH) or ins.mnemonic in ("loop", "loope", "loopne", "jcxz")


def near_target(ins):
    """Offset of a direct near branch in its segment, or None."""
    _, op = split_prefix(bytes(ins.bytes))
    if op[0] in (0xE8, 0xE9, 0xEB) or 0x70 <= op[0] <= 0x7F or 0xE0 <= op[0] <= 0xE3 or \
            (op[0] == 0x0F and 0x80 <= op[1] <= 0x8F):
        return ins.operands[0].imm & 0xFFFF
    return None


def render(ins, *, near=None, disp=None, imm=None, far=None, field=None):
    """`near`, `disp`, `imm` and `far` are optional symbolic replacements for the operand value;
    `field` is one for the displacement of a based operand, whatever its width."""
    raw = bytes(ins.bytes)
    prefixes, op = split_prefix(raw)
    seg = next((SEGMENT_PREFIX[p] for p in prefixes if p in SEGMENT_PREFIX), None)
    name = RENAME.get(ins.mnemonic.split()[-1], ins.mnemonic.split()[-1])
    if 0x66 in prefixes:
        name = {"cbw": "cwde", "cwd": "cdq"}.get(name, name)
    rep = "rep" if 0xF3 in prefixes else "repne" if 0xF2 in prefixes else None
    if name in STRING:
        if rep == "rep" and name[:4] in ("cmps", "scas"):
            rep = "repe"
        return " ".join(x for x in (rep, seg, name) if x)
    if name == "xlatb":
        return f"{seg} xlatb" if seg else "xlatb"
    if op[0] in (0x9A, 0xEA):
        o, s = int.from_bytes(op[1:3], "little"), int.from_bytes(op[3:5], "little")
        verb = "call" if op[0] == 0x9A else "jmp"
        return f"{verb} far {far}" if far else f"{verb} 0x{s:04X}:0x{o:04X}"
    target = near_target(ins)
    if target is not None:
        where = near or f"0x{target:04X}"
        if op[0] == 0xEB:
            return f"jmp short {where}"
        if op[0] in (0xE8, 0xE9):
            return f"{name} near {where}" if op[0] == 0xE9 else f"call near {where}"
        if op[0] == 0x0F:
            return f"{name} near {where}"
        return f"{name} {where}" if op[0] >= 0xE0 else f"{name} short {where}"
    if name in ("ret", "retf", "retn"):
        verb = "retf" if op[0] in (0xCA, 0xCB) else "ret"
        return verb if len(op) == 1 else f"{verb} 0x{int.from_bytes(op[1:3], 'little'):X}"
    if name in ("lcall", "ljmp"):
        name = name[1:] + " far"

    if op[0] == 0xC8:
        return f"enter 0x{int.from_bytes(op[1:3], 'little'):X}, {op[3]}"
    operands = []
    wide_imm = ins.imm_size
    for o in ins.operands:
        if o.type == x86.X86_OP_REG:
            operands.append(ins.reg_name(o.reg))
        elif o.type == x86.X86_OP_IMM:
            if imm:
                text = imm
            else:
                bits = {1: 0xFF, 2: 0xFFFF, 4: 0xFFFFFFFF}[wide_imm or 1]
                value = o.imm & bits
                if wide_imm == 1 and name in ALU | {"imul", "push"} and op[0] in (0x83, 0x6B, 0x6A) and value > 127:
                    text = f"-0x{256 - value:X}"
                else:
                    text = f"0x{value:X}"
            if op[0] in (0x83, 0x6B, 0x6A):
                text = "strict byte " + text
            elif op[0] in (0x81, 0x69, 0x68, 0xC7, 0x05, 0x0D, 0x15, 0x1D, 0x25, 0x2D, 0x35, 0x3D):
                text = f"strict {SIZES[wide_imm]} " + text
            operands.append(text)
        else:
            m = o.mem
            parts = [ins.reg_name(r) for r in (m.base, m.index) if r]
            value = m.disp & 0xFFFF
            if not parts:
                inner = "" if disp else "word "
                inner += disp or f"0x{value:04X}"
            else:
                mod = ins.modrm >> 6
                inner = "+".join(parts)
                if field and mod:
                    inner = f"{'byte' if mod == 1 else 'word'} {inner}+{field}"
                elif mod == 1:
                    signed = value - 0x10000 if value & 0x8000 else value
                    inner = f"byte {inner}{'-' if signed < 0 else '+'}0x{abs(signed):X}"
                elif mod == 2:
                    inner = f"word {inner}+{disp or f'0x{value:04X}'}"
            if seg:
                inner = f"{seg}:{inner}"
            size = "" if name in ("lea", "les", "lds") or "far" in name else SIZES.get(o.size, '') + " "
            operands.append(f"{size}[{inner}]")
    if op[0] in (0x86, 0x87) and op[1] >= 0xC0:
        operands.reverse()  # NASM puts the second operand of a register pair in r/m
    regs = [o.type == x86.X86_OP_REG for o in ins.operands]
    if name in ALU and len(regs) == 2 and all(regs) and op[0] in (
            0x02, 0x03, 0x0A, 0x0B, 0x12, 0x13, 0x1A, 0x1B, 0x22, 0x23, 0x2A, 0x2B, 0x32, 0x33,
            0x3A, 0x3B, 0x8A, 0x8B):
        return f"RR {name}, {operands[0]}, {operands[1]}"
    text = f"{name} {', '.join(operands)}".rstrip()
    return f"{rep} {text}" if rep else text
