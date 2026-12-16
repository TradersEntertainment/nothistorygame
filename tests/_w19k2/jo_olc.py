# W19K2: jest_olc.gd JO çıktısından plan adım 4 ölçütleri. Kullanım: python3 jo_olc.py <jo.txt> [--ayrinti]
# - hic: satır boyunca iki elin de dinlenmede olduğu kare oranı (el "kalkık": Tripo idle dinlenmesine göre > 8 cm yukarı ya
#   da > 12 cm öne; W18C jo_ozet.py tanımı). Kısa satır (hece <= 4 ya da süre < 1,4) ayrı.
# - jest: satırdaki plan jesti sayısı (JO_PLAN, genel=false metin planı) ve gözlenen jest başları (gi değişimi).
# - degisim: her gi değişiminin ardından 0,6 sn içinde el hızı tepesi (gövde çerçevesi, m/s) ve tek kare yer değiştirme (cm).
# - tutus: aynı jest >= 0,5 sn sürerken jest yapan elin hız medyanı (m/s).
# - dinlenen: konuşurken dinlenen elin (gi = -1 ya da tek elli jestte öbür el) >= 1 sn'lik bölütlerinde bilek konumu std (mm).
# - bas/son: satır başı (0-0,4 sn) ve sonu (0-0,6 sn) el hızı tepesi (bilgi; adım 1'in ölçütü).
import sys, re
import numpy as np

UNLU = set("aeıioöuüâîûy")
EL = {0: "r", 1: "iki", 2: "l", 3: "r", 4: "iki", 5: "r", 6: "l", 7: "l", 8: "r", 9: "iki", 10: "l"}


def hece(m):
    m = re.sub(r"\([^)]*\)|\[[^\]]*\]", "", m).lower()
    return sum(1 for c in m if c in UNLU)


def oku(yol):
    sat, kare, plan = [], [], []
    for l in open(yol, encoding="utf-8"):
        if l.startswith("JO_SATIR"):
            d = dict(re.findall(r"(\w+)=(\S+)", l.split(" metin=")[0]))
            d["metin"] = l.split(" metin=", 1)[1].strip()
            sat.append(d)
        elif l.startswith("JO_PLAN"):
            d = dict(re.findall(r"(\w+)=(\S+)", l.split(" jest=")[0]))
            d["jest"] = eval(l.split(" jest=", 1)[1].split(" vur=")[0])
            plan.append(d)
        elif l.startswith("JO ") and l.rstrip().count("_b=") == 2:
            kare.append(dict(re.findall(r"(\w+)=(\S+)", l)))
    return sat, kare, plan


def v3(s):
    return np.array([float(x) for x in s.split(",")])


AYRINTI = "--ayrinti" in sys.argv


def main():
    sat, kare, plan = oku(sys.argv[1])
    ozet = {"deg_tepe": [], "deg_kare": [], "tutus": [], "din_std": [], "hic": [], "hic_kisa": [], "jest0": 0, "satir": 0}
    for p in sorted(set(int(k["p"]) for k in kare)):
        K = [k for k in kare if int(k["p"]) == p]
        m = K[0]["m"]
        t = np.array([float(k["t"]) for k in K])
        dt = np.median(np.diff(t))
        konus = np.array([int(k["konus"]) for k in K])
        gi = np.array([int(k["gi"]) for k in K])
        w2 = np.array([float(k["w2"]) for k in K])
        Y = {}
        for y in "rl":
            o = np.array([v3(k[y + "_o"]) for k in K]); b = np.array([v3(k[y + "_b"]) for k in K])
            rel = b - o
            hv = np.r_[0, np.linalg.norm(np.diff(b, axis=0), axis=1) / dt]
            bos = (konus == 0) & (w2 <= 0.0)
            ref = np.median(rel[bos], axis=0) if bos.sum() > 10 else np.median(rel, axis=0)
            dd = rel - ref
            kalk = np.maximum(dd[:, 1] / 0.08, dd[:, 2] / 0.12) * 0.08 > 0.08
            Y[y] = dict(b=b, hv=hv, kalk=kalk)
        print("== kisi %d %s kare=%d dt=%.3f" % (p, m, len(K), dt))
        for s in sat:
            if int(s["p"]) != p:
                continue
            t0, t1 = float(s["t0"]), float(s["t1"])
            ix = (t >= t0) & (t < t1)
            h = hece(s["metin"])
            kisa = h <= 4 or (t1 - t0) < 1.4
            hic = ((~Y["r"]["kalk"][ix]) & (~Y["l"]["kalk"][ix])).mean()
            pl = [q for q in plan if int(q["p"]) == p and t0 - 0.1 <= float(q["t"]) < t1]
            nj = sum(len(q["jest"]) for q in pl)
            genel = [q["genel"] for q in pl]
            yeni = [t[i] for i in range(1, len(t)) if ix[i] and gi[i] >= 0 and gi[i] != gi[i - 1]]
            bas_ix = (t >= t0) & (t < t0 + 0.4); son_ix = (t >= t1) & (t < t1 + 0.6)
            print("   %-16s %4.1fs hece=%2d %s plan=%d genel=%s jest_bas=%s hic=%.2f kalk r=%.2f l=%.2f | bas %.2f son %.2f m/s" % (
                s["key"], t1 - t0, h, "KISA" if kisa else "    ", nj, genel, [round(x - t0, 2) for x in yeni], hic,
                Y["r"]["kalk"][ix].mean(), Y["l"]["kalk"][ix].mean(),
                max(Y["r"]["hv"][bas_ix].max(), Y["l"]["hv"][bas_ix].max()) if bas_ix.any() else 0,
                max(Y["r"]["hv"][son_ix].max(), Y["l"]["hv"][son_ix].max()) if son_ix.any() else 0))
            if kisa:
                ozet["hic_kisa"].append(hic)
            else:
                ozet["hic"].append(hic)
                ozet["satir"] += 1
                ozet["jest0"] += 1 if len(yeni) == 0 else 0
        # Jest değişimi
        deg = []
        for i in range(1, len(t)):
            if konus[i] and gi[i] != gi[i - 1]:
                pen = slice(i, min(len(t), i + int(0.6 / dt) + 1))
                tepe = max(Y["r"]["hv"][pen].max(), Y["l"]["hv"][pen].max())
                kr = tepe * dt * 100.0
                deg.append((t[i], gi[i - 1], gi[i], tepe, kr))
        if deg:
            a = np.array([d[3] for d in deg])
            en = max(deg, key=lambda d: d[3])
            print("  DEGISIM n=%d tepe p50 %.2f maks %.2f m/s (tek kare %.1f cm; t=%.2f %d->%d)" % (
                len(deg), np.median(a), a.max(), en[4], en[0], en[1], en[2]))
            ozet["deg_tepe"].append(a.max()); ozet["deg_kare"].append(en[4])
        # Tutuş: aynı jest >= 0,5 sn
        hz = []
        bas = 0
        for i in range(1, len(t)):
            if gi[i] != gi[i - 1]:
                bas = i
            if konus[i] and gi[i] >= 0 and (t[i] - t[bas]) >= 0.5 and i + 1 < len(t) and gi[i + 1] == gi[i]:
                for y in (["r", "l"] if EL[gi[i]] == "iki" else [EL[gi[i]]]):
                    hz.append(Y[y]["hv"][i])
        if hz:
            print("  TUTUS n=%d el hızı medyanı %.3f p90 %.3f m/s" % (len(hz), np.median(hz), np.percentile(hz, 90)))
            ozet["tutus"].append(np.median(hz))
        # Dinlenen el
        for y in "rl":
            din = (konus == 1) & (w2 >= 1.0) & np.array([g == -1 or (EL.get(g, "") not in (y, "iki")) for g in gi])
            seg = []; i = 0
            b = Y[y]["b"]
            while i < len(din):
                if din[i]:
                    j = i
                    while j < len(din) and din[j]:
                        j += 1
                    if (j - i) * dt >= 1.0:
                        i0 = i + int(0.5 / dt)          # dönüşün yay kuyruğu dışarıda
                        if (j - i0) * dt >= 1.0:
                            seg.append(np.linalg.norm(b[i0:j].std(0)) * 1000)
                            if AYRINTI:
                                print("    din %s %.2f-%.2f std %.1f mm jw %.2f" % (y, t[i0], t[j - 1], seg[-1],
                                      np.mean([float(K[q].get("jw" + y, "0")) for q in range(i0, j)])))
                    i = j
                else:
                    i += 1
            if seg:
                print("  DINLENEN %s: bölüt %d, std mm p50 %.1f min %.1f" % (y, len(seg), np.median(seg), min(seg)))
                ozet["din_std"] += seg
    print("OZET satir=%d jestsiz_satir=%d hic p50 %.2f min %.2f maks %.2f | kisa hic %s | degisim tepe maks %.2f m/s tek kare maks %.1f cm | tutus medyan %s | dinlenen std p50 %.1f min %.1f mm" % (
        ozet["satir"], ozet["jest0"], np.median(ozet["hic"]) if ozet["hic"] else 0, min(ozet["hic"]) if ozet["hic"] else 0,
        max(ozet["hic"]) if ozet["hic"] else 0, [round(x, 2) for x in ozet["hic_kisa"]],
        max(ozet["deg_tepe"]) if ozet["deg_tepe"] else 0, max(ozet["deg_kare"]) if ozet["deg_kare"] else 0,
        [round(x, 3) for x in ozet["tutus"]], np.median(ozet["din_std"]) if ozet["din_std"] else 0,
        min(ozet["din_std"]) if ozet["din_std"] else 0))


main()
