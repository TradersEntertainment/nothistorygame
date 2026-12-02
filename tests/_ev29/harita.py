#!/usr/bin/env python3
"""G29 Faz 0: v2 şehrinin ev haritası (bölüm koşusunun `EV29 model_iste` / `EV29 v2` satırlarından).
Kullanım: python3 tests/_ev29/harita.py <bolum_cikti.txt> <bolum> >> docs/_kanit_ev29/harita.md"""
import sys, re, collections
src, ch = sys.argv[1], sys.argv[2]
rows = []
ozet = ''
for ln in open(src, encoding='utf-8', errors='replace'):
    if ln.startswith('EV29 model_iste'):
        d = dict(kv.split('=', 1) for kv in ln.split()[2:])
        if not d['tip'].startswith('c_'):
            rows.append(d)
    elif ln.startswith('EV29 v2') or ln.startswith('ISTEVLER2'):
        ozet += '- `' + ln.strip() + '`\n'
by = collections.OrderedDict()
for r in sorted(rows, key=lambda r: (r['sinif'], int(r['v']))):
    by.setdefault(r['sinif'], []).append(r)
tipler = collections.Counter()
for r in rows:
    tipler[r['tip']] += int(r['sayi'])
print('## Bölüm %s: v2 şehri (IstSehir, sokak.gd dizicisi)\n' % ch)
print(ozet)
print('%d (v, tip) → %d sınıf, %d ev. Tip başına ev: %s\n' % (len(rows), len(by), sum(int(r['sayi']) for r in rows), ', '.join('%s %d' % kv for kv in tipler.most_common())))
print('| sınıf (cephe\\|saçak\\|derin\\|tip\\|over\\|çatı\\|merdiven) | (v, tip) üyeleri | ev sayısı |')
print('|---|---|---|')
for s, rs in sorted(by.items(), key=lambda kv: -sum(int(r['sayi']) for r in kv[1])):
    print('| %s | %s | %d |' % (s.replace('|', '\\|'), ' '.join('%s/%s' % (r['v'], r['tip']) for r in rs), sum(int(r['sayi']) for r in rs)))
print()
