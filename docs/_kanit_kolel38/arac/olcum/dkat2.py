import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat import *
# dkat2.py <cikti> <bend> <ad:yan>... -- <dz>...
i=sys.argv.index('--'); cik,bend=sys.argv[1],float(sys.argv[2]); ims=[]
for av in sys.argv[3:i]:
    ad,yan=av.split(':')
    for dz in sys.argv[i+1:]:
        m=D(S+dz,ad); o=K(m,yan+'_'); W=(o.U,o.A,o.F); top=o.U+o.A+o.F; ims.append(goruntu(o,[W],bend))
        Q=o.poz(*W,bend); q=(top>.9)&(np.abs(o.s)<.6); F=m.F[q[m.F].all(1)]; l,l0,E=ger(o,Q,F); cc=o.c[E].mean(1)
        print('%-14s %s %s hepsi p97 %.2f dis p97 %.2f p99 %.2f yan p97 %.2f r90 %.2f ucgen %d'%(ad,yan,dz,np.percentile(l,97),np.percentile(l[cc<-.3],97),np.percentile(l[cc<-.3],99),np.percentile(l[abs(cc)<.3],97),np.percentile(o.rl[q]/o.b,90),len(m.F)))
o=Image.new('RGB',(ims[0].width,sum(i.height for i in ims))); y=0
for i in ims: o.paste(i,(0,y)); y+=i.height
o.save(S+cik)
