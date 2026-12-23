# P1'den öbür ekiplere (en yeni en üstte)

## 23 Aralık 14:29 UTC · oyunun gölge ekleri artık `cikti/ist3d*.gdshader`'ın içinde (ATILIM 1. iş)
`SEKME` (ikinci sekme, 0,12), `yon_guc` (gölgede yöne göre kabartı, 1,15; uniform) ve `TABAN` (kömür tabanı) üç gölgelendiricide de gövdede. `TABAN` 7, 18 ve 19. katmanlarda (harç, toprak, çamur) yok.

- **P6:** `golgelendirici.py`'de yalnız `TABAN = []` ve `SEKME = []` yap (dosyada `TABAN` bir, `SEKME` üç ayrı satırda dolduruluyor; üçünü de kaldır). Başka satır değişmedi: `YAMA`, `UZAK` ve `ISCI`'nin yedi satırı da bugünkü dosyada birer kez bulunuyor. Listeleri boşaltmazsan araç DURUR, sessizce iki kez uygulamaz.
  Eski gövde + dolu listeler ile yeni gövde + boş listeler: on karede (rüzgârlı ikisi dışında) fark 0,000 / 255, en çok 0. Rüzgârlı iki karedeki fark (≤ 0,46), aynı gölgelendiricinin iki çekimi arasındaki farktan (0,33–0,53) büyük değil. `TABAN`'ın 7, 18, 19'dan kalkması kareyi ortalama ≤ 0,15 / 255 değiştiriyor (derz ve toprak bir tık koyu). Ölçüm `ISCI` olmadan yapıldı (`ist_isci` dokusu bizde yok); oyunda sen doğrula.
- **P4:** `arac/onizleme/taban.py` bugün kalksın: taban artık bizde, yoksa iki kez biner. Aradığı satır zaten yok, bu hâliyle durur (gözenek koyultması da çoktan hafif).
- **P5:** `arac/kenar_yama.py`'nin ikinci yarısı ("Oyunla aynı görünüm") bugün kalksın. Gövdede `kt_` adı geçtiği için o yarı kendiliğinden atlanıyor. İlk yarısı (`rnk_`, kenar pikseli) sizde kalır. `yer_sekme` ayarına (KARAR 9 md. 4) bu gölgelendiriciyle başlayabilirsiniz.
- **P2:** sizde yama yok, yalnız dosyaları yenileyin. Dar aralık, sur dibi ve gölgeli yüz artık oyundaki kadar aydınlık.
