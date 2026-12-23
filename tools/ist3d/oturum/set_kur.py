# set_kur.py <harf> <yeni klasör> <eski klasör> : çift çift, adsız, yan sırası karışık set + çapa; soru_<harf>.md
import sys, os, json, random, shutil
S=__import__("os").environ["IST3D_S"]+"/"; h,y,e=sys.argv[1:4]; D=S+"tur/"+h.lower()+"/"; shutil.rmtree(D,ignore_errors=True); os.makedirs(D); r=random.Random(h+"tuz7")
AD=["1_ana","2_kapi","3_tas","4_cephe","5_sacak","6_ekyeri","7_kuleler","8_tonoz"]+[f"{a}_{b}" for b in ("aksam","gece") for a in ("1_ana","2_kapi","7_kuleler")]
if len(sys.argv)>4: AD=sys.argv[4].split(",")
CAP=__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.dirname(__import__("os").path.abspath(__file__)))))+"/docs/_kanit_ist3d/capa/"; isler=[("cift",a) for a in AD]+[("capa",f"c{i}") for i in range(1,6)]; r.shuffle(isler); K={}; satir=[]
for i,(t,a) in enumerate(isler,1):
    if t=="capa":
        shutil.copy(CAP+a+".jpg",D+f"{i:02d}.jpg"); K[f"{i:02d}"]=["capa",a]; satir.append(f"- {i:02d}: {D}{i:02d}.jpg")
    else:
        s=[("yeni",y),("eski",e)]; r.shuffle(s)
        for l,(n,k) in zip("ab",s):
            shutil.copy(S+f"k/{k}/{a}.jpg",D+f"{i:02d}{l}.jpg"); K[f"{i:02d}{l}"]=[n,a]
        satir.append(f"- {i:02d}: {D}{i:02d}a.jpg ve {D}{i:02d}b.jpg")
json.dump(K,open(S+f"tur/{h.lower()}_anahtar.json","w"),indent=1)
open(S+f"tur/soru_{h}.md","w").write(f"""Bir oyunun içinden çekilmiş kareleri puanlayacaksın. Oyun birinci şahıs, tarihî bir şehirde geçiyor, elle boyanmış gibi duran ama üç boyutlu, yarı üsluplu bir görünüş arıyor. Üretimde hiçbir payın yok; karelerin geçmişini, kimin yaptığını, hangisinin önce hangisinin sonra çekildiğini bilmiyorsun ve aramıyorsun. Başka dosya açma, depo gezme, kod okuma: yalnız aşağıdaki resimleri Read aracıyla TAM BOY aç.

Hedef görünüş (kalite çıtası; aynı yer değil, aynı dünya olmalı): {S}tur/hedef/hedef_on_tas.jpg, {S}tur/hedef/hedef_on_oyuncu.jpg

Puanlanacak kareler, bu sırayla (iki dosyalı satırlar aynı yerin iki ayrı hâlidir; ikisini art arda aç, her birine kendi puanını ver, hangisinin daha yeni olduğunu tahmin etmeye çalışma, sıra karışıktır):
{chr(10).join(satir)}

Her kare için şunlara bak: taş, sıva, ahşap hedefle aynı dünyadan mı; kutu ya da ilkel biçim var mı; havada duran ya da birbirine giren bir şey var mı; tekrar seçiliyor mu; doku gürültülü ya da bulanık mı; ışık, gölge ve gök inandırıcı mı; ateş, duman ve (varsa) kişiler inandırıcı mı; bitmiş bir oyunun içinde mi, malzeme denemesinde mi hissediliyor.

Puan 0–10, yarım puan verilebilir. Ölçek bütün boyunca kullanılır:
- 1–2 = tanınmaz ya da kırık görüntü
- 3 = ham taslak: düz renkli, kutu gibi biçimler, malzeme yok
- 5 = amatör iş: yer belli, malzeme ve ışık inandırmıyor
- 6 = düzgün bağımsız oyun karesi, açık kusurlu
- 7 = iyi, birkaç belirgin kusur yayımı engelliyor
- 8 = piyasadaki iyi bir oyunun bitmiş karesi, bu hâliyle yayımlanır
- 9–10 = türünün en iyileri
Dürüst ol: kibarlık için yükseltme, sertlik gösterisi için düşürme.

Yanıtın yalnız şu biçimde olsun (Türkçe):
Kare adı (01a gibi): puan · en çok bozan parça (yer / duvar / ev / gök-duman / kişi / eşya / ışık)
- kusur (ağırlık: ağır/orta/hafif) · yaklaşık piksel yeri (x,y) · neden göze batıyor
(kare başına en çok 4 kusur, ağırdan hafife; 8 ve üstü verdiysen yalnız kalan küçükleri yaz; iki dosyalı satırda ikincisi için yalnız farkları yazman yeter)
Sonda "ORTAK:" başlığıyla bütün karelerde yinelenen en önemli 5 kusuru, puana etkisi büyükten küçüğe sırala; her biri giderilse ortalamanın kaç puan artacağını tahmin et.
""")
print(len(K),"dosya")
