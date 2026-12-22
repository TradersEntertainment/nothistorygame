#!/usr/bin/env bash
# G33h: G33f'nin 10 şerit çifti AYNI araçla (tests/_agiz33e/serit.py), aynı t0 ve ağız ortalı kırpımla (_agiz33g/seritler.sh kopyası).
# Önce = G33f sonu videoları <kanıt>/video/sonra + <kanıt>/test/cekim; sonra = <çekim kökü> (tests/_agiz33e/cek.sh çıktısı).
# Kodlar rastgele "H###"; önceki turların bütün harita dosyalarındaki kodlar ve bu çalıştırmada çekilenler dışlanır.
# Harita şerit dizininin DIŞINA yazılır (3. bağımsız değişken).
# Kullanım: tests/_agiz33h/seritler.sh <çekim kökü> <şerit dizini> <harita.json> [kanıt kökü=/root/is/w20/g33g/docs/_kanit_agiz33f]
cd "$(dirname "$0")/../.."
K="$1"; D="$2"; H="$3"; E="${4:-/root/is/w20/g33g/docs/_kanit_agiz33f}"
[ -n "$K" ] && [ -n "$D" ] && [ -n "$H" ] || { echo "kullanım: $0 <çekim kökü> <şerit dizini> <harita.json> [kanıt kökü]"; exit 2; }
case "$(readlink -f "$H")" in "$(readlink -f "$D")"/*) echo "harita şerit dizininin içinde olamaz"; exit 2;; esac
mkdir -p "$D"
eski=$(find /root/is /home/user/nothistorygame/docs -name "*harita*.json" 2>/dev/null | xargs grep -ohE '"[A-Z]+[0-9]+"' 2>/dev/null | tr -d '"' | sort -u)
# 900 kodun rastgele dizilişinden eski kodlar atılır, ilk 20'si sırayla kullanılır (yinelenme olmaz).
kodlar=($(for n in $(shuf -i 100-999); do grep -qx "H$n" <<< "$eski" || echo "H$n"; done | head -20))
echo "{" > "$H"
ilk=1; i=0
for satir in "hikmet yakin D3_H_22 0.355" "hikmet oyun D3_H_22 0.35" "nihat yakin D10A_N_FORM_3 0.35" \
	"fatih yakin D43O_F_DARK_B 0.45" "fatih12 oyun D12_F_01 0.36" "tolga yakin D1P_T_10 0.35" \
	"theodoros yakin D23_TH_01 0.35" "giustiniani yakin D26_G_01 0.3" "imparator yakin D12B_K_COUNT2 0.31" \
	"figuran figuran2 - 0.3"; do
	read -r ad kip an t0 <<< "$satir"
	ko=${kodlar[$i]}; ks=${kodlar[$((i+1))]}; i=$((i+2))
	python3 tests/_agiz33e/serit.py --ad "$ad" --anahtar "$an" \
		--once "$E/video/sonra/${ad}_${kip}.mp4,$E/test/cekim/$ad/olcu_${kip}.csv,$(cat $E/test/cekim/${ad}_${kip}.bas)" \
		--sonra "$K/video/${ad}_${kip}.mp4,$K/ham/$ad/olcu_${kip}.csv,$(cat $K/ham/${ad}_${kip}.bas)" \
		--t0 "$t0" --cikti "$D" --kod-once "$ko" --kod-sonra "$ks" > /dev/null || echo "HATA $ad $kip"
	[ $ilk = 1 ] || echo "," >> "$H"
	ilk=0
	printf ' "%s": ["%s_%s", "once"],\n "%s": ["%s_%s", "sonra"]' "$ko" "$ad" "$kip" "$ks" "$ad" "$kip" >> "$H"
done
echo "" >> "$H"; echo "}" >> "$H"
ls "$D"
