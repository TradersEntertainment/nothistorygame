# G30c durum: BİTTİ

Dal: `wip/hayvan30c` (taban `wip/hayvan30c-taban` = 23af155a). Godot 4.4.1 (resmî paket), xvfb + `--rendering-driver opengl3`, 1600×900.
Önce kareleri: taban kodu (`git checkout 23af155a -- scripts assets/shaders`, aynı içe aktarım), `HAYVAN_TUM` YOK (DÜZELTME 14).
Araçlar: `tests/_hayvan30c/` — `studyo30c` (mod=yat,kosum,takim,renk,deveolc), `bolum_kare30c` (G30b açıları + bölüme özel
kareler + HAYVANDOKUM tek üslup dökümü; `yat=1` yatan öküz bekler), `olcu30c` (yatis2, yatis_ag, zincir2, kol, renk_lab),
`yat_dene` (başsız yatış ölçüsü ve açı araması).

İçe aktarma notu: bu makinede `--import` süreci bellek sızdırıp 14 GB'da çekirdekçe öldürülüyor (cgroup OOM); dört geçişte
bütün varlıklar içe aktarıldı, yalnız `istanbul2026_eski_otomobil.glb` ve `istanbul2026_elektrik_direkleri.glb` kaldı
(2026 sahneleri; hayvanlı bölümler kullanmıyor).

## Faz 0: TAMAM
Önce kareleri `kare/bolum/{2,28o,35o,24}_once_*`, `kare/studyo/once_*`; stüdyo önce ölçüleri `testler/once_studyo.txt` (35o gece yatışı: otomatik oyun 240 sn içinde geceye
varmadı → `35o_once_yat_*` gündüz karesi; koşumlu yatış stüdyoda `once_kosum_yat_*`).

| # | Kusur (önce karesi / ölçü) | Kök |
|---|---|---|
| 1 | Yatan deve: tek ön bacakta ayakta (canlı) / pişmiş ağ buruşuk, sivri köşegen, patlamış yük, kara üçgen (`once_yat_deve_*`; karın 13,9 cm havada, ters üçgen 68) | (a) `_cok` karın çizgisinin altını %14'e eziyordu: 1 m'lik bacak 9 cm'ye, sıfıra yakın kalınlıkta yüzeyler. (b) Karın çizgisinin altına sarkan yük torbaları ve semer saçağı da "bacak" sayılıp eziliyordu (patlamış yük). (c) LOD sadeleştirmesi ezik ağda yapılıyordu. (d) Ters sarımlı üçgenler (modelde dinlenmede bile 39) arka yüz ayıklamasında delik olup dış hattın karasını gösteriyordu. (e) Karın 14 cm havada (bacak katmanının üstünde). |
| 2 | Yatan öküz: ön dizler katlı, arka bacaklar dik geride, sağrı havada, kuyruk direk gibi dik, karın ≈ 0, ön toynaklar −8 cm (`once_yat_okuz_*`; kuyruk ucu 52 cm, zemin altı 57 köşe) | (a) KUYRUK: öküz modelinde `Tail` zinciri yok, kuyruk adsız `bone_30`; `_ek_kemikler` adsız kemikleri her karede tabana döndürmüyordu → yatıştaki kuyruk dönüşü HER KAREDE üst üste biniyor, kuyruk dikiliyordu. (b) YAT açıları tahminle: arka uyluk yatay öne (diz 42 cm), topuk 40 cm'de; modelin sağ ve sol bacakları bakışık değil (sağ ön toynak 6 cm alçak) ama iki yana aynı açı. |
| 3 | Zincir: düz çubuk/ince (tel 1,0 cm), sarkma ilk açıklıkta %7, oktan öküzün kuyruğuna gidiyor (`35o_once_kagni_zincir`, `once_takim_*`) | `Stage.chain` halkası torus iç/dış 0,3/0,5 → tel = 0,2 × halka eni (5 cm'lik halkada 1 cm); `_lay_chain` sabit 0,42 m sarkma (uzun açıklıkta oran düşük) ve zincir kağnının yerdeki ok ucundan başlıyor. |
| 4 | Kağnı oku sağrıda/yerde bitiyor (`35o_once_kagni_zincir`) | kagni2 modelinin oku 1,3 m'lik kağnı boyunda; arka çiftin boyunduruğu 5 m önde; uzatma yok. |
| 5 | Boyunduruk kolu yanakta "L" kanca, yüzü çerçeveliyor, gerdanın içinden geçiyor, doygun turuncu (`35o_once_boyunduruk_*`; kol girmesi 18 cm, alt çıta gerdanın 17 cm üstünde, ΔE kağnıya 39) | (a) Yer: boynun en ince yeri ön bacak-ense aralığının %35..%85'inde aranıyor → başa yakın (yanak). (b) Kesitin altı yalnız boynun yanlarından (sarkık gerdan sayılmıyor) → çıta gerdanın içinden. (c) Tripo boynu gövde ekseninin birkaç cm yanında; kesit |x|'ten bakışık → bir kol boyna giriyor. (d) Kök boynun yana salınımını izlemiyor (yürürken kol girer). (e) Doku doygun turuncu (malzeme olduğu gibi). |
| 6 | Açık don beyaza patlıyor (c8a878 en parlak %5 L* 99, koyun 99), beyazda mor-yeşil gürültü | (a) Açık doku × don çarpanı (açma +%20) × keskinleştirme × kıl deseni ışıkta 1'i aşıyor; parlaklık tavanı yok. (b) `keskin` kanal başına (RGB ayrı) uygulanıyor: açık donda renk gürültüsü. |
| 7a | 28o arka plan krem çizgi film takımlar (`28o_once_suru*`) | `_herd_pair_mesh`: modelli öküzde köşe renkli pişmiş birikim + krem örnek renkleri (f2e6d0…) — doku yok, renk krem. |
| 7b | 28o "kutu hayvan" (beyaz kutu gövde, dört çubuk bacak, ~45 m; `28o_once_suru`, `28o_once_topcu_araba*`) | **Bulundu:** `siege_field.gd` `_gunners_camp` gülle arabalarının önündeki öküzler (Dressing `box` gövde/baş + `cyl` bacak/boynuz; x −20/24/48, z 138-140). Sur seti 28o'ya ve 16, 24, 26… bölümlerine aynı ağaçla giriyor. Dressing ağına pişmiş olduğu için düğüm aramasında çıkmıyordu. |
| 7c | Bölüm 2 kızağın ardındaki at sırası Quaternius (`2_once_at_sirasi`) | `Dressing.horse` → `Kit.horse` hazır iskeletli Quaternius atı (G30 at modeline geçmemiş). |
| 7d | Bölüm 2 / 28o kızak kütükleri dokusuz düz (`2_once_kizak_*`) | `_sled_model` ve 28o kızağı `Props.cyl` köşe renkli silindir. |
| 8 | Top ucu ilk kağnının korkuluğunda; işçi topun içinde (`35o_once_kagni_top`) | Namlu (7,2 m) konvoy düğümünün ortasında; ön ucu ilk arabanın arka korkuluğuna kadar uzanıyor. |
| 9 | Stüdyoda pürüzsüz sarı plastik öküz, bölümde tüylü | aynı işlev (`studyo30b.gd:207`); fark ışık (stüdyo KumOva güneşi) ve keskin/kıl deseninin uzaklık sönümü (bkz. Faz B ölçüsü). |
| 10 | 24'te kutu öküz | 7b ile aynı kök (sur seti, `_gunners_camp`): `24_once_*` HAYVANDOKUM kutu=1. |

## Faz A: TAMAM
Ölçüler stüdyoda (`studyo30c`, `testler/sonra_studyo.txt`); önce değerleri `testler/once_studyo.txt`.
- **Yatan deve (1):** `HayvanPisir._cok` yeniden yazıldı: bacaklar (yalnız alçak dilimdeki dört sütunun 14 cm yakınındaki
  köşeler; yük ve semer saçağı bacak sayılmaz) dizden KATLANIR (üst parça yatık, alt parça altında geriye; kesit korunur),
  karın çizgisinin altına sarkan yük yere oturur; LOD basamağı ayaktaki köşelerden seçilir; ters sarımlı üçgenler çevrilir
  (`sarim_duzelt`). Katman 0/1/2: karın 0,3 cm, toynak 1,1 cm, en alçak 0,0, zemin altı 0, ters 0, yozlaşmış 0
  (önce: karın 13,9 cm, ters 61/36/12).
- **Yatan öküz (2):** kuyruk birikme hatası düzeltildi (adsız kuyruk kemikleri `_ek_kemikler`'de); YAT tablosu sağ/sol ayrı
  (`on_r`, `arka_r`), `kuyruk_yan`; yatarken kuyruk sallanmaz. Karın 1,3 cm, toynaklar ≤ 4,4 cm, sağrı/cidago 0,59, kuyruk
  ucu 8,2 cm, zemin altı 0 (önce: −1,4 / 7,0 (ön −8,2) / 0,56 / 115 cm / 58 köşe). Koşumlu yatış aynı (boyunduruk yatınca
  4 cm kalkar: alt çıta yerden 3,1 cm yukarıda, kol girmesi 0, alt çıta gerdanın altında; `sonra_kosum_yat_*`). Ters üçgen 37 (dinlenmede 0): diz/dirsek kıvrımının içi
  (bkz. rapor "hâlâ kötü").
- **Zincir (3):** `Stage.chain(..., tel)` isteğe bağlı (varsayılan çıktı aynı); koşum zincirleri tel 0,25 → halka 7,8 cm boy,
  1,25 cm tel; sarkma açıklığın %14'ü (`ThraceRoad.zincir_sarkma`); zincir boyunduruktan boyunduruğa (ok uzantısından
  sonra); öküz kutusunun içinde örnek 0. 28o kızak zinciri aynı tel ve sarkma.
- **Ok (4):** `ThraceRoad.ok_uzat`/`ok_yonelt`: ilk kağnının oku en arkadaki çiftin boyunduruk halkasına uzanır (kağnının kendi
  ahşap dokusu, nesne uzayı üç düzlemli), her karede yönelir (yatınca boyunduruk iner). Uç–boyunduruk 0,0-0,1 m (önce 2,9 m).
- **Boyunduruk (5):** yer ön bacak–ense aralığının %30-60'ında (omza yakın boyun); kesit boynun kendi ortasına göre (Tripo
  boynu eksenin yanında) ve alt çıta sarkık gerdanın altından (+5 cm); her kayış kendi öküzünün boynunu izler (yükseklik ve
  yana salınım); doku doygunluğu 0,45, ton kağnıya. Dur: kayış girmesi 0,2 cm, çerçeve/boyun 1,26, alt çıta gerdanın 4,6 cm
  altında; yürü: ≤ 2,6 cm; kiriş hiç girmiyor; renk ΔE 1,1 (önce: 18 cm, alt çıta gerdanın 17 cm üstünde, ΔE 20).

## Faz B: TAMAM
Ölçüler: `testler/sonra_renk.txt` (önce `once_studyo.txt` RENK satırları), `testler/{once,sonra}_dokum.txt` (tek üslup),
`testler/sonra_stud.txt`, `testler/basarim.txt`.
- **Renk (6):** `hayvan_boya.gdshader` `tavan` (albedo parlaklığına yumuşak dirsekli tavan; öküz 0,45, deve 0,5, koyun 0,47;
  pişmiş köşe rengi `HayvanModel.don_tavan` ile aynı eğri) ve keskinleştirme yalnız parlaklıkta (renk gürültüsü yok);
  `don_carpan`: koyultma payı %45, koyu donda kırmızı +%18'e kadar / mavi −, açık sığır donunda hafif sarıya; S katsayısı
  0,66. En parlak %5 L*: c8a878 99,0 → 81,5; koyun 99,0 → 84,9; deve → 85,5. Kahve donlar ton 25,9° (8a5a36), 29,5°
  (6a4a2a), 29,7° (4a3a2a; önce 37,8° gri), S 0,46-0,54. a*/b* yerel sapması c8a878 3,92 → 1,97 (G30'un ayakta öküz değeri
  ölçülemedi: G30 kodu bu ağaçta öküzü kurmuyor; G30b'ye göre yarıya indi).
- **İki üslup (7):** 28o uzak sürü dokulu pişmiş model (`HayvanPisir.ag` katman 0, UV'yi taşıyan LOD `lod_dizinleri_uv` —
  katman 1 ve UV'siz LOD dokuyu kaydırıyordu; örnek rengi don çarpanı; boyunduruk modeli ikinci çoklu ağ; `birlik_yok`).
  Kutu öküz (`siege_field._gunners_camp`): modelden pişmiş öküz çifti + model boyunduruk + boyunduruğa uzanan ok, aynı
  Dressing ağına (düğüm sırası ve rng aynı, çarpışma yok); tarama önce 28o'da 8 kutu öküz (karelerde 2-8), sonra 0. Bölüm 2
  at sırası: `Kit.horse` modelli türde G30 at modelinin pişmiş dokulu ağı (`AtPismis`; kazık ve çarpışma kutusu aynı), önce
  Quaternius (`HAYVANDOKUM prosedurel=1`), sonra 0. Kızak kütükleri `Slipway.kutuk`: kağnı modelinin (`kagni2`) ahşap
  dokusu, üç düzlemli eşleme (bölüm 2 ve 28o). Bütün sonra karelerinde `prosedurel=0 kutu=0`.
- **Top (8):** Şahi ve yatakları konvoy düğümünde 0,7 m geri (`TOP_Z`): ağız ilk kağnının korkuluğunda değil, işçiler dışarıda
  (`35o_sonra_kagni_top`).
- **Stüdyo (9):** aynı işlev; fark ışık: stüdyo güneşi öküzün bir yanını gölgede bırakıyor, toon gölgelendirme gölgeli yüzü
  düzleştiriyor (stüdyo sağ yan 0,014; sol/güneşli yan 0,027). Aynı uzaklıkta (≈5 m) maskeli doku sapması: 8a5a36 stüdyo
  0,0274 / bölüm 2 0,0333 (fark %18); 6a4a2a stüdyo 0,0192 / 28o 0,0324 (mutlak %41, parlaklığa oranlı %2: 28o sahnesi çok
  daha aydınlık). Boynuz uçları tavanla sınırlı.
- **24 (10):** `24_{once,sonra}_*`: iki kodda da karelerde prosedürel/kutu hayvan 0; taban 24'te kutu öküz taraması 0 (24'te
  topçu ordugâhı yok). Sonra 24 taramasındaki 3 aday `IstOrdugah/OrduUzak_*` birleşik ağında (modelden pişmiş hayvanların
  doku renkleri tesadüfen eşleşiyor), karede değil.

## Faz C: TAMAM
Testler (`testler/`, rapor §3): ayrıştırma PASS 395; sözleşme altılısı birebir; hayvanlı bölümler 84 koşu ×2 (83/84 — `26o=lose`
tabanda da FAIL, zamanlama yarışı — ve 84/84) ve HAYVAN=0 (83/84, VISAUDIT 15 = kabul edilen prosedürel at tabanı); ZFIGHT 0;
tam paket dört parça 458 PASS / 0 FAIL (SCRIPT_ERROR'ların hepsi bölüm 5'te içe aktarılamayan 2026 modeli). Başarım: çizim en
çok +%6,7, üçgen en çok +%4,4. Rapor: `rapor.md`.
