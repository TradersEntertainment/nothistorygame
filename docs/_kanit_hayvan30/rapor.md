# G30 — Hayvanlar gerçek modellerle: rapor

Dal `wip/hayvan30` (taban `wip/hayvan30-taban`). Ayrıntılı ölçüm: `olcum.md`, envanter: `envanter.md`, model isteği:
`model_iste.md`, ilerleme: `durum.md`. Kareler `kare/` (studyo: tür kareleri; bolum: bölüm kareleri; esya: koşum modelleri;
`sahip_*`: sahibine seçilmiş kareler).

## 1. Hedef tablosu

| Madde | Sonuç | Kare / kanıt |
|---|---|---|
| 1. Ortak katman `HayvanModel` | `scripts/npc/hayvan_model.gd`: tür→model, gerçek ölçek (etkin H = modelin cidagosu), **hiza** (Tripo gövde ekseni 2–28° dönük → +Z), dinlenme pozu, yürüyüşe karışma, **ayak kilidi** (yol–zaman tablosu + yanal düzeltme), soluma/kuyruk/baş (otla, böğür), yatma, eyer ve gem noktası, boyunduruk noktası, don/örtü boyama, gece dolgusu. `HAYVAN=0`/`--hayvan=0` kapatır, `GMODEL=0` da. | `olcum.md`, `kare/studyo/*` |
| 2. Yakın hayvanlar | `Horse` (Sultan'ın atı Fatih binince `at_sultan`), `Ox` (lie/bellow/lean/OxBody aynı), kızak öküzleri (`slipway`), 10 devesi, İstanbul yakın katmanı (modele geçen türde model; eşek/köpek/kedi KAL), 28o `_bake_ox` modeli atlar. `Goat`, `Cat`, `Chicken` prosedürel (KAL). | `kare/studyo/*_sonra_*`, `kare/bolum/*` |
| 2a. At, binici | Eyer, örtü, gem, dizgin modelin içinde. Binici GDeri iskeletinden kalibre edilir; eyer–kalça −0,7 / +1,7 cm, el–dizgin 0 cm (avuca giden deri kayış). Binici eyer kemiğinin hareketiyle taşınır. | `kare/studyo/binici_*`, `kare/bolum/34o_*`, `26_kapi_sultan_*` |
| 2b. Araba/kağnı | Boyunduruk `edirne_okuz_boyunduruk` boyun üstünde (35o, 28o, kızak); 35o arabaları `kagni2` (15. yy kağnısı; dönen tekerlek ağdan ayrılır). `okuz_arabasi` seçilmedi (1:1:1 iri çizgi araba). | `kare/bolum/35o_konvoy_*`, `2_sonra_*`, `kare/esya/*` |
| 2c. Kedi, tavuk | KARAR 2: prosedürel kalır; `model_iste.md`. | — |
| 3. Uzak/çoklu | `CanliKit.birikim` modele yönlenir: köşe rengine pişmiş model, katman tavanı 1500/400/120 (ordugâh Bld, hipodrom, `Scenery` at sıraları, 28o uzak sürü). İstanbul katmanı tür başına `m_<tür>` (at, koyun): `ist_hayvan` gölgelendiricisi, dokulu iki kareli ağ (yürüyüşte iki adım karesi, otlamada baş), 400/120 üçgen. Ayrıntı kitaplığı: modele geçen türler model, kalanlar canli_kit (kutu gövde kalktı). Önbellek `user://crowd_cache`, tuz = betikler + gölgelendirici + model baytı. | `kare/bolum/28o_*_uzak_*`, `24_*` |
| 4. Ölçek ve oturma | Ölçek = H / cidago (hizalı, dinlenme pozu); dinlenme pozunda en alçak köşe y = 0; zemin eğimi AyakHayvan ile. | `olcum.md` |
| 5. Denetim | `denetim17`: derili ağda kemik pozundan en alçak nokta, `icice` denetimi, `KESIN["hayvan"] = true`. | §3 |

## 2. Tür → model

| Tür | Model | Ölçek (H) | Animasyon | Nerede | Not |
|---|---|---|---|---|---|
| at | at_sipahi | 1,66 m → ×2,367 | yürüyüş, ayak kilidi (kayma ≤1,3 cm) | Horse (32o, 34o, 35o, 36b, kum), Scenery at sıraları, ordugâh, hipodrom, İstanbul katmanı | don ve örtü boyanır |
| at_sultan | at_sultan | 1,66 → ×2,394 | aynı (≤1,5 cm) | Fatih'in bindiği Horse (26, 28o, 29, 32o, 34o) | boyasız |
| öküz | okuz | 1,48 (kızak 1,5) → ×2,216 | aynı (≤1,2 cm), yatma | Ox (28o, 35o konvoy ve konak), kızak (2), ordugâh, 28o uzak sürü, ayrıntı | boğa tipi, hörgüçlü |
| koyun | koyun | 0,70 → ×0,948 | aynı (≤0,8 cm), yatma | ordugâh, ağıl, hipodrom, İstanbul katmanı (otlayan küçükbaş) | |
| deve | deve | 1,78 → ×2,175 | yalnız durağan/yatan | 10, ordugâh | yürüyüşü bozuk; yatışta bacaklar diz çöker gibi |
| manda, katır | manda, katir | 1,38 | yürüyüş (≤2,6 / ≤1,7 cm) | oyunda kullanım yeri yok | |
| eşek, keçi, köpek, yük atı | — | — | — | prosedürel (canli_kit) | iskelet/klip kusuru → `model_iste.md` |
| kedi, tavuk | — | — | — | prosedürel | KARAR 2 |

## 3. Testler
Tam paket `tests/run_tests.sh`, 4 parça (`SHARD=k SHARDS=4`), `MAXFPS=20`, GDeri açık, `KESIN["hayvan"] = true`.

| Tur | Durum | Sorun | Ne yapıldı |
|---|---|---|---|
| 1 | 459 koşu, CIKIS 1/1/0/0 | 26 ve 26o gedik rampasında at havada (`VISAUDIT float`, 3 satır); `KUMKATALOG FAIL kayit=15` (at bağ kutusu derili ağda kemik pozunu görmüyordu); yük altında yarım yüklenmiş yüzey dizisinden `SCRIPT ERROR` (1); 3. bölüm açılışında `YUKLEMEAUDIT_KESIN` (4 paralel soğuk başlangıç; tek başına ADAY 3,9 sn, HAYVAN=0 ile 3,4 sn) | toynak teması (`_temas_guncelle`, 4 ışın), gerçek `custom_aabb`, katalog denetiminde CPU derileme, boş dizi korumaları; tekil koşular temiz |
| 2 | 459 koşu, CIKIS 1/1/0/0 | iki tavuk `VISAUDIT icice` (7 `=form`, 10z `=fire`): tavuk katının ya da başka tavuğun içine yürüyordu | `chicken.gd` gezinmesi katıdan ve öbür tavuklardan (0,35 m) kaçar. **Not:** bu düzeltme 2. tur koşarken yapıldı (kural ihlali; tur karışık sayıldı) |
| 3 | dondurulmuş durumda (83f8ea19), 458/459 koşu PASS (CIKIS ?/0/1/1) | 43o `=bad`: tavuğun gagası/kuyruğu kümes katısında (`VISAUDIT icice`; 2. tur düzeltmesi yalnız gövde ortasına bakıyordu); 15 `=people` çıktısız bitti (çökme; tek başına 2/2 PASS, hayvan yok); `CITYCHECK` 24'te bir noktada sivil 7 (eşik 8; rastgele yerleşim, 1. ve 2. turda aynı noktada 8–13; tek başına PASS); parça 0 makine yeniden başlayınca paket sonu z-fight taramasında kesildi | tavuk gövde denetimi orta + gaga + kuyruk (0ed4a387); yeniden: 43o `=bad` ×2, 43o, 7 `=form`, 7, 10z `=fire` PASS ve VISAUDIT 0; city_check PASS; z-fight 62 sahne temiz |

Tekil yeniden koşular (düzeltmeden sonra, temiz): 26 `hold3`, `hold23`, `isidore`, `council_bad`; 26o, 26o `turgut`, `turgut_bad`; 7 `byzcell`; 10z `fire`.
Hayvanlı bölümler tek tek (GDERI=1, MAXFPS=20): 2, 10, 24, 26, 28o, 29, 32o, 34o, 35o, 36b PASS, VISAUDIT 0.

Hayvanlı bölümler toplu (son durum 0ed4a387; 31 bölüm × 2 koşu model açık + 1 koşu `HAYVAN=0`, 4 paralel, `MAXFPS=20`):
**93/93 AUTOTEST PASS**. Model açıkken bulgu: 36b'de bir kez `GORUNMEZZEMIN` (kuşatma ovasının çoklu ağ katısı,
oyuncu zemini; hayvanla ilgisi yok, tek başına 3/3 temiz). `HAYVAN=0` (eski prosedürel hayvan) koşularında yeni
denetim eski kusurları yakalar: 26 ve 26o gedik rampasında prosedürel at 0,48–0,83 m havada, 2'de kızak öküzü
kızak katısının içinde. Bunlar model yolunda (toynak teması, hiza) yok; ön tanımlı yol model olduğundan paket düşmez.
Z-fight taraması (paket sonu, 62 sahne) temiz.

## 4. Başarım, yükleme, disk
Aynı bakıştan (bolum_kare, 1600×900, yazılımsal GL) önce (HAYVAN=0) → sonra:

| Bakış | çizim | üçgen |
|---|---|---|
| 35o öküz yakın 3/4 | 751 → 277 | 506 k → 804 k |
| 35o öküz yan | 406 → 149 | 410 k → 645 k |
| 2 kızak öküzü 3/4 | 1497 → 1418 | 2,12 M → 2,35 M |
| 2 oyuncu | 6003 → 5865 | 8,96 M → 9,14 M |
| 28o yakın | 3645 → 3566 | 5,96 M → 6,05 M |
| 28o 70 m | 840 → 784 | 1,43 M → 1,43 M |
| 34o atlı 3/4 | 367 → 201 | 829 k → 990 k |
| 29 Sultan 3/4 | 372 → 324 | 466 k → 509 k |
| 24 İstanbul oyuncu | 1477 → 1487 | 3,15 M → 3,16 M |
| 24 İstanbul 70 m / 300 m | 2834 → 2826 / 1779 → 1760 | 3,12 M → 3,09 M / 3,45 M → 3,43 M |

Çizim çağrısı hiçbir bakışta artmadı (yakın planda prosedürel hayvanın parça başına ağı yerine tek derili ağ). Üçgen
yakın planda arttı (model 5–8,5 bin üçgen; canli_kit ≤1 400); uzakta katman tavanıyla eşit.
Yükleme (sıcak önbellek, tek koşu, açılış evresi `YUKLEMEAUDIT` toplamı / en uzun boşluk; model açık → `HAYVAN=0`):

| Bölüm | yükleme | en uzun boşluk |
|---|---|---|
| 2 | 11,8–13,9 sn → 12,2–12,7 sn | 1,20–1,54 → 1,15–1,27 sn |
| 10 | 11,2–11,4 → 11,1–11,2 sn | 1,30–1,36 → 1,28–1,29 sn |
| 26 | 10,4–11,4 → 9,2–9,3 sn | 1,15–1,39 → 1,06–1,09 sn |
| 28o, 35o | açılış satırı yok (eşik altı); bölüm süresi 27–29 → 25–26 sn, 65–67 → 66 sn | — |

Fark yalnız 26'da belirgin (+1,2–2,1 sn: Sultan atı ve sipahi atlarının ilk derili ağ kurulumu); boşluk +0,1–0,3 sn.
Soğuk önbellek (betik/gölgelendirici değişince tuz değişir, pişmiş ağlar yeniden kurulur): 4 paralel soğuk koşuda
3. bölüm açılışı `YUKLEMEAUDIT_KESIN` verdi (1. tur); tek başına ADAY 3,9 sn (HAYVAN=0 3,4 sn).
Disk: modeller pakette zaten vardı (13 GLB, 9,7 MB). Yeni dosya: 2 gölgelendirici, 2 betik. Pişmiş ağlar
`user://crowd_cache`'e (Crowd düzeni, md5 adlı; bu makinede bütün kalabalıklarla birlikte 153 MB) yazılır; tuz
değişince eski girdiler silinmez (Crowd'un mevcut davranışı).

## 5. Hâlâ kötü olanlar
- Deve, keçi, köpek, eşek iskeletleri kusurlu (bacak zincirleri karışık ya da eksik): yürüyen türler prosedürelde; deve
  yalnız durağan, yatışı tam değil (bacak zincirleri yanlış kemiklere bağlı).
- Ön ayarlı yürüyüş tırıs benzeri, ayak 4–9 cm kalkar; dinlenme pozuyla geçiş 0,3–0,4 sn karışım (geçişte ilk adımda
  birkaç cm kayma; kararlı yürüyüşte ölçüt içinde).
- Binici yürürken adımın tepe karesinde eyer–kalça +5,7 cm'ye çıkabiliyor (tek örnek).
- Modelli öküz boğa tipi ve geniş: yoke aralığı (±0,75) aynı kaldı; boyunduruk kayışları derinlikte ayrı ölçekli.
- Öküz ve at tonları eski canli_kit renkleriyle eşlemek için hedef renk doğrusal ile sRGB değerinin ortasında; sıcak ışıklı
  sahnelerde kahve tonlar turuncuya yakın.
- İstanbul katmanında köpek ve yüklü eşek eski eşek ağıyla (KAL); at ve koyun modelden.
- Prosedürel yol (`HAYVAN=0`) yeni denetimde düşer (26/26o at havada, 2 öküz kızakta); yalnız ön tanımlı model yolu temiz.
- Tavuk (prosedürel) kümeste katıdan ve öbür tavuktan kaçar; doğuşta katının içindeyse çıkmasına izin verilir.
- Tam paket 3 turda temiz bitmedi: her turda bulunan tür düzeltildi ve tekil olarak doğrulandı, ama son düzeltmeden
  sonra tam paket yeniden koşulmadı (yalnız ilgili bölümler + hayvanlı bölümler 93/93).
- 15 `=people` bir kez çıktısız bitti ve `CITYCHECK` 24'te sivil sayısı bir kez eşiğin altına indi (rastgele); ikisi de
  hayvanla ilgisiz görünüyor, tekrarda temiz.

## 6. Model iste
`model_iste.md`: kedi, tavuk (KARAR 2), eşek, keçi, köpek, deve (yeniden iskelet), araba atı.
