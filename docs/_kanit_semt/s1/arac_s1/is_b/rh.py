import io,contextlib
src=open('romanos.py').read().split('YAPI=[];ESYA=[]')[0]
exec(src);KON.clear()
KON.append((2.67,-4.2,3.2))
print('sutun lx 12..-30 (sol=sur), satir lz')
for lz in range(-64,46,2):
    s=''
    for lx in range(12,-32,-2):
        o=oc(lx,lz)
        c=str(o)
        if o in(0,3):
            c='.' if sb(lx,lz,2.3) else ('o' if sb(lx,lz,1.5) else ':')
            if not disi(lx,lz,2.7):c='#'
        s+=c
    print('%4d %s'%(lz,s))
