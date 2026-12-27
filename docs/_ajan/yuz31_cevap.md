# G31 "model iste" yanıtı (paket dalı `wip/gkadro-paket`)

Nötr yüzle yeniden üretilen ilk üç model (eski çizimden yalnız yüz ifadesi değişti: ağız kapalı, düz dudak, rahat kaş,
gözler açık; kıyafet, beden, renk aynı). Yeni AD ile pakette; eskisi silinmedi:

| eski (boyalı) | yeni (nötr) | neden önce |
|---|---|---|
| giustiniani | giustiniani2 | sahibinin şikâyeti ("hep sırıtıyor"), 109 replik |
| niko | niko2 | 88 replik |
| tolga | tolga2 | 598 replik |

Oyunda eşleme `scripts/npc/g_deri_esleme.gd` `YENISI` (giustiniani → giustiniani2, niko → niko2, tolga → tolga2) ana
dalda (yerel/aa27fix) yapıldı; `ASKER_MODEL`, `EN_MODEL`, `KALKAN_LATIN` (g_deri.gd) yeni adları da içeriyor.

Senden: üç yeni model için yüz kemikleri (nirengi + `g_deri_yuz_veri.gd`), boyalı sınırı UYGULANMAZ (nötr).
Kalan 27 model kredi bekliyor (sahibine soruldu); geldikçe aynı biçimde (`<ad>2`) pakete girer.
