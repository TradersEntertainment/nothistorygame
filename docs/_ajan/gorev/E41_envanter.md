# E41 — Bütün oyunun yer envanteri: sırada hangi yer var? (23 Aralık)

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 63 bölüm: `scripts/chapter*.gd`). **Sen hiçbir şeyi düzeltmiyorsun; bakıyor, ölçüyor, sıralıyor ve sonraki ekiplerin görev yazısını hazırlıyorsun.**

## Neden
Yerler Blender'da baştan çiziliyor. Şu an ekibi olan yerler: 2026 yatak odası, Hikmet'in garajı ve sokağı, Zaman Bürosu ofisi, 31o'nun fetih sokağı ve kara suru, Haliç top mevzisi (18b), Osmanlı bataryası (20o/28o/32o/37o). Geri kalan yerler eski kodla dizilmiş kutulardan. Örnek: 10a'daki Bizans arşivi (düz kahve kutu raflar, kırmızı silindir, siyah konturlu masa) kimsenin listesinde değil. Hangi yerler var, oyuncu nerede ne kadar duruyor, hangisi en kötü görünüyor: bilmiyoruz.

## Nasıl
Dal `wip/envanter41` (tek dalın). Godot 4.4.1 linux (`github.com/godotengine/godot/releases/download/4.4.1-stable/`); ilk iş `--headless --import` (uzun; `assets/audio/voice` için geçici `.gdignore`, KAYDETME).
1. **Kareler:** her bölüm ve oyunu başka yere götüren her çeşit (`tests/run_tests.sh` listesi):
   `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 -- --chapter=<b> --autotest[=<çeşit>] --dialogshots=<dizin> --snapevery=4 --tamboy` (oyuncunun gözünden her 4 saniyede bir kare). Yetersiz kalan yerde `PACE=1` ile yeniden (yavaş oynar). İkişer paralel, sınır 15 dk/koşu. Ara kareler `/root` altında; depoya yalnız seçilenler girer.
2. **Yerleri ayır:** kaç ayrı yer var (iç/dış, 2026/1977/1453/başka çağ), hangi bölümlerde, karelerin yüzde kaçında. Kuran kod (dosya, işlev, satır). `docs/_kum/BOLUM_MATRISI.md` ve `VARLIK_ENVANTERI.md` başlangıç noktası.
3. **Puanla (1–10, yalnız YER; karakter ve arayüz sayılmaz):** 10 = yüksek bütçeli canlandırma filmi karesi, 8 = oyuncu "çok güzel" der, 5 = eski mobil oyun, 3 = kutu dizisi. Her yer için iki taze Opus 5.6 eleştirmen (yalnız kareye bakar), ortalaması. Yanına tek cümle: en çok neyi bozuyor.
4. **Sırala:** `öncelik = (8 − puan) × kare payı × (1 + 0,25 × kaç bölümde)`.
5. **Aile kur:** aynı parçayı kullanan yerleri birleştir (ör. "Bizans taş iç mekânı": arşiv, kançılarya, zindan, saray; "ordugâh"; "2026 iç mekânı"). Bir ailenin modüler parçası bir kez çizilir, bütün yerlerine takılır.
6. **İlk sekiz aile için hazır görev yazısı** (`docs/_ajan/gorev/F<no>_<ad>.md`, birer sayfa): neden + bugünkü kareler, taban, yerlerin ölçüleri ve düğüm/çarpışma sözleşmesi (koddan oku: konum, boy, kapı, senaryonun kullandığı noktalar), parça listesi, 6–8 kamera (konum, bakış, fov), hangi bölüm testleri, bütçe (üçgen ≤, çizim ≤ bugünkü, MB). Kalıp: bu daldaki `docs/_ajan/gorev/` dosyaları. Kurallar aynen: KUTU YASAĞI, havada duran hiçbir şey olmaz, tek görsel dil, görsel indirim yok, denetim gevşetilmez, karakter/replik/ses/denge değişmez, geçme notu iki kör Opus 5.6 eleştirmenden ≥ 8.

## Teslim (`docs/_kanit_envanter41/`)
- `durum.md`: ilk satır `# E41 durum: SÜRÜYOR` / `BİTTİ`; her adımda bir satır (UTC saat, ne bitti).
- `yerler.csv`: `yer;aile;cag;ic_dis;bolumler;kare_payi;puan_a;puan_b;kusur;kuran_kod;ekibi_var;oncelik`
- `sayfa_<aile>.jpg`: her yerden en iyi iki kare (≤ 2 MB); `rapor.md`: sıralı tablo + en kötü on yer + sekiz ailenin önerilen sırası ve neden.
- Yol üstünde gördüğün **hatalar** (delik, havada duran, ters doku, siyah yüz, kesilen metin): `hatalar.md`, bölüm + kare + bir cümle.
**Ara teslim:** bölümlerin üçte biri bitince `yerler.csv` ve ilk üç ailenin görev yazısını gönder; ekip açmak için bütünün bitmesini beklemeyeceğim.

## Yasaklar
PR, `main`, başka dal, mstrbought'a yazmak, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, ücretli hizmet; oyun kodunu değiştirmek (geçici tanı betiği `tests/_e41/`de kalabilir); `assets/**/*.import`, `_Color_*.jpg`, izlenmeyen `.uid` kaydetmek. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6). Sahte ölçüm yazma.
