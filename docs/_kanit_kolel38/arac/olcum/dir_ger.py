import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np
from omuz_oyun import D
from omuz_olc import rot
S='/tmp/claude-0/s/752809200498/scratchpad/'
def axq(ax,t):
    K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def olc(m,y,bend=95):
    f=m.pos[y+'Forearm'];u=m.pos[y+'Upperarm'];h=m.pos[y+'Hand'];b=np.linalg.norm(h-f); ek=(f-u)/np.linalg.norm(f-u)+(h-f)/b; ek/=np.linalg.norm(ek)
    d=m.P-f; s=d@ek/b; G=lambda nm: sum((m.W[:,m.k[y+x]] for x in nm if y+x in m.k)); U=G(['Upperarm','UpperarmTwist01','UpperarmTwist02']); A=G(['ForearmDirsek']); F_=G(['Forearm','ForearmTwist01','ForearmTwist02'])
    on=m.on-(m.on@ek)*ek; on/=np.linalg.norm(on); ax=np.cross(ek,on); ax/=np.linalg.norm(ax); t=np.radians(bend); RF=axq(ax,t); RA=axq(ax,t/2); kay=(1/np.cos(t/2)-1)*.24*.8*b*(-(on*np.cos(t/2)-ek*np.sin(t/2)))
    w=U+A+F_; q=(w>.9)&(np.abs(s)<.6); P=U[:,None]*d+A[:,None]*(d@RA.T+kay)+F_[:,None]*(d@RF.T)
    F=m.F[q[m.F].all(1)]; E=np.unique(np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]),1),axis=0); l0=np.linalg.norm(m.P[E[:,0]]-m.P[E[:,1]],axis=1); E=E[l0>.02*b]; l0=l0[l0>.02*b]; l=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)/l0
    r=np.linalg.norm(d-np.outer(s,ek)*b,axis=1)[q]/b
    return np.average(np.maximum(l-1.3,0),weights=l0),np.percentile(l,97),np.percentile(r,90)
if __name__=='__main__':
    R=[]
    for ad in sys.argv[2:] or [l.strip() for l in open(S+'adlar.txt')]:
        m=D(S+sys.argv[1],ad); a=[olc(m,y) for y in ('L_','R_')]; R.append((max(x[1] for x in a),max(x[0] for x in a),max(x[2] for x in a),ad))
    R.sort(reverse=True)
    for r in R[:24]: print('%-22s p97=%.2f ort=%.3f r90=%.2f'%(r[3],r[0],r[1],r[2]))
    print('ortanca p97',np.median([r[0] for r in R]))
