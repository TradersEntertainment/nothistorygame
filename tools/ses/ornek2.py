# ornek2.py <cikti.mp4> : ESKI (eski soz + eski ses + eski aralar) / YENI (yeni soz + yeni ses + yeni aralar) yan yana, oyundan donuk kare
import sys,json,os,re,subprocess,numpy as np,csv; sys.path.insert(0,"C:/oyun/ses")
import sikilastir as SK, uretim as U, ornek_ortak as O
SR=44100; SAH=json.load(open("C:/oyun/ses/ornek2.json",encoding="utf-8")); A=[]; t=0.; ev=[]; P=[]
def ekle(x): 
    global t; A.append(x.astype(np.float32)); t+=len(x)/SR
for s in SAH:
    b0=t
    for tur in("ESKİ","YENİ"):
        t0=t
        for i,k in enumerate(s["soz"]):
            x,r,_=SK.oku(f"C:/oyun/f2r/assets/audio/voice/tr/{k}.mp3" if tur=="ESKİ" else f"C:/oyun/ses/son/tr/{k}.mp3"); a=t; ekle(x if r==SR else np.interp(np.arange(0,len(x),r/SR),np.arange(len(x)),x))
            ev.append((a,t,"Alt",O.AD.get(U.HAR[k]["konusmaci"],"")+": "+re.sub(r"\([^)]*\)\s*","",U.HAR[k]["tr"] if tur=="ESKİ" else U.soz(k))))
            if i+1<len(s["soz"]): ekle(np.zeros(int((.43 if tur=="ESKİ" else s["ara"][i])*SR)))
        ev.append((t0,t,"Ust",tur+" HÂLİ")); ekle(np.zeros(int(.9*SR)))
    P.append((s["kare"],b0,t))
O.video(P,ev,np.concatenate(A),sys.argv[1]); print(sys.argv[1],round(t,1),"sn")
