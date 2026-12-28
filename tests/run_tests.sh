#!/usr/bin/env bash
# Bölüm 1-15'i bütün yollardan kendi kendine oynatır (ekransız).
# Kullanım: GODOT=/path/to/godot tests/run_tests.sh
# Hızlı mod (sürüm yayınında): QUICK=1 — her bölüm bir kez (varsayılan yol) + iki tarafın kilit yolları
# (6/7/10 Bizans, 17/23/25 Osmanlı), kuşatma kapısı (12 → 17) ve merdiven/arena/hareket testleri. ~15 dk.
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1
fail=0
# Ayrıştırma: bütün betikler yüklenir (ayrıştırılamayan bölüm açılmaz, testi de beş dakika sessizce bekletir)
out=$(timeout 120 "$GODOT" --headless --path . res://tests/parse_check.tscn 2>&1)
echo "$out" | grep -E "PARSECHECK|Parse Error|Compile Error"
echo "$out" | grep -q "PARSECHECK PASS" || fail=1
# Eşya fiziği deney sahnesi (v0.99.123): tekme, eğim, merdiven, patlama, destek; ESYAAUDIT sorun=0
out=$(timeout 300 "$GODOT" --headless --path . res://tests/_ist/esya_fizik.tscn 2>&1)
echo "$out" | grep -E "ESYATEST|SCRIPT ERROR" | tail -2
echo "$out" | grep -q "ESYATEST PASS" || fail=1
# Takılma denetimi: bitmiş tweeni bekleyen akışlar (replik uzun okununca oyun kilitlenir)
python3 tests/check_tween_await.py || fail=1
# Metni yazılmamış replik/arayüz anahtarı (ekranda anahtarın kendisi görünür)
python3 tests/check_keys.py >/dev/null || { python3 tests/check_keys.py | grep -v "^anahtar"; fail=1; }
# Sonucu olmayan eylem: yazılıp hiçbir yerde okunmayan hikâye bayrağı (izin listesi dışında)
python3 tests/check_consequences.py || fail=1
# Repliği söyleten karakter ses haritasındakiyle aynı (v0.99.12: 25'te Halil, Hikmet'in sesiyle konuşuyordu)
python3 tests/check_speakers.py | grep -v PASS; python3 tests/check_speakers.py >/dev/null || fail=1
# Duygu etiketli seslendirme metni altyazıyla aynı cümle mi (eski cümle okunmasın)
python3 tests/check_inline.py | tail -1; python3 tests/check_inline.py >/dev/null || fail=1
python3 tests/check_voice_rules.py | tail -1; python3 tests/check_voice_rules.py >/dev/null || fail=1
python3 tests/check_export_refs.py | tail -1; python3 tests/check_export_refs.py >/dev/null || fail=1      # paketli oyunda olmayan sınıfa bağlanma (v0.99.81)
# Kuşatma sonuçlarının izi (docs/BRANCHING_V3.md): sonraki sayfalarda okunmayan sonuç hata (v0.93'ten beri)
python3 tests/check_outcomes.py || fail=1
# Final yolculuğu verisi (assets/data/journey.json, tools/journey_data.py) hikâye haritasıyla güncel mi, küçük resimler var mı
python3 tools/journey_data.py --check || fail=1
# Seslendirme dosyaları: boş (0 bayt) mp3 hata (Godot geçersiz içe aktarır; D21_M_1 "...!" böyleydi). Seviye tablosu
# (VoiceGain) güncel mi: seslendirilmiş ama ölçülmemiş replik (bilgi). Tablo v0.75'te kurulmuştu, sonraki ~1870 replik
# hiç ölçülmemişti; yeniden üretilen sesler de eski kazancı taşıyordu.
python3 - <<'PYEOF' || fail=1
import csv, os, sys
d = "assets/audio/voice/tr"
have = {f[:-4] for f in os.listdir(d) if f.endswith(".mp3")}
empty = sorted(k for k in have if os.path.getsize(os.path.join(d, k + ".mp3")) == 0)
seen = {r["anahtar"] for r in csv.DictReader(open("docs/voice/CONSISTENCY.csv", encoding="utf-8"))}
miss = sorted(have - seen - set(empty))
hint = " (%s%s): python3 tools/voice_consistency.py && python3 tools/voice_gain.py" % (", ".join(miss[:5]), "…" if len(miss) > 5 else "")
print("VOICEGAIN: %d seslendirilmiş replik seviye tablosunda yok%s" % (len(miss), hint if miss else ""))
keys = {r[0] for r in csv.reader(open("i18n/strings.csv", encoding="utf-8")) if r}
orphan = sorted(k for k in have if k not in keys)
if orphan:
    print("VOICEGAIN: metni silinmiş replikten kalan ses dosyası (silinebilir): " + ", ".join(orphan))
if empty:
    print("VOICEGAIN FAIL: boş ses dosyası: " + ", ".join(empty))
    sys.exit(1)
PYEOF
# Parçalı koşu (tam paket birkaç makineye bölünür): SHARD=k SHARDS=n — koşuların sıra numarası n'e bölününce k kalanı
# verenler bu makinede koşar; ön denetimler her parçada, paket sonu denetimleri (menü dönüşü, titreşen yüzey) yalnız
# SHARD=0'da koşar. LIST=1: hiçbir şey koşmadan bu parçanın koşu satırlarını yazar.
_run_n=0
run() {
  if [ -n "${SHARD:-}" ]; then
    _run_n=$((_run_n + 1))
    [ $((_run_n % ${SHARDS:-8})) -eq "$SHARD" ] || return
  fi
  if [ "${LIST:-0}" = "1" ]; then echo "RUN $*"; return; fi
  if [ "${QUICK:-0}" = "1" ]; then
    case " $* " in
      *" --autotest "*|*" --autotest=byz "*|*" --autotest=osm "*|*"--chapter=12 --autotest=next "*|*"--chapter=12b --autotest=next "*) ;;
      *) return ;;
    esac
  fi
  # Her koşu en fazla 5 dakika: takılan bir yol bütün paketi kilitlemesin. MAXFPS=20: CI'ın yavaş makinesi gibi düşük kare
  # hızında (v0.93; yalnız CI'da çıkan WALKTHRU/VISAUDIT ve gülle öngörüsü hataları yerelde böyle bulundu)
  out=$(timeout 300 "$GODOT" --headless ${MAXFPS:+--max-fps "$MAXFPS"} --path . -- "$@" 2>&1)
  [ $? -eq 124 ] && echo "AUTOTEST TIMEOUT $*"
  # WALKTHRU (v0.91, Unclip.walk_audit): sahne betiğinin yürüttüğü karakter bir katının yüzeyinden geçti. v0.91'in
  # bulguları (38o, 39o) ve yalnız CI'da çıkanlar (26o, 12b) düzeltildi; paket 20 FPS'te de temiz: v0.93'ten beri hata
  echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|Parse Error|WARN_|VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT|JOURNEY|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)|^HAREKETAUDIT|^(VISAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT)(_ADAY)? |^GORUNMEZSINIR |^YUKLEMEAUDIT_(ADAY|KESIN) " | awk '!seen[$0]++'
  echo "$out" | grep -q "AUTOTEST PASS" || fail=1
  echo "$out" | grep -q "SCRIPT ERROR" && fail=1
  # G25b kadro modelleri (GDERI=1 ile koşulunca): eski bebekte kalan kişi ve GDERIAUDIT adayı sayımı (bilgi; düşürmez).
  # Ayrıntı satırları (yol, konuşan, tip, neden) GDERILISTE=1 ile basılır.
  g_yok=$(echo "$out" | grep -c "^GDERI yok"); g_aday=$(echo "$out" | grep -c "^GDERIAUDIT_ADAY")
  [ $((g_yok + g_aday)) -gt 0 ] && echo "GDERISAYIM yok=$g_yok aday=$g_aday :: $*"
  [ "${GDERILISTE:-0}" = "1" ] && echo "$out" | grep -E "^GDERI yok|^GDERIAUDIT_ADAY"
  # Ağır çekim/donma takılı kaldıysa (Fx bekçisi sıfırladı) bu bir hata
  echo "$out" | grep -q "WARN_FX_STUCK" && fail=1
  # G27 KAVRAMAAUDIT (GDERI=1): avuç kabzadan > 1,5 cm ya da parmak ucu kabza yüzeyinden > 1 cm (g_deri.gd _kavrama_denetle)
  echo "$out" | grep -E "^(KAVRAMAAUDIT|KVDBG) " | awk '!seen[$0]++'
  echo "$out" | grep -q "^KAVRAMAAUDIT " && fail=1
  # Eşya uzaktakine havada uçarak geçti (kol boyundan uzun): biri taşır ya da veren yaklaşır (Handover.audit_distance)
  echo "$out" | grep -q "^WARN_FLY_ITEM " && fail=1
  # Görsel denetim (hud._vis_audit / _ground_audit): havada, gömülü, katının içinde, iç içe, görünmeyen konuşan
  # karakter ve oyuncunun boşlukta tutulması hatadır. Bu sınıflar v0.70'te sıfırlandı; yenisi sessizce birikmesin.
  echo "$out" | grep -q "^VISAUDIT " && fail=1
  echo "$out" | grep -q "WARN_VOID_TELEPORT" && fail=1
  echo "$out" | grep -q "^WALKTHRU " && fail=1
  # Silah denetimi (v0.99.21, Melee._arm_audit): yakındaki saldırgan rakibe karşı elde kılıç yok
  echo "$out" | grep -q "^ARMAUDIT " && fail=1
  # Bölüm sonunda elde (kamerada) unutulmuş eşya (v0.97.1, Hud._held_audit): 37o'da zil ve kalkan bölüm sonuna dek kalıyordu
  echo "$out" | grep -q "^HELDAUDIT " && fail=1
  # Eşya fiziği (v0.99.123, EsyaFizik denetimi): uyanan fıçı/sandık düştü, havada ya da gömülü dondu, geçidi tıkadı, sınırı aştı
  echo "$out" | grep -qE "^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)" && fail=1
  # Tolga'nın hareket hissi (v0.99.123, HareketHis denetimi): zıplama tepesi/menzil sınırı aşıldı, kamera sahipliği bozuldu
  echo "$out" | grep -q "^HAREKETAUDIT " && fail=1
  # Final yolculuğu (Bölüm 15): oynanan bir durak haritada yok ya da kartlar üst üste
  echo "$out" | grep -q -e "^JOURNEY_MISS" -e "^JOURNEY_OVERLAP" && fail=1
  # G17 denetimleri (tests/_denetim17/denetim17.gd): hayvan havada/gömük (VISAUDIT, yukarıda), görünmez zemin, iş
  # istasyonu aleti, donuk bekleme. "_ADAY" satırları yalnız listelenir; kesinleşen tür (KESIN) eksiz basar ve düşürür.
  echo "$out" | grep -qE "^(GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT) " && fail=1
  # G19 yükleme canlılığı (LoadingScreen.nabiz, YUKLEMEAUDIT): kurulum penceresinde ana iş parçacığının en uzun boşluğu.
  # Tek başına koşuda hedef < 1000 ms (_ADAY listelenir); CI ve parçalı pakette CPU paylaşıldığı için kesin hata
  # Windows eşiğinde, ≥ 5000 ms
  echo "$out" | grep -q "^YUKLEMEAUDIT_KESIN " && fail=1
}
run --chapter=0 --autotest
for v in "" "=kick" "=red"; do run --autotest$v; done
for v in "" "=perfect" "=chain" "=chainfail" "=red" "=swimshore" "=swimsneak" "=swimchain" "=bos"; do run --chapter=2 --autotest$v; done
for v in "" "=tea" "=confiscate" "=seal" "=lie" "=radio"; do run --chapter=3 --autotest$v; done
for v in "" "=item" "=caught" "=market" "=chain" "=nofez" "=fall" "=fez" "=wet"; do run --chapter=4 --autotest$v; done
for v in "" "=call" "=confiscated" "=sealed" "=noradio"; do run --chapter=5 --autotest$v; done
for v in "" "=b" "=c" "=y" "=letter" "=byz" "=byzmistake" "=byzfail" "=byzclimb" "=byzgive"; do run --chapter=6 --autotest$v; done
for v in "" "=tea" "=lost" "=form" "=wall" "=wallkeep" "=byz" "=byzniko" "=byzcell" "=fez"; do run --chapter=7 --autotest$v; done
for v in "" "=ride" "=caught" "=late" "=heist" "=call" "=rulefree" "=tea" "=known" "=unknown"; do run --chapter=8 --autotest$v; done
# Ara Bölüm "Beyaz Havlu" (8y; yalnız Bizans yolu, 8 ile 9 arasında): uyarısız/uyarılı/sınır dışı, açılmış mühür, doğru söz, 8.4, Sinerji (tavuk)
for v in "" "=warn" "=dep" "=opened" "=honest" "=hikmet" "=sinerji"; do run --chapter=8y --autotest$v; done
for v in "" "=b" "=c" "=y" "=arch" "=none" "=fatih" "=cell" "=hikmet" "=lagim" "=cube" "=gifts"; do run --chapter=9 --autotest$v; done
for v in "" "=fail" "=honest" "=selfie" "=byz" "=retry" "=fez"; do run --chapter=10 --autotest$v; done
for v in "" "=arrest" "=escape" "=persuade" "=help" "=helpwall" "=lost" "=fired" "=hikmet" "=niko"; do run --chapter=11 --autotest$v; done
for v in "" "=leblebi" "=twokings" "=repair" "=kitchen" "=retry" "=hikmet" "=nihat" "=urban"; do run --chapter=12 --autotest$v; done
for v in "" "=miss" "=wrong" "=depot" "=together" "=stay" "=w4" "=meclis" "=kitchen" "=city"; do run --chapter=13 --autotest$v; done
for v in "" "=eye" "=boom" "=untaped" "=tape" "=ulighter"; do run --chapter=10b --autotest$v; done
for v in "" "=fire" "=noleb" "=thermos"; do run --chapter=10z --autotest$v; done
for v in "" "=fatih" "=late"; do run --chapter=10g --autotest$v; done
for v in "" "=refuse"; do run --chapter=10a --autotest$v; done
for v in "" "=collapse" "=retreat" "=leb"; do run --chapter=10l --autotest$v; done
for v in "" "=leb" "=late"; do run --chapter=16 --autotest$v; done
for v in "" "=shame" "=save" "=save1" "=honest" "=open" "=pass"; do run --chapter=10h --autotest$v; done
for v in "" "=lie" "=year" "=d2" "=d3"; do run --chapter=12b --autotest$v; done
for v in "" "=forge" "=recruit" "=resign" "=newmodel" "=wrong" "=sicil_good" "=sicil_bad" "=recruit_bad"; do run --chapter=14 --autotest$v; done
for v in "" "=missed" "=wrong" "=wrong_recall" "=wrong_stay" "=recruit" "=w4" "=forge" "=resign" "=newmodel" "=pyjama" "=stay" "=leblebi" "=fixed" "=liar" "=boom" "=gunner" "=w6" "=w7" "=w8" "=founder" "=w13" "=w10" "=w11" "=w12" "=sealed" "=evening" "=eaves" "=water" "=fates" "=card" "=people" "=people_osm"; do run --chapter=15 --autotest$v; done
# Perde IV · Hasar Tespit
for v in "" "=two" "=fall" "=nophoto" "=chain" "=ship_ok" "=ship_bad" "=lost"; do run --chapter=17 --autotest$v; done
# Ara bölüm "Arıza" (Edirne, 1444; v0.99.6): varsayılan ve osm de oynar; bunlar öbür seçimleri sınar (Vlad: poliçe,
# vampir hikâyesi, karışma; tarih kitabı ve selfie çubuğu)
for v in "=edirne_policy" "=edirne_none"; do run --chapter=17 --autotest$v; done
run --chapter=17 --autotest=edirne_legend --bag=phone,book,selfie,cube
for v in "" "=crooked" "=twins" "=near" "=tape" "=captive"; do run --chapter=18 --autotest$v; done
for v in "" "=miss"; do run --chapter=18b --autotest$v; done
for v in "" "=flee" "=tezkire" "=saved" "=ship_ok" "=ship_bad" "=ship_ok_flee" "=captive18"; do run --chapter=19 --autotest$v; done
for v in "" "=tape" "=late" "=hit" "=lose" "=niko_idle" "=idle"; do run --chapter=20 --autotest$v; done
for v in "" "=grant" "=fight" "=thermos" "=ear" "=captive"; do run --chapter=21 --autotest$v; done
for v in "" "=brow" "=miss" "=cologne" "=early" "=blakh_ok" "=blakh_bad"; do run --chapter=22 --autotest$v; done
for v in "" "=creative" "=pass" "=singed" "=letter"; do run --chapter=23 --autotest$v; done
run --chapter=23 --autotest=osm
for v in "" "=late" "=niko" "=niko_slow" "=eclipse"; do run --chapter=24 --autotest$v; done
for v in "" "=caught" "=pass" "=kid" "=cistern" "=cistern_blab"; do run --chapter=25 --autotest$v; done
for v in "=osm" "=osm_caught" "=osm_tez"; do run --chapter=25 --autotest$v; done
for v in "" "=nophoto" "=hold" "=hold_box" "=hold23" "=hold3" "=warn_notrust" "=hold_lose" "=lighter" "=isidore" "=kasim" "=candle" "=council_ok" "=council_bad"; do run --chapter=26 --autotest$v; done
# Perde IV · Osmanlı tarafı (Büro'da "O" seçilince)
run --chapter=17 --autotest=osm
for v in "" "=slow" "=kadri" "=alone"; do run --chapter=17o --autotest$v; done
for v in "" "=silent" "=hooks_ok" "=hooks_bad"; do run --chapter=19o --autotest$v; done
for v in "" "=yuru" "=wide" "=lose" "=hot" "=hot_taped" "=hot_tape" "=hot_bang" "=named" "=flawed" "=edirne" "=edirne_ok"; do run --chapter=20o --autotest$v; done
for v in "" "=smoke" "=lose" "=ear"; do run --chapter=21o --autotest$v; done
for v in "" "=late" "=lose" "=twins_late" "=blakh_ok" "=blakh_bad"; do run --chapter=22o --autotest$v; done
for v in "" "=late" "=thermos" "=tea" "=menu" "=eclipse"; do run --chapter=24o --autotest$v; done
for v in "" "=nophoto" "=lose" "=turgut" "=turgut_bad"; do run --chapter=26o --autotest$v; done
# Huruç (36b, 9 Nisan): yaralı Leon kaldırılır (36.1) ya da bırakılır (36.2)
for v in "" "=leave"; do run --chapter=36b --autotest$v; done
# Talim bölümleri (v0.99.13): ordugâhta azaplarla (41o) ve surların içinde Giustiniani'yle (42b); lose: serbest talimde
# bot savunmasız durur
for v in "" "=lose"; do run --chapter=42b --autotest$v; done
for v in "" "=lose"; do run --chapter=41o --autotest$v; done
# Sarnıç (44b, 26 Mayıs; docs/BOLUM_YEREBATAN.md): blab: sır ağızdan kaçar (44.2); dark: süre dolar, Yakovos çeker;
# kid: 24.1'de kurtarılan Marco avluda; nophone: fener yerine çakmak (ya da kumanda ekranı); hit: bot ilk küçük parçanın altında durur (isabet: su alma, karanlık, ışığı bulma)
for v in "" "=blab" "=dark" "=kid" "=nophone" "=hit"; do run --chapter=44b --autotest$v; done
# Kuşbakışı (v0.99.26): Büro'nun dronu Sultan'ın otağında; bad: bahanelerin hepsi kötü (43O.2), miss: kazana yetişilmez
for v in "" "=bad" "=miss" "=dive"; do run --chapter=43o --autotest$v; done
# okuz: öküzcüye su taşınır, topu öküzler çeker; okuz_kolonya: kolonya ikram edilir; birak: iş bölüğe kalır (28O.2); edirne_usta: 34o'da top ustalara bırakıldı
for v in "" "=lose" "=edirne" "=edirne_ok" "=okuz" "=okuz_kolonya" "=birak" "=edirne_usta"; do run --chapter=28o --autotest$v; done
for v in "" "=lose"; do run --chapter=29 --autotest$v; done
for v in "" "=lose" "=bridge_ok" "=bridge_bad"; do run --chapter=30 --autotest$v; done
# stonehit: dört taşın dördü isabet, merdivende yere düşme (arkadaş notu: "üç kez düştüm, dördüncüde çöktü"); kuledus: dalgalar kazanılır, yalnız kuledeki düello kaybedilir (kulenin dibine değil çalıya düşer)
for v in "" "=lose" "=sprint" "=stonehit" "=kuledus"; do run --chapter=30o --autotest$v; done
for v in "" "=late" "=cracked" "=gunner" "=named" "=council_ok" "=council_bad"; do run --chapter=32o --autotest$v; done
for v in "" "=lose" "=trespass"; do run --chapter=37o --autotest$v; done
for v in "" "=lose" "=hooks_ok" "=hooks_bad"; do run --chapter=38o --autotest$v; done
for v in "" "=late" "=tezkire" "=pass" "=sailor_ok" "=sailor_bad"; do run --chapter=39o --autotest$v; done
for v in "" "=late" "=petrion_ok" "=petrion_bad"; do run --chapter=31o --autotest$v; done
for v in "" "=wide" "=fall"; do run --chapter=33o --autotest$v; done
for v in "" "=bad"; do run --chapter=34o --autotest$v; done
for v in "" "=slip"; do run --chapter=35o --autotest$v; done
for v in "" "=lose"; do run --chapter=29o --autotest$v; done
run --chapter=17 --autotest=route
# Zorluk: kolay ve zor (parry penceresi, rakip hasarı) — bölüm 20 her ikisinde de geçmeli
run --chapter=20 --autotest --difficulty=0
run --chapter=20 --autotest --difficulty=2
for v in "" "=leave" "=isidore" "=brig" "=brig_flee" "=toll" "=toll_take"; do run --chapter=27 --autotest$v; done
# Merdiven: yürü, tutun, tırman, tepeye çık
out=$(timeout 120 "$GODOT" --headless --path . res://tests/ladder_test.tscn -- --autotest 2>&1)
echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "AUTOTEST PASS" || fail=1
# Sonsuz Kuşatma (kılıç dövüşü): bot üç dalga oynar
for v in "" "=osm" "=mods" "=cannon" "=osm_cannon" "=gun" "=osm_gun" "=gunner" "=osm_gunner"; do
  out=$(timeout 300 "$GODOT" --headless --path . res://scenes/arena.tscn -- --autotest$v 2>&1)
  echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|Parse Error|WARN_"
  echo "$out" | grep -q "AUTOTEST PASS" || fail=1
  echo "$out" | grep -q "SCRIPT ERROR" && fail=1
done
# Kum Havuzu D0 (0.99.132): asker ölçüm sahnesi; dört çizim yolu 250 ve 1000 kişiyle kurulur, sayı tutar, NaN yok.
# Tek parçada (2) koşar
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "2" ]; }; then
  out=$(timeout 300 "$GODOT" --headless --path . res://scenes/kum/asker_olcum.tscn -- --autotest 2>&1)
  echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|Parse Error"
  echo "$out" | grep -q "AUTOTEST PASS" || fail=1
  echo "$out" | grep -q "SCRIPT ERROR" && fail=1
fi
# G25 kadro modelleri (GDeri, scripts/npc/g_deri.gd): el–eşya (< 6 cm) ve kayan ayak (< 6 cm, 5 model × 3 hız).
# Tek parçada (2) koşar. GDeri 0.99.137'den beri HER ZAMAN açık (sahibinin kararı); --gderi=1 yalnız açıkça yazılı kalır.
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "2" ]; }; then
  for t in "tests/_karakter/el_esya.tscn:ELESYA SONUC" "tests/_karakter/ayak_kayma.tscn:AYAKKAYMA SONUC"; do
    out=$(timeout 300 "$GODOT" --headless --fixed-fps 60 --path . "res://${t%%:*}" -- --gderi=1 2>&1)
    echo "$out" | grep -E "${t#*:}|HATA|SCRIPT ERROR|Parse Error"
    echo "$out" | grep -q "${t#*:} .*hata=0 " || fail=1
    echo "$out" | grep -q "SCRIPT ERROR" && fail=1
  done
fi
# W19Y kadro klip döngüsü (GDeri _dongu_duzelt, adım 9-10): 158 modelde yürüme hızı 0,8-1,8, koşu/yürüme 2-5, Hip yerinde,
# döngü dikişi en büyük/ortanca <= 2,2, koşu eşiğinde oynatma hızları (koşu >= 0,55, yürüme <= 2,0). Tek parçada (2) koşar
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "2" ]; }; then
  out=$(timeout 300 "$GODOT" --headless --fixed-fps 60 --path . res://tests/_karakter/klip_dongu.tscn 2>&1)
  echo "$out" | grep -E "KLIPDONGU SONUC|HATA|SCRIPT ERROR|Parse Error"
  echo "$out" | grep -q "KLIPDONGU SONUC hata=0 " || fail=1
  echo "$out" | grep -q "SCRIPT ERROR" && fail=1
fi
# G31 karakter yüzleri (tools/yuz, scripts/npc/g_deri_yuz.gd): her kadro modelinde yüz kemikleri (7) ve ölçütler
# (çene inişi boyun %1,5–3'ü, dikiş 0, Head < 0,5 köşede fark 0, 0,15 sn'de kapanış). YUZAUDIT satırları; tek parçada (2).
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "2" ]; }; then
  out=$(timeout 600 "$GODOT" --headless --path . res://tests/_yuz31/yuz_denetim.tscn 2>&1)
  echo "$out" | grep -E "YUZTEST|YUZAUDIT.*HATA|SCRIPT ERROR|Parse Error"
  echo "$out" | grep -q "YUZTEST PASS" || fail=1
  echo "$out" | grep -q "SCRIPT ERROR" && fail=1
fi
# Kum Havuzu D1: katalog (15 varlık tek tek: havada/gömük, çarpışma uyumu, karma), .kum v1 gidiş-dönüş (altın belge bayt
# bayt, 200 rastgele varlık, KUMREF), editör --autotest (koy/taşı/döndür/sil/geri al/kaydet/yükle/karma). Tek parçada (1).
# tests/_kum betikleri parse_check'in dışında: SCRIPT ERROR / Parse Error burada aranır. Kasıtlı KUMREF hataları beklenir.
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "1" ]; }; then
  for t in "tests/_kum/katalog_denetim.tscn:KUMKATALOG:" "tests/_kum/belge_gidisdonus.tscn:KUMBELGE:" \
      "scenes/kum/editor.tscn:AUTOTEST:--autotest"; do
    k_sahne=${t%%:*}; k_kalan=${t#*:}; k_satir=${k_kalan%%:*}; k_arg=${k_kalan#*:}
    out=$(IST_ONBELLEK=yok timeout 240 "$GODOT" --headless --path . "res://$k_sahne" -- $k_arg 2>&1)
    echo "$out" | grep -E "^$k_satir (PASS|FAIL)|^KUMEDITOR (PASS|FAIL)|SCRIPT ERROR|Parse Error"
    echo "$out" | grep -q "^$k_satir PASS" || fail=1
    echo "$out" | grep -qE "SCRIPT ERROR|Parse Error" && fail=1
  done
fi
# Vuruş hissi (Fx): donma ve ağır çekim zaman ölçeğini tabana (3× test hızı dahil) geri döndürür
out=$(timeout 60 "$GODOT" --headless --path . res://tests/fx_check.tscn 2>&1)
echo "$out" | grep -E "FXCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "FXCHECK PASS" || fail=1
# Tespit makinesi elde: kumanda iner, eşya/dövüş/kürekte cebe girer, kadrajda kalkar, baskıda kare, uzak hedef
out=$(timeout 60 "$GODOT" --headless --path . res://tests/cam_check.tscn 2>&1)
echo "$out" | grep -E "CAMCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "CAMCHECK PASS" || fail=1
# Canlı portreler: konuşan her karakterin stüdyo kopyası (kafa çerçevede, ağzı oynuyor, sahnede aranmıyor)
out=$(timeout 200 "$GODOT" --headless --path . res://tests/portrait_check.tscn 2>&1)
echo "$out" | grep -E "PORTRAITCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "PORTRAITCHECK PASS" || fail=1
# Arayüz taşması: 1280x720'de iki dilde en uzun istem, çanta, bildirim ve yan görev listesi ekranda kalır (v0.99.11)
# Oyun testi kiti: bölüm sonu anketi açılır, cevap user://playtest'e yazılır ve geri okunur (v0.99.75)
# Çıkışta panoya kopyalama ve kart; yapıştırılmış metin rapor aracından geçer (v0.99.78)
out=$(timeout 60 "$GODOT" --headless --path . res://tests/playtest_check.tscn 2>&1)
echo "$out" | grep -E "PLAYTESTCHECK (PASS|FAIL)|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "PLAYTESTCHECK PASS" || fail=1
echo "$out" | grep -q "SCRIPT ERROR" && fail=1
clip=$(echo "$out" | sed -n 's/^PLAYTESTCHECK clip=//p')
rep=$(python3 tools/playtest_report.py "$clip" 2>&1)
echo "$rep" | grep -q "chapter_live" && echo "$rep" | grep -q "chapter_eski" || { echo "PLAYTEST report: yapıştırılmış metin okunmadı"; fail=1; }
# Akıcılık: ekran fizik adımından hızlıyken (144 FPS) kamera her karede eşit ilerler (ara değerleme, v0.99.74)
out=$(timeout 60 "$GODOT" --headless --max-fps 144 --path . res://tests/smooth_check.tscn 2>&1)
echo "$out" | grep -E "SMOOTHCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "SMOOTHCHECK PASS" || fail=1
out=$(timeout 120 "$GODOT" --headless --path . res://tests/ui_fit_check.tscn 2>&1)
echo "$out" | grep -E "UIFIT|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "UIFIT PASS" || fail=1
# Oyunun kendini güncellemesi (G16, ağsız): sürüm karşılaştırma, bildirim ayrıştırma, önkoşullar, sahte dosyalarla
# değiştirme ve geri alma, açılış temizliği, bandın TR/EN 1280x720'e sığması
out=$(timeout 120 "$GODOT" --headless --path . res://tests/guncelleme_check.tscn 2>&1)
echo "$out" | grep -E "GUNCELLEMECHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "GUNCELLEMECHECK PASS" || fail=1
echo "$out" | grep -q "SCRIPT ERROR" && fail=1
# Bölüm 35o köprüsü insan gibi oynanır: ibreye bakıp A/D'ye basan, W ile yürüyen, E ile bağlayan oyuncu dereye
# düşmeden geçer (v0.99.11; A/D ters çalışıyordu, kirişin başında yüz geriye dönüktü)
out=$(timeout 300 "$GODOT" --headless --path . res://tests/play35o_check.tscn 2>&1)
echo "$out" | grep -E "PLAYCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "PLAYCHECK PASS" || fail=1
# Denge göstergeleri tek yönde: A ibreyi sola, D sağa çeker (24, 31o, 33o, 34o, 35o)
if grep -rnE '(-=|-) *Input\.get_axis\("move_left", *"move_right"\)' scripts --include=*.gd; then
	echo "BALANCEDIR FAIL: A/D ters (yukarıdaki satırlar)"; fail=1
fi
# Başarımlar ve savaş karnesi: yeni başarımların koşulları, karne puanı ve derecesi
out=$(timeout 60 "$GODOT" --headless --path . res://tests/ach_check.tscn 2>&1)
echo "$out" | grep -E "ACHCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "ACHCHECK PASS" || fail=1
# Kuşatma yönlendirmesi: iki tarafın bölüm sırası, ekran numaraları, "{N}" başlıkları
out=$(timeout 60 "$GODOT" --headless --path . res://tests/siege_route.tscn 2>&1)
echo "$out" | grep -E "ROUTE|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "ROUTECHECK PASS" || fail=1
# Büro önsözünün kaydı: 28 Nisan'a varınca önsöz geri yüklenmez, aradaki sayfalar korunur (v0.99.6)
out=$(timeout 60 "$GODOT" --headless --path . res://tests/siege_snap.tscn 2>&1)
echo "$out" | grep -E "SNAP|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "SNAPCHECK PASS" || fail=1
# Tek İstanbul haritası: bölge dönüşümleri, yer işaretleri, bölümler arası hizalar
out=$(timeout 60 "$GODOT" --headless --path . res://tests/world_check.tscn 2>&1)
echo "$out" | grep -E "WORLDCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "WORLDCHECK PASS" || fail=1
# Tek haritada uçuş (Bölüm 7, 11): yer işaretleri, parçalar, konma noktaları, zemin ve su çarpışması
# Bekçi 600 sn (0.99.126): kontrol bu makinede yalnız başına ~306 sn sürüyor (0.99.125 koduyla da); PASS şartı aynı
out=$(timeout 600 "$GODOT" --headless --path . res://tests/flight_check.tscn 2>&1)
echo "$out" | grep -E "FLIGHTCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "FLIGHTCHECK PASS" || fail=1
# Her yer yürünür: dünyanın zemini, evleri, suyu (WorldWalk)
out=$(timeout 600 "$GODOT" --headless --path . res://tests/walk_check.tscn 2>&1)
echo "$out" | grep -E "WALKCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "WALKCHECK PASS" || fail=1
# Yaşayan İstanbul (CityLife): şehirde siviller ve devriyeler; evde, havada, suda kimse yok; kare süresi
# Harita (v0.90): pişmiş doku dünyayla uyuşuyor, 1453 bölümlerinde mini harita görünür, öteki bölümlerde gizli
out=$(timeout 900 "$GODOT" --headless --path . res://tests/map_check.tscn 2>&1)
echo "$out" | grep -E "MAPCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "MAPCHECK PASS" || fail=1
# Ayarlarda Tolga'nın yorumları (v0.92): her kovada en az iki replik, art arda değişikliğe tek yorum, tekrar yok
out=$(timeout 300 "$GODOT" --headless --path . res://tests/quip_check.tscn 2>&1)
echo "$out" | grep -E "QUIPCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "QUIPCHECK PASS" || fail=1
# Yaratıcı Menüsü ("yarat", v0.92): bütün bölümler, oynanış sırası, numaralar, kapaklar, satırı dolduran kartlar
out=$(timeout 300 "$GODOT" --headless --path . res://tests/creator_check.tscn 2>&1)
echo "$out" | grep -E "CREATORCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "CREATORCHECK PASS" || fail=1
out=$(timeout 900 "$GODOT" --headless --path . res://tests/city_check.tscn 2>&1)
echo "$out" | grep -E "CITYCHECK|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "CITYCHECK PASS" || fail=1
# Sokak insanı: herkesle konuşma (her rol, tırmanan cevaplar), tuhaflığa kademeli tepki, gizlilik kipi, kare süresi
out=$(timeout 900 "$GODOT" --headless --path . res://tests/street_check.tscn 2>&1)
echo "$out" | grep -E "STREETCHECK (PASS|FAIL|hata)|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "STREETCHECK PASS" || fail=1
# Odak kaybı (Alt+Tab, bildirim): duraklatma menüsü gerçekten açılır, "devam" ile oyun sürer (v0.99.116'ya kadar menü
# ağaca giremiyor, oyun menüsüz duraklı kalıyordu)
out=$(timeout 300 "$GODOT" --headless --path . res://tests/focus_check.tscn 2>&1)
echo "$out" | grep -E "FOCUSCHECK|SCRIPT ERROR|Parse Error|busy setting up children"
echo "$out" | grep -q "FOCUSCHECK PASS" || fail=1
# Hareket: tırmanma, kenardan çıkma, atlama, nefes, sınır
out=$(timeout 300 "$GODOT" --headless --path . res://tests/traversal_test.tscn -- --autotest 2>&1)
echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|Parse Error"
echo "$out" | grep -q "AUTOTEST PASS" || fail=1
# Bölüm geçişleri: 1 -> 2 (çanta ve Telsiz Bağı taşınır), 2 -> 3
run --autotest=next
run --chapter=2 --autotest=next
run --chapter=3 --autotest=next
run --chapter=4 --autotest=next
run --chapter=5 --autotest=next
run --chapter=6 --autotest=next
run --chapter=7 --autotest=next
run --chapter=8 --autotest=next
run --chapter=8 --autotest=next --outcome=6:6b.1
run --chapter=8y --autotest=next
run --chapter=9 --autotest=next
run --chapter=10 --autotest=next
run --chapter=11 --autotest=next
run --chapter=12 --autotest=next
run --chapter=10b --autotest=next
run --chapter=10h --autotest=next
run --chapter=10z --autotest=next
run --chapter=10g --autotest=next
run --chapter=10a --autotest=next
run --chapter=10l --autotest=next
run --chapter=12b --autotest=next
run --chapter=13 --autotest=next
run --chapter=13 --autotest=wrong_next
run --chapter=13 --autotest=gidak
run --chapter=16 --autotest=next
run --chapter=14 --autotest=next
# Donuk bekleme (G17, DONUKAUDIT): 8y gerçek hızda (PACE; yürüyüşler ışınlanmaz, replikler okunur). Tek parçada
# (SHARD boş ya da 3) ve kendi bekçisiyle; bütün bölümlerin PACE taraması paket dışı: tests/_denetim17/pace_tarama.sh
if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "3" ]; } && [ "${QUICK:-0}" != "1" ]; then
  pout=$(PACE=1 timeout 900 "$GODOT" --headless ${MAXFPS:+--max-fps "$MAXFPS"} --path . -- --chapter=8y --autotest 2>&1)
  [ $? -eq 124 ] && echo "AUTOTEST TIMEOUT PACE --chapter=8y --autotest"
  echo "$pout" | grep -E "AUTOTEST|SCRIPT ERROR|^DONUKAUDIT|^PACE dead" | awk '!seen[$0]++' | sed 's/^/PACE8Y /'
  echo "$pout" | grep -q "AUTOTEST PASS" || fail=1
  echo "$pout" | grep -q "SCRIPT ERROR" && fail=1
  echo "$pout" | grep -q "^DONUKAUDIT " && fail=1
fi
if [ -n "${SHARD:-}" ] && [ "$SHARD" != "0" ]; then echo "SHARD $SHARD/${SHARDS:-8} BITTI fail=$fail"; exit $fail; fi
[ "${LIST:-0}" = "1" ] && exit 0
# Ana menüye dönüş (v0.99): ağır bölümden duraklatma menüsüyle iki kez dönülür; menü açılmalı, kalıntı kalmamalı
for ch in 26 20o; do
  mout=$(timeout 300 "$GODOT" --headless --path . res://tests/menu_return.tscn -- --chapter=$ch 2>&1)
  echo "$mout" | grep -E "^MENURETURN|SCRIPT ERROR" | awk '!seen[$0]++'
  echo "$mout" | grep -q "MENURETURN PASS" || fail=1
  echo "$mout" | grep -q "SCRIPT ERROR" && fail=1
done
# Titreşen yüzey denetimi (aynı düzlemde çakışan kutu yüzleri): tam koşuda bütün bölüm sahneleri
if [ "${QUICK:-0}" != "1" ]; then
  for f in scenes/chapter*.tscn; do
    zout=$(timeout 150 "$GODOT" --headless --path . -s tests/zfight_check.gd -- "res://$f" 2>&1 | grep "^ZFIGHT")
    if [ -n "$zout" ]; then echo "$zout"; fail=1; fi
  done
fi
# Fizik denetimi (PHYS=1; sanal ekran gerekir, bkz. docs/PHYSICS_AUDIT.md): her bölümün her evresinde oyuncunun
# gidebildiği yer ile görünen dünya karşılaştırılır. Dünyanın dışına düşülen yer (VOID), katının içinde başlama
# (SPAWN), hiçbir yöne gidememe (STUCK) ve yürüyerek varılamayan hedef (TARGET) testi düşürür; ötekiler rapordur.
if [ "${PHYS:-0}" = "1" ]; then
  pdir=$(mktemp -d)
  for f in scenes/chapter*.tscn; do
    pout=$(timeout 1200 xvfb-run -a "$GODOT" --path . --resolution 320x180 -s tests/phys_audit.gd -- "$pdir" "res://$f" "" 20 2>&1)
    echo "$pout" | grep -E "^PHYSSUM|SCRIPT ERROR"
    if echo "$pout" | grep -E "^PHYS (VOID|SPAWN|STUCK|TARGET) " | grep -E " d=( |[0-9] |1[0-9] |2[0-9] )"; then fail=1; fi
  done
  echo "Fizik haritaları: $pdir"
fi
exit $fail
