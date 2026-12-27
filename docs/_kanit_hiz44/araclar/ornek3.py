# her örnek: üretilen koddaki en içteki satır + yaprak türü
import sys,subprocess,collections,re
S="/tmp/claude-0/s/759067349743/scratchpad/"; so=S+(__import__("os").environ.get("ORN_SO") or "olc_e.so")
sat=[h.split() for h in open(sys.argv[1])]; n=len(sat)
ad=[]; u=set()
for f in sat:
    r=[]
    for i,x in enumerate(f):
        m,o=x.rsplit("+",1)
        if m.endswith(".so") and m!="libc.so" and not m.startswith("lib"): r.append((i,int(o,16)-(1 if i else 0)))
        else: r.append((i,m))
    ad.append(r); u|={a[1] for a in r if isinstance(a[1],int)}
u=sorted(u)
out=subprocess.run(["addr2line","-e",so,"-f","-C","-i","-a"],input="\n".join(hex(x) for x in u),capture_output=True,text=True).stdout.splitlines()
z={}; c=None; i=0
while i<len(out):
    if out[i].startswith("0x"): c=int(out[i],16); z[c]=[]; i+=1; continue
    z[c].append((out[i].split("(")[0].replace("hiz::","").replace("godot::",""),out[i+1].split("/")[-1].split(" (")[0])); i+=2
src={}
def kaynak(d):
    f,l=d.split(":")
    if f not in src:
        try: src[f]=open(S+"uretim/"+f).read().split("\n")
        except OSError: src[f]=[]
    return src[f][int(l)-1].strip()[:int(sys.argv[3]) if len(sys.argv)>3 else 150] if src[f] and l.isdigit() else ""
sc=collections.Counter(); tur=collections.defaultdict(collections.Counter); yt=collections.Counter()
for r in ad:
    yap=None; yer=None
    for i,a in r:
        if not isinstance(a,int):
            if yap is None: yap="motor"
            continue
        for fn,d in z[a]:
            if d.startswith("uretilen_") : yer=(fn,d); break
            if yap in(None,"motor"): yap=("motor:" if yap else "yerel:")+fn
        if yer: break
    if yap is None: yap="yerel"
    if yer: sc[yer]+=1; tur[yer][yap]+=1; yt[yap]+=1
    else: yt["(dışarıda)"]+=1
N=int(sys.argv[2])
print("örnek",n)
for k,v in yt.most_common(30): print("  %5.1f%% %s"%(100*v/n,k[:120]))
print("-- satır")
for k,v in sc.most_common(N): print("  %5.2f%% %s %s  [%s]\n         %s"%(100*v/n,k[0],k[1].split(":")[-1],", ".join("%s %d"%(a[:40],b) for a,b in tur[k].most_common(3)),kaynak(k[1])))
