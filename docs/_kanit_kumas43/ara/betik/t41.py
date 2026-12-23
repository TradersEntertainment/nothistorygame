import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, inspect
S='/tmp/claude-0/s/986356826775/scratchpad'
# hazirla içindeki ara diziler: kaynağı 'm._ara' ile yakala
src=inspect.getsource(olc.hazirla).replace("    uzuv = _cogunluk(V0, F, aday & tek","    m._ara = (aday, tek, t1, en, al, n)\n    uzuv = _cogunluk(V0, F, aday & tek",1)
exec(src,olc.__dict__)
ad=[q.strip() for q in open(S+'/sira8.txt')]; k,n=map(int,sys.argv[1].split('/'))
for x in ad[k::n]:
    m=olc.yukle(S+'/poz2',x); olc.hazirla(m); aday,tek,t1,en,al,nn=m._ara
    yk=m.kem_yer["L_Calf"][1]*m.olcek; yu=m.kem_yer["L_Thigh"][1]*m.olcek; y=m.orta0[:,1]
    q=m.kumas&~m.gizli&(y>yk*.55)&(y<yk+.6*(yu-yk)); s=q&aday&tek&(t1<.34)&(en<.22)
    # iki bacağın ayrı boruları: sağ sol alan dengesi
    z=m.orta0[:,2]-(m.kem_yer["L_Thigh"][2]+m.kem_yer["R_Thigh"][2])*.5*m.olcek; a,b=(al*(s&(z>0))).sum()/2,(al*(s&(z<0))).sum()/2
    print('%-22s %.3f kumas %.3f oran %.2f sol/sag %.3f %.3f'%(x,al[s].sum()/2,al[q].sum()/2,al[s].sum()/max(al[q].sum(),1e-9),a,b),flush=True)
