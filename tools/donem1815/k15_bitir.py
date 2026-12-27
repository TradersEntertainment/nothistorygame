# k15_bitir.py <ad> <cikti.mp4> [basla_kare] [--kes=a-b,c-d (sn, ham filmde atilacak aralar)] [--son=sn] : ham kaydi kirpar, ustune ARA HAL yazar, 30 MB altina sigdirir
import sys,re,subprocess,os
from PIL import Image,ImageDraw,ImageFont
ad,cik=sys.argv[1:3]; K="C:/oyun/fragman/kayit/"; FF=open("C:/oyun/ses/ffmpeg_yol.txt").read().strip(); L=open(K+ad+".log",encoding="utf-8",errors="ignore").read()
kes=[tuple(map(float,q.split("-"))) for a in sys.argv if a.startswith("--kes=") for q in a[6:].split(",")]
b=[a for a in sys.argv[3:] if a.isdigit()]; m=re.search(r"K15 FILM kare=(\d+) a_izler",L); bas=int(b[0]) if b else int(m[1]) if m else 0
son=subprocess.run([FF,"-i",K+ad+".avi"],capture_output=True,text=True).stderr; h=re.search(r"Duration: (\d+):(\d+):([\d.]+)",son); T=int(h[1])*3600+int(h[2])*60+float(h[3]) if h else 9e9      # yarida kesilen kayitta sure yazmaz: --son gerekir
so=[a[6:] for a in sys.argv if a.startswith("--son=")]; T=min(T,float(so[0])) if so else T
P=[]; t=bas/30
for a,c in sorted(kes): P.append((t,a)); t=c
P.append((t,T)); P=[p for p in P if p[1]-p[0]>.05]; top=sum(q-p for p,q in P)
w=Image.new("RGBA",(300,40),(0,0,0,0)); d=ImageDraw.Draw(w); f=ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf",19); d.rounded_rectangle((0,0,299,39),8,fill=(0,0,0,120)); d.text((150,20),"ARA HÂL · iş sürüyor",font=f,fill=(255,255,255,215),anchor="mm"); w.save(K+"ara.png")
fc="".join(f"[0:v]trim={p:.3f}:{q:.3f},setpts=PTS-STARTPTS,scale=1280:720:flags=lanczos:out_range=tv:out_color_matrix=bt709,format=yuv420p[v{i}];[0:a]atrim={p:.3f}:{q:.3f},asetpts=PTS-STARTPTS,afade=t=in:d=0.05[a{i}];" for i,(p,q) in enumerate(P))
fc+="".join(f"[v{i}][a{i}]" for i in range(len(P)))+f"concat=n={len(P)}:v=1:a=1[v][a];[v][1:v]overlay=W-w-14:H-h-12[o]"
kb=min(2600,int(27.0*8*1024/top)-112); print("sure %.1f sn, %d kbit"%(top,kb))
g=["-filter_complex",fc,"-map","[o]","-map","[a]"]
r=subprocess.run([FF,"-y","-v","error","-i",K+ad+".avi","-i",K+"ara.png",*g,"-c:v","libx264","-preset","slow","-color_range","tv","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709","-b:v",f"{kb}k","-maxrate",f"{int(kb*1.6)}k","-bufsize",f"{kb*3}k","-pix_fmt","yuv420p","-c:a","aac","-b:a","112k","-movflags","+faststart",cik],capture_output=True,text=True); print(r.stderr[-600:]); print(os.path.getsize(cik)/1048576,"MB")
