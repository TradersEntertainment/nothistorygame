import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import kumas43 as K, numpy as np
o=K.puan; 
import builtins
eski=K.dur_ceza
def dc(m,A,e,r,p,t):
    q=p['puan']; eski(m,A,e,r,p,t); print('   ',m.ad,'puan %.3f -> %.3f'%(q,p['puan']),'dur_fark %.2f ic_sira %.2f geri %.2f del_ort %.2f del_en %.2f yama %.2f kesik %.2f kalk %.3f'%tuple(p[k] for k in('dur_fark','ic_sira','geri','del_ort','del_en','yama','kesik','kalk')),flush=True)
K.dur_ceza=dc
for a in sys.argv[2:]: print(K.isaret_sec('/tmp/claude-0/s/986356826775/scratchpad/poz2','/tmp/claude-0/s/986356826775/scratchpad/'+sys.argv[1],a)[:300])
