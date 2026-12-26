# dinle.py [desen] : uretilen sozleri ElevenLabs Scribe'a yaziya dokturur, metinle karsilastirir -> dinle.jsonl (yanlis/eksik/fazla okuma)
import sys,os,json,re,uuid,urllib.request,unicodedata,difflib,threading; sys.path.insert(0,"C:/oyun/ses")
from concurrent.futures import ThreadPoolExecutor
import eleven,uretim as U
CIK="C:/oyun/ses/dinle.jsonl"; KIL=threading.Lock()
def yazdir(yol):
    b=uuid.uuid4().hex; G=b"".join(f"--{b}\r\nContent-Disposition: form-data; name=\"{a}\"\r\n\r\n{v}\r\n".encode() for a,v in(("model_id","scribe_v2"),("language_code","tr"),("tag_audio_events","false"),("timestamps_granularity","none")))+f"--{b}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.wav\"\r\nContent-Type: audio/wav\r\n\r\n".encode()+open(yol,"rb").read()+f"\r\n--{b}--\r\n".encode()
    import time
    for i in range(5):
        try:
            with urllib.request.urlopen(urllib.request.Request(eleven.API+"/v1/speech-to-text",method="POST",data=G,headers={"xi-api-key":eleven._k(),"Content-Type":"multipart/form-data; boundary="+b}),timeout=120) as r: return json.loads(r.read())["text"]
        except urllib.error.HTTPError as e:
            m=e.read().decode(errors="ignore").replace(eleven._k(),"***")
            if e.code in(429,500,502,503) and i<4: time.sleep(3*(i+1)); continue
            raise RuntimeError(f"{e.code} {m[:200]}") from None
def sade(t):
    t=re.sub(r"\[[^\]]*\]|\([^)]*\)"," ",t); t=U.VG.tr_rakamsiz(t); t=t.replace("İ","i").replace("I","ı").lower(); t=re.sub(r"['’]","",t); return re.sub(r"[^a-zçğıöşüâîû0-9 ]+"," ",t).replace("â","a").replace("î","i").replace("û","u").split()
def benzer(a,b):
    A,B="".join(a),"".join(b); return difflib.SequenceMatcher(None,A,B,autojunk=False).ratio() if A or B else 1.
def bir(k):
    try: y=yazdir(U.HAM+k+".wav"); m=" ".join(q for _,q in U.girdiler(k)); r={"k":k,"o":round(benzer(sade(m),sade(y)),3),"duyulan":y,"metin":m}
    except Exception as e: r={"k":k,"hata":str(e)[:200]}
    with KIL: open(CIK,"a",encoding="utf-8").write(json.dumps(r,ensure_ascii=False)+"\n")
    return r
if __name__=="__main__":
    var={json.loads(l)["k"] for l in open(CIK,encoding="utf-8") if "hata" not in l} if os.path.exists(CIK) and "--yeniden" not in sys.argv else set(); D=re.compile(sys.argv[1] if len(sys.argv)>1 else "."); K=[f[:-4] for f in sorted(os.listdir(U.HAM)) if f.endswith(".wav") and D.match(f) and f[:-4] not in var]
    with ThreadPoolExecutor(8) as P: R=list(P.map(bir,K))
    print(len(R),"dinlendi, hata",sum("hata" in r for r in R),"supheli(<0,85)",sum(r.get("o",1)<.85 for r in R))
    for r in sorted(R,key=lambda r:r.get("o",0))[:12]: print(r.get("o"),r["k"],"|",r.get("metin","")[:110],"|",r.get("duyulan",r.get("hata"))[:110])
