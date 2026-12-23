# S3 istekleri (başkasının dosyasında gereken fark)

Biçim: dosya:satır · istenen fark · neden. İşaret: `bekliyor` / `uygulandı <kayıt>`.

## S1: dunya.gd, geo.gd, semt_* 
1. `scripts/world/ist/dunya.gd:612 _karsi_kiyilar` · `"ev"` örneği `ozel_koy_veri.gd` köylerinin ve Üsküdar'ın alanında hiç üretilmesin (RNG çekilişi aynı kalsın, yalnız ekleme atlansın), semt açıkken · Bugün dışarıdan ölçek sıfırlanarak gizleniyor (`ozel_koy.gd kutu_ev_sil`, `kusak_maskele` yolu): çalışıyor ama boş örnek kalıyor. · bekliyor
2. `scripts/world/ist/geo.gd:654 MAH_AD` · Mese'nin güneybatı kolu ve Altın Kapı için ad: `Mese güneybatı kolu` (R_MESE_G boyunca e < −2540, hattın 70 m'si) ve `Altın Kapı bostanları` (e −4900…−4300, n −1750…−1300), yalnız `--semt-yer` · İkisi bugün "Mese çarşısı": 1453'te tarla olan yer Kapalıçarşı sıklığında, kendi profili yok (`profil_s3.gd`'de satırları hazır). · bekliyor
3. `semt_profil.gd al()` · `deniz suru dibi (X)` adında önce X'in satırı, onun üstüne `deniz suru dibi` satırının `esya`, `zemin`, `kisi`, `meydan` alanları gelsin · Marmara suru dibinde kara suruyla aynı gülle ve gabyon duruyor (`ayrinti_sokak.gd:24`). · bekliyor
4. `scripts/world/ist/geo.gd:621 KOYLER` · yalnız `--semt-yer`: Kandilli (6720, 7120) (bugünkü yeri denizde, hiç kurulmuyor), Haydarpaşa (3500, −1300) · Köyler `ozel_koy.gd` ile şimdiden bu yerlerde; bu satır yalnız zemin rengini ve ağaç seyrekliğini eşler. · bekliyor
5. `dunya.gd` "Ufuk" ve "KizKulesi" düğümleri · `semt_kur.gizle("ufuk")`, `gizle("kiz_kulesi")` tanısın (`layers = 0`, çarpışma kalır). · bekliyor
6. Profil alanı `meydan` ve `esya`: P15/P16 parçaları gelmeden adı bulunamayan küme sessizce atlansın (`SEMT EKSIK` yalnız `yer_*` parçasında). · bekliyor

## P6: (ana oturum iletir)
(siluet çağrısı: ağ bitince satırı buraya yazılır)
