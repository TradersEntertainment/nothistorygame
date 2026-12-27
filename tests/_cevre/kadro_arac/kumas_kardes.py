# kumas_kardes.py [--yaz] : ayni govdenin renk kardesi (s2026_kadin -> s2026_kadin_b) kumas verisi (KUMAS43) uretilmeden kadroya girmisse ic kat dis kati deliyor. Verisi olmayan her modelde
# kardesin dugumleri (yer) ve UV'si %99 tutuyorsa veri kopyalanir, kumas_katalog.json'a yazilir. Doku yerlesimi ayri olan kisiye kopyalanmaz (boya listesi UV'ye bagli).
import sys,os,glob,json,shutil,hashlib; import numpy as np; sys.path.insert(0,'C:/oyun/arac/kadro'); yazs='--yaz' in sys.argv; sys.argv=['kumas_esle.py']
s=open('C:/oyun/arac/kadro/kumas_esle.py',encoding='utf8').read(); exec(s[:s.index("if __name__") if "if __name__" in s else s.index("\nif ")]); kf=K+'kumas_katalog.json'; ham=open(kf,encoding='utf8').read(); kat=json.loads(ham); J={}
for f in glob.glob(K+'*.json'):
    a=os.path.basename(f)[:-5]
    if a in kat: d,h=veri(a); J[a]=anahtarlar(d,h)
for f in sorted(glob.glob(F+'*.glb')):
    ad=os.path.basename(f)[:-4]
    if ad in kat or ad.startswith(('fatih','tolga','nihat','buro_kose')): continue
    m=coz(open(f,'rb').read())[0]; T={}
    for x,u in zip(map(tuple,yv(m['V']*1e4)),m['UV']): T.setdefault(x,[]).append(u)
    en=max((sum(tuple(x) in T for x in N)/len(N),a) for a,N in J.items())
    if en[0]<.5: continue
    o=coz(open(F+en[1]+'.glb','rb').read())[0]; tn={tuple(x) for x in J[en[1]]}; q=[(x,u) for x,u in zip(map(tuple,yv(o['V']*1e4)),o['UV']) if x in tn]; uv=np.mean([x in T and min(np.abs(np.array(T[x])-u).max(1))<2e-4 for x,u in q]); ok=en[0]>=.99 and uv>.97
    print(f'{ad:22s} <- {en[1]:16s} dugum {en[0]:.3f} uv {uv:.3f} {"UYAR" if ok else "uymaz"}')
    if ok and yazs:
        shutil.copy2(K+en[1]+'.json',K+ad+'.json'); kat[ad]=kat[en[1]]
if yazs: open(kf,'w',encoding='utf8',newline='\n').write(('{\n'+',\n'.join(json.dumps(k)+': '+json.dumps(kat[k]) for k in sorted(kat))+'\n}') if '\n' in ham.strip() else json.dumps(kat))
