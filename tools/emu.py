"""Run far routines of a real-mode MZ program under Unicorn and compare two builds.

A machine loads the program at LOAD_SEGMENT as DOS does (image, relocations, zeroed storage after
it). call() pushes Pascal arguments, enters the routine by a far call and stops at the return.
"""
import struct
import sys
import threading
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mz  # noqa: E402
from unicorn import UC_ARCH_X86, UC_HOOK_BLOCK, UC_HOOK_CODE, UC_HOOK_INSN, UC_HOOK_INTR, UC_HOOK_MEM_READ, UC_HOOK_MEM_WRITE, UC_MODE_16, Uc, UcError  # noqa: E402
from unicorn import x86_const as X  # noqa: E402

LOAD_SEGMENT = 0x1000
RETURN = (0x0F00, 0x0010)      # below the program: nothing runs there
STACK_TOP = 0x3F00
LIMIT = 10             # seconds
PRESERVED = ((X.UC_X86_REG_AX, 0xAAAA), (X.UC_X86_REG_BX, 0xBBBB), (X.UC_X86_REG_CX, 0xCCCC), (X.UC_X86_REG_DX, 0xDDDD),
             (X.UC_X86_REG_SI, 0x5151), (X.UC_X86_REG_DI, 0xD1D1), (X.UC_X86_REG_ES, 0))


class Machine:
    def __init__(self, module, data_segment, log_writes=True):
        self.module = module
        self.uc = Uc(UC_ARCH_X86, UC_MODE_16)
        self.uc.mem_map(0, 0x110000)
        self.uc.mem_write(16 * LOAD_SEGMENT, mz.load(module, LOAD_SEGMENT))
        self.ds = LOAD_SEGMENT + data_segment
        self.ss = LOAD_SEGMENT + module.header["ss"]
        self.writes = []
        self.interrupts = []
        self.ports = []
        self.inputs = {}               # what a port answers; the others alternate, see _read_port
        self.service = None             # service(number, AH) -> handled, for further interrupts
        self.stopped = False
        if log_writes:
            self.uc.hook_add(UC_HOOK_MEM_WRITE, lambda u, t, a, n, v, d: self.writes.append((a, n, v & ((1 << 8 * n) - 1))))
        self.uc.hook_add(UC_HOOK_INTR, self._interrupt)
        self.uc.hook_add(UC_HOOK_INSN, lambda u, p, n, v, d: self.ports.append((p, n, v)), None, 1, 0, X.UC_X86_INS_OUT)
        self.uc.hook_add(UC_HOOK_INSN, self._read_port, None, 1, 0, X.UC_X86_INS_IN)

    def _read_port(self, uc, port, size, _):
        """Low bits set, then clear, in turn: masks and sets both show."""
        self.ports.append((port, size))
        if port in self.inputs:
            return self.inputs[port]
        return 0x0F if len(self.ports) % 2 else 0xF0

    def _interrupt(self, uc, number, _):
        """INT 21h/25h and 35h (set and get a vector) are served, others by self.service; the rest stops the run."""
        ah = uc.reg_read(X.UC_X86_REG_AX) >> 8
        at = 4 * (uc.reg_read(X.UC_X86_REG_AX) & 0xFF)
        if number == 0x21 and ah == 0x25:
            uc.mem_write(at, struct.pack("<2H", uc.reg_read(X.UC_X86_REG_DX), uc.reg_read(X.UC_X86_REG_DS)))
        elif number == 0x21 and ah == 0x35:
            offset, segment = struct.unpack("<2H", uc.mem_read(at, 4))
            uc.reg_write(X.UC_X86_REG_BX, offset)
            uc.reg_write(X.UC_X86_REG_ES, segment)
        elif not (self.service and self.service(number, ah)):
            self.interrupts.append((number, ah))
            uc.emu_stop()

    def on_entry(self, seg, off, action):
        """Call action(machine) whenever the instruction at seg:off is about to run."""
        a = 16 * (LOAD_SEGMENT + seg) + off
        self.uc.hook_add(UC_HOOK_CODE, lambda u, at, n, d: action(self), None, a, a)

    def stop(self):
        """End the run here on purpose."""
        self.stopped = True
        self.uc.emu_stop()

    def return_far(self, pop=0):
        """End the far routine just entered."""
        uc = self.uc
        sp = uc.reg_read(X.UC_X86_REG_SP)
        ip, cs = struct.unpack("<2H", uc.mem_read(16 * uc.reg_read(X.UC_X86_REG_SS) + sp, 4))
        uc.reg_write(X.UC_X86_REG_SP, sp + 4 + pop)
        uc.reg_write(X.UC_X86_REG_CS, cs)
        uc.reg_write(X.UC_X86_REG_IP, ip)

    def poke(self, off, *words):
        self.uc.mem_write(16 * self.ds + off, struct.pack(f"<{len(words)}H", *words))

    def peek(self, off):
        return struct.unpack("<H", self.uc.mem_read(16 * self.ds + off, 2))[0]

    def call(self, seg, off, *args, limit=LIMIT, interrupt=False, flags=0x202):
        """args are words in push order. Returns registers and the writes outside the stack frame.
        stopped says whether the program ended itself. An interrupt handler is entered with the flags on the stack and leaves by IRET."""
        uc = self.uc
        args = (*args, 0x202) if interrupt else args
        frame = struct.pack(f"<{len(args) + 2}H", RETURN[1], RETURN[0], *reversed(args))
        sp = STACK_TOP - len(frame)
        uc.mem_write(16 * self.ss + sp, frame)
        for reg, value in ((X.UC_X86_REG_DS, self.ds), (X.UC_X86_REG_SS, self.ss), *PRESERVED,
                           (X.UC_X86_REG_SP, sp), (X.UC_X86_REG_BP, 0x5A5A), (X.UC_X86_REG_EFLAGS, flags),
                           (X.UC_X86_REG_CS, LOAD_SEGMENT + seg)):
            uc.reg_write(reg, value)
        self.writes, self.interrupts, self.ports, self.stopped = [], [], [], False
        watch = threading.Timer(limit, uc.emu_stop)     # an instruction count would slow everything, uc's own timeout may not fire
        watch.start()
        try:
            uc.emu_start(16 * (LOAD_SEGMENT + seg) + off, 16 * RETURN[0] + RETURN[1])
        finally:
            watch.cancel()
        at = (uc.reg_read(X.UC_X86_REG_CS), uc.reg_read(X.UC_X86_REG_IP))
        if self.interrupts or not self.stopped and 16 * at[0] + at[1] != 16 * RETURN[0] + RETURN[1]:
            raise RuntimeError(f"No return: stopped at {at[0]:04X}:{at[1]:04X}, interrupts {self.interrupts}")
        low = 16 * self.ss
        outside = [(a - 16 * self.ds, n, v) for a, n, v in self.writes if not low <= a < low + STACK_TOP]
        kept = all(uc.reg_read(r) == v for r, v in PRESERVED)
        return dict(ax=uc.reg_read(X.UC_X86_REG_AX), dx=uc.reg_read(X.UC_X86_REG_DX), kept=kept, stopped=self.stopped, sp=uc.reg_read(X.UC_X86_REG_SP),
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
