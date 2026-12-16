# G33d durum: SÜRÜYOR

Dal `wip/agiz33d` (taban dd549464 = G33c sonu + YUZTEST üçgen eki sınırı 600). Görev: konuşan ağız 4. tur — OYUNDA
OKUNAN konuşma (genlik, diş yayı, O/U, simetri, uzak kamera).

## Faz 0: TAMAM

- G33c kanıtları okundu (`rapor.md`, `durum.md`, `kare/sonra/`, `inceleme/`, `test/cekim/*.csv`); Fatih ve Theodoros
  şeritlerine tam boy bakıldı.
- **Genlik ölçüsü** `tests/_agiz33d/genlik.py`: "çene ağırlığı" TAM A'YA GÖRE (vizem ölçeği, A = 1): oyundaki etkin çene
  min(w_agiz_ac · konusma, cene_a) / cene_a. Kare sınıfı: o anda (akış konumu, öndenliksiz) hizalama çizelgesindeki
  vizem. Ölçüler: ünlü çene ortancası, a/e/o %90 dilimi, ünsüz ortalaması, m/b/p ±50 ms kapalı, sessizlik 150 ms,
  ses–ağız ilintisi, ünlü–ünsüz–ünlü dizisinde ünsüzdeki en küçük çene / komşu ünlü tepeleri (`vcv`, kapanmaya gidiyor
  mu). İki kip: `cekim` (oyun içi çekimin CSV'si) ve `sim` (lip_sync.gd poz()'unun Python kopyası, sabitler dosyadan;
  300 rastgele satır).
- **Kök 1 (genlik) — G33c'nin okuması YANLIŞTI:** CSV'deki `cene` sütunu `w["agiz_ac"]` = vizem çenesi × cene_a /
  konusma (konuşma çarpanı _uygula()'da sonradan çarpılır). Fatih (konusma 2,55, cene_a 0,718) için 0,257 etkin olarak
  0,257 × 2,55 / 0,718 ≈ **0,92 × A**: tepe açılıyor. Asıl sorun ORTANCA: ünlü karelerinin çoğu yarı açık.
  Önce (G33c çekimleri, `test/genlik_once_oyun.txt`):

  | Çekim | ünlü ortanca | a/e/o %90 | ünsüz ort. | ilinti | vcv |
  |---|---|---|---|---|---|
  | Fatih 43o | 0,40 | 0,72 | 0,21 | 0,64 | 0,56 |
  | Fatih 12 | 0,46 | 0,87 | 0,34 | 0,60 | 0,72 |
  | Fatih 10a | 0,35 | 0,81 | 0,26 | 0,48 | 0,66 |
  | Hikmet 3 | 0,60 | 1,00 | 0,28 | 0,82 | 0,38 |
  | Nihat 10a | 0,44 | 1,00 | 0,25 | 0,56 | 0,70 |
  | Tolga 10a | 0,32 | 0,79 | 0,36 | 0,18 | 0,35 |
  | Theodoros 23 | 0,33 | 0,84 | 0,26 | 0,48 | 0,75 |
  | Giustiniani 26 | 0,50 | 0,99 | 0,45 | 0,33 | 0,32 |

  Benzetim (300 satır, `test/genlik_sim.txt`): önce ünlü ortanca 0,434, kayıpsız (o anki vizem pozu) 0,62. Kayıpların
  payı: ses zarfı (0,2 + z: ünlünün kendisinde bile kısıyordu) −0,055; 25 ms öndenlik + ±35 ms birlikte söyleme (ünlüler
  kısa: ortanca 70 ms, %25'i ≤ 40 ms; sesin son çeyreğinde ağız sonraki ünsüze dönmüş) −0,05; vurgu (0,78 taban) −0,01;
  ayrıca E/I pozu (0,52 / 0,44) ünlü ortancasını E düzeyine sabitliyor. Yüz güncelleme seyreltmesi yok (`_karistir`
  vizemde doğrudan), Fatih'e özgü bir kısma yok (konusma × cene_a doğru).
- **Kök 2 (simetri / "diş tek yanda"):** `tests/_agiz33d/simetri.py` (önden önizleme): köşe sol/sağ farkı Fatih 0,007,
  Hikmet 0,008, Theodoros 0,090 (göz orta çizgisine göre; Theodoros dokusunda ağız yüzün ortasından kayık). Önden açıklık
  simetrik: oyundaki "tek yana kayık" büyük ölçüde çekim açısından (yakın kamera 0,25 rad yandan) + diş yayının dar ve
  yanlara 0,30 ipd geri kaçması: hafif yandan bakınca yayın bir yanı cebin yan duvarının (derin sıra yanda 0,8 daralıyor)
  arkasına düşüyor.
- **Kök 3 (dişler):** diş yayı yarı genişliği ağız yarı genişliğinin 0,50 (dis_ayar ile ≤ 0,58); görünen diş sütunları
  açıklığın 0,31–0,47'si, ortadaki %60'ta diş görünen sütun 0,51–0,80 (Fatih 0,55, Hikmet 0,51).
- **Kök 4 (O/U):** köşe çarpanı G33c'de "köşe hiç piksel eklemesin" kuralıyla seçiliyordu: Fatih'te O'da 1–6 piksellik
  (dudak çokgeninin 1 px dışında tek cep pikseli) kıpırtı köşeyi 0,15'e, geniş köşeyi 0'a indiriyordu. Ayrıca O pozunda
  açıklık yüksekliği/genişliği 0,34–0,43 (kutu).
- **YUZTASMA yeni tanım** (`tools/yuz/tasma_denetim.py`): (b) = ağız içi pikseli, aynı açı ve pozda ağız içi gizlenmiş
  yüzün (deri + kapak) siluetinin VE pozlu dudak halkası köşelerinin dışbükey zarfının (dudak dış hattı) dışında; eski
  (b) `eski_b` yan sütunda (`TASMA_ESKI=1` eski tanımı ölçüt yapar). `tools/agiz/tasma_vz.py` önden/3–4, profil (yeni),
  profil (eski), kapalı sütunları. Vizem pozları artık `statik_poz.json`'dan okunur (elle kopya kayıyordu).
  Önce (G33c GLB'leri, `test/tasma_vz_once.txt`): toplam 2 491 = önden/3–4 2 247 (roma_lejyoner 1 351,
  asker_yeniceri_mavi 227, baltaoglu 157), **profil 48 (eski tanımla 30 126)**, kapalı 196. Profilin yeni tanımda
  kalan tek modeli roma_lejyoner (nirengi yanlış).
