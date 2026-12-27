# W19K2: konuşma jesti başlarının gerçek ses duraklarına hizası (plan adım 4 ölçütü: p50 <= 0,2 sn). Kullanım:
#   python3 ses_hiza.py <jo.txt> [ses_dizini=assets/audio/voice/tr]
# Durak oyunun çizelgesinden (tools/jest/ses_cizelge.py) DEĞİL, mp3'ten bağımsız bulunur (W18CV ses_durak.py tanımı: 20 ms
# RMS zarfı, dosyanın tepe düzeyinin -35 dB altı, >= 0,12 sn): ölçü planın kendi verisiyle döngüsel olmasın (W18CV: W18C'nin
# "hiza 3/4" ölçüsü planla aynı formülden hesaplanıyordu). Satırın ses başı da bir sınır sayılır (söz başında kalkan jest).
# Jest başı = kolun kalkmaya başladığı an (JO_PLAN jest [a0, a1, gi]: a0 - 0,3 sn; Rig.JP_HAZIR) ve vuruş anı (a0: öbek başı).
import os, re, subprocess, sys
import numpy as np

HAZIR = 0.3
SR = 16000


def duraklar(yol, win=0.02, esik_db=-35.0, min_d=0.12):
    pcm = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", yol, "-ac", "1", "-ar", str(SR), "-f", "s16le", "-"],
                         capture_output=True).stdout
    x = np.frombuffer(pcm, dtype=np.int16).astype(np.float32) / 32768.0
    n = int(SR * win); k = len(x) // n
    e = np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)
    db = 20 * np.log10(e / (e.max() + 1e-9))
    idx = np.where(db > esik_db)[0]
    if len(idx) == 0:
        return [], 0.0
    out = []
    i = idx[0]
    while i < idx[-1]:
        if db[i] <= esik_db:
            j = i
            while j < k and db[j] <= esik_db:
                j += 1
            if (j - i) * win >= min_d:
                out.append((i * win, j * win))
            i = j
        else:
            i += 1
    return out, idx[0] * win


def main():
    jo = sys.argv[1]
    sesd = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/voice/tr")
    sat, plan = [], []
    for l in open(jo, encoding="utf-8"):
        if l.startswith("JO_SATIR"):
            sat.append(dict(re.findall(r"(\w+)=(\S+)", l.split(" metin=")[0])))
        elif l.startswith("JO_PLAN"):
            d = dict(re.findall(r"(\w+)=(\S+)", l.split(" jest=")[0]))
            d["jest"] = eval(l.split(" jest=", 1)[1].split(" vur=")[0])
            plan.append(d)
    on, vu = [], []
    for q in plan:
        tp, p = float(q["t"]), q["p"]
        s = [s for s in sat if s["p"] == p and float(s["t0"]) - 0.1 <= tp < float(s["t1"]) + 0.35]
        if not s or not q["jest"]:
            continue
        s = s[-1]
        yol = os.path.join(sesd, s["key"] + ".mp3")
        if not os.path.exists(yol):
            continue
        dur, bas = duraklar(yol)
        ofs = tp - float(s["t0"])
        merk = [(a + b) / 2 for a, b in dur] + [bas]
        sonlar = [b for a, b in dur] + [bas]
        for a0, a1, gi, *_ in q["jest"]:
            t_on = ofs + a0 - HAZIR
            t_vu = ofs + a0
            h1 = min(merk, key=lambda m: abs(m - t_on)) - t_on
            h2 = min(sonlar, key=lambda m: abs(m - t_vu)) - t_vu
            on.append(h1); vu.append(h2)
            print("%-16s jest gi=%d kalkış %.2f (en yakın durak ortası %+.2f) | öbek başı %.2f (en yakın konuşma başı %+.2f) | duraklar %s" % (
                s["key"], gi, t_on, h1, t_vu, h2, [(round(a, 2), round(b, 2)) for a, b in dur]))
    if on:
        a = np.abs(on); b = np.abs(vu)
        print("HIZA jest %d: kalkış - durak ortası |fark| p50 %.2f p90 %.2f sn; öbek başı - konuşma başı |fark| p50 %.2f p90 %.2f sn" % (
            len(a), np.median(a), np.percentile(a, 90), np.median(b), np.percentile(b, 90)))


main()
