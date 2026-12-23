import json,sys,math
from PIL import Image,ImageDraw,ImageFont
A='/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/'
x0,z0,x1,z1=map(float,sys.argv[1:5]); K=float(sys.argv[5]); out=sys.argv[6]
W=int((x1-x0)*K);H=int((z1-z0)*K)
J=lambda n:json.load(open(A+n))
im=Image.new('RGB',(W,H),(200,200,190));d=ImageDraw.Draw(im,'RGBA')
P=lambda x,z:((x-x0)*K,(z-z0)*K)
mah=J('mah.json')
import colorsys
def ren(ad,a=255):
    h=(hash(ad)%997)/997
    import zlib
    h=(zlib.crc32(ad.encode())%997)/997
    r,g,b=colorsys.hsv_to_rgb(h,0.25,0.95);return (int(r*255),int(g*255),int(b*255),a)
seen={}
for j,s in enumerate(mah):
    for i,m in enumerate(s):
        x=-264+4*i;z=-404+4*j
        if x<x0-4 or x>x1 or z<z0-4 or z>z1: continue
        ad=m.split('|')[0]
        a=P(x-2,z-2);b=P(x+2,z+2)
        d.rectangle([a,b],fill=ren(ad))
        seen.setdefault(ad,[]).append((x,z))
occ=J('occ.json')['occ']
C={1:(150,130,110,200),2:(170,160,120,150),3:(90,90,90,120),4:(60,90,140,120),5:(180,120,60,200),6:(90,160,80,140)}
for j,s in enumerate(occ):
    for i,o in enumerate(s):
        x=-264+i;z=-404+j
        if x<x0-1 or x>x1 or z<z0-1 or z>z1 or o==0: continue
        d.rectangle([P(x-.5,z-.5),P(x+.5,z+.5)],fill=C.get(o,(0,0,0,60)))
def kut(k,f,o=None):
    X=k['x'];Z=k['z'];ox,oy,oz=k['o']
    if 'k' in k: hx,hz=k['k'][0]/2,k['k'][2]/2
    elif 's' in k: hx=hz=k['s'][0]*.8
    elif 'd' in k or 'u' in k:
        a,b=k.get('d') or k.get('u'); 
        pts=[(a[0],a[2]),(b[0],a[2]),(b[0],b[2]),(a[0],b[2])]
        d.polygon([P(ox+X[0]*p+Z[0]*q,oz+X[2]*p+Z[2]*q) for p,q in pts],outline=f);return
    else: return
    pts=[(-hx,-hz),(hx,-hz),(hx,hz),(-hx,hz)]
    d.polygon([P(ox+X[0]*p+Z[0]*q,oz+X[2]*p+Z[2]*q) for p,q in pts],fill=f,outline=o)
for k in J('ev.json'):
    x,_,z=k['o']
    if x0-10<x<x1+10 and z0-10<z<z1+10: kut(k,(170,60,40,90))
for k in J('duvar.json'):
    x,_,z=k['o']
    if x0-10<x<x1+10 and z0-10<z<z1+10: kut(k,(40,40,40,255))
for k in J('oge.json'):
    x,_,z=k['o']
    if x0-10<x<x1+10 and z0-10<z<z1+10: kut(k,(230,120,0,220))
try: f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',13)
except: f=None
for it in J('item.json'):
    x,_,z=it['p']
    if not(x0-10<x<x1+10 and z0-10<z<z1+10): continue
    if not it['hat']:
        for k in it['carp']: kut(k,(120,40,160,70))
    else:
        for k in it['carp']: kut(k,(30,30,30,90))
    a=P(x,z);d.ellipse([a[0]-3,a[1]-3,a[0]+3,a[1]+3],fill=(120,0,160,255));d.text((a[0]+4,a[1]-6),it['id'],fill=(80,0,120,255),font=f)
for o in J('sk_oge.json'):
    x,z=o['c']
    if x0-10<x<x1+10 and z0-10<z<z1+10:
        a=P(x,z);d.text((a[0],a[1]),o['tur'],fill=(150,70,0,255),font=f);d.ellipse([a[0]-2,a[1]-2,a[0]+2,a[1]+2],fill=(255,120,0,255))
for c in json.load(open(A+'kam_c.json')):
    x=c['e']*.35;z=-c['n']*.35
    if not(x0<x<x1 and z0<z<z1): continue
    a=P(x,z);y=math.radians(c['yon'])
    for da in (-55,0,55):
        yy=y+math.radians(da); r=30
        b=P(x+math.sin(yy)*r,z-math.cos(yy)*r);d.line([a,b],fill=(0,0,255,255),width=2)
    d.text((a[0],a[1]+6),c['ad'],fill=(0,0,255,255),font=f)
for ad,l in seen.items():
    x=sum(p[0] for p in l)/len(l);z=sum(p[1] for p in l)/len(l);a=P(x,z)
    d.text((a[0]-30,a[1]),ad.upper(),fill=(0,0,0,255),font=f)
# izgara
for g in range(int(x0//20*20),int(x1)+1,20):
    a=P(g,z0);d.line([a,P(g,z1)],fill=(0,0,0,40));d.text((a[0]+1,1),str(g),fill=(0,0,0,255),font=f)
for g in range(int(z0//20*20),int(z1)+1,20):
    a=P(x0,g);d.line([a,P(x1,g)],fill=(0,0,0,40));d.text((1,a[1]+1),str(g),fill=(0,0,0,255),font=f)
im.save(out)
