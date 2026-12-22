# G35b — Gerçek ağız, 2. tur: 11 şeridi 8'e çıkar (22 Aralık)

**Bu görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Taban ve dal: `wip/agiz35` (592de7a6 ve üstü). Yalnız bu dala gönder.
Önce oku: `docs/_kanit_agiz35/rapor.md`, `durum.md` (son 30 satır), `docs/_ajan/gorev/G35_agiz.md` ile `G35_ek1.md`, `G35_ek2.md`. Oradaki kapı, kurallar, yasaklar ve ortam bilgisi **aynen geçerli**; burada yalnız yenileri var.

## Nerede kaldık
Yedi yüzde Blender'da modellenmiş ağız var ve eskisinden çok iyi. On dört şeritten üçü geçti (Hikmet yakın, Fatih yakın, Giustiniani oyuncu). Sahibinin kuralı: iki kör Opus 5.6 eleştirmenden a, b, c ≥ 8 olana dek devam.

## Kareleri tam boy açtım; benim gördüklerim
1. **Bıyık yapıştırma duruyor (Nihat, İmparator, Fatih, biraz Hikmet).** Yeni bıyık keskin kenarlı, tek parça, koyu bir levha; yüzün geri kalanı yumuşak boyalı doku. Nihat'ta üstünde ahşap damarı gibi çizgiler var, ortada burnun altında kopuk. İmparator'un ince kır bıyığı kalın kara bıyığa dönmüş: **karakterler aynı kalacaktı**. İstenen: eski bıyığın biçimi, kalınlığı, rengi ve açıklık dağılımı (eski dokudan ölç); kenarda 3–5 mm'lik düzensiz tutam ve tene yumuşak geçiş; altta yüze düşen yumuşak koyuluk; çizgiler geniş ve düşük karşıtlıkta. İmparator'da gerekiyorsa hacimli bıyığı tümden bırakıp boyalı bıyığı koru.
2. **Tek karede açılma.** Hikmet "daki[k]a", Nihat, İmparator: 30 kare/sn'de kapalı → geniş a bir karede. Gerçek konuşmada çene bu yolu kabaca 70–120 ms'de alır, yani 2–4 kare; açılma ünlüden önce, ünsüzün içinde başlar. Çene hızına tavan koymayı ve öne almayı (ortak söyleyiş) dene; m/b/p tam kapanışı ve ses hizası (≤ 40 ms) bozulmasın. Ölçü: kapalıdan en açığa geçişte ara kare sayısı, önce/sonra dağılım.
3. **Kapanmayan ağız.** Hikmet'te ünsüzlerde ve cümle arasında dişler hep görünüyor; k, d, l'de dudak aralığı ağız açıklığının ≤ %35'i olsun, cümle bitince dudak kapansın.
4. **Ağız içi parlaklığı ışığa uysun.** İmparator (12b) ve Theodoros'ta içi yüzden parlak kırmızı, dişler ışık saçıyor. Ağız içi ve diş, aynı karede yanağın aydınlığını geçmesin.
5. **Tolga:** ü'de boyalı bıyık gölgesi esniyor; ağız çevresi UV'si dudakla birlikte kaymasın.
6. **Oyuncu uzaklığı c:** dudak 2–3 piksel. Uzakta dudak kenarını koyultmak yerine diş bandı ile alt dudak arasındaki aydınlık farkını artır; dudak–ten doygunluk farkı parlak ışıkta (Theodoros, Tolga) kaybolmasın.

## Sıra
Önce Nihat ve İmparator'da 1–4 (ikisi en açık örnek), sonra ortak zamanlama yedisine birden, sonra kalan şeritler. Geçmiş üç şerit bozulmayacak: son sürümde onlar da yeniden puanlanır.
Eleştirmen puanı turdan tura ±1 oynuyor. Bir şerit "geçti" sayılmak için **arka arkaya iki ayrı turda** (toplam dört taze eleştirmen) 8'in altına düşmemeli. Çekim, kırpım, ışık değiştirilmez; on iki turda geçmeyen olursa kökünü yaz ve en iyi sürümü bırak.
Başka dallarda bilmen gereken: ışık G36 (`wip/isik36`) yüzdeki ışığı değiştiriyor; ona dokunma, ama ağız gölgelendiricisi sabit renk yerine sahnenin ışığını kullansın ki birleşince tutsun.

## Teslim
`durum.md` ilk satırı yeniden `# G35 durum: SÜRÜYOR (2. tur)`, her adımda satır; bitince `BİTTİ (2. tur)`. `rapor.md`'ye "2. tur" bölümü, `kare/`'de yedi yüzün yeni önce/sonra şeritleri, Hikmet, Nihat, Fatih ve Giustiniani için sesli `*_konusma.mp4` (son sürümle). YUZTEST önerisi ayrı dosyada kalır, denetim değiştirilmez.
