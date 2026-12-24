"""Decode the pinned LZ91 file into a private load image, or a plain MZ with its relocations."""
import hashlib
import json
from pathlib import Path
import struct
import sys

sys.path.append(str(Path(__file__).resolve().parent / 'tools'))
import mz  # noqa: E402


def decode(data):
    if data[:2] != b'MZ' or data[28:32] != b'LZ91':
        raise ValueError("Expected MZ / LZ91")
    header = struct.unpack_from('<14H', data)
    stub = 16 * (header[4] + header[11])
    ip, cs, sp, ss, paragraphs = struct.unpack_from('<5H', data, stub)
    pos = stub - paragraphs * 16
    out = bytearray()

    def take(count):
        nonlocal pos
        start = pos
        pos += count
        if start < 32 or pos > stub:
            raise ValueError("Invalid compressed range")
        return int.from_bytes(data[start:pos], 'little')

    word, left = take(2), 16

    def bit():
        nonlocal word, left
        b = word & 1
        word >>= 1
        left -= 1
        if left == 0:
            word, left = take(2), 16
        return b

    while len(out) < 1048576:
        if bit():
            out.append(take(1))
            continue
        if bit():
            lo, hi = take(1), take(1)
            offset = lo + ((hi & 248) << 5) - 8192
            length = (hi & 7) + 2
            if length == 2:
                extra = take(1)
                if extra == 0:
                    return bytes(out), f'{cs:04X}:{ip:04X}', f'{ss:04X}:{sp:04X}'
                if extra == 1:
                    continue
                length = extra + 1
        else:
            length = 2 + bit() * 2 + bit()
            offset = take(1) - 256
        if -offset > len(out):
            raise ValueError("Invalid back-reference")
        for _ in range(length):
            out.append(out[offset])
    raise ValueError("Image too large")


def recover(data):
    """The plain executable of an LZEXE 0.91 file as an mz.Mz, relocations included."""
    image, entry, stack = decode(data)
    relocs = mz.lz91_relocations(data, len(image))
    low, high = mz.lz91_allocation(data)
    pair = [tuple(int(x, 16) for x in v.split(':')) for v in (entry, stack)]
    return mz.parse(mz.build(image, relocs, entry=pair[0], stack=pair[1], minalloc=low, maxalloc=high))


def reloc_digest(relocs):
    return hashlib.sha256(b''.join(struct.pack('<I', 16 * s + o) for s, o in relocs)).hexdigest()


def report(data, module):
    h = module.header
    return dict(size=len(data), sha256=hashlib.sha256(data).hexdigest(),
                image_size=len(module.image), image_sha256=hashlib.sha256(module.image).hexdigest(),
                entry=f"{h['cs']:04X}:{h['ip']:04X}", stack=f"{h['ss']:04X}:{h['sp']:04X}",
                relocations=len(module.relocs), relocations_sha256=reloc_digest(module.relocs),
                minalloc=h['minalloc'], maxalloc=h['maxalloc'])


def main(argv):
    if len(argv) not in (2, 3, 4):
        raise SystemExit('Usage: unpack.py 1-095.EXE [image.bin [unpacked.exe]]')
    expected = json.loads(Path(__file__).with_name('target.json').read_text())
    data = Path(argv[1]).read_bytes()
    if hashlib.sha256(data).hexdigest() != expected['sha256']:
        raise SystemExit('Wrong build. Check target.json.')
    module = recover(data)
    result = report(data, module)
    if result != expected:
        raise SystemExit('Unexpected image, relocations or register state')
    print(json.dumps(result, indent=2))
    h = module.header
    outputs = [module.image, mz.build(module.image, module.relocs, entry=(h['cs'], h['ip']),
                                      stack=(h['ss'], h['sp']), minalloc=h['minalloc'],
                                      maxalloc=h['maxalloc'])]
    for path, content in zip(argv[2:], outputs):
        with open(path, 'xb') as dest:
            dest.write(content)


if __name__ == '__main__':
    main(sys.argv)
