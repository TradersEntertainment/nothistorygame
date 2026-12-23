import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat3 import *
import glob,os
def bul(o):
    top=o.U+o.A+o.F; q=(top>.6)&(np.abs(o.s)<.7)&(o.rl<.8*o.b); F=o.m.F[q[o.m.F].all(1)]
    if len(F)<20: return []
    y=np.cross(o.ek,o.on); i=q&(np.abs(o.s)<.35); x_=np.sort(o.r[i]@o.on); y_=np.sort(o.r[i]@y); j=int(len(x_)*.04); r=o.r-(o.on*(x_[j]+x_[-1-j])/2+y*(y_[j]+y_[-1-j])/2)
    d=o.d; N=np.cross(d[F[:,1]]-d[F[:,0]],d[F[:,2]]-d[F[:,0]]); al=np.linalg.norm(N,axis=1); N=-N/(al[:,None]+1e-12); st=N@o.ek
    rc=r[F].mean(1); a=np.arctan2(rc@y,rc@o.on); b=((a+np.pi)/(2*np.pi)*12).astype(int)%12; s=o.s[F].mean(1); rl=np.linalg.norm(r,axis=1)/o.b; dr=rl[F].max(1)-rl[F].min(1)
    out=[]
    for s0 in np.arange(-.1,.6,.05):
        w=(np.abs(s-s0)<.09)&(st>.6); 
        t=[dr[w&(b==k)].max() if (w&(b==k)).any() else 0 for k in range(12)]
        out.append((sum(x>.03 for x in t),round(float(np.mean(t)),3),round(s0,2)))
    return max(out)
if __name__=='__main__':
    R=[]
    for ad in sys.argv[1:] or sorted(os.path.basename(f)[:-4] for f in glob.glob(S+'ag4e/*.bin')):
        m=D(S+'ag4e',ad)
        for y in ('L_','R_'):
            r=bul(K(m,y)); 
            if r: R.append((r,ad,y))
    R.sort(reverse=True)
    for r in R[:70]: print(r[1],r[2],r[0])
