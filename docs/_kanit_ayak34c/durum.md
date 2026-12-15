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

## Faz 0: TAMAM

## Faz A: başarım, merdiven, dönüş
### Başarım (26'da ölçülen döküm, `AYAK34PROF=1`)
- GAyak'ın G34b'deki pahalı kısmı **görünen ağın zemini** (`Unclip.mesh_floor_y`): sorgu başına ~150 µs, kare başına
  ~40 sorgu. Nedenleri: (1) 8 m'lik aday ızgarasında sorgu başına ~180 aday ağın kutusu betikle sınanıyordu,
  (2) 103 büyük ağ (zemin, deniz, sur) her sorguda, (3) aday liste her 10 sn'de baştan (find_children 30–40 ms + kurulum:
  100–150 ms'lik takılma), (4) kişi başına önbellek kalabalıkta işe yaramıyordu.
- Düzeltmeler: 2 m aday ızgarası + büyük ağlar 16 m'lik ikinci ızgarada (aday 180 → ~20); liste 30 sn'de bir ve
  ARTIMLI (bilinen ağ atlanır), yer değiştiren ağın kutusu sorguda tazelenir (26'nın yükselen dolgusu); ağ önbelleği
  bütün kişilere ortak (10 cm, 1 sn); uzak (> 15 m) ya da seyrek kişide ucuz kip (yalnız bilek ışını), 8–15 m'de burun/
  topuk/kesit yalnız önde basamak varken, salınan ayak 20 cm'de bir; basamak kesiti 41 → ~27 ışın ve sonucu önbellekli.
- Ara ölçüm (26, tek koşu): GAyak + IK **6121 µs** (taban35 5731, G34b 8312–12239), betik 80,8 ms (taban35 82,4).
### Merdiven
- G34b kesiti yalnız burun/topuk YÜKSEK basamağa girince çalışıyordu; burun aşağı basamağın üstüne taştığında
  "kenarın üstünde" sayıp tabanı olduğu yerde bırakıyordu (inişte burun 20–35 cm boşta). Artık taşmada da kesit.
- Kesit çözümsel: 4 cm'lik kesit + kenarların ikiye bölmeyle inceltilmesi (0,5 cm), düzlük başına bileğin en iyi yeri;
  basamak ayaktan kısaysa ayak dışa döndürülür (en çok 26°). Ayak boyu ağdan (ayak kemiğine < 0,5 ağırlıklı ama
  bileğin altındaki köşeler de: asker çizmesinin topuğu baldıra derili, ölçüden 3–4 cm uzundu).
- Ölçü (deney sahnesi, `tests/_ayak34c/olc.sh`): G34b → şimdi; burun taşması (en büyük) iniş Nihat2 19,8 → ~2–4 cm,
  Fatih 20,7 → 1–2 cm, asker 30,2 → 0–4 cm; çıkışta topuk taşması asker 6,8 → 2,2 cm; taban üstte oranı en az ≥ 0,84–1,0.
### Açılış ve duruş
- Açılış: modelin ilk karelerinde animasyon bağ pozundan boşta pozuna karışırken G34b ayakları ilk karenin evine
  kilitleyip adımı 1 sn erteliyordu (sahne açılışında bir bacak 40 cm yana açık). Karışım bitene dek ayak animasyonda
  (kıpırdayan ayak yere değmez), kilit sonra. Denetimde modelin ilk 0,5 sn'si ayrı sınıf (`_acilis`, ADAY; raporda sayılır).
- Duruşta erim: boşta animasyonda düz bacağın bileği öbür ayağın en alçak yerinden yukarıda; iki ayağı da yere
  bastırınca leğen 4–8 cm iniyor, dizler kırılıyordu: duran ayak yetişemediği kadar en çok 2,5 cm yükselir (ortak kısmı leğen).
- Diz: animasyonun bacağı düzken IK'nın diz düzlemi belirsizdi (boşta sol diz ayağa göre 95° içe): animasyonun dizi
  az sapmışsa diz yönü gövdenin önüne karışır.
### Dönüş
- Yerinde dönüşte önce dönüş yönündeki ayak, sonra öbürü, sırayla (eşik 0,6); iniş açısı 0,5 sn ileri (en çok 46°).
- Yürürken: salınan ayak basan ayağın kendi yanında, yanal en az 10 cm (sol/sağ uyluk başlarından). Fatih yürürken
  dönüşte çapraz kare 3 → 1, yanal en az −6,5 → −6,6 cm (tek kare); Nihat2/asker 0.
