#!/bin/bash
# Çekim sunucusu bekçisi: kuyruktaki ilk isteğin dünyasını açar, aynı dünyanın bütün istekleri o açılışta çekilir. Aynı anda TEK ekranlı Godot.
# GODOT=… VERI=… arac/sunucu.sh     (kuyruk: $VERI/kuyruk; günlük: $VERI/kuyruk/gunluk.txt)
KOK="$(cd "$(dirname "$0")/../../../.." && pwd)"; Q="${VERI:?}/kuyruk"; mkdir -p "$Q"; export XDG_DATA_HOME="$VERI" S2_DOK="${S2_DOK:-$VERI/dok}"; mkdir -p "$S2_DOK"
while true; do
	ilk="$(ls "$Q" 2>/dev/null | grep '\.json$' | sort | head -1)"
	if [ -z "$ilk" ]; then sleep 1; continue; fi
	mapfile -t B < <(python3 -c "import json,sys; q=json.load(open(sys.argv[1])); print(q['grup']); print(q['bayrak']); print(q['anahtar']); print(q['isik'].split(',')[0]); print(q['kamera'])" "$Q/$ilk")
	echo "== $(date -u +%H:%M:%S) $ilk ${B[2]}" >> "$Q/gunluk.txt"
	flock "$VERI/ekran.kilit" timeout 7200 xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:?}" --path "$KOK" --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 \
		res://docs/_kanit_semt/s2/arac/cek.tscn -- kuyruk="$Q" grup="${B[0]}" anahtar="${B[2]}" kamera="${B[4]}" out="$Q" isik="${B[3]}" ${B[1]} >> "$Q/gunluk.txt" 2>&1
	# yarıda kalan istek: hatalı say (sonsuz açılış olmasın)
	python3 -c "import glob,os,sys; [os.rename(f, f[:-3] + '.hata') for f in glob.glob(sys.argv[1] + '/*.json.is')]" "$Q"
done
