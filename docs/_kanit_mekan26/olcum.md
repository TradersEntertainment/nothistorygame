# G26 Faz 0 — ölçüm tablosu

Araç: `tests/_mekan26/olc.tscn` (gmodel24_olc kalıbı; model kendi ekseninde, dört yan kare: a −z'den, b +x'ten, c +z'den, d −x'ten). Ham çıktı `testler/olcum_ham.txt`; dört yan paftaları `kare/olcum/`. Kutu birim (en uzun kenar ≈ 1); gerçek ölçü kullanılan hedeftir (GModel tekdüze ölçek). Ön yüz: modelin kapı/yüz cephesinin kendi eksenindeki yönü (GModel.on). `wip/gsur-paket` ile gelen 11 model (sur *2, gedik etek, 5 anıt) Faz A başında ölçüldü.

| model | kat | durum | üçgen | kutu (x × y × z, birim) | oran en:boy:uz | ön yüz | gerçek ölçü (hedef) | yer | karar | ilk yükleme ms | kopuk |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `arsiv_belge_sandigi` | arsiv | onayli | 869 | 0.803x0.900x0.998 | 0.80:0.90:1.00 | +x | boy 0,85 | Bizans arşivi | kabul | 49 | 0 |
| `arsiv_harita_masasi` | arsiv | onayli | 1325 | 0.744x0.443x0.998 | 0.75:0.44:1.00 | -z | boy 0,95 | Bizans arşivi | kabul | 43 | 0 |
| `arsiv_ikona` | arsiv | onayli | 850 | 0.240x0.994x0.393 | 0.24:1.00:0.39 | +x | boy 1,5 | Bizans arşivi arka duvar (2) | kabul | 53 | 0 |
| `arsiv_kodeks_yigini` | arsiv | onayli | 881 | 0.936x0.908x0.998 | 0.94:0.91:1.00 | - | boy 0,8 | Bizans arşivi | kabul | 38 | 0 |
| `arsiv_kursu` | arsiv | onayli | 920 | 0.584x0.998x0.600 | 0.59:1.00:0.60 | +x | boy 1,25 | Bizans arşivi | kabul | 38 | 0 |
| `arsiv_muhur_presi` | arsiv | onayli | 1068 | 0.486x0.998x0.850 | 0.49:1.00:0.85 | +x | boy 1,7 | Bizans arşivi | kabul | 57 | 0 |
| `arsiv_raf_tomarlar` | arsiv | onayli | 2008 | 0.287x0.998x0.615 | 0.29:1.00:0.62 | +x | boy 4,3 (en 2,6) | Bizans arşivi duvar rafları (14) | kabul | 49 | 0 |
| `arsiv_samdan` | arsiv | onayli | 974 | 0.318x0.998x0.318 | 0.32:1.00:0.32 | - | boy 2,36 | Bizans arşivi (havada duran duvar mumlarının yerine) | kabul | 41 | 0 |
| `arsiv_tavan_kandili` | arsiv | onayli | 1123 | 0.783x0.998x0.885 | 0.78:1.00:0.89 | - | boy 1,55 (kirişe asılı) | Bizans arşivi (2) | kabul | 56 | 30/1123 |
| `arsiv_tomar_sepeti` | arsiv | onayli | 1037 | 0.787x0.971x0.998 | 0.79:0.97:1.00 | - | boy 0,7–0,75 | Bizans arşivi (2) | kabul | 58 | 0 |
| `arsiv_yazi_masasi` | arsiv | onayli | 1718 | 0.689x0.998x0.779 | 0.69:1.00:0.78 | +x | boy 1,2 | Bizans arşivi | kabul | 45 | 0 |
| `buro_arsiv_rafi` | buro | onayli | 1666 | 0.256x0.998x0.607 | 0.26:1.00:0.61 | +x | 1,4 × 0,62 × 2,6 | Büro arşiv odası (4) | kabul | 44 | 0 |
| `buro_bekleme_sirasi` | buro | onayli | 1438 | 0.709x0.529x0.998 | 0.71:0.53:1.00 | +x | boy 0,95 (uzunluk 1,8) | Büro koridoru (3 sıra) | kabul | 44 | 24/1438 |
| `buro_daktilo` | buro | onayli | 1247 | 0.850x0.998x0.896 | 0.85:1.00:0.90 | -z | - | - | kullanılmadı: masadaki daktilo etkileşimli | 49 | 0 |
| `buro_dosya_dolabi` | buro | onayli | 1167 | 0.822x0.998x0.377 | 0.82:1.00:0.38 | +x | - | - | kullanılmadı: ofis dolabının çekmecesi etkileşimli (KARAR 11) | 44 | 0 |
| `buro_duvar_saatleri` | buro | onayli | 1597 | 0.189x0.994x0.998 | 0.19:1.00:1.00 | +x | - | - | kullanılmadı: saat kolları hareketli | 46 | 0 |
| `buro_evrak_yigini` | buro | onayli | 1225 | 0.717x0.920x0.998 | 0.72:0.92:1.00 | - | - | - | kullanılmadı | 49 | 0 |
| `buro_gise` | buro | onayli | 2564 | 0.463x0.998x0.666 | 0.46:1.00:0.67 | +x | - | - | kullanılmadı (yer yok) | 50 | 0 |
| `buro_kartotek` | buro | onayli | 1311 | 0.643x0.998x0.865 | 0.64:1.00:0.87 | +x | - | - | kullanılmadı: derinliği (0,64 boy) çekmece duvarlarına sığmıyor | 43 | 0 |
| `buro_memur_masasi` | buro | onayli | 2006 | 0.627x0.920x0.998 | 0.63:0.92:1.00 | -x | - | - | kullanılmadı (masa etkileşimli) | 44 | 0 |
| `buro_pnomatik_tup` | buro | onayli | 1936 | 0.443x0.998x0.568 | 0.44:1.00:0.57 | +x | - | - | kullanılmadı: kapsül borusu hareketli | 45 | 0 |
| `buro_saksi` | buro | onayli | 802 | 0.705x0.998x0.826 | 0.71:1.00:0.83 | - | boy 1,4 | Büro koridoru | kabul | 43 | 0 |
| `buro_semaver` | buro | onayli | 1159 | 0.529x0.998x0.756 | 0.53:1.00:0.76 | +x | boy 1,45 | Büro çay ocağı | kabul | 45 | 0 |
| `buro_sira_makinesi` | buro | onayli | 1186 | 0.455x0.998x0.404 | 0.46:1.00:0.41 | +x | - | - | kullanılmadı: sıra fişi etkileşimli | 43 | 0 |
| `buro_su_sebili` | buro | onayli | 1242 | 0.346x0.998x0.443 | 0.35:1.00:0.44 | +x | boy 1,38 | Büro koridoru | kabul | 54 | 0 |
| `buro_vantilator` | buro | onayli | 1070 | 0.564x0.998x0.584 | 0.57:1.00:0.59 | +x | - | - | kullanılmadı | 43 | 0 |
| `buro_zaman_kapisi` | buro | zayif | 3393 | 0.338x0.998x0.619 | 0.34:1.00:0.62 | - | - | - | zayıf | 63 | 0 |
| `edirne_dokum_cukuru` | edirne | onayli | 2384 | 0.865x0.404x0.998 | 0.87:0.41:1.00 | - | - | - | kullanılmadı: çukur oynanış parçası | 68 | 14/2384 |
| `edirne_dokum_ocagi` | edirne | onayli | 3724 | 0.639x0.998x0.771 | 0.64:1.00:0.77 | +x | 3,0 × 3,3 × 5,2 | Edirne döküm yeri fırınları (2) | kabul | 58 | 0 |
| `edirne_edirne_evi` | edirne | onayli | 1736 | 0.900x0.998x0.822 | 0.90:1.00:0.82 | - | - | - | kullanılmadı: 220 uzak ev × 1736 üçgen (uzak şehir kümesi) | 49 | 0 |
| `edirne_karli_agac` | edirne | onayli | 1359 | 0.475x0.998x0.729 | 0.48:1.00:0.73 | - | boy = bugünkü ağaç × 1,05 | Edirne ağaçları (Ocak 1453, karlı: uygun) | kabul | 60 | 0 |
| `edirne_karli_avlu_duvari` | edirne | onayli | 1482 | 0.951x0.490x0.998 | 0.95:0.49:1.00 | - | - | - | kullanılmadı (KARAR 12) | 65 | 0 |
| `edirne_kil_kalip` | edirne | onayli | 2767 | 0.725x0.998x0.713 | 0.73:1.00:0.71 | - | - | - | kullanılmadı: kil gömlek kırılıyor (KARAR 11) | 68 | 0 |
| `edirne_kis_cadiri` | edirne | onayli | 1620 | 0.998x0.783x0.963 | 1.00:0.78:0.96 | - | - | - | kullanılmadı | 54 | 0 |
| `edirne_komur_yigini` | edirne | onayli | 815 | 0.908x0.529x0.998 | 0.91:0.53:1.00 | - | 2,3 × 2,0 × 0,75 | Edirne kömür yığınları (3) | kabul | 42 | 0 |
| `edirne_korukler` | edirne | onayli | 1668 | 0.998x0.787x0.549 | 1.00:0.79:0.55 | - | 1,5 × 0,9 × 1,3 | Edirne fırın körükleri (2) | kabul | 47 | 0 |
| `edirne_okuz_boyunduruk` | edirne | onayli | 960 | 0.166x0.619x0.998 | 0.17:0.62:1.00 | - | - | - | kullanılmadı | 43 | 0 |
| `edirne_ors_tezgahi` | edirne | onayli | 1168 | 0.623x0.771x0.998 | 0.62:0.77:1.00 | - | - | - | kullanılmadı | 43 | 0 |
| `edirne_pota` | edirne | onayli | 1138 | 0.689x0.963x0.998 | 0.69:0.96:1.00 | - | - | - | kullanılmadı | 41 | 0 |
| `edirne_saray_kapisi` | edirne | onayli | 2142 | 0.518x0.998x0.920 | 0.52:1.00:0.92 | +x | - | - | kullanılmadı: çatısı karlı (KARAR 12; 1444 saray sahnesine konmaz) — doğrulandı | 46 | 0 |
| `edirne_top_kizak_kar` | edirne | onayli | 1648 | 0.998x0.740x0.666 | 1.00:0.74:0.67 | - | - | - | kullanılmadı: kızak oynanış parçası | 46 | 0 |
| `edirne_tunc_kulce` | edirne | onayli | 854 | 0.998x0.561x0.998 | 1.00:0.56:1.00 | - | - | - | kullanılmadı | 55 | 0 |
| `edirne_vinc` | edirne | onayli | 2954 | 0.596x0.998x0.885 | 0.60:1.00:0.89 | - | - | - | kullanılmadı: vinç/zincir oynanış parçası | 49 | 0 |
| `istanbul2026_alet_panosu` | istanbul2026 | onayli | 1877 | 0.154x0.998x0.760 | 0.15:1.00:0.76 | +x | 2,2 × 0,24 × 1,55 | Garaj (Bölüm 1) | kabul | 61 | 0 |
| `istanbul2026_apartman_kapisi` | istanbul2026 | onayli | 1869 | 0.354x0.998x0.732 | 0.35:1.00:0.73 | +x | - | - | kullanılmadı: kapı numarası ve lamba yazıları bugünkü cepheye bağlı | 47 | 0 |
| `istanbul2026_cay_ocagi` | istanbul2026 | onayli | 2043 | 0.541x0.998x0.756 | 0.54:1.00:0.76 | +x | - | - | kullanılmadı | 49 | 0 |
| `istanbul2026_cop_konteyneri` | istanbul2026 | onayli | 988 | 0.998x0.811x0.553 | 1.00:0.81:0.55 | - | 1,5 × 1,05 × 1,25 | Sokak 2026 | kabul | 38 | 0 |
| `istanbul2026_elektrik_direkleri` | istanbul2026 | onayli | 1330 | 0.162x0.998x0.932 | 0.16:1.00:0.93 | - | boy 8,0 | Sokak 2026 | kabul | 47 | 0 |
| `istanbul2026_eski_otomobil` | istanbul2026 | onayli | 2873 | 0.998x0.346x0.443 | 1.00:0.35:0.44 | +x | 4,4 × 1,8 | Sokak 2026 (Bölüm 5) | kabul | 47 | 0 |
| `istanbul2026_garaj_kapisi` | istanbul2026 | onayli | 1129 | 0.869x0.834x0.998 | 0.87:0.84:1.00 | +x | - | - | kullanılmadı | 41 | 0 |
| `istanbul2026_gri_minibus` | istanbul2026 | onayli | 3596 | 0.998x0.490x0.467 | 1.00:0.49:0.47 | +x | 2,0 × 5,3 × 2,3 | Hırdavatçı (Bölüm 8) ve Bölüm 5 minibüsü | kabul | 43 | 0 |
| `istanbul2026_hirdavat_rafi` | istanbul2026 | onayli | 2008 | 0.553x0.998x0.998 | 0.55:1.00:1.00 | +x | - | - | kullanılmadı: raflar görüş/yol dikdörtgenleri ve alınan parçalar (KARAR 11) | 46 | 0 |
| `istanbul2026_hirdavat_tezgahi` | istanbul2026 | onayli | 1997 | 0.467x0.896x0.998 | 0.47:0.90:1.00 | +x | - | - | kullanılmadı: tezgâh üstü (kasa, telefon) etkileşimli hizada | 45 | 0 |
| `istanbul2026_kedi_evi` | istanbul2026 | onayli | 1081 | 0.998x0.807x0.842 | 1.00:0.81:0.84 | +x | 0,8 × 0,7 | Sokak 2026 | kabul | 45 | 0 |
| `istanbul2026_motosiklet` | istanbul2026 | onayli | 1985 | 0.525x0.701x0.998 | 0.53:0.70:1.00 | - | boy 1,15 | Sokak 2026 | kabul | 66 | 0 |
| `istanbul2026_plastik_tabure` | istanbul2026 | onayli | 881 | 0.998x0.369x0.932 | 1.00:0.37:0.93 | - | - | - | kullanılmadı | 66 | 0 |
| `istanbul2026_simit_tezgahi` | istanbul2026 | onayli | 2164 | 0.572x0.986x0.998 | 0.57:0.99:1.00 | - | - | - | kullanılmadı | 73 | 0 |
| `istanbul2026_sokak_lambasi` | istanbul2026 | onayli | 1014 | 0.174x0.998x0.393 | 0.17:1.00:0.39 | - | boy 5,0 | Sokak 2026 (2) | kabul | 50 | 0 |
| `istanbul2026_tezgah` | istanbul2026 | onayli | 2403 | 0.998x0.678x0.580 | 1.00:0.68:0.58 | - | - | - | kullanılmadı | 59 | 0 |
| `istanbul2026_zamanator` | istanbul2026 | onayli | 3780 | 0.799x0.975x0.998 | 0.80:0.98:1.00 | - | - | - | kullanılmadı: Zamanatör canlandırılıyor (KARAR 11) | 105 | 0 |
| `lagim_barut_odasi` | lagim | onayli | 1573 | 0.846x0.744x0.998 | 0.85:0.75:1.00 | - | - | - | kullanılmadı | 48 | 0 |
| `lagim_destek_cercevesi` | lagim | onayli | 947 | 0.393x0.990x0.998 | 0.39:0.99:1.00 | - | 2,3 × 2,25 | Lağım yeni destekleri | kabul | 44 | 0 |
| `lagim_havalandirma_korugu` | lagim | onayli | 1273 | 0.740x0.771x0.998 | 0.74:0.77:1.00 | - | - | - | kullanılmadı | 49 | 0 |
| `lagim_kandil_nisi` | lagim | onayli | 682 | 0.396x0.924x0.998 | 0.40:0.93:1.00 | +x | boy 0,85 | Lağım tüneli mum rafları | kabul | 45 | 0 |
| `lagim_kazma_kurek` | lagim | onayli | 1004 | 0.730x0.936x0.998 | 0.73:0.94:1.00 | - | boy 0,95 | Lağım girişi | kabul | 49 | 0 |
| `lagim_makara` | lagim | onayli | 1887 | 0.771x0.998x0.979 | 0.77:1.00:0.98 | - | - | - | kullanılmadı | 76 | 0 |
| `lagim_su_kovasi` | lagim | onayli | 753 | 0.971x0.635x0.998 | 0.97:0.64:1.00 | - | boy 0,45 | Lağım girişi | kabul | 62 | 0 |
| `lagim_toprak_sepeti` | lagim | onayli | 824 | 0.994x0.857x0.998 | 1.00:0.86:1.00 | - | boy 0,5 | Lağım girişi | kabul | 45 | 0 |
| `lagim_toprak_yigini` | lagim | onayli | 1245 | 0.959x0.482x0.998 | 0.96:0.48:1.00 | - | 0,7 × 0,9 × 0,45 | Lağım girişi | kabul | 51 | 0 |
| `lagim_tunel_dilimi` | lagim | onayli | 2734 | 0.998x0.467x0.510 | 1.00:0.47:0.51 | +x | - | - | yeniden üret: dışarıdan görünüş bloğu; iç geçidi (≈ 1,3 × 1,5 m) oyun tünelinden (2,6 × 2,4) dar — içinden görünüş yok | 49 | 0 |
| `lagim_tunel_girisi` | lagim | onayli | 2235 | 0.904x0.814x0.998 | 0.91:0.82:1.00 | - | - | - | kullanılmadı (giriş kuyu) | 48 | 0 |
| `ordugah_ahir_sundurma` | ordugah | onayli | 1679 | 0.955x0.885x0.998 | 0.96:0.89:1.00 | -z | ≈ 4 × 3,5 × 4 | - | kullanılmadı: oynanış alanında boş yer yok (yol/bot); sonraki tur | 44 | 0 |
| `ordugah_at_kazigi` | ordugah | onayli | 1634 | 0.416x0.564x0.998 | 0.42:0.57:1.00 | -x | uzunluk 3,5 → boy 2,0 | - | kullanılmadı: kazıklar 2 m (bugünkü 1,3); atlar Kit modeli, Dressing.picket bugünkü | 47 | 0 |
| `ordugah_barut_cadiri` | ordugah | onayli | 1539 | 0.939x0.998x0.869 | 0.94:1.00:0.87 | +z | ≈ 3 × 3 × 3,2 | - | kullanılmadı (yer yok) | 46 | 0 |
| `ordugah_cadir_azap` | ordugah | onayli | 1135 | 0.979x0.592x0.998 | 0.98:0.59:1.00 | -z | v2 çatma ölçüsü ×1,06 | v2 "catma" | kabul | 38 | 0 |
| `ordugah_cadir_buyuk` | ordugah | onayli | 2339 | 0.768x0.904x0.998 | 0.77:0.91:1.00 | +x (kapılar ±x) | 6,4 × 4,2 (paşa köşkü), v2 buyuk/pasa ölçüsü | Scenery.camp köşk, v2 buyuk/pasa | kabul | 50 | 0 |
| `ordugah_deve` | ordugah | zayif | 2583 | 0.998x0.736x0.416 | 1.00:0.74:0.42 | - | - | - | zayıf (var_mi reddeder) | 62 | 0 |
| `ordugah_kalas_yigini` | ordugah | onayli | 1181 | 0.998x0.600x0.834 | 1.00:0.60:0.84 | - | - | - | kullanılmadı (yer yok) | 57 | 0 |
| `ordugah_kazik_siper` | ordugah | onayli | 1756 | 0.998x0.713x0.904 | 1.00:0.71:0.91 | - | - | - | kullanılmadı: sur önü işi Faz A'ya (bkz. rapor) | 55 | 0 |
| `ordugah_kilim_yatak` | ordugah | onayli | 875 | 0.830x0.502x0.998 | 0.83:0.50:1.00 | - | - | - | kullanılmadı (çadır içleri kapalı) | 40 | 0 |
| `ordugah_mehter_davulu` | ordugah | onayli | 1008 | 0.998x0.713x0.994 | 1.00:0.71:1.00 | - | ayak 1,1 | otağın sağı (CampDay) | kabul | 47 | 0 |
| `ordugah_odun_yigini` | ordugah | onayli | 891 | 0.998x0.826x0.881 | 1.00:0.83:0.88 | - | 1,15 × 0,95 × 0,75 | Dressing.firewood (bütün bölümler) | kabul | 41 | 0 |
| `ordugah_ok_hedefi` | ordugah | onayli | 974 | 0.912x0.998x0.814 | 0.91:1.00:0.82 | +x | boy 2,75 | talim alanı (CampDay) | kabul | 58 | 0 |
| `ordugah_saha_mutfagi` | ordugah | onayli | 2295 | 0.908x0.998x0.713 | 0.91:1.00:0.71 | +z | - | - | kullanılmadı: Kadri'nin mutfağı oynanış parçası (tezgâh/tahta/satır hizası); kopuk 134/2295 | 51 | 134/2295 |
| `ordugah_saman_yigini` | ordugah | onayli | 754 | 0.998x0.814x0.998 | 1.00:0.82:1.00 | - | 1,5 × 1,5 × 1,6 | Dressing.hay (bütün bölümler) | kabul | 50 | 0 |
| `ordugah_sepet_siper` | ordugah | onayli | 1608 | 0.248x0.479x0.998 | 0.25:0.48:1.00 | - | - | - | kullanılmadı (Faz A sur önü) | 51 | 0 |
| `ordugah_seyyar_firin` | ordugah | onayli | 1504 | 0.896x0.783x0.998 | 0.90:0.78:1.00 | - | - | - | kullanılmadı (yer yok) | 47 | 0 |
| `ordugah_su_arabasi` | ordugah | onayli | 1591 | 0.998x0.920x0.904 | 1.00:0.92:0.91 | - | - | - | kullanılmadı (yer yok) | 47 | 0 |
| `ordugah_tas_gulle_atolyesi` | ordugah | onayli | 2167 | 0.775x0.529x0.998 | 0.78:0.53:1.00 | - | - | - | kullanılmadı; kopuk 250/2167 | 49 | 250/2167 |
| `ordugah_top_kizagi` | ordugah | onayli | 2249 | 0.998x0.467x0.604 | 1.00:0.47:0.60 | - | - | - | kullanılmadı: Şahi topu oynanış parçası (çatlak, ateş) | 49 | 0 |
| `ordugah_tug` | ordugah | onayli | 910 | 0.170x0.998x0.248 | 0.17:1.00:0.25 | - | boy 3,6–4,6 | otağ kapısı, otağ içi taht yanı, Scenery.camp | kabul | 48 | 12/910 |
| `cadir_subay` | ordugah_ornek | onayli | 1896 | 0.854x0.854x0.998 | 0.86:0.86:1.00 | -z (iki ucu kapılı) | 1,8 × 2,8 × örnek ölçeği | Scenery.camp sırtlı | kabul | 47 | 0 |
| `top_sahra` | ordugah_ornek | onayli | 1988 | 0.564x0.518x0.998 | 0.57:0.52:1.00 | - | - | - | kullanılmadı | 57 | 0 |
| `ortu_bogurtlen` | ortu | zayif | 847 | 0.998x0.455x0.947 | 1.00:0.46:0.95 | - | - | - | zayıf | 17 | 0 |
| `ortu_cali_1` | ortu | onayli | 686 | 0.955x0.533x0.998 | 0.96:0.53:1.00 | - | boy 0,75 | Zemin.Ortu (bütün arazi) | kabul | 16 | 0 |
| `ortu_dal_yigini` | ortu | onayli | 760 | 0.775x0.322x0.998 | 0.78:0.32:1.00 | - | boy 0,3 | Zemin.Ortu | kabul | 16 | 0 |
| `ortu_devedikeni` | ortu | onayli | 595 | 0.826x0.771x0.998 | 0.83:0.77:1.00 | - | boy 0,7 | Zemin.Ortu | kabul | 21 | 0 |
| `ortu_gelincik_kumesi` | ortu | onayli | 661 | 0.600x0.990x0.771 | 0.61:1.00:0.78 | - | boy 0,45 | Zemin.Ortu | kabul | 22 | 0 |
| `ortu_kekik_calisi` | ortu | onayli | 785 | 0.760x0.416x0.959 | 0.79:0.43:1.00 | - | boy 0,38 | Zemin.Ortu | kabul | 18 | 0 |
| `ortu_kuru_ot_tutami` | ortu | onayli | 384 | 0.881x0.740x0.975 | 0.90:0.76:1.00 | - | boy 0,5 | Zemin.Ortu | kabul | 14 | 0 |
| `ortu_kutuk` | ortu | onayli | 640 | 0.998x0.475x0.943 | 1.00:0.48:0.95 | - | boy 0,45 | Zemin.Ortu | kabul | 15 | 0 |
| `ortu_mantar_kumesi` | ortu | onayli | 720 | 0.990x0.650x0.998 | 0.99:0.65:1.00 | - | boy 0,16 | Zemin.Ortu | kabul | 16 | 0 |
| `ortu_ot_tutami_1` | ortu | onayli | 336 | 0.967x0.330x0.979 | 0.99:0.34:1.00 | - | boy 0,3 | Zemin.Ortu | kabul | 14 | 0 |
| `ortu_ot_tutami_2` | ortu | onayli | 547 | 0.479x0.998x0.639 | 0.48:1.00:0.64 | - | boy 0,55 | Zemin.Ortu | kabul | 15 | 0 |
| `ortu_papatya_kumesi` | ortu | onayli | 583 | 0.701x0.631x0.998 | 0.70:0.63:1.00 | - | boy 0,32 | Zemin.Ortu | kabul | 15 | 0 |
| `ortu_sazlik_kumesi` | ortu | onayli | 711 | 0.998x0.572x0.896 | 1.00:0.57:0.90 | - | boy 1,3 | Zemin.Ortu (su kıyısı) | kabul | 15 | 0 |
| `ortu_tas_obegi_1` | ortu | onayli | 617 | 0.998x0.279x0.840 | 1.00:0.28:0.84 | - | boy 0,32 | Zemin.Ortu | kabul | 12 | 0 |
| `ortu_tas_obegi_2` | ortu | onayli | 546 | 0.990x0.154x0.998 | 0.99:0.15:1.00 | - | boy 0,22 | - | çıkarıldı: turuncu doku çiğnenmiş toprakta ekmek somunu gibi okunuyor (kare/9 tepe) | 14 | 0 |
| `ortu_yabani_gul` | ortu | zayif | 919 | 0.682x0.971x0.979 | 0.70:0.99:1.00 | - | - | - | zayıf | 17 | 0 |
| `otag_ici_buyuk_hali` | otag_ici | onayli | 581 | 0.998x0.287x0.939 | 1.00:0.29:0.94 | - | - | - | yeniden üret: kutu yüksekliği uzunluğun %29'u (halı eğik/kıvrık); 9 m halıda 2,6 m yükseliyor | 51 | 0 |
| `otag_ici_fener` | otag_ici | onayli | 1108 | 0.439x0.998x0.432 | 0.44:1.00:0.43 | - | boy 0,82 (asılı) | OtagHall fenerleri | kabul | 54 | 0 |
| `otag_ici_harita_sehpasi` | otag_ici | onayli | 1539 | 0.998x0.408x0.998 | 1.00:0.41:1.00 | - | boy 0,85 | OtagHall | kabul | 50 | 0 |
| `otag_ici_hazine_sandigi` | otag_ici | onayli | 1006 | 0.713x0.654x0.975 | 0.73:0.67:1.00 | -z | boy 0,75 | OtagHall | kabul | 57 | 0 |
| `otag_ici_ibrik_legen` | otag_ici | onayli | 1015 | 0.721x0.908x0.998 | 0.72:0.91:1.00 | - | boy 0,6 | OtagHall | kabul | 45 | 0 |
| `otag_ici_kilic_askisi` | otag_ici | onayli | 1340 | 0.408x0.998x0.920 | 0.41:1.00:0.92 | +x | boy 1,7 | OtagHall | kabul | 45 | 0 |
| `otag_ici_mangal` | otag_ici | onayli | 1135 | 0.865x0.623x0.998 | 0.87:0.62:1.00 | - | boy 0,75 | OtagHall | kabul | 57 | 0 |
| `otag_ici_perde` | otag_ici | onayli | 1002 | 0.627x0.998x0.854 | 0.63:1.00:0.86 | +x | - | - | kullanılmadı: kendi saçaklı çerçevesi var, çadır kapısına asılamıyor | 65 | 0 |
| `otag_ici_rahle` | otag_ici | onayli | 1219 | 0.588x0.705x0.982 | 0.60:0.72:1.00 | +x | boy 0,72 | OtagHall katip masası | kabul | 49 | 0 |
| `otag_ici_sedir` | otag_ici | onayli | 1684 | 0.443x0.412x0.998 | 0.44:0.41:1.00 | +x | 3,0 × 1,1 × 1,0 | OtagHall yan duvarlar | kabul | 53 | 0 |
| `otag_ici_sofra` | otag_ici | onayli | 1172 | 0.998x0.498x0.998 | 1.00:0.50:1.00 | - | boy 0,55 | OtagHall | kabul | 44 | 0 |
| `otag_ici_taht` | otag_ici | onayli | 2844 | 0.787x0.807x0.998 | 0.79:0.81:1.00 | +x | 3,0 × 1,9 × 1,9 | OtagHall tahtı | kabul | 57 | 0 |
| `aya_irini2` | seri | onayli | 7874 | 0.998x0.475x0.377 | 1.00:0.48:0.38 | +x (apsis) | ayak 28,4 × 77,7, boy ≤ 32,7 | İstanbul v2 Aya İrini (G24 eşlemesi güncellendi) | kabul (kare/anit) | 83 | 0 |
| `barut_fici` | seri | onayli | 1112 | 0.865x0.994x0.955 | 0.87:1.00:0.96 | - | - | - | kullanılmadı | 51 | 0 |
| `bukoleon2` | seri | onayli | 8691 | 0.256x0.330x0.998 | 0.26:0.33:1.00 | +x (deniz cephesi) | ayak 42,1 × 28,7, boy ≤ 18,2 | İstanbul v2 Bukoleon | kabul (kare/anit) | 76 | 0 |
| `cadir_can` | seri | onayli | 1487 | 0.975x0.729x0.998 | 0.98:0.73:1.00 | +x | ayak çap 2,16 r (r 1,6–3,0) → boy ≈ 1,58 r | Night.tent (bütün bölümler), Scenery.camp yuvarlak, v2 "can" | kabul | 41 | 0 |
| `cadir_koni` | seri | onayli | 1195 | 0.928x0.885x0.998 | 0.93:0.89:1.00 | -z | ayak çap 1,9 × örnek ölçeği | Scenery.camp sivri, v2 "koni" | kabul | 43 | 0 |
| `el_arabasi` | seri | onayli | 985 | 0.998x0.580x0.588 | 1.00:0.58:0.59 | - | - | - | kullanılmadı | 43 | 0 |
| `fici` | seri | onayli | 406 | 0.967x0.846x0.811 | 1.00:0.87:0.84 | - | - | - | kullanılmadı (Kit fıçısı zaten model) | 37 | 0 |
| `gulle_yigini` | seri | onayli | 799 | 0.982x0.943x0.990 | 0.99:0.95:1.00 | - | 2,6 × 1,6 × 1,4 | CampDay topçu | kabul | 51 | 0 |
| `kazan` | seri | onayli | 1304 | 0.830x0.998x0.818 | 0.83:1.00:0.82 | - | boy 1,35 | CampDay mutfak ocakları | kabul | 44 | 0 |
| `kopru2` | seri | onayli | 3987 | 0.264x0.252x0.998 | 0.26:0.25:1.00 | -z | ayak 8 × 21,1, boy ≤ 5,5 | İstanbul v2 Lykos köprüsü | kabul; not: eski kurucunun dere şeridi modelin altında görünmüyor | 60 | 0 |
| `kusatma_kulesi` | seri | onayli | 2994 | 0.604x0.998x0.545 | 0.60:1.00:0.55 | - | - | - | kullanılmadı | 50 | 0 |
| `mancinik` | seri | onayli | 3073 | 0.494x0.756x0.994 | 0.50:0.76:1.00 | - | - | - | kullanılmadı | 54 | 0 |
| `merdiven` | seri | onayli | 771 | 0.396x0.998x0.268 | 0.40:1.00:0.27 | - | - | - | kullanılmadı (sur merdivenleri oynanış) | 47 | 0 |
| `okuz_arabasi` | seri | onayli | 1694 | 0.920x0.994x0.998 | 0.92:1.00:1.00 | - | - | - | kullanılmadı | 47 | 0 |
| `otag` | seri | onayli | 3342 | 0.889x0.850x0.998 | 0.89:0.85:1.00 | +x | ayak 14,6, boy ≤ 12,5 | CampDay otağı (9, 10, 11, 25), v2 otağ | kabul | 59 | 0 |
| `polyeuktos2` | seri | onayli | 8363 | 0.705x0.260x0.998 | 0.71:0.26:1.00 | -z | ayak 35,4 × 41,9, boy ≤ 11 | İstanbul v2 Polyeuktos harabesi | kabul (kare/anit) | 82 | 0 |
| `sahi_top` | seri | onayli | 2335 | 0.807x0.482x0.998 | 0.81:0.48:1.00 | - | - | - | kullanılmadı: top oynanış parçası; kopuk 88/2335 | 54 | 88/2335 |
| `sancak` | seri | onayli | 808 | 0.053x0.998x0.709 | 0.05:1.00:0.71 | - | boy 4,4–4,8 (bayrak ≈ 0,7 boy) | otağ yolu, Scenery.camp | kabul | 47 | 0 |
| `sandik` | seri | onayli | 430 | 0.967x0.920x0.982 | 0.98:0.94:1.00 | - | - | - | kullanılmadı | 45 | 0 |
| `silah_sehpa` | seri | onayli | 1563 | 0.498x0.881x0.998 | 0.50:0.88:1.00 | - | - | - | kullanılmadı | 48 | 0 |
| `siper` | seri | onayli | 1302 | 0.428x0.787x0.982 | 0.44:0.80:1.00 | - | - | - | kullanılmadı | 51 | 0 |
| `sundurma` | seri | onayli | 1271 | 0.854x0.963x0.998 | 0.86:0.96:1.00 | - | - | - | kullanılmadı | 52 | 0 |
| `tekfur2` | seri | onayli | 8945 | 0.998x0.650x0.756 | 1.00:0.65:0.76 | +x | ayak 44,2 × 32,2, boy ≤ 19,4 | İstanbul v2 Tekfur Sarayı | kabul (kare/anit) | 86 | 0 |
| `tezgah` | seri | onayli | 1557 | 0.553x0.896x0.998 | 0.55:0.90:1.00 | - | - | - | kullanılmadı: pazar tezgâhlarının malları Kit modelleri, tezgâh üstü hizası | 48 | 0 |
| `sur_ahsap_perde` | sur | onayli | 1852 | 0.568x0.658x0.998 | 0.57:0.66:1.00 | - | - | - | kullanılmadı | 74 | 0 |
| `sur_altin_kapi` | sur | onayli | 5269 | 0.299x0.537x0.998 | 0.30:0.54:1.00 | - | - | - | kullanılmadı: yalnız şehirde (KARAR 4), şehre yayılım pilot kabulüne bağlı | 66 | 0 |
| `sur_dis_kule` | sur | onayli | 3205 | 0.732x0.998x0.744 | 0.73:1.00:0.75 | - | - | - | yerine dis_kule2 (KARAR 2) | 57 | 0 |
| `sur_dis_kule2` | sur | onayli | 5491 | 0.506x0.998x0.307 | 0.51:1.00:0.31 | +z | OTW × (zo1+OTP−zo0) × (OTH+1,2+2) | Pilot: dış kuleler | pilot: kule ayrıntıları (ahşap çıkma) havada kalıyor, korkuluk geçidi kapalı görünüyor | 61 | 0 |
| `sur_dis_sur_dilim` | sur | onayli | 2561 | 0.307x0.467x0.998 | 0.31:0.47:1.00 | - | - | - | yerine dilim2 (KARAR 2) | 66 | 0 |
| `sur_dis_sur_dilim2` | sur | onayli | 4086 | 0.998x0.225x0.053 | 1.00:0.23:0.05 | -z (uzun eksen x) | boy OH + 1,2 + 1 (= 10,7 m) → dilim ≈ 47 m; kesit sayısı yuvarlanır, x'te ±%15 | Pilot: Mesoteikhion dış sur perdesi (GMODEL_SUR=1) | pilot (kabul bekliyor) | 56 | 0 |
| `sur_gedik_etek` | sur | onayli | 3731 | 0.521x0.178x0.998 | 0.52:0.18:1.00 | - | - | - | kullanılmadı (pilot kapsamı; KARAR 6 yalnız etek) | 57 | 0 |
| `sur_gedik_molozu` | sur | onayli | 1848 | 0.826x0.674x0.998 | 0.83:0.68:1.00 | - | - | - | yerine gedik_etek (KARAR 2, 6) | 56 | 0 |
| `sur_hendek_duvari` | sur | onayli | 1744 | 0.092x0.307x0.998 | 0.09:0.31:1.00 | - | - | - | kullanılmadı | 49 | 0 |
| `sur_ic_kule_kare` | sur | onayli | 3937 | 0.998x0.818x0.998 | 1.00:0.82:1.00 | - | - | - | yerine kare2 (KARAR 2) | 51 | 0 |
| `sur_ic_kule_kare2` | sur | onayli | 6109 | 0.412x0.998x0.467 | 0.41:1.00:0.47 | +z | TW × (T+TP) × (HT+1,2) | Pilot: iç kuleler | pilot: iç sur perdesi prosedürel kaldığı için iki üslup | 63 | 0 |
| `sur_ic_kule_sekiz` | sur | onayli | 3762 | 0.619x0.996x0.646 | 0.62:1.00:0.65 | - | - | - | kullanılmadı (pilot kare2 ile) | 60 | 0 |
| `sur_ic_sur_dilim` | sur | onayli | 2214 | 0.330x0.658x0.998 | 0.33:0.66:1.00 | - | - | - | kullanılmadı: iki ucunda kule kulesi var, kule aralığına döşenince kule sayısı çoğalıyor; yeniden üret: uçsuz düz iç sur dilimi (T/HW ≈ 0,42) | 61 | 0 |
| `sur_mazgal_sirasi` | sur | onayli | 1012 | 0.670x0.482x0.998 | 0.67:0.48:1.00 | - | - | - | yerine mazgal_sirasi2 (KARAR 2) | 41 | 0 |
| `sur_mazgal_sirasi2` | sur | onayli | 2797 | 0.088x0.197x0.998 | 0.09:0.20:1.00 | - | - | - | kullanılmadı (dilim2 dişli) | 56 | 0 |
| `sur_romanos_kapisi` | sur | onayli | 5596 | 0.400x0.893x0.998 | 0.40:0.89:1.00 | - | - | - | kullanılmadı: kapı çerçevesi gw × gh ile çakışmalı (KARAR 4); pilot kapısız Mesoteikhion | 71 | 0 |
| `sur_stockade` | sur | onayli | 2658 | 0.814x0.592x0.998 | 0.82:0.59:1.00 | - | - | - | kullanılmadı | 54 | 0 |
| `sur_sur_merdiveni` | sur | onayli | 1649 | 0.908x0.686x0.998 | 0.91:0.69:1.00 | - | - | - | yerine merdiveni2 (KARAR 2) | 57 | 0 |
| `sur_sur_merdiveni2` | sur | onayli | 4174 | 0.184x0.611x0.998 | 0.18:0.61:1.00 | - | - | - | kullanılmadı (pilotta merdiven prosedürel) | 57 | 0 |
| `sur_yikik_kule` | sur | onayli | 3716 | 0.998x0.943x0.998 | 1.00:0.95:1.00 | - | - | - | kullanılmadı (gedik kulesi pilot dışı) | 61 | 0 |
