# diyalog.py : art arda gelen sozleri TEK sohbet olarak okutur (ElevenLabs Text to Dialogue), sonra satir satir boler. Metin degismez.
import sys,os,csv,json,base64,numpy as np,hashlib
sys.path[:0]=["C:/oyun/ses","C:/oyun/ses/arac"]
import eleven
os.environ.setdefault("ELEVENLABS_API_KEY","-")      # voice_gen icinden yalniz METIN islevleri kullanilir
import voice_gen as VG
os.environ.pop("ELEVENLABS_API_KEY",None)
SR=44100; DIL=os.environ.get("DIL","tr")      # DIL=en : ayni hat Ingilizce sesler icin
CAST=json.load(open("C:/oyun/ses/cast.json",encoding="utf-8"))
if DIL=="en":      # Ingilizce kadro; secilmemis ana kisi yakin birinin sesiyle okur (EN_YOK)
    _E=json.load(open("C:/oyun/ses/gec/cast_en.json",encoding="utf-8")); EN_YOK=json.load(open("C:/oyun/ses/en_yok.json",encoding="utf-8")); CAST={k:(_E[k] if k in _E else {"same_as":EN_YOK[k]} if k in EN_YOK else c if ("same_as" in c or c.get("skip")) else {}) for k,c in CAST.items() if isinstance(c,dict)}
HAR={r["anahtar"]:r for r in csv.DictReader(open("C:/oyun/ses/VOICE_MAP.csv",encoding="utf-8"))}
def ses_id(spk):
    x=CAST.get(spk,{}); n=0
    while not x.get("voice_id") and x.get("same_as") and n<4: x=CAST.get(x["same_as"],{}); n+=1
    return x.get("voice_id")
def metin(k,etiket=""):
    t=VG.clean(HAR[k]["tr"]); t=VG.tr_respell(VG.tr_rakamsiz(VG.tr_caps(t)),"eleven_v3"); return (etiket+" "+t).strip()
def uret(satirlar,model="eleven_v4",stab=.5,seed=None,once="",sonra=""):      # satirlar: [(anahtar, konusmaci, metin)]
    g={"inputs":[{"text":t,"voice_id":ses_id(s)} for _,s,t in satirlar],"model_id":model,"language_code":DIL,"settings":{"stability":stab}}
    if seed is not None: g["seed"]=seed
    if once: g["previous_text"]=once[-100:]
    if sonra: g["future_text"]=sonra[:100]
    r=eleven.cagir("POST","/v1/text-to-dialogue/with-timestamps?output_format=pcm_44100",g)
    x=np.frombuffer(base64.b64decode(r["audio_base64"]),dtype="<i2").astype(np.float32)/32768
    return x,r["voice_segments"],sum(len(t) for _,_,t in satirlar)
def bol(x,seg,n):      # her satirin sesi: komsu iki parcanin arasindaki en sessiz andan kesilir
    S=[[1e9,-1] for _ in range(n)]
    for s in seg: i=s["dialogue_input_index"]; S[i][0]=min(S[i][0],s["start_time_seconds"]); S[i][1]=max(S[i][1],s["end_time_seconds"])
    kes=[0.]; h=int(.01*SR)
    for a,b in zip(S,S[1:]):
        p,q=max(a[1]-.12,a[0]+.05),min(max(b[0]+.12,a[1]+.02),b[1]); P=x[int(p*SR):int(q*SR)]; m=max(len(P)//h,1); e=np.array([np.sqrt((P[j*h:(j+1)*h]**2).mean()+1e-12) for j in range(m)]); e=np.convolve(e,np.ones(3)/3,"same") if m>3 else e; kes.append(p+(int(e.argmin())+.5)*.01)
    kes.append(len(x)/SR); return [x[int(a*SR):int(b*SR)] for a,b in zip(kes,kes[1:])]
