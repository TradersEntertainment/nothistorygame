# Windows yerel kitaplığı (ölçüm için)

`hiz.windows.x86_64.dll` · 7712256 bayt · sha256 `ce6af18242d7b4dbd133335311bb190c1018567141984debe36ee84a4cc3a97b` · betikler: `deae15691`

Kullanım (yayın çalıştırıcısı ya da düzenleyici, bu kaydın betikleriyle):

```
set GDERI_HIZ_KIT=C:\yol\hiz.windows.x86_64.dll
```

- **Kıyasta iki yolda da `GDERI_HIZ_KIT` verilmeli.** Yüz ve kol evreleri nesne kimliğinden türüyor; kitaplık yalnız birinde yüklenirse
  kimlikler kayar, iki koşu farklı evreden başlar (kollar birkaç cm ayrı görünür) ve bu, hesap farkı sanılır.
- Açıldıysa çıktıda `HIZ yerel yol açık` yazar. **Bu satır yoksa ölçülen eski (GDScript) yoldur.**
- Eski yolla kıyas: aynı değişken dururken `GDERI_HIZ0=1`.
- DLL yalnız bu kaydın `scripts/` hâliyle çalışır. Çevrilen betiklerden biri değişirse `kitaplık bayat` yazar, GDScript yolu koşar.
  Dışa aktarılmış oyunda kaynak metni olmadığı için bu denetim yapılamaz: DLL'i aynı kayıttan alınan paketle kullanın.
- Derleme: `tools/hiz/derle.py --platform windows` (mingw-w64 13, godot-cpp 4.4.1; `-ffp-contract=off`, hızlı matematik yok).
- Sınandığı yer: resmî Godot 4.4.1 Windows ikilileri, wine altında, ekransız. **Gerçek Windows'ta ve ekranla denenmedi**; Defender davranışı bilinmiyor.
