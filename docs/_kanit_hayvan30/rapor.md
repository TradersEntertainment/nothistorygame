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
(tam paket ve koşular aşağıda; koşu bitince doldurulur)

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
Disk: modeller pakette zaten vardı (13 GLB, 9,7 MB). Yeni dosya: 2 gölgelendirici, 2 betik.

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

## 6. Model iste
`model_iste.md`: kedi, tavuk (KARAR 2), eşek, keçi, köpek, deve (yeniden iskelet), araba atı.
