# G34 — bağımsız inceleme, tur 1 (kör)

İki yeni inceleyici (Agent, general-purpose, yalnız Read). 36 şerit karışık sırada, nötr adla (sNN_durum_kişi): 27 sonra
(o anki kod, `f64e3855` sonrası) + 9 taban (egim/merdiven/engebe ikinci çekim). Hangisinin önce/sonra olduğu söylenmedi.
Eşleme: aşağıda "sürüm" sütunu.

| şerit | sürüm | A a | A b | A c | B a | B b | B c | öne çıkan kusur |
|---|---|---|---|---|---|---|---|---|
| donus_fatih | sonra | 6 | 7 | 4 | 8 | 8 | 7 | kaftan altında dönüş yerinde dönme gibi |
| egim_asker | sonra | 6 | 7 | 4 | 6 | 7 | 4 | 74–80 arka bacak yokuşta yere yatık uzanıyor |
| donus_nihat | sonra | 5 | 8 | 4 | 8 | 9 | 7 | ayaklar yerinde dönüyor, adım belirgin değil |
| merdiven_nihat | ÖNCE | 5 | 5 | 6 | 7 | 6 | 7 | ayak basamak kenarından sarkıyor |
| merdiven_asker | sonra | 6 | 6 | 3 | 7 | 6 | 5 | 74–77 arka bacak geriye yatay fırlıyor |
| kalkis_fatih_kalkis | sonra | 6 | 7 | 5 | 7 | 8 | 5 | 58–64 çömelme (Fatih'in yürüyüş animasyonu) |
| engebe_nihat | ÖNCE | 3 | 6 | 6 | 6 | 6 | 7 | işaret ayakların önünde kalıyor |
| konus_nihat | sonra | 6 | 8 | 6 | 8 | 8 | 8 | 40–43 diz abartılı kalkıyor |
| tasi_fatih | sonra | 6 | 6 | 3 | 7 | 8 | 5 | çömelik yürüyüş |
| egim_fatih | ÖNCE | 2 | 4 | 3 | 3 | 6 | 3 | işaretler ayaktan uzak, kameradan çıkıyor |
| kalkis_nihat_kalkis | sonra | 7 | 8 | 7 | 8 | 9 | 8 | küçük |
| engebe_asker | sonra | 7 | 7 | 7 | 8 | 7 | 7 | 83 burun taş kenarına giriyor |
| yavas_nihat | sonra | 4 | 8 | 3 | 8 | 9 | 6 | sürtünme adımları, ayak az kalkıyor |
| tasi_asker | sonra | 7 | 8 | 7 | 8 | 8 | 7 | diz yüksek |
| egim_nihat | sonra | 6 | 7 | 4 | 7 | 7 | 5 | 74–77 arka bacak yatay |
| egim_asker | ÖNCE | 3 | 6 | 6 | 5 | 4 | 6 | işaret çimde, ayaktan uzak |
| egim_nihat | ÖNCE | 3 | 7 | 6 | 5 | 6 | 7 | işaret çimde, ayaktan uzak |
| konus_asker | sonra | 7 | 8 | 7 | 8 | 8 | 7 | küçük |
| merdiven_fatih | ÖNCE | 3 | 5 | 2 | 4 | 5 | 3 | kambur, kameradan çıkıyor |
| engebe_fatih | ÖNCE | 3 | 5 | 3 | 5 | 6 | 3 | çömelme, işaretler ayaksız |
| engebe_fatih | sonra | 6 | 6 | 4 | 6 | 6 | 4 | 59–62 çömelme |
| kalkis_fatih_durus | sonra | 6 | 7 | 4 | 6 | 7 | 5 | 100 çömelme |
| donus_asker | sonra | 4 | 8 | 3 | 9 | 9 | 7 | dönüşte basan ayak üstünde dönme / küçük sürtünme |
| merdiven_asker | ÖNCE | 4 | 6 | 6 | 5 | 5 | 6 | basamakta havada postal |
| engebe_nihat | sonra | 7 | 7 | 7 | 8 | 7 | 7 | küçük |
| yavas_fatih | sonra | 5 | 7 | 4 | 8 | 8 | 6 | sürtünme adımı |
| tasi_nihat | sonra | 7 | 8 | 6 | 8 | 8 | 8 | diz yüksek |
| konus_fatih | sonra | 6 | 6 | 3 | 7 | 8 | 5 | çömelme |
| egim_fatih | sonra | 5 | 6 | 2 | 6 | 7 | 3 | yokuşta çömelme |
| engebe_asker | ÖNCE | 4 | 7 | 6 | 6 | 6 | 7 | işaretler ayağın önünde |
| kalkis_nihat_durus | sonra | 6 | 8 | 7 | 7 | 9 | 8 | 94 sol ayak iki kez basıyor |
| merdiven_nihat | sonra | 6 | 6 | 4 | 7 | 6 | 5 | 74–77 arka bacak geriye yatay |
| merdiven_fatih | sonra | 4 | 5 | 3 | 6 | 5 | 3 | çömelik tırmanış |
| yavas_asker | sonra | 5 | 8 | 4 | 8 | 9 | 6 | sürtünme adımı |
| kalkis_asker_kalkis | sonra | 7 | 8 | 7 | 8 | 9 | 8 | yok |
| kalkis_asker_durus | sonra | 6 | 6 | 6 | 7 | 7 | 7 | arka ayak uzun süre burnunda |

Tur 1'den sonra yapılanlar (kod `6fe346ff` → sonraki kayıt): arkadaki ayak önündeki basamağa göre kaldırılmaz (yalnız
kalçanın önüne geçince), dönüşte eşik 26° + dönüşün ilerisine iniş + yüksek adım, yavaş yürüyüşte uzun ve belirgin
adım (iniş hızın 0,7 sn önünde, en az 6 cm kalkış), bırakılan kilidin kavisi yalnız animasyonun kalkışı yetmeyince
(diz abartısı), durunca basan ayağın eğimi evin düzlüğüne iner (burnunda kalmaz).
Fatih'in "çömelme"si ayak işi değil: başı yürüyüşte 10 cm iniyor, model/leğen yalnız 3–5 cm (animasyonun kendi gövde
eğilmesi); kapsam dışı, rapora not.
