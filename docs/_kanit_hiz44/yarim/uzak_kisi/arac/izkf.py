import sys
U="/tmp/claude-0/s/759067349743/scratchpad/uzak/"
def oku(e):
    d={}
    for x in open(U+e+".txt"):
        if x.startswith("IZK "):
            q=dict(a.split("=",1) for a in x.split()[1:]); d[int(q["f"])]=q
    return d
A,B=oku(sys.argv[1]),oku(sys.argv[2]); n=0; s0=set()
for f in sorted(A):
    if f not in B or f<60: continue
    a,b=A[f],B[f]; fk=[k for k in a if a[k]!=b[k]]
    if set(fk)-s0 and n<40: print(f," ".join("%s:%s|%s"%(k,a[k],b[k]) for k in fk)); n+=1
    s0=s0|set(fk) if len(sys.argv)<4 else set(fk)
