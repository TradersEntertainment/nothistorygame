# S3 yardımcı ajan kuralları (önce bunu oku)

Oyun: "Gerçek Tarih Bu Değil", 1453 İstanbul'u, nisan sonu, Godot 4.4.1, `gl_compatibility`, birinci şahıs. Depo `/home/user/nothistorygame`, dal `wip/semt-marmara`.
Görevin bütünü `docs/_kanit_semt/s3/GOREV_S3.md`, öncelikli kararlar `ANA_KARAR.md` (aynı klasör). Yalnız kendi işinin satırlarını oku: kimlik tablosu, "Yer ve iş", "Notlar", "Bağlayıcı ölçüler", "Yasaklar".

## Ortam
- `S=/tmp/claude-0/s/883452612122/scratchpad`. Godot `$S/godot/godot`; Python (numpy, scipy, pillow, bpy) `$S/v/bin/python`. Geçici iş `$S/<işin adı>/` altında; depoya yalnız biten dosya girer.
- Parça kaynakları (salt okunur kopya): `$S/koy/{p1,p4,p9,p10,p11,p12,p14}/devir/ist3d/<paket>/` (`cikti/`, `TESLIM.md`, `arac/`).
- **Ekranlı Godot aynı anda TEK:** yalnız `docs/_kanit_semt/s3/arac/kos.sh` ile (kilitlidir; `GODOT=$S/godot/godot SURE=<sn> kos.sh -s <sahne> arg=…`). Kilidi kısa tut: hafif sınama sahnesi yaz, bütün kameraları tek açılışta çek. Tam v2 şehri ~2 dk yüklenir; yalnız son denetim için `kare.tscn` ile kur.
- Başsız koşu (`--headless`) serbest, sende aynı anda en çok 1. Kendi sürecini yalnız pid ile durdur.
- Kendi baktığın ara kare 960 × 540 yeter; teslim karesi 1920 × 1080 JPG.

## Kod
- v2: `x = e·0,35`, `z = −n·0,35`; `IstGeo.w2(e, n)`, `IstGeo.h(x, z)` (yer), `IstGeo.su(x, z)`. Eski dünya `CityGeo.real_to_world` (bükme; bak GOREV "Eski dünya").
- Kurucu biçimi: `scripts/world/ist/semt/ozel_<ad>.gd`, `extends RefCounted`, `static func kur(ebeveyn: Node3D, bolum: String) -> void`; `class_name` YOK. Ortak yardımcı `ozel_s3.gd` (parça, çoklu ağ, üç kademeli anıt, ışık).
- Parça yalnız `ozel_s3.k()` ile (S1'in `semt_kit.gd`'si: `ag, dugum, ek, var_mi`). S1 gelene dek araç geçici yükleyici verir: `kare.tscn … kit=$S/kit/kit_vekil.gd ozel=<ad>`. `ag("<ad>", k)` adları: p12/p14 parçası, P4 evi (`ev_13_sira` … k0–k2), `bitki_<tür>_<çeşit>` (P9), `p11_<ad>[#çeşit]` (gemi, eşya).
- Eksik parçada kurucu HİÇBİR şey koymaz (`ozel_s3.tam([...])`). Yer tutucu kutu, düz renk levha, yarım küre tepe, havada duran şey yasak.
- Kendi ağımız: `assets/ist3d/s3/<ad>.res` (köşe renkli, yeni doku yok); bütün S3 ağları birlikte ≤ 1 MB.
- Çarpışma, oynanış, replik, denge, `strings.csv` değişmez. Eski çizim gerekiyorsa `layers = 0` ile gizlenir; `visible = false` YASAK.
- Yalnız SANA yazılmış dosyalara yaz. `scripts/world/ist/semt/semt_*.gd` S1'in: yazma. Başkasının dosyasında değişiklik gerekiyorsa raporuna "istek" olarak yaz (dosya:satır, istenen fark, neden).
- `git add` yalnız kendi dosyalarını yol yol yaz (`-A` ve `.` yasak: içe aktarma yan ürünleri var). Kaydet ama GÖNDERME; göndermeyi ana ajan yapar. Commit iletisi şu iki satırla biter:
  `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01RAjzxLoe3b6rHa5g2ZwrZD`
- İzin isteyen komut yok: `rm -rf/mv/cp -r` hedefinde kabuk değişkeni kullanma, `pkill/killall`, `sudo`, `curl | sh` yok. Main'e gönderme, PR, ücretli hizmet, Tripo, ses, internetten görsel/model yasak. Yazılı kaynak aramak serbest (kişi ya da proje bilgisi aramaya yazılmaz).

## Kalite
- Hedef: kör bir eleştirmenin 8/10 vereceği kare. Referans: P12'nin Kız Kulesi (`$S/ref/kiz_kulesi_a_120m_gunduz.jpg`). Her karenin tam boyunu kendin aç ve bak; ilk göze çarpan yapaylığı düzelt, sonra ikincisini. İki turda düzelmeyen kusuru bırak ve raporda yaz.
- Yük: raporda çizim ve üçgen sayısı, `.res` baytı. Ölçmediğini "ölçülmedi" diye yaz.
- Raporun (son mesajın) kısa olsun: ne bitti (dosyalar), ölçüler, kendi gözünle hâlâ kötü olan, istekler (dosya:satır), bir sonraki adım.
