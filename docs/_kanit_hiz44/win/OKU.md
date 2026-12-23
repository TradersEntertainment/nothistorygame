# Windows yerel kitaplığı (ölçüm için)

`hiz.windows.x86_64.dll` · 4791296 bayt · sha256 `7360e2dda1285d98a1d9000274d1365a444d46c1ed0c8ae6377fad0eaefcaf9a`

Kullanım (yayın çalıştırıcısı ya da düzenleyici, bu kaydın betikleriyle):

```
set GDERI_HIZ_KIT=C:\yol\hiz.windows.x86_64.dll
```

- Açıldıysa çıktıda `HIZ yerel yol açık` yazar. **Bu satır yoksa ölçülen eski (GDScript) yoldur.**
- Eski yolla kıyas: aynı değişken dururken `GDERI_HIZ0=1`.
- DLL yalnız bu kaydın `scripts/` hâliyle çalışır. Çevrilen betiklerden biri değişirse `kitaplık bayat` yazar, GDScript yolu koşar.
  Dışa aktarılmış oyunda kaynak metni olmadığı için bu denetim yapılamaz: DLL'i aynı kayıttan alınan paketle kullanın.
- Derleme: `tools/hiz/derle.py --platform windows` (mingw-w64 13, godot-cpp 4.4.1; `-ffp-contract=off`, hızlı matematik yok).
- Sınandığı yer: resmî Godot 4.4.1 Windows ikilileri, wine altında, ekransız. **Gerçek Windows'ta ve ekranla denenmedi**; Defender davranışı bilinmiyor.
