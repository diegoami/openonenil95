"""Scripted keyboard, clock, display BIOS, printer and DOS files for a program in the emulator.

Everything the program asks for is logged in order with the bytes it passes, so two programs can be
compared. Buffers are logged by contents: their addresses are on the stack and differ between builds.
"""
import zlib

from unicorn import x86_const as X


ESCAPE = 1
MOST_KEYS, MOST_POLLS = 1200, 20000     # a program that asks for more is lost


class Devices:
    """keys: [(polls before it is there, code)], then Escape for ever. files: {name: contents}.
    faults: {DOS function: error code}. printer: status in AH of INT 17h/2. short: bytes missing from each
    write. break_at: this write and all later ones fail. end: stop the program when the keys are used up. drive: 0 = A.
    opens: later attempts to open a file fail. polls: the program is lost after so many polls. looks: the display is
    compared at every so many polls. idle: when the keys are used up no poll finds one, and a read gets Escape."""

    def __init__(self, keys=(), files=None, faults=None, printer=0x90, step=1, short=0, break_at=0, end=False, drive=2, opens=99,
                 polls=MOST_POLLS, looks=1, idle=False):
        self.keys, self.files, self.faults = list(keys), dict(files or {}), dict(faults or {})
        self.printer, self.step, self.short, self.break_at = printer, step, short, break_at
        self.written, self.end, self.drive, self.opens = 0, end, drive, opens
        self.log, self.open, self.polls, self.taken = [], {}, 0, 0
        self.most_polls, self.looks, self.idle = polls, looks, idle
        self.wait = self.keys[0][0] if self.keys else 0
        self.lost = False

    # ---- keyboard: these two replace the studio library's KeyPressed and ReadAnyKey ----

    def display(self, m, page):
        offset, segment = m.peek(page), m.peek(page + 2)
        return zlib.crc32(m.uc.mem_read(16 * segment + offset, 4000))

    def key_pressed(self, m, page):
        self.polls += 1
        if self.polls % self.looks == 0:
            self.log.append(("poll", self.display(m, page)))
        ready = self.wait <= 0 and not (self.idle and not self.keys)
        self.wait -= 1
        ticks = int.from_bytes(m.uc.mem_read(0x46C, 4), "little") + self.step
        m.uc.mem_write(0x46C, (ticks & 0xFFFFFFFF).to_bytes(4, "little"))
        m.uc.reg_write(X.UC_X86_REG_AX, int(ready))
        m.return_far()
        self.check(m)

    def read_key(self, m, page, last_key):
        self.taken += 1
        if self.end and not self.keys:
            self.log.append(("end", self.display(m, page)))
            m.stop()
            return
        code = self.keys.pop(0)[1] if self.keys else ESCAPE
        self.wait = self.keys[0][0] if self.keys else 0
        self.log.append(("key", code, self.display(m, page)))
        m.poke(last_key, code)
        m.return_far()
        self.check(m)

    def check(self, m):
        if self.taken > MOST_KEYS or self.polls > self.most_polls:
            self.log.append(("lost",))
            m.stop()

    # ---- interrupts ----

    def service(self, m, number, ah):
        uc = m.uc
        get = lambda name: uc.reg_read(getattr(X, f"UC_X86_REG_{name}"))
        put = lambda name, value: uc.reg_write(getattr(X, f"UC_X86_REG_{name}"), value & 0xFFFF)
        memory = lambda segment, offset, n: bytes(uc.mem_read(16 * get(segment) + get(offset), n))
        ax, bx, cx, dx = get("AX"), get("BX"), get("CX"), get("DX")
        if number == 0x10 and ax == 0x1100:
            self.log.append(("font", bx, cx, dx, memory("ES", "BP", cx * (bx >> 8))))
        elif number == 0x10 and ax == 0x1012:
            self.log.append(("palette", bx, cx, memory("ES", "DX", 3 * cx)))
        elif number == 0x10:
            self.log.append(("display", ax, bx, cx, dx))
        elif number == 0x17 and ah == 2:
            self.log.append(("printer", dx))
            put("AX", self.printer << 8)
        elif number == 0x21 and ah in (0x19, 0x1A, 0x3C, 0x3D, 0x3E, 0x3F, 0x40, 0x47, 0x4E, 0x4F):
            self.dos(m, ah, ax, bx, cx, memory, put)
        else:
            return False
        return True

    def dos(self, m, ah, ax, bx, cx, memory, put):
        error, result = self.faults.get(ah, 0), 0
        reg = lambda name: m.uc.reg_read(getattr(X, f"UC_X86_REG_{name}"))
        if ah == 0x19:
            result = self.drive
            put("AX", ah << 8 | result)
            return
        if ah == 0x1A:                                  # where a search puts what it finds
            self.transfer = 16 * reg("DS") + reg("DX")
            return
        if ah == 0x47:
            m.uc.mem_write(16 * reg("DS") + reg("SI"), b"GAMES\0")
        elif ah in (0x4E, 0x4F):
            if ah == 0x4E:
                pattern = memory("DS", "DX", 80).split(b"\0")[0].decode("latin-1").upper()
                self.log.append(("find", cx, pattern))
                self.found = [n for n in self.files if "\\" not in n and n.endswith(pattern.lstrip("*"))]
            if self.found:
                m.uc.mem_write(self.transfer + 21, bytes(9) + self.found.pop(0).encode().ljust(13, b"\0"))
            else:
                error = 18
        elif ah in (0x3C, 0x3D):
            name = memory("DS", "DX", 80).split(b"\0")[0].decode("latin-1").upper()
            self.log.append(("open", ax if ah == 0x3D else 0x3C00, cx if ah == 0x3C else 0, name))
            if not error and ah == 0x3D and name not in self.files:
                error = 2
            self.opens -= 1
            if self.opens < 0:
                error = 5
            result = 5 + len(self.open)
            if not error:
                self.open[result] = self.files.get(name, b"")
        elif ah == 0x3E:
            self.log.append(("close", bx))
        elif ah == 0x3F:
            part = self.open.get(bx, b"")[:cx]
            self.log.append(("read", bx, cx, len(part)))
            if not error:
                m.uc.mem_write(16 * m.uc.reg_read(X.UC_X86_REG_DS) + m.uc.reg_read(X.UC_X86_REG_DX), part)
                self.open[bx] = self.open.get(bx, b"")[cx:]
            result = len(part)
        else:
            self.log.append(("write", bx, memory("DS", "DX", cx)))
            self.written += 1
            if self.break_at and self.written >= self.break_at:
                error = 0x1D
            result = cx - self.short
        flags = m.uc.reg_read(X.UC_X86_REG_EFLAGS)
        m.uc.reg_write(X.UC_X86_REG_EFLAGS, flags | 1 if error else flags & ~1)
        put("AX", error or result)


def attach(stage, symbols, page, last_key):
    """While stage.devices is set, it answers instead of the real routines."""
    m = stage.machine
    stage.devices = None
    m.service = lambda number, ah: stage.devices is not None and stage.devices.service(m, number, ah)

    def halt(machine):
        if stage.devices is not None:
            stage.devices.log.append(("halt", machine.uc.reg_read(X.UC_X86_REG_AX)))
            machine.stop()
    m.on_entry(*symbols["ReadAnyKey"], lambda _: stage.devices is not None and stage.devices.read_key(m, page, last_key))
    m.on_entry(*symbols["System_Halt"], halt)
