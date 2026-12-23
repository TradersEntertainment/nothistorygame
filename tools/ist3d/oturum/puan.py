import json,sys
S=__import__("os").environ["IST3D_S"]+"/tur/"; h=sys.argv[1]; K=json.load(open(S+h+"_anahtar.json"))
P={}
for e in "ab":
    try: P[e]=json.load(open(S+f"{h}_{e}.json"))
    except Exception: pass
AD=[]
for k,(t,a) in K.items():
    if t=="yeni": AD.append(a)
AD.sort(key=lambda a:(a.count("aksam")+2*a.count("gece"),a))
bul=lambda e,t,a:next((P[e].get(k) for k,v in K.items() if v==[t,a]),None)
for a in AD: print(f"{a:18s}"," | ".join(f"{e.upper()} {bul(e,'eski',a)} → {bul(e,'yeni',a)} ({bul(e,'yeni',a)-bul(e,'eski',a):+.1f})" for e in P))
for e in P: print(e.upper(),"ort eski %.2f yeni %.2f"%tuple(sum(bul(e,t,a) for a in AD)/len(AD) for t in ("eski","yeni")),"çapa",{a:bul(e,"capa",a) for a in ("c1","c2","c3","c4","c5")})
