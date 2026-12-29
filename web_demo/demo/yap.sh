#!/usr/bin/env bash
# DEMOYU YAP: bash C:/oyun/web/demo/yap.sh [çıktı klasörü=C:/oyun/web/demo_cikti]
# İçe aktarır, tarayıcı için dışa aktarır, dil ses paketlerini ve kabuğun dosyalarını koyar, boyları sayfaya yazar.
set -e
P=C:/oyun/web/demo; C=${1:-C:/oyun/web/demo_cikti}
case "$C" in C:/oyun/web/*) ;; *) echo "cikti C:/oyun/web altinda olmali"; exit 1;; esac
export APPDATA='C:\oyun\web\appdata' LOCALAPPDATA='C:\oyun\web\appdata' MSYS_NO_PATHCONV=1
G=C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe
mkdir -p "$C/yazi"
ice() { "$G" --headless --path $P --import 2>&1 | grep -E "ERROR|Parse Error|at:" | grep -vE "editor_settings|texture_2d_get|Parameter \"t\" is null" | head -40 || true; }
ice
"$G" --headless --path $P -s alet/yukselti_ag.gd 2>&1 | grep -E "YUKSELTI|SCRIPT ERROR" || echo "UYARI yukselti duzeltilemedi"
"$G" --headless --path $P --export-release Web "$C/index.html" 2>&1 | grep -E "ERROR|Parse Error|at:" | head -40 || true
"$G" --headless --path $P -s alet/paketle.gd -- "$C" 2>&1 | grep -E "PAKET|ERROR"
cp $P/kabuk/afis.jpg $P/kabuk/derle.js "$C/"; [ -f $P/kabuk/derleme.json.gz ] && cp $P/kabuk/derleme.json.gz "$C/derleme.sik" || echo "UYARI derleme listesi yok: bash $P/alet/kaydet.sh"
cp $P/yazi/*.ttf "$C/yazi/"
"/c/Program Files/nodejs/node.exe" - "$C" <<'JS'
const fs = require('fs'), z = require('zlib'), c = process.argv[2];
const v = JSON.parse(fs.readFileSync('C:/oyun/web/demo/kabuk/kabuk.json', 'utf8'));
v.boylar = {}; v.sik = {};
let gz = 0, ham = 0;
for (const f of fs.readdirSync(c)) {
	if (!/\.(pck|wasm|js)$/.test(f)) continue;
	const b = fs.readFileSync(c + '/' + f), sk = z.gzipSync(b, { level: 9 }), s = sk.length;
	if (!/\.js$/.test(f)) { fs.writeFileSync(c + '/' + f + '.sik', sk); v.sik[f] = s; }      // sıkıştırılmış ikiz: kabuk önce bunu ister
	if (/^ses_/.test(f)) v.boylar[f] = b.length;
	if (!/^ses_/.test(f) || f === 'ses_tr.pck') { gz += s; ham += b.length; }
	console.log('BOY', f, (b.length / 1048576).toFixed(2), 'MB, gzip', (s / 1048576).toFixed(2), 'MB');
}
v.indirme_mb = String(Math.round(gz / 1048576));
const h = c + '/index.html', s = fs.readFileSync(h, 'utf8');
if (!s.includes('/*KABUK_VERI*/null')) { console.log('HATA kabukta yer yok'); process.exit(1); }
fs.writeFileSync(h, s.replace('/*KABUK_VERI*/null', () => JSON.stringify(v)));
console.log('BOY TOPLAM (tek dil)', (ham / 1048576).toFixed(1), 'MB, gzip', (gz / 1048576).toFixed(1), 'MB');
JS
