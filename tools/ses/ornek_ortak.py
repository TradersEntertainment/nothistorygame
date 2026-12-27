import os,re,subprocess,numpy as np
FF=open("C:/oyun/ses/ffmpeg_yol.txt").read().strip(); KAY="C:/oyun/fragman/kayit/"
AD={"SPK_TOLGA":"Tolga","SPK_VLAD":"Vlad","SPK_SEHZADE":"Mehmed","SPK_FATIH":"Fatih","SPK_NAPOLEON":"Napolyon","SPK_HITLER":"Hitler","SPK_ZAGANOS":"Zağanos","SPK_NIHAT":"Nihat"}
AD.update({"SPK_HIKMET":"Hikmet","SPK_URBAN":"Urban","SPK_KADRI":"Kadri","SPK_NAPOLEON":"Napolyon"})
def video(P,ev,x,cik):      # P: [((kayit adi, saniye), bas, son)]
    os.makedirs("C:/oyun/ses/gec",exist_ok=True); (np.clip(x,-1,1)*32767).astype("<i2").tofile("C:/oyun/ses/gec/o.pcm"); sn=lambda q:"%d:%02d:%05.2f"%(q//3600,q%3600//60,q%60)
    open("C:/oyun/ses/gec/o.ass","w",encoding="utf-8").write("[Script Info]\nPlayResX: 1280\nPlayResY: 720\nWrapStyle: 0\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour, BackColour, Bold, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV\nStyle: Alt,Arial,38,&H00FFFFFF,&H00000000,&H80000000,1,1,3,0,2,60,60,40\nStyle: Ust,Arial,54,&H0040D0FF,&H00000000,&H80000000,1,1,4,0,8,40,40,30\n[Events]\nFormat: Start, End, Style, Text\n"+"".join(f"Dialogue: {sn(a)},{sn(b)},{s},{m}\n" for a,b,s,m in ev))
    G=[]; n=len(P)
    for i,((k,q),a,b) in enumerate(P):
        y=[float(m)/30 for m in re.findall(r"MONTAGE in seg=0 frame=(\d+)",open(KAY+k+".log",encoding="utf-8",errors="replace").read())][0]; f=next(KAY+n for n in os.listdir(KAY) if n.startswith(k+".") and n.endswith((".avi",".mp4")))
        subprocess.run([FF,"-v","error","-y","-ss",str(y+q),"-i",f,"-frames:v","1","-vf","scale=1280:720",f"C:/oyun/ses/gec/{i}.png"],check=True); G+=["-loop","1","-t",f"{b-a:.3f}","-r","10","-i",f"C:/oyun/ses/gec/{i}.png"]
    subprocess.run([FF,"-v","error","-y"]+G+["-f","s16le","-ar","44100","-ac","1","-i","C:/oyun/ses/gec/o.pcm","-filter_complex","".join(f"[{i}:v]setsar=1[v{i}];" for i in range(n))+"".join(f"[v{i}]" for i in range(n))+f"concat=n={n}:v=1:a=0,ass=gec/o.ass,format=yuv420p[v]","-map","[v]","-map",f"{n}:a","-c:v","libx264","-crf","24","-preset","fast","-c:a","aac","-b:a","160k","-movflags","+faststart",cik],check=True,cwd="C:/oyun/ses")
