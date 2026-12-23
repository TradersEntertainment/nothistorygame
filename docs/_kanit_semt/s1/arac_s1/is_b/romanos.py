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
AL=(-1714.4,-332.4,-1667.6,-253.6)
def disi(lx,lz,r):
    x,z=W(lx,lz);return x+r<AL[0] or x-r>AL[2] or z+r<AL[1] or z-r>AL[3]
CUK=[(7.5,-11.5,1.6),(13,-7,1.4)]
KON=[(2.67,-4.2,3.2)]  # g1 kamerasi
def sb(lx,lz,r,izin=(3,0),n=10):
    for i in range(n):
        for f in(0,.6,1):
            if oc(lx+math.cos(i*6.283/n)*r*f,lz+math.sin(i*6.283/n)*r*f) not in izin:return False
    return all(math.hypot(lx-a,lz-b)>r+c for a,b,c in ob+KON)
def yer(lx,lz,r,en=14,izin=(3,0),dis=True):
    b=None
    for i in range(-en*2,en*2+1):
        for j in range(-en*2,en*2+1):
            m=math.hypot(i,j)/2
            if m<=en and(b is None or m<b[0]) and(not dis or disi(lx+i/2,lz+j/2,r+.4))and sb(lx+i/2,lz+j/2,r,izin):b=(m,lx+i/2,lz+j/2)
    if b:KON.append((b[1],b[2],r));return b[1],b[2]
    print('YOK',lx,lz,r)
YAPI=[];ESYA=[];rnd=random.Random(3)
# sura yaslanmis barakalar (yolun ve sur dibinin arasinda)
for lz in(35.0,43.0,51.0,-63.0,-71.0):
    o=[oc(32.1+u,lz+v)for u in(-3,-1.5,0)for v in(-3,0,3)]
    print('baraka',lz,o,disi(32.1,lz,4.2))
    if all(q in(3,0)for q in o)and disi(32.1,lz,4.2):YAPI.append([32.1,lz,0,'baraka',len(YAPI)%2]);KON.append((30.8,lz,3))
def grup(ad,lx,lz,yaw,c,r=2.3):
    q=yer(lx,lz,r)
    if q:YAPI.append([q[0],q[1],yaw,ad,c])
    return q
EVP=[]
for q in d['ev']:
    if math.hypot(q['c'][0]-O[0],q['c'][1]-O[1])<90:EVP.append((q['c'][0],q['c'][1],q['yaw'],q['dm'][0]/2,q['dm'][2]/2))
def dik(x,z,y,x0_,x1_,z0_,z1_,pay=.35):
    c,s_=math.cos(y),math.sin(y);o=[]
    n=int((x1_-x0_+2*pay)/.4)+2;m=int((z1_-z0_+2*pay)/.4)+2
    for i in range(n):
        for j in range(m):
            u=x0_-pay+(x1_-x0_+2*pay)*i/(n-1);v=z0_-pay+(z1_-z0_+2*pay)*j/(m-1)
            o.append((x+c*u+s_*v,z-s_*u+c*v))
    return o
BOS=[]  # yerlesenlerin noktalari
def uyar(P_):
    a=[p[0]for p in P_];b=[p[1]for p in P_]
    if not(max(a)<AL[0] or min(a)>AL[2] or max(b)<AL[1] or min(b)>AL[3]):return False
    for x,z in P_:
        if d['occ'][int((x-x0)//2)+int((z-z0)//2)*nx] not in(0,3):return False
        if math.hypot(x-CAMW[0],z-CAMW[1])<3.6:return False
        for a_,b_,y,L,D in EVP:
            dx,dz=x-a_,z-b_;c,s_=math.cos(y),math.sin(y)
            if abs(dx*c-dz*s_)<L+.3 and abs(dx*s_+dz*c)<D+.3:return False
        l=Yl(x,z)
        if any(math.hypot(l[0]-a_,l[1]-b_)<r_*.9 for a_,b_,r_ in ob):return False
        if any(math.hypot(x-a_,z-b_)<.55 for a_,b_ in BOS):return False
    return True
CAMW=W(2.67,-4.2)
IZ={'barinak':(-1.15,1.15,-1.6,1.6),'zirhci':(-1.5,1.45,-.53,.25)}
def koy2(ad,lx,lz,yaw,c,en=24):
    b=None
    for i in range(-en*2,en*2+1):
        for j in range(-en*2,en*2+1):
            m=math.hypot(i,j)/2
            if m>en:continue
            for dy in(0,20,-20,40,-40,60,-60,90):
                mm=m+abs(dy)*.03
                if b is not None and mm>=b[0]:continue
                x,z=W(lx+i/2,lz+j/2);P_=dik(x,z,math.radians(71.92+yaw+dy),*IZ[ad])
                if uyar(P_):b=(mm,lx+i/2,lz+j/2,yaw+dy,P_)
    if not b:print('YOK',ad,lx,lz);return None
    BOS.extend(b[4]);YAPI.append([b[1],b[2],b[3],ad,c]);KON.append((b[1],b[2],1.7))
    w=W(b[1],b[2]);print(ad,b[1:4],'uz=%.1f yon=%d'%(math.dist(w,CAMW),math.degrees(math.atan2(w[0]-CAMW[0],-(w[1]-CAMW[1])))%360))
    return b[1],b[2]
DOLU=('esya_cuval_a','esya_cuval_b','esya_sepet_a','esya_kup_a')
b=koy2('zirhci',0,-14,-40,0);a=koy2('barinak',0,-22,-60,0);c=koy2('barinak',-2,-30,30,1);e=koy2('barinak',0,12,75,2);f=koy2('barinak',0,30,200,1);g_=koy2('zirhci',0,20,120,0)
SAN=[]
def sancak(lx,lz,t,en=12):
    b_=None
    for i in range(-en*2,en*2+1):
        for j in range(-en*2,en*2+1):
            m=math.hypot(i,j)/2;x,z=W(lx+i/2,lz+j/2)
            if(b_ is None or m<b_[0])and uyar(dik(x,z,0,-.1,.1,-.1,.1,.3)):b_=(m,lx+i/2,lz+j/2,x,z)
    if b_:
        SAN.append([b_[1],b_[2],t]);BOS.append((b_[3],b_[4]));KON.append((b_[1],b_[2],.5))
        print('sancak',b_[1:3],'yon=%d'%(math.degrees(math.atan2(b_[3]-CAMW[0],-(b_[4]-CAMW[1])))%360))
sancak(30,-59,0);sancak(30,39,1);sancak(4,-18,0);sancak(-1.6,6.6,1)
def esya(p,lx,lz,yaw,kati,r,ol=1.0,en=6):
    q=yer(lx,lz,r,en,dis=kati or p in DOLU)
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
t=open(S+'/is_b_ara/ozel_romanos_ici.sablon').read().replace('#YAPI#',bic(YAPI,4)).replace('#ESYA#',bic(ESYA,4)).replace('#SANCAK#',json.dumps(SAN))
open(S+'/is_b/scripts/world/ist/semt/ozel_romanos_ici.gd','w').write(t);print(YAPI,len(ESYA))
