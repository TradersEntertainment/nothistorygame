import sys,math,random,json
sys.path.insert(0,'/tmp/claude-0/s/977169568003/scratchpad/is_b_ara')
from harita import d,S
x0,z0=d['R'][:2];nx=d['nx'];O=(-1660.161,-296.244);X=(-.9506,-.3104);Z=(.3104,-.9506)
def W(lx,lz):return O[0]+X[0]*lx+Z[0]*lz,O[1]+X[1]*lx+Z[1]*lz
def Yl(x,z):
    dx,dz=x-O[0],z-O[1];return -dx*.9506-dz*.3104,dx*.3104-dz*.9506
def oc(lx,lz):
    x,z=W(lx,lz);return d['occ'][int((x-x0)//2)+int((z-z0)//2)*nx]
ob=[]
for q in d['oge']:
    a=Yl(*q['c']);r={'set_sur_onarim_santiyesi':6,'set_multeci_cadirlari':5,'agil':4,'yama_duvar':0,'kulube_bag':2.2,'el_arabasi':1.3,'odun_yigini':1.4,'tas_yigini':1.4,'saman_yigini':1.8,'kuyu':1.6}.get(q['tur'],1.5)
    if r:ob.append((a[0],a[1],r))
for q in d['doku']:
    a=Yl(*q['c']);ob.append((a[0],a[1],max(q['alan'])*.6))
for q in d['ev']:
    a=Yl(*q['c']);ob.append((a[0],a[1],max(q['dm'][0],q['dm'][2])*.6))
CUK=[(7.5,-11.5,1.6),(13,-7,1.4)]
KON=[(2.67,-4.2,3.2)]  # g1 kamerasi
def sb(lx,lz,r,izin=(3,0),n=10):
    for i in range(n):
        for f in(0,.6,1):
            if oc(lx+math.cos(i*6.283/n)*r*f,lz+math.sin(i*6.283/n)*r*f) not in izin:return False
    return all(math.hypot(lx-a,lz-b)>r+c for a,b,c in ob+KON)
def yer(lx,lz,r,en=14,izin=(3,0)):
    b=None
    for i in range(-en*2,en*2+1):
        for j in range(-en*2,en*2+1):
            m=math.hypot(i,j)/2
            if m<=en and(b is None or m<b[0]) and sb(lx+i/2,lz+j/2,r,izin):b=(m,lx+i/2,lz+j/2)
    if b:KON.append((b[1],b[2],r));return b[1],b[2]
    print('YOK',lx,lz,r)
YAPI=[];ESYA=[];rnd=random.Random(3)
# sura yaslanmis barakalar (yolun ve sur dibinin arasinda)
for lz in(-15.5,18.0,35.0):YAPI.append([32.1,lz,0,'baraka',0 if lz<0 else 1]);KON.append((30.8,lz,3))
def grup(ad,lx,lz,yaw,c,r=2.3):
    q=yer(lx,lz,r)
    if q:YAPI.append([q[0],q[1],yaw,ad,c])
    return q
a=grup('barinak',7,-15,-60,0);b=grup('zirhci',9,-9,-40,0,1.5)
c=grup('barinak',2,-16,30,1);e=grup('barinak',0,-20,75,2);f=grup('barinak',4,17,200,1);g_=grup('zirhci',-3,9,120,0,1.5)
def esya(p,lx,lz,yaw,kati,r,ol=1.0,en=6):
    q=yer(lx,lz,r,en)
    if q:ESYA.append([p,round(q[0],1),round(q[1],1),yaw,kati,ol])
if a:
    for i in range(3):esya('esya_cuval_a' if i<2 else 'esya_cuval_b',a[0]+2.6,a[1]+i*.8,rnd.randrange(360),False,.45,1.1)
    esya('esya_kup_dik',a[0]-2.4,a[1]+1.6,0,True,.45,1.1);esya('esya_kup_dik',a[0]-2.6,a[1]+2.5,40,True,.45,.95)
if b:
    esya('esya_kiris_a',b[0]+1.8,b[1]+1.6,70,False,1.2);esya('esya_mesale_ayak',b[0]+2.3,b[1]-1.7,0,True,.4);esya('esya_sepet_a',b[0]-1.8,b[1]+.8,0,False,.35,1.2)
if c:
    esya('esya_bez_mavi',c[0]+2.2,c[1]+2,30,False,.8);esya('esya_bez_kirmizi',c[0]-2.2,c[1]+2.2,80,False,.8);esya('esya_kup_dik',c[0]+2.6,c[1]-1.4,0,True,.45)
if e:esya('esya_kup_a',e[0]+2.4,e[1]+1,0,False,.5,1.2);esya('esya_mesale_ayak',e[0]+2.2,e[1]-2,0,True,.4)
esya('esya_araba_a',-9,-10,25,True,1.7,1.25);esya('esya_araba_a',8,26,200,True,1.7,1.25);esya('esya_teker_yatik',-8,-6,0,False,.8,1.1)
for i in range(14):
    t=rnd.random()*6.283;u=rnd.uniform(10,40)
    esya(rnd.choice(['esya_tas_d','esya_tas_f','esya_tahta_b','esya_tas_d']),u*math.cos(t),u*math.sin(t),rnd.randrange(360),False,.7,round(rnd.uniform(1.2,2.0),2))
def bic(l,n):return '\n'.join('\t'+', '.join(json.dumps(q,ensure_ascii=False)for q in l[i:i+n])+',' for i in range(0,len(l),n))
t=open(S+'/is_b_ara/ozel_romanos_ici.sablon').read().replace('#YAPI#',bic(YAPI,4)).replace('#ESYA#',bic(ESYA,4))
open(S+'/is_b/scripts/world/ist/semt/ozel_romanos_ici.gd','w').write(t);print(YAPI,len(ESYA))
