# klip.py: ORTAK PARCA. Baska bir kadro kisisinin klibini (hurt, slash, fall...) bu govdeye tasir; kemik boylari govdenin kendi kalir.
#   klip_ekle(g, 'leon', ['fall','hurt'])  -> g.ekklip'e yazar, Govde.yaz onlari da dosyaya koyar
#   Yontem: kemik donusleri aynen, kalca yolu kalca yuksekligiyle olceklenir (26 Aralik olcumu, ortak kliplerde: el 1-2 cm, ayak 1-4 cm sapma; dunya farkiyla tasima 4-7 cm sapiyordu).
import numpy as np
def klip_ekle(g,kaynak,adlar):
    from govde import Govde
    k=Govde(kaynak); g.ekklip=getattr(g,'ekklip',{}); var={a['name'] for a in g.j['animations']}; ix={n.get('name'):i for i,n in enumerate(g.j['nodes'])}; o=g.kem['Hip'][1]/k.kem['Hip'][1]
    for a in k.j['animations']:
        if a['name'] not in adlar or a['name'] in var: continue
        c=[]
        for q in a['channels']:
            ad=k.j['nodes'][q['target']['node']]['name']; yol=q['target']['path']; s=a['samplers'][q['sampler']]
            if ad in ix and (yol=='rotation' or (ad=='Hip' and yol=='translation')): v=k.A(s['output']).astype(np.float32); c.append((ix[ad],yol,k.A(s['input']).astype(np.float32),v*o if yol=='translation' else v))
        g.ekklip[a['name']]=c
