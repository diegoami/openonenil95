"""A first draft for Turbo Pascal from a unit written for Free Pascal, to be corrected by hand with turbo_routines.py.

    python3 tools/to_turbo.py < src/pas/UNIT.pas > src/tp7/UNIT.pas

Text rules that fit the way src/pas is written: string procedures become functions again, casts and helper functions
Free Pascal needed go, pointers to records become `with`, routines stand in the order of the original."""
import re
import sys

import records

src=sys.stdin.read()
def args(s,i):
    """s[i]=='(' -> (list of arguments, index behind the closing one)"""
    d=0; out=[]; a=i+1; q=False
    for k in range(i,len(s)):
        c=s[k]
        if c=="'": q=not q
        if q: continue
        if c in "([": d+=1
        elif c in ")]":
            d-=1
            if d==0: out.append(s[a:k].strip()); return out,k+1
        elif c=="," and d==1: out.append(s[a:k].strip()); a=k+1
def macro(s,name,fn):
    at=0
    while m:=re.compile(rf"(?<![\w.'])(?<!function )(?<!procedure ){name}\(").search(s,at):
        r=args(s,m.end()-1)
        if not r: at=m.end(); continue
        a,e=r; new=fn(a); s=s[:m.start()]+new+s[e:]; at=m.start()
        if name in ("Word","Byte","Integer","ShortInt","LongInt") and new.startswith(name): at=m.end()
    return s
s=src
s=re.sub(r"\s*\[public, alias: '\w+'\];","",s)
s=re.sub(r"\{\$(mode|calling|F\+)[^}]*\}\n","",s)
s=s.replace("RunTime, Studio","Dos, Crt, Studio").replace("GameData, GameVars, Dos, Crt","Dos, Crt, GameData")
s=s.replace("HaltProgram(0)","Halt").replace("TextPos(","Pos(").replace("DeleteText(","Delete(").replace("UpperCase(","UpCase(").replace("TRegisters","Registers").replace("TSearchRec","SearchRec")
s=re.sub(r"\bstring(\d+)\b",r"String\1",s); s=re.sub(r"^  String\d+ = string\[\d+\];\n","",s,flags=re.M)
# helper functions of the Free Pascal version, not the original's
def drop(name):
    global s
    s=re.sub(rf"(\{{[^}}]*\}}\n)?(function|procedure) {name}\(.*?\nend;\n\n","",s,count=1,flags=re.S)
H={"SquadOf":lambda a:f"@Clubs^[{a[0]}].Squad","ReserveSquad":lambda a:f"@GameState^.SecondSquad[{a[0]}]","FixtureOf":lambda a:f"@Fixtures^[{a[0]}][{a[1]}]",
"ResultOf":lambda a:f"Results^[{a[0]}][{a[1]}]","MarkOf":lambda a:f"(Fixtures^[{a[0]}][{a[1]}].Venue shr 4)","AbilityAt":lambda a:f"Staff^[Clubs^[{a[0]}].Staff[{a[1]}]].Ability",
"DivisionOf":lambda a:f"Clubs^[{a[0]}].Division","IsGoalkeeper":lambda a:f"(Players^[{a[0]}].OwnPosition = 0)"}
for n in H: drop(n)
for n in ("MarkOf","AbilityAt","DivisionOf","IsGoalkeeper","ResultOf","SquadOf","ReserveSquad","FixtureOf"): s=macro(s,n,H[n])
s=re.sub(r"@((?:Clubs|GameState|Fixtures)\^[\w^\[\].,()+ -]*?\])\^",r"\1",s)
def deref(s):
    at=0
    while m:=re.compile(r"@(Clubs|GameState|Fixtures)\^").search(s,at):
        i=m.end()
        while i<len(s) and s[i] in "[.":
            if s[i]=="[":
                d=0
                for k in range(i,len(s)):
                    d+=(s[k]=="[")-(s[k]=="]")
                    if d==0: break
                i=k+1
            else: i=re.compile(r"\.\w+").match(s,i).end()
        if s[i:i+1]=="^": s=s[:m.start()]+s[m.start()+1:i]+s[i+1:]
        at=m.start()+1
    return s
s=deref(s)
s=macro(s,"SetKeyCode",lambda a:f"KeyCode := {a[0]}")
s=s.replace("procedure ShowWorkPage;\nbegin\n  VisiblePage^ := WorkPage^;\nend;\n\n","").replace("ShowWorkPage;","VisiblePage^ := WorkPage^;")
# string procedures back to functions
F={"NumberText":"NumberString","GetShortYear":"ShortYear","GetMoneyText":"MoneyText","GetCompetitionText":"CompetitionText","GetCupTitle":"CupTitle","GetBaseName":"BaseName","Surname":"PlayerName","PercentText":"PercentString","GetFormationText":"FormationText","GetUpperText":"UpperText","GetPaddedText":"PaddedText","GetCentredText":"CentredText","RepeatChar":"RepeatedChar","CopyText":"Copy"}
for g,f in F.items():
    s=re.sub(rf"procedure {g}\(var S: string(?:; )?(.*?)\);",lambda m:f"function {f}{'('+m[1]+')' if m[1] else ''}: String20;",s)
    def one(m,g=g,f=f):
        a,e=args(m.string,m.end()-1)
        return a,e
    at=0
    while m:=re.compile(rf"\b{g}\(").search(s,at):
        a,e=args(s,m.end()-1); call=f"{f}({', '.join(a[1:])})" if a[1:] else f
        new=f"{a[0]} := {call}"; tail=s[e:]
        # used once in the very next statement: put it there
        nx=re.match(r";\n( *)([^;]*?;)",tail,re.S)
        if nx and re.fullmatch(r"\w+",a[0]) and a[0]!="S" or (nx and a[0]=="S" and len(re.findall(r"\bS\b",nx[2]))==1 and ":=" not in nx[2]):
            if len(re.findall(rf"\b{a[0]}\b",nx[2]))==1 and not re.search(r"\b(if|for|while|else|begin)\b",nx[2]):
                body=re.sub(rf"\b{a[0]}\b",lambda _:call,nx[2]); s=s[:m.start()]+body+tail[nx.end():]; at=m.start(); continue
        s=s[:m.start()]+new+tail; at=m.start()+len(a[0])
s=re.sub(r"\bInsertText\((.*?), (\w+), \d+, (\w+)\)",r"Insert(\1, \2, \3)",s)
s=re.sub(r"\bStrLong\((.*?), 2, (\w+), \d+\)",r"Str(\1:2, \2)",s)
# casts
simple=re.compile(r"[\w.^\[\]@$]+")
for n in ("Word","Byte","ShortInt"): s=macro(s,n,lambda a:a[0] if simple.fullmatch(a[0]) or re.fullmatch(r"\w+\(.*\)",a[0]) else f"({a[0]})")
s=macro(s,"Integer",lambda a:a[0] if simple.fullmatch(a[0]) else f"({a[0]})")
# superfluous brackets around a whole argument or right side
def strip(s):
    at=0
    while m:=re.compile(r"(?:(?<=[(\[,] )|(?<=[(\[])|(?<=:= ))\(").search(s,at):
        try: a,e=args(s,m.end()-1)
        except TypeError: at=m.end(); continue
        if len(a)==1 and s[e] in ",)];": s=s[:m.end()-1]+a[0]+s[e:]; at=m.start()
        else: at=m.end()
    return s
s=strip(s)
# names of variables that a with would hide
T=records.game_types()
def fields(t):
    t={"PClub":"TClub"}.get(t,t); k=T.resolve(("name",t.lower()))
    return {f for f,_ in k[1]} if k[0]=="record" else set()
chunks=re.split(r"(?m)^(?=(?:procedure|function) )",s)
heads={}
for n,c in enumerate(chunks):
    ptr={}
    for m in re.finditer(r"^ +([\w, ]+): (\^T\w+|PClub);",c,re.M):
        for v in m[1].split(", "): ptr[v]=m[2].lstrip("^")
    hide=set().union(*[fields(t) for v,t in ptr.items() if re.search(rf"\b{v} := @",c)] or [set()])
    declared=set(re.findall(r"\w+",", ".join(re.findall(r"(?:^ +|\(|; |var )([\w, ]+):(?!=)",c,re.M))))
    ren=(hide&declared)-set(ptr)
    if ren:
        name=re.match(r"(?:procedure|function) (\w+)",c); 
        for v in ren: c=re.sub(rf"(?<![.\w^']){v}\b(?!\()",f"{v}No" if v in ("Club","Opponent","Week") else f"New{v}",c)
        heads[name[1]]=ren; chunks[n]=c
s="".join(chunks)
i=s.index("implementation"); h=s[:i]
for name,ren in heads.items():
    m=re.search(rf"(procedure|function) {name}\b.*?;\n",h)
    if m:
        t=m[0]
        for v in ren: t=re.sub(rf"\b{v}\b(?=[^:]*:|,)",f"{v}No" if v in ("Club","Opponent","Week") else f"New{v}",t)
        h=h[:m.start()]+t+h[m.end():]
s=h+s[i:]
# pointers to records -> with
lines=s.split("\n"); k=0
while k<len(lines):
    m=re.fullmatch(r"( *)(\w+) := @(.*);",lines[k])
    if m and len(m[1])>=2:
        ind,p,e=m[1],m[2],m[3]
        end=k+1
        while end<len(lines) and not re.match(rf"^ {{0,{len(ind)-2}}}\S",lines[end]) : end+=1
        body=lines[k+1:end]
        again=next((i for i,l in enumerate(body) if re.search(rf"\b{p} := ",l)),len(body)); rest=body[again:]; body=body[:again]
        if any(re.search(rf"\b{p}\^\.",l) for l in body) and not any(re.search(rf"\b{p}\b(?!\^\.)",l) for l in body):
            body=["  "+re.sub(rf"\b{p}\^\.","",l) for l in body]
            lines[k:end]=[f"{ind}with {e} do",f"{ind}begin",*body,f"{ind}end;",*rest]
    k+=1
s="\n".join(lines)
s=re.sub(r"procedure (\w+)\(([^)]*)const Name: string",r"procedure \1(\2Name: string",s)
s=s.replace("{ The original's","{ The original's")
s=s.replace("\ninterface\n","\n{$G+,S-,R-,I-,B-,V-}\ninterface\n",1).replace("Studio, Helpers;","Studio, Helpers, World, Screens;",1)
# routines in the order of the original
i=s.index("implementation"); head,body=s[:i],s[i:]
parts=re.split(r"\n(?=(?:\{[^}]*\}\n)*(?:procedure|function) )",body)
key=lambda p:(lambda m:int(m[1],16) if m else None)(re.search(r"^(?:\{ ----[^}]*\}\n+)*\{ ([0-9A-F]{4})\b",p.lstrip()))
first,rest=parts[0],parts[1:]
groups=[]
for part in rest:
    part=re.sub(r"\n*\{ ----[^}]*---- \}\n*$","\n",part)
    k_=key(part)
    if k_ is None and groups: groups[-1][1]+="\n"+part
    else: groups.append([k_ if k_ is not None else -1,part])
tail=""
if groups and re.search(r"\nend\.\s*$",groups[-1][1]): groups[-1][1]=re.sub(r"\n+end\.\s*$","\n",groups[-1][1]); tail="\nend."
groups.sort(key=lambda g:g[0])
s=head+first.rstrip()+"\n\n"+"\n\n".join(g[1].strip("\n") for g in groups)+"\n"+tail
print(s)
