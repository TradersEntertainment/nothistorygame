# durus_satir.py <dokum klasoru (ham, dur)> : g_deri_durus_veri.gd'de YALNIZ dokumdeki kisilerin satirini yeniler (yeni_koy.py'den sonra)
import sys; sys.path.insert(0,'C:/oyun/ot/tools/model')
if __name__=='__main__':
    import durus_olc as D
    K=sys.argv[1].rstrip('/'); D.yaz(K,K+'/yeni.gd'); Y={l.split('"')[1]:l for l in open(K+'/yeni.gd',encoding='utf8') if l.startswith('\t"')}
    p='C:/oyun/ot/scripts/npc/g_deri_durus_veri.gd'; s=open(p,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'; L=s.split(nl); n=0
    for i,l in enumerate(L):
        a=l.split('"')[1] if l.startswith('\t"') else None
        if a in Y: L[i]=Y[a].rstrip('\n'); n+=1
    open(p,'w',encoding='utf8',newline='').write(nl.join(L)); print('durus',n)
    for v in Y.values(): print(v[:170])
