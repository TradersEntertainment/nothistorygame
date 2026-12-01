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

## Faz A: TAMAM
- Ordugâh (CampDay): yuvarlak `otag3` gerçek ölçüde (çap 14 m; çarpışma r 7,05 aynı) + prosedürel yaldızlı alem; kapı tuğları ve
  yol sırası `sancak2` kırmızı / `tug2` / `sancak2` yeşil (doku kırmızısı boyandı) / boş; asker çadırları `asker_cadiri2`
  (Night.tent, Scenery.camp, v2 `can`; sırık demetli `cadir_can` beş kancadan çıktı), iki bez tonu; mutfak tezgâhı `ordugah_tezgah`;
  nişan hedefi `esya_nisan_hedefi`; saman `saman_yigini2`; pembe taş öbeği → `tas_grubu_gri`, turuncu kütük türü çıktı; miğferli
  Avrupalı → börk; büyük top `esya_bombard_namlu` + `esya_bombard_kizak` (oyun boyu, düğümler aynı); `gulle_yigini2`;
  Urban'ın ocağı `urban_firin` + kalıp `urban_kalip` (batı/kuzeye kaydı; Urban, örs, aşınma maskesi birlikte).
- v2 otağı `otag3` (×0,93; alem tepesi konma noktası 11,7 m), havada kalacak prosedürel pano/kapı/alem kurulmaz.
- Anıtlar: `ayasofya2`, `aya_irini3` (kurşun gri kubbe, eskisinden büyük), `bukoleon2b`, `polyeuktos3` (parsele sığar), Çemberlitaş
  `anit_sutun`, Tekfur bileşik (`tekfur3` gövde, sur kesiti/kuleler/avlu eski kurucudan; `kuzeybati_saray.gd`'ye yalnız govdesiz bayrağı,
  KARARLARIM 10), Küçük Ayasofya soldu (doygunluk 0,4). Köprü: `tas_kopru2` kambur güverteli → eski kurucu + su (yeniden üret).
- Sınama (`testler/fazA/`): Bölüm 9, 10, 11, 25 AUTOTEST PASS, SCRIPT ERROR 0, VISAUDIT 0.
