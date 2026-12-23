import json,numpy as np
S='/tmp/claude-0/s/883452612122/scratchpad/koyis/'
o=json.load(open(S+'h.json'))
for a,d in o.items():
    N=d['N'];h=np.array(d['h']).reshape(N,N);R=d['R']
    ys,xs=np.mgrid[0:N,0:N]; X=xs*4-R; Y=ys*4-R
    # kıyı hücreleri: işaret değişimi
    k=np.zeros_like(h,bool); k[:,:-1]|=(h[:,:-1]>0)!=(h[:,1:]>0); k[:-1]|=(h[:-1]>0)!=(h[1:]>0)
    if not k.any(): print(a,'kıyı yok',h.min(),h.max()); continue
    px,py=X[k],Y[k]; dd=np.hypot(px,py); i=dd.argmin(); ox,oy=px[i],py[i]
    m=np.hypot(px-ox,py-oy)<70; P=np.stack([px[m],py[m]],1).astype(float); P-=P.mean(0)
    u=np.linalg.svd(P,full_matrices=False)[2][0]; v=np.array([-u[1],u[0]])
    j=lambda p:h[int(np.clip(round((p[1]+R)/4),0,N-1)),int(np.clip(round((p[0]+R)/4),0,N-1))]
    if j((ox+v[0]*30,oy+v[1]*30))<j((ox-v[0]*30,oy-v[1]*30)): v=-v
    u=np.array([v[1],-v[0]])  # u: denize bakınca sağ... (sağ el)
    pro=[round(float(j((ox+v[0]*s,oy+v[1]*s))),1) for s in range(0,130,10)]
    print(a,'c',[round(x,1) for x in d['c']],'kiyi_uzak',round(dd[i]),'O',(round(d['c'][0]+ox,1),round(d['c'][1]+oy,1)),'V',np.round(v,3).tolist(),'profil10m',pro)
