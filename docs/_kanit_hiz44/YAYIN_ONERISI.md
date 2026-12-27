# Yerel kitaplığın yayına girmesi: tartı ve `release.yml` önerisi

`release.yml`'e **dokunulmadı**; aşağıdaki adımlar öneridir.

## Tartı (GOZ_HIZ_1, soru 1)

| | A: motorun içinde (özel dışa aktarım şablonu) | B: paketin içinde, ilk açılışta `user://hiz/<özet>/` |
|---|---|---|
| Güncelleyici tek dosyayı değiştiriyor | uygun | uygun: kitaplık exe'ye gömülü pakette |
| Değişen şey | motorun kendisi (çizim, ses, girdi dahil her şey yeniden derlenir) | yalnız karakter kodu; açılmazsa eski yol |
| Geri dönüş | yok: şablon bozuksa oyun bozuk | var: her aksilikte GDScript yolu |
| Yayın süresi | denemede 14 dakikada 599 nesne dosyası (tek platform, 4 çekirdek, makine doluydu); **derleme bitirilmedi**, toplamı ölçülmedi. Üç platformun şablonu ayrı ayrı gerekir | Linux + Windows kitaplığı, yalnız kullanılan godot-cpp dosyaları (79 nesne). Dolu makinede 3 işle sıfırdan: Linux ~3,5 dk, Windows ~8 dk (birer kez); boş makinede ölçülmedi |
| Defender | ek dosya yok | `AppData`'ya yazılan imzasız DLL: **burada denenemedi** |

**Karar: B.** Neden: A motorun bütününü resmî ikiliden ayırıyor ve geri dönüşü yok; B'nin denenebilen bütün bozulma hâllerinde oyun
sürüyor. Defender B'de tek gerçek belirsizlik: masaüstü ölçümünde bakılmalı. DLL engellenirse oyun yine açılır, yalnız yavaş kalır.
Engelleme sık görülürse A denenir: aynı kodu `GDExtensionLoader` kancasıyla motora bağlayan ~40 satırlık modül yazıldı ama
**hiç çalıştırılmadı** (motor derlemesi yarıda bırakıldı), yani A'nın çalıştığı kanıtlı değil.

### B'de denenenler (dışa aktarılmış paket + resmî yayın çalıştırıcısı, 10a otomatik oynayış, ekransız)

| durum | sonuç |
|---|---|
| ilk açılış, temiz klasör (Linux) | kitaplık çıktı, yerel yol açık, PASS |
| aynısı Windows'ta (wine) | kitaplık çıktı, yerel yol açık, PASS |
| yarım kalmış kitaplık dosyası + eski sürümün klasörü | özet tutmadı, yeniden yazıldı, eski klasör silindi, PASS |
| `user://hiz` açılamıyor (klasör yaratılamıyor) | uyarısız GDScript yolu, PASS |
| iki oyun aynı anda ilk kez açılıyor | ikisi de yerel yol, PASS |

Denenmeyenler: gerçek Windows, Defender, ağ sürücüsündeki profil klasörü, macOS.

## Adımlar

`Godot, dışa aktarım şablonları` adımındaki apt satırına ek: `g++ g++-mingw-w64-x86-64-posix`.

İçe aktarmadan **sonra**, `Testler`den **önce** (testler böylece yerel yolla koşar):

```yaml
      - name: Yerel karakter kitaplığı (HIZ 44; tutmazsa sürüm GDScript yoluyla çıkar)
        continue-on-error: true
        env:
          HIZ_ARA: ${{ runner.temp }}/hiz
        run: tools/hiz/yayin.sh ./godot
```

**`tools/hiz/yayin.sh` uçtan uca hiç koşulmadı**, yalnız parçaları ayrı ayrı denendi; yayına konmadan bir kez koşulmalı. Yaptığı: godot-cpp 4.4.1'i özetiyle indirir → C++'ı üretir → Linux kitaplığını derler → matematik sınaması ve 8 kişilik 600
karelik kemik kemik kıyas → tutarsa Windows'u da derler, ikisini `hiz/` altına koyar. Tutmayan her adımda `::warning::` basar, `hiz/`
boş kalır, çıkış 0. Dışa aktarım `hiz/*.bin`'i alır (`export_presets.cfg`, `include_filter`).

`Dışa aktar ve paketle` içindeki paket sınamalarından sonra, GDScript yolu da paketli hâlde bir kez açılsın:

```yaml
          grep -q "HIZ yerel yol açık" pkg_ch1.log || echo "::warning::Paketli oyunda yerel yol açılmadı"
          GDERI_HIZ0=1 ./build/linux/GercekTarihBuDegil.x86_64 --headless -- --chapter=1 --autotest > pkg_gd.log 2>&1 || true
          grep -q "AUTOTEST PASS" pkg_gd.log || { echo "::error::Paketli oyun GDScript yoluyla geçmedi"; exit 1; }
```

### macOS (denenmedi)

`derle.py --platform macos` evrensel (x86_64 + arm64) `.dylib` üretmek üzere yazıldı, ama burada macOS SDK'sı yok: **hiç derlenmedi**.
Ayrı `macos-latest` işi gerekir (aynı kayıt, `cevir.py` + `derle.py`; dosya artifact olarak gelir, `HIZ_MAC` ile verilir). O gelene kadar
macOS GDScript yoluyla çalışır.

## Paket ile kitaplığın uyuşması

Dışa aktarılmış oyunda betik metni yok, md5 denetimi yapılamaz. Uyum, kitaplığın **aynı işte, aynı kayıttan** üretilmesine ve kıyasın
dışa aktarımdan hemen önce koşmasına dayanıyor. Kitaplığı başka bir koşudan önbellekle taşımayın.
