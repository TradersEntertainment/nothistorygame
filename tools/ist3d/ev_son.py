# ev_son.py — P4 evlerinin yerleştirme sonrası düzeltmeleri (P6; ara 12 kör turunda iki eleştirmenin de yazdıkları). P4 kendi parçasında aynısını yapınca ilgili satır kalkar.
import numpy as np
from tas_dil import tasci

SIL = (("ev31_03", (-4.48, 1.688, -27.158), .13, (1, 7)),                               # duvara çizilmiş daire-artı: "anlamsız işaret"
       ("ev31_11_12", (6.27, 2.455, -25.55), .98, (15, 21)))                            # boş duvarda tek başına duran kiriş parçası ve çivileri


def uygula(a, ad):
    O = a["O"].astype(int); k = O & 31; pal = (O >> 5) & 127; P = a["P"].copy(); C = a["C"].copy(); I = np.asarray(a["I"]).reshape(-1, 3)
    O = np.where((k == 15) & (pal == 46), O & ~0xFE0, O)                                    # mavi boyalı kiriş gölgede "mavi-gri düz tahta" okunuyordu: ham ahşap
    m = (k == 7) & (pal == 5); O = np.where(m, (O & ~0xFFF) | 11 | (28 << 5), O)            # iç duvar harç dokusundaydı: "benekli, pas mı duvar mı"; kaba sıva
    C[m, 2] = np.minimum(C[m, 2], 90)
    m = (k == 10) & (pal == 18); O = np.where(m, (O & ~0xFFF) | 11 | (28 << 5), O); C[m, 2] = np.minimum(C[m, 2], 100)   # kapı üstü ve pencere ardı levhası kurumla bordo okunuyordu (ara 12a): nötr koyu
    C[m, 0] = np.minimum(C[m, 0], 34); C[m, 1] = np.minimum(C[m, 1], 40)
    if ad.startswith("ev31_09_10"):                                                    # yere düşmüş kanadın kömür ucu kamera 6'nın köşesinde tanımsız siyah parçaydı
        c = tasci(a, np.ones(len(P), bool)); s = c >= 0; n = c.max() + 1; lo = np.full((n, 3), 9e9); hi = -lo; np.minimum.at(lo, c[s], P[s]); np.maximum.at(hi, c[s], P[s])
        g = (lo[:, 0] > 2.2) & (hi[:, 0] < 4.47) & (hi[:, 1] < .30) & (lo[:, 2] > -9.0) & (hi[:, 2] < -7.5); m = s & g[np.maximum(c, 0)]; P[m, 2] -= .62
        print("  ev", ad, "düşmüş kanat: %d parça" % g.sum())
    at = np.zeros(len(I), bool)
    for e, q, r, kt in SIL:
        if ad.startswith(e):
            c = tasci(a, np.isin(k, kt)); s = c >= 0; n = max(c.max() + 1, 1); lo = np.full((n, 3), 9e9); hi = -lo; np.minimum.at(lo, c[s], P[s]); np.maximum.at(hi, c[s], P[s])
            g = (hi[:, 0] > -9e8) & (np.maximum(np.abs(lo - q), np.abs(hi - q)).max(1) < r) & ((hi - lo).max(1) > 0); at |= (g[np.maximum(c, 0)] & s)[I].all(1)
            print("  ev", ad, "silinen", g.sum(), "parça", at.sum(), "üçgen")
    if at.any():
        t, y = np.unique(I[~at], return_inverse=True); a = {q: (a[q][t] if a.get(q) is not None else None) for q in ("P", "N", "UV", "UV2", "C", "O")}
        return {**a, "P": P[t], "C": C[t], "O": O[t].astype(a["O"].dtype), "I": y.reshape(-1, 3).astype("<i4")}
    return {**a, "P": P, "C": C, "O": O.astype(a["O"].dtype)}


def harc(a):
    """derz.py'den sonra: dökük sıvanın ardındaki harcın tonu 41, kiri 134–212 idi, gölgede simsiyah çukur. Ton 116'ya açılınca harcın kırmızı-gri tanesi "granit" okundu
    (tur U, iki gözde −0,5): tanesiz kaba sıva katmanı, sıcak orta kahve (harç paletiyle güneşte lavanta beyazı çıkıyordu)"""
    O = a["O"].astype(int); m = ((O & 31) == 7) & (((O >> 5) & 127) == 53) & (a["C"][:, 3] < 70); C = a["C"].copy(); C[m, 3] = 92; C[m, 2] = np.clip(C[m, 2], 60, 96)
    return {**a, "C": C, "O": np.where(m, (O & ~0xFFF) | 11 | (62 << 5), O).astype(a["O"].dtype)}
