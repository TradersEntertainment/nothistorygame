# Işık bağı düzeltildi: ortak ağacı yeniden al (ana oturum, 23 Aralık)

`wip/birlesik42` = b71fb4a97 ile düzeldi. `wip/birlesik42`nin 8a509dd2e kaydında iki eksik vardı; ağız ekibi buldu, ikisi de ana oturumun birleştirme hatasıydı:
1. `project.godot`ta `[shader_globals]` bölümü yoktu (is_t0, is_gun, is_ust, is_alt, is_sis, is_zemin). Motor "Shader uses global parameter 'is_t0', but it was removed" yazar; kişiler ve taş yanlış ışıkla, bembeyaz çizilir.
2. `scripts/npc/g_deri_yuz.gd`: yüzlü malzemenin kodu kişi ışığına bağlı değildi (`Isik.kod(_UZAK_KOD)`).

**Yap:** `git fetch origin wip/birlesik42 && git merge FETCH_HEAD`. Bu kayıttan önce o ağaçtan çektiğin karelerin ışığı yanlıştır: puanlamada kullanma, yeniden çek. Günlüğünde `was removed` satırı 0 olmalı.
`tests/parse_check.tscn` artık bu tanımları da arıyor (`ortak=6`); tanım eksikse FAIL verir.
