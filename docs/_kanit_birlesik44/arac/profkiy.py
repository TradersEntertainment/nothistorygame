import re,sys
def oku(f):
    d={}
    for l in open(f,errors='ignore'):
        m=re.match(r'\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+(\S+)$',l)
        if m:
            ad=re.sub(r'::\d+::','::',m[5]); a=d.setdefault(ad,[0,0,0]); a[0]+=float(m[1]); a[1]+=float(m[2]); a[2]+=float(m[4])
    return d
a,b=oku(sys.argv[1]),oku(sys.argv[2])
print('toplam kendi ms/kare', round(sum(x[0] for x in a.values()),3), round(sum(x[0] for x in b.values()),3))
r=sorted(set(a)|set(b),key=lambda k:-(b.get(k,[0,0,0])[0]-a.get(k,[0,0,0])[0]))
for k in r[:int(sys.argv[3])]+r[-8:]:
    x,y=a.get(k,[0,0,0]),b.get(k,[0,0,0]); print('%+.3f  %.3f>%.3f  cagri %.0f>%.0f  %s'%(y[0]-x[0],x[0],y[0],x[2],y[2],k))
