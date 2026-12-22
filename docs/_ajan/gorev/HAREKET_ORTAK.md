# Ortak bilgi: G37 (duruş, yere basma) ve G38 (kol, el, eşya) — 22 Aralık

**Görev onaylıdır; soru sormadan sonuna kadar çalış.** Türkçe yaz. Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs, 1453). İki görev aynı tabandan (`wip/hareket37`) çıkar, ayrı dallarda yürür, sonra ana oturum birleştirir.

## Neden
Sahibinin sözü: "genel olarak tüm karakterlerde el kol hareketleri ve yere basma fiziği bozuk, karakterler yere basmıyor kayıyor … bunlar ciddi eleştiriler". Kural: her "sonra" şeridi **iki bağımsız taze kör Opus 5.6 eleştirmenden ≥ 8/10**; ulaşana dek devam. Karakterler ve yüzler aynı kalır. Replikler, sesler ve oyun dengesi değişmez.

## Taban ne içeriyor
`wip/aa27fix` 8cdad1047 üstüne: duruş ve konuşma kolu 2.–3. tur (FX-D, FX3-A), dönüş (FX-F), eşya (FX-E 2.–3. tur), kökü yürüyen kişinin bacağı klipten + basan ayak kilidi (birT), duraklatmada kişilerin durması, 13 modelde kumaş onarımı (şal, pelerin, yen; araç `tools/model/kumas_sarkit.py`). Bağımsız çürütücü puanları (7 = eski asgari): şeritlerin çoğu 7–8; tek tek zayıflar görev yazılarında.
Kod: `scripts/npc/g_deri.gd` (Tripo iskeletine aktarım; bebek pivotları → model), `rig.gd` (jest ve pozlar), `g_ayak.gd` (ayak IK ve kilit), `klip_duzelt.gd`, `kavrama.gd` (parmak ve tutuş), `person.gd`. Her düzeltmenin yanında nedenini anlatan yorum var; önce onu oku. `z["yan"]=="l"` modelin `R_` kemikleridir.

## Ortam
- `Godot_v4.4.1-stable_linux.x86_64.zip` (github.com/godotengine/godot/releases/download/4.4.1-stable/). İlk iş: `--headless --import` (uzun, bellek yer; `assets/audio/voice` için geçici `.gdignore`, KAYDETME). Kök `tools/hareket37/`: `dizi.sh` (oyun içi hareket şeridi), `serit.py`, `yakin_dizi.gd`, `hud_hook.diff`, `ci.sh`, `olcut.md`. Yollar eski makineye göre yazılı: kendi dizinine göre düzelt.
- **Şerit aracı ürüne girmez:** `yakin_dizi.gd` (autoload `YakinDizi`) ve `hud_hook.diff` yalnız deponun dışındaki deneme kopyasında durur; dala kaydetme. Kopya: `scripts tests tools` kopya, gerisi bağ, `project.godot`'ta ayrı `config/name`.
- Şerit: `PACE=1 YAKINDIZI=<dizin>` ile bölüm, 12 ardışık kare, 15 kare/sn, açılar `oyun, on34, yan, tam34, tamyan`. Yazılımla çizimde kare 1–3 sn sürer: bölümleri koşut çalıştır, çekirdek ve belleğe göre (her Godot 2,5–5 GB).
- Yüklü makinede "kayma" ölçümü yapıntı verir: `--fixed-fps 90` kullan. Duvar saatiyle 500 ms geçen karelerde ağız sıfırlanır; ağız bu görevin konusu değil.
- `pip` ile numpy, scipy, pillow kurulabilir; `xvfb-run` + `--rendering-driver opengl3`.

## Denetimler (her gönderimden önce, son kodla)
PARSECHECK (`res://tests/parse_check.tscn`); `tests/_karakter/el_esya.tscn` hata 0; `ayak_kayma.tscn` iki koşu hata 0; `klip_dongu.tscn` hata 0; bölümler 0, 3, 10a, 12:nihat, 13:city, 20, 22, 23, 26, 28o, 31o, 35o, 43o `--autotest` PASS, SCRIPT ERROR 0, KAVRAMAAUDIT/VISAUDIT/ESYAAUDIT 0. **Denetim gevşetilmez, susturulmaz, eşik oynanmaz.** Kök düzeltilir; kişiye ya da kareye özel örtü yapılmaz (ölçülmüş model kusuru için model onarımı serbest). Her yeni davranışın kapatma ortam değişkeni olsun (`GDERI_<AD>0=1`), önbellek anahtarına girsin.
Kare süresi: 26 ve 13:city'de kişi güncelleme süresi (`GDeri.son_us`) %10'dan çok artmasın.

## Eleştirmen
`tools/hareket37/olcut.md` ölçütü, tek fark: **asgari 8**. Her turda iki YENİ alt ajan (Opus 5.6, yalnız Read), sürümü ve beklentiyi bilmez; "önce" (bu taban) ve "sonra" rastgele kodlarla karışık. Kendin de tam boy aç. Kamera, ışık, kırpım puan için değiştirilmez. Şeridin puanını düşüren kusur öbür görevin alanındaysa (G37 ↔ G38) onu ayır ve yaz: şeridin kendi alanına ait notu ayrı iste (a = bacak/duruş/yere basma, b = kol/el/eşya, c = genel).

## Yasaklar
PR, `main`, başka dal, zamanlayıcı/oturum araçları, `pkill`, ses üretimi, Tripo ve ücretli hizmet, hazır model/fotoğraf; `_Color_*.jpg`, `*.glb.import`, izlenmeyen `.import`/`.uid` kaydetmek; KUTU (ilkel kutu/prizma eşya) ve havada duran herhangi bir şey; görsel indirim (uzakta da olsa kaliteyi düşürmek).

## Teslim
Her doğrulanmış adımda kaydet ve gönder. `durum.md`: her adımda satır (UTC saat, ne bitti, puanlar, hâlâ kötü olan), ilk satır `# G3x durum: SÜRÜYOR` / `BİTTİ`. `rapor.md`: kökler, ölçüler (önce/sonra), puan tablosu, dürüst "hâlâ kötü" listesi. Kareler `kare/` (jpg, dosya ≤ 700 KB, toplam ≤ 40 MB).
