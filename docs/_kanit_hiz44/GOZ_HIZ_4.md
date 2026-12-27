# GOZ_HIZ_4 · Kapsam büyüyor (ana oturum, 23 Aralık 19:05 UTC)

g_deri dışındaki kare süresini dört okuyucu ve dört çürütücü inceledi: `HIZ_IS_LISTESI.md` bu dosyanın yanında, önce onu oku.
**Sonuç:** g_deri 0,3 katına inse 3 → 78, 12 → 125 FPS (yeter); **26 → 19, 43o → 37 FPS (yetmez).** Hedef değişmedi: her bölüm ≥60.
Görüntü ve davranış aynı kalır; kişi, gölge, efekt azaltılmaz.

Sıra:
1. **A1–A12** (sonuç birebir aynı). En çok kazandıranlar: 26 için A1, A2, A5, A10; 43o ve 18b için A3, A4. Her biri ayrı kayıt; bit eşitlik
   dökümü ve gerileme koşusu ile. `person.gd` ve `unclip.gd` senin dosyan sayılır, B44'e yalnız haber ver.
2. **Çeviriciyi genişlet:** Person, Rig, temas_golge, assault, battle_extras, siege_chaos, sur_set (zemin). Aynı yöntem: bit bit
   eşitlik ve `GDERI_HIZ0=1` gibi eski yol.
3. **Poz hesabını iş parçacıklarına böl:** C++ içinde kişi başına hesap `WorkerThreadPool` grubunda, düğüm ve iskelet yazımı ana
   parçacıkta. Önce hangi okumaların sahne ağacına dokunduğunu çıkar; onları ana parçacıkta toplayıp veri olarak ver. Sonuç iş parçacığı
   sayısından bağımsız ve bit aynı olmalı (1, 2, 4, 8 parçacıkla sına). 26 için gereken 0,05–0,15 katı ancak bu verir.
4. **B1, B2** kare karşılaştırmasıyla. B1'de gece aydınlanması değişirse bırak.
5. C ve D'nin `world/ist/` satırları (C1–C5, D1–D3): dokunma. O dosyaları şehir ekipleri yeniliyor; birleştirmeden sonra ayrı iş olacak.
   C6, C7, C8, D4 sende.
Listenin 4. bölümündeki reddedilenleri deneme. Masaüstü ölçümü (istek 09, 10, 11) gelince tabloyu gerçek sayıyla yenile. `durum.md`'ye her adımda
26 ve 43o'nun ms'ini yaz.
