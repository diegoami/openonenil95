"""How many routines of a unit in src/tp7 have the original's instructions, and where the others differ.

    python3 tools/turbo_routines.py UNIT [FIRST LAST] [-v]

FIRST and LAST limit the list to these addresses, -v shows the instructions. A routine "with other places on the
stack" has the right instructions and its variables in another order. Text constants between routines are decoded as
code, so a count can be a little too low, never too high: tools/turbo.py decides whether a unit matches."""
import bisect
import difflib
import re
import sys

import analyze
import datatypes
import mz
import turbo

if len(sys.argv) < 2:
    raise SystemExit(__doc__)
unit=sys.argv[1].upper(); v="-v" in sys.argv; nums=[int(x,16) for x in sys.argv[2:] if x!="-v"]; lo,hi=(nums+[0,0xffff])[:2] if nums else (0,0xffff)
o=mz.parse((turbo.ROOT / "build/1-095.EXE").read_bytes()); seg=turbo.ALL[unit][0]
try: m,segs=turbo.compile_units(o,turbo.ROOT / ".cache/tp7/tp")
except turbo.CompileError as e: print(e); sys.exit(1)
st,ln=next(x for k,x in segs.items() if k.upper()==unit)
nxt=min(int(r[0],16) for r in datatypes.table("config/units.tsv") if int(r[0],16)>seg)
code=turbo.original_code(o)[seg]; new=m.image[st:st+ln]
def text(i):
    t=f"{i.mnemonic} {i.op_str}"
    if i.mnemonic=="lcall" : return "CALL"
    if i.mnemonic[0]=="j" or i.mnemonic in("loop",): return i.mnemonic
    if i.mnemonic=="call": return "call"
    t=re.sub(r"\[bp( \+ \w\w)? [+-] \w+\]",lambda m:f"[bp{m[1] or ''}?]",t)
    t=re.sub(r"(ds:)?\[(0x)?[0-9a-f]{1,4}\]","[data]",t)
    t=re.sub(r"\[(di|si|bx) [+-] 0x[0-9a-f]{2,4}\]",r"[\1+d]",t) if not "es:" in t else t
    t=re.sub(r"\b(mov (?:di|ax|dx), )(0x)?[0-9a-f]{3,4}$",r"\1ADDR",t)
    t=re.sub(r"(add di, )0x[0-9a-f]{3,4}$",r"\1N",t); t=re.sub(r"enter 0x\w+","enter N",t)
    return t
A=[(i.address,text(i),i) for i in code]
# compiled code: skip constants by decoding from known starts is not possible: resynchronise by routine prologue
B=[(i.address,text(i),i) for i in turbo.MODE.disasm(new,0)]
nm={analyze.address(r[0])[1]:r[1] for r in datatypes.table("config/symbols.tsv") if analyze.address(r[0])[0]==seg}
starts=sorted(nm)
sm=difflib.SequenceMatcher(None,[x[1] for x in A],[x[1] for x in B],autojunk=False)
bad={}; frames={}
for tag,i,j,k,l in sm.get_opcodes():
    if tag=="equal":
        for d in range(j-i):
            a,b=A[i+d][2],B[k+d][2]; pa,pb=[re.findall(r"\[bp(?: \+ \w\w)? ([+-]) (\w+)\]",x.op_str) for x in (a,b)]
            if pa!=pb:
                r=starts[max(0,bisect.bisect(starts,a.address)-1)]; frames.setdefault(r,{}).setdefault("".join(pb[0]) if pb else "?",set()).add("".join(pa[0]) if pa else "?")
            elif a.mnemonic=="enter" and a.op_str!=b.op_str:
                r=starts[max(0,bisect.bisect(starts,a.address)-1)]; frames.setdefault(r,{})["enter "+b.op_str.split(",")[0]]={a.op_str.split(",")[0]}
        continue
    if i>=len(A): continue
    r=starts[max(0,bisect.bisect(starts,A[i][0])-1)]
    if i==j and tag=="insert" and A[i-1][1].startswith("ret"): continue   # constants read as code
    bad.setdefault(r,[]).append((i,j,k,l))
ok=[r for r in starts if r not in bad and r not in frames]
print(f"{unit}: {ln} bytes; {len(ok)} of {len(starts)} routines the same, {len([r for r in frames if r not in bad])} with other places on the stack, {len(bad)} with other instructions")
for r in starts:
    if not lo<=r<=hi: continue
    if r in bad:
        print(f"== {r:04X} {nm[r]}: {len(bad[r])} places"+(f"; stack {({k:sorted(x) for k,x in frames[r].items()})}" if r in frames else ""))
        if v:
            for i,j,k,l in bad[r]:
                for x in range(max(j-i,l-k)):
                    a=A[i+x] if i+x<j else None; b=B[k+x] if k+x<l else None
                    print("  ",f"{a[0]:04X} {a[2].mnemonic} {a[2].op_str}"[:52].ljust(54) if a else " "*54,"|",f"{b[2].mnemonic} {b[2].op_str}" if b else "")
                print("   -")
    elif r in frames: print(f"== {r:04X} {nm[r]}: stack only {({k:sorted(x) for k,x in frames[r].items()})}")
