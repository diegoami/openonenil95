"""Measure the reconstruction: inventory/progress.json and inventory/routines.tsv.

    python3 tools/progress.py 1-095.EXE [--check]

Counts are measured from the executable, the generated source and the builds now on disk;
verification entries come from running the comparison, not from a list. --check fails when the
committed files are out of date. Both files hold addresses, sizes and counts, no game bytes.
"""
import argparse
import contextlib
import io
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import datatypes  # noqa: E402
import mz  # noqa: E402
import records  # noqa: E402
import turbo  # noqa: E402
import unpack  # noqa: E402
import verify  # noqa: E402


def classify_gap(raw):
    """Constants between routines: 'strings', 'padding' or 'unclassified'."""
    if not any(raw):
        return "padding"
    rest = raw.rstrip(b"\0")
    while rest:
        n = rest[0]
        if n == 0:
            rest = rest[1:]
        elif len(rest) > n and all(c >= 0x10 or c in (1, 2, 7) for c in rest[1:n + 1]):
            rest = rest[n + 1:]
        else:
            return "unclassified"
    return "strings"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("exe", type=Path)
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    p = analyze.load_program(a.exe)
    units = {int(r[0], 16): r[1:] for r in analyze.rows(ROOT / "config/units.tsv")}
    names = {analyze.address(r[0]): (r[1], r[2]) for r in analyze.rows(ROOT / "config/symbols.tsv")}
    delta = {analyze.address(r[0]): r[3] if len(r) > 3 else r[-1]
             for r in analyze.rows(ROOT / "inventory/edition-delta.tsv")}
    recovered, pascal, files, replaced, own = {}, {}, set(), 0, set()
    for start, end, file, method, symbols in analyze.rows(ROOT / "config/recovered.tsv"):
        s, o = analyze.address(start)
        if method == "asm":
            files.add((s, o, int(end, 16)))
            recovered.update(dict.fromkeys(symbols.split(), file))
            continue
        if method == "own":         # our own code in its place: nothing of the original is recovered
            own.add(s)
            continue
        replaced += int(end, 16) - o
        inside = [names.get((x, y), ("",))[0] for x, y, _ in p.routines() if x == s and o <= y < int(end, 16)]
        pascal.update(dict.fromkeys(inside if symbols == "*" else symbols.split(), file))
        if "" in pascal:
            raise SystemExit(f"{start}: a routine recovered in Pascal has no name in config/symbols.tsv")

    generated = json.loads((ROOT / "src/gen/generate.json").read_text())["counts"]
    built = mz.parse((ROOT / "build/1-095.EXE").read_bytes())
    wrong, _ = verify.compare(built, json.loads((ROOT / "target.json").read_text()))
    compiled, differential_ok, calls, reached = None, None, 0, {}
    mixed = ROOT / "build/1-095-mixed.EXE"
    if mixed.exists():
        table = mixed.with_suffix(".map").read_text()
        compiled = [n for n, file in pascal.items() if f" {Path(file).stem}.o\n" in table]
        run = subprocess.run([sys.executable, ROOT / "tools/differential.py", a.exe], capture_output=True, text=True)
        if run.returncode and "COVERAGE" not in run.stdout:
            raise SystemExit(f"The comparison did not run:\n{run.stderr[-2000:]}")
        calls = sum(int(n) for n in re.findall(r"^EQUAL: (\d+) calls", run.stdout, re.M))
        reached = {units[int(m[3], 16)][0]: f"{m[1]} of {m[2]}" for m in
                   re.finditer(r"^COVERAGE: (\d+) of (\d+) instructions of the original unit (\w+) ran", run.stdout, re.M)}
        differential_ok = len(compiled) if run.returncode == 0 else 0

    exact = None                                # does src/tp7 compile to the original? Not measured without the private compiler
    if (ROOT / ".cache/tp7/tp/TPC.EXE").exists():
        with contextlib.redirect_stdout(io.StringIO()):
            exact = not turbo.compare(built, turbo.compile_program(ROOT / ".cache/tp7/tp"), 0)
    lines, routines, code_bytes, gaps = [], Counter(), Counter(), Counter()
    for (s, o), ins in p.ins.items():
        code_bytes[units[s][1]] += ins.size
    for s, o, end in p.routines():
        name, provenance = names.get((s, o), ("", ""))
        kind = units[s][1]
        routines[kind] += 1
        status = "generated"
        if name and (name in recovered or name in pascal):
            status = "+".join(k for k, v in (("asm", recovered), ("pascal", pascal)) if name in v)
        elif s in own:
            status = "replaced"
        lines.append(f"{s:04X}:{o:04X}\t{end - o}\t{units[s][0]}\t{kind}\t{'+'.join(sorted(p.roots[s, o]))}"
                     f"\t{status}\t{name}\t{provenance}\t{delta.get((s, o), '')}")
    for s, x, y in p.gaps():
        gaps[classify_gap(p.image[16 * s + x:16 * s + y])] += y - x
    data = len(p.image) - 16 * p.ds
    items = list(datatypes.DataMap(p.ds).items.values())
    types = records.game_types()
    fields = [f for n in types.names if types.names[n][0] == "record" for f, _, _ in types.layout(n)]
    known = [f for f in fields if not f.startswith("Unknown") and f != "Options"]
    source_bytes = sum(e - o for _, o, e in files)
    provenance = Counter(r[1] for r in analyze.rows(ROOT / "inventory/findings.tsv"))
    total = len(p.image)
    assert sum(code_bytes.values()) + sum(gaps.values()) + data == total
    report = {
        "target": "1-095.EXE, unpacked load image",
        "load_image_bytes": total,
        "relocations": len(p.relocs),
        "classified": {
            "code_bytes": dict(sorted(code_bytes.items())),
            "code_segment_strings_bytes": gaps["strings"],
            "code_segment_padding_bytes": gaps["padding"],
            "data_segment": {
                "stored_screens_bytes": generated["data_screen_bytes"],
                "typed_bytes": generated["data_typed_bytes"],
                "typed_with_inferred_extent_bytes": generated["data_extent_inferred_bytes"],
                "alignment_bytes": generated["data_padding_bytes"],
                "items_declared": len(items),
                "items_named": sum(not i.generic for i in items),
                "uninitialised_bytes": datatypes.SIZE - data,
                "uninitialised_not_understood_bytes": sum(
                    types.size(i.kind) for i in items if i.offset >= data and i.kind[0] == "raw"),
            },
            "record_field_operands_named": generated["record_field_operands"],
            "record_fields_understood": f"{len(known)} of {len(fields)}",
        },
        "unknown": {
            "code_segment_constants_unclassified_bytes": gaps["unclassified"],
            "initialised_data_not_understood_bytes": generated["data_untyped_bytes"],
        },
        "routines_identified": dict(sorted(routines.items())),
        "routines_named": sum(1 for a_ in names if a_[0] != p.ds),
        "reassembly": {
            "instructions": len(p.ins),
            "reassembled_as_plain_nasm_text": generated["native"],
            "reassembled_through_the_RR_encoding_macro": generated["macro"],
            "instructions_from_db_fallback": generated.get("fallback", 0),
            "instructions_in_hand_written_source": len(p.ins) - generated["native"] - generated["macro"]
            - generated.get("fallback", 0),
            "load_image_relocations_and_header_identical": not wrong,
        },
        "byte_matching": {
            "routines_from_generated_disassembly": 0 if wrong else sum(routines.values()) - len(recovered),
            "routines_from_hand_written_assembly": 0 if wrong else len(recovered),
            "routines_from_high_level_source": None if exact is None else len(pascal) if exact and not wrong else 0,
            "load_image_bytes_equal_from_src_tp7": None if exact is None else total if exact and not wrong else "not all",
        },
        "high_level": {
            "routines_recovered": len(pascal),
            "routines_compiled_into_mixed_build": None if compiled is None else len(compiled),
            "routines_differentially_verified": differential_ok,
            "differential_calls": calls,
            "original_instructions_reached_by_unit": reached,
            "original_code_bytes_replaced_in_mixed_build": replaced,
            "original_code_bytes_replaced_percent_of_code": round(100 * replaced / sum(code_bytes.values()), 2),
        },
        "borlands_run_time": {
            "note": "not the game's: our own code does its work in the mixed build, and is not counted as recovered",
            "original_code_bytes_left_out_of_mixed_build": code_bytes["runtime"] if own else 0,
        },
        "source": {
            "note": "of the build without a private compiler, build/1-095.EXE: generated source is committed, so it does not open "
                    "the original; it is a mechanical transcription. src/tp7 has none of it",
            "generated_disassembly_and_code_constants_bytes": total - data - source_bytes,
            "generated_data_directives_bytes": data,
            "hand_written_bytes": source_bytes,
            "hand_written_percent": round(100 * source_bytes / total, 3),
            "original_needed_to_build": False,
            "raw_binary_inclusions": 0,
        },
        "packed_distribution_file": "not reproduced, out of scope",
        "inherited_findings": dict(sorted(provenance.items())),
        "edition_delta_routines": dict(sorted(Counter(delta.values()).items())),
    }
    outputs = {
        ROOT / "inventory/progress.json": json.dumps(report, indent=2) + "\n",
        ROOT / "inventory/routines.tsv":
            "# Generated by tools/progress.py. address\tcode_bytes\tunit\tkind\tfound_by\tsource\tname\tprovenance\t96_code\n"
            + "\n".join(lines) + "\n"}
    stale = [str(f.relative_to(ROOT)) for f, text in outputs.items() if not f.exists() or f.read_text() != text]
    if a.check:
        if stale:
            raise SystemExit(f"Out of date: {stale}. Run `make progress`.")
        print("inventory is up to date")
        return
    for f, text in outputs.items():
        f.write_text(text)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
