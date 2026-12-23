# uv_onar.py — uzamış doku onarımı (P6; ara 12 kör turu: taş kenarında "yırtık", sıva kırığında "şerit şerit doku", geçit duvarında "dikine uzamış taş").
# Ekiplerin parçalarında dar yan yüzler ve eğri yüzler komşu yüzün UV'siyle bırakılmış: doku bir yönde iki kattan çok uzuyor. Yalnız o üçgenlerin UV'si, kendi sık yönünün
# (katmanın o ağdaki ortancasına yakın tutulmuş) sıklığıyla, baktığı eksenden düz izdüşümle yeniden yazılır (köşe ayrılır; konum, normal, renk, sarım aynı). Damarı yönlü (ahşap, bez, hasır, ot) ve uzak sayfalı katmana dokunulmaz.
import numpy as np

KAT = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 16, 18, 19, 21)


def onar(a, ad="", oran=.45):
    P = a["P"].astype(float); I = np.asarray(a["I"]).reshape(-1, 3); k = (a["O"].astype(int) & 31)[I[:, 0]]; U = a["UV"].astype(float)
    e1, e2 = P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]]; n = np.cross(e1, e2); al = np.linalg.norm(n, axis=1) / 2; ok = al > 1e-7
    x = e1 / np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-9); y = np.cross(n / np.maximum(2 * al[:, None], 1e-12), x)
    M = np.stack([np.stack([(e1 * x).sum(1), (e2 * x).sum(1)], -1), np.stack([(e1 * y).sum(1), (e2 * y).sum(1)], -1)], 1); M[~ok] = np.eye(2)
    s = np.linalg.svd(np.stack([U[I[:, 1]] - U[I[:, 0]], U[I[:, 2]] - U[I[:, 0]]], -1) @ np.linalg.inv(M), compute_uv=False); boz = np.zeros(len(I), bool); sik = np.ones(len(I))
    for q in np.unique(k[ok]):
        m = ok & (k == q)
        if q not in KAT:
            continue
        o = np.argsort(s[m, 0]); w = np.cumsum(al[m][o]); med = s[m, 0][o][min(np.searchsorted(w, w[-1] / 2), len(o) - 1)]; boz |= m & (s[:, 1] < oran * s[:, 0]); sik[m] = np.clip(s[m, 0], .7 * med, 1.4 * med)
    if not boz.any():
        return a
    J = I[boz].ravel(); e = np.abs(n[boz]).argmax(1).repeat(3); p = P[J]; c = sik[boz].repeat(3)[:, None]
    uv = np.where((e == 0)[:, None], p[:, [2, 1]], np.where((e == 1)[:, None], p[:, [0, 2]], p[:, [0, 1]])) * c; m0 = len(P); I2 = I.copy(); I2[boz] = m0 + np.arange(len(J)).reshape(-1, 3)
    b = {q: (np.concatenate([a[q], a[q][J]]) if a.get(q) is not None else None) for q in ("P", "N", "UV", "UV2", "C", "O")}; b["UV"][m0:] = uv; t, yeni = np.unique(I2, return_inverse=True)
    print("  uv %s: %d üçgen, %.1f m² uzamış doku onarıldı" % (ad, boz.sum(), al[boz].sum()))
    return {**{q: (b[q][t] if b[q] is not None else None) for q in b}, "I": yeni.reshape(-1, 3).astype(a["I"].dtype)}
