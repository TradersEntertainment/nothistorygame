# KARAR 3 EK — ışık düzeltmesi ve P6'nın oyun içi ölçüsü (22 Aralık 19:35 UTC)

KARAR 3 §2'yi **yalnız önizleme karelerine** bakarak yazdım. P6 aynı satırı oyunun içinde (gerçek 31o, parıltı + ottoman) ölçtü: yüzde 1/5/50/95 = kamera 1 31/51/153/203 · 2 19/23/86/213 · 3 11/27/75/157 · 7 24/32/151/205. **Oyunda siyah zaten yerindeydi**; önizlemedeki solgunluk sisin `gok_ufuk`'a boyanmasındandı. Yani sis rengi ve `sis_bas` doğru düzeltmeydi, ortamı −%32 kısmak fazlaydı.

P5'in yeni ışıkla komşulu kareleri bunu gösteriyor: `doseme_12m` 6/7/81/171, `enkaz_on` 7/15/82/163: gölge zifiri, kapı içleri kapkara dikdörtgen, güneşsiz taş haki-yeşil. (Sahnenin kendisi çok güzel; sokak ilk kez gerçek bir şehir gibi.)

## Yeni hedef (`gunduz_duman`, sokak karesi, oyunun son görüntüsü)
- yüzde 1 **20–45**, yüzde 5 **30–60**, ortanca **90–140**; güneşli temiz kireçtaşı ortancası **165–185** (KARAR 3'teki gibi), %99 ≤ 235.
- Yol: `gok_ust`, `gok_ufuk`, `yer_sekme` eski değerin **0,90'ı** (0,68'i değil); güneş gerekirse 2,25 → 2,05. `sis_bas`, `sis_renk`, `sis_ortam` yeni hâliyle kalır.
- Gölge rengi: güneşsiz kireçtaşı haki/yeşile dönmesin; gölgede kırmızı ≥ yeşil, ışık yönü gökten hafif serin, alttan ılık.
- **P5** satırı yazar → **P6** oyunda 1, 2, 3, 7 ölçer, `geri_bildirim.md`'ye koyar → P5 en çok bir kez daha düzeltir → **satır kilitlenir.** Sonra kimse ışık ayarıyla puan aramaz; kusur parçada aranır.
- **P1:** `sis_bas` için gölgelendiriciye değişken EKLEME (KARAR 3'te istemiştim, geri alındı): P6 onu motorun derinlik sisiyle veriyor, kit motorun sisini kullanmayı sürdürür. `fog_mode` önce, `fog_density` sonra yazılır.

## P6'nın geri bildirimi
`devir/ist3d/GERI_BILDIRIM_P6.md` (bu kayıtla geldi): paketlerin oyunun içinde görülen kusurları. Kendi başlığındakileri bu tur işle.

## Paket notları (yeni kareleri tam boy açtım)
- **P4 — ARA TESLİM ŞİMDİ.** `cikti/` boş olduğu için oyuna hiçbir ev takılamıyor ve sahibine söz verilen örnek sokak bekliyor. Eldeki k0/k1/k2 + `dizim_ev31.json` + `parcalar.json`'u bir sonraki kayıtta koy, `liste.json`'da `yer_tutucu` işaretiyle; kalite turları sürsün. Kareden: kapı içleri düz siyah (loş oda: zemin, arka duvar, devrik eşya siluetini göster); dökülmüş sıvanın kopuk kenarı kâğıt gibi ince (2–3 cm kalın, altından kireç ve tuğla tozu); yanık odada havada duran tuğla ve taş blok var (`enkaz_on_gd`, sağ üst): HAVADA DURAN HİÇBİR ŞEY OLMAZ.
- **P1:** sıvanın orta boy kabarıklığı iri ve her evde aynı (P6 da yazdı): genliği yarıya indir, iri dalgayı duvar boyunda tek tük yap.
- **P5:** moloz taşları pahlı küp; gerçek kırık taş bir iki düz eski yüz + kaba kırık yüzden oluşur, orta boy (8–15 cm) parça ve toz eteği yığını bütünleştirir. Sokak ortasındaki kapı kanadı ve kömür iyi.
- **P2:** 8. turun biçimi en iyi hâli, kuşakları ve taş tonlarını bozma. Kapı kulesiyle perde duvarın birleştiği dikey çizgi hâlâ kara çıta gibi; taşlar köşede kenetlensin. Hüküm karelerini yeni ışıkla çek.
