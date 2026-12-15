# G33b durum: SÜRÜYOR

Dal `wip/agiz33b` (taban `wip/taban35` 9634d267). Görev: konuşan ağız 2. tur — ağız görünür açılıp kapansın, dudak
şekli okunsun.

## Faz 0: TAMAM

- G33 kanıtları okundu (`docs/_kanit_agiz33/rapor.md`, `durum.md`, `kare/`, `video/`, `test/`).
- **Kural düzeltmesi:** G33'ün "çene en çok konuşma açıklığının %60'ı" kuralı (`AGIZ_EN` 0,6 × `AGIZ_SINIR` 0,8 → etkin
  tavan tam çenenin 0,48'i, Tolga/Giustiniani 0,30'u) bir ölçüt gevşetmesi değil, **yanlış bir tasarım kuralının
  düzeltilmesi** olarak kaldırıldı. Yerine ölçülmüş, model başına tavan: `cene_a` (aşağıda).
- **Açıklık ölçüsü** `tools/agiz/aciklik.py`: yüzlü GLB'ye oyundaki pozun aynısı (sayfa.py POZ = g_deri_yuz.gd POZ;
  doğrusal deri) uygulanır, önden yüz boyu ≈ 400 piksel olacak ölçekte z-tamponlu çizilir; ağız ortasındaki sütunlarda
  (köşeler arası orta %20) dudaklar arasında GÖRÜNEN ağız içi + diş pikseli / 400. Bıyığın örttüğü açıklık sayılmaz.
  Yüz boyu (alın–çene) dört bağımsız kestirimin ortancası (kaş–ağız/0,43, göz–ağız/0,37, göz arası×2,9,
  göz–çene ucu/0,62): Tripo yüzleri biçemli, tek oran (ör. çene ucu) sakallı/sarıklı modellerde yanıltıyordu.
- Önce tablosu (tutulan, vurgulu vizem; G33 pozları): `test/aciklik_once.txt`.
- Önce şeritleri ve videoları: bu tabanın ağız kodu G33 sonundakiyle AYNI (G34 yalnız ayak); G33'ün "sonra"
  çekimleri `kare/once/`, `video/once/` olarak alındı.
- **Bulunan taban hatası:** `halil2` (Çandarlı Halil) yüzünün G31 nirengisi ağzı SARIĞA koymuştu (konuşunca sarıkta
  delik açılıyordu, yüz kıpırdamıyordu; `kare/halil2_sarik_once.png`). Bkz. Faz A.
