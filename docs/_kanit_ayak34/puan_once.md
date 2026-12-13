# G34 — taban (önce) şeritlerinin bağımsız puanları

İki ayrı inceleyici (Agent, general-purpose, yalnız Read). Ölçüt: (a) basan ayak kayıyor mu, (b) ayak zemine basıyor mu
(havada/gömük), (c) adım/dönüş doğal mı; 1–10. Beklenen sonuç söylenmedi. Şeritler: `kare/serit_once_*.jpg`
(taban `wip/aa27fix` a3d6cd17 + yalnız AYAKKAYMA denetim kancası; sahne `tests/_ayak34/sahne.tscn`).

Not: egim/merdiven/engebe şeritlerinde (ilk çekim) kişi yokuşun, basamağın ve taşların büyük ölçüde yanında/önünde
yürüyordu (inceleyici B: "walks beside the ramp"); sahnede başlangıç noktaları yokuşa/basamağa/taşa alındı, bu dokuzu
yeniden çekilip yeniden puanlandı (aşağıda "ikinci çekim").

| şerit | A a | A b | A c | B a | B b | B c | A: en kötü | B: en kötü |
|---|---|---|---|---|---|---|---|---|
| kalkis_nihat_kalkis | 8 | 8 | 7 | 8 | 8 | 7 | ilk adımda basan ayak işaretine göre hafif yuvarlanıyor | boştan çıkışta sürtünen ilk adım |
| kalkis_nihat_durus | 7 | 8 | 7 | 7 | 8 | 7 | işaret arka topuğun gerisinde kalıyor | işaret arkadaki ayağın gerisinde |
| kalkis_fatih_kalkis | 4 | 6 | 4 | 4 | 6 | 4 | işaretler ayaktan 50–100 px uzak, kamburlaşan çömelme | işaretler uzak, sendeleyen dev adımlar |
| kalkis_fatih_durus | 3 | 5 | 3 | 2 | 5 | 2 | kişi kameradan çıkıp geri sıçrıyor | ışınlanır gibi duruş |
| kalkis_asker_kalkis | 6 | 8 | 7 | 8 | 8 | 7 | arka topuk ilk adımda kayıyor | ilk adımdan önce sürtünme |
| kalkis_asker_durus | 8 | 8 | 8 | 7 | 8 | 7 | yok | işaret kalkan postalın gerisinde |
| donus_nihat | 6 | 8 | 5 | 6 | 8 | 5 | dönüş basan ayakların üstünde dönme, adım yok | ayaklar yerinde dönüyor |
| donus_fatih | 6 | 7 | 4 | 6 | 7 | 4 | heykel gibi dönüş | katı dönüş, ayak adım atmıyor |
| donus_asker | 6 | 8 | 5 | 6 | 8 | 5 | basan ayakta dönme | postallar adım atmadan dönüyor |
| yavas_nihat | 2 | 7 | 2 | 5 | 8 | 4 | kişi ilerliyor, ayaklar hiç adım atmıyor (kızak) | adım yok, işaret ayağın önünde |
| yavas_fatih | 2 | 6 | 2 | 4 | 7 | 4 | kızak, ayaklar donuk | işaretler ayaktan uzak |
| yavas_asker | 2 | 7 | 2 | 4 | 8 | 4 | kızak | işaretler postalların yanında |
| konus_nihat | 7 | 8 | 6 | 5 | 7 | 5 | dizler sürekli bükük (çömelik yürüyüş) | işaretler geride, bükük dizli yürüyüş |
| konus_fatih | 4 | 6 | 4 | 4 | 6 | 4 | geniş bacaklı, çömelik, kambur | işaretler geride, kaftan yırtılıyor |
| konus_asker | 7 | 8 | 7 | 5 | 7 | 6 | bükük dizli sürtünen yürüyüş | işaretler postalların gerisinde |
| tasi_nihat | 7 | 8 | 6 | 5 | 7 | 5 | çömelik yürüyüş | çömelik, işaretler geride |
| tasi_fatih | 4 | 6 | 4 | 4 | 6 | 4 | çömelik, kambur, işaretler uzak | kaftan yırtılıyor, işaretler uzak |
| tasi_asker | 7 | 8 | 7 | 5 | 7 | 5 | bükük diz | işaretler geride; mızrak eteğin içinden |
| egim_nihat (ilk çekim) | 4 | 6 | 7 | 5 | 7 | 7 | işaret ayaktan çok geride | yokuşun yanında yürüyor |
| egim_fatih (ilk çekim) | 3 | 5 | 3 | 2 | 5 | 3 | işaretler dağınık, kameradan çıkıyor | ayaklar kare içinde sıçrıyor |
| egim_asker (ilk çekim) | 5 | 7 | 7 | 5 | 7 | 7 | işaret geride | yokuşun yanında |
| merdiven_nihat (ilk çekim) | 5 | 6 | 6 | 5 | 5 | 6 | işaretler ayaksız, topuk basamak kenarından sarkıyor | topuk kenardan sarkıyor |
| merdiven_fatih (ilk çekim) | 2 | 3 | 2 | 2 | 4 | 3 | kambur sürünüyor, merdivenin yanına sıçrıyor | merdivenden çıkıyor |
| merdiven_asker (ilk çekim) | 5 | 6 | 6 | 5 | 5 | 6 | alt basamağın üstünde havada ayak | postal kenarda havada, arkadaki basamağa giriyor |
| engebe_nihat (ilk çekim) | 4 | 6 | 7 | 5 | 6 | 7 | işaret ayaktan uzak | taşların yanında çimde yürüyor |
| engebe_fatih (ilk çekim) | 3 | 4 | 3 | 3 | 5 | 4 | çömelik, kameradan çıkıyor | kamera kaybediyor, kaftan |
| engebe_asker (ilk çekim) | 5 | 6 | 7 | 5 | 6 | 7 | işaretler geride | taş kenarında gömük görünüyor |

Fatih'in tabandaki sendelemesi (kameradan çıkıp geri sıçrama, "kamburlaşma") kök hareketi gömülü yürüyüş/koşu
animasyonundan (kalça bir döngüde 1,5 birim ileri gidip başa dönüyor; `_hip_sabitle` yalnız ortalamayı çıkarıyordu).
"Kaftan yırtılıyor" (turuncu parçalar) kumaş/ağ sorunu, bu işin dışı: rapora not.
