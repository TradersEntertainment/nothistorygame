import sys,subprocess,collections,re
S="/tmp/claude-0/s/759067349743/scratchpad/"; so=S+"olc_g.so"
c=collections.Counter(); n=0; top=0
for d in sys.argv[2:]:
    for h in open(d):
        n+=1; f=h.split()
        if f and f[0].startswith("olc_g"): c[int(f[0].rsplit("+",1)[1],16)]+=1
u=list(c)
o=subprocess.run(["addr2line","-e",so,"-f","-C","-i","-a"],input="\n".join(map(hex,u)),capture_output=True,text=True).stdout.splitlines()
z={};k=None;i=0
while i<len(o):
    if o[i].startswith("0x"): k=int(o[i],16); z[k]=[]; i+=1; continue
    z[k].append((o[i],o[i+1])); i+=2
dos={}
s=collections.Counter(); ara=collections.Counter()
for a,m in c.items():
    if not re.search(sys.argv[1],z[a][0][0]): continue
    top+=m
    for q,(ad,yer) in enumerate(z[a]):
        if "uretilen" in yer:
            p,l=yer.split(":")[:2]
            p=S+"uretim_g/"+p.split("/")[-1]
            if p not in dos: dos[p]=open(p).read().splitlines()
            s[(p.split("/")[-1]+":"+l, dos[p][int(l.split()[0])-1].strip()[:230])]+=m; ara[z[a][q-1][0].replace("hiz::","").replace("godot::","")[:70] if q else "-"]+=m; break
print("örnek",n,"eşleşen",top)
for a,m in ara.most_common(12): print("  %3d %s"%(m,a))
for a,m in s.most_common(int(24)): print("%3d %s\n      %s"%(m,a[0],a[1]))
