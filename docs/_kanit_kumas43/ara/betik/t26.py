import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np
S='/tmp/claude-0/s/986356826775/scratchpad'
for x in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz2',x); V0,n,isa,snf,renk=olc.hazirla(m); u,e,dk,dc=m._dbg; o=m.orta0
    Y=m.yogun(); ay=Y[:,[i for i,q in enumerate(m.kemik) if 'Foot' in q or 'Toe' in q]].sum(1)[m.F].mean(1)
    for ad,q in (('mesafe',np.nonzero(u)[0]),('esi',e)):
        q=q[(m.gor0[q]>60)&(o[q,1]<.14)]; print(x,ad,len(q))
        for t in q[np.argsort(-m.gor0[q])][:14]: print('   ',t,o[t].round(2),n[t].round(1),renk[t].round(0),'dk %.1f dc %.1f ayak %.2f gor %d'%(dk[t],dc[t],ay[t],m.gor0[t]))
