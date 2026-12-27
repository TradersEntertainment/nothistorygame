# efekt.py <girdi.json> <klasor> [ES=4] : ElevenLabs ses efekti uretir (metinden), ham wav yazar. Var olan dosya yeniden odenmez.
# girdi: [{"ad","metin","sn","etki"(0-1),"kac"(kac deneme),"dongu"(true: ek yeri duyulmayan dongu)}]
import sys,os,json,wave; sys.path.insert(0,"C:/oyun/ses")
from concurrent.futures import ThreadPoolExecutor
import eleven
G=json.load(open(sys.argv[1],encoding="utf-8")); D=sys.argv[2]; os.makedirs(D,exist_ok=True)
def bir(q):
    g,i=q; p=f"{D}/{g['ad']}_{chr(97+i)}.wav"
    if os.path.exists(p): return p,"var"
    b=eleven.cagir("POST","/v1/sound-generation?output_format=pcm_44100",{"text":g["metin"],"duration_seconds":g.get("sn",6),"prompt_influence":g.get("etki",.5),**({"loop":True} if g.get("dongu") else {})},ham=True)
    if b[:3]==b"ID3" or b[:2]==b"\xff\xfb": open(p[:-4]+".mp3","wb").write(b); return p,"mp3 geldi"
    k=len(b)//2*2
    with wave.open(p,"wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(b[:len(b)//4*4])
    return p,round(k/176400,2)
with ThreadPoolExecutor(int(os.environ.get("ES","4"))) as P:
    for r in P.map(lambda q: (lambda: bir(q))() if True else None,[(g,i) for g in G for i in range(g.get("kac",1))]): print(*r,flush=True)
s=eleven.cagir("GET","/v1/user/subscription"); print("kalan kredi",s["character_limit"]-s["character_count"])
