# uygula_hepsi.sh : yeni Turkce sesleri, sozleri ve dudak cizelgesini oyuna birlikte koyar (once bitir.py tamam olmali)
set -e; cd C:/oyun/ses; PY="C:/oyun/pisir/env/Scripts/python.exe -X utf8"
[ $(ls son/tr/*.mp3 | wc -l) -ge 5800 ] || { echo "sesler eksik"; exit 1; }
rm -rf gec/belge; mkdir -p gec/belge; for f in INLINE.json VOICE_MAP.csv; do git -C C:/oyun/ot show HEAD:docs/voice/$f > gec/belge/$f; done
$PY yazi_degistir.py --belge gec/belge --yaz
$PY C:/oyun/arac/yazi_ekle.py gec/ek.csv --degistir | tail -4
$PY uygula.py tr C:/oyun/ses/son/tr C:/oyun/ses/son/vizem_tr.bin
