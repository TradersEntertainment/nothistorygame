# G31b — Model iste (nötr yüzlü yeniden üretim; Tripo üretimi bu görevde YASAK, istek sahibine)

## 1. Önce: Tolga'nın kılıkları (DÜZELTME 14)
`_tolga_ad` (`g_deri_esleme.gd`) Tolga yüzlü kişiye kılığına göre dört model seçer; `YENISI` yalnız fesli `tolga`'yı
`tolga2`'ye çevirir. Şu üçü hâlâ BOYALI ifadeli (oyunda sınırlı genlik: `gulumse` 0, `alay` ≤ 0,3, ...):

| Model | Kılık (oyunda ne zaman) | Boyalı | İstek |
|---|---|---|---|
| tolga_fessiz | koyu takım, şapkasız (fessiz sahneler) | kapalı ağız gülümseme | `tolga_fessiz2`: nötr yüz (tolga2'nin yüzü), fessiz takım |
| tolga_kaftan | kaftanlı (Osmanlı kılığı) | hafif gülümseme | `tolga_kaftan2`: nötr yüz, kaftan |
| tolga_pijama | pijama (15. bölümün pijamalı kurtarışı) | dişli sırıtma + kalkık kaş | `tolga_pijama2`: nötr yüz, pijama |

Gelince: `python3 tools/yuz/yuz.py <ad>2` (+ elle nirengi `olcu.json`), `cene_ayar.py`, `kapak_denetim.py`, `veri.py`;
`YENISI`'ye eşleme (o dosya bu görevin dışında).

## 2. G31 listesinin kalanı (yakın kareler `docs/_kanit_yuz31/kare/boyali/`)
Giustiniani, Tolga (fesli) ve Niko'nun nötr yüzlü yenileri geldi (`giustiniani2`, `tolga2`, `niko2`: tam ifade, boyalı sınırı
yok). Kalan 24:

| Model | Neden | Tür |
|---|---|---|
| ece | dişli geniş gülümseme | sırıtma |
| rehber_2187 | dişli gülümseme | sırıtma  (oyunda yenisi var: `YENISI`) |
| rehber_2187b | dişli gülümseme | sırıtma |
| gagarin | dişli gülümseme | sırıtma |
| mudur | geniş gülümseme + yarı kapalı göz | gülümseme, göz |
| azap | gülümseme  (oyunda yenisi var: `YENISI`) | gülümseme |
| ceneviz_tuccar | gülümseme | gülümseme |
| cayci | gülümseme | gülümseme |
| buro_nuran | gülümseme | gülümseme |
| deniz | gülümseme | gülümseme |
| s1977_cocuk | gülümseme | gülümseme |
| venedik_denizci | gülümseme | gülümseme |
| edirneli_kadin | gülümseme | gülümseme |
| lutfi | hafif gülümseme | gülümseme |
| zaganos | çatık (kızgın) kaş | kızgın kaş |
| karaca_bey | çatık (kızgın) kaş | kızgın kaş |
| saniye | çatık kaş, sert bakış | kızgın kaş |
| buro_hatice | çatık kaş | kızgın kaş |
| leonardo | çatık kaş, asık ağız | kızgın kaş |
| newton | çatık kaş | kızgın kaş |
| hamal | endişeli kalkık kaş | kaş |
| dervis | üzgün kaş | kaş |
| tuccar | gözler kapalı/kısık (kırpma görünmez) | kapalı göz |
| cengiz | kısık göz | kısık göz |
