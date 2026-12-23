# F ekipleri için ortak ek (ana oturum, 23 Aralık 01:50 UTC)

Görev yazından sonra bunu oku. Çelişki olursa bu yazı geçerlidir. Bunlar, senden önceki yirmi ekibin aynı duvarlara çarparak öğrendikleri.

## 1. Taban ve belgeler
- Dalın **`wip/birlesik42`** üstüne açıldı: hareket, duruş, kol, eşya, **yeni ışık** (`scripts/level/isik.gd`), yeni ağız ve dış çizgisiz görünüm hazır. Envanterdeki `sayfa_*.jpg` ESKİ ışıkla çekildi. İlk işin bugünkü karelerini bu tabandan çekmek; "önce" karen odur.
- `docs/_ajan/ortak/`: `SARTNAME.md` (dış mekân dili, ölçü, malzeme), `KARAR_1…4.md`, `isik_hedef.jpg`, `EK6_ORNEK.md` (büroya yazılan ışık notu; iç mekân ekipleri kalıp olarak okusun). `mstrbought` deposunu yine de klonlayacaksan: `git clone --depth 1 -b claude/vigilant-dirac-q0wd2q …`; ana dalında bu belgeler yok.
- Çizgi (kontur) bütün oyunda kapandı; görev yazındaki "ters kabuk çizgisi" maddesi kendiliğinden düştü, açma.

## 2. Puanı ne belirliyor
Büro, garaj, yatak odası, sokak ve İstanbul ekipleri 6,5–7,5'te üçer dörder tur takıldı. Her seferinde kök **eşya değil, ışığın miktarı ve yeriydi**. Bu yüzden sıra şu:
1. Kaba biçimler + doğru ölçü (kutu yok) → **hemen ışık**. Işık doğru okunmadan ayrıntıya girme.
2. Kareyi doğrusal parlaklıkta ölç (yüzde 1/5/25/50/75/95/99) ve `durum.md`'ye yaz. İç mekânda iyi çalışan hedef: %5 ≤ 0,007, ortanca 0,065–0,085, %75 0,12–0,17, %99 0,5–0,7. Gece ve lağımda ortanca 0,015–0,03 olabilir ama %99 ≥ 0,45 kalmalı: karanlık, birkaç gerçek ışıkla anlatılır.
3. Gölge güneşle **aynı renkte olmasın**: gölgenin kırmızı/mavi oranı güneşinkinin en çok yarısı. Güneş/gölge 4–6 kat.
4. Kapalı yerde seken ışık şart: karanlık köşe siyah değil, komşu yüzeyin rengini alır.
5. Her karede tek bir yıldız: göz önce oraya gitsin (en aydınlık geniş yüzey ya da en doygun renk). Doygun renk karenin yüzde birkaçını geçmesin.
6. Işığa karar verirken üç ayrı yorum pişir (yarım boy), iki kör eleştirmene yan yana göster, kazananı tam boy pişir.
7. Aynı kusur iki tur üst üste yazılırsa ayar değiştirmeyi bırak, o parçayı biçim + doku birlikte baştan yap.

## 3. Eleştirmen ne görür, onu yakala
Tekrarlayan doku, eş boy ve eş aralık, düz levha, tek tona boyanmış yüzey, dikişsiz bez, havada duran parça, temas gölgesiz ayak, pırıltısız metal, plastik parlaklık, köşesi kırık pahsız kenar, boş 3–4 m'lik yüzey, tek tip ağaç ve kişi. Her tura çıkmadan bu listeyle kendi karene tam boy bak.
Eleştirmene boş sahne gösterme: komşu yerler ve gök kadrajda olsun.

## 4. Teknik tuzaklar (hepsi bir ekibe gün kaybettirdi)
- Compatibility ALBEDO ve EMISSION'u sRGB sayar: gölgelendiricide doğrusal değer yazarsan iki kez dönüşür. Çarpım katmanları: `docs/_ajan/ortak/EK6_ORNEK.md` ve `mekan_model.gd`.
- Gölgeli ışık ayrı geçişte sRGB'de toplanır. Karakterler `isik.gd` ile düzeldi; dış mekân malzemen `dis_isik.gd` kalıbını kullansın (`git show origin/wip/halic39:scripts/world/ist/dis_isik.gd`).
- EMISSION > 1 olan ince parça kenar yumuşatmayı kaybeder (alev, lamba teli): dış kenarını 1'in altına indir.
- CUSTOM0 (RGBA8) yalnız x'i geçirir. Dokuma ve ince çizgili dokuda S3TC blok izi çıkar: BPTC.
- Ağırlıklı normal LOD üreticiyi bozar: normalsiz ikinci ağ (`*_u.glb`) ya da LOD kapalı.
- İs rengi × sıfır gök payı = simsiyah delik: is hiçbir zaman mutlak siyah olmaz.
- `fog_mode`'u `fog_density`'den ÖNCE ayarla. Köşe rengiyle is kenarı bulanık çıkar; kenarı dokuyla yırt.
- Bileşen döndürülünce verilmemiş gölgelendirici değişkeni dünya sıfır noktasında lamba olur: bütün `uniform`ları ver.
- git otomatik temizliği diski doldurabilir: `export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=gc.auto GIT_CONFIG_VALUE_0=0`.

## 5. Dosya sınırı
Yalnız görev yazındaki bölüm ve yer dosyaları + kendi yeni dosyaların. Ortak dosyalara (`props.gd`, `look.gd`, `isik.gd`, `mekan_model.gd`, `person.gd`, `g_deri*.gd`, `rig.gd`, `game_state.gd`) DOKUNMA; gerekirse `durum.md`'ye "ANA OTURUMA İSTEK" diye yaz, beklemeden sürdür. Dört ekibin dosyaları ayrık: F1 `camp_day.gd`, `camp.gd`, `chapter10b.gd`, `chapter8y.gd` · F2 `byz_city.gd`, `chapter10a.gd`, `chapter10h.gd`, `chapter23.gd` · F3 `chapter10l.gd`, `chapter21.gd`, `chapter21o.gd` · F4 `hardware_store.gd`, `monday.gd`.
- **F1:** P11'in ordugâhı oyuna `wip/halic39` `scripts/world/ist/halic3d.gd` içinde bağlandı ve 18B'de 8 aldı: çadır, sancak, ateş ve dizimi oradan al, yeniden yapma. Dumanı düz daire olan yer `ordugah_ocak.gd` 122/152/167 ile `scenery.gd` 432: ikisi de senin kapsamında.
- **F2:** Tekfur cephesi P12'nindir (`wip/ist3d-p12`, `devir/ist3d/p12/cikti`). Saray avlusunun arkasındaki eski evler sonradan P4'ünkülerle değişecek; onlara dokunma.
- **F3:** kapalı yer, ışığı en çok belirleyen iş bu. Oyuncunun mumu canlı kalır; ama taşı ve toprağı mumun önünde ezik görünmesin diye pişmiş kapanma + küçük seken payı ver.
- **F4:** `wip/garaj-atolye` ve `wip/sokak-atolye` bu haftanın en iyi hatları; onların `malz.py`/`pisir.py`'sinden başla.

## 6. Teslim düzeni
- İlk **görünen** adımı (bir yer, dürüst puanıyla) ilk 6 saatte gönder; mükemmeli bekleme. Sahibine önce/şimdi gösterilecek.
- Her turda `kare/turN/` ve `kare/once/` aynı bakışlardan, aynı adlarla.
- Bu dalda `docs/_kanit_*/GOZ_*.md` adıyla notlarım gelir: her adımdan önce `git fetch` yapıp bak.
- Dört çekirdekte aynı anda en çok bir pişirme + bir oyun koşusu. Bellek dolarsa pişirme ölür, sessizce boş doku kalır: dosya boylarını denetle.
- Bitmeden durma, soru sorma, bekleme. Puan sahte olmasın: 6 ise 6 yaz.
