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
  delik açılıyordu, yüz kıpırdamıyordu; `kare/halil2_sarik_once_sonra.png`). Bkz. Faz A.

## Faz A: (sürüyor)

- `lip_sync.gd POZ`: çene sütunu artık vizemin DOĞRUDAN açıklığı (tutulan, vurgulu vizemde `poz()` bu değeri verir):
  A 1,0 · E 0,52 · I 0,44 · O 0,78 · U 0,62 · ORTA 0,28 · DIS 0,18 · F 0,12 · m/b/p 0. Kök eğri (`pow 0,5`) kalktı;
  hece şiddeti 0,55+0,45g → 0,78+0,22g; zarf yalnız kısar. Ünsüz birlikte söylemede en çok 0,40 (yarı açık salınım).
  `LipSync.statik_poz()` = `tools/agiz/statik_poz.json` (Python ölçü araçları oyunla aynı pozu ölçer; AGIZBIRIM denetler).
- `g_deri_yuz.gd`: `AGIZ_EN` (0,6) kalktı; çene ağırlığı = vizem çenesi × model `cene_a`. `cene_a`
  (`tools/agiz/cene_a.py` → `olcu.json` → `veri.py` → `g_deri_yuz_veri.gd`): A pozunda yakın karede dudak arası /
  yüz boyu = 0,078 olacak tam çene oranı (0,35–1). `agiz_sinir()` artık bu değer; Tolga/Giustiniani 0,5 istisnası
  kalktı (Tolga diş bandı da açıldı; Giustiniani köşe dişi yüzünden dişsiz kalır).
- Şekil: `agiz_e` köşe ötelemesi (−0,02, 0,03, 0,12) → (−0,03, 0,04, 0,18) ipd (E/I'de köşe yana); O/U çenesi büyüdü
  (O dikey oval okunsun). Köşe sınırları (`kose_o/kose_e`) yeni pozlarla 156 modelde yeniden hesaplandı; YENİ
  `kose_g`: çene açıkken gülümseme köşesi (s1977_kadin'in G33'ten kalan 14→20 piksellik taşması buradan).
- `halil2`: yüzsüz kaynak geçmişte yok (yüzle üretilmiş). `tools/yuz/yuzsuz.py` yüzlü GLB'den yüzsüz kaynağı geri
  kurdu (yüz kemiği payları Head'e, ek üçgenler ve yüz kemikleri söküldü); elle nirengiyle (`olcu.json` elle:
  ağız/burun/göz/kaş) `tools/yuz/yuz.py` yeniden koştu. Ağız artık yüzde (`kare/halil2_sarik_once_sonra.png`).
  Eski kesiğin sarıkta küçük açık kıymıkları kalıyor (dokuları sarığın astar adasından; onarım denemesi daha kötüydü).
