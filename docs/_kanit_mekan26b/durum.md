# G26b durum: SÜRÜYOR

Dal `wip/mekan26b` (taban `wip/ist2-birlesik` a7060bb9). Araç: Godot 4.4.1 başsız (`--import`, `tests/parse_check.tscn`).

## Faz 0: TAMAM
- Birleştirmeler: `origin/wip/mekan26` (7a42905b; iki izlenen `.uid` çakışması `scripts/npc/g_deri.gd.uid`, `g_deri_esleme.gd.uid`
  tabandan, `--ours`) ve `origin/wip/gmekan-paket` (ba14d74d; çakışmasız).
- Parse: `PARSECHECK PASS scripts=385`. Birleştirme sonrası tek koşu (`testler/faz0/`): Bölüm 9, 12, 3, 10a AUTOTEST PASS, SCRIPT ERROR 0, VISAUDIT 0.
- Paket "var / yok" (49 model + 8 doku):
  - var ve kullanılabilir (`var_mi` true): 46 onaylı + 2 koşullu onay (`anit_sutun` "yakın plan kullanma", `kis_agaci_3` "uzakta kullan";
    `GModel.var_mi` koşullu onayı kabul edecek biçimde genişletildi, koşulu çağıran uygular).
  - var ama `var_mi` false: `sur_dis_kule3` (şüpheli; G26c'nin, dokunulmadı).
  - YOK (model bekliyor): `otag2` (kullanılmaz; KARARLARIM 2 `otag3` geldi), `sokak_lambasi_1977`, `elektrik_diregi_1977`,
    `beton_direk_2026` (reddedildi → prosedürel kurulacak), `ordugah_cadir_buyuk`'un yeni sürümü yok (eskisi kullanılır).
  - `mekan2_katalog.json` yok; kayıtlar `assets/models/g/katalog.json`'da (`gercek`, `ref`, `doygunluk`, `durum`, `kategori: mekan2`).
- Ölçü tablosu: `olcum.md` (`tests/_mekan26b/olcum_tablo.py`; dört yan kareleri `kare/olcum/mekan2_*.jpg`).
- Sur pilotu kapalı: `IstSurlar.gm_sur_bayrak()` yalnız `GMODEL_SUR=1` ya da `--gmodel_sur=1` ile açık (`scripts/world/ist/surlar.gd:53-62`);
  bu dalda sur dosyalarına dokunulmadı. Çalışma kanıtı Faz D'de (sur bölümünde `M26DOKUM`'da `gm:sur_*` yok).
- `GModel.gercek_hedef(ad, ek)` (DÜZELTME 4), malzemede `ton` ve katalog `doygunluk` (dokunun doygunluğu `Image.adjust_bcs` ile bir kez; dosya değişmez).
