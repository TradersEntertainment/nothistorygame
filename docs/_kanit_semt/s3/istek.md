# S3 istekleri (başkasının dosyasında gereken fark)

Biçim: dosya:satır · istenen fark · neden. İşaret: `bekliyor` / `uygulandı <kayıt>`.

## S1: dunya.gd, geo.gd, semt_* 
1. `scripts/world/ist/dunya.gd:612 _karsi_kiyilar` · `"ev"` örneği `ozel_koy_veri.gd` köylerinin ve Üsküdar'ın alanında hiç üretilmesin (RNG çekilişi aynı kalsın, yalnız ekleme atlansın), semt açıkken · Bugün dışarıdan ölçek sıfırlanarak gizleniyor (`ozel_koy.gd kutu_ev_sil`, `kusak_maskele` yolu): çalışıyor ama boş örnek kalıyor. · bekliyor
2. `scripts/world/ist/geo.gd:654 MAH_AD` · Mese'nin güneybatı kolu ve Altın Kapı için ad: `Mese güneybatı kolu` (R_MESE_G boyunca e < −2540, hattın 70 m'si) ve `Altın Kapı bostanları` (e −4900…−4300, n −1750…−1300), yalnız `--semt-yer` · İkisi bugün "Mese çarşısı": 1453'te tarla olan yer Kapalıçarşı sıklığında, kendi profili yok (`profil_s3.gd`'de satırları hazır). · uygulandı 68a49f1f9 (`_mese_ad`, `MAH_AD`; `--semt` ile, yer oynamadan)
3. `semt_profil.gd al()` · `deniz suru dibi (X)` adında önce X'in satırı, onun üstüne `deniz suru dibi` satırının `esya`, `zemin`, `kisi`, `meydan` alanları gelsin · Marmara suru dibinde kara suruyla aynı gülle ve gabyon duruyor (`ayrinti_sokak.gd:24`). · uygulandı 68a49f1f9 (`semt_profil.gd` DENIZ_ALANLARI; satır `profil_s3.gd` P["deniz suru dibi"])
4. `scripts/world/ist/geo.gd:621 KOYLER` · yalnız `--semt-yer`: Kandilli (6720, 7120) (bugünkü yeri denizde, hiç kurulmuyor), Haydarpaşa (3500, −1300) · Köyler `ozel_koy.gd` ile şimdiden bu yerlerde; bu satır yalnız zemin rengini ve ağaç seyrekliğini eşler. · bekliyor
5. `dunya.gd` "Ufuk" ve "KizKulesi" düğümleri · `semt_kur.gizle("ufuk")`, `gizle("kiz_kulesi")` tanısın (`layers = 0`, çarpışma kalır). · bekliyor (bugünkü `gizle` yalnız `sehir.gd` öğelerini buluyor; o gelene dek `ozel_*` düğümü kendisi kapatıyor)
6. Profil alanı `meydan` ve `esya`: P15/P16 parçaları gelmeden adı bulunamayan küme sessizce atlansın (`SEMT EKSIK` yalnız `yer_*` parçasında). · uygulandı 678f3dd5b

7. `assets/ist3d/ortak/` · P4 evleri `ev_{9,13,44,50,55,56}_sira`, `ev_{22,31}_dukkan` (k0–k2) ve ev malzemesi `uzak_renk`/`uzak_nrk` kite alınsın · Yedi köy bu evlerle kurulu; gelene dek kanca `SEMT EKSIK <köy>/ev_…` deyip köyü hiç kurmuyor (`ozel_{kuzguncuk,beylerbeyi,ortakoy,arnavutkoy,kandilli,khalkedon,diplokionion}.gd`). P6'nın `assets/ist3d/doku`'suna bağlı. · bekliyor

8. `semt_kur.gd ozeller()` / `kur()` · betiği ayrıştırılamayan ya da `kur`'u olmayan `ozel_*` atlansın (`has_method("kur")` yoklaması, `push_error`) · Bugün tek bozuk dosya döngüyü yarıda kesiyor: ardından gelen semtler hiç kurulmuyor ama `SEMTCARP OZET` yine 0/0/0 diyor (yaşandı, 17:3x; `SEMTKUR` satırı yoksa ölçü geçersizdir). · bekliyor

9. `scripts/world/ist/bitki.gd:243` (`BitkiKit.agac(tur, lod)`) · semt bayrağı açıkken aynı tür ve kademede P9 ağını versin (`semt_kit.ag(tur + "_a", lod)`), boy P9 kaydının `ek.ust[1]`'inden · Şehir içi ağaçların hepsi bu kapıdan geçiyor ve bütün semt karelerinde düz yüzlü eski ağaç duruyor; çarpışması türden bağımsız, onun için güvenli. Sur dışındakileri `ozel_kir_agaci.gd` çevirdi. · bekliyor
10. `semt_kur.gd _carp()` · bitki ailesinde `ek.carp` yoksa kutu parçanın bütününden değil gövdeden gelsin (0,45 × 2,2 × 0,45 m, köşe (0, 0)); alçak ot (`ot_*`, `papatya`, `gelincik`, `sur_dibi_*`) kutusuz · Bugün `cinar_a` "ekle" yazılırsa 15 × 17 × 16 m görünmez duvar oluyor. O gelene dek `yer_s3.gd` ağaçları `"carp": "yok", "arsa": true` ile dizilir (gövdenin içinden geçilir). · bekliyor
11. `gorsel_dil.gd` · bir gölgelendiriciye renk eki ikinci kez giriyor: `SHADER ERROR: Redefinition of 'b9_sat'` (Studios'un 40 m kuzeyinden bakışta, bayraklar KAPALIYKEN de) · Eklemeden önce kodda `b9_sat` var mı yoklansın. · bekliyor (benden önce de vardı)
12. P17 (S1 eliyle) · Studios'un içine girilen, v2 ölçüsünde sürümü (nef eni 16,5 m, boy 41 m, batı ve güney kapısı açık) · P12'nin modeli kapalı kütle; şimdilik dışarıdan o, kapı ağzında ve içeride oyunun eski yapısı görünür (`ozel_studios.gd`). · bekliyor
13. Bilgi (S1, S2): `ozel_kir_agaci.gd` ("Anadolu tepeleri" bayrağı) `dunya.gd`'nin BÜTÜN `Karsi_{agac,servi,cali}` öbeklerini P9'a çevirir; Pera sırtı, Galata dışı ve ordugâhın çevresi de içindedir. Aynı öbekleri ikinci kez çevirmeyin.
14. P14 (S1 eliyle) · `galata_vinc`'in 4. yüzeyi dokusuz `StandardMaterial3D` · Bayraklar açıkken birlik denetimi `duz_buyuk_yuzey=1` veriyor (kapalı 0); yüzey atlasa bağlansın. · bekliyor
15. `assets/ist3d/ortak/surum.json` · P17'nin 105 parçasının `ek` alanı boş geliyor (`alt`, `ust`, `ayak_izi`, `carpisma` P17'nin `cikti/parcalar.json`'ında var) · Ölçü olmadan kayıt yerleştirilemiyor; `carp:"ekle"` yazılan yapıda da bütün parça kutusu katı oluyor. Şimdilik kendi ölçü dosyamdan okuyorum (`arac/plan/olcu_p17.json`). · bekliyor
16. `ayrinti_sokak` / `mahalle_doku` · yer otu, çiçek ve çalı öbekleri (düz yüzlü neon yeşil, turuncu, mor) semt bayrağı açıkken P9'un `ot_*`, `papatya_a`, `gelincik_a`, `cali_*` ağlarını versin · Göz hizasındaki on semt karesinin sekizinde ön planı bunlar bozuyor (madde 9'un ağacıyla birlikte tek ortak kusur). · bekliyor

17. `ayrinti_sokak.gd` `_kur_hesapla` / `_ev_esya` (S1) · eşya kümesi tek noktanın yüksekliğiyle (`IstGeo.h(p)`) düz konuyor; dik yamaçta masa, tabure ve direkler 1,5–3 m havada kalıyor (`SokakEsya_-25_5`, Xerolophos, v2 (−1184, 248): zemin 15,8, eşya 18,0; kare `kare/istek17_xerolophos.jpg`) · kümenin ayak izinde zemin farkı > 0,35 m ise küme atlansın ya da her öğe kendi zeminine insin. · bekliyor
18. `tools/ist3d/ortak_al.py:27` P11 süzgeci (S1) · 33o Boğazkesen'in yeni görünüşü hazır (`ozel_bogazkesen.gd`) ama kitte şu P11 eşyası yok: Kagni (2), KalasIstifi, FiciIstifi, Tezgah, HalatKangali, HasirSepet, HendekTopragi, Ocak (2); isteğe bağlı koni, can, catma, buyuk çadır. Gelene dek eski görünüş kalır (`SEMT EKSIK`). · bekliyor
19. Ana oturum (birleşme) · 33o için `wip/halic39`'daki dokuz dosya: `assets/models/g/halic/gok/{su.gdshader,su_dalga.png,su_leke.png}`, `assets/models/g/halic/zemin/{arazi3d.gd,zemin3d.gdshader,zemin3d_renk.webp,zemin3d_normal.jpg,zemin3d_makro_a.webp,zemin3d_makro_b.webp}`. Dal birleşince kendiliğinden gelir; S3 kopyalamaz. · bekliyor
20. P17 (S1 eliyle) · `rumeli_bas_halil` tepesindeki dört taş yuvasında harç yatağı keskin kenarlı beyaz levha gibi (`kare/bogazkesen/sonra_5_kule_tepe.jpg`): kenar kırık ve ince olsun. · bekliyor

**S1'in 17:46 yanıtı:** 1 gerekmedi · 4, 5, 7, 8 yapıldı. 18:21 (a3b05e101): 15 yapıldı, 9 ve 16'nın ağaç kısmı `semt_bitki.gd` ile yapıldı; 16'nın yer otu ve çiçeği (neon yeşil, mor, turuncu öbek) ile Mokios'un iki eski çamı duruyor.

## P6: (ana oturum iletir)
(siluet çağrısı: ağ bitince satırı buraya yazılır)
