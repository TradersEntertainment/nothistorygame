# görünürlük: hangi üçgen hangi bakıştan kaç piksel; bütçeye göre eleme ve ikili çıktı
import sys, math, struct, json, numpy as np, gor, bak
def kameralar(ek=True):
    K = []
    for u in (-260, -140, -60, 0, 60, 140, 260):
        for y in ((14.0, 21.0) if ek else (14.0,)):
            for a in (-62, 0, 62):
                g = bak.v2((u, y, 0)); t = math.radians(a); K.append((g, bak.v2((u + math.sin(t) * 100, y - 4, -math.cos(t) * 100))))
    for u in (-60, 60):
        for a in (-62, 0, 62): t = math.radians(a); K.append((bak.v2((u, 1.7, -40)), bak.v2((u + math.sin(t) * 100, 4, -40 - math.cos(t) * 100))))
    return K
def kaynak(V):
    """dörtgen eşleri: ardışık iki üçgen aynı düzlemde ve ortak köşegenli ise ikisi birlikte yaşar"""
    n = len(V); e = np.arange(n); a, b = V[:-1], V[1:]; es = (np.abs(a[:, 0] - b[:, 0]).sum(1) < 1e-4) & (np.abs(a[:, 2] - b[:, 1]).sum(1) < 1e-4)
    i = 0
    while i < n - 1:
        if es[i]: e[i + 1] = i; i += 2
        else: i += 1
    return e
def yaz(y, sec, ad, ek=None):
    """ikili: nv, ni, köşe (x y z, n, rgba8, uv, uv2), dizin — köşeler birleştirilir"""
    V, N, C, T, OO, U = (getattr(y, k)[sec] for k in 'VNCTOU'); m = len(V)
    s = np.clip(C, 0, 1); s = s ** (1 / 2.2); rgb = (s * 255 + .5).astype(np.uint8); al = (T[:, None] * 32 + np.clip(np.round(OO * 31), 0, 31)).astype(np.uint8)
    U = np.where(np.isin(T, (1, 2, 6))[:, None, None], np.round(U * 4) / 4, 0)          # ağaç, yer, düz yüz dünya konumunu kullanır: uv sıfır (dosya küçülür)
    d = np.linalg.norm(V.mean(1) - (np.array(bak.O) if ek is None else V.mean((0, 1))), axis=1); q = np.where(d < 500, .05, .1)[:, None, None]
    P = np.concatenate([np.round(V / q) * q, np.round(N * 32) / 32, U], -1).reshape(m * 3, 8).astype('<f4'); K = np.concatenate([rgb.reshape(-1, 3), al.reshape(-1, 1)], 1); E2 = np.zeros((m * 3, 1), '<f4') if ek is None else np.repeat(ek[sec], 3)[:, None].astype('<f4')
    H = np.concatenate([P.view(np.uint8).reshape(m * 3, -1), K, E2.view(np.uint8).reshape(m * 3, -1)], 1); _, ilk, ters = np.unique(H.view([('', H.dtype)] * H.shape[1]).ravel(), return_index=True, return_inverse=True)
    sira = np.argsort(ilk); yeni = np.empty(len(ilk), int); yeni[sira] = np.arange(len(ilk)); ilk = ilk[sira]; ix = yeni[ters.ravel()]
    with open(gor.IS + ad, 'wb') as f:
        f.write(struct.pack('<ii', len(ilk), len(ix))); f.write(P[ilk].tobytes()); f.write(K[ilk].tobytes()); f.write(E2[ilk].tobytes()); f.write(ix.astype('<i4').tobytes())
    print(ad, 'köşe', len(ilk), 'üçgen', m)
if __name__ == '__main__':
    y = bak.yukle('sur_ham.npz'); V = y.V.copy(); ka = np.where(y.T == 6)[0]
    for i in ka:          # kandil noktası: görünürlük için geçici 1,2 m'lik levha, bakana 3 m yakın
        m = V[i, 0]; b = np.array(bak.O) - m; b[1] = 0; b /= np.linalg.norm(b); s = np.array([b[2], 0, -b[0]]) * .8; V[i] = m + b * 3 + np.array([-s, s, [0, 1.6, 0]])
        if np.dot(np.cross(V[i, 1] - V[i, 0], V[i, 2] - V[i, 0]), b) < 0: V[i] = V[i][::-1]
    en = gor.gorunur(V, kameralar(), 2400, 700, 44.9); e = kaynak(y.V); e[ka] = ka; top = np.zeros(len(e), np.int64); np.maximum.at(top, e, en); en = top[e]
    BUT = int(sys.argv[1]) if len(sys.argv) > 1 else 24000; zem = np.isin(y.T, (4, 5, 7)); kn = np.zeros(len(e), bool); g = ka[en[ka] >= 1]; w_ = 1 / (120 + np.linalg.norm(y.V[g, 0] - np.array(bak.O), axis=1)) ** 1.6; kn[np.random.default_rng(7).choice(g, min(130, len(g)), replace=False, p=w_ / w_.sum())] = True; print('kandil', len(ka), 'görünen', len(g))
    tut = zem & (en >= 1) | kn; kalan = BUT - tut.sum()
    ag = np.where(y.T == 3, .75, 1.0) * np.where(y.T == 0, .8, 1); p = en * ag
    # havada dam ve taç kalmasın: küçük parça (ev, ağaç, duvar) ya bütün görünen yüzleriyle durur ya hiç; değeri görünen yüz başına pikseli. Anıt 2,6 kat değerlidir
    _, gi, gn = np.unique(y.G, return_inverse=True, return_counts=True); gor_ = (en >= 2) & ~zem & (y.T != 6); top_, say = (np.bincount(gi, w, len(gn)) for w in (p * gor_, gor_ * 1.)); eb = np.zeros(len(gn)); np.maximum.at(eb, gi, p); az = np.where(gn[gi] < 90, 1, 2.6)
    p = np.where(gor_, az * (top_ / np.maximum(say, 1))[gi] ** .75 * (eb[gi] + 1) ** .25, -1); p = np.where(zem | (y.T == 6), -1, p)
    esik = np.sort(p)[::-1][kalan]; tut |= p > esik
    yy = y.V[..., 1].min(1); al = np.full(len(gn), 1e9); np.minimum.at(al, gi[tut], yy[tut]); ek = (~tut) & (en >= 2) & (yy < al[gi] - 1) & (al[gi] < 1e8) & ~zem & (y.T != 6); at = np.bincount(gi[ek], minlength=len(gn)) > 2 * np.bincount(gi[tut], minlength=len(gn)); tut &= ~(at[gi] & (gn[gi] > 90)); ek &= ~at[gi]; print('altı eksik parça', len(np.unique(gi[ek])), 'üçgen', ek.sum())
    if '--ek' in sys.argv:
        for q in np.unique(gi[ek])[np.argsort(-np.bincount(gi[ek], minlength=len(gn))[np.unique(gi[ek])])][:25]: m = gi == q; print(q, 'n', m.sum(), 'kalan', (m & tut).sum(), 'eksik', (m & ek).sum(), 'tür kalan', np.bincount(y.T[m & tut]), 'tür eksik', np.bincount(y.T[m & ek]), 'en', en[m & ek].max(), 'yer', np.round(y.V[m].mean((0, 1)), 0), 'boşluk', round(al[q] - yy[m].min(), 1))
        print('tür', np.bincount(y.T[ek]))
    for q in np.where(gn >= 90)[0]:          # anıtta düşen piksel payı: çoksa parça parça görünür, sade modele geçmeli
        m = (gi == q) & (en >= 2); a, b_ = en[m].sum(), en[m & tut].sum()
        if a and '--ek' in sys.argv: print('anıt', q, 'görünen', m.sum(), 'kalan', (m & tut).sum(), 'px', a, 'kalan pay', round(b_ / a, 2), np.round(y.V[gi == q].mean((0, 1))))
    print('eşik', esik, 'üçgen', tut.sum(), [(ad, int((tut & (y.T == k)).sum())) for k, ad in enumerate('düz duvar dam ağaç zemin su kandil ufuk'.split())])
    np.save(gor.IS + 'sur_tut.npy', tut); s_ = np.argsort(y.G == 3, kind='stable'); [setattr(y, k, getattr(y, k)[s_]) for k in 'VNCTOUG']; tut = tut[s_]; json.dump(int((y.G[tut] != 3).sum() * 3), open(gor.IS + 'sur_on.json', 'w')); yaz(y, tut, 'sur.bin')          # setin levhasını örten yer en sonda
    z = bak.Y(); [setattr(z, k, getattr(y, k)[tut]) for k in 'VNCTOUG']; np.savez(gor.IS + 'sur_son.npz', **{k: getattr(z, k) for k in 'VNCTOUG'})
