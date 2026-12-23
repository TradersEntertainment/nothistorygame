# kpuan.py <ad> a|b p1 p2 ... : sıralı puanları anahtarla çözer, çapa denetimi yapar
import sys, json
ad, s = sys.argv[1:3]; P = [float(x) for x in sys.argv[3:]]; A = json.load(open(f"/root/is/w/{ad}.json"))[ad+s]; K = ("oyuncu","giris","pencere","masa","dolap","geri")
D = {A[f"{i:02d}"]: p for i, p in enumerate(P, 1)}
for t in ("yeni","eski"):
    v = [D.get(f"{t}:{k}") for k in K]
    if v[0] is not None: print(t, dict(zip(K, v)), "ort %.2f" % (sum(v)/6))
G = {"c1":8.5,"c2":8.0,"c4":7.0}; k = {c: round(D["capa:"+c]-G[c],2) for c in G}; f = max(k.values())-min(k.values()); o = min(D["capa:c1"],D["capa:c2"]) > D["capa:c4"]; y = sum(k.values())/3
print("çapa", {c: D["capa:"+c] for c in G}, "kayma", k, "fark %.2f" % f, "SIRA", o, "SAYILIR" if o and f <= 0.8 else "SAYILMAZ", "| yüksek düşülecek %.2f" % (y if y > 0.3 else 0))
