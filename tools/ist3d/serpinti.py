# serpinti.py — yerde boş kalan köşelere P5'in hazır döküntüsü (P6; ara 9 kör turu): ev ile kule arasındaki toprak köşe (kamera 2, 6) ve kuledibi geçidi (kamera 3)
# "bitmemiş, çıplak düzlem" okunuyordu. Yeni ağ çizilmez; parça ve toprak yüzü P5'in, burada yalnız yer, dönüş ve boy var. Çarpışması olmayan alçak parça (≤ 35 cm).
import numpy as np

# ad, x, z, dönüş (°), boy, gömme (m). Kot yer yüzünden okunur
YER = [("esya_ot_a", 5.50, -5.32, 0, 1.3, .0), ("esya_ot_b", 6.24, -5.30, 50, 1.2, .0),      # yığının kendisi: moloz.py
       ("esya_tas_d", 4.86, -4.62, 70, .62, .02), ("esya_tas_a", 4.62, -4.92, 30, 1.3, .02), ("esya_tas_b", 4.98, -5.13, 100, 1.2, .02),
       ("esya_ot_b", 4.72, -4.50, 0, 1.3, .0), ("esya_ot_b", 5.05, -4.42, 160, 1.1, .0), ("esya_tas_c", 4.50, -4.62, 10, 1.3, .015), ("esya_kirinti_a", 5.0, -4.88, 35, .8, .0),
       ("esya_ot_a", 4.60, -5.22, 40, 1.2, .0),
       # kuledibi geçidi
       ("esya_tas_d", 6.62, -4.60, 12, .95, .03), ("esya_tas_a", 6.95, -5.18, 60, 1.35, .02), ("esya_tas_c", 6.72, -5.02, 200, 1.5, .015), ("esya_tas_b", 7.25, -4.52, 130, 1.3, .02),
       ("esya_ot_b", 6.90, -4.44, 90, 1.5, .0), ("esya_ot_b", 7.55, -5.27, 200, 1.4, .0), ("esya_ot_a", 7.95, -4.42, 30, 1.4, .0), ("esya_kirinti_b", 7.30, -4.86, 75, .9, .0),
       ("esya_tas_e", 8.35, -5.22, 4, .7, .02), ("esya_tas_a", 8.60, -4.58, 200, 1.2, .02), ("esya_tas_c", 8.15, -4.95, 0, 1.4, .015), ("esya_ot_e", 8.95, -5.28, 0, 1.3, .0),
       ("esya_tahta_a", 7.75, -4.86, 62, .8, .0), ("esya_kirinti_a", 9.15, -4.75, 10, .9, .0), ("esya_ot_b", 9.45, -4.42, 10, 1.4, .0), ("esya_tas_b", 9.7, -5.1, 60, 1.4, .02),
       # batı köşesi (aynı boşluk, karşı yan)
       ("enkaz_kucuk14_a", -5.30, -4.80, 188, .70, .03), ("esya_tas_a", -4.72, -4.75, 80, 1.3, .02), ("esya_tas_e", -4.95, -4.52, 10, .6, .02), ("esya_ot_a", -4.68, -5.05, 0, 1.3, .0), ("esya_ot_b", -4.55, -4.45, 0, 1.2, .0),
       # ayıklayıcının önündeki moloz (ist3d_halk.gd)
       ("enkaz_kucuk14_b", -2.95, -13.95, 40, .85, .02), ("esya_kirinti_b", -2.30, -14.15, 10, .9, .0)]
# yağmurun kaldırım kenarına, duvar dibine topladığı tek tük taş ve ot: çakıl kuşağının seyrek kaldığı yer
EGIM = .30                                                                             # parça yamaca yatar, en çok bu eğim


def yuzey(L):
    """yer ağlarının yukarı bakan yüzünde (x, z) → kot, normal"""
    T, K = [], []
    for a in L:
        P = a["P"].astype(float)[a["I"]]; n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12); k = a["O"].astype(int)[a["I"][:, 0]] & 31
        m = (np.abs(n[:, 1]) > .5) & np.isin(k, (8, 9, 18, 19)); T.append(P[m]); K.append(n[m] * np.sign(n[m][:, 1:2]))
    T, K = np.concatenate(T), np.concatenate(K); A, B, C = T[:, 0], T[:, 1], T[:, 2]
    d = (B[:, 0] - A[:, 0]) * (C[:, 2] - A[:, 2]) - (C[:, 0] - A[:, 0]) * (B[:, 2] - A[:, 2]); d = np.where(np.abs(d) < 1e-9, 1e-9, d)

    def sor(x, z):
        u = ((x - A[:, 0]) * (C[:, 2] - A[:, 2]) - (C[:, 0] - A[:, 0]) * (z - A[:, 2])) / d; v = ((B[:, 0] - A[:, 0]) * (z - A[:, 2]) - (x - A[:, 0]) * (B[:, 2] - A[:, 2])) / d
        i = np.where((u >= -1e-4) & (v >= -1e-4) & (u + v <= 1.0001))[0]
        if not len(i):
            return None
        y = A[i, 1] + u[i] * (B[i, 1] - A[i, 1]) + v[i] * (C[i, 1] - A[i, 1]); j = y.argmax()
        return float(y[j]), K[i[j]]
    return sor


def yerlestir(PARCA, _ag, ag, tasi, sor, mal):
    """→ (dizim kaydı, orta) listesi. Parça kendi eğimiyle yatar: ağın bir kopyası yamaca döndürülür, adı p6_s_NN"""
    E = []
    for no, (ad, x, z, don, boy, gom) in enumerate(YER):
        s = sor(x, z)
        if s is None:
            print("UYARI serpinti: altında yer yok", ad, x, z); continue
        y, n = s
        R = 0.5 * boy * (1.0 if ad.startswith("enkaz") else .4); L = [sor(x + dx * R, z + dz * R) for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1))]      # yamaç: parçanın kendi boyunda dört komşu
        eg = [0., 0.]
        for i in (0, 1):
            a_, b_ = L[2 * i], L[2 * i + 1]
            if a_ and b_:
                eg[i] = float(np.clip((a_[0] - b_[0]) / (2 * R), -EGIM, EGIM))
        yeni = "p6_s_%02d" % no; kad = {}
        for k in ("k0", "k1"):
            a = ag(ad, k)
            if a is None:
                continue
            O = a["O"].astype(int); sic = np.isin(O & 31, (0, 1, 2, 3)) & (((O >> 5) & 127) == 0); a = {**a, "O": np.where(sic, O | (52 << 5), O).astype("<f4")}      # gölgede soğuk gri kalıyordu: şehrin orta taş tonu
            b = tasi(a, [0, 0, 0], don, [boy] * 3, .5); P = b["P"].astype(float); P[:, 1] += eg[0] * P[:, 0] + eg[1] * P[:, 2]
            N = b["N"].astype(float); N[:, 0] -= eg[0] * N[:, 1]; N[:, 2] -= eg[1] * N[:, 1]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
            _ag[yeni, k] = {**b, "P": P.astype("<f4"), "N": N.astype("<f4")}; kad[k] = {"dosya": yeni + "_" + k, "ucgen": len(b["I"])}
        PARCA[yeni] = {"ad": yeni, "paket": "p6", "dizin": "", "malzeme": mal(ad), "kademe": kad}
        E.append(({"ad": yeni, "yer": [x, y - gom, z], "donus_y": 0, "olcek": [1, 1, 1], "ton": .5}, np.array([x, y, z])))
    print("  serpinti", len(E), "parça", sum(_ag[o["ad"], "k0" if ("k0" in PARCA[o["ad"]]["kademe"]) else "k1"]["I"].shape[0] for o, _ in E), "üçgen")
    return E
