"""Stand-ins for far routines of units that a test does not run.

Both programs call them at their own addresses. A stand-in logs its name, its arguments and digests of the
data segment and the heap, so that the order of everything done before the call is compared too, returns
a scripted result and pops its parameters. Signature, in push order: w word, b byte, p far pointer, s string
(by contents: its address may be on the stack or in the code). After a colon, the result: b Boolean, or
a list of numbers; `!` ends the program.
"""
import struct
import zlib

import datatypes
from unicorn import x86_const as X

HEAP_END = 0xA000


class Stub:
    def __init__(self, name, signature):
        self.name = name
        self.parameters, _, self.result = signature.partition(":")
        self.words = sum(2 if c in "ps" else 1 for c in self.parameters)

    def __call__(self, stage, heap):
        m = stage.machine
        uc = m.uc
        at = 16 * uc.reg_read(X.UC_X86_REG_SS) + uc.reg_read(X.UC_X86_REG_SP) + 4
        words = list(reversed(struct.unpack(f"<{self.words}H", uc.mem_read(at, 2 * self.words))))
        out = []
        for c in self.parameters:
            w = words.pop(0)
            if c == "b":
                out.append(w & 0xFF)
            elif c == "w":
                out.append(w)
            else:
                offset = words.pop(0)
                if c == "s":
                    n = uc.mem_read(16 * w + offset, 1)[0]
                    out.append(bytes(uc.mem_read(16 * w + offset + 1, n)))
                else:
                    out.append((w - m.ds if w == m.ds else w, offset))
        data = zlib.crc32(uc.mem_read(16 * m.ds, datatypes.SIZE))
        rest = zlib.crc32(uc.mem_read(16 * heap, 16 * (HEAP_END - heap)))
        stage.devices.log.append((self.name, *out, data, rest))
        if self.result == "!":
            m.stop()
            return
        if self.result:
            choices = (0, 1) if self.result == "b" else [int(x) for x in self.result.split(",")]
            value = stage.answers.choice(choices)
            uc.reg_write(X.UC_X86_REG_AX, value & 0xFFFF)
            uc.reg_write(X.UC_X86_REG_DX, 0xFFFF if value < 0 else value >> 16)
        m.return_far(2 * self.words)


def attach(stage, symbols, table, heap):
    """table: {name: signature}. A stub acts only while stage.stubbed holds its name."""
    stage.stubbed = frozenset()
    for name, signature in table.items():
        stub = Stub(name, signature)
        stage.machine.on_entry(*symbols[name], lambda _, stub=stub: stub.name in stage.stubbed and stub(stage, heap))
