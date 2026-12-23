import re,math,json
src=open('/home/user/nothistorygame/scripts/world/ist/geo.gd').read()
def poly(n):
    m=re.search(r'static var '+n+r' := PackedVector2Array\(\[(.*?)\]\)',src,re.S)
    return [tuple(map(float,x)) for x in re.findall(r'Vector2\(([-\d.]+),\s*([-\d.]+)\)',m.group(1))]
P={k:poly(k) for k in ['R_YARIMADA','R_KARA','R_MARMARA','R_HALIC','R_MESE','R_MESE_K','R_MESE_G','R_LYKOS']}
blk=re.search(r'const MAH_AD := \[(.*?)\n\]',src,re.S).group(1)
AD=[(a,float(x),float(y)) for a,x,y in re.findall(r'\["([^"]+)", Vector2\(([-\d.]+),\s*([-\d.]+)\)\]',blk)]
blk=re.search(r'const MAH_OZEL := \[(.*?)\n\]',src,re.S).group(1)
OZ=[(a,float(x),float(y),float(r),t) for a,x,y,r,t in re.findall(r'\["([^"]+)", Vector2\(([-\d.]+),\s*([-\d.]+)\),\s*([\d.]+),\s*"(\w+)"',blk)]
S=.35
def s64(v):
    v&=(1<<64)-1
    return v-(1<<64) if v>>63 else v
def H(i,j):
    h=s64(s64(i*73856093)^s64(j*19349663)^0x5bd1e995)
    h=s64((h^(h>>13))*1274126177)
    h=h^(h>>16)
    return (h&0xffff)/65535.
def uz(p,c):
    b=1e18
    for i in range(len(c)-1):
        ax,ay=c[i];bx,by=c[i+1];dx,dy=bx-ax,by-ay;L=dx*dx+dy*dy
        t=0 if L==0 else max(0,min(1,((p[0]-ax)*dx+(p[1]-ay)*dy)/L))
        b=min(b,(p[0]-ax-t*dx)**2+(p[1]-ay-t*dy)**2)
    return math.sqrt(b)
def ic(p,c):
    r=False;j=len(c)-1
    for i in range(len(c)):
        if (c[i][1]>p[1])!=(c[j][1]>p[1]) and p[0]<(c[j][0]-c[i][0])*(p[1]-c[i][1])/(c[j][1]-c[i][1])+c[i][0]: r=not r
        j=i
    return r
def ad(r): return min(AD,key=lambda m:(r[0]-m[1])**2+(r[1]-m[2])**2)[0]
def ada(r,dm,dk):
    if dm<140: return None
    ci,cj=math.floor(r[0]/420),math.floor(r[1]/420); ly=uz(r,P['R_LYKOS'])
    for dj in(-1,0,1):
        for di in(-1,0,1):
            hx,hz=ci+di,cj+dj; hs=H(hx,hz)
            mx=(hx+.5+(H(hx+71,hz-13)-.5)*.4)*420; mz=(hz+.5+(H(hx-29,hz+57)-.5)*.4)*420
            ba=max(0,min(1,(-mx-1500)/3000))
            if hs>.1+.32*ba+(.25 if ly<300 else 0): continue
            rad=75+50*H(hx+5,hz+9); a=H(hx+3,hz+3)*math.pi
            qx,qy=r[0]-mx,r[1]-mz
            qx,qy=qx*math.cos(a)-qy*math.sin(a),qx*math.sin(a)+qy*math.cos(a)
            if math.hypot(qx/rad,qy/(rad*.75))>1: continue
            t=H(hx*3+1,hz*7+2)
            if ly<300: return("Lykos bostanları","bostan",.12)
            for lim,s,u in((.3," bostanı","bostan"),(.5," bağı","bostan"),(.68," meyve bahçesi","bostan"),(.84," harabeleri","harabe"),(9," manastırı","seyrek")):
                if t<lim: return(ad(r)+s,u,.12)
    return None
def mah(r):
    for a,x,y,R,t in OZ:
        if math.hypot(r[0]-x,r[1]-y)<R: return(a,t,0)
    dk,dm=uz(r,P['R_KARA']),min(uz(r,P[k]) for k in('R_MESE','R_MESE_K','R_MESE_G'))
    dh=uz(r,P['R_HALIC']);dma=uz(r,P['R_MARMARA'])
    if dm<70: return("Mese çarşısı","carsi",.95)
    if dh<110 and r[0]>-3100: return(ad(r),"liman",.9)
    if dk<110: return("sur dibi ("+ad(r)+")","sur_dibi",.75)
    if dma<70: return("deniz suru dibi ("+ad(r)+")","sur_dibi",.7)
    a=ada(r,dm,dk)
    if a: return a
    y=max(.6,min(.92,.92-max(math.hypot(*r)-900,0)/6500))
    if dh<300: y=max(y,.85)
    if math.hypot(*r)<650: return("Ayasofya çevresi","sik",.88)
    return(ad(r),"sik",y)
if __name__=='__main__':
    print('HALIC',[tuple(map(round,p)) for p in P['R_HALIC']])
    print('len',sum(math.dist(P['R_HALIC'][i],P['R_HALIC'][i+1]) for i in range(len(P['R_HALIC'])-1)))
    acc={};st=20
    for e in range(-3720,560,st):
        for n in range(600,3700,st):
            if n<-0.35*e*0 : continue
            p=(e,n)
            if not ic(p,P['R_YARIMADA']): continue
            if n<700 and e<-700: continue
            a,t,y=mah(p); k=(a,t)
            d=acc.setdefault(k,[0,1e9,-1e9,1e9,-1e9,0,0,0]);d[0]+=1
            d[1]=min(d[1],e);d[2]=max(d[2],e);d[3]=min(d[3],n);d[4]=max(d[4],n);d[5]+=e;d[6]+=n;d[7]+=y
    for k,d in sorted(acc.items(),key=lambda x:-x[1][0]):
        c=d[0]; me,mn=d[5]/c,d[6]/c
        print(f"{k[0]} [{k[1]}] {c*st*st/1e4:.1f} ha gercek; {c*st*st/1e4*S*S:.2f} ha dunya; e {d[1]}..{d[2]} n {d[3]}..{d[4]}; orta ({me:.0f},{mn:.0f}) dunya ({me*S:.0f},{-mn*S:.0f}); yog {d[7]/c:.2f}")
