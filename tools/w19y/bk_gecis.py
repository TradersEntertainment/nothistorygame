# bos_kol (tests/_w19y/bos_kol.tscn, seri=1) çıktısından boşta klip geçişleri (w18 a gecis_olc'tan): kişi başına klip
# değişimleri ve değişimden sonraki 1 sn içinde (0,1 sn önceden) göğse göre en büyük el hızı; "taban": aynı pencere
# ölçüsü değişimden 1,5 sn uzak geçişsiz pencerelerde (klibin kendi hareketi), klibe göre.
# python3 -B tools/w19y/bk_gecis.py <bos_kol çıktısı...>
import re, sys


def oku(p):
    seri = {}
    for ln in open(p):
        if not ln.startswith('BK t='):
            continue
        parca = ln.rstrip('\n').split(' | ')
        t = float(parca[0].split('=')[1])
        for q in parca[1:]:
            m = re.match(r'(\S+) (\S+) L .*?hv=([\d.]+).*? R .*?hv=([\d.]+)', q)
            if m:
                seri.setdefault(m.group(1), []).append((t, m.group(2).split('(')[0], max(float(m.group(3)), float(m.group(4)))))
    return seri


def pen(v, t0):
    return max([h for (t, a, h) in v if t0 - 0.1 <= t <= t0 + 1.0] or [0.0])


for p in sys.argv[1:]:
    s = oku(p)
    print('==', p)
    tum = []
    taban = {}
    for k, v in s.items():
        deg = []
        for i in range(1, len(v)):
            if v[i][1] != v[i - 1][1] and v[i - 1][1] != '':
                deg.append(v[i][0])
                mx = pen(v, v[i][0])
                tum.append(mx)
                print('  %s %.1f %s->%s %.2f' % (k, v[i][0], v[i - 1][1], v[i][1], mx))
        t0 = 2.0
        while t0 < v[-1][0] - 1.0:
            if all(abs(t0 - d) > 1.5 for d in deg):
                an = [a for (t, a, h) in v if abs(t - t0) < 0.02]
                if an:
                    taban.setdefault(an[0], []).append(pen(v, t0))
            t0 += 0.5
    if tum:
        tum.sort()
        print('  OLAY=%d gecis_max_hv ortanca=%.2f maks=%.2f' % (len(tum), tum[len(tum) // 2], tum[-1]))
    for a, x in sorted(taban.items()):
        x.sort()
        print('  TABAN %-15s n=%d ortanca=%.2f p90=%.2f' % (a, len(x), x[len(x) // 2], x[int(len(x) * 0.9)]))
