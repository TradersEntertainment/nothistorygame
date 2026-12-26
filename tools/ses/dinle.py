# dinle.py [desen] : uretilen sozleri ElevenLabs Scribe'a yaziya dokturur, metinle karsilastirir -> dinle.jsonl (yanlis/eksik/fazla okuma)
import sys,os,json,re,uuid,urllib.request,unicodedata,difflib,threading; sys.path.insert(0,"C:/oyun/ses")
from concurrent.futures import ThreadPoolExecutor
import eleven,uretim as U
CIK=f"C:/oyun/ses/dinle{U._E}.jsonl"; KIL=threading.Lock()
def yazdir(yol):
    b=uuid.uuid4().hex; G=b"".join(f"--{b}\r\nContent-Disposition: form-data; name=\"{a}\"\r\n\r\n{v}\r\n".encode() for a,v in(("model_id","scribe_v2"),("language_code",U.DIL),("tag_audio_events","false"),("timestamps_granularity","none")))+f"--{b}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.wav\"\r\nContent-Type: audio/wav\r\n\r\n".encode()+open(yol,"rb").read()+f"\r\n--{b}--\r\n".encode()
    import time
    for i in range(5):
        try:
            with urllib.request.urlopen(urllib.request.Request(eleven.API+"/v1/speech-to-text",method="POST",data=G,headers={"xi-api-key":eleven._k(),"Content-Type":"multipart/form-data; boundary="+b}),timeout=120) as r: return json.loads(r.read())["text"]
        except urllib.error.HTTPError as e:
            m=e.read().decode(errors="ignore").replace(eleven._k(),"***")
            if e.code in(429,500,502,503) and i<4: time.sleep(3*(i+1)); continue
            raise RuntimeError(f"{e.code} {m[:200]}") from None
_BIR="zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split(); _ON="x x twenty thirty forty fifty sixty seventy eighty ninety".split()
def en_say(n):      # 1453 -> fourteen fifty three, 3000 -> three thousand
    if n<20: return _BIR[n]
    if n<100: return _ON[n//10]+(" "+_BIR[n%10] if n%10 else "")
    if 1000<n<2100 and n%100 and not 2000<=n<2010: return en_say(n//100)+" "+("oh " if n%100<10 else "")+en_say(n%100)
    if n<1000: return _BIR[n//100]+" hundred"+(" "+en_say(n%100) if n%100 else "")
    if n<10**6: return en_say(n//1000)+" thousand"+(" "+en_say(n%1000) if n%1000 else "")
    return " ".join(_BIR[int(c)] for c in str(n))
def en_yazi(t):
    t=re.sub(r"(\d),(\d{3})",r"\1\2",t); t=re.sub(r"(\d+):00",r"\1",t); t=re.sub(r"(\d+):(\d\d)",r"\1 \2",t); t=re.sub(r"(\d)\s?%",r"\1 percent",t); t=re.sub(r"\b(?:a|one) (hundred|thousand)\b",r"one \1",t,flags=re.I)
    return re.sub(r"\d+",lambda m:" "+en_say(int(m.group()))+" ",t)
def sade(t):
    if U.DIL=="en": t=en_yazi(t); t=re.sub(r"\[[^\]]*\]|\([^)]*\)"," ",t).lower(); t="".join(c for c in unicodedata.normalize("NFD",t.replace("ı","i")) if not unicodedata.combining(c)); t=re.sub(r"['’]","",t); return re.sub(r"[^a-z0-9 ]+"," ",t).split()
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
