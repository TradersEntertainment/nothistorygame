import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat import *
dz,ad,yan=sys.argv[1:4]; bend=float(sys.argv[4]) if len(sys.argv)>4 else 95
m=D(S+dz,ad); o=K(m,yan); top=o.U+o.A+o.F
def yeni(ic=.06,yanl=.24,dis=.5):
    c=o.c; w=np.where(c>0,yanl+(ic-yanl)*sm(0.0,.75,c),yanl+(dis-yanl)*sm(0,1,-c)); g=1-np.clip((np.abs(o.s)-.4)/.1,0,1); g=1.0
    hu=(1-sm(0,1,(o.s+w)/w))*top; hf=sm(0,1,o.s/w)*top
    b=(np.abs(o.s)<.62)&(top>.6)
    U=np.where(b,hu,o.U);F=np.where(b,hf,o.F); return U,np.where(b,np.maximum(top-hu-hf,0),o.A),F
W=[(o.U,o.A,o.F),yeni()]
goruntu(o,W,bend).save(S+'dkat_%s.png'%ad)
for w in W:
    Q=o.poz(*w,bend); q=(top>.9)&(np.abs(o.s)<.6); F=m.F[q[m.F].all(1)]; l,l0,E=ger(o,Q,F); cc=o.c[E].mean(1)
    print(ad,'hepsi p97 %.2f  dis p97 %.2f p99 %.2f  yan p97 %.2f  r90 %.2f'%(np.percentile(l,97),np.percentile(l[cc<-.3],97),np.percentile(l[cc<-.3],99),np.percentile(l[abs(cc)<.3],97),np.percentile(o.rl[q]/o.b,90)))
