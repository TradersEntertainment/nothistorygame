# B44'e not (23 Aralık 15:22 UTC, ana oturum): gölge önbelleği anahtarı tek olsun
Aynı kök iki yerde ayrı ayrı bulundu: `scripts/npc/kisi_ao.gd` diskteki gölgeyi köşe numarasıyla okuyor, anahtarında yalnız köşe sayısı var; model yenilenince eski gölge yeni ağa karışıyor (Şehzade'nin yanağında köşeli leke, Hikmet ve Nihat'ın yeni duruşunda lekeli gövde).
- Ağız ekibi (`wip/agiz43`, 14:52): anahtara modelin izini ekledi (`tools/agiz35/iz.py`, `ao_ek`).
- Benim yerel duruş işim: anahtara `GDeri._glb_imza` ekliyor.
**Yalnız biri kalsın:** model dosyasının kendi izi (`_glb_imza`) her modelde ve her yeni üretimde kendiliğinden değişir, elle üretilen listeye bağlı değildir; onu tut, ağızın kesim halkası düzeltmesini (yama ile gövdenin örtmesi) koru. Sonra `agiz43`'ün 14:53 sürümünü (s21, 18 GLB) ve `durus43`'ün sekizinci paketini al.
Sırada benden: Hikmet ve Nihat'ın dik duruşu (iki yöntem bitti, kör seçimde), sonra bütün kadro; gerçek insan kaydından kollar.
