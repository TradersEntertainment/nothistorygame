import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np, koltuk as K
d=K.kur(sys.argv[1],aci=66,on=12)
im,tb=K.ciz(d,(1,0,.2),d['bas']['R_Upperarm']+[0.03,-.09,0],.2,N=500)
from collections import Counter
r=tb[418:462,318:352]; print(Counter(r.ravel().tolist()).most_common(8))
for t,_ in Counter(r.ravel().tolist()).most_common(6):
    if t<0: continue
    v=d['T'][t]; print(t,np.round(d['P'][v].mean(0),3),[d['ad'][d['J'][x][np.argmax(d['W'][x])]] for x in v], d['im'][(d['UV'][v].mean(0)[1]%1*d['im'].shape[0]).astype(int),(d['UV'][v].mean(0)[0]%1*d['im'].shape[1]).astype(int)])
