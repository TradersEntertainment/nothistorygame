import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
from dkat3 import *
for ad in sys.argv[1:]:
    m=D(S+'ag4e',ad)
    for y in ('L_','R_'):
        o=K(m,y); top=o.U+o.A+o.F; y2=np.cross(o.ek,o.on); q=(top>.6)&(o.rl<.8*o.b); L=[]
        for s0 in np.arange(-.5,.65,.1):
            i=q&(np.abs(o.s-s0)<.05)
            if i.sum()<4: L.append('   -   '); continue
            a=o.r[i]@o.on/o.b; b=o.r[i]@y2/o.b; L.append('%.2f/%.2f'%((np.percentile(a,96)-np.percentile(a,4))/2,(np.percentile(b,96)-np.percentile(b,4))/2))
        print('%-14s %s '%(ad,y),' '.join(L))
