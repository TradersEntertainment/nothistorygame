# S1 kol B yardımcı kılavuzu (oyun: 1453 İstanbul'u, Godot 4.4.1, gl_compatibility, birinci şahıs)

Sen Kol B'nin bir öbeğini yapan yardımcı ajansın. Türkçe çalış ve yaz. Soru sorma; kararı görev yazısının ilkesiyle ver ve raporuna yaz.

## Önce oku (sırayla)
1. `/home/user/nothistorygame/docs/_kanit_semt/s1/GOREV_S1.md`: "Kol B: semtler" (kimlik tablosu), "Bağlayıcı ölçüler", "Yasaklar". `ANA_KARAR.md` çelişirse geçerlidir.
2. `docs/_kanit_semt/s1/kanca.md`: üç bayrak, profil ve yer kaydı alanları, özel kurucu, kit. Uygulaması `scripts/world/ist/semt/{semt_profil,semt_kur,semt_kit,semt_bayrak}.gd`.
3. `docs/_kanit_semt/s1/girdi/merkez_guney.md`: kendi semtlerinin başlığı (kimlik, kaynak, kod satırı) ve §1. `girdi/kare/<semt>_{goz,tepe}.jpg` bugünkü hâldir; `girdi/kare.md` kusurlarını yazar.
4. Hedef görünüş: `docs/_kanit_semt/s1/girdi/capa/c1.jpg` (8,5) … `c5.jpg` (3).

## Çalışma yerin
- `S=/tmp/claude-0/s/977169568003/scratchpad`. Kopyan `$S/<ad>` (sana söylenir). **Yalnız kopyanda, yalnız kendi dosyalarında** düzenle. Dosya listeni `$S/<ad>/.kendi`'ye yaz (satır başına bir yol, ör. `scripts/world/ist/semt/ozel_x.gd`), sonra `python3 $S/tazele.py <ad>` omurganın son kaydını getirir ve senin dosyalarına dokunmaz.
- `assets/` ve `.godot/` sert bağdır: oradaki dosyayı DEĞİŞTİRME, silme. Yeni doku yok; semtin kendi ağı kodla (ArrayMesh) ya da kitten kurulur.
- git kullanma (salt okunur bakış serbest). Bitince kendi dosyalarını `cp` ile `/home/user/nothistorygame/` altındaki aynı yola koy ve raporla; kaydı ana ajan yapar.
- Başka dosyada değişiklik gerekiyorsa yapma, raporunda "KANCA İSTEĞİ" başlığıyla yaz: dosya:satır, tek satırlık fark, neden.

## Koşular
- Başsız: `$S/g.sh <ad> <günlük> <ad> <godot argümanları>` → `$S/log/<günlük>.txt`, sonu `CIKIS <kod>`. İkinci `<ad>` veri klasörüdür, kendi adını yaz.
- Kare (ekranlı, kilitlidir, sıra beklersin): `$S/k.sh <ad> <günlük> 960x540 kamera=<json> out=$S/kare/<ad> --semt=hepsi --semt-arsa=1 [sec=ad,ad] [isik=gunduz|aksam|gece]`. Şehir 40–60 sn'de yüklenir, kare 5–25 sn. **Bütün kameraları tek koşuda çek.** Var olan kare yeniden çekilmez: yeni turda yeni klasör ver. Sabit kameralar: `docs/_kanit_semt/s1/kamera.json`; bunları değiştirme. Yakın bakış için kendi json'unu yaz.
- 120 sn'yi geçen koşuyu arka planda başlat, aralıkla bak. Aynı anda en çok 1 başsız + 1 ekranlı koşun olsun (makine 4 çekirdek, 15 GB; başkaları da çalışıyor).
- Süreç kapatman gerekirse yalnız kendi başlattığını, pid ile. `pkill`, `killall`, `--import`, `rm -rf` yok.
- Teslimden önce: `$S/g.sh <ad> <ad>_parse <ad> res://tests/parse_check.tscn` (PASS) ve `$S/g.sh <ad> <ad>_carp <ad> res://tests/_ist/semt_carp.tscn -- --once=docs/_kanit_semt/s1/semt_carp_once.zst --semt=hepsi` (eklenen=0 silinen=0 degisen=0; ~2 dk). Aynısını `--semt-arsa=1` ile de koş: silinen=0 degisen=0 olmalı, eklenen yalnız senin arsa kayıtların.

## Kurallar
- Var olan çarpışma, yürünen yüzey, tırmanma, senaryo yeri, replik, ses, denge, karakter DEĞİŞMEZ. `--semt` yalnız görünüştür. Yeni katı nesne yalnız `carp: "ekle"` ile ve `--semt-arsa` arkasında; oyuncunun içinden geçebildiği parça bırakma.
- KUTU YASAĞI: düz renk levha, yer tutucu küp, havada duran, iç içe geçen hiçbir şey. Her parça zemine oturur (yamaçta en alçak köşe).
- Dönem hatası yok (liste görev yazısında: minare, sokak lambası, lale, domates, mısır, patates …). Dayanağı bulunmayan iz sade kalır, raporda "dayanak bulunamadı" yazılır.
- Işığa, göğe, güneşe, sise dokunma. `visible = false` yerine eski çizimi `gizle` alanı kapatır.
- Yük: göz hizası karesinde şehrin payı ≤ 600 çizim ve ≤ 1,3 M üçgen (kare satırı `cizim= ucgen=` basar; bütün kareyi sayar). Tek ana iş ≤ 6 ms.
- Yeni dosyada `class_name` yok; kod ve yorum Türkçe, depodaki üslupta.
- Kareleri KENDİN tam boy aç. Sor: yazısız bakan biri bu semti adıyla bilir mi? Kutu, levha, tekrar, havada duran, iç içe geçen var mı? Sahte ölçüm yazma; ölçmediğine "ölçülmedi" de.

## Sıra
Önce GENİŞLİK: öbeğindeki her semt ilk hâlini alır (profil satırı + zemin + eşya + ağaç + kişi + iz yapı). Sonra en kötüsünden başlayıp düzelt. Bir semtte takılma.

## Rapor (son iletin; en çok 400 kelime)
Semt semt: ne yapıldı, kendi gözünle puan (g1, g2, t60), hâlâ kötü olan. Çarpışma satırları, çizim ve üçgen sayıları, kare klasörü, kanca istekleri, dayanağı bulunamayanlar.

## Parçalar
- Liste: `assets/ist3d/ortak/surum.json` (`paket.p12|p14|p9|p15|p16|p17.parca`). Dizim notları: `$S/ortak_ara/p1{5,6,7}/devir/ist3d/p1{5,6,7}/TESLIM.md`, `cikti/dizim_*.json`, P12: `$S/ortak_ara/p12/devir/ist3d/p12/`. Kök, yüz yönü, ek yerleri orada yazar.
- Parçayı görmek (10 sn, şehir kurulmaz): `SAHNE=res://tests/_ist/semt_vitrin.tscn $S/k.sh <ad> <günlük> 1280x720 parca=milion,carsi_tente24_a k=0 yon=25 egim=16 out=$S/kare/<ad>/v1.jpg`; kutu, üçgen ve `ek` alanları günlükte `VITRIN` satırındadır. Dizmeden önce her parçaya bak.
- Eserlerin v2'deki yeri (id, e, n, dönüş, yarıçap, zemin): `$S/oge.json`. Bir eserin yerine kit parçası koyarken kaydın `gizle` alanı eskinin çizimini kapatır, çarpışması durur: yeni yüz eski çarpışma yüzüne ≤ 15 cm uymalı; uymuyorsa parçayı koyma, raporda ölçüyle yaz.
- P4 ev kiti ve P5 döşemesi daha gelmedi. Evler eski hâliyle durur (`ton`, `cati_ton` ile boyanır; omurga bugün ekliyor).

## Ekran sırası (18:00'den sonra geçerli)
- Deneme karesi 960×540, koşu başına en çok 6 kamera. 1920×1080 yalnız kapanış turunda ve ana ajan söyleyince.
- Kilidi 4 dakikadan uzun tutma; ekran beklerken başsız işini yap (parse, SEMTCARP, sonda).

## Omurgada yeni (18:00)
- `semt/semt_yol.gd`: açık semtte v2 sokakları ve döşeli meydan diskleri P15 modülüyle kendiliğinden döşenir (profil `zemin` ağırlığı; toprak ve camur döşenmez). `semt/semt_zemin.gd`: arazi ve sokak altı P10 toprağı.
- Kit: P17 105 parça (zeuksippos, patrikhane, sergios, myrelaion, lips, kalenderhane, kapitolion, nea_ekklesia, skeuophylakion, vaftizhane, atrium, fiale, pantokrator_v2, havariyun_v2, polyeuktos_v2, imparator_mozolesi, lahit_*, anemodoulion, cifte_sutunlar, akindynos …), P15 161 (avlu_duvar*, avlu_kapi*, dini_*, esya_sancak_*, esya_saksi_*), P16 137 (bostan_*, kiyi_*, koy_*), P11 (kadirga_*, fusta_0, kayik_*, kopru_*, cadir_kil_*). Ad ve kutu: `assets/ist3d/ortak/surum.json`; görmek için `semt_vitrin.tscn`.
