"""Check src/pas/gamedata.pas against the 95 executable and a 95 save.

    python3 tools/savefile.py 1-095.EXE SAVE1.1-0 LEAGUE.DAT

From the executable: the blocks its save routine (1B51:091D) writes and the sizes its start-up
(2307:0000) reserves, read from the PUSH before each call. From the save: relations that only
hold when a field means what its name says. Prints counts, never contents.
"""
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import analyze  # noqa: E402
import datatypes  # noqa: E402
import records  # noqa: E402
from x86text import near_target  # noqa: E402

SAVE, WORKER, ALLOCATE, RESERVE = (0x1B51, 0x091D), 0x08D9, (0x2307, 0x0000), (0x24AC, 0x1485)


def walk(p, start):
    seg, off = start
    end = next(e for s, o, e in p.routines() if (s, o) == start)
    while off < end:
        ins = p.ins[seg, off]
        yield off, ins
        off += ins.size


def blocks(p):
    """[(data offset, through a pointer, size)] in the order the save routine writes them."""
    out, place, sizes = [], None, []
    for off, ins in walk(p, SAVE):
        if ins.mnemonic == "les" and not ins.operands[1].mem.base:
            place, sizes = (ins.operands[1].mem.disp & 0xFFFF, True), []
        elif ins.bytes[0] == 0xBF:
            place, sizes = (ins.operands[1].imm & 0xFFFF, False), []
        elif ins.bytes[0] in (0x68, 0x6A):
            sizes.append(ins.operands[0].imm & 0xFFFF)
        elif near_target(ins) == WORKER and ins.bytes[0] == 0xE8:
            out.append((*place, sizes[-1]))
    return out


def reservations(p):
    """{pointer variable: bytes} of the start-up's 24AC:1485 calls."""
    out, place, size = {}, None, None
    for off, ins in walk(p, ALLOCATE):
        if ins.bytes[0] == 0xBF:
            place = ins.operands[1].imm & 0xFFFF
        elif ins.bytes[0] in (0x68, 0x6A):
            size = ins.operands[0].imm & 0xFFFF
        elif ins.bytes[0] == 0x9A:
            a = 16 * ALLOCATE[0] + off
            if (p.word(a + 3), p.word(a + 1)) == RESERVE:
                out[place] = size
    return out


def check_sizes(p, data_map):
    """Problems found; empty when every block has the declared size."""
    types, bad, seen = data_map.types, [], 0
    for source, found in (("saved", [(o, via, n) for o, via, n in blocks(p)]),
                          ("reserved", [(o, True, n) for o, n in reservations(p).items()])):
        for o, via, n in found:
            item = data_map.items[o]
            if via and item.kind == ("ordinal", "pointer"):
                want = 2 if item.name == "StudioSeedPtr" else None      # the seed word
            else:
                want = types.size(("name", item.kind[1]) if via else item.kind)
            seen += 1
            if want != n:
                bad.append(f"{item.name}: {source} {n} bytes, declared {want}")
    return bad, seen


class Save:
    def __init__(self, p, data_map, data):
        self.types, self.at, self.data, at = data_map.types, {}, data, 0
        for o, via, n in blocks(p):
            self.at[data_map.items[o].name] = (at, data_map.items[o].kind)
            at += n
        if at != len(data):
            raise ValueError(f"The save has {len(data)} bytes, its blocks {at}")

    def value(self, kind, at):
        kind = self.types.resolve(kind)
        if kind[0] == "ordinal":
            return struct.unpack_from("<" + datatypes.FORMAT[kind[1]], self.data, at)[0]
        if kind[0] == "string":
            return self.data[at + 1:at + 1 + self.data[at]].decode("cp437")
        if kind[0] == "array":
            n = self.types.size(kind[3])
            return {i: self.value(kind[3], at + n * (i - kind[1])) for i in range(kind[1], kind[2] + 1)}
        return {name: self.value(t, at + o) for name, o, t in self._fields(kind)}

    def _fields(self, kind):
        at = 0
        for name, t in kind[1]:
            yield name, at, t
            at += self.types.size(t)

    def __getitem__(self, name):
        at, kind = self.at[name]
        return self.value(("name", kind[1]) if kind[0] == "pointer" else kind, at)


def check_meanings(save, tables):
    """{relation: (holds for, out of)}; `tables` has the data segment's PositionNames and so on."""
    players, clubs, staff = save["Players"], save["Clubs"], save["Staff"]
    fixtures, state = save["Fixtures"], save["GameState"]
    listed = {}
    for c, club in clubs.items():
        listed[c] = [n for n in club["Squad"].values() if n]
    of_club = {c: set() for c in clubs}
    for n, player in players.items():
        if n and player["Club"]:
            of_club[player["Club"]].add(n)
    out = {}
    out["Club: a squad lists exactly the players with its number"] = [set(listed[c]) == of_club[c] for c in clubs]
    out["SquadCount counts the squad"] = [club["SquadCount"] == len(listed[c]) for c, club in clubs.items()]
    out["Position and OwnPosition index PositionNames"] = [
        max(pl["Position"], pl["OwnPosition"]) < tables["PositionNames"] for pl in players.values()]
    out["Place runs from 1 inside each full division"] = [
        sorted(c["Place"] for c in clubs.values() if c["Division"] == d) == list(range(1, 17)) for d in range(5)]
    out["Division indexes DivisionNames"] = [0 <= c["Division"] < tables["DivisionNames"] for c in clubs.values()]
    out["Staff: the entry names the club, and its Kind is the slot"] = [
        staff[n]["Club"] == c and staff[n]["Kind"] == k
        for c, club in clubs.items() for k, n in club["Staff"].items() if n]
    pairs = [(c, w, f) for c, weeks in fixtures.items() for w, f in weeks.items() if f["Opponent"]]
    back = [(f, fixtures[f["Opponent"]][w], c) for c, w, f in pairs]
    out["Opponent is mutual, with one Kind"] = [b["Opponent"] == c and b["Kind"] == f["Kind"] for f, b, c in back]
    out["Venue: one side is at home"] = [{f["Venue"] & 15, b["Venue"] & 15} == {0, 1} for f, b, _ in back]
    out["Kind indexes CompetitionNames"] = [f["Kind"] < tables["CompetitionNames"] for f, _, _ in back]
    out["ContractStatus indexes ContractStatusNames"] = [
        r["ContractStatus"] < tables["ContractStatusNames"] for r in save["PlayerRecords"].values()]
    human = [m for m, c in save["ManagerClubs"].items() if c]
    out["ManagerStaff is the club's manager"] = [
        state["ManagerStaff"][m] == clubs[save["ManagerClubs"][m]]["Staff"][0] for m in human]
    out["ClubOrder is a permutation"] = [sorted(save["ClubOrder"].values()) == list(range(1, 177))]
    return {k: (sum(v), len(v)) for k, v in out.items()}


def main(exe, saved, league):
    p = analyze.load_program(exe)
    data_map = datatypes.DataMap(p.ds)
    bad, seen = check_sizes(p, data_map)
    print(f"{seen} block sizes read from the code, {len(bad)} differ from the declarations")
    count = {i.name: i.kind[2] - i.kind[1] + 1 for i in data_map.items.values() if i.kind[0] == "array"}
    save = Save(p, data_map, Path(saved).read_bytes())
    results = check_meanings(save, count)
    nations = Path(league).read_bytes()
    results["LeagueNation: the league file's first byte is a nation"] = (int(nations[0] < count["NationNames"]), 1)
    print(json.dumps({k: f"{a} of {b}" for k, (a, b) in results.items()}, indent=1))
    if bad or any(a != b for a, b in results.values()):
        raise SystemExit("\n".join(bad) or 1)


if __name__ == "__main__":
    main(*sys.argv[1:4])
