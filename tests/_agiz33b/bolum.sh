#!/usr/bin/env bash
# G33b yüzlü bölümler: GDERI=1, her bölüm bir kez (varsayılan yol) AUTOTEST; kesin denetim satırları (run_tests.sh'nin
# düşüren sınıfları) sayılır. YUZ_OLC=1 ile YUZPERF satırları da toplanır.
# Kullanım: GODOT=... tests/_agiz33b/bolum.sh [bolum...]   (varsayılan: 1 3 9 10a 12 12b 13 20 26 31o 43o)
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
B=("$@")
[ "${#B[@]}" -eq 0 ] && B=(1 3 9 10a 12 12b 13 20 26 31o 43o)
for b in "${B[@]}"; do
	out=$(GDERI=1 YUZ_OLC=1 timeout 400 "$GODOT" --headless --path . -- --chapter="$b" --autotest 2>&1)
	echo "$out" | grep -E "AUTOTEST|SCRIPT ERROR|YUZPERF" | sed "s/^/[$b] /" | awk '!seen[$0]++' | head -12
	d=$(echo "$out" | grep -cE "^(VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT|KAVRAMAAUDIT|HAREKETAUDIT|GORUNMEZZEMIN|ALETAUDIT|DONUKAUDIT|YUKLEMEAUDIT_KESIN) |WARN_FX_STUCK|WARN_FLY_ITEM|WARN_VOID_TELEPORT|^ESYAAUDIT (dusme|havada|gomuk|tikama|sinir)")
	p=$(echo "$out" | grep -c "AUTOTEST PASS")
	echo "BOLUM $b denetim=$d $([ "$p" -gt 0 ] && [ "$d" -eq 0 ] && echo PASS || echo FAIL)"
done
