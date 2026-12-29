"""SÖZ DÜZEYİ: konuşmaların ses gücü birbirinden 10 dB'ye dek ayrı; kayıtlara dokunmadan, çalarken eklenecek düzeltmeyi (dB) hesaplar.
  python alet/soz_duzey.py            -> tanim/soz_duzey.json {"tr": {anahtar: dB}, "en": {…}}      (kod/ses.gd soz() okur; ses/ değişince yeniden koş)
Fark tamamen silinmez (PAY): bağıran yine biraz yüksek, fısıldayan biraz alçak kalır. Tepe, ana sesin altında bırakılır (patlamaz)."""
import json, os, subprocess
import numpy as np
import os; F = os.path.join(os.environ.get('LOCALAPPDATA', ''), 'Programs/Python/Python313/Lib/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe')
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace('\\', '/') + '/'
HEDEF, PAY, EN_COK, TEPE = -13.0, 0.7, 6.0, 1.7      # TEPE: kod/ses.gd +1 dB çalar, ana ses -3 dB: en yüksek an 0 dBFS altında kalır
o = {}
for dil in ('tr', 'en'):
    o[dil] = {}
    for f in sorted(os.listdir(H + 'ses/' + dil)):
        if not f.endswith('.mp3'):
            continue
        b = subprocess.run([F, '-v', 'error', '-i', H + f'ses/{dil}/{f}', '-f', 'f32le', '-ac', '1', '-ar', '22050', '-'], capture_output=True).stdout
        s = np.frombuffer(b, np.float32)
        p = s[:len(s) // 1102 * 1102].reshape(-1, 1102)      # 50 ms'lik parçalar; susulan yerler sayılmaz
        r = np.sqrt((p ** 2).mean(1))
        r = r[r > r.max() * 0.10]
        rms = 20 * np.log10(np.sqrt((r ** 2).mean()))
        tepe = 20 * np.log10(np.abs(s).max())
        e = float(np.clip((HEDEF - rms) * PAY, -EN_COK, EN_COK))
        e = min(e, TEPE - tepe) if e > 0 else e
        o[dil][f[:-4]] = round(float(e), 1)
        print('%s %-20s guc %5.1f tepe %5.1f -> %+.1f' % (dil, f[:-4], rms, tepe, e))
json.dump(o, open(H + 'tanim/soz_duzey.json', 'w', encoding='utf-8', newline='\n'), indent=1, sort_keys=True)
