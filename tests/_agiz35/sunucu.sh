#!/usr/bin/env bash
# G35 3. tur çekim sunucusu (sunucu.gd). İki iş:
#   sunucu.sh ac <istek kökü> <ad>                                sunucuyu arka planda açar (GODOT, PROJ)
#   sunucu.sh cek <istek kökü> <ad> <yakin|oyun> <çıktı dizini> [ek json alanları, ör. '"betik":true,"glb":"/x.glb"']
#   sunucu.sh kapa <istek kökü> <ad>
# Adlar ve şerit başları cek.sh LISTE'siyle aynı.
R="$(cd "$(dirname "$0")/../.." && pwd)"; is="$1"; K="$(realpath -m "$2")"; ad="$3"; D="$K/$ad"
GODOT="${GODOT:-/opt/godot/Godot_v4.4.1-stable_linux.x86_64}"
satir=$(grep -E "^\s*\"$ad " "$R/tests/_agiz35/cek.sh" | tr -d '"' ); read -r _ bolum spk an t0 t0o <<< "$satir"
[ -n "$bolum" ] || { echo "ad yok: $ad"; exit 2; }
case "$is" in
ac)
	mkdir -p "$D"; rm -f "$D/istek.json"; cd "${PROJ:-$R}" || exit 2
	nohup xvfb-run -a -s "-screen 0 2560x1440x24" "$GODOT" --path . --rendering-driver opengl3 --resolution "${COZ:-1920x1080}" --write-movie "$D/ham.avi" \
		--fixed-fps 30 res://tests/_agiz35/sunucu.tscn -- --bolum="$bolum" --spk="$spk" --anahtar="$an" --cikti="$D" --istek="$D" --bekle=4 > "$D/sunucu.log" 2>&1 &
	echo $! > "$D/pid"; echo "SUNUCU $ad pid=$!";;
cek)
	kip="$4"; c="$(realpath -m "$5")"; ek="$6"
	boy='[1920,1080]'; [ "$kip" = yakin ] && boy='[1280,720]'; [ -n "$BOY" ] && boy="$BOY"
	[ "$kip" = oyun ] && [ -n "$t0o" ] && t0=$t0o
	rm -f "$c/bitti.txt"
	printf '{"cikti":"%s","kip":"%s","t0":%s,"pencere":%s,"boy":%s%s}' "$c" "$kip" "$t0" "${PENCERE:-0.95}" "$boy" "${ek:+,$ek}" > "$D/.istek"; mv "$D/.istek" "$D/istek.json"
	for _ in $(seq 1 "${SURE:-900}"); do [ -f "$c/bitti.txt" ] && break; sleep 1; done
	echo "CEKIM $ad $kip kare=$(cat "$c/bitti.txt" 2>/dev/null || echo YOK) $(tail -1 "$D/sunucu.log")";;
kapa) echo '{"cik":true}' > "$D/istek.json"; sleep 3; rm -f "$D/ham.avi";;
esac
