import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat import *
def orta(o):
    top=o.U+o.A+o.F; q=(top>.6)&(np.abs(o.s)<.35)&(o.rl<.8*o.b); y=np.cross(o.ek,o.on); x_=np.sort(o.r[q]@o.on); y_=np.sort(o.r[q]@y); j=int(len(x_)*.04)
    r=o.r-(o.on*(x_[j]+x_[-1-j])/2+y*(y_[j]+y_[-1-j])/2); return (r@o.on)/np.maximum(np.linalg.norm(r,axis=1),1e-9)
def ag(o,c,ic,yn,ds,a,b):
    top=o.U+o.A+o.F; w=np.where(c>a,yn+(ic-yn)*sm(a,b,c),yn+(ds-yn)*sm(0,1,-c)); g=1-np.clip((np.abs(o.s)-.4)/.1,0,1)
    hu=(1-sm(-1,0,o.s/w))*top; hf=sm(0,1,o.s/w)*top; bb=(np.abs(o.s)<.5)&(top>.6)&(o.rl<.8*o.b); L=lambda x,y:np.where(bb,x+(y-x)*g,x)
    F=np.where(np.abs(o.s)<.5,1,1)
    # bölge dışındaki asıl pay: üst/ön
    U0=np.where(o.s<0,top,0);F0=np.where(o.s>=0,top,0)
    U=np.where(bb,U0+(hu-U0)*g,o.U);Fo=np.where(bb,F0+(hf-F0)*g,o.F); return U,np.where(bb,np.maximum(top-U-Fo,0),o.A),Fo
if __name__=='__main__':
    for ad in ('nihat2','isidoros','tolga_pijama','biz_kadin','osmanli_isci','asker_yeniceri','theodoros'):
        m=D(S+'ag3',ad); o=K(m,'R_'); c=orta(o); top=o.U+o.A+o.F
        for p in ((.05,.24,.5,0,.7),(.05,.32,.5,.15,.8),(.05,.4,.5,.2,.85),(.05,.4,.5,.4,.95),(.05,.5,.5,.3,.95)):
            W=ag(o,c,*p); Q=o.poz(*W,95); q=(top>.9)&(np.abs(o.s)<.6); F=m.F[q[m.F].all(1)]; l,l0,E=ger(o,Q,F); cc=c[E].mean(1)
            print('%-14s %s p97 %.2f p99 %.2f  dis %.2f yan %.2f ic %.2f'%(ad,p,np.percentile(l,97),np.percentile(l,99),np.percentile(l[cc<-.3],97),np.percentile(l[abs(cc)<.3],97),np.percentile(l[cc>.3],97)))
