# G34c durum: SÜRÜYOR

Dal `wip/ayak34c` (taban `wip/ayak34c-taban` b6ce1fda = G34b sonu + kaftan astarı). G34b kanıtları: `docs/_kanit_ayak34b/`.

## Faz 0: G34b kanıtları, taban ölçüleri, ölçü ve işaret aracı
- G34b rapor/durum/yöntem/puan okundu; merdiven ve dönüş şeritlerine bakıldı.
- Karşılaştırma kopyaları (disk sınırlı, tam klon yok): `tests/_ayak34c/kopya.sh <commit> <dizin>` (her şey çalışma
  ağacına bağlantı, yalnız `scripts/` altında commit'ten farklı dosyalar commit'ten; `.godot/imported` bağlantı).
  `k35` = taban35 9634d267, `k34b` = b6ce1fda.
- Başarım (bu makine, `tests/_ayak34/basarim.sh` + `tests/_ayak34c/basarim_ozet.py`: açılış ölçümü atılır):
  taban35 26: betik 82,4 ms, GAyak+IK 5731 µs; G34b 26: 84,5–114,6 ms, 8312–12239 µs (iki koşu; oynak).
- Ölçü aracı `tests/_ayak34c/olcu.gd` (sahne `OLCU34C=1`), koşucu `tests/_ayak34c/olc.sh`, özet `olcu_ozet.py`: taban
  modelin AĞINDAN derilenmiş köşelerle (sağ ayağın derisi baldıra da bağlı: kemik çerçevesi görünen ayağı vermiyor).
- Temas işareti aracı (`tests/_ayak34/sahne.gd`): işaret taban ortasında, yalnız basılı (tabanın en alçak noktası zeminin
  2,5 cm içinde ve ayak yatayda durgun) ayakta. Taban ve son çekim aynı araçla.
- Yeni deney durumları: `inis` (merdivenden iniş), `yurudon` (yürürken 90° dönüş), `hiz` (`--g34-hiz=`).
- **Bulunan hata (açılış):** modelin ilk karelerinde animasyon bağ pozundan boşta pozuna karışırken GAyak ayakları ilk
  karenin evine kilitliyordu; her sahnenin açılışında duran kişi ~1 sn bir bacağı yana açık (40 cm) duruyordu. Düzeltildi.
