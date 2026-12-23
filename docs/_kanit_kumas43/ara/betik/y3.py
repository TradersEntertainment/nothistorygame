import sys; sys.path[:0]=['/home/user/nothistorygame/tests/_kumas43']
import olc,numpy as np, json
S='/tmp/claude-0/s/986356826775/scratchpad'
for ad in sys.argv[2].split(','):
    b=olc.yukle(S+'/'+sys.argv[1],ad); q=json.load(open('/home/user/nothistorygame/assets/models/g/kadro/kumas/%s.json'%ad))['pelerin']
    print(ad,[k for k in b.kemik if 'Etek' in k], 'yeni' if getattr(b,'pel_yeni',False) else 'dökümden')
    o=b.olcek; par=dict(c=q['c'],boy=q['boy']*o,r0=q['r0']*o,prof=q['prof'],nokta=q['nokta'])
    E,aci=olc.pelerin_poz(b,par); G=b.MW[:,b.kemik.index('PelerinEtek')]; p=b.MW[:,b.kemik.index('Pelvis')]
    x=np.array(q['c'])-[0,q['boy'],0]; f=lambda M:M[:,:,:3]@x+M[:,:,3]
    d=np.linalg.norm(f(E)-f(G),axis=1)*100; k=np.linalg.norm(f(p)-f(G),axis=1)*100; i=np.argsort(-d)[:4]
    print('  fark cm ortanca %.3f en büyük'%np.median(d),[(round(d[j],2),b.kare[j],round(np.degrees(aci[j]),1)) for j in i],'kemiğin kendi hareketi en çok %.1f cm'%k.max())
