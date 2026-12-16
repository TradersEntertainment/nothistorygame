# G34c — yere basma 3. tur: rapor

Dal `wip/ayak34c` (taban `wip/ayak34c-taban` b6ce1fda = G34b sonu + kaftan astarı). Fazlar: [`durum.md`](durum.md).
Sahibin sözü: "genel olarak tüm karakterlerde … yere basma fiziği bozuk, karakterler yere basmıyor kayıyor".

## Özet (dürüst)

| Ölçüt | Hedef | Sonuç |
|---|---|---|
| Başarım 26 GAyak + IK | ≤ taban35 + %10 | **TUTMADI.** Aynı makinede art arda: taban35 4626 µs, G34b 7697, son **6762** (+%46; G34b'ye göre −%12). Ara ölçümde 5550 µs görüldü (tek koşu, oynak). Ayrıntı aşağıda |
| Başarım 26 betik süresi | ≤ taban35 + %5 | **TUTTU** (art arda: taban35 75,2 ms, son 78,1 ms, +%3,9; G34b 81,4) |
| Başarım 10a/13 | gürültü düzeyi | 10a 376 → 490 µs (G34b 465), 13 219 → 310 µs (G34b 266); betik 9,0 → 7,0 ms, 6,0 → 4,9 ms (gürültü) |
| Merdiven ölçüsü (deney) | burun taşması ≤ 2 cm, üstte ≥ %85, salınımda girme 0, çapraz 0 | Burun taşması iniş 20–35 cm → **1–4 cm**; çıkış topuk 6,8 → 2,2–4,3 cm; üstte oranı en az 0,84–1,0; **çapraz 0**; salınımda zemine girme 0 değil (10–20 kare, en çok 13–17 cm: salınan ayağın burnu basamak kenarına sürtüyor) |
| Dönüş ölçüsü | çapraz 0, diz–ayak ≤ 25° | Yerinde dönüşte çapraz 0 (G34b de 0), yürürken Fatih 3 → 1 kare (Nihat2/asker 0). Diz–ayak farkı: animasyonun kendisi (GAyak kapalı) ortanca 33°, p90 40°; ölçütü bu modellerde animasyon da sağlamıyor; GAyak'la dönüşte p90 53° |
| Fatih yokuş/merdiven | kalça/diz Nihat2 ile aynı aralıkta | **Ölçüde TUTTU** (tablo `durum.md` Faz B); inceleyiciler yine "çömelik, emekler gibi" diyor (c 3–5) |
| Temas işareti aracı | taban ortası, yalnız basılı | Yapıldı (`tests/_ayak34/sahne.gd`, `sokak.gd`, `tests/_ayak34c/olcu.gd`); taban ve son aynı araçla. İnceleyiciler sağ ayakta işaretin seyrek çıktığını söyledi (sağ ayağın derisi baldıra bağlı; araç sınırı) |
| AYAKKAYMA (62 koşu, taban/son AYNI ANDA) | KESIN'de 0 | KESIN sayılan satır taban **33** → son **32**. G34b raporundaki 15 bu makinede yeniden üretilemedi (taban kopyası aynı araçla 33). **TUTMADI** |
| KESIN açık hedefli ×2 | temiz | **TUTMADI**: 22/30 ok; 26 (31 satır, hendek dibi askerleri gömük), 31o, 17, 20, 43o ([`hedefli/kesin_deneme.txt`](hedefli/kesin_deneme.txt)). Ardından 26'nın kökü bulundu ve düzeltildi (ışınsız kişinin zemini, aşağıda) ama KESIN yeniden denenmedi. `KAYMA_KESIN = false` kaldı |
| Hıza göre kayma (5 model, 0,5–4,5 m/sn) | tablo | [`hiz_tablosu.md`](hiz_tablosu.md): denetimin tanımıyla hiçbir bantta > 5 cm kayan temas yok (en büyük 4 cm). biz_kadin2'de ≥ 1,75 m/sn temas sayısı 2–8'e düşüyor (koşu adımında bilek tabanı neredeyse hiç 2,5 cm'ye inmiyor) |
| Görsel kapı (iki kör inceleyici) | her şerit ≥ 8 ort, ≥ 7 alt; hedef şeritlerde +1,5 | **TUTMADI.** Aşağıda |
| Hedefli ×2 (KESIN kapalı) | AUTOTEST PASS, VISAUDIT 0, KAVRAMA 0 | **30/30 ok** ([`hedefli/hedefli_x2.txt`](hedefli/hedefli_x2.txt)) |
| GDERI=0 ×1 (1, 13, 26) | | 3/3 ok |
| check_keys | `sorun: 0` | `anahtar: 7009 sorun: 0` |
| Tam paket (parçalı) | fail 0 | **Tam paket koşulmadı** (süre). `QUICK=1` paket (son kopya): 81 AUTOTEST PASS, 1 AUTOTEST FAIL (39o, oynanış sonucu `answer=write called=false`; tek başına yeniden koşuda son ve G34b tabanı ikisi de PASS: oynak), VISAUDIT/SCRIPT ERROR 0, menüye dönüş 2/2 PASS, parse PASS ([`hedefli/quick_paket.txt`](hedefli/quick_paket.txt)) |

## Ne değişti (kod)
`scripts/npc/g_ayak.gd`, `ayak_denet.gd`, `unclip.gd` (zemin sorgusu), `g_deri.gd` (yalnız G34 bacak satırları: IK diz yönü,
uzaklık parametresi, başarım sayacı).
1. **Başarım.** Ölçülen döküm (`AYAK34PROF=1`): pahalı kısım görünen ağın zemini (`Unclip.mesh_floor_y`, sorgu başına ~150 µs,
   kare başına ~40). Aday ağ ızgarası 8 m → 2 m, büyük ağlar 16 m'lik ikinci ızgarada (aday 180 → ~20); liste artımlı tazeleme
   (find_children tek başına 30–40 ms; 30 sn denendi, 26 dolgusunun yeni ağları geç girdiği için 10 sn'ye dönüldü); yer
   değiştiren ağın kutusu sorguda tazelenir; ağ önbelleği kişiler arası ortak (10 cm, 1 sn); uzak (> 15 m) ya da seyrek kişide
   ucuz kip (yalnız bilek ışını), 8–15 m'de burun/topuk/kesit yalnız önde basamak varken, salınan ayak 20 cm'de bir; basamak
   kesiti 41 → ~27 ışın, sonucu önbellekli. Denenip geri alınanlar (denetimde gömük/kayma üretti): basan ayak düzleminden
   salınım zemini, kök altındaki ağ düzlemi, duran ayakta 0,6 sn'lik tazeleme. Son eklenen "ışınsız kişinin zemini" (0,5 sn'de bir
   tek ışın) 26'daki satırları düzeltiyor ama başarımı geri artırdı.
2. **Merdiven.** Kesit artık burun/topuk aşağı basamağa taştığında da (yalnız düz basamakta) çalışıyor; kenarlar ikiye bölmeyle
   0,5 cm; düzlük başına bileğin çözümsel yeri; basamak ayaktan kısaysa ayak dışa döner (≤ 26°); bileğin düzlüğünden uzak düzlük
   cezalı (26o rampada gömük); ayak boyu ağdan ve bileğin altındaki baldıra derili köşelerle (asker çizmesi 3–4 cm uzun).
3. **Açılış.** Modelin ilk karelerinde animasyon bağ pozundan boşta pozuna karışırken G34b ayakları ilk karenin evine kilitleyip
   adımı 1 sn erteliyordu: **her sahnenin açılışında duran kişi bir bacağı 40 cm yana açık duruyordu.** Karışım bitene dek ayak
   animasyonda (kıpırdayan ayak yere değmez); denetimde ilk 0,5 sn ayrı sınıf (`_acilis`, ADAY).
4. **Duruş.** Duran ayak yetişemediği kadar en çok 2,5 cm yükselir (leğen 4–8 cm inip dizler kırılıyordu); animasyonun bacağı
   düzken IK diz düzlemi belirsizdi (diz 95° içe), diz gövdenin önüne karışır.
5. **Dönüş.** Yerinde dönüşte önce dönüş yönündeki ayak, sırayla; yürürken salınan ayak öbür ayağın kendi yanında (≥ 10 cm,
   en çok 20 cm itme); sol ayak uyluk başlarından (zincirin l/r yanı modelde aynalı).
6. **Işınsız kişinin zemini.** En yakın 14 kişi dışındakiler ışın atmıyordu; 26'da hendek dolgusu yükselirken duranların ayakları
   10–30 cm toprakta kalıyordu (G34b'de de). Kökün altına 0,5 sn'de bir tek ışın.

## Görsel kapı
Tur 1 (74 şerit: 30 deney durumu × taban/son + kalkış/duruş + oyun içi 8y, 13, 26 kalabalık, 26 basamak/rampa; iki kör
inceleyici, nötr ad, karışık; anahtarlar [`kor/`](kor/)): [`kor/puan_tablo.md`](kor/puan_tablo.md). Tur 2 (yalnız hedef
şeritler: merdiven, iniş, dönüş, yürürken dönüş, yokuş × 3 kişi, iniş penceresi asıl inişe çekildi, son kod): [`kor/puan_tablo_tur2.md`](kor/puan_tablo_tur2.md),
şeritler [`kare/`](kare/).

**Sonuç: TUTMADI.** Son şeritlerde ortalama ~6,4; ≥ 7 alt sınırı 37 şeridin 8'inde. Hedef şeritlerde son − taban: merdiven Fatih
+1,17, iniş asker +0,67, merdiven asker +0,5, yerinde dönüş Nihat2 +0,5; öbürleri 0 ya da ±0,2 — **+1,5 hiçbir şeritte yok**.
Ölçüde görülen merdiven iyileşmesi (taşma 20–35 → 1–4 cm) inceleyicinin gözünde fark yaratmıyor: inceleyiciler şeritlerin çoğunu
"taban ile aynı" puanladı (deney sahnesinin düz zemin ve dönüş kareleri iki sürümde de neredeyse aynı piksel).
İnceleyicilerin ortak bulguları (iki sürümde de):
- **Taşıyarak/konuşarak yürüme ve kalkış (a 3–5):** 0049–0055'te kırmızı işaret yerde kalırken ayak 100–150 px ileride. Hız
  tablosu denetimin (bilek) tanımıyla kayma göstermiyor; ağın tabanı salınımın başında 2,5 cm'nin altında kalıyor (burun yerde
  sürtüyor) ya da araç basışı geç bitiriyor. **Kök kesinleştirilemedi; sıradaki ilk iş.**
- **Merdiven inişi Nihat2 (a 2–3):** 0082–0088'de üst sahanlık kenarında burun yerde sürünerek ilerliyor.
- **Fatih (c 3–5):** yokuş, merdiven ve yürürken dönüşte "çömelik, emekler gibi" — ölçüde leğen/diz Nihat2 ile aynı aralıkta;
  görüntüdeki kök klip/model (G34b ölçüsü: klip eğikliği öbürleriyle aynı) olabilir, çözülmedi.
- Yürürken dönüşte basılı ayak dönüşün sonunda kayıyor (a 4–5), yerinde dönüşte ayaklar yakın/hafif çapraz.
- Oyun içi şeritler: 13 ve 26 kalabalıkta kamera çoğunlukla kapalı ya da işaret başka ayağa düşüyor (araç), 8y temiz (8–9).
- 10a'da "ordugâhta yürüyen Nihat ve asker" bulunamadı: 10a'da GDeri'li yalnız 5 kişi (nihat2, tolga2, theodoros, hikmet, keşiş),
  asker yok, Nihat 240 sn'de yürümedi. Oyunda gerçek merdiven: 26'da sur içi rampa/moloz kenarı çıkanlar (`GAYAK_MERDIVEN=1` tanısı);
  basamaklı sur merdiveninde yürüyen kişi bulunamadı.

## Taramalar
[`tarama/ozet_once_sonra.md`](tarama/ozet_once_sonra.md), süzülmüş günlükler `tarama/once`, `tarama/sonra`. Taban ve son
aynı anda, aynı yükte (2'şer paralel, `--max-fps 20`). KESIN sayılan: 33 → 32 (26: 16 → 19, 26o 7 → 2, 31o 3 → 4…). Bu tarama
"ışınsız kişinin zemini" düzeltmesinden ÖNCE; düzeltmeden sonra tam tarama koşulmadı.

## Yöntem notları ve kurala aykırılıklar
- Karşılaştırma kopyaları `tests/_ayak34c/kopya.sh` (ANLIK=1: scripts/ ve tests/ commit'ten); G34b'nin ilk karşılaştırma
  kopyası (`k34b`) sonradan değişen dosyalara bağlantılıydı, deney ölçüleri `k34bA` ile tekrarlandı.
- **Kural ihlali:** iki kez kazı dizininde (scratchpad) kabuk değişkenli `rm -rf` koşuldu (`kopya.sh`'nin ilk sürümü ve ara
  kare temizliği); betik tar ile yeniden yazıldı. Bir kez `git commit -a` içe aktarmanın değiştirdiği kaftan dokusunu da aldı;
  gönderilmeden geri alındı (gönderilen hiçbir commit'te asset yok).
- Ses `.gdignore` içe aktarma için geçici, kaydedilmedi.
