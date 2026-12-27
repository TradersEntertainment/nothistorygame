# islev.py ornek.txt : işlev başına kapsayan (kendisi+çağırdıkları) ve öz pay
import sys,subprocess,collections
S="/tmp/claude-0/s/759067349743/scratchpad/"; so=S+"olc_g.so"
sat=[h.split() for h in open(sys.argv[1])]
u=sorted({int(x.rsplit("+",1)[1],16)-(1 if i else 0) for f in sat for i,x in enumerate(f) if x.startswith("olc_g")})
o=subprocess.run(["addr2line","-e",so,"-f","-C","-i","-a"],input="\n".join(map(hex,u)),capture_output=True,text=True).stdout.splitlines()
z={};c=None;i=0
while i<len(o):
    if o[i].startswith("0x"): c=int(o[i],16); z[c]=[]; i+=1; continue
    z[c].append(o[i].split("(")[0].replace("hiz::","").replace("godot::","")); i+=2
kap=collections.Counter(); oz=collections.Counter(); n=len(sat)
for f in sat:
    g=[]; 
    for i,x in enumerate(f):
        if x.startswith("olc_g"):
            for a in z[int(x.rsplit("+",1)[1],16)-(1 if i else 0)]:
                if a.startswith("f_"): g.append(a)
    if g: oz[g[0]]+=1
    else: oz["(dışarıda)"]+=1
    for a in set(g): kap[a]+=1
print("örnek",n)
for a,k in kap.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 50): print("  %5.1f%% kapsayan  %5.1f%% öz  %s"%(100*k/n,100*oz[a]/n,a))
print("  dışarıda %.1f%%"%(100*oz["(dışarıda)"]/n))
