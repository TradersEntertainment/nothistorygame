import sys
a0,a1=int(sys.argv[1]),int(sys.argv[2])
for p in sys.argv[3:]:
    r=[]
    for l in open("/tmp/claude-0/s/759067349743/scratchpad/kur/%s.csv"%p):
        x=l.split(";")
        if len(x)>=11: r.append((int(x[0]),float(x[2]),float(x[6]),int(x[7])))
    g=[x for x in r if a0<=x[0]<=a1]
    s=sorted(x[1] for x in g); q=lambda y:s[min(len(s)-1,int(len(s)*y))]
    son=max([x[0] for x in g if x[3]!=0] or [0])
    print("%-14s kare %d-%d ort %.1f p50 %.1f p95 %.1f enk %.1f | >50ms %d >100ms %d >150ms %d | toplam %.1f sn | düğüm değişen son kare %d"%(p,a0,a1,sum(s)/len(s),q(.5),q(.95),s[-1],sum(x>50 for x in s),sum(x>100 for x in s),sum(x>150 for x in s),sum(s)/1000,son))
    print("    en kötü:", " ".join("%d:%.0f"%(x[0],x[1]) for x in sorted(g,key=lambda x:-x[1])[:10]))
