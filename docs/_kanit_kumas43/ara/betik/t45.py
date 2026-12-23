import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43']
import olc,numpy as np,inspect
S='/tmp/claude-0/s/986356826775/scratchpad'
src=inspect.getsource(olc._salvar).replace("    gz = ","    m._sa=(aci,en,y)\n    gz = ").replace("    return _cog","    m._sb=(ts,te,a,b,r)\n    return _cog")
exec(src,olc.__dict__)
for x in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz2',x); olc.hazirla(m); aci,en,y=m._sa; ts,te,a,b,r=m._sb; (a0,a1,aa),_=olc.SALVAR[x]
    q=(y>a0)&(y<a1)&(aci<=aa)&~m.gizli; print(x,'bant yuz',q.sum(),'kumas',(q&m.kumas).sum(),'uzuv',(q&m.uzuv).sum(),'hicbiri',(q&~m.kumas&~m.uzuv).sum(),'ts',ts.sum(),'te',te.sum(),'en yuzde',np.percentile(en[q&m.kumas],[5,25,50,75,95]).round(3) if (q&m.kumas).any() else '', 'r',r.sum(),'kumas&ts',(ts&m.kumas).sum(), 'kem', {k:v.round(2).tolist() for k,v in m.kem_yer.items() if k in('L_Thigh','L_Calf','L_Foot')},m.olcek)
