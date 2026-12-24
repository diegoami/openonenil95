"""Run far routines of a real-mode MZ program under Unicorn and compare two builds.

A machine loads the program at LOAD_SEGMENT as DOS does (image, relocations, zeroed storage after
it). call() pushes Pascal arguments, enters the routine by a far call and stops at the return.
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mz  # noqa: E402
from unicorn import UC_ARCH_X86, UC_HOOK_INTR, UC_HOOK_MEM_WRITE, UC_MODE_16, Uc, x86_const as X  # noqa: E402

LOAD_SEGMENT = 0x1000
RETURN = (0x0F00, 0x0010)      # below the program: nothing runs there
STACK_TOP = 0x3F00
LIMIT = 200_000


class Machine:
    def __init__(self, module, data_segment):
        self.module = module
        self.uc = Uc(UC_ARCH_X86, UC_MODE_16)
        self.uc.mem_map(0, 0x110000)
        self.uc.mem_write(16 * LOAD_SEGMENT, mz.load(module, LOAD_SEGMENT))
        self.ds = LOAD_SEGMENT + data_segment
        self.ss = LOAD_SEGMENT + module.header["ss"]
        self.writes = []
        self.interrupts = []
        self.uc.hook_add(UC_HOOK_MEM_WRITE, lambda u, t, a, n, v, d: self.writes.append((a, n, v & ((1 << 8 * n) - 1))))
        self.uc.hook_add(UC_HOOK_INTR, lambda u, n, d: (self.interrupts.append(n), u.emu_stop()))

    def poke(self, off, *words):
        self.uc.mem_write(16 * self.ds + off, struct.pack(f"<{len(words)}H", *words))

    def peek(self, off):
        return struct.unpack("<H", self.uc.mem_read(16 * self.ds + off, 2))[0]

    def call(self, seg, off, *args):
        """args are words in push order. Returns registers and the writes outside the stack frame."""
        uc = self.uc
        frame = struct.pack(f"<{len(args) + 2}H", RETURN[1], RETURN[0], *reversed(args))
        sp = STACK_TOP - len(frame)
        uc.mem_write(16 * self.ss + sp, frame)
        for reg, value in ((X.UC_X86_REG_DS, self.ds), (X.UC_X86_REG_SS, self.ss), (X.UC_X86_REG_ES, 0),
                           (X.UC_X86_REG_SP, sp), (X.UC_X86_REG_BP, 0x5A5A), (X.UC_X86_REG_AX, 0xAAAA),
                           (X.UC_X86_REG_BX, 0xBBBB), (X.UC_X86_REG_CX, 0xCCCC), (X.UC_X86_REG_DX, 0xDDDD),
                           (X.UC_X86_REG_SI, 0x5151), (X.UC_X86_REG_DI, 0xD1D1), (X.UC_X86_REG_EFLAGS, 0x202),
                           (X.UC_X86_REG_CS, LOAD_SEGMENT + seg)):
            uc.reg_write(reg, value)
        self.writes, self.interrupts = [], []
        uc.emu_start(16 * (LOAD_SEGMENT + seg) + off, 16 * RETURN[0] + RETURN[1], count=LIMIT)
        at = (uc.reg_read(X.UC_X86_REG_CS), uc.reg_read(X.UC_X86_REG_IP))
        if self.interrupts or 16 * at[0] + at[1] != 16 * RETURN[0] + RETURN[1]:
            raise RuntimeError(f"No return: stopped at {at[0]:04X}:{at[1]:04X}, interrupts {self.interrupts}")
        low = 16 * self.ss
        outside = [(a - 16 * self.ds, n, v) for a, n, v in self.writes if not low <= a < low + STACK_TOP]
        return dict(ax=uc.reg_read(X.UC_X86_REG_AX), sp=uc.reg_read(X.UC_X86_REG_SP),
                    bp=uc.reg_read(X.UC_X86_REG_BP), ds=uc.reg_read(X.UC_X86_REG_DS) - self.ds,
                    ss=uc.reg_read(X.UC_X86_REG_SS) - self.ss,
                    df=uc.reg_read(X.UC_X86_REG_EFLAGS) >> 10 & 1, writes=outside)


def symbols(map_file):
    out = {}
    for line in Path(map_file).read_text().splitlines():
        where, name = line.split(" ", 1)
        if where[4:5] == ":":
            out[name] = tuple(int(x, 16) for x in where.split(":"))
    return out
