#!/usr/bin/env python3
"""HIZ 44 eşdeğerlik: hiz.gd mod=dok ile yazılmış iki kaydı kare kare, kişi kişi, kemik kemik karşılaştırır.
Kullanım: python3 tests/_hiz44/kiyas.py eski.bin yeni.bin [--mm 0.2] [--derece 0.05]
Çıktı: en büyük konum farkı (mm), en büyük dönüş farkı (derece), nerede; bit bit aynı kare sayısı. Sınır aşılırsa çıkış 1."""
import sys
import numpy as np

def oku(yol):
    b = np.fromfile(yol, dtype=np.uint8); o = 0; kl = []
    u = b.view(np.uint32) if len(b) % 4 == 0 else b[:len(b) // 4 * 4].view(np.uint32)
    n = len(u); i = 0
    while i < n:
        assert u[i] == 0x4B415245, i
        f, ps = int(u[i + 1]), int(u[i + 2]); i += 3; k = []
        for _ in range(ps):
            bl = []
            for ek in (12, 12, 1):
                m = int(u[i]); i += 1
                bl.append(u[i:i + m * ek]); i += m * ek
            k.append(bl)
        kl.append((f, k))
    return kl

def fark(a, b):
    """iki 12'li dizi (float32 biti) → (mm, derece)"""
    A = a.view(np.float32).reshape(-1, 12).astype(np.float64); B = b.view(np.float32).reshape(-1, 12).astype(np.float64)
    d = np.linalg.norm(A[:, 9:] - B[:, 9:], axis=1) * 1000.0
    def dik(M):
        X = M[:, :9].reshape(-1, 3, 3); n = np.linalg.norm(X, axis=2, keepdims=True); return X / np.maximum(n, 1e-9)
    # Açı: iki dönmenin farkının Frobenius boyu 2*sqrt(2)*sin(aci/2) (küçük açıda acos'tan sağlam)
    fr = np.linalg.norm((dik(A) - dik(B)).reshape(-1, 9), axis=1)
    ac = np.degrees(2.0 * np.arcsin(np.clip(fr / (2.0 * np.sqrt(2.0)), 0.0, 1.0)))
    return d, ac

def main():
    ar = [x for x in sys.argv[1:] if not x.startswith("--")]
    def deger(ad, v): return float(sys.argv[sys.argv.index(ad) + 1]) if ad in sys.argv else v
    mm, dr = deger("--mm", 0.2), deger("--derece", 0.05)
    ar = [x for x in ar if not x.replace(".", "").isdigit()]
    A, B = oku(ar[0]), oku(ar[1]); hata = 0
    if len(A) != len(B):
        print("KIYAS kare sayısı farklı", len(A), len(B)); hata = 1
    emm = eac = eyz = 0.0; ymm = yac = ""; ayni = 0; kisi_en = {}; ilk = None; topl = 0
    for (f, ka), (g, kb) in zip(A, B):
        esit = True
        for p, (x, y) in enumerate(zip(ka, kb)):
            for t in range(3):
                if len(x[t]) != len(y[t]):
                    print("KIYAS boy farklı kare=%d kişi=%d tür=%d %d/%d" % (f, p, t, len(x[t]), len(y[t]))); hata = 1; esit = False; continue
                topl += 1
                if np.array_equal(x[t], y[t]):
                    continue
                esit = False
                if ilk is None: ilk = (f, p, t)
                if t == 2:
                    eyz = max(eyz, float(np.abs(x[t].view(np.float32) - y[t].view(np.float32)).max())); continue
                d, a = fark(x[t], y[t])
                if not (np.isfinite(d).all() and np.isfinite(a).all()): hata = 1; print("KIYAS nan", f, p, t)
                i, j = int(np.argmax(d)), int(np.argmax(a))
                if d[i] > emm: emm, ymm = float(d[i]), "kare=%d kişi=%d %s=%d" % (f, p, ("kemik", "eşya")[t], i)
                if a[j] > eac: eac, yac = float(a[j]), "kare=%d kişi=%d %s=%d" % (f, p, ("kemik", "eşya")[t], j)
                q = kisi_en.setdefault(p, [0.0, 0.0]); q[0] = max(q[0], float(d[i])); q[1] = max(q[1], float(a[j]))
        ayni += esit
    if emm > mm or eac > dr or eyz > 0.002: hata = 1
    print("KIYAS %s kare=%d bit_aynı=%d en_konum=%.5f mm (%s) en_dönüş=%.5f° (%s) yüz=%.5f ilk_fark=%s" % ("HATA" if hata else "PASS",
        len(A), ayni, emm, ymm, eac, yac, eyz, ilk))
    if hata:
        for p, q in sorted(kisi_en.items(), key=lambda e: -e[1][0])[:8]:
            print("  kişi %d: %.3f mm %.3f°" % (p, q[0], q[1]))
    sys.exit(hata)
main()
