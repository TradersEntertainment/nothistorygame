# Üsküdar ve Kız Kulesi: devam notu (23 Aralık, 19:15 UTC)

**Durum.** Köy (105 ev, mescit, rıhtım, kuyu, ahır, bağ) ve Kız Kulesi (v2 + eski dünya) kurulu, `--semt` bayrağı arkasında. Eksik: `semt_arsa` FAIL (su=2), gece kareleri yok, son sıva tonu değişikliği karede görülmedi.
Dosyalar: `scripts/world/ist/semt/ozel_uskudar{,_kati,_veri}.gd`, `ozel_kiz_kulesi{,_eski}.gd`; araç `docs/_kanit_semt/s3/arac/uskudar/`.

**Sıradaki üç adım**
1. `su=2`: iki nokta rıhtım (e=2882 n=1974) ve ahşap iskele (e=2841 n=1969) kutusunun denizdeki köşesi; suda durmaları doğru, işaretleri eksik. `ozel_uskudar_kati.gd`de `ix` ile kurulan iki `_kutu` ayrı bir `StaticBody3D`ye alınır, ona `set_meta("su", true)` ve `set_meta("semt_carp", "Uskudar_kati")` verilir (`tests/_ist/semt_arsa.gd:55-57` bunları okur). Denenmedi. Sonra:
   `godot --headless --path . res://tests/_ist/semt_arsa.tscn -- --semt=hepsi --semt-arsa=1 --ayrinti=1`
2. Sıva tonu: `ozel_uskudar.gd` `SIVA` + `ton` (evden eve sıva; iki katlı aşı kırmızısı evlerin üçte ikisi açılır). Yalnız sözdizimi denetlendi. Gündüz/akşam yeniden çekilir; bugünkü 16 kare bu değişiklikten ÖNCE.
3. Gece kareleri (8) çekilir, 24 kare tamamlanır: pencere ışığı, kule ateşi ve sudaki yolu, gece zemini.

**Komutlar** (depo kökünden; `GODOT=` 4.4.1 yolu; `kit=` VERME, `kit_vekil.gd` P15/P16'yı bilmez, köy kurulmaz)
- Kare: `GODOT=<godot> SURE=5000 docs/_kanit_semt/s3/arac/kos.sh kamera=docs/_kanit_semt/s3/arac/uskudar/kamera.json out=<klasör> ozel=uskudar,kiz_kulesi isik=gece kare=g1,g2,t60,deniz,kayik,m120,m500,kus sec=uskudar,kiz_kulesi ustune=1 en=1920`
- Hafif sahne + yer denetimi: `GODOT=<godot> SURE=900 COZ=960x540 docs/_kanit_semt/s3/arac/kos.sh -s res://docs/_kanit_semt/s3/arac/uskudar/hafif.tscn kamera=docs/_kanit_semt/s3/arac/uskudar/kamera.json out=<klasör> en=960 denet=1` (eski dünya: `horn=1`)
- Kanca, başsız: `godot --headless --path . res://docs/_kanit_semt/s3/arac/uskudar/kanca.tscn -- --semt=uskudar,kiz_kulesi_damalis --semt-arsa=1`
- Yer verisi: `veri_yaz.py`, sonra `yer_yaz.py`; girdiler `arac/uskudar/veri/`. İçlerindeki yollar scratchpad'e bakar. `egim.py` ayrıca `h.raw` ister (konmadı): `IstGeo.h`, float32, 501×621, 1 m adım, z −900…−400, x 640…1260.

**Ölçüler** (hafif sahne, gölgesiz, sıva değişikliğinden önce): g1 48 çizim / 214.419 üçgen; g2 55 / 235.323; t60 59 / 173.478; Kız Kulesi yakın 12 / 7.097, uzak 11 / 926. Yer denetimi 8.505 nokta: suda 0, gömük 0, havada 0; form 12'ye en yakın parça 9,82 m; kendi .res 0 bayt.
Ölçülmedi: Üsküdar'ın uzak yükü (11 köy evi eklendikten sonra), form 10 ve 12 uçuş menzili (`flight_check` koşmadım).

**Kendi puanım** (hedef 8): Üsküdar gündüz 6,5, akşam 5; Kız Kulesi gündüz 7 (önceki turun karesinden), akşam 6,5; gece puansız. Son 16 kareden 7'sini açtım: g2 ×2, t60 gündüz, deniz akşam, m120, kayık ve m500 akşam. Öbür 9'una bakılmadı.

**Bilinen kusurlar**
- Rıhtımın kara kenarında iki toprak dişi taşı kesiyor (t60 gündüz, sol arka); akşam yansıması hâlâ duvardan turuncu (m500, kayık).
- Akşam zemini kızıl kahve (ortak zemin); çınar gövdesi akşam bembeyaz; geniş yamaç boş ve tekdüze, form 12'nin 6 m çevresi boş.
- Köy dışında eski kutu evler ve top ağaçlar sürüyor; denizde eski kadırgalar; bağ omcaları küçük; ahır önünde rampa yok.
- Form 10'un kapağı kulenin içinde ve avlunun 0,201 m altında (eskiden de öyle; dokunulmadı).

**İstekler.** S1: `dunya.gd` `_karsi_kiyilar` köy alanındaki (SINIR + 75 m) kutu evleri, `_kiz_kulesi` eski çizimi kalıcı bıraksın; bugün kurucu dışarıdan gizliyor. S2: `horn_world.gd:1083` çevresindeki eski kule çizimi kalkabilir. P12: iskele modelinin kara yüzü yok, duvarı biz ekledik. `yer_uskudar.json` yalnız kayıttır; `yer_s3.gd`ye konursa köy iki kez çizilir.
