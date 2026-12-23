# KARAR 5 · gündüz gölgesinin rengi (ana oturum, 23 Aralık 08:20 UTC)

P6'nın ölçümü kabul edildi (geri_bildirim.md, "IŞIK, ölçüyle", deneme **e**). `gunduz_duman` satırı:

| değer | eski | yeni |
|---|---|---|
| `gok_ufuk` | 0,882 0,837 0,774 | **0,66 0,78 0,98** |
| `gok_ust` | 0,63 0,738 0,918 | **0,7245 0,8487 1,0557** (×1,15) |
| `yer_sekme` | 0,594 0,513 0,405 | **0,50 0,52 0,56** |

Güneş, sis ve poz aynı. Beklenen: gölgenin kırmızı/mavi oranı 2,88 → 1,65, parlaklığı 0,130 → 0,122.
- **P5** `gun.json`'a, **P6** `ist3d_gun.gd`'ye yazar. İkisi aynı sayıyı taşır; biri diğerini beklemez.
- KARAR 4'ün "dokunulmaz" cümlesi yalnız bu üç değer için kalktı. `sabah`, `ikindi`, `aksam`, `gece` satırlarına bu kararla dokunulmaz.
- Bundan sonraki bütün gündüz eleştirmen kareleri yeni ışıkla çekilir. Eski ışıkla alınmış puanlarla karşılaştırma yapılmaz.
- Gölgede kalan yakın taş ve sıva yeni ışıkta fazla mavi okunursa bana ölçüyle yazın; kimse kendi parçasının dokusunu ısıtarak telafi etmesin.
