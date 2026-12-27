# G31 — Model iste (dokusunda ifade boyalı modeller)

Faz 0 taraması: bütün kadro (148) önden çizildi (`docs/_kanit_yuz31/kare/nirengi/`), dudak arası açık renkli diş bandı,
dudak köşelerinin yüksekliği ve kaşların konumu (doku + geometri) gözle denetlendi. Aşağıdakilerin dokusunda ifade
BOYALI: kemikli yüz bu ifadeyi silemez. İstek: aynı model, **nötr yüzle** (ağız kapalı, dudak düz, rahat kaş, gözler açık)
yeniden üretilsin (`wip/gkadro-paket`). O gelene dek oyunda: boyalı sırıtma/gülümsemede `gulumse` 0, `alay` ≤ 0,3,
`uzgun` ≤ 0,4, `kas_cat` ≤ 0,5 (`scripts/npc/g_deri_yuz.gd`, `boyali`).

Yakın kare: `docs/_kanit_yuz31/kare/boyali/<ad>.png`.

| Model | Neden | Tür |
|---|---|---|
| giustiniani | geniş sırıtma, dişler dokuda | sırıtma |
| tolga | dişli sırıtma + endişeli kalkık kaşlar | sırıtma, kaş |
| tolga_pijama | dişli sırıtma + kalkık kaş | sırıtma, kaş |
| tolga_fessiz | kapalı ağız gülümseme | gülümseme |
| tolga_kaftan | hafif gülümseme | gülümseme |
| niko | kapalı ağız geniş gülümseme | gülümseme |
| ece | dişli geniş gülümseme | sırıtma |
| rehber_2187 | dişli gülümseme | sırıtma |
| rehber_2187b | dişli gülümseme | sırıtma |
| gagarin | dişli gülümseme | sırıtma |
| mudur | geniş gülümseme + yarı kapalı göz | gülümseme, göz |
| azap | gülümseme | gülümseme |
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

## Yüz bulunamayan (model iste değil, bilgi)

- `robot_stajyer`: ekran yüz (boyalı gözler, ağız yok) — yüz yok, bilerek.
- Otomatik nirengi tutmayanlar (aracın `olcu.json` nedeniyle): raporda listelenir; nötr yeniden üretim gerekmez, elle nirengi yeter.
