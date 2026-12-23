# sec.py adlar çözümler : puan + en kötü kare terimi; en iyiyi yazar (JSON: sec/<ad>.json)
import sys,os,json; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43','/home/user/nothistorygame/tools/model']
import olc,numpy as np, kumas43 as K
S='/tmp/claude-0/s/986356826775/scratchpad'; os.makedirs(S+'/sec',exist_ok=True); AG=dict(kalkis=1,yuru=1.2,yuru_hizli=1.2,kos=.5,dur=1.5,konus=1.5,otur=.4,comel=.4)
def deger(m,A,d,t=None,s=150.):
    ks=[i for i,k in enumerate(m.kare) if k[0] in AG]; W=d['W'].astype(float)
    o=olc.olc(m,ks,d['J'],W,V=d['V'],atik=d['atik'],geri=K.pay_koy(d['isr'])[A.g] if d.get('isr') is not None else None,s=s); p=K.puan(m,A,o,d['J'],W,d['V'],t); h=np.array([m.kare[k][0] for k in ks]); T=o['T']/o['S']*100; Y=o['Y']/o['S']*100
    tp=sum(w*(.5*T[h==q].max()+Y[h==q].max()) for q,w in AG.items())/sum(AG.values()); p['tepe']=tp; p['top']=p['puan']+1.0*tp; p['har2']={q:(T[h==q].max(),Y[h==q].max()) for q in AG}; return p
if __name__=='__main__':
    for ad in sys.argv[1].split(','):
        m=olc.yukle(S+'/poz2',ad); A=K.Ag(m); ham=dict(J=m.J,W=m.W,V=m.V,atik=np.zeros(len(m.F),bool),isr=None); t=deger(m,A,ham); r=[]
        for c in sys.argv[2].split(','):
            f=S+'/%s/%s.npz'%(c,ad)
            if not os.path.exists(f): continue
            d=dict(np.load(f)); 
            if 'isr' not in d: continue
            p=deger(m,A,d,t); r.append((p['top'],c,p,str(d.get('kural','')))); print('%-16s %-4s top %.3f puan %.3f tepe %.3f kalk %.3f kırış %.4f | %s | %s'%(ad,c,p['top'],p['puan'],p['tepe'],p['kalk'],p['w']@p['burus'],' '.join('%s %.2f/%.2f'%(q[:6],*v) for q,v in p['har2'].items()),str(d.get('kural',''))),flush=True)
        json.dump([(x[0],x[1]) for x in sorted(r,key=lambda x:x[0])],open(S+'/sec/%s.json'%ad,'w'))
