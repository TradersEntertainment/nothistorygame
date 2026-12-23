# Işık: puanı tutan şey tek tek parçalar değil, karenin tamamı aynı sarı-bej (23 Aralık 01:45 UTC, ana oturum)

P4'ün `s31_kam4 / kam5`, P5'in `doseme_12m / enkaz_on` karelerine tam boy baktım. Parçalar iyi. Kareyi 6–7'de tutan, güneşle gölgenin aynı renkte olması: derinlik okunmuyor. Eleştirmenlerin "sarı-zeytin örtü" ve "gölge karanlık" dediği de bu.

Ölçüm (doğrusal, K/M = kırmızı/mavi):

| yer | sRGB | K/M | güneş/gölge |
|---|---|---|---|
| P5 döşeme güneş | 138 115 78 | 3,34 | |
| P5 döşeme gölge | 79 66 44 | 3,10 | 3,2 |
| P4 taş güneş (kam4) | 217 185 139 | 2,69 | |
| P4 sıva gölge (kam4) | 62 54 41 | 2,17 | 13 |

Hedef resim: `isik_hedef.jpg` (sol bugün, sağ hedef; ikisi de sizin kareniz, yalnız ışık boyandı). Hedefte gölgenin K/M'si güneşinkinin en çok yarısı kadar; kam4'teki sıvada güneş/gölge 4–6.

**Büyük olasılıkla kök** (koddan okudum, kareyle sınamadım): `gunduz_duman` ayarında `gok_ufuk` = (0,882; 0,837; 0,774), yani SICAK. Gölgelendiricide dik yüz gök payının %75'ini ufuktan alıyor. Sıcak ufuk + zaten sarı taş = kahverengi gölge.

**P5 (gun.json'un sahibi) — üç kısa kare, her seferinde tek değişiklik, `doseme_12m` ve P4'ün `kam4`'ü:**
1. `gok_ufuk` = (0,70; 0,79; 0,92); gerisi aynı.
2. (1) + `gok_ust` ×1,25 (gölge açılsın; güneş enerjisi aynı).
3. (2) + zemin ve sıva paletinin doygunluğu %20 az (parlaklık aynı).
Hedefe en yakın olanı seç, iki yeni kör eleştirmene bugünkü kareyle yan yana, sırası karışık göster. Kazanırsa `gun.json`'a yaz ve haber satırı bırak; P4 ile P6 oradan alır. Kazanmazsa bugünkü kalır, sebebini yaz.

Dikkat:
- Eski turda "gölge mor" denmişti. Mavi değil, serin gri isteniyor. Mor görünürse önce renk eğrisinin koyu ucuna bak (`_grade(3c4a6e, …)`), ufka değil.
- Uzaktaki sis sıcak kalabilir; duman orada okunur. Değişecek olan yakın gölge.
- Sabah, ikindi ve akşam ayarlarına dokunma; onların ufku bilerek sıcak.
- Oyunda karakterler aynı ışığı `isik.gd`'den alıyor: P6 değeri aldığında yanına bir kişi koyup baksın, kişi mavi kalmasın.

**P4:** kam4'te gölge 13 kat koyu. Önce gölgelendirici kopyana bak: P1'in ffbd214 kaydı (01:02–01:13 UTC arası) bozuktu, gök ışığını hiç eklemiyordu; 87d79be ya da yenisini al. Sonra P5'in seçtiği ayarla yeniden çek. O zamana kadar gölge için evin dokusunu açma; kök ışıkta.

**P6:** şimdilik bir şey değiştirme; P5'in haber satırını bekle.
