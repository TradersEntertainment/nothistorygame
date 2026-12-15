#!/usr/bin/env python3
"""G33: küçük zorlamalı hizalayıcı (forced alignment). Yalnız numpy; ağ modeli yok.

Özellik (10 ms): 13 MFCC (c0 yerine satır tepesine göre bağıl enerji) + seslilik (öz ilinti tepesi) + Δ → 28 boyut.
Model: ses birimi başına sol-sağ HMM (ünlü ve sessizlik 3, ünsüz 2 durum), durum başına köşegen Gauss ve öğrenilmiş
kalma olasılığı; sözcük aralarında isteğe bağlı sessizlik (cezalı giriş). Modeller elle etiket olmadan, seslendirme
kümesinin kendisinde düz başlangıç + Viterbi yeniden kestirimiyle eğitilir.

Birim: Türkçede harf (yazıldığı gibi okunur), İngilizcede dudak sınıfı + ünlü/ünsüz (kaba yazım→ses kuralları tam
ses birimi vermediği için). 'sil' = sessizlik."""
import numpy as np

SR = 16000
HOP = 160            # 10 ms
WIN = 400            # 25 ms
NFFT = 512
NMEL = 24
NCEP = 13
ADIM = HOP / SR
SIL = "sil"
NEG = -1e18


def _mel(f):
    return 2595 * np.log10(1 + f / 700.0)


def _imel(m):
    return 700 * (10 ** (m / 2595.0) - 1)


_FB = None
_DCT = None


def _fb():
    global _FB, _DCT
    if _FB is None:
        f = np.fft.rfftfreq(NFFT, 1.0 / SR)
        m = np.linspace(_mel(60), _mel(7600), NMEL + 2)
        h = _imel(m)
        fb = np.zeros((NMEL, len(f)))
        for i in range(NMEL):
            a, b, c = h[i], h[i + 1], h[i + 2]
            fb[i] = np.clip(np.minimum((f - a) / (b - a), (c - f) / (c - b)), 0, None)
        _FB = fb
        n = np.arange(NMEL)
        _DCT = np.cos(np.pi / NMEL * (n[None, :] + 0.5) * np.arange(NCEP)[:, None])
    return _FB, _DCT


def ozellik(x):
    """→ (F [T×28], e [T] dB satır tepesine göre)"""
    fb, dct = _fb()
    if len(x) < WIN:
        x = np.pad(x, (0, WIN - len(x)))
    n = 1 + (len(x) - WIN) // HOP
    idx = np.arange(WIN)[None, :] + HOP * np.arange(n)[:, None]
    fr0 = x[idx]
    fr = fr0 * np.hamming(WIN)[None, :]
    X = np.fft.rfft(fr, n=NFFT, axis=1)
    P = np.abs(X) ** 2
    E = 10 * np.log10(P.sum(axis=1) + 1e-10)
    ref = np.percentile(E, 95)
    e = np.maximum(E - ref, -60.0)
    M = np.log(P @ fb.T + 1e-8)
    C = M @ dct.T
    C[:, 1:] -= C[:, 1:].mean(axis=0)              # satır başına kepstral ortalama
    C[:, 0] = e / 4.0                              # c0 yerine bağıl enerji
    # seslilik: normalleştirilmiş öz ilintinin 2,5–16 ms (60–400 Hz) gecikmedeki tepesi
    R = np.fft.irfft(np.abs(np.fft.rfft(fr0 - fr0.mean(axis=1, keepdims=True), n=1024, axis=1)) ** 2, axis=1)
    r0 = R[:, :1] + 1e-9
    ses = (R[:, 40:267] / r0).max(axis=1)
    ses = np.where(e > -45, ses, 0.0)
    G = np.hstack([C, 3.0 * ses[:, None]])
    D = _delta(G)
    return np.hstack([G, D]).astype(np.float64), e


def _delta(C, N=2):
    T = len(C)
    P = np.pad(C, ((N, N), (0, 0)), mode="edge")
    den = 2 * sum(i * i for i in range(1, N + 1))
    return sum(i * (P[N + i:N + i + T] - P[N - i:N - i + T]) for i in range(1, N + 1)) / den


def durum_say(u):
    if u == SIL:
        return 3
    return 3 if (u in "aeıioöuü" or "|V" in u) else 2


class Model:
    def __init__(self):
        self.mu = {}       # "birim#k" → ortalama
        self.var = {}
        self.kal = {}      # "birim#k" → log kalma olasılığı

    def logp(self, F, adlar):
        out = np.empty((len(F), len(adlar)))
        for j, u in enumerate(adlar):
            u = self.cozum(u)
            mu = self.mu[u]
            v = self.var[u]
            out[:, j] = -0.5 * (np.sum((F - mu) ** 2 / v, axis=1) + np.sum(np.log(2 * np.pi * v)))
        return out

    def cozum(self, u):
        """durum adı → modeldeki ad: yoksa sınıf yedeği ("ee|V6#1" → "V6#1"), o da yoksa genel model"""
        if u in self.mu:
            return u
        if "|" in u:
            y = u.split("|", 1)[1]
            if y in self.mu:
                return y
        return "*"

    def kaydet(self, yol):
        ad = list(self.mu)
        np.savez(yol, ad=np.array(ad), mu=np.array([self.mu[u] for u in ad]),
                 var=np.array([self.var[u] for u in ad]), kal=np.array([self.kal.get(u, np.log(0.5)) for u in ad]))

    @staticmethod
    def yukle(yol):
        d = np.load(yol, allow_pickle=False)
        m = Model()
        for u, mu, v, k in zip(d["ad"], d["mu"], d["var"], d["kal"]):
            m.mu[str(u)] = mu
            m.var[str(u)] = v
            m.kal[str(u)] = float(k)
        return m


def dizi(sesler, kip):
    """sesler [(harf, vz, ünlü, durak)] → ses dizisi: [(birim, isteğe_bağlı, ses_indeksi)]"""
    out = [(SIL, True, -1)]
    for i, (h, vz, u, durak) in enumerate(sesler):
        if i > 0 and durak >= 1:
            out.append((SIL, True, -1))
        out.append((birim(h, vz, u, kip), False, i))
    out.append((SIL, True, -1))
    return out


def birim(h, vz, u, kip):
    if kip == "tr":
        return {"â": "a", "î": "i", "û": "u", "q": "k", "w": "v"}.get(h, h)
    return "%s|%s%d" % (h, "V" if u else "C", vz)      # İngilizce: yazım öbeği, az görülürse sınıf yedeği


def _ac(durum):
    """ses dizisi → alt durumlar [(ses indeksi d, durum adı)]"""
    alt = []
    for d, (u, _, _) in enumerate(durum):
        for k in range(durum_say(u)):
            alt.append((d, "%s#%d" % (u, k)))
    return alt


def viterbi(model, F, durum, sil_ceza=-4.0):
    """→ ({ses indeksi: [bas, son)}, {alt durum adı: kare listesi için (bas, son)} , skor)"""
    alt = _ac(durum)
    S = len(alt)
    T = len(F)
    adlar = sorted(set(a[1] for a in alt))
    col = {u: i for i, u in enumerate(adlar)}
    Lb = model.logp(F, adlar)
    E = Lb[:, [col[a[1]] for a in alt]]
    di = np.array([a[0] for a in alt])
    kal = np.array([model.kal.get(model.cozum(a[1]), np.log(0.5)) for a in alt])
    git = np.log1p(-np.exp(np.minimum(kal, -1e-6)))
    ilk_alt, son_alt = {}, {}
    for s, (d, ad) in enumerate(alt):
        ilk_alt.setdefault(d, s)
        son_alt[d] = s
    istege = np.array([durum[d][1] for d in di])
    ilk = np.zeros(S, dtype=bool)
    for d, s in ilk_alt.items():
        ilk[s] = True
    atla = np.full(S, -1)
    for d in range(2, len(durum)):
        if durum[d - 1][1]:
            atla[ilk_alt[d]] = son_alt[d - 2]
    giris = np.where(ilk & istege, sil_ceza, 0.0)
    V = np.full(S, NEG)
    V[ilk_alt[0]] = 0.0
    if durum[0][1] and len(durum) > 1:
        V[ilk_alt[1]] = 0.0
    V = V + E[0]
    geri = np.zeros((T, S), dtype=np.int8)
    gitk = np.concatenate([[NEG], git[:-1]])
    atla_g = np.where(atla >= 0, git[np.maximum(atla, 0)], NEG)
    for t in range(1, T):
        k0 = V + kal
        k1 = np.concatenate([[NEG], V[:-1]]) + gitk + giris
        k2 = np.where(atla >= 0, V[np.maximum(atla, 0)], NEG) + atla_g + giris
        st = np.vstack([k0, k1, k2])
        b = np.argmax(st, axis=0)
        V = st[b, np.arange(S)] + E[t]
        geri[t] = b
    adaylar = [son_alt[len(durum) - 1]]
    if durum[-1][1] and len(durum) > 1:
        adaylar.append(son_alt[len(durum) - 2])
    s = max(adaylar, key=lambda a: V[a])
    skor = float(V[s])
    yol = np.empty(T, dtype=np.int64)
    for t in range(T - 1, -1, -1):
        yol[t] = s
        b = geri[t, s]
        if b == 1:
            s -= 1
        elif b == 2:
            s = atla[s]
    seg = {}
    aseg = []
    for t in range(T):
        d = int(di[yol[t]])
        if d not in seg:
            seg[d] = [t, t + 1]
        else:
            seg[d][1] = t + 1
        if aseg and aseg[-1][0] == yol[t]:
            aseg[-1][2] = t + 1
        else:
            aseg.append([int(yol[t]), t, t + 1])
    return seg, [(alt[s][1], a, b) for s, a, b in aseg], skor


def hizala(model, F, durum, sil_ceza=-4.0):
    seg, _, skor = viterbi(model, F, durum, sil_ceza)
    return seg, skor


def duz_baslangic(e, durum):
    """İlk adım: konuşma bölgesine (enerji > −35 dB) zorunlu birimler eşit yayılır, her biri durumlarına eşit bölünür"""
    T = len(e)
    kon = np.nonzero(e > -35)[0]
    a, b = (int(kon[0]), int(kon[-1]) + 1) if len(kon) else (0, T)
    zor = [d for d, s in enumerate(durum) if not s[1]]
    aseg = []
    if a > 0:
        aseg += _bol(SIL, 0, a)
    n = len(zor)
    for i, d in enumerate(zor):
        aseg += _bol(durum[d][0], a + (b - a) * i // n, a + (b - a) * (i + 1) // n)
    if b < T:
        aseg += _bol(SIL, b, T)
    return aseg


def _bol(u, a, b):
    k = durum_say(u)
    return [("%s#%d" % (u, j), a + (b - a) * j // k, a + (b - a) * (j + 1) // k) for j in range(k) if
            a + (b - a) * (j + 1) // k > a + (b - a) * j // k]


def yeniden_kestir(veri):
    """veri: [(F, alt_seg [(ad, a, b)])] → Model"""
    top = {}
    ziyaret = {}
    for F, aseg in veri:
        for ad, a, b in aseg:
            if b <= a:
                continue
            x = F[a:b]
            s = top.setdefault(ad, [0, np.zeros(F.shape[1]), np.zeros(F.shape[1])])
            s[0] += len(x)
            s[1] += x.sum(axis=0)
            s[2] += (x ** 2).sum(axis=0)
            ziyaret[ad] = ziyaret.get(ad, 0) + 1
            if "|" in ad:                     # sınıf yedeği de aynı karelerle
                y = ad.split("|", 1)[1]
                s = top.setdefault(y, [0, np.zeros(F.shape[1]), np.zeros(F.shape[1])])
                s[0] += len(x)
                s[1] += x.sum(axis=0)
                s[2] += (x ** 2).sum(axis=0)
                ziyaret[y] = ziyaret.get(y, 0) + 1
    m = Model()
    taban = [s for ad, s in top.items() if "|" not in ad]
    gn = sum(s[0] for s in taban)
    gmu = sum(s[1] for s in taban) / gn
    gvar = sum(s[2] for s in taban) / gn - gmu ** 2
    taban_var = 0.03 * gvar
    for ad, (n, s1, s2) in top.items():
        if n < 30:
            continue
        mu = s1 / n
        m.mu[ad] = mu
        m.var[ad] = np.maximum(s2 / n - mu ** 2, taban_var)
        # kalma olasılığı: kare sayısı / ziyaret = ortalama süre → p = 1 − 1/süre
        sure = max(n / max(ziyaret[ad], 1), 1.05)
        m.kal[ad] = float(np.log(min(1 - 1 / sure, 0.97)))
    m.mu["*"] = gmu
    m.var["*"] = np.maximum(gvar, taban_var)
    m.kal["*"] = np.log(0.5)
    return m
