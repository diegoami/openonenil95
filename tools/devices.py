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
    compared at every so many polls. idle: when the keys are used up no poll finds one, and a read gets Escape.
    keyboard: false runs the real KeyPressed and ReadAnyKey; pending is then {poll: code} for the interrupt that brings
    a key. mode, rows, colour: what the display BIOS answers. mouse: [(CX, DX, buttons)], a state for each look, the last one for ever; none = no mouse."""

    def __init__(self, keys=(), files=None, faults=None, printer=0x90, step=1, short=0, break_at=0, end=False, drive=2, opens=99,
                 polls=MOST_POLLS, looks=1, idle=False,
                 keyboard=True, pending=None, mouse=(), mode=3, rows=24, colour=7):
        self.keys, self.files, self.faults = list(keys), dict(files or {}), dict(faults or {})
        self.printer, self.step, self.short, self.break_at = printer, step, short, break_at
        self.written, self.end, self.drive, self.opens = 0, end, drive, opens
        self.log, self.open, self.polls, self.taken = [], {}, 0, 0
        self.keyboard, self.pending, self.mouse = keyboard, dict(pending or {}), list(mouse)
        self.most_polls, self.looks, self.idle = polls, looks, idle
        self.wait = self.keys[0][0] if self.keys else 0
        self.lost = False
        self.mode, self.rows, self.colour = mode, rows, colour

    # ---- keyboard: these two replace the studio library's KeyPressed and ReadAnyKey ----

    def display(self, m, page):
        offset, segment = m.peek(page), m.peek(page + 2)
        return zlib.crc32(m.uc.mem_read(16 * segment + offset, 4000))

    def real_poll(self, m, pending_key):
        """Before the real KeyPressed runs: the clock goes on, and a key may have come."""
        ticks = int.from_bytes(m.uc.mem_read(0x46C, 4), "little") + self.step
        m.uc.mem_write(0x46C, (ticks & 0xFFFFFFFF).to_bytes(4, "little"))
        self.polls += 1
        if self.polls in self.pending:
            m.poke(pending_key, self.pending[self.polls])
        self.check(m)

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
        elif number == 0x10 and ax == 0x1002:
            self.log.append(("colours", memory("ES", "DX", 17)))
        elif number == 0x10 and ah == 0x0F:
            put("AX", 0x5000 | self.mode)
        elif number == 0x10 and ax == 0x1130:
            self.log.append(("rows", bx >> 8, dx & 0xFF))
            put("DX", dx & 0xFF00 | self.rows)
        elif number == 0x10 and ah == 8:
            self.log.append(("colour", bx >> 8))
            put("AX", self.colour << 8 | 0x20)
        elif number == 0x10:                            # only what the function looks at: the rest may be left over
            kept = {0: (ax,), 2: (ah, bx >> 8, dx), 6: (ax, bx >> 8, cx, dx), 0x12: (ax, bx & 0xFF)}.get(ah) or ((ax, bx) if ax == 0x1013 else (ax, bx, cx, dx))
            self.log.append(("display", *kept))
        elif number == 0x33:
            self.log.append(("mouse", ax, *((cx, dx) if ax in (4, 7, 8) else ())))
            if ax == 0:
                put("AX", 0xFFFF if self.mouse else 0)
                put("BX", 0x5A03)
            elif ax == 3:
                x, y, buttons = self.mouse.pop(0) if len(self.mouse) > 1 else self.mouse[0]
                put("CX", x)
                put("DX", y)
                put("BX", buttons)
        elif number == 0x21 and ah == 0x2C:
            put("CX", 0x0A1B)
            put("DX", 0x1C2D)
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
            uc = machine.uc             # Borland's Halt has its code in AX, ours has a parameter
            at = 16 * uc.reg_read(X.UC_X86_REG_SS) + uc.reg_read(X.UC_X86_REG_SP) + 4
            code = int.from_bytes(uc.mem_read(at, 2), "little") if "StopAt" in symbols else uc.reg_read(X.UC_X86_REG_AX)
            stage.devices.log.append(("halt", code))
            machine.stop()
    m.on_entry(*symbols["ReadAnyKey"], lambda _: stage.devices is not None and stage.devices.keyboard and stage.devices.read_key(m, page, last_key))
    m.on_entry(*symbols["System_Halt"], halt)
