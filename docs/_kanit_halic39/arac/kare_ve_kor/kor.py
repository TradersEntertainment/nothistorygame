#!/usr/bin/env python3
"""Kör tur hazırlığı. kor.py kur <dizin> <eski> <yeni>  : iki eleştirmen klasörü (<dizin>/a, <dizin>/b) ve <dizin>/esleme.json
kor.py coz <dizin> a 1x=7 1y=7.5 … 9z=3   : puanları eşlemeyle açar. Klasörü eleştirmene ver, esleme.json'u asla."""
import json, os, random, shutil, sys
K = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
D = sys.argv[2]
if sys.argv[1] == 'kur':
    r = random.SystemRandom(); E = {}
    for t in 'ab':
        d = os.path.join(D, t); os.makedirs(d, exist_ok=False); e = {}
        ad = ['oyuncu', 'yan', 'boydan', 'namlu', 'kayik', 'disdan', 'sehir', 'kopru']; r.shuffle(ad)
        for i, a in enumerate(ad, 1):
            v = [sys.argv[3], sys.argv[4]]; r.shuffle(v)
            for h, q in zip('xy', v):
                shutil.copyfile(f'{K}/kare/{q}/{a}.jpg', f'{d}/{i}{h}.jpg'); e[f'{i}{h}'] = [a, q]
        c = ['c3', 'c4', 'c5']; r.shuffle(c)
        for h, q in zip('xyz', c):
            shutil.copyfile(f'{K}/capa/{q}.jpg', f'{d}/9{h}.jpg'); e[f'9{h}'] = ['capa', q]
        for f in os.listdir(d):
            os.utime(f'{d}/{f}', (1.7e9, 1.7e9))
        E[t] = e
    json.dump(E, open(os.path.join(D, 'esleme.json'), 'w'))
else:
    e = json.load(open(os.path.join(D, 'esleme.json')))[sys.argv[3]]; r = {}
    for q in sys.argv[4:]:
        k, v = q.split('='); r.setdefault(e[k][0], {})[e[k][1]] = float(v)
    for a in r:
        print(a, r[a])
