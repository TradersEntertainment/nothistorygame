# cark_doku.py : pencere manzarasının pirinç çarkı -> out/cark.png (R,G normal, B oyuk/kir, A örtü). Yükseklik alanından: diş, bilezik, kabartma rakam, kol, göbek, cıvata.
import numpy as np, math; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import gaussian_filter as G
N = 2048; S = N*0.485; y, x = np.mgrid[0:N,0:N].astype(np.float32); x = (x-N/2+.5)/S; y = (N/2-.5-y)/S; r = np.hypot(x,y); a = np.arctan2(y,x)
ss = lambda p,q,v: (lambda t: t*t*(3-2*t))(np.clip((v-p)/(q-p),0,1)); n = 18
di = np.clip(np.cos(a*n)*2.6+0.35,-1,1)*0.5+0.5; dis = 0.885+0.112*di; d = [dis-r]      # dış çevre
ka = (a*3/math.pi) % 1.0; kol = np.abs((((a+0.16*np.sin(np.clip((r-.2)/.5,0,1)*3.0))*3/math.pi+0.5) % 1.0)-0.5)*(math.pi/3)*r; kolen = 0.060+0.028*ss(.62,.30,r)+0.030*ss(.60,.72,r)      # hafif S kıvrımlı altı kol
bil = np.minimum(dis-r,r-0.685); gob = np.minimum(0.205-r,r-0.062); kk = np.minimum(np.minimum(kolen-kol,0.72-r),r-0.14); D = np.maximum(np.maximum(bil,gob),kk)
for i in range(6): pass
al = ss(-0.0022,0.0022,D); h = 0.030*ss(0,0.030,D)      # pah
h += 0.016*ss(.705,.717,r)*ss(.868,.856,r)*0-0.013*ss(.722,.732,r)*ss(.862,.852,r)      # bilezikteki kanal
h += 0.011*np.exp(-((r-.700)/.010)**2)+0.011*np.exp(-((r-.876)/.008)**2)      # iki boncuk
h += 0.020*ss(.030,.0,kol)*ss(.21,.26,r)*ss(.685,.64,r)      # kolun sırtı
h += 0.026*ss(.205,.190,r)+0.022*ss(.135,.122,r)-0.030*ss(.075,.060,r)
for i in range(6):
    t = math.tau*i/6+math.pi/6; q = np.hypot(x-.165*math.cos(t),y-.165*math.sin(t)); h += 0.017*ss(.018,.011,q)
for i in range(24):
    t = math.tau*(i+.5)/24; q = np.hypot(x-.709*math.cos(t),y-.709*math.sin(t)); h += 0.0*q
im = Image.new("L",(N,N),0); F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",int(S*0.088))
for i,m in enumerate("XII I II III IV V VI VII VIII IX X XI".split()):
    k = Image.new("L",(420,200),0); ImageDraw.Draw(k).text((210,100),m,255,font=F,anchor="mm"); k = k.rotate(-i*30,resample=Image.BICUBIC,expand=True); t = math.pi/2-math.tau*i/12; px = N/2+.792*S*math.cos(t)-k.width/2; py = N/2-.792*S*math.sin(t)-k.height/2; im.paste(255,(int(px),int(py)),k)
ti = ImageDraw.Draw(im)
for i in range(60):
    if i % 5 in (0,1,4): continue
    t = math.tau*i/60; ti.line([(N/2+S*q*math.cos(t),N/2-S*q*math.sin(t)) for q in (.752,.832)],fill=255,width=int(S*0.010))
h += 0.012*G(np.asarray(im).astype(np.float32)/255,2.2); h += 0.0011*np.sin(r*620)*ss(.70,.72,r)*ss(.88,.86,r)*0.2
rg = np.random.default_rng(3); lek = sum(G(rg.standard_normal((N,N)),s,mode="wrap")*s for s in (3,9,30)); lek /= lek.std(); h += 0.00018*G(rg.standard_normal((N,N)),5)*10
h = G(h,1.3); gy, gx = np.gradient(h,1/S); nx, ny = -gx*1.15, gy*1.15; b = np.sqrt(nx*nx+ny*ny+1); nx, ny = nx/b, ny/b
kav = np.clip(1-26*np.clip(G(h,16)-h,0,None)-0.07*np.clip(lek,-1,2),0.18,1); A = np.dstack([nx*.5+.5,ny*.5+.5,kav,al])
Image.fromarray((np.clip(A,0,1)*255+.5).astype(np.uint8),"RGBA").resize((1024,1024),Image.LANCZOS).save("/root/is/blender/buro/out/cark.png"); print("CARK")
