# yap.py <cikti klasoru> [kur dosyasinin adresi] : kur.py'den oyuncuya verilecek tek dosyalik kurucular
#   GercekTarihBuDegil-Kur.sh       bash ile acilir (icinde kur.py); Linux ve macOS
#   GercekTarihBuDegil-Kur.desktop  Steam Deck masaustu kipinde cift tikla: .sh'i adresinden alir, uc birim penceresinde calistirir
#   GercekTarihBuDegil-Kur.command  macOS'ta cift tikla (ayni .sh)
#   kur.py                          simgesi icinde; kurulu kurucular kendini bununla yeniler (kurulum.json platformlar.linux.kurucu)
import sys, os, base64
D = os.path.dirname(os.path.abspath(__file__)); C = sys.argv[1]; os.makedirs(C, exist_ok=True)
ADRES = sys.argv[2] if len(sys.argv) > 2 else 'https://tradersentertainment.github.io/nothistorygamedemo/data/GercekTarihBuDegil-Kur.sh'
AD = 'GercekTarihBuDegil-Kur'; SON = 'KURUCU_PYTHON_SONU'

py = open(D + '/kur.py', encoding='utf8').read().replace('\r\n', '\n')
satir = "IKON = ''      # yap.py buraya simgeyi (base64 png) koyar\n"
assert py.count(satir) == 1 and SON not in py
py = py.replace(satir, "IKON = '" + base64.b64encode(open(D + '/simge.png', 'rb').read()).decode() + "'\n")

sh = r'''#!/usr/bin/env bash
# Gerçek Tarih Bu Değil: Linux (Steam Deck) ve macOS kurucusu / installer. bash GercekTarihBuDegil-Kur.sh [--kaldir]
case "${KUR_DIL:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}" in tr*) TR=1 ;; *) TR=0 ;; esac
[ "$(uname -s)" = Darwin ] && [ -z "${KUR_DIL:-}" ] && case "$(defaults read -g AppleLocale 2>/dev/null)" in tr*) TR=1 ;; *) TR=0 ;; esac
soyle() { if [ $TR = 1 ]; then echo "$1"; else echo "$2"; fi; }
if [ "$(uname -s)" = Darwin ]; then
  xcode-select -p >/dev/null 2>&1 || PYOK=0      # macOS'ta python3 yoksa "yukleyeyim mi" penceresi acilir: once sorulur
fi
if [ "${PYOK:-1}" = 0 ] || ! python3 -c 'import sys, ssl; sys.exit(sys.version_info < (3, 7))' 2>/dev/null; then
  soyle "Bu kurucu python3 (3.7+) ister." "This installer needs python3 (3.7+)."
  [ "$(uname -s)" = Darwin ] && soyle "Terminal'e şunu yazıp kurulumu bitir, sonra bu dosyayı yeniden aç: xcode-select --install" "Run this in Terminal, finish the setup, then open this file again: xcode-select --install"
  exit 1
fi
G=$(mktemp -d) || exit 1; trap 'rm -rf "$G"' EXIT
cat > "$G/kur.py" <<'%s'
%s%s
python3 "$G/kur.py" "$@"
''' % (SON, py if py.endswith('\n') else py + '\n', SON)

desktop = f'''[Desktop Entry]
Type=Application
Name=Install Gerçek Tarih Bu Değil
Name[tr]=Gerçek Tarih Bu Değil: Kur
Comment=Downloads and installs the game (about 6 GB)
Comment[tr]=Oyunu indirir ve kurar (yaklaşık 6 GB)
Exec=bash -c 'f=$(mktemp) && curl -fsSL --retry 3 --connect-timeout 30 -o "$f" {ADRES} && bash "$f"; r=$?; rm -f "$f"; if [ $r != 0 ]; then echo; read -r -p "Enter "; fi'
Icon=applications-games
Terminal=true
Categories=Game;
'''
for ad, m, kip in (('kur.py', py, 0o755), (AD + '.sh', sh, 0o755), (AD + '.command', sh, 0o755), (AD + '.desktop', desktop, 0o755)):
    y = os.path.join(C, ad); open(y, 'w', encoding='utf8', newline='\n').write(m); os.chmod(y, kip); print(ad, os.path.getsize(y))
