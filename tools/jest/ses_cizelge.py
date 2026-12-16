#!/usr/bin/env python3
"""Seslendirmenin durak ve vurgu çizelgesi: oyunun çalışma anı çözümlemesinin (Rig.jest_ses_coz) bağımsız denetimi.

W19K2 (plan adım 4; sahibi: "tüm karakterlerde el kol hareketleri bozuk"): jest planı satırın metnindeki noktalamayı
eşit-ünlü modeliyle zamana koyuyordu; gerçek seslendirmenin durakları bu modelden ortanca 0,33 sn (p90 0,83 sn) sapıyordu
(W18CV ses_durak2.py, 43 mp3, 181 iç sınır): jest konuşmanın ortasında kalkıyor, vuruş vurgulu heceye düşmüyordu. Ayrıca
satırın süresi mp3 boyuydu: "Oku." (0,8 sn) sesin yalnız 0,02-0,30 sn'si, FORM_6'nın son 0,64 sn'si sessiz.

W19K2 tur 0 oyun bu aracın JSON'unu okuyordu; tools/ dışa aktarılmadığından (export_presets exclude_filter) dağıtılan oyunda
çizelge yoktu (çürütücü k2v1). Tur 1'den beri oyun aynı tanımı satır açılınca satırın kendi mp3'ünden çıkarır (Rig.jest_ses_coz,
iş parçacığında, ~1 ms / ses sn); dosya gerekmez. Bu araç ffmpeg ile aynı çizelgeyi çıkarır ve oyununkiyle karşılaştırır.

Her replik için (dosya zamanı, sn; oyun GameState.voice_speed()'e böler):
    [bas, son, [[durak_bas, durak_son], ...], [[tepe_t, tepe_db], ...]]
- bas / son: 20 ms RMS zarfının dosyanın en yüksek düzeyinin ESIK_DB altında kalmadığı ilk ve son an (sesin son enerjili
  anı: sessiz kuyruk sayılmaz).
- duraklar: ffmpeg silencedetect (eşik dosyanın en büyük örnek genliğinin DURAK_DB altı, en az DURAK_SN), bas-son arasında
  kalanlar. (Oyun zarfın kendisini kullanır: RMS -35 dB, >= 0,1 sn.)
- tepeler: ses öbeklerinin (duraklar arası) her birinde zarfın en güçlü bir-iki tepesi (aralarında >= 0,25 sn): vurgulu
  hece adayları (tepe_db: dosyanın tepe düzeyine göre dB).

    python3 tools/jest/ses_cizelge.py --dil tr KEY1 KEY2          # birkaç replik (stdout'a)
    python3 tools/jest/ses_cizelge.py --dil tr --cikti <dosya>     # tüm replikler JSON
    python3 tools/jest/ses_cizelge.py --dil tr --karsilastir <coz.txt>
        # tests/_w19k2/ses_coz.tscn çıktısıyla (oyunun çözümlemesi) karşılaştırma: ses başı/sonu ve durak sonu farkları
"""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SR = 16000
PEN = 0.02             # zarf penceresi (sn)
# Ses/sessizlik eşiği: dosyanın en yüksek düzeyine göre. -35 dB W18CV ses_durak.py ile aynı; nefes ve "hmm" sesi
# (-30..-40 dB) ses sayılmasın diye daha yükseği denendi: -30'da yumuşak hece sonları (ş, f) durak sanıldı.
ESIK_DB = -35.0
# silencedetect örnek genliğine bakar (RMS'e değil): eşik dosyanın en büyük örnek genliğinin 33 dB altı. -35 dB'lik RMS
# eşiğinin karşılığı (soluk/oda gürültüsünün tepe katsayısı ~+10 dB); -38 sabit dBFS N_03'te 1,15-1,71 durağını buluyordu,
# tepe düzeyine göre -35 dB yalnız 1,55-1,71'ini (soluk sesi örnek genliğinde eşiği aşıyor)
DURAK_DB = -33.0
# En kısa durak: 0,10 sn. Hece arası kapanma (p, t, k) 0,05-0,08 sn; TH_03'te cümle sonu ("orada.") 0,14 sn, D10A
# satırlarında cümle arası durakların en kısası 0,12 sn
DURAK_SN = 0.10
# Öbek başına en çok iki vurgu tepesi, aralarında en az 0,25 sn (hece süresi ~0,17 sn: komşu hece ayrı vurgu değil)
TEPE_ARA = 0.25


def zarf(x):
    n = int(SR * PEN)
    k = len(x) // n
    if k == 0:
        return np.zeros(0)
    e = np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)
    return 20.0 * np.log10(e / (e.max() + 1e-9))


def olc(yol):
    """Bir mp3'ün [bas, son, duraklar, tepeler]'i (ya da ses yoksa None)."""
    # 1. geçiş: PCM (zarf ve tepe düzeyi)
    pcm = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-loglevel", "error", "-i", yol, "-ac", "1", "-ar", str(SR),
                          "-f", "s16le", "-"], capture_output=True).stdout
    x = np.frombuffer(pcm, dtype=np.int16).astype(np.float32) / 32768.0
    if len(x) < SR * PEN * 2 or np.abs(x).max() < 1e-4:
        return None
    db = zarf(x)
    tepe_dbfs = 20.0 * np.log10(float(np.abs(x).max()) + 1e-9)
    ses = np.where(db > ESIK_DB)[0]
    if len(ses) == 0:
        return None
    bas = ses[0] * PEN
    son = (ses[-1] + 1) * PEN
    # 2. geçiş: silencedetect (eşik dosyanın kendi tepe düzeyine göre: kayıtlar -1..-6 dBFS arası)
    esik = tepe_dbfs + DURAK_DB
    e = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", yol, "-af",
                        "silencedetect=n=%.1fdB:d=%.2f" % (esik, DURAK_SN), "-f", "null", "-"],
                       capture_output=True, text=True).stderr
    bs = [float(v) for v in re.findall(r"silence_start: (-?[\d.e-]+)", e)]
    ss = [float(v) for v in re.findall(r"silence_end: ([\d.]+)", e)]
    dur = []
    for a, b in zip(bs, ss):
        a = max(a, 0.0)
        if a > bas + 0.05 and b < son - 0.05:
            if dur and a - dur[-1][1] < 0.06:
                dur[-1][1] = round(b, 2)          # silencedetect bir durağı ikiye bölebiliyor (OTAG_1: 0,58-0,84-1,08)
            else:
                dur.append([round(a, 2), round(b, 2)])
    # Tepeler: 60 ms yumuşatılmış zarfın yerel en büyükleri, her ses öbeğinde en güçlü ikisi
    yum = np.convolve(db, np.ones(3) / 3.0, mode="same")
    obek = []
    t = bas
    for a, b in dur:
        obek.append((t, a))
        t = b
    obek.append((t, son))
    tep = []
    for a, b in obek:
        i0, i1 = int(a / PEN), min(int(b / PEN) + 1, len(yum))
        if i1 - i0 < 3:
            continue
        seg = yum[i0:i1]
        yer = [i for i in range(1, len(seg) - 1) if seg[i] >= seg[i - 1] and seg[i] > seg[i + 1] and seg[i] > ESIK_DB + 10]
        yer.sort(key=lambda i: -seg[i])
        sec = []
        for i in yer:
            if all(abs(i - j) * PEN >= TEPE_ARA for j in sec):
                sec.append(i)
            if len(sec) == 2:
                break
        for i in sorted(sec):
            tep.append([round((i0 + i + 0.5) * PEN, 2), round(float(seg[i]), 1)])
    return [round(bas, 2), round(son, 2), dur, tep]


def dil_isle(dil, anahtarlar=None):
    d = os.path.join(ROOT, "assets/audio/voice", dil)
    fs = sorted(f[:-4] for f in os.listdir(d) if f.endswith(".mp3"))
    if anahtarlar:
        fs = [f for f in fs if f in anahtarlar]
    with ThreadPoolExecutor(os.cpu_count() or 4) as ex:
        sonuc = list(ex.map(lambda k: (k, olc(os.path.join(d, k + ".mp3"))), fs))
    return {k: v for k, v in sonuc if v is not None}


if __name__ == "__main__":
    a = sys.argv[1:]
    diller = ["tr", "en"]
    secenek = {}
    for ad in ("--dil", "--cikti", "--karsilastir"):
        if ad in a:
            i = a.index(ad)
            secenek[ad] = a[i + 1]
            a = a[:i] + a[i + 2:]
    if "--dil" in secenek:
        diller = [secenek["--dil"]]
    if "--karsilastir" in secenek:
        oyun = {}
        for satir in open(secenek["--karsilastir"], encoding="utf-8"):
            k, _, j = satir.strip().partition(" ")
            if j:
                oyun[k] = json.loads(j)
        t = dil_isle(diller[0], set(oyun))
        fb, fs, fd = [], [], []
        eksik = fazla = n_c = n_o = 0
        for k, c in t.items():
            o = oyun.get(k)
            if not o:
                continue
            fb.append(abs(o[0] - c[0]))
            fs.append(abs(o[1] - c[1]))
            ce, oe = [d[1] for d in c[2]], [d[1] for d in o[2]]
            n_c += len(ce)
            n_o += len(oe)
            for x in ce:
                d = min((abs(x - y) for y in oe), default=9.0)
                if d < 9.0:
                    fd.append(d)
                eksik += d > 0.1
            fazla += sum(min((abs(x - y) for x in ce), default=9.0) > 0.1 for y in oe)
        print("KARSI %d replik | ses başı |fark| p90 %.3f | sonu p90 %.3f | durak (çizelge %d, oyun %d) sonu |fark| p50 %.3f p90 %.3f;"
              " çizelgede olup oyunda olmayan %d, fazla %d" % (len(fb), np.percentile(fb, 90), np.percentile(fs, 90), n_c, n_o,
                                                              np.median(fd), np.percentile(fd, 90), eksik, fazla))
        sys.exit(0)
    for dil in diller:
        t = dil_isle(dil, set(a) if a else None)
        if a or "--cikti" not in secenek:
            for k, v in t.items():
                print(k, json.dumps(v))
            continue
        yol = secenek["--cikti"]
        with open(yol, "w", encoding="utf-8") as f:
            # Replik başına bir satır (fark okunur kalsın)
            f.write("{\n" + ",\n".join("%s: %s" % (json.dumps(k), json.dumps(v, separators=(",", ":")))
                                       for k, v in sorted(t.items())) + "\n}\n")
        print("CIZELGE %s %d replik -> %s" % (dil, len(t), yol))
