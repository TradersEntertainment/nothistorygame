# GARAJ2 raporu (ana oturuma)

## Senden istenenler / bilmen gerekenler
- **`mekan_model.gd` değişmedi, değişiklik de istemiyorum.** `garaj_model.gd` gölgelendiricisini `MM.KOD_IC` metninden türetiyor (`_yerine`). `KOD_IC`'de şu satırlar değişirse `push_error` basar: `vec3 L = (…is0…is1…is2…)`, `L = doy(L);`, `vec3 g = LIGHT_COLOR`, `(L + dolgu * o.r)`, `varying float kes;`.
- **`mirror.gd` değişti (geriye uyumlu).** Yeni `oran` (varsayılan 0,5 = eski davranış), `dik` ve `eskit()` (kırık köşe, kenarda dökülmüş sır, pahlı kenar). `dik` açıkken yansıma kamerası cama dik bakar ve yakın düzlemi camın kendisidir: kepenk açıkken komşu bina aynayı simsiyah kapatıyordu, artık sokak görünüyor; kapı karesinde çizim 348 → 298. Yalnız garaj `eskit()` çağırıyor; başka aynalar aynı.
- **tr() anahtarı yok:** "YÜKSEK GERİLİM / TEHLİKE — DOKUNMA" levhası. Türkçe ve İngilizce dokusu hazır (`levha_renk`, `levha_en_renk`; dil `en` ise İngilizcesi yüklenir). Koli, kavanoz, dergi, not, "HEDEF YIL", GÜÇ/FAZ/DEVİR yazıları yalnız Türkçe: eşyanın kendi yazısı sayıldı.
- **Yazı tipleri OFL** (Oswald, Caveat, Patrick Hand, Courier Prime); yalnız dokuya basıldı, oyuna yazı tipi dosyası eklenmedi.

## Kişi ışığı (garajda)
`kisi_isik.gd` değişmedi. Ayarlar `garaj_model.gd` içinde:
| Lamba | Yer | Renk | Güç |
|---|---|---|---|
| floresan (oyunun) | oyunun yeri | `cfdde6` × 0,72 | oyunun gücü (titremesi aynı) |
| tezgâh spotu (oyunun) | −3,20 · 1,97 · −0,36 | aynı | aynı |
| TezgahKisi | −2,6 · 1,7 · 0 | `ffa850` | 2,6 (parıltı 0,35) |
| MakineKisi | 0,75 · 1,85 · −0,75 | `4fe6cc` | 5,0 × makinenin gücü (parıltı 0,25) |

Bunlar pişmiş ağlara değmez (katman 15/14). Kişinin yerdeki gölgesi garajda YOK: `wip/isik36`'nın `temas_golge.gd` / `temas_esya.gd` dosyalarından gelecek (birleştirmede `isik.gd` bağlar). Kanıt kareleri bu iki dosya yalnız küçük deneme projesine konarak çekildi.

## Bilerek değiştirilenler
- Tezgâh lambası (−3,20 · 2,06 · −0,36)'ya kaydı: abajur ve ampul oyuncu karesinde bütün görünür.
- Rafta/tezgâhta duran dört oyun eşyasının **yalnız görünüşü** garajda küçültüldü (zeka küpü 0,62; koli bandı 0,66; termos 0,80; kolonya 0,85). Etkileşim kutuları ve yerleri aynı; eldeki hâlleri değişmedi.
- Makinenin çekirdeği (`_core`) aynı düğüm; malzemesi düz beyaz yerine kaynayan nane ışığı.
- Kepenk önünde yerde tebeşir çizimi: makinenin taslağı ve 1453 – 1977 – 2026 çizgisi (yalnız rakam, çeviri gerekmez). Hikâye açısından sakıncası varsa `malz2.py: zemin2()` içindeki "tebeşir" satırları silinip `zemin` yeniden pişirilir.

## Değiştirilemeyenler
- Hikmet'in durduğu yer ve konuşma kamerası sabit; oyuncu karesinde makinenin sol yarısını örtüyor.
- Hikmet'in gözlerinin gözlük ardında koyu kalması ve kollarının duruşu kadro modelinin işi (bu görevin dışında).

## Kepenk açık hâl (yalnız Bölüm 1, `outside = true`)
- Sokağın ışığı eşikten girer (gölgelendiricide açıklığın katı açısı + sokak lambasının kepenk çıtasıyla kesilen şeridi, kolilerin gölgesi); eşiğin içi ıslaktır ve karşı yakayı yansıtır.
- Lambanın yeri ve yansıma görüntüsü sokağın kendi dosyalarından okunur: önce 2. sürüm (`sokak/sokak2.json`, `sokak/yn_cephe.webp`), yoksa ilk sürüm (`yerlesim.json`, `yansi_karsi.exr`). İkisi de yoksa uyarı yazar, ışık girmez.
- **SOKAK 2 dalının düzeltmesi gerekiyor (`wip/sokak-atolye` a3e3e5cd3):** `cephe` modeli garajın içine taşıyor. `S_cephe`'nin 9 köşesi garajın tavanında (x ±1,275 · y 3,12 · z 1,87) kırmızı bir kiriş gibi görünüyor; pencere ve kapı çerçevelerinin arkası da ön duvarın iç yüzünden (z 3,0) dışarı çıkıyor: lastiklerin ardında lacivert levhalar, el arabasının yanında mor çerçeve. Doğrusu, modelde z < 3,06 kalan yüzlerin silinmesi. Kanıt karelerini çekebilmek için **yalnız küçük deneme projemdeki kopyaya** şu satırı koydum (nesne ve cam gölgelendiricisinin `fragment()` başına):
  `if (dn.z < 3.06 && dn.z > -3.0 && abs(dn.x) < 4.0 && dn.y > 0.0 && dn.y < 3.25) discard;`
  Bu düzeltme yapılmadan iki dal birleşirse Bölüm 1'de taşma görünür.

## Doku sıklığı (GARAJ2_ek1, madde 6)
`siklik.py`: altı kameranın gördüğü yüzlerde sıklık × uzaklık = "1 m'den px/m" (hedef 600, panel 1200), ekran alanıyla ağırlıklı.
Eski `SIKLIK` günlük satırı dörtgenlerin yalnız ilk üçgenini sayıyordu, yaklaşık √2 kat düşük gösteriyordu; düzeltildi.
Ölçüm (en seyrek %10 / ortanca): `sag`: raf eşyası 1169/1400, makine 825/1160, panel 1385/2401 · `panel`: panel 1269/2153, raf eşyası 1212/1426, makine 789/1002. Tavan 537/552 (hedefin biraz altında, düz yüzey).
