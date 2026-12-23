import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat3 import *
def ag2(o,c,ic,yn,ds,a,b,duz=.6,bolge=.5):
    top=o.U+o.A+o.F; w=np.where(c>a,yn+(ic-yn)*sm(a,b,c),yn+(ds-yn)*sm(0,1,a-c)); bb=(np.abs(o.s)<max(bolge,ds))&(top>.6)&(o.rl<.8*o.b)
    x=np.clip((o.s/w+1)/2,0,1); t=x*duz+(1-duz)*x*x*(3-2*x); hu=1-np.clip(2*t,0,1); hf=np.clip(2*t-1,0,1)
    U=np.where(bb,hu*top,o.U);F=np.where(bb,hf*top,o.F); return U,np.where(bb,np.maximum(top-U-F,0),o.A),F
if __name__=='__main__':
    ims=[]
    for av in sys.argv[2:]:
        ad,yn=av.split(':'); m=D(S+'ag3',ad); o=K(m,yn+'_'); c=orta(o); top=o.U+o.A+o.F
        for p in ((.05,.32,.5,.15,.8,0),(.05,.4,.5,.25,.85,.6),(.05,.45,.6,.25,.85,.7)):
            W=ag2(o,c,*p); Q=o.poz(*W,95); q=(top>.9)&(np.abs(o.s)<.65); F=m.F[q[m.F].all(1)]; l,l0,E=ger(o,Q,F); cc=c[E].mean(1)
            print('%-14s %s p97 %.2f p99 %.2f  dis %.2f yan %.2f ic %.2f'%(ad,p,np.percentile(l,97),np.percentile(l,99),np.percentile(l[cc<-.3],97),np.percentile(l[abs(cc)<.3],97),np.percentile(l[cc>.3],97)))
        ims.append(goruntu(o,[W],95)); ims.append(goruntu(o,[W],50))
    im=Image.new('RGB',(ims[0].width,sum(i.height for i in ims))); y=0
    for i in ims: im.paste(i,(0,y)); y+=i.height
    im.save(S+sys.argv[1])
