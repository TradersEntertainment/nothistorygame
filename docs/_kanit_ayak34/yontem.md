# G34 — yöntem (yere basma)

## Dosyalar
- `scripts/npc/g_ayak.gd` (YENİ): GDeri modelinin ayak yerleştirmesi (kilit, yordamsal adım, zemin, leğen). Bacak IK'sı
  GDeri'nin `_ik`'i (iki kemik), hedefleri bu modül kurar.
- `scripts/npc/g_deri.gd`: alt gövde ayrımı (`_bacak_anim_mi`, `_wa`), hız/adım eşlemesi (`_hiz34`, `_animasyon`),
  kök hareketli animasyon (`_olc_anim`, `_hip_sabitle`), GAyak çağrıları (`_ayak34_hazir`, `_ayak34_uygula`), `_denetle`
  ayak bölümü gerçek zemine göre, tanı (`AYAK34DBG=1`, `AYAK34DBG_AD=<model adı başı>`) ve başarım (`AYAK34PERF=1`).
  Kol, el, jest, okuma, dizgin, yüz bölgelerine dokunulmadı.
- `scripts/npc/ayak_denet.gd`: AYAKKAYMA denetimi (`AyakDenet.gderi`).
- `scripts/npc/unclip.gd`: `floor_hit` (floor_y'nin aynı ölçüsü + yüz normali).
- `tests/_ayak34/`: `tara.sh`/`bir.sh` (bütün bölümler taraması), `tablo.py` (önce|sonra tablosu), `sahne.tscn/.gd`
  (8 durum × 3 kişi deney sahnesi, iki kamera, temas işareti), `video.sh`/`video_bir.sh` (Godot --write-movie 30 fps →
  mp4, 12 karelik şerit), `serit.py`, `sokak.tscn/.gd` (oyun içi sokak figüranı videosu).

## Alt gövde ayrımı
Katman 1'de (yalnız yürüyen/duran) bacak zaten animasyondan. Katman 2'de (konuşma, jest, eşya, bakış, kilit…) eskiden
bacak da bebekten geliyordu; şimdi `_bacak_anim_mi()` doğruysa bacak modelin kendi animasyonundan + GAyak'tan, üst
gövde (omurga, kollar, baş) eskisi gibi bebekten. Bacağı gerçekten kullananlar bebekten kalır: oturma ve bağdaş
(Rig.SEATED), çömelme/diz çökme/iş duruşları (COKUS_IS), binme, yüzme, yatma, tırmanma, ölü (Ayak.KAPSAM_DISI), duruş
takımı (DurusKit), eğik/devrilen gövde, ata binen, asker pozu "stand" değilse ve bebeğin bacak FK'si dik değilse
(sahne betiğinin tekmesi, adım pozu; yürüyüş yeni bittiyse ya da yalnız yük taşıyorsa sayılmaz).
Katman 2'de animasyon da ilerler; animasyonun yazdığı üst gövde kemikleri her karede yeniden dinlenmeye/bebeğe yazılır
(kalça konumu dinlenmede: kolların eşyaya uzanan IK'sı eskisi gibi). Leğenin inişi kollardan önce uygulanır.
Animasyon bacağına geçiş anında olur; GAyak ayakları modelin bir önceki karedeki ayaklarından kilitler (karışım
ayağı kaydırırdı). Bebeğin bacağına dönüş 0,2 sn karışımla.

## GAyak
- **Duruş (kip 1, boşta animasyonu; 0,35 m/sn altı yavaş hareket de):** iki ayak ebeveyn uzayında (taşıyıcı: gemi,
  kayık) kilitli. Ayağın animasyondaki yeri ("ev") 11 cm'den uzaklaşınca, ayak evine göre 35°'den çok dönünce, bacak
  erimini aşınca ya da IK hedefe 1,2 cm'den fazla yetişemeyince o ayak adım atar: 0,26 sn, dolgun kavis (en az 5 cm),
  iniş yeri hızla öngörülür; aynı anda tek ayak. Yerinde dönüş ve yavaş yürüyüş böyle adımlarla olur.
- **Yürüyüş (kip 2, walk/run):** animasyonun ayağı en alçak noktasına (model birimi 0,012) inince basar, o yer
  kilitlenir; kilitliyken bilek topuk kalkışı kadar yükselir (yatayda yerinde), ~5 cm kalkınca bırakılır. Kilit kopunca
  (32 cm) kalan fark 0,26 sn'de kavisle söner (yerde sürünmez). İki ayak birden havada kalmaz.
- **Hız eşlemesi:** kişinin kendi hızı (kök konumu, 0,08 sn). Yürüyüşte adım boyu hızla kısalır (en çok %45), kadans adım
  boyuyla; koşuda iki kattan hızlıysa adım uzar (en çok %60). Adımın doğrultusu hızın doğrultusu (yan yürüyüş, 100°'den
  geride geri geri). Adım boyu/doğrultusu 0,25 sn'de yumuşak değişir.
- **Kök hareketli animasyon** (yeniden üretilen Fatih'in walk/run'ı): ölçümde bulunur (kalçanın yatay gidişi > 0,25 birim),
  kalça yatayda sabitlenir, doğal hız kalçaya göre ölçülür.
- **Zemin:** ayak başına ışın (Unclip.floor_hit), taban ortası + topuk + burun. Eğimde taban normale döner (≤ 24°).
  Basamak kenarında kenar üç ışınla bulunur, ayak tümüyle tek basamağa alınır. Salınan ayak yüksekteyken 25 cm önüne bakar
  (basamağa çarpmaz). Kökün 35 cm altındaki çarpışma zemin sayılmaz (çarpışmasız döşeme, kenar); boşluğun üstündeki ayak
  köke doğru çekilir.
- **Leğen:** model alçak ayağın zeminine iner/çıkar (−45/+30 cm), ayak bacağın erimini aşmayacak kadar; inişte hızlı.
- **Başarım:** ışın yalnız kameraya ≤ 25 m ve görünen kişide (denetimin menzili); ötekinde zemin modelin taban düzlemi.
  Kilit/IK yalnız iskeleti o karede güncellenen kişide (GDeri seyreltmesi).
