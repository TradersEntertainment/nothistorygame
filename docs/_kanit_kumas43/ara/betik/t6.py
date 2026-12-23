import sys,os; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'
def geri_kur(m,A,B):
    return np.where(A.bacak,B,0.)[A.g]
if __name__=='__main__':
  for ad in sys.argv[1].split(','):
    m=olc.yukle(S+'/poz0',ad); A=K.Ag(m); d=np.load(S+'/c1/%s.npz'%ad)
    fr=range(0,len(m.kare),3)
    for nm,J,W,V,at in (('taban',m.J,m.W,m.V,None),('c1',d['J'],d['W'].astype(float),d['V'],d['atik'])):
        t=[]
        for B in (0,.04,.06,.08):
            o=olc.olc(m,fr,J,W,V=V,atik=at,s=140.,geri=geri_kur(m,A,B)); r=o['T']/o['S']*100; t.append('%.3f/%.2f'%(r.mean(),r.max()))
        print(ad,nm,'B=0,4,6,8 cm:',' '.join(t),flush=True)
