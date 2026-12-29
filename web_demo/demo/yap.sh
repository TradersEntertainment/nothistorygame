#!/usr/bin/env bash
# DEMOYU YAP: bash C:/oyun/web/demo/yap.sh [çıktı klasörü=<bu klasör>_cikti]. Yollar betiğin durduğu klasörden çıkar: kopyada da aynen çalışır.
# Yayın yapımı: IYI=1 bash yap.sh (paketi 7-Zip ile sıkar: ~3 dk uzun, 2 MB küçük).
# İçe aktarır, tarayıcı için dışa aktarır, dil ses paketlerini ve kabuğun dosyalarını koyar, boyları sayfaya yazar.
set -e
P=$(cd "$(dirname "$0")" && pwd -W); C=${1:-${P}_cikti}
case "$C" in C:/oyun/web/*) ;; *) echo "cikti C:/oyun/web altinda olmali"; exit 1;; esac
K=${P##*/}; case "$K" in is_*) K='C:\oyun\web\appdata_'${K#is_};; *) K='C:\oyun\web\appdata';; esac      # her kopyanın kendi ayar klasörü: iki yapım birbirine karışmaz
export APPDATA="$K" LOCALAPPDATA="$K" MSYS_NO_PATHCONV=1
G=C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe
mkdir -p "$C/yazi"
ice() { "$G" --headless --path $P --import 2>&1 | grep -E "ERROR|Parse Error|at:" | grep -vE "editor_settings|texture_2d_get|Parameter \"t\" is null" | head -40 || true; }
ice
"$G" --headless --path $P -s alet/yukselti_ag.gd 2>&1 | grep -E "YUKSELTI|SCRIPT ERROR" || echo "UYARI yukselti duzeltilemedi"
"$G" --headless --path $P --export-release Web "$C/index.html" 2>&1 | grep -E "ERROR|Parse Error|at:" | head -40 || true
"$G" --headless --path $P -s alet/paketle.gd -- "$C" 2>&1 | grep -E "PAKET|ERROR"
cp $P/kabuk/afis*.jpg $P/kabuk/derle.js $P/kabuk/indir.js $P/kabuk/kart.js "$C/"; [ -f $P/kabuk/derleme.json.gz ] && cp $P/kabuk/derleme.json.gz "$C/derleme.sik" || echo "UYARI derleme listesi yok: bash $P/alet/kaydet.sh"
cp $P/yazi/*.ttf "$C/yazi/"
"/c/Program Files/nodejs/node.exe" $P/alet/pck_ac.mjs "$C/index.pck" 2>&1 | grep -v Warning      # kayıpsız küçültme
"/c/Program Files/nodejs/node.exe" - "$C" "$P" <<'JS'
const fs = require('fs'), z = require('zlib'), o = require('crypto').createHash('sha1'), c = process.argv[2], p = process.argv[3];
const v = JSON.parse(fs.readFileSync(p + '/kabuk/kabuk.json', 'utf8'));
// MOTOR YAMASI (index.js, her yapımda yeniden uygulanır; metin birebir tutmazsa dokunulmaz ve uyarır): motor her sesi çalarken bütün örneği kopyalıyor.
// 80 saniyelik müzikte bu 30 MB kopya ve ~60 ms donma demek; tarayıcı aynı AudioBuffer'ı birçok çalıcıya verebildiği için kopya gereksiz.
const YAMA = [['ses kopyasi', 'getAudioBuffer(){return this._duplicateAudioBuffer()}', 'getAudioBuffer(){return this._audioBuffer}']];
let mj = fs.readFileSync(c + '/index.js', 'utf8');
for (const [ad, eski, yeni] of YAMA) { if (mj.split(eski).length === 2) { mj = mj.replace(eski, () => yeni); console.log('YAMA', ad, 'tamam'); } else console.log('UYARI motor yamasi tutmadi:', ad); }
fs.writeFileSync(c + '/index.js', mj);
v.boylar = {}; v.sik = {}; v.ham = {};      // sik: sıkıştırılmış ikizlerin boyu, ham: asıllarının (indir.js eksik biteni bunlarla anlar)
let gz = 0, ham = 0;
for (const f of fs.readdirSync(c)) {
	if (!/\.(pck|wasm|js)$/.test(f)) continue;
	const b = fs.readFileSync(c + '/' + f); let s = 0;
	if (/\.js$/.test(f)) s = z.gzipSync(b, { level: 9 }).length;
	else { console.log(require('child_process').execFileSync(process.execPath, [p + '/alet/suz.mjs', c + '/' + f, f === 'index.pck' ? '' : 'duz']).toString().trim()); s = fs.statSync(c + '/' + f + '.sik').size; }
	if (!/\.js$/.test(f)) { v.sik[f] = s; v.ham[f] = b.length; o.update(b); }      // sıkıştırılmış ikiz: kabuk önce bunu ister
	if (/^ses_/.test(f)) v.boylar[f] = b.length;
	if (!/^ses_/.test(f) || f === 'ses_tr.pck') { gz += s; ham += b.length; }
	console.log('BOY', f, (b.length / 1048576).toFixed(2), 'MB, gzip', (s / 1048576).toFixed(2), 'MB');
}
if (fs.existsSync(c + '/derleme.sik')) { const l = fs.readFileSync(c + '/derleme.sik'); v.liste_boy = l.length; o.update(l); }
v.surum = o.digest('hex').slice(0, 10);      // dosya adreslerine eklenir: yeni sürümde tarayıcı eskisini önbellekten vermez
// Sayfadaki sayı, o dilde inen HER ŞEYDİR: motor, paket, ses, derleme listesi, betikler, yazı tipleri, resimler (js ve yazı tipi sıkışmamış boyuyla: her sunucu sıkıştırmaz)
v.indirme_mb = {};
for (const dil of v.diller) {
	const t = [c + '/index.html', ...fs.readdirSync(c).filter((f) => /\.(js|jpg)$/.test(f) || f === 'derleme.sik' || (f in v.sik ? 0 : /\.sik$/.test(f) && (!/^ses_/.test(f) || f.startsWith('ses_' + dil)))).map((f) => c + '/' + f), ...fs.readdirSync(c + '/yazi').map((f) => c + '/yazi/' + f)].reduce((a, f) => a + fs.statSync(f).size, 0);
	v.indirme_mb[dil] = String(Math.round(t / 1e6)); console.log('BOY INEN', dil, (t / 1e6).toFixed(2), 'MB (her sey),', (t / 1048576).toFixed(2), 'MiB');
}
const kac = (x) => x.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;'), en = v.yazi[v.diller[v.diller.length - 1]];      // bağlantı önizlemesi betik çalıştırmaz: listedeki son dil (İngilizce)
const meta = [['name="description"', en.aciklama], ['property="og:title"', en.sayfa], ['property="og:description"', en.aciklama], ['property="og:image"', (v.site || '') + v.resimler[0]], ['name="twitter:card"', 'summary_large_image']].map(([a, b]) => `<meta ${a} content="${kac(b)}">`).join('\n');
const h = c + '/index.html', s = fs.readFileSync(h, 'utf8');
if (!s.includes('/*KABUK_VERI*/null')) { console.log('HATA kabukta yer yok'); process.exit(1); }
fs.writeFileSync(h, s.replace('/*KABUK_VERI*/null', () => JSON.stringify(v)).replace('<!--KABUK_META-->', () => meta));
console.log('BOY TOPLAM (tek dil)', (ham / 1048576).toFixed(1), 'MB, gzip', (gz / 1048576).toFixed(1), 'MB');
JS
