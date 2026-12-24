"""Name record fields in the disassembly where the pointer's origin is certain.

Inside one routine ES:DI is followed from `LES DI, [pointer variable]` through additions of a scaled
index or a constant, and through a far pointer saved in the frame. A field is named only when the
displacement falls inside one record of the array the variable points to. Any other write to DI or
ES, a call, or a branch target not reached by falling through with the same pointer, ends the
trail; a missed name costs nothing, a wrong one would mislead. The bytes do not depend on this.
"""
from collections import Counter

from capstone import x86

from x86text import near_target, split_prefix

DI, ES, BP = x86.X86_REG_DI, x86.X86_REG_ES, x86.X86_REG_BP
READ_ONLY = {"push", "cmp", "test"}


def signed(v):
    v &= 0xFFFF
    return v - 0x10000 if v & 0x8000 else v


def describe(types, record, at, size):
    """Text for offset `at` (an access of `size` bytes) of a record, or None."""
    for field, start, kind in types.layout(record):
        n = types.size(kind)
        if start <= at and at + size <= start + n:
            text = f"{types.declared[record]}.{field}"
            return text + (f"+{at - start}" if at > start else "")
    return None


def frame_stores(p, seg, start, end):
    """How often the routine writes each frame slot, by displacement. A saved pointer is used only when once."""
    count = Counter()
    off = start
    while off < end:
        ins = p.ins[seg, off]
        o = ins.operands[0] if ins.operands else None
        if o and o.type == x86.X86_OP_MEM and o.mem.base == BP and ins.mnemonic not in READ_ONLY:
            count[signed(o.mem.disp)] += 1
        off += ins.size
    return count


def find(p, data_map):
    """{(segment, offset): text replacing the displacement}"""
    types, out = data_map.types, {}
    targets = {(s, near_target(i)) for (s, o), i in p.ins.items() if near_target(i) is not None}
    for seg, start, end in p.routines():
        pointer, frame, off = None, {}, start      # pointer: (data item, constant added)
        stores = frame_stores(p, seg, start, end)
        while off < end:
            if (seg, off) in targets:
                pointer = None                     # another path may arrive with another pointer
            ins = p.ins[seg, off]
            prefixes, op = split_prefix(bytes(ins.bytes))
            ops, name = ins.operands, ins.mnemonic
            for o in ops:
                if 0x26 in prefixes and pointer and o.type == x86.X86_OP_MEM and o.mem.base == DI and not o.mem.index:
                    item, added = pointer
                    element = types.element(item.kind[1]) if item.kind[1] in types.names else None
                    whole = types.resolve(("name", item.kind[1]))[0] == "record" if item.kind[1] in types.names else False
                    mod = ins.modrm >> 6
                    here = signed(o.mem.disp) + added if mod else added
                    if whole or (element and element[0] and types.resolve(("name", element[0]))[0] == "record"):
                        record, size, low = (item.kind[1], 0, 0) if whole else element
                        origin = -low * size
                        text = describe(types, record, here - origin, o.size) if mod else None
                        if text:
                            shift = origin - added       # what the code's displacement has beyond the field
                            declared = types.declared[record]
                            if shift and shift == -size * low and low == 1:
                                text += f"-{declared}_size"
                            elif shift:
                                text += f"{shift:+d}"
                            out[seg, off] = text
            if name == "les" and ops[0].reg == DI:
                m = ops[1].mem
                if not m.base and not m.index and not prefixes:
                    item = data_map.items.get(m.disp & 0xFFFF)
                    pointer = (item, 0) if item and item.kind[0] == "pointer" and len(item.kind) == 2 else None
                elif m.base == BP and not m.index and signed(m.disp) in frame:
                    pointer = frame[signed(m.disp)]
                else:
                    pointer = None
            elif name == "add" and ops[0].type == x86.X86_OP_REG and ops[0].reg == DI:
                if pointer and ops[1].type == x86.X86_OP_IMM:
                    pointer = (pointer[0], pointer[1] + signed(ops[1].imm))
            elif name == "mov" and op[0] == 0x89 and ops[0].type == x86.X86_OP_MEM and ops[0].mem.base == BP \
                    and ops[1].reg == DI and not prefixes:
                following = p.ins.get((seg, off + ins.size))
                slot = signed(ops[0].mem.disp)
                saved = following and following.mnemonic == "mov" and len(following.operands) == 2 \
                    and following.operands[1].type == x86.X86_OP_REG and following.operands[1].reg == ES \
                    and following.operands[0].type == x86.X86_OP_MEM and signed(following.operands[0].mem.disp) == slot + 2
                if saved and pointer and stores[slot] == stores[slot + 2] == 1:
                    frame[slot] = pointer
            elif name in ("call", "lcall"):
                pointer = None
            elif name not in READ_ONLY and any(r in (DI, ES, x86.X86_REG_EDI) for r in ins.regs_access()[1]):
                pointer = None
            off += ins.size
    return out
