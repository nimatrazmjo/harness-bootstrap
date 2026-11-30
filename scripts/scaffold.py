#!/usr/bin/env python3
# Usage: python3 -I scripts/scaffold.py <bootstrap> <dest>
# The bootstrap's "How to use" rules, mechanized for the e2e (F003 evidence; F004 wraps it
# in scripts/e2e.sh): create each FILE block; skip existing; append pointer to existing root entry files; skip malformed
import sys,os
src,dest=sys.argv[1],sys.argv[2]; L=open(src).read().split("\n")
roots={"AGENTS.md","CLAUDE.md","GEMINI.md",".github/copilot-instructions.md",".cursor/rules/harness.mdc",".windsurf/rules/harness.md"}
c=sk=ap=0; bad=[]; i=0
while i<len(L):
    if L[i].startswith("FILE: "):
        p=L[i][6:].strip()
        if i+1>=len(L) or L[i+1]!="<<<BEGIN": bad.append(p); i+=1; continue
        try: j=L.index("END>>>",i+2)
        except ValueError: bad.append(p); break
        nxt=[k for k in range(i+2,j) if L[k].startswith("FILE: ")]
        if nxt: bad.append(p); i=nxt[0]; continue
        body="\n".join(L[i+2:j]); f=os.path.join(dest,p)
        os.makedirs(os.path.dirname(f),exist_ok=True)
        if os.path.exists(f):
            old=open(f).read()
            if p in roots and ".harness/AGENTS.md" not in old: open(f,"a").write("\n\n"+body); ap+=1
            else: sk+=1
        else: open(f,"w").write(body); c+=1
        i=j+1
    else: i+=1
print(f"created {c} skipped {sk} appended {ap} malformed {bad}")
