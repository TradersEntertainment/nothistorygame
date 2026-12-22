# IST3D · P0 + P6 — taban kareleri, yükleyici ve örnek bölgenin oyuna takılması (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453 İstanbul, Godot 4.4.1, `gl_compatibility`). İstanbul baştan, Blender'da kodla çiziliyor. Beş ekip parçaları üretiyor (P1 malzeme, P2 sur yüzü, P3 Romanos kapısı, P4 evler, P5 zemin + ışık). Sen bu parçaları **oyuna takan** paketsin. Dalın `wip/ist3d-oyun` (bu depo; tabanı 0.99.144 adayı + yeni odalar).

## Belgeler (başka depoda, yalnız okuma)
`git clone --depth 1 https://github.com/TradersEntertainment/mstrbought /root/ms` (genel depo). Şunları baştan sona oku: `devir/ist3d/SARTNAME.md` (özellikle §2.5, §4–§7, §9, §10 P0 ve P6, §11, §12, ÇÜRÜTÜCÜ DÜZELTMELERİ), `KARAR_1.md`, `KARAR_2.md` (ışık toplamının oyundaki hâli; bağlayıcı), `devir/ist3d/ortak/`.
Teslimler dallarda: `wip/ist3d-p1` … `wip/ist3d-p5`, klasör `devir/ist3d/p<N>/cikti/` (`git fetch --depth 1 origin wip/ist3d-pN && git archive FETCH_HEAD devir/ist3d/pN | tar -x -C <dizin>`). `durum.md`'nin son satırı `PN: BİTTİ` değilse teslim ara hâldir; yine de takmayı onunla dene.

## Sıra
1. **Kurulum:** Godot 4.4.1 linux (`https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`). `--headless --import` uzun ve bellek yer: `assets/audio/voice` için geçici `.gdignore` (kaydetme), arka planda koştur.
2. **P0:** §7'deki sekiz kamera bugünkü 31o'da (şehir, kişiler, aynı saat; 1 ve 2 ayrıca `aksam` ve `gece`) ve deneme sokağının iki karesi; çarpışma özeti tabanı; `perf_run` 31o/26/23; altı sınama satırı. Çıktı bu depoda `docs/_kanit_ist3d/once/*.jpg` ve `taban.txt`. Kareleri tam boy aç; siyah, boş, içeriden bakan kare kabul değil.
3. **P6 iskeleti:** `ref/hazirla.py` yer tutucu ağlarıyla çevirici (`.i3d` → `.res`), `ist3d.gd`, `ist3d_gun.gd`, bayrak, `liste.json`, §6 tablosundaki 31o kesimi (çizim susar, çarpışma ve rastgele sıra aynı akar), kapanma haritası, kademe, uzak sayfa birleştirme. Sınamalar: `ist3d_carp` (açık = kapalı birebir), `ist3d_yuz`, `ist3d_kapsam`.
4. **Gerçek parçalar:** P1–P5'in o anki teslimleriyle örnek bölgeyi kur; sekiz "sonra" karesi + akşam/gece. İç eleştirmen turu: iki yeni kör Opus 5.6 alt ajan, §11 madde 1 soruları, her karede ≥ 8. Parça kusuru senin değil ekibindir: kusuru, kareyi ve hangi parçadan geldiğini `docs/_kanit_ist3d/geri_bildirim.md`'ye paket paket yaz (ana oturum ekiplere iletir). Senin kusurların (ek yeri, ton, ışık, yerleşim, kademe) sende düzelir.
5. Teslimler yenilendikçe (arada bir `git fetch`) yeniden tak, yeniden çek. Bütün paketler BİTTİ ve altı kare ≥ 8 olunca bitir.

## Kurallar
- `gl_compatibility` + glow + adjustment: ışık formülü KARAR_2. Güneş gölgesi `shadow_bias` 0,10, `shadow_normal_bias` 3,0.
- Çarpışma, yürüyüş, replik, denge, kişilerin yeri ve yüzleri aynı kalır. Bayrak varsayılanı kapalı.
- KUTU YASAĞI, HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL, görsel indirim yok. Denetim gevşetilmez, susturulmaz.
- Yalnız bu depo, yalnız `wip/ist3d-oyun`. PR açma, `main` ve başka dallara gönderme. mstrbought'a yazma. Ses üretimi, Tripo, ücretli hizmet yok. Zamanlayıcı kurma. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- `assets/audio/**/*.import` ve içe aktarmanın kendiliğinden değiştirdiği dosyaları kaydetme; yalnız kendi dosyalarını `git add <yol>` ile ekle.
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. `docs/_kanit_ist3d/durum.md`: her adımda bir satır (UTC saat, ne bitti, puanlar, hâlâ kötü olan). Bitince son satır `P6: BİTTİ`. Sahte ölçüm yazma; kötüyse kötü yaz.
