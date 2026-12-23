import re,collections,sys
import os; S=os.environ["S"]+"/"
# canlı (akan) düğümler: insan, gemi yaylanması, kara surunun kamera uzaklığına göre akan dilimi
CANLI=re.compile(r"EskiSur|Skeleton|Baked|Spear|SubViewport|HayvanModel|GDeri")
def oku(p):
    c=collections.Counter()
    for l in open(p):
        l=re.sub(r"@(\w+?)@\d+",r"@\1",l.rstrip("\n"))
        if not CANLI.search(l): c[l]+=1
    return c
for g in sys.argv[1:]:
    a=oku(S+"dokum/%s.txt"%g); b=oku(S+"y2/kapali/%s.txt"%g); x=a-b; y=b-a
    print("KIYAS %s eski=%d yeni=%d yalniz_eski=%d yalniz_yeni=%d"%(g,sum(a.values()),sum(b.values()),sum(x.values()),sum(y.values())))
    for i,l in enumerate(list(x)[:5]): print("  -",l[:150])
    for i,l in enumerate(list(y)[:5]): print("  +",l[:150])
