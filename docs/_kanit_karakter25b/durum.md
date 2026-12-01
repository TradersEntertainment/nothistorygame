# G25b durum: BİTTİ

- Taban: wip/ist2-birlesik 1d8c5f75 (altı 8f50a61d; origin/wip/gkadro-paket ed3774bb zaten birleşik, katalog 70 kayıt).
- Godot 4.4.1 kuruldu, `--import` tamam, parse PASS (384 betik).
- Faz A başladı: eşleme genişletildi (gderi_tip, ikinci dalga adlılar, Büro konukları, çocuk istisnası, tohum, ton);
  "GDERI yok" satırı yol/spk/tip/sahne ile; portre stüdyosu modeli gösterir; Büro kostümü model giyilince atlanır.

## Faz A: TAMAM
- Eşleme: `gderi_tip` (en başta figüran tipi; adlı konuşan önce), 34 yeni adlı/konuk SPK bağlandı, çocuk istisnası
  (biz_cocuk/sehzade/radu), görünüş tipleri (biz_sivil, osm_asker, latin_sivil), kararlı tohum (Person._kit / gderi_tohum),
  figüran ton çeşidi. Dünya kurucuları + bölümlerde ~95 tip satırı. "GDERI yok" satırı yol/spk/tip/sahne/neden ile.
- Büro konukları: giysi atlanır, eldeki simge eşya modelin eline, görünürlük menzili modele; portre stüdyosu modeli gösterir.
- Envanter: 72 bölüm koşusu PASS, SCRIPT ERROR 0 (r2). Kalanlar ve "model iste" listesi rapora.

## Faz B: TAMAM (başarım ölçümü Faz D'de)
- `g_deri_pisir.gd`: elle deri (Skin bağ pozu), dokulu tek yüzey (doku altına beyaz şerit, eşyalar köşe renkli),
  Crowd._bake modelli yol, `Crowd.mat_for`, spec'ten model seçimi, önbellek tuzu (GDeri dosyaları, SURUM, bayt, acik()).
- Bütün pişmiş ağ çizenleri `mat_for`'a bağlandı. Kareler: kare/kalabalik, kare/durus (DurusKit pozları pişmiş+canlı).

## Faz C: TAMAM (iş animasyonları kanıtla reddedildi)
- Etek ağırlığı (bacak ekseninden uzak köşeler Pelvis/uyluğa, önbellekli, LOD yeniden): kare/etek.
- Kol boyu %12 (konum ötelemesi, kalınlaşmaz; IK boyları): el_esya 136/0, kare/kol.
- İş animasyonları (dig/shovel/chop/lift_heavy) oyunun aletli işleriyle uyuşmuyor: Rig aktarımında kaldı (kare/is_anim).

## Faz D: TAMAM
- GDeri varsayılanı DEĞİŞMEDİ (kapalı). Son kod `58b39ab6` ile tam paket ×2 (dört parça):
  GDERI=1: 459 PASS, FAIL 0, SCRIPT ERROR 0, denetim 1 (26=isidore Duelist VISAUDIT; tek başına 2/2 PASS, aralıklı).
  GDERI=0: 458 PASS, FAIL 1 (26o=lose; tek başına 2/2 PASS), CITYCHECK 1 parçada FAIL (tek başına 4/4 PASS).
- Sözleşme altılısı birebir (13/8, SUROYUN 519/0, WALKTHRU 7/7, ESYATEST, HALIC 661, MARMARA 1837) iki kipte; CITYCHECK
  24/31o, ZFIGHT, menü dönüşü 2/2 PASS. el_esya 136/0, ayak_kayma 0.
- Başarım: kalabalık kiplerinde çizim çağrısı birebir; LOD düzeltmesiyle üçgen donuk/poz'da azaldı. Yükleme gürültü içinde.
- Eski bebekte kalanlar, "model iste" listesi ve açmanın beklediği: rapor.md §2, §3, §7.

Ayrıntı: rapor.md
