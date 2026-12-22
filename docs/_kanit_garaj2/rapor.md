# GARAJ2 raporu (ana oturuma)

## Senden istenenler / bilmen gerekenler
- **`mekan_model.gd` değişmedi, değişiklik de istemiyorum.** `garaj_model.gd` gölgelendiricisini `MM.KOD_IC` metninden türetiyor (`_yerine`). `KOD_IC`'de şu satırlar değişirse `push_error` basar: `vec3 L = (…is0…is1…is2…)`, `L = doy(L);`, `vec3 g = LIGHT_COLOR`, `(L + dolgu * o.r)`, `varying float kes;`.
- **`mirror.gd` değişti (küçük, geriye uyumlu).** Yeni `oran` değişkeni (varsayılan 0,5 = eski davranış) ve `eskit()` işlevi (kırık köşe, kenarda dökülmüş sır, pahlı kenar, tam çözünürlük). Yalnız garaj çağırıyor; başka aynalar aynı.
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

Bunlar pişmiş ağlara değmez (katman 15/14). Kişinin yerdeki gölgesi zemin gölgelendiricisinde: iskeletin bacak, gövde ve pabuç kemiklerinden kapsül gölge (makineden ve tezgâh lambasından) + temas. En çok iki kişi.

## Bilerek değiştirilenler
- Tezgâh lambası (−3,20 · 2,06 · −0,36)'ya kaydı: abajur ve ampul oyuncu karesinde bütün görünür.
- Rafta/tezgâhta duran dört oyun eşyasının **yalnız görünüşü** garajda küçültüldü (zeka küpü 0,62; koli bandı 0,66; termos 0,80; kolonya 0,85). Etkileşim kutuları ve yerleri aynı; eldeki hâlleri değişmedi.
- Makinenin çekirdeği (`_core`) aynı düğüm; malzemesi düz beyaz yerine kaynayan nane ışığı.
- Kepenk önünde yerde tebeşir çizimi: makinenin taslağı ve 1453 – 1977 – 2026 çizgisi (yalnız rakam, çeviri gerekmez). Hikâye açısından sakıncası varsa `malz2.py: zemin2()` içindeki "tebeşir" satırları silinip `zemin` yeniden pişirilir.

## Değiştirilemeyenler
- Hikmet'in durduğu yer ve konuşma kamerası sabit; oyuncu karesinde makinenin sol yarısını örtüyor.
- Hikmet'in gözlerinin gözlük ardında koyu kalması ve kollarının duruşu kadro modelinin işi (bu görevin dışında).
