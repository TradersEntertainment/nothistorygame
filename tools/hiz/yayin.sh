#!/bin/bash
# HIZ 44: yayında yerel kitaplık. Üretir, sınar, tutarsa hiz/ altına koyar (dışa aktarım pakete alır: export_presets.cfg "hiz/*.bin").
#   tools/hiz/yayin.sh ./godot            gerekenler: g++, g++-mingw-w64-x86-64-posix, python3; proje içe aktarılmış olmalı
# Bir adım tutmazsa hiz/ boş bırakılır, uyarı basılır ve 0 ile çıkılır: sürüm GDScript yoluyla yayımlanır, yayın düşmez.
set -uo pipefail
cd "$(dirname "$0")/../.."
G=$(realpath "${1:-./godot}")
A=${HIZ_ARA:-$PWD/build/hiz}      # ara dosyalar (build/ depoya girmez)
CPP_SURUM=godot-4.4.1-stable
CPP_OZET=${HIZ_CPP_OZET:-7fccd0ec9299dced91c2772c58b84d35d5b1e544fd7a2bcfd2b0bb02e407aa0c}
mkdir -p "$A" hiz
rm -f hiz/*.bin

vaz() { echo "::warning::HIZ yerel kitaplık yok ($1): bu sürüm GDScript yoluyla yayımlanıyor"; rm -f hiz/*.bin; exit 0; }

CPP=${HIZ_CPP:-$A/godot-cpp-$CPP_SURUM}
if [ ! -d "$CPP" ]; then
	curl -fsSL --retry 3 -o "$A/cpp.tar.gz" "https://github.com/godotengine/godot-cpp/archive/refs/tags/$CPP_SURUM.tar.gz" || vaz "godot-cpp inmedi"
	echo "$CPP_OZET  $A/cpp.tar.gz" | sha256sum -c --quiet || vaz "godot-cpp özeti tutmadı"
	tar xzf "$A/cpp.tar.gz" -C "$A" || vaz "godot-cpp açılmadı"
fi
timeout 300 "$G" --headless --path . --script res://tools/hiz/sabit_dok.gd -- cikti="$A/sabit.json" \
	$(git ls-files 'scripts/*.gd' | sed 's#^#res://#') > "$A/sabit.log" 2>&1
[ -s "$A/sabit.json" ] || vaz "betik sabitleri dökülemedi"
rm -f "$A"/uretim/*.cpp "$A"/uretim/*.hpp
python3 tools/hiz/cevir.py --api "$CPP/gdextension/extension_api.json" --sabit "$A/sabit.json" --cikti "$A/uretim" --ayrinti > "$A/cevir.log" 2>&1 || vaz "çeviri düştü"
grep "ÇEVİRİ" "$A/cevir.log"
python3 tools/hiz/derle.py --platform linux --godotcpp "$CPP" --uretim "$A/uretim" --cikti "$A/hiz.so" || vaz "Linux derlemesi düştü"
# Kapı: matematik + kemik kemik eşdeğerlik (Linux'ta; Windows aynı kaynaktan, aynı bayraklarla)
export GDERI_HIZ_KIT="$A/hiz.so"
timeout 120 "$G" --headless --path . --script res://tests/_hiz44/sinama.gd 2>&1 | grep -q "HIZSINAMA PASS" || vaz "matematik sınaması tutmadı"
S="--headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- sen=karma n=8 kare=600 isin=0 mod=dok butce=1e9 cizim=1"
timeout 600 "$G" $S dosya="$A/yeni.bin" > "$A/yeni.log" 2>&1 &
P=$!
GDERI_HIZ0=1 timeout 600 "$G" $S dosya="$A/eski.bin" > "$A/eski.log" 2>&1
wait $P
grep -q "HIZ yerel yol açık" "$A/yeni.log" || vaz "yerel yol açılmadı"
python3 tests/_hiz44/kiyas.py "$A/eski.bin" "$A/yeni.bin" | tee "$A/kiyas.log" | head -3
grep -q "KIYAS PASS" "$A/kiyas.log" || vaz "eşdeğerlik tutmadı"
cp "$A/hiz.so" hiz/hiz.linux.x86_64.bin
if python3 tools/hiz/derle.py --platform windows --godotcpp "$CPP" --uretim "$A/uretim" --cikti "$A/hiz.dll"; then
	cp "$A/hiz.dll" hiz/hiz.windows.x86_64.bin
else
	echo "::warning::HIZ Windows kitaplığı derlenemedi: Windows sürümü GDScript yoluyla"
fi
# macOS: ayrı işten gelen evrensel kitaplık (varsa)
[ -s "${HIZ_MAC:-}" ] && cp "$HIZ_MAC" hiz/hiz.macos.universal.bin
sha256sum hiz/*.bin
