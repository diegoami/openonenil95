"""A small 16-bit OMF linker: the objects of NASM and Free Pascal in, a DOS MZ executable out.

    python3 tools/omflink.py config/link.json OUT.EXE [--map FILE] A.obj B.obj ...

Supported records: THEADR, COMENT (ignored), LNAMES, SEGDEF, GRPDEF, EXTDEF, PUBDEF (and their module-local forms), LEDATA, LIDATA,
FIXUPP (threads included), MODEND, each in the 16- and 32-bit forms the two tools emit. Anything
else stops the link: nothing is skipped silently. Frames: a fixup is relative to the segment that
holds its target, which is what one segment per unit needs; Free Pascal's DGROUP
is the exception: it is the original's data segment, and its constants are placed behind that segment's variables.
"""
import argparse
import json
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mz  # noqa: E402

GROUPED = ("rodata", "data", "bss")     # Free Pascal's DGROUP: placed behind the original's data, in its frame
ALIGN = {1: 1, 2: 2, 3: 16, 4: 256, 5: 4}


class LinkError(Exception):
    pass


class Segment:
    def __init__(self, module, name, cls, align, size):
        self.module, self.name, self.cls, self.align = module, name, cls, align
        self.data, self.filled, self.fixups, self.base, self.frame = bytearray(size), 0, [], None, None


def type_link(source, ref):
    """A reference from one of Free Pascal's data segments to a type record, by name."""
    return source.name in GROUPED and isinstance(ref, tuple) and ref[1].startswith(("RTTI_", "INIT_"))


def free_constants(segments):
    """Free Pascal keeps its constants in DGROUP. A module's constants that code only reaches by far addresses, an
    offset beside a segment, get a segment of their own instead: DGROUP has little room behind the original's data.
    One access through DS alone, as for a set, keeps them where they are: its offset is a displacement."""
    for constants in [s for s in segments if s.name == "rodata"]:
        pairs, near = [], False
        for s in segments:
            if s.module != constants.module or s.cls == "DWARF":
                continue
            fixups = sorted((f[0], n) for n, f in enumerate(s.fixups))
            for k, (at, n) in enumerate(fixups):
                if s.fixups[n][3] is not constants:
                    continue
                beside = [m for k2 in (k - 1, k + 1) if 0 <= k2 < len(fixups) for at2, m in [fixups[k2]]
                          if s.fixups[m][3] == "DGROUP" and abs(at2 - at) <= 6 and (s, m) not in pairs]
                value = s.data[at - 1] == 0x68 or 0xB8 <= s.data[at - 1] <= 0xBF       # PUSH or MOV of a value
                near |= not beside or not value
                pairs += [(s, m) for m in beside[:1]]
        if pairs and not near:
            constants.name = "constants"
            for s, n in pairs:
                f = s.fixups[n]
                s.fixups[n] = (f[0], f[1], f[2], constants, f[4])


class Reader:
    def __init__(self, raw):
        self.raw, self.at = raw, 0

    def more(self):
        return self.at < len(self.raw)

    def num(self, n):
        if self.at + n > len(self.raw):
            raise LinkError("Truncated OMF record")
        self.at += n
        return int.from_bytes(self.raw[self.at - n:self.at], "little")

    def index(self):
        b = self.num(1)
        return (b & 0x7F) << 8 | self.num(1) if b & 0x80 else b

    def string(self):
        n = self.num(1)
        self.at += n
        return self.raw[self.at - n:self.at].decode("latin-1")


def iterated(r, wide):
    repeat, blocks = r.num(4 if wide else 2), r.num(2)
    if blocks == 0:
        n = r.num(1)
        r.at += n
        body = r.raw[r.at - n:r.at]
    else:
        body = b"".join(iterated(r, wide) for _ in range(blocks))
    return body * repeat


def read_object(path):
    raw, at = Path(path).read_bytes(), 0
    names, segments, externs, publics, groups = [""], [None], [None], [], [None]
    frames, targets, last = [None] * 4, [None] * 4, None
    ended = False
    while at < len(raw) and not ended:
        kind, size = raw[at], struct.unpack_from("<H", raw, at + 1)[0]
        body = raw[at + 3:at + 2 + size]
        if len(body) != size - 1:
            raise LinkError(f"{path}: truncated record")
        at += 3 + size
        r, wide = Reader(body), kind & 1
        if kind in (0x80, 0x88):
            continue
        if kind == 0x96:
            while r.more():
                names.append(r.string())
        elif kind in (0x98, 0x99):
            acbp = r.num(1)
            if acbp >> 5 not in ALIGN:
                raise LinkError(f"{path}: unsupported segment alignment {acbp >> 5}")
            length = r.num(4 if wide else 2)
            if acbp & 2 and not wide:
                length = 0x10000
            name, cls = names[r.index()], names[r.index()]
            r.index()
            segments.append(Segment(str(path), name, cls, ALIGN[acbp >> 5], length))
        elif kind == 0x9A:
            groups.append(names[r.index()])
        elif kind in (0x8C, 0xB4):
            while r.more():
                externs.append((str(path) if kind == 0xB4 else None, r.string()))
                r.index()
        elif kind in (0x90, 0x91, 0xB6, 0xB7):
            group, seg = r.index(), r.index()
            if seg == 0:
                raise LinkError(f"{path}: absolute public symbols are not supported")
            while r.more():
                name, off = r.string(), r.num(4 if wide else 2)
                r.index()
                publics.append(((str(path) if kind >= 0xB6 else None, name), segments[seg], off))
        elif kind in (0xA0, 0xA1, 0xA2, 0xA3):
            seg, off = segments[r.index()], r.num(4 if wide else 2)
            data = body[r.at:]
            if kind >= 0xA2:
                data = b""
                while r.more():
                    data += iterated(r, wide)
            if off + len(data) > len(seg.data):
                raise LinkError(f"{path}: data outside segment {seg.name}")
            seg.data[off:off + len(data)] = data
            seg.filled = max(seg.filled, off + len(data))
            last = (seg, off)
        elif kind in (0x9C, 0x9D):
            while r.more():
                b = r.num(1)
                if not b & 0x80:       # THREAD
                    method = b >> 2 & 7
                    datum = r.index() if method < 4 or not b & 0x40 else None
                    (frames if b & 0x40 else targets)[b & 3] = (method, datum)
                    continue
                offset = (b & 3) << 8 | r.num(1)
                location, relative = b >> 2 & 15, not b & 0x40
                fix = r.num(1)
                if fix & 0x80:
                    frame = frames[fix >> 4 & 3]
                else:
                    method = fix >> 4 & 7
                    frame = (method, r.index() if method < 4 else None)
                if fix & 8:
                    target = targets[fix & 3]
                    method, datum = target[0] & 3, target[1]
                else:
                    method, datum = fix & 3, r.index()
                disp = 0 if fix & 4 else r.num(4 if wide else 2)
                if method == 0:
                    ref = segments[datum]
                elif method == 2:
                    ref = externs[datum]
                elif method == 1 and groups[datum] == "DGROUP" and location == 2:
                    ref, frame = "DGROUP", None         # the value DS must have: the original's data segment
                else:
                    ref, frame, disp = None, None, LinkError(f"{path}: fixup target method {method} is not supported")
                if frame and frame[0] == 1:
                    if not (method == 0 and segments[datum].name in GROUPED):
                        disp = LinkError(f"{path}: group {groups[frame[1]]} used as a frame")
                last[0].fixups.append((last[1] + offset, location, relative, ref, disp))
        elif kind in (0x8A, 0x8B):
            ended = True
        else:
            raise LinkError(f"{path}: unsupported record {kind:02X}")
    return segments[1:], publics


def link(paths, layout, replaced=()):
    """Return (mz file bytes, map lines). `layout` is config/link.json.

    `replaced` names segments of the layout that other objects stand in for.
    """
    segments, symbols = [], {}
    for path in paths:
        got, publics = read_object(path)
        segments += [s for s in got if s.cls not in layout.get("discard_classes", [])]
        for name, seg, off in publics:
            if name in symbols:
                raise LinkError(f"Symbol {name[1]} is defined twice")
            symbols[name] = (seg, off)
    dropped = []
    # Free Pascal writes type information nothing refers to: keep a grouped segment only when code uses it.
    # Jump tables share that segment, and type records name each other across units. Such a link alone does
    # not keep the other unit's records: it is left empty. A reference from code still counts.
    free_constants(segments)
    idle = [s for s in segments if s.name in GROUPED]
    todo = [s for s in segments if s not in idle]
    while todo:
        source = todo.pop()
        for f in source.fixups:
            if type_link(source, f[3]):
                continue
            target = f[3] if isinstance(f[3], Segment) else symbols.get(f[3], (None,))[0]
            if target in idle:
                idle.remove(target)
                todo.append(target)
    for seg in idle:
        segments.remove(seg)
        dropped.append(f"dropped {len(seg.data):05X} {seg.name} {Path(seg.module).name}")
    order = {name: i for i, name in enumerate(layout["order"])}
    insert = order[layout["insert_before"]] - 0.5
    segments = [s for s in segments if len(s.data)]
    behind = order[layout["data"]] + 0.5
    segments.sort(key=lambda s: behind if s.name in GROUPED else order.get(s.name, insert))
    missing = set(order) - {s.name for s in segments} - set(replaced)
    if set(replaced) & {s.name for s in segments}:
        raise LinkError(f"Replaced segments are also linked: {sorted(replaced)}")
    if missing:
        raise LinkError(f"Segments missing from the objects: {sorted(missing)}")
    at = 0
    for s in segments:
        step = s.align if s.name in GROUPED else max(16, s.align)       # one frame per segment, or DGROUP's
        s.base = at = (at + step - 1) // step * step
        if s.name == layout["data"]:
            group = s.base
        s.frame = group if s.name in GROUPED else s.base
        at += len(s.data)
        if at - s.frame > 0x10000:
            raise LinkError(f"{s.name} of {s.module} does not fit in its 64 KiB")
    end = (at + 15) // 16 * 16
    if end > 0x100000:
        raise LinkError("The program does not fit in 1 MiB")
    image, used, relocs = bytearray(end), 0, []

    def find(ref):
        if isinstance(ref, Segment):
            return ref, 0
        if ref == "DGROUP":
            return next(s for s in segments if s.name == layout["data"]), 0
        if ref not in symbols:
            raise LinkError(f"Unresolved symbol {ref[1]}")
        return symbols[ref]

    empty = 0
    for s in segments:
        image[s.base:s.base + len(s.data)] = s.data
        if s.filled:
            used = s.base + s.filled
    for s in segments:
        for off, location, relative, ref, disp in s.fixups:
            if isinstance(disp, LinkError):
                raise disp
            if type_link(s, ref) and symbols.get(ref, (None,))[0] not in segments:
                empty += 1
                continue
            seg, value = find(ref)
            if seg.base is None:
                raise LinkError(f"Fixup into discarded segment {seg.name}")
            a, value = s.base + off, value + disp + seg.base - seg.frame
            old = struct.unpack_from("<H", image, a)[0]
            if relative:
                if location not in (1, 5) or seg is not s:
                    raise LinkError(f"{s.name}:{off:04X}: a near reference leaves its segment")
                struct.pack_into("<H", image, a, (old + value - off - 2) & 0xFFFF)
            elif location in (1, 5):
                struct.pack_into("<H", image, a, (old + value) & 0xFFFF)
            elif location == 2:
                struct.pack_into("<H", image, a, (old + seg.frame // 16) & 0xFFFF)
                relocs.append(a)
            elif location == 3:
                struct.pack_into("<H", image, a, (old + value) & 0xFFFF)
                high = struct.unpack_from("<H", image, a + 2)[0]
                struct.pack_into("<H", image, a + 2, (high + seg.frame // 16) & 0xFFFF)
                relocs.append(a + 2)
            else:
                raise LinkError(f"{s.name}:{off:04X}: fixup location {location} is not supported")
    if any(image[used:]):
        raise AssertionError("Fixups wrote into uninitialised storage")
    size = (used + 15) // 16 * 16
    entry_seg, entry_off = find((None, layout["entry"]))
    stack = next(s for s in segments if s.name == layout["stack"])
    low = (end - size) // 16 + layout["heap_min_paragraphs"]
    high = min(0xFFFF, (end - size) // 16 + layout["heap_max_paragraphs"])
    exe = mz.build(bytes(image[:size]), [(a >> 4, a & 15) for a in sorted(relocs)],
                   entry=(entry_seg.base // 16, entry_off), stack=(stack.base // 16, len(stack.data)),
                   minalloc=low, maxalloc=high)
    listing = [f"{s.frame // 16:04X} {len(s.data):05X} {s.filled:05X} {s.name} {Path(s.module).name}" for s in segments]
    listing += [f"{seg.frame // 16:04X}:{off + seg.base - seg.frame:04X} {name}" for (scope, name), (seg, off) in
                sorted(symbols.items(), key=lambda i: ((i[1][0].base or 0) + i[1][1], i[0][1])) if seg.base is not None and scope is None]
    if empty:
        dropped.append(f"{empty} links between type records left empty")
    return exe, listing + dropped


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("layout", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("objects", nargs="+")
    ap.add_argument("--map", type=Path)
    ap.add_argument("--replaced", action="append", default=[], help="a segment other objects stand in for")
    a = ap.parse_args()
    try:
        exe, listing = link(a.objects, json.loads(a.layout.read_text()), a.replaced)
    except LinkError as e:
        raise SystemExit(f"omflink: {e}")
    a.out.write_bytes(exe)
    if a.map:
        a.map.write_text("\n".join(listing) + "\n")
    print(f"{a.out}: {len(exe)} bytes")
