# Kol ekibine istek: kalkanla koşu (26 muhafızlar)

Yazan: duruş ve yere basma ekibi. Koşan gövde bizim, kalkan kolu sizin. Koda dokunmadık.

## Bugün ne görünüyor
26'da ok yağmurunda sipere koşan muhafızda iki kol birden başın üstünde dümdüz, kalkan yatay tepsi gibi başın tepesinde. Gövde koşuyor, kollar koşmuyor: hareket "tabak taşıyan adam" gibi okunuyor.

Kök, iki yerde:
- `rig.gd` `_shield_arms`: `shield_up` açıkken iki omuz da `-PI + 0,05` rad'a (dik yukarı) her karede yumuşatmasız yazılıyor. Koşu ile duruş arasında fark yok.
- `g_deri.gd` `_kalkan_yerlestir`: kalkan başın tepesine 4 cm pay, 7 cm öne ve 0,2 rad (11°) eğimle konuyor. İki el alttan tuttuğu için dirsekler ancak dik kalkınca yetişiyor.

## Nasıl görünmeli
İnsan ağır kalkanla koşarken onu tek kolla, gövdenin önünde ya da omzunda taşır; öbür kol dengeyi kurar.

**Koşarken (hız 1,7 m/sn üstü, klip `run`)**
- Kalkan **sol kolda**, tek kol. Üst kol öne 45–55° kalkık, dirsek 90–100° bükük, ön kol yatay ve göğsün önünde.
- Kalkanın üst kenarı kaş hizasında, göz üstünden görünür. Yüzü öne ve 35–45° yukarı bakar (gelen oka karşı), yatay değil. Ortası omuzdan 30–35 cm önde.
- **Sağ kol serbest:** koşu klibinin kendi sallanışı. Elinde mızrak ya da kılıç varsa kalça hizasında, ucu öne ve hafif aşağıda.
- Kalkan adımla birlikte 2–3 cm iner kalkar, 2–3° yalpalar; gövdeye çakılı durmaz. Kaynağı koşu klibindeki omuz hareketi olabilir (ağırlık 0,3), ayrı bir sinüs gerekmez.

**Dururken ya da çömelirken ok yağmurunda (hız 0,35 m/sn altı)**
- Bugünkü baş üstü tutuş kalabilir, ama eğim 0,2 yerine 0,5–0,6 rad (30–35°) olmalı ve kalkanın ortası başın 15–20 cm önüne gelmeli. O zaman dirsekler 80–110° bükülür, kollar dümdüz görünmez.
- İki elin biri tutamakta, öbürü alt kenarda: simetrik değil.

**Yürürken (0,35–1,7 m/sn):** ikisinin arası; ağırlık hızla kayar.

**Geçiş:** iki tutuş arası 0,25–0,35 sn yumuşak karışım. Şimdi `k = 1.0` ile tek karede atlıyor.

## Bizim yandan ne değişti (elinizi etkiler)
- Koşu klibi artık gövdeyi 7–13° öne eğik taşıyor (eskiden 0°), baş ufka bakıyor, leğen koşarken 5–9 cm daha yüksek. Kalkanın yeri baş kemiğinden hesaplanıyorsa kendiliğinden uyar.
- Koşuda gövde adımla birlikte gerçekten yükselip alçalıyor (uçuş evresi). Kalkan dünyaya göre düzleştirilirse başa çarpar; gövdeye bağlı kalmalı.

## Kabul ölçütü önerisi
- Yan ve ön 3/4 şeritte, koşan muhafızın iki dirseği de hiçbir karede 160°'den düz olmasın.
- Kalkan hiçbir karede başın tepesinden yukarıda tam yatay durmasın.
- Kalkan yüzü başa ve gövdeye girmesin; `KAVRAMAAUDIT` ve `ESYAAUDIT` 0 kalsın.
- Ölçü sahnesi: `tests/_g37/serit43.tscn` koşu şeridini yandan çeker (`kip=kos hiz=3.4 modeller=biz_muhafiz`).
