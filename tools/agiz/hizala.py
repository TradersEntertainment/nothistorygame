#!/usr/bin/env python3
"""G33 AĞIZ: seslendirmeye hizalı vizem çizelgesi (çevrimdışı; ağ modeli yok, numpy + ffmpeg ile ses çözme).

Her replik dosyası (assets/audio/voice/<dil>/<ANAHTAR>.mp3) için okunan metin (docs/voice/VOICE_MAP.csv, voice_gen.py'nin
sese gönderdiği biçim: sahne notları atılır, rakamlar yazıya, büyük harf kısaltmalar okunuşa) + ses → vizem anahtar
kareleri + kaba ses zarfı. Çıktı: assets/audio/voice/vizem_<dil>.bin (tek dosya; biçim aşağıda, oyunda
scripts/npc/lip_sync.gd okur).

Yöntem (zorlamalı hizalama, tools/agiz/hmm.py):
  1. Ses 16 kHz tek kanal; 10 ms adımlı MFCC13 (c0 yerine enerji) + seslilik + Δ öznitelikleri.
  2. Metin → ses dizisi (Türkçe yazıldığı gibi okunur: harf → ses; İngilizce kaba kurallarla, yazım öbeği + sınıf
     yedeği); ses başına sol-sağ HMM (ünlü ve sessizlik 3, ünsüz 2 durum), sözcük/durak aralarında isteğe bağlı
     sessizlik. Modeller (model_<dil>.npz) satırların kendisinde düz başlangıç + Viterbi yeniden kestirimiyle eğitilir.
  3. Viterbi yolu → ses sınırları → vizem anahtar kareleri; ≥ 120 ms sessizlik = dudak kapalı dinlenme.
  4. Uzun m/b/p (> 150 ms; model sesli bir parçayı yutmuş olabilir): kapanma yalnız en sessiz 70 ms'lik pencerede,
     önü ve arkası ORTA (yarı açık; komşu ünlü biçimini taşır).

Vizem sınıfları (VZ): 0 DINLENME, 1 KAPALI (m b p), 2 F (f v), 3 YUVARLAK_O (o ö), 4 YUVARLAK_U (u ü), 5 GENIS_E (e),
6 GENIS_I (i ı), 7 ACIK (a), 8 ORTA (d t n l r k g h), 9 DIS (s z ş ç c j y: dişler yakın, dudak yana).

Kullanım:
  python3 tools/agiz/hizala.py hepsi [--dil tr|en] [--is 4]       # bütün çizelgeler → vizem_<dil>.bin
  python3 tools/agiz/hizala.py tek ANAHTAR [--dil tr]               # bir satır: kareleri yazar
  python3 tools/agiz/hizala.py spektro ANAHTAR... --dil tr --cikti DIZIN [--isaret]
                                                                    # el işaretlemesi için spektrogram resmi
  python3 tools/agiz/hizala.py olc [--el test/hizalama_el.txt]      # doğruluk: el işaretli çekirdekler ↔ araç

İkili biçim (küçük uçlu):
  'VZM1' u32 kayit u32 zarf_ms
  kayit × [u16 anahtar_uzunluk, anahtar (utf-8), u32 kare_ofset, u16 kare_say, u32 zarf_ofset, u16 zarf_say]
  kareler: u16 t (2 ms birim), u8 vizem, u8 genlik (0–255; ünlüde hece şiddeti, ünsüzde 0)
  zarf: u8 (0–255 ↔ satır tepesinin −40 dB'i … tepe; zarf_ms aralıkla)
"""
import csv, json, os, re, struct, subprocess, sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(KOK, "tools"))
import voice_gen as VG  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hmm as HMM  # noqa: E402  (yalnız metin dönüşümleri: clean, segments, tr_caps, tr_rakamsiz, inline)

SR = 16000
HOP = 80                 # 5 ms
WIN = 400                # 25 ms
ADIM = HOP / SR
ZARF_MS = 20
SESSIZ_EN_AZ = 0.12      # sn: bu süreden uzun sessizlik = kapalı dinlenme
KAPALI_UZUN = 0.15       # sn: bundan uzun m/b/p parçası kısaltılır (en sessiz KAPALI_PENCERE kapalı)
KAPALI_PENCERE = 0.07
# Ara çıktı (ikili): oyun verisine tools/agiz/res_yaz.gd çevirir (assets/audio/voice/vizem_<dil>.res, sıkıştırılmış)
GECICI = os.environ.get("AGIZ_GECICI", "/tmp/agiz")

DINLENME, KAPALI, F, YUV_O, YUV_U, GEN_E, GEN_I, ACIK, ORTA, DIS = range(10)
VZ_AD = ["DINLENME", "KAPALI", "F", "YUVARLAK_O", "YUVARLAK_U", "GENIS_E", "GENIS_I", "ACIK", "ORTA", "DIS"]
UNLU_VZ = (YUV_O, YUV_U, GEN_E, GEN_I, ACIK)

# --- Türkçe: harf → (vizem, ünlü mü)
TR_HARF = {
    "a": (ACIK, True), "â": (ACIK, True), "e": (GEN_E, True), "ı": (GEN_I, True), "i": (GEN_I, True), "î": (GEN_I, True),
    "o": (YUV_O, True), "ö": (YUV_O, True), "u": (YUV_U, True), "ü": (YUV_U, True), "û": (YUV_U, True),
    "m": (KAPALI, False), "b": (KAPALI, False), "p": (KAPALI, False),
    "f": (F, False), "v": (F, False),
    "s": (DIS, False), "z": (DIS, False), "ş": (DIS, False), "ç": (DIS, False), "c": (DIS, False), "j": (DIS, False),
    "y": (DIS, False),
    "d": (ORTA, False), "t": (ORTA, False), "n": (ORTA, False), "l": (ORTA, False), "r": (ORTA, False),
    "k": (ORTA, False), "g": (ORTA, False), "h": (ORTA, False), "q": (ORTA, False),
    "w": (YUV_U, False), "x": (ORTA, False),
}


def tr_kucuk(t):
    return t.replace("I", "ı").replace("İ", "i").lower()


def tr_ses(metin):
    """Türkçe metin → [(harf, vizem, ünlü, durak)] ; durak: önündeki sınır (0 hece içi, 1 sözcük, 2 virgül, 3 cümle)"""
    t = tr_kucuk(metin)
    out = []
    durak = 3
    for ch in t:
        if ch in TR_HARF:
            vz, u = TR_HARF[ch]
            if ch == "x":
                out.append(("k", ORTA, False, durak)); durak = 0
                out.append(("s", DIS, False, 0))
                continue
            out.append((ch, vz, u, durak))
            durak = 0
        elif ch == "ğ":
            continue        # yumuşak g: önceki ünlüyü uzatır, ayrı ses değil
        elif ch in ",;:—–-":
            durak = max(durak, 2 if ch != "-" else 1)
        elif ch in ".!?…":
            durak = 3
        elif ch.isspace() or ch in "\"'’“”()":
            durak = max(durak, 1)
    return out


# --- İngilizce: kaba yazım → ses kuralları (tam G2P değil; hece sayısı ve dudak sınıfı için yeterli)
EN_UNLU_GRUP = [
    ("ough", YUV_O), ("augh", ACIK), ("eau", YUV_O),
    ("oo", YUV_U), ("ou", ACIK), ("ow", ACIK), ("ew", YUV_U), ("ue", YUV_U), ("ui", YUV_U),
    ("oa", YUV_O), ("oe", YUV_O), ("oi", YUV_O), ("oy", YUV_O),
    ("ee", GEN_I), ("ea", GEN_I), ("ie", GEN_I), ("ei", GEN_E), ("ey", GEN_E), ("ai", GEN_E), ("ay", GEN_E),
    ("au", ACIK), ("aw", ACIK),
    ("a", ACIK), ("e", GEN_E), ("i", GEN_I), ("o", YUV_O), ("u", ACIK), ("y", GEN_I),
]
EN_UNSUZ = [
    ("tch", DIS), ("sch", DIS), ("th", ORTA), ("sh", DIS), ("ch", DIS), ("ph", F), ("wh", YUV_U), ("gh", None),
    ("ck", ORTA), ("ng", ORTA), ("qu", ORTA), ("dg", DIS), ("kn", ORTA), ("wr", ORTA),
    ("m", KAPALI), ("b", KAPALI), ("p", KAPALI), ("f", F), ("v", F),
    ("s", DIS), ("z", DIS), ("j", DIS), ("x", ORTA),
    ("d", ORTA), ("t", ORTA), ("n", ORTA), ("l", ORTA), ("r", ORTA), ("k", ORTA), ("g", ORTA), ("h", ORTA),
    ("c", ORTA), ("q", ORTA), ("w", YUV_U),
]
# yazımı okunuşuna hiç uymayan sık sözcükler (hece sayısı ve dudak için)
EN_ISTISNA = {"are": "ar", "were": "wer", "one": "wan", "once": "wans", "queue": "kyu", "eye": "ay", "eyes": "ays",
              "people": "peepl", "through": "thru", "though": "tho", "said": "sed", "says": "sez", "does": "duz",
              "come": "cum", "some": "sum", "done": "dun", "gone": "gon", "have": "hav", "give": "giv", "live": "liv",
              "love": "luv", "move": "muv", "lose": "luz", "whose": "huz", "who": "hu", "to": "tu", "do": "du",
              "you": "yu", "your": "yor", "four": "for", "our": "awr", "hour": "awr", "sure": "shur", "would": "wud",
              "could": "cud", "should": "shud", "been": "bin", "every": "evri", "business": "bizness",
              "sir": "sur", "friend": "frend", "friends": "frends", "heart": "hart", "great": "grayt"}
EN_BIR = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
          "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
EN_ON = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]


def en_sayi(n):
    if n < 20:
        return EN_BIR[n]
    if n < 100:
        return EN_ON[n // 10] + ("" if n % 10 == 0 else " " + EN_BIR[n % 10])
    if n < 1000:
        return EN_BIR[n // 100] + " hundred" + ("" if n % 100 == 0 else " " + en_sayi(n % 100))
    if 1100 <= n < 2000 and n % 100 != 0:
        return en_sayi(n // 100) + " " + en_sayi(n % 100)       # 1453 → fourteen fifty-three
    if n < 10 ** 6:
        return en_sayi(n // 1000) + " thousand" + ("" if n % 1000 == 0 else " " + en_sayi(n % 1000))
    return en_sayi(n // 10 ** 6) + " million" + ("" if n % 10 ** 6 == 0 else " " + en_sayi(n % 10 ** 6))


def en_sozcuk(w):
    """Tek sözcük → [(harf, vizem, ünlü)]"""
    w = w.lower()
    w = EN_ISTISNA.get(w, w)
    # -es sonu: önceki ses ıslıklı değilse e okunmaz (ropes, moves; ama boxes, tables)
    if len(w) > 4 and w.endswith("es") and w[-3] not in "szxlcgaeiouy" and not w.endswith(("shes", "ches")):
        w = w[:-2] + "s"
    # sessiz son e (make, time; ama "the", "be", "le" sonu okunur)
    sessiz_e = len(w) > 3 and w.endswith("e") and w[-2] not in "aeiouyl" and re.search(r"[aeiouy]", w[:-2])
    if sessiz_e:
        w = w[:-1]
    if w.endswith("ed") and len(w) > 4 and w[-3] not in "td":
        w = w[:-2] + "d"       # walked → walkd (tek hece)
    out = []
    i = 0
    while i < len(w):
        ch = w[i]
        if ch in "aeiouy" and not (ch == "y" and (i == 0 or (i + 1 < len(w) and w[i + 1] in "aeiou"))):
            for g, vz in EN_UNLU_GRUP:
                if w.startswith(g, i):
                    out.append((g, vz, True))
                    i += len(g)
                    break
            continue
        for g, vz in EN_UNSUZ:
            if w.startswith(g, i):
                if vz is not None:
                    if g == "x":
                        out.append(("k", ORTA, False)); out.append(("s", DIS, False))
                    elif g == "c" and i + 1 < len(w) and w[i + 1] in "eiy":
                        out.append(("c", DIS, False))
                    elif g == "qu":
                        out.append(("k", ORTA, False)); out.append(("w", YUV_U, False))
                    else:
                        out.append((g, vz, False))
                i += len(g)
                break
        else:
            if ch == "y":
                out.append(("y", DIS, False))
            i += 1
    if not any(u for _, _, u in out) and out:
        out.append(("ə", GEN_E, True))       # kısaltma vb.: en az bir hece
    return out


def en_ses(metin):
    t = re.sub(r"\d+", lambda m: " " + en_sayi(int(m.group(0))) + " ", metin)
    t = t.replace("&", " and ").replace("%", " percent")
    out = []
    durak = 3
    for tok in re.findall(r"[A-Za-z]+(?:'[a-z]+)?|[,;:—–]|[.!?…]+|\s+|.", t):
        if re.match(r"[A-Za-z]", tok):
            if tok.isupper() and 1 < len(tok) <= 4 and tok not in ("I", "OK"):
                sesler = []
                for harf in tok:      # kısaltma: harf harf
                    sesler += en_sozcuk({"A": "ay", "E": "ee", "I": "eye", "O": "oh", "U": "you", "Y": "why",
                                         "W": "dubble you", "H": "aitch"}.get(harf, harf.lower() + "ee"))
            else:
                sesler = en_sozcuk(tok.replace("'", ""))
            for j, (h, vz, u) in enumerate(sesler):
                out.append((h, vz, u, durak if j == 0 else 0))
                durak = 0
            durak = 1
        elif tok in ",;:—–":
            durak = max(durak, 2)
        elif tok[0] in ".!?…":
            durak = 3
    return out


# --- okunan metin
_HARITA = None
_INLINE = None


def harita():
    global _HARITA
    if _HARITA is None:
        _HARITA = {r["anahtar"]: r for r in csv.DictReader(open(os.path.join(KOK, "docs/voice/VOICE_MAP.csv"), encoding="utf-8"))}
    return _HARITA


def okunan(anahtar, dil):
    """voice_gen.speak'in sese gönderdiği metin (ton etiketsiz). Haritada yoksa strings.csv."""
    r = harita().get(anahtar)
    if r is None:
        return None
    alan = "tr" if dil == "tr" else "en"
    il = VG.inline_text(anahtar, dil)
    if il and VG.inline_norm(il) != VG.inline_norm(r[alan]):
        il = ""
    if il:
        parcalar = [re.sub(r"\[[^\]]*\]", " ", il)]
    else:
        parcalar = [t for _, t in VG.segments(r[alan], r["konusmaci"]) if re.search(r"\w", t)]
    if dil == "tr":
        parcalar = [VG.tr_rakamsiz(VG.tr_caps(p)) for p in parcalar]
        # tek başına büyük ünsüz harf adıyla okunur ("T ile mi" → "te ile mi"; tr_caps yalnız ekli/çok harfliyi çevirir)
        parcalar = [re.sub(r"(?<![\w'’])([BCÇDFGHJKLMNPRSŞTVYZ])(?![\w'’])",
                           lambda m: VG.TR_LETTER.get(m.group(1), m.group(1)), p) for p in parcalar]
    return " . ".join(parcalar)


# --- ses
def ses_oku(yol):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", yol, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                       capture_output=True, check=True).stdout
    return np.frombuffer(b, dtype=np.float32).copy()


def ozellik(x):
    n = max(1, 1 + (len(x) - WIN) // HOP) if len(x) >= WIN else 1
    if len(x) < WIN:
        x = np.pad(x, (0, WIN - len(x)))
    idx = np.arange(WIN)[None, :] + HOP * np.arange(n)[:, None]
    fr = x[idx] * np.hanning(WIN)[None, :].astype(np.float32)
    S = np.abs(np.fft.rfft(fr, n=512, axis=1)) ** 2
    f = np.fft.rfftfreq(512, 1.0 / SR)
    def band(a, b):
        return 10 * np.log10(S[:, (f >= a) & (f < b)].sum(axis=1) + 1e-10)
    tum = band(80, 7800)
    unl = band(300, 2500)
    sur = band(3500, 7800)
    dus = band(80, 300)
    return tum, unl, sur, dus


def yumusat(a, k):
    if k <= 1:
        return a
    w = np.hanning(k + 2)[1:-1]
    w /= w.sum()
    return np.convolve(np.pad(a, (k // 2, k - 1 - k // 2), mode="edge"), w, mode="valid")



# --- hizalama (tools/agiz/hmm.py: zorlamalı hizalayıcı)
MODEL_YOL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "model_%s.npz")
_MODEL = {}


def model(dil):
    if dil not in _MODEL:
        _MODEL[dil] = HMM.Model.yukle(MODEL_YOL % dil)
    return _MODEL[dil]


def hizala_satir(x, sesler, dil, mdl=None):
    """→ (çekirdek_sn[] (ünlü başına, None olabilir), vizem kareleri [(t, vz, genlik)], zarf u8[], tanı)"""
    F, e = HMM.ozellik(x)
    T = len(e)
    if not sesler or not any(s[2] for s in sesler):
        return [], [(0.0, DINLENME, 0)], _zarf(e), dict(sure=T * HMM.ADIM)
    durum = HMM.dizi(sesler, dil)
    seg, skor = HMM.hizala(mdl or model(dil), F, durum)
    return _sonuc(seg, durum, sesler, e, T, skor)


def _zarf(e):
    k = max(1, int(round(ZARF_MS / 1000 / HMM.ADIM)))
    return [int(np.clip((float(np.max(e[i:i + k])) + 40.0) / 40.0, 0, 1) * 255 + 0.5) for i in range(0, len(e), k)]


def _sonuc(seg, durum, sesler, e, T, skor):
    A = HMM.ADIM
    o = HMM.WIN / 2 / HMM.SR          # kare merkezi
    cek = [None] * len(sesler)
    harf = []
    kar = []
    for d, (birim, isteg, si) in enumerate(durum):
        if d not in seg:
            continue
        a, b = seg[d]
        if birim == HMM.SIL:
            if (b - a) * A >= SESSIZ_EN_AZ:
                kar.append((a * A + o, DINLENME, 0))
            continue
        h, vz, u, _ = sesler[si]
        if vz == KAPALI and (b - a) * A > KAPALI_UZUN:
            # uzun kapanma: dudak yalnız en sessiz pencerede birleşik; sesli kalan kısım yarı açık
            k = max(1, int(round(KAPALI_PENCERE / A)))
            en = [float(np.mean(e[j:j + k])) for j in range(a, b - k + 1)]
            j = a + int(np.argmin(en))
            if j > a:
                kar.append((a * A + o, ORTA, 0))
            harf.append((j * A + o, (j + k) * A + o, h))
            kar.append((j * A + o, KAPALI, 0))
            if j + k < b:
                kar.append(((j + k) * A + o, ORTA, 0))
            continue
        harf.append((a * A + o, b * A + o, h))
        if u:
            cek[si] = (a + b) / 2 * A + o
            g = float(np.max(e[a:b])) if b > a else -30.0
            kar.append((a * A + o, vz, int(np.clip((g + 24.0) / 24.0, 0.15, 1.0) * 255)))
        else:
            kar.append((a * A + o, vz, 0))
    # satır sonu: son sesten sonra dinlenme
    son = max((seg[d][1] for d, s in enumerate(durum) if d in seg and s[0] != HMM.SIL), default=T)
    if not kar or kar[-1][1] != DINLENME:
        kar.append((son * A + o, DINLENME, 0))
    unlu = [c for c, s in zip(cek, sesler) if s[2]]
    return unlu, kar, _zarf(e), dict(sure=T * A, skor=skor, harf=harf)


def egit(dil, n=1500, tur=8, isci=4, tohum=7):
    """Düz başlangıç + Viterbi yeniden kestirim; el işaretli doğruluk satırları eğitime girmez"""
    import random
    an = [a for a in anahtarlar(dil) if okunan(a, dil) is not None]
    disla = set()
    liste = os.path.join(KOK, "docs/_kanit_agiz33/test/hizalama_liste.txt")
    if os.path.exists(liste):
        disla = {l.split()[1] for l in open(liste, encoding="utf-8") if l.strip() and not l.startswith("#")}
    an = [a for a in an if a not in disla]
    random.Random(tohum).shuffle(an)
    an = an[:n]
    with ProcessPoolExecutor(isci) as ex:
        hazir = [r for r in ex.map(_egit_hazir, [(a, dil) for a in an], chunksize=8) if r is not None]
    mdl = HMM.yeniden_kestir([(F, HMM.duz_baslangic(e, durum)) for F, e, durum in hazir])
    for t in range(tur):
        top = 0.0
        yeni = []
        for F, e, durum in hazir:
            _, aseg, sk = HMM.viterbi(mdl, F, durum)
            top += sk / max(len(F), 1)
            yeni.append((F, aseg))
        mdl = HMM.yeniden_kestir(yeni)
        print("  eğitim %s tur %d: ortalama kare olabilirliği %.2f (%d satır, %d durum)" % (dil, t + 1, top / len(hazir),
              len(hazir), len(mdl.mu)), flush=True)
    mdl.kaydet(MODEL_YOL % dil)
    _MODEL[dil] = mdl
    return mdl


def _egit_hazir(a):
    anahtar, dil = a
    try:
        m, s = sesler_of(anahtar, dil)
        if not s or not any(x[2] for x in s):
            return None
        F, e = HMM.ozellik(ses_oku(ses_yolu(anahtar, dil)))
        return F, e, HMM.dizi(s, dil)
    except Exception:   # noqa: BLE001
        return None

# --- toplu
def ses_yolu(anahtar, dil):
    return os.path.join(KOK, "assets/audio/voice", dil, anahtar + ".mp3")


def sesler_of(anahtar, dil):
    m = okunan(anahtar, dil)
    if m is None:
        return None, None
    return m, (tr_ses(m) if dil == "tr" else en_ses(m))


def tek(anahtar, dil):
    m, s = sesler_of(anahtar, dil)
    x = ses_oku(ses_yolu(anahtar, dil))
    if s is None:
        s = []
    cek, kar, zarf, tani = hizala_satir(x, s, dil)
    return dict(anahtar=anahtar, metin=m, sesler=s, cekirdek=cek,
                kareler=kar, zarf=zarf, tani=tani, x=x)


def _is(a):
    anahtar, dil = a
    try:
        r = tek(anahtar, dil)
        return anahtar, r["kareler"], r["zarf"], r["tani"], ""
    except Exception as e:   # noqa: BLE001
        return anahtar, [], [], {}, repr(e)


def anahtarlar(dil):
    d = os.path.join(KOK, "assets/audio/voice", dil)
    return sorted(f[:-4] for f in os.listdir(d) if f.endswith(".mp3"))


def ikili_yaz(yol, kayitlar):
    """kayitlar: [(anahtar, kareler, zarf)]"""
    ind = bytearray()
    veri = bytearray()
    kayit = []
    for an, kar, zarf in kayitlar:
        kb = len(veri)
        for t, vz, g in kar:
            veri += struct.pack("<HBB", min(65535, int(round(t * 500))), vz, g)
        zb = len(veri)
        veri += bytes(zarf)
        kayit.append((an, kb, len(kar), zb, len(zarf)))
    for an, kb, kn, zb, zn in kayit:
        ab = an.encode("utf-8")
        ind += struct.pack("<H", len(ab)) + ab + struct.pack("<IHIH", kb, kn, zb, zn)
    bas = b"VZM1" + struct.pack("<II", len(kayit), ZARF_MS)
    # ofsetler veri bölümünün başından
    open(yol, "wb").write(bas + struct.pack("<I", len(ind)) + bytes(ind) + bytes(veri))


def hepsi(dil, isci):
    an = anahtarlar(dil)
    out = []
    hata = []
    say = {}
    with ProcessPoolExecutor(isci) as ex:
        for i, (a, kar, zarf, tani, e) in enumerate(ex.map(_is, [(k, dil) for k in an], chunksize=16)):
            if e:
                hata.append((a, e))
            if kar:
                out.append((a, kar, zarf))
                for _, vz, _ in kar:
                    say[vz] = say.get(vz, 0) + 1
            if i % 500 == 0:
                print("  %s %d/%d" % (dil, i, len(an)), flush=True)
    os.makedirs(GECICI, exist_ok=True)
    yol = os.path.join(GECICI, "vizem_%s.bin" % dil)
    ikili_yaz(yol, out)
    print("VIZEM dil=%s kayit=%d hata=%d bayt=%d" % (dil, len(out), len(hata), os.path.getsize(yol)))
    print("  sınıf sayısı:", {VZ_AD[k]: v for k, v in sorted(say.items())})
    for a, e in hata[:20]:
        print("  HATA", a, e)
    return out


def ikili_oku(yol):
    b = open(yol, "rb").read()
    assert b[:4] == b"VZM1"
    n, zms = struct.unpack("<II", b[4:12])
    il = struct.unpack("<I", b[12:16])[0]
    p = 16
    d0 = 16 + il
    out = {}
    for _ in range(n):
        al = struct.unpack("<H", b[p:p + 2])[0]; p += 2
        an = b[p:p + al].decode("utf-8"); p += al
        kb, kn, zb, zn = struct.unpack("<IHIH", b[p:p + 12]); p += 12
        kar = [struct.unpack("<HBB", b[d0 + kb + 4 * i:d0 + kb + 4 * i + 4]) for i in range(kn)]
        out[an] = ([(t / 500.0, vz, g) for t, vz, g in kar], list(b[d0 + zb:d0 + zb + zn]))
    return out, zms


# --- spektrogram (el işaretlemesi)
def spektro(anahtar, dil, cikti, isaret=False):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    r = tek(anahtar, dil)
    x = r["x"]
    sure = len(x) / SR
    gen = max(8.0, sure * 5.0)
    fig, ax = plt.subplots(2, 1, figsize=(gen, 6.5), gridspec_kw=dict(height_ratios=[3, 1.2]), sharex=True)
    ax[0].specgram(x, NFFT=256, Fs=SR, noverlap=224, cmap="magma", vmin=-120)
    ax[0].set_ylim(0, 6000)
    tum, unl, sur, dus = ozellik(x)
    tt = np.arange(len(tum)) * ADIM + WIN / 2 / SR
    ax[1].plot(tt, tum, color="k", lw=0.8)
    ax[1].plot(tt, unl, color="tab:blue", lw=0.8)
    for a in ax:
        a.set_xticks(np.arange(0, sure + 0.01, 0.1), minor=True)
        a.set_xticks(np.arange(0, sure + 0.01, 0.5))
        a.grid(True, which="minor", axis="x", color="w" if a is ax[0] else "0.8", lw=0.3, alpha=0.5)
        a.grid(True, which="major", axis="x", color="c", lw=0.8)
    if isaret:
        for c in r["cekirdek"]:
            if c is not None:
                for a in ax:
                    a.axvline(c, color="lime", lw=1)
    ax[0].set_title("%s [%s] %.2fs  |  %s" % (anahtar, dil, sure, r["metin"]), fontsize=10, loc="left")
    ax[1].set_xlabel("sn (ince çizgi 0,1 sn)")
    fig.tight_layout()
    os.makedirs(cikti, exist_ok=True)
    fig.savefig(os.path.join(cikti, "%s_%s.png" % (dil, anahtar)), dpi=70)
    plt.close(fig)
    unlu = [s[0] for s in r["sesler"] if s[2]]
    return r, unlu


# --- doğruluk
def el_oku(yol):
    """test/hizalama_el.txt: 'dil ANAHTAR t1 t2 ...' (sn; ünlü sırasıyla, '-' = işaretlenemedi); # yorum"""
    out = []
    for sat in open(yol, encoding="utf-8"):
        sat = sat.split("#")[0].strip()
        if not sat:
            continue
        p = sat.split()
        out.append((p[0], p[1], [None if v == "-" else float(v) for v in p[2:]]))
    return out


def olc(el_yol):
    sap = []
    kapali = [0, 0]
    satirlar = []
    for dil, an, el in el_oku(el_yol):
        r = tek(an, dil)
        arac = r["cekirdek"]
        if len(arac) != len(el):
            satirlar.append("%s %s: hece sayısı uyuşmuyor el=%d araç=%d" % (dil, an, len(el), len(arac)))
        ss = []
        for a, e in zip(arac, el):
            if a is None or e is None:
                continue
            ss.append(abs(a - e) * 1000)
        sap += ss
        if ss:
            satirlar.append("%s %-28s hece=%2d ortanca=%5.1f ms en_cok=%5.1f ms" % (dil, an, len(el), float(np.median(ss)), max(ss)))
        # m/b/p: komşu ünlü çekirdeklerinin el işaretine göre ünsüzün bulunduğu aralıkta ağız kapalı mı (±50 ms)
        kar = r["kareler"]
        ses = r["sesler"]
        ui = [i for i, s in enumerate(ses) if s[2]]
        for k, s in enumerate(ses):
            if s[1] != KAPALI or s[2]:
                continue
            onceki = max([h for h, i in enumerate(ui) if i < k], default=None)
            sonraki = min([h for h, i in enumerate(ui) if i > k], default=None)
            if onceki is None or sonraki is None or el[onceki] is None or el[sonraki] is None:
                continue
            # el işaretine göre ünsüzün beklenen penceresi: iki çekirdeğin arası
            ta, tb = el[onceki], el[sonraki]
            kapandi = any(vz == KAPALI and ta - 0.05 <= t <= tb + 0.05 for t, vz, _ in kar)
            kapali[0] += 1
            kapali[1] += int(kapandi)
    sap = np.array(sap)
    print("\n".join(satirlar))
    print("HIZALAMA hece=%d ortanca=%.1f ms p90=%.1f ms le40=%.1f%% le80=%.1f%% kapali_mbp=%d/%d (%.1f%%)" % (
        len(sap), np.median(sap), np.percentile(sap, 90), 100 * np.mean(sap <= 40), 100 * np.mean(sap <= 80),
        kapali[1], kapali[0], 100.0 * kapali[1] / max(kapali[0], 1)))
    return sap


def main(argv):
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("is_", choices=["hepsi", "tek", "spektro", "olc", "egit"])
    ap.add_argument("anahtar", nargs="*")
    ap.add_argument("--dil", default="tr")
    ap.add_argument("--is", dest="isci", type=int, default=4)
    ap.add_argument("--cikti", default="/tmp/agiz_spektro")
    ap.add_argument("--isaret", action="store_true")
    ap.add_argument("--el", default=os.path.join(KOK, "docs/_kanit_agiz33/test/hizalama_el.txt"))
    a = ap.parse_args(argv)
    if a.is_ == "hepsi":
        for d in (a.dil.split(",") if a.dil else ["tr", "en"]):
            hepsi(d, a.isci)
    elif a.is_ == "tek":
        for an in a.anahtar:
            r = tek(an, a.dil)
            print(an, r["metin"], r["tani"])
            print("  çekirdek:", " ".join("%.3f" % c if c is not None else "-" for c in r["cekirdek"]))
            print("  kareler:", " ".join("%.2f:%s" % (t, VZ_AD[v][:3]) for t, v, g in r["kareler"]))
    elif a.is_ == "spektro":
        for an in a.anahtar:
            r, unlu = spektro(an, a.dil, a.cikti, a.isaret)
            print(an, len(unlu), "".join(unlu))
    elif a.is_ == "olc":
        olc(a.el)
    elif a.is_ == "egit":
        for d in a.dil.split(","):
            egit(d, isci=a.isci)


if __name__ == "__main__":
    main(sys.argv[1:])
