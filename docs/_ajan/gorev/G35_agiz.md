# G35 — Gerçek ağız: Blender'da modellenmiş dudak, diş ve ağız içi (22 Aralık)

**Bu görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Taban = dal, bu dosyanın bulunduğu uç. Yalnız `wip/agiz35` dalına gönder.

## Neden
Sahibinin sözleri: "ağızları çok kötü konuşturmuşsun hepsinin rezalet", "hem de ağız açıp kapama çok kötü". Kararı: **yüzler ve karakterler aynı kalır**; beğenilmeyen parçalar Blender'da kodla yeniden yapılabilir (Tripo değil). Geçme notu artık **8/10** (iki bağımsız kör Opus 5.6 eleştirmen).
Dokuz turdur ağız, var olan yüz ağının dudak çizgisi kodla yarılıp içine rulo, diş ve cep eklenerek açılıyor (`scripts/npc/g_deri_yuz.gd` `agiz_ic`, `tools/agiz/*`, `tools/yuz/*`). Son tur (`docs/_kanit_agizR/rapor.md`, şeritler yanında) sınıra dayandı:

| | a: sese uyum | b: açılma, leke | c: genel görünüş |
|---|---|---|---|
| Hikmet oyuncu görüntüsü | 5–7 | **4–5** ("beyaz bıyığın altında siyah ruj / kara delik") | 5 |
| Nihat, Tolga, Fatih (12), Theodoros, İmparator oyuncu | 5–7 | 6–7 | 5–7 |
| yakın planlar | 6–8 | 7–8 | **5–6** ("dudaklar ruj gibi", "kenarı düzensiz koyu delik", "yana çarpık") |

Kök: dudak hacmi yok (düz deriye açılmış yarık), kenar düzensiz üçgen, dudak rengi boyalı dokudan, O/U gerçek öne çıkma değil. Renk sabiti ayarı bunu artık düzeltmiyor. Tripo denemesinde ağzı aralık doğan yüzde leke yoktu: çözüm biçimde.

## İş
**Pilot: Hikmet** (`hikmet.glb`, en zoru). Sonra Nihat (`nihat2`), Fatih (`fatih`), en son `tolga2`, `theodoros`, `imparator`, `giustiniani2`. Öbür 149 model bu turda bugünkü ağzıyla kalır.
1. **Ağız yaması (Blender, `bpy` 5.x, tümü kodla; `tools/agiz35/`):** yüz ağında ağız çevresi (burun altı – çene çukuru – yanak kıvrımı içi) çıkarılır, yerine düzgün halkalı gerçek ağız konur: üst dudak yayı ve ortası, dolgun alt dudak, köşede kıvrım, dudağın içe dönen ıslak yüzü, diş eti, tek tek okunan ama sade üst ve alt diş yayı, dil, yumuşak geçişli ağız içi. Dış sınırı eski ağa köşe köşe oturur (çatlak, basamak, ton farkı yok). **Bıyıklı/sakallılarda** bıyık, üst dudağın önüne binen gerçek hacimdir ve üst dudakla birlikte hafif oynar; alt dudak sakalın üstünde rulo olarak görünür. Alfa, çıkartma, 2B doku değiştirme yok.
2. **Doku:** yamanın rengi eski yüz dokusundan akar (boyalı eski dudak çizgisi silinir); dudak erkeklerde tenden yalnız biraz pembe-koyu (doygunluk farkı ölçülür, "ruj" okunmaz). Ağız içi hiçbir yerde siyah değil: sıcak kahve-gül, derine doğru koyulan; dişler kırık beyaz ve gölgeli.
3. **Hareket:** ağız şekilleri gerçek biçimlerdir: kapalı, m/b/p (bastırılmış), f/v, a, e, ı/i, o/ö, u/ü (öne çıkan küçük yuvarlak), ş/ç/j, s/z, gülümseme payı. Yöntem senin: karışım şekli (blend shape) ya da ek kemik; `gl_compatibility`'de, GDeri'nin ağ yolu ve LOD'uyla gerçekten çalıştığını ÖNCE küçük sınamayla kanıtla. Zamanlama verisi (`lip_sync.gd`, `assets/audio/voice/vizem_*`) hazırdır; onu şekillere bağla. Kapalı ağız bugünkü yüzle aynı kişi gibi durur.
4. **Uzaktan okunma:** oyuncu ağzı 1080p'de 15–30 pikselde görür. O boyda açık ağız leke değil "ağız" okunmalı: dişin açık bandı, dudak hacminin ışığı, içte orta koyuluk.
5. **Yeniden koşulabilir araç:** `python tools/agiz35/yama.py <model>` aynı yüzü taşıyan herhangi bir GLB'ye uygulanır (gövde, el ve giysi köşeleri bit bit aynı; yeni köşeler sona eklenir). Aynı modellerin yen/kumaş onarımı başka dalda sürüyor; birleştirmede araç yeni taban GLB'de yeniden koşacak.

## Kanıt ve kapı
- **Çekim kayıpsız olsun.** Eski yol (`--write-movie` MJPEG 4:2:0) küçük ağızda rengi bozuyor: aynı O karesi kayıpsız G/R ,49, videoda ,32 ("kızıl-kara delik"in bir kısmı buydu). Kareleri görünümden PNG al (`tests/_agizO/cek.gd`, `tests/_agizR/cek.sh`, `cek_hizli.gd` kalıbı; replikler ve kamera aynı). **Önceki ve sonraki aynı yolla** yeniden çekilir; şerit `tests/_agiz33/serit.py` ile, kırpım aynı.
- Hikmet: oyuncu 1920×1080 ve 2560×1440 + yakın. Öbürleri: oyuncu 1920×1080 + yakın. `fatih 43o` oyuncu çekiminde yüz kapalı, kapı dışı (Fatih için bölüm 12).
- Ayrıca duran kareler: her ağız şekli, önden, 3/4, yandan, 0,6 m ve 2,2 m; gündüz ve loş ışık.
- **Kapı:** her "sonra" şeridi iki taze kör eleştirmenden (alt ajan, Opus 5.6, yalnız Read; hangisinin yeni olduğunu, beklenen sonucu bilmez) a (sese uyum), b (açılıp kapanma görünür, leke/sıçrama yok), c (dudak, diş, ağız içi, inandırıcılık) için **≥ 8**. Kendin de tam boy aç. Kırpımı, ışığı, kamerayı puan için değiştirmek yasak.
- Hikmet 8'i geçmeden öbürlerine geçme; dört turda geçmezse kökü dürüstçe yaz ve en iyi sürümle Nihat'ı dene.
- Denetimler: PARSECHECK, YUZTEST, AGIZBIRIM, m/b/p açık kare 0/290 (`tests/_agiz33h/zaman.tscn`), gövde bit denetimi (`tools/yuz/govde_denetim.py`), 3, 12, 23, 14 `--autotest` PASS ve denetim satırı 0. Denetim gevşetilmez, susturulmaz. Köşe/üçgen artışı kişi başına ≤ 6.000, LOD'da ağız sadeleşir.

## Ortam
- `Godot_v4.4.1-stable_linux.x86_64.zip` (github.com/godotengine/godot/releases/download/4.4.1-stable/). `--headless --import` uzun ve bellek yer: `assets/audio/voice` için geçici `.gdignore` (kaydetme), gerekirse yalnız gereken modelleri küçük projede içe aktarıp `.godot/imported`'a kopyala (aynı yol = aynı ad). Uzun işler arka planda.
- `pip install bpy==5.3.1 numpy scipy pillow` (Python 3.13; `uv` kullanılabilir). `mathutils`'ten önce `import bpy`. Çizim: `xvfb-run` + `--rendering-driver opengl3`.
- Compatibility tuzağı: gölgelendirici ALBEDO/EMISSION çıktısı sRGB sayılır; `source_color` ile birlikte iki kez dönüşebilir.

## Kurallar
- Dokunabileceğin yerler: `tools/agiz35/*`, `tools/yuz/*`, `tools/agiz/*`, adı geçen yedi GLB ve izlenen dokuları (yalnız yüz bölgesi), `scripts/npc/g_deri_yuz*.gd`, `lip_sync.gd`, `yuz_duygu.gd`, `g_deri.gd`'nin yalnız yüz/ağız satırları, `tests/_agiz35/*`, `docs/_kanit_agiz35/*`. Kol, el, ayak, eşya, ışık başka dallarda.
- Tripo/ElevenLabs/ücretli hizmet, hazır model ya da fotoğraf, ses üretimi, PR, `main`, başka dal, zamanlayıcı, `pkill` yok. Ses dosyalarına, izlenmeyen `.import`/`.uid`/`_Color_*.jpg` dosyalarına dokunma, kaydetme.
- Her doğrulanmış adımda kaydet ve gönder. `docs/_kanit_agiz35/durum.md`: her adımda bir satır (UTC saat, ne bitti, puanlar, hâlâ kötü olan); ilk satır `# G35 durum: SÜRÜYOR`, bitince `# G35 durum: BİTTİ`. Rapor `docs/_kanit_agiz35/rapor.md`. Ölçmediğini "tahmin" diye yaz; kötüyse kötü yaz.
