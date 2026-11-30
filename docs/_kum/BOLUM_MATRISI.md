# Bölüm × dünya matrisi (KUM HAVUZU D0)

Otomatik tarama: `python3 tools/kum/bolum_matrisi.py`. Birincil dünya, bölümün kullandığı kurucuların öncelik sırasıyla ilk eşleşen ailesidir (yeni sur seti > v2 hub > deniz > eski ova > eski şehir > ayrı set). Sayılar betikteki sabit `Vector3(`, `await` ve `autotest` geçişleri: taşımanın kabaca iş yükü.

## Özet

| Birincil dünya | Bölüm sayısı | Düzey adayı | Bölümler |
|---|---|---|---|
| yeni sur seti (v2 kesiti) | 29 | L1 adayı (dünya zaten v2; betik adlı noktaya) | 0, 4, 8y, 8y_towel, 12b, 17, 18b, 19, 19o, 20, 20o, 21, 22, 22o, 25, 26, 26o, 28o, 29, 29o, 30, 30o, 31o, 32o, 36b, 37o, 38o, 41o, 42b |
| İstanbul v2 hub | 8 | L1 adayı (hub; çapa sözleşmesi gerekir) | 6, 7, 10h, 11, 13, 23, 24, 44b |
| Haliç / deniz / Galata | 11 | L0 (deniz ailesi, D7) | 2, 9, 10b, 10g, 15, 17o, 18, 27, 33o, 39o, 43o |
| eski dünya: ordugâh / ova | 5 | L0 (önce dünyası v2'ye; mesafe/süre büyür) | 10, 10z, 16, 24o, 35o |
| ayrı set (iç mekân / başka yer) | 10 | set .kum (kendi orijinli, kapıyla bağlı) | 1, 3, 5, 8, 10a, 10l, 12, 14, 21o, 34o |

Toplam 63 bölüm dosyası, 74017 satır, 8241 sabit Vector3, 6267 await.

## Pilot (D5) için en kolay L1 adayları

Sabit konum + await toplamı en az olanlar (pilot önerisi 28o: suru fon olan, zaten yeni sette):

| Bölüm | Satır | Vector3 | await | Kadro |
|---|---|---|---|---|
| 8y_towel | 160 | 41 | 0 |  |
| 42b | 561 | 29 | 68 | Duelist |
| 41o | 557 | 41 | 57 | Duelist |
| 23 | 505 | 33 | 68 |  |
| 18b | 475 | 70 | 32 | CannonCrew |
| 29o | 696 | 56 | 52 |  |
| 30 | 718 | 70 | 38 | StoryDuel, Duelist |
| 29 | 706 | 74 | 43 | StoryDuel, Melee |
| 19o | 656 | 61 | 57 |  |
| 24 | 1086 | 93 | 54 |  |
| 0 | 807 | 113 | 35 | Assault |
| 11 | 848 | 43 | 124 |  |

## Bütün bölümler

| Bölüm | Satır | Vector3 | await | autotest | Birincil dünya | Kurucular (ilk 6) | Kadro katmanı | Düzey adayı | Not |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 807 | 113 | 35 | 12 | yeni sur seti (v2 kesiti) | LandWalls×12, Garrison×6, SurSet×4, SurSetSahne×3, SurOyun×2 | Assault | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 1 | 1224 | 75 | 128 | 25 | ayrı set (iç mekân / başka yer) | Garage×22, Bedroom×11 | Assault, Crowd | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 2 | 2089 | 120 | 121 | 39 | Haliç / deniz / Galata | Slipway×7, Galata×3, Ayasofya×1 | Assault, Crowd | L0 (deniz ailesi, D7) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 3 | 1521 | 132 | 177 | 28 | ayrı set (iç mekân / başka yer) | Garage×9, Bureau×5 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 4 | 1444 | 135 | 148 | 44 | yeni sur seti (v2 kesiti) | SeaWalls×39, Camp×25, Ayasofya×4, SurSet×1, Garage×1 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir; ayrı set (iç mekân / başka yer) |
| 5 | 1046 | 153 | 84 | 26 | ayrı set (iç mekân / başka yer) | Garage×26, Street2026×1 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 6 | 1880 | 138 | 242 | 32 | İstanbul v2 hub | ByzCity×36, CampDay×10, Vista×3, Garage×1 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | çok dünyalı: eski dünya: ordugâh / ova; ayrı set (iç mekân / başka yer) |
| 7 | 1540 | 163 | 185 | 24 | İstanbul v2 hub | CampDay×10, ByzCity×9, IstBaglama×5, World1453×1 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | ayrıca: eski dünya: ordugâh / ova |
| 8 | 1114 | 64 | 126 | 30 | ayrı set (iç mekân / başka yer) | HardwareStore×31, Garage×9 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 8y | 2132 | 365 | 118 | 22 | yeni sur seti (v2 kesiti) | SurHub×15, SiegeField×8, IstBaglama×6, World1453×3, CampDay×2 | Assault | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: İstanbul v2 hub; eski dünya: ordugâh / ova |
| 8y_towel | 160 | 41 | 0 | 0 | yeni sur seti (v2 kesiti) |  |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | 8y'nin beyaz havlu yan dosyası (8y sahnesinde koşar) |
| 9 | 1033 | 81 | 150 | 26 | Haliç / deniz / Galata | CampDay×10, Galata×2 |  | L0 (deniz ailesi, D7) | ayrıca: eski dünya: ordugâh / ova |
| 10 | 868 | 95 | 102 | 33 | eski dünya: ordugâh / ova | CampDay×10 | Crowd | L0 (önce dünyası v2'ye; mesafe/süre büyür) |  |
| 10a | 649 | 118 | 81 | 16 | ayrı set (iç mekân / başka yer) | OtagHall×3 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 10b | 1017 | 140 | 138 | 24 | Haliç / deniz / Galata | CampDay×4, Galata×2 |  | L0 (deniz ailesi, D7) | ayrıca: eski dünya: ordugâh / ova |
| 10g | 469 | 22 | 84 | 18 | Haliç / deniz / Galata | Galata×20 |  | L0 (deniz ailesi, D7) |  |
| 10h | 810 | 81 | 132 | 21 | İstanbul v2 hub | ByzCity×11 |  | L1 adayı (hub; çapa sözleşmesi gerekir) |  |
| 10l | 656 | 81 | 82 | 17 | ayrı set (iç mekân / başka yer) |  |  | set .kum (kendi orijinli, kapıyla bağlı) | yeraltı: lağım (kendi seti) |
| 10z | 535 | 45 | 74 | 19 | eski dünya: ordugâh / ova | CampDay×2 |  | L0 (önce dünyası v2'ye; mesafe/süre büyür) |  |
| 11 | 848 | 43 | 124 | 25 | İstanbul v2 hub | IstBaglama×4, CampDay×4 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | ayrıca: eski dünya: ordugâh / ova |
| 12 | 863 | 25 | 127 | 22 | ayrı set (iç mekân / başka yer) | OtagHall×16 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 12b | 726 | 127 | 52 | 21 | yeni sur seti (v2 kesiti) | SurHub×21, Garrison×5, IstBaglama×3, ByzCity×3 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: İstanbul v2 hub; eski dünya: ordugâh / ova |
| 13 | 1236 | 135 | 142 | 31 | İstanbul v2 hub | Garage×14, Galata×8, CampDay×8, Bureau×5, OtagHall×5, ByzCity×4 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir; ayrı set (iç mekân / başka yer) |
| 14 | 573 | 69 | 82 | 29 | ayrı set (iç mekân / başka yer) | Bureau×5 |  | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 15 | 1621 | 154 | 195 | 46 | Haliç / deniz / Galata | Garage×31, Monday×24, Street1977×13, Bureau×3, Galata×1 |  | L0 (deniz ailesi, D7) | ayrıca: ayrı set (iç mekân / başka yer) |
| 16 | 602 | 57 | 38 | 15 | eski dünya: ordugâh / ova | Garage×4, CampDay×2 |  | L0 (önce dünyası v2'ye; mesafe/süre büyür) | ayrıca: ayrı set (iç mekân / başka yer) |
| 17 | 1532 | 172 | 121 | 34 | yeni sur seti (v2 kesiti) | SeaWalls×4, Galata×4, Bureau×4, SurSet×1 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; ayrı set (iç mekân / başka yer) |
| 17o | 1098 | 190 | 55 | 16 | Haliç / deniz / Galata | Galata×10, World1453×6, HornWorld×2, GalataView×1, SiegeField×1 | CannonCrew, Walker | L0 (deniz ailesi, D7) | ayrıca: eski dünya: ordugâh / ova |
| 18 | 1110 | 207 | 31 | 23 | Haliç / deniz / Galata | Horn×12, World1453×3, Galata×1 | Crowd | L0 (deniz ailesi, D7) | ayrıca: eski dünya: ordugâh / ova |
| 18b | 475 | 70 | 32 | 11 | yeni sur seti (v2 kesiti) | Horn×7, Garrison×5, SurSet×1, World1453×1 | CannonCrew | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova |
| 19 | 783 | 90 | 83 | 23 | yeni sur seti (v2 kesiti) | SeaWalls×4, Galata×3, SurSet×2 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | ayrıca: Haliç / deniz / Galata |
| 19o | 656 | 61 | 57 | 13 | yeni sur seti (v2 kesiti) | Horn×2, SeaWalls×2, SurSet×1 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | ayrıca: Haliç / deniz / Galata |
| 20 | 1580 | 170 | 118 | 40 | yeni sur seti (v2 kesiti) | LandWalls×27, SurSet×5, SurSetSahne×5, SurOyun×3, Garrison×2 | Assault, WaveRunner, StoryDuel, Duelist, Gunner, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 20o | 816 | 94 | 75 | 20 | yeni sur seti (v2 kesiti) | LandWalls×10, SurSetSahne×5, SurSet×4, Garrison×1 | WaveRunner, CannonCrew, Gunner, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 21 | 1402 | 236 | 153 | 29 | yeni sur seti (v2 kesiti) | LandWalls×4, SurSet×2, SurSetSahne×2, Garrison×2, SurOyun×1 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 21o | 734 | 97 | 52 | 15 | ayrı set (iç mekân / başka yer) |  | WaveRunner | set .kum (kendi orijinli, kapıyla bağlı) | yeraltı: lağım (kendi seti) |
| 22 | 964 | 109 | 69 | 20 | yeni sur seti (v2 kesiti) | LandWalls×17, SurSet×5, Garrison×3, SurSetSahne×2 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 22o | 1870 | 287 | 115 | 25 | yeni sur seti (v2 kesiti) | LandWalls×24, Bogaz×4, SurSet×3, SiegeField×3, ThraceRoad×3, Garrison×2 | StoryDuel | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir |
| 23 | 505 | 33 | 68 | 17 | İstanbul v2 hub | ByzCity×3, Garrison×2 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | ayrıca: eski dünya: ordugâh / ova |
| 24 | 1086 | 93 | 54 | 21 | İstanbul v2 hub | Ayasofya×6, ByzCity×3, IstBaglama×2, Petrion×1 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | çok dünyalı: Haliç / deniz / Galata; eski dünya: şehir |
| 24o | 892 | 83 | 57 | 14 | eski dünya: ordugâh / ova | CampDay×8 |  | L0 (önce dünyası v2'ye; mesafe/süre büyür) |  |
| 25 | 1058 | 101 | 83 | 22 | yeni sur seti (v2 kesiti) | CampDay×8, LandWalls×7, Ayasofya×6, SurSet×3, ByzCity×3, Garrison×3 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: İstanbul v2 hub; eski dünya: ordugâh / ova; eski dünya: şehir |
| 26 | 3364 | 374 | 288 | 42 | yeni sur seti (v2 kesiti) | LandWalls×29, FallenCity×9, Ayasofya×9, Garrison×7, SurSet×6, SurSetSahne×4 | Assault, WaveRunner, StoryDuel, Duelist, Gunner, PoseCrew, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: İstanbul v2 hub; Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir; ayrı set (iç mekân / başka yer) |
| 26o | 1271 | 160 | 96 | 25 | yeni sur seti (v2 kesiti) | LandWalls×17, SurSet×4, SurSetSahne×2, Ayasofya×1 | Assault, WaveRunner, Duelist, Gunner, Crowd, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | ayrıca: eski dünya: şehir |
| 27 | 716 | 71 | 82 | 21 | Haliç / deniz / Galata | Galata×21, Bureau×4, Ayasofya×1 | Crowd | L0 (deniz ailesi, D7) | çok dünyalı: eski dünya: şehir; ayrı set (iç mekân / başka yer) |
| 28o | 1490 | 182 | 78 | 24 | yeni sur seti (v2 kesiti) | LandWalls×11, SurSet×5, SiegeField×2, SurSetSahne×1 | CannonCrew | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 29 | 706 | 74 | 43 | 13 | yeni sur seti (v2 kesiti) | SeaBattle×52, SeaWalls×2, SurSet×1 | StoryDuel, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | ayrıca: Haliç / deniz / Galata |
| 29o | 696 | 56 | 52 | 13 | yeni sur seti (v2 kesiti) | SeaBattle×50, SeaWalls×2, ThraceRoad×2, SurSet×1 |  | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova |
| 30 | 718 | 70 | 38 | 19 | yeni sur seti (v2 kesiti) | Blachernae×25 | StoryDuel, Duelist | L1 adayı (dünya zaten v2; betik adlı noktaya) |  |
| 30o | 1952 | 235 | 153 | 28 | yeni sur seti (v2 kesiti) | Blachernae×125 | WaveRunner, StoryDuel, Duelist, Gunner, NightArmy, Rout | L1 adayı (dünya zaten v2; betik adlı noktaya) |  |
| 31o | 1705 | 275 | 83 | 44 | yeni sur seti (v2 kesiti) | IstBaglama×17, FallenCity×12, LandWalls×7, Horn×6, SurSet×5, SurHub×4 | Crowd, Walker | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: İstanbul v2 hub; Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir |
| 32o | 1847 | 206 | 148 | 33 | yeni sur seti (v2 kesiti) | LandWalls×9, SurSet×3, SurSetSahne×1, Garrison×1 | Assault, CannonCrew, Walker | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 33o | 1530 | 196 | 91 | 26 | Haliç / deniz / Galata | Bogaz×101, SeaBattle×13, ThraceRoad×4 | CannonCrew | L0 (deniz ailesi, D7) | ayrıca: eski dünya: ordugâh / ova |
| 34o | 1503 | 148 | 75 | 29 | ayrı set (iç mekân / başka yer) | EdirneYard×54 | CannonCrew, Crowd | set .kum (kendi orijinli, kapıyla bağlı) |  |
| 35o | 1663 | 168 | 75 | 29 | eski dünya: ordugâh / ova | ThraceRoad×79 |  | L0 (önce dünyası v2'ye; mesafe/süre büyür) |  |
| 36b | 1380 | 186 | 89 | 15 | yeni sur seti (v2 kesiti) | LandWalls×6, SurSetSahne×5, SurSet×3, SurOyun×1, Garrison×1 | Assault, WaveRunner | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 37o | 1805 | 196 | 97 | 37 | yeni sur seti (v2 kesiti) | LandWalls×26, Bogaz×5, SurSet×3, SurSetSahne×2, SeaBattle×2, Garrison×2 | Assault, WaveRunner, Gunner, Melee | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir |
| 38o | 2085 | 204 | 98 | 34 | yeni sur seti (v2 kesiti) | SeaBattle×15, ThraceRoad×6, Ayasofya×6, Petrion×4, Horn×3, World1453×3 | Assault | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: Haliç / deniz / Galata; eski dünya: ordugâh / ova; eski dünya: şehir |
| 39o | 1135 | 132 | 71 | 24 | Haliç / deniz / Galata | Petrion×64 |  | L0 (deniz ailesi, D7) |  |
| 41o | 557 | 41 | 57 | 11 | yeni sur seti (v2 kesiti) | TrainingYard×22, SurSet×5, SurSetSahne×2, LandWalls×2, SiegeField×1 | Duelist | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 42b | 561 | 29 | 68 | 12 | yeni sur seti (v2 kesiti) | TrainingYard×16, SurSet×4, LandWalls×3, SurSetSahne×1 | Duelist | L1 adayı (dünya zaten v2; betik adlı noktaya) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 43o | 1026 | 138 | 173 | 20 | Haliç / deniz / Galata | CampDay×7, Ayasofya×2, Galata×1, World1453×1 | Walker | L0 (deniz ailesi, D7) | çok dünyalı: eski dünya: ordugâh / ova; eski dünya: şehir |
| 44b | 2283 | 235 | 122 | 35 | İstanbul v2 hub | ByzCity×2, Ayasofya×1 |  | L1 adayı (hub; çapa sözleşmesi gerekir) | ayrıca: eski dünya: şehir |
