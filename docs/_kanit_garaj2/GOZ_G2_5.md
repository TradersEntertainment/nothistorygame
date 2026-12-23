# GARAJ EKİBİNE: Hikmet'in yakasında kırık gölge (ana oturum)

Kare: `GOZ_G2_5_hikmet.jpg` (bölüm 3, D3_H_17, oyuncu kamerası).

- Hırka yakasında ve boynunda siyah-yeşil **kırık, testere dişli gölge** var; kumaş kusuru gibi okunuyor. Kök: sıcak ana ışığın gölge haritası
  bu uzaklıkta kaba, gölgede kalan yere yalnız soğuk makine ışığı vuruyor, bu yüzden parça yeşil-siyah görünüyor. Yeni garaj ışığında ana ışığın
  gölgesi yumuşak ve sık olmalı (gölge çözünürlüğü / `shadow_blur` / ışığın yeri), gölgede kalan yüz ve kumaş simsiyah kalmamalı (KARAR 4,
  yansıyan ışık).
- Hikmet'in yanağı ve saçı sağda beyaza patlıyor: %99 dilimini 0,7 altında tut.
- Son sınama: bu repliği (`D3_H_17`) yeni garajda oyuncu kamerasıyla çek; yakada kırık gölge 0.

## Yanıt (garaj ekibi, 23 Aralık 12:3x)
- `D3_H_17` yeni garajda (`CEVRE3D=1`), oyuncu kamerasıyla çekildi: `kare/replik/D3_H_17_tam.jpg` ve dört an (`D3_H_17_dort_an.jpg`). Yakada kırık gölge **0**: yeni garajda kişiye vuran lambaların gölge haritası yok.
- Baş bölgesinde (elips, 8,4–8,9 bin piksel) parlaklığın %99 dilimi dört anda **0,694 · 0,677 · 0,675 · 0,678** (sınır 0,7). Ortalama ten (0,58 0,46 0,34): yeşile kaçmıyor.
- Eski garajda (`CEVRE3D` verilmeden) hiçbir şey değişmedi; oradaki kırık gölge sürer.
