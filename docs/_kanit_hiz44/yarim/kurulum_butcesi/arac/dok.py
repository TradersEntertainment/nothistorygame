import re,sys
K="/tmp/claude-0/s/759067349743/scratchpad/kur/"
t=open(K+sys.argv[1]).read().split("== kare ")[1:]
mn=int(sys.argv[2]); N=int(sys.argv[3]); M=int(sys.argv[4])
r=[]
for b in t:
    no=int(b.split(":")[0]); ms=float(b.split(":")[1].split("ms")[0])
    if no<mn: continue
    s=[]
    for x in b.split("\n"):
        m=re.match(r"   toplam\s+([\d.]+)\s+kendi\s+([\d.]+)\s+x(\d+)\s+(.*)",x)
        if m: s.append("%s %s/%s x%s"%(m.group(4).split("::")[-1].replace("Ist",""),m.group(1),m.group(2),m.group(3)))
    r.append((no,ms,s[:M]))
for x in sorted(r,key=lambda x:-x[1])[:N]: print(x[0],x[1],"; ".join(x[2]))
