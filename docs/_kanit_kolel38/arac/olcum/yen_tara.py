import sys; sys.argv=['x','0','0']
import numpy as np, itertools
exec(open('/tmp/claude-0/s/752809200498/scratchpad/yen_dene.py').read().split("if __name__=='__main__'")[0])
def ray(O,Dv,P,F):
    a,b,c=P[F[:,0]],P[F[:,1]],P[F[:,2]]; e1,e2=b-a,c-a; out=np.zeros(len(O),bool)
    for i in range(len(O)):
        p=np.cross(Dv[i],e2); det=(e1*p).sum(1); ok=np.abs(det)>1e-14; iv=np.where(ok,1/np.where(ok,det,1),0); t0=O[i]-a; u=(t0*p).sum(1)*iv; q=np.cross(t0,e1); v=(Dv[i]*q).sum(1)*iv; t=(e2*q).sum(1)*iv
        out[i]=(ok&(u>=0)&(v>=0)&(u+v<=1)&(t>0)).any()
    return out
def ag(z,o,c,p):
    # p: gu0,gu1 (ust kol cikis araligi), a: arka ust payi, f: on kol payi on yuzde / arkada, c0,c1
    gu0,gu1,ua,ff,fb,c0,c1=p; s=o['s']; F=ss(c0,c1,c); hs=ss(gu0,gu1,s); hf=ss(0,.25,s)
    f=hf*(fb+(ff-fb)*F); u=(1-hs)+hs*(1-F)*ua; u=np.minimum(u,1-f); return u,1-u-f,f
def olc(y,ps,bends=(60,90,115)):
    o=kur(y,0,None); f=o['f']; d=m.P-f; s=o['s']; rv=d-np.outer(s,o['ek'])*o['b']; c=rv@o['on']/np.maximum(np.linalg.norm(rv,axis=1),1e-9); r=np.linalg.norm(rv,axis=1)/o['b']
    D_=o['dis']; top=o['U']+o['Ar']+o['Fo']; FD=m.F[D_[m.F].all(1)]; E=np.unique(np.sort(np.vstack([FD[:,[0,1]],FD[:,[1,2]],FD[:,[2,0]]]),1),axis=0); E=E[(s[E].min(1)>-.75)]; l0=np.linalg.norm(m.P[E[:,0]]-m.P[E[:,1]],axis=1); E=E[l0>.01*o['b']]; l0=np.linalg.norm(m.P[E[:,0]]-m.P[E[:,1]],axis=1)
    iv=np.where(o['ic']&(s<.36))[0]; R=[]
    for p in ps:
        z=dict(o)
        if p is not None:
            u,a,fo=ag(z,o,c,p); 
            for K,v in (('U',u),('Ar',a),('Fo',fo)): X=o[K].copy(); X[D_]=(v*top)[D_]; z[K]=X
        st=[];dl=[]
        for b in bends:
            P,dk=poz(z,b); l=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)/l0; st.append((np.average(np.maximum(l-1.3,0),weights=l0),np.percentile(l,97)))
            ax=np.cross(o['ek'],o['on']); ax/=np.linalg.norm(ax); dis=m.sol if y=='L_' else -m.sol; Ru=rot(f-o['u'],-m.up+.15*dis+.05*m.on); ekf=Ru@axq(ax,np.radians(b))@o['ek']
            V=P[iv]-dk; rad=V-np.outer(V@ekf,ekf); rad/=np.linalg.norm(rad,axis=1)[:,None]+1e-9; dl.append(1-ray(P[iv]+rad*1e-4,rad,P,FD).mean())
        R.append((np.mean([q[0] for q in st]),max(q[1] for q in st),np.mean(dl),max(dl)))
    return R
if 1:
    izg=[None]+[(g0,g1,ua,ff,fb,c0,c1) for g0,g1 in ((-.22,0),(-.6,.1),(-.45,.3)) for ua in (0,.4,.8,1) for ff in (.5,.8,1) for fb in (0,.3,.6,1) for c0,c1 in ((-.3,.9),(-.8,.6)) if fb<=ff]
    for y in ('L_','R_'):
        R=olc(y,izg); print(y,'simdi',np.round(R[0],2)); sk=[r[0]*2+r[2]*1.5+r[3]*.5+max(r[1]-2,0)*.2 for r in R]
        for i in np.argsort(sk)[:8]: print('  ',izg[i],np.round(R[i],2),round(sk[i],2))
