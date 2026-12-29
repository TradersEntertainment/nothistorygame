# ÜÇ YOLLU JSON BİRLEŞTİRME: python json_birles.py <ata> <benim> <onun> <çıktı>
# Satır satır değil, alan alan birleştirir: sözlükler alan alan, içinde "ad" olan listeler ada göre. Yalnız biri değiştirdiyse onunki alınır;
# ikisi de değiştirdiyse BENİMKİ kalır ve yolu yazılır (gözle bakılır).
import json, sys
def oku(p): return json.load(open(p, encoding='utf-8'))
def adli(l): return isinstance(l, list) and l and all(isinstance(x, dict) and 'ad' in x for x in l) and len({x['ad'] for x in l}) == len(l)
YOK = object()
def bir(a, b, o, y):
    if b == o or o is YOK and a is YOK: return b
    if a == b: return o
    if a == o: return b
    if isinstance(b, dict) and isinstance(o, dict):
        a = a if isinstance(a, dict) else {}
        r = {}
        for k in list(b) + [k for k in o if k not in b]:
            v = bir(a.get(k, YOK), b.get(k, YOK), o.get(k, YOK), y + '.' + k)
            if v is not YOK: r[k] = v
        return r
    if adli(b) and adli(o):
        A = {x['ad']: x for x in a} if adli(a) else {}
        B = {x['ad']: x for x in b}; O = {x['ad']: x for x in o}
        sira = [x['ad'] for x in b]
        for i, x in enumerate(o):      # onun yeni eklediği, onun listesindeki komşusunun ardına girer
            if x['ad'] not in B:
                on = o[i - 1]['ad'] if i else None
                sira.insert(sira.index(on) + 1 if on in sira else 0, x['ad'])
        r = [bir(A.get(k, YOK), B.get(k, YOK), O.get(k, YOK), y + '[' + k + ']') for k in sira]
        return [x for x in r if x is not YOK]
    if isinstance(b, list) and isinstance(o, list) and all(not isinstance(x, (dict, list)) for x in b + o):      # düz liste: iki yandan eklenenler
        a = a if isinstance(a, list) else []
        return [x for x in b if x in o or x not in a] + [x for x in o if x not in b and x not in a]
    print('CAKISMA', y, '| benim:', json.dumps(b if b is not YOK else None, ensure_ascii=False)[:160], '| onun:', json.dumps(o if o is not YOK else None, ensure_ascii=False)[:160])
    return b if b is not YOK else o
if __name__ == '__main__':
    r = bir(oku(sys.argv[1]), oku(sys.argv[2]), oku(sys.argv[3]), '')
    json.dump(r, open(sys.argv[4], 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
