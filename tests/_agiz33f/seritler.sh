#!/usr/bin/env bash
# G33f Faz C: G33e'nin 10 şerit çifti AYNI araçla (tests/_agiz33e/serit.py), aynı t0 ve ağız ortalı kırpımla.
# Önce = G33e sonu (037650e8) videoları docs/_kanit_agiz33e/video/sonra + test/cekim; sonra = <çekim kökü> (cek.sh çıktısı).
# t0: G33e şeritlerinin t0'ı; önce ve sonra videolarında ilk seçilen kare 15 kare/sn adımında farklı evreye düşünce (≥ 20 ms) aynı t0
# her iki sürüm için 5–10 ms kaydırıldı (hikmet yakın 0,355, fatih12 0,36, imparator 0,31). Kodlar rastgele; harita <çıktı>_harita.json. Kullanım: tests/_agiz33f/seritler.sh <çekim kökü> <çıktı dizini>
cd "$(dirname "$0")/../.."
K="$1"; D="$2"; E=docs/_kanit_agiz33e
mkdir -p "$D"
echo "{" > "$D.harita.json"
ilk=1
for satir in "hikmet yakin D3_H_22 0.355" "hikmet oyun D3_H_22 0.35" "nihat yakin D10A_N_FORM_3 0.35" \
	"fatih yakin D43O_F_DARK_B 0.45" "fatih12 oyun D12_F_01 0.36" "tolga yakin D1P_T_10 0.35" \
	"theodoros yakin D23_TH_01 0.35" "giustiniani yakin D26_G_01 0.3" "imparator yakin D12B_K_COUNT2 0.31" \
	"figuran figuran2 - 0.3"; do
	read -r ad kip an t0 <<< "$satir"
	ko=$(shuf -i 100-999 -n 1); ks=$(shuf -i 100-999 -n 1)
	python3 tests/_agiz33e/serit.py --ad "$ad" --anahtar "$an" \
		--once "$E/video/sonra/${ad}_${kip}.mp4,$E/test/cekim/$ad/olcu_${kip}.csv,$(cat $E/test/cekim/${ad}_${kip}.bas)" \
		--sonra "$K/video/${ad}_${kip}.mp4,$K/ham/$ad/olcu_${kip}.csv,$(cat $K/ham/${ad}_${kip}.bas)" \
		--t0 "$t0" --cikti "$D" --kod-once "C$ko" --kod-sonra "C$ks" > /dev/null
	[ $ilk = 1 ] || echo "," >> "$D.harita.json"
	ilk=0
	printf ' "C%s": ["%s_%s", "once"],\n "C%s": ["%s_%s", "sonra"]' "$ko" "$ad" "$kip" "$ks" "$ad" "$kip" >> "$D.harita.json"
done
echo "" >> "$D.harita.json"; echo "}" >> "$D.harita.json"
ls "$D"
