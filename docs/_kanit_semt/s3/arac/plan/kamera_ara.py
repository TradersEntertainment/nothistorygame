# Göz kamerası arayıcı: kimlik parçalarını en çok gören, önü açık, ayakta durulabilir nokta. v2 metresi.
import json,math,re,sys,collections
S='/tmp/claude-0/s/883452612122/scratchpad/'; D='/home/user/nothistorygame/'
V=json.load(open(S+'plan/veri.json')); YOL=json.load(open(S+'plan/yol.json'))
t=open(D+'scripts/world/ist/semt/yer_s3.gd').read()
rec=[]
for m in re.finditer(r'\{"id": "s3_([a-z_]+?)_?(\d*)", "semt": "([^"]+)", "e": ([-\d.]+), "n": ([-\d.]+), "donus_y": ([-\d.]+), "parca": "([^"]+)"',t):
    rec.append((m[1],float(m[4])*.35,-float(m[5])*.35,m[7]))
AGIR={ # semt: [(desen, ağırlık)]
"hormisdas":[("kiyi_batik",6),("kiyi_baraka",3),("kiyi_agsehpa",3),("kayik",2),("kamis|saz",2),("sergios",5),("kiyi_deniz",1)],
"kontoskalion":[("zanaat_yag",4),("esya_kutuk|esya_kiris|esya_tahta",2),("kayik|kiyi_cekek",4),("vinc",4),("zanaat",2),("kiyi_",2)],
"vlanga":[("zanaat_harc",4),("avlu_ip",4),("dut",1.5),("esya_bez",3),("gergi",3),("myrelaion",6)],
"aksaray":[("dut|sogut",2),("su_",3),("zanaat",3),("bous",5),("ot_|saz",.5)],
"xerolophos":[("arkadius",8),("bag_kuru",2),("omca|asma",1.5),("badem",1.5),("koy_",3)],
"mokios":[("mokios",7),("bostan",1.5),("su_",3),("incir|kapari",1),("merdiven",2)],
"altin_kapi":[("bostan",2),("servi",3),("su_",2),("koy_",2),("kale|kilise",3),("cit",1)],
"langa":[("bostan",1.5),("su_",3),("cardak|baraka|bekci",3),("marul|lahana|sebze",1)],
"psamathia":[("asma|bag_",1.5),("koy_|kiyi_baraka",3),("kiyi_agsehpa",3),("balik",3),("kayik",3),("nar",1.5),("peribleptos",6)],
"sur_dibi":[("kiyi_agsehpa",3),("kiyi_baraka|koy_",3),("kayik",3),("mesale|kasa",1)],
"kyparission":[("servi",1.2),("dini_mezar|dini_lahit",1.5),("kilise|pege",7),("dini_",2),("erik|badem",2),("koy_",2)],
"studios":[("dini_",2.5),("zeytin",1.5),("bostan",1.5)],
"sfendone":[("zanaat",5),("incir",2),("araba|teker",2)]}
EK={"studios":[(-1528.8,472.8,14,20)],"xerolophos":[(-1196.65,237.3,20,25)],"altin_kapi":[(-1697,560,14,20)]}
def kutular(v):
    n=int(v["yari"]//5)*2+1; cx,cz=v["ort"]
    def h(x,z):
        i=min(max(round((x-cx)/5)+n//2,0),n-1); j=min(max(round((z-cz)/5)+n//2,0),n-1); return v["h"][j*n+i]
    L=[]; T=[]
    for x,y,z,tur,sek,bx,bz in v["kutu"]:
        s=sek.split(":",1)[1].split(",") if ":" in sek else sek.split(",")
        try: s=[float(q)/1000 for q in s]
        except ValueError: continue
        if len(s)==3: w,hh,dd=s
        elif len(s)==2: w=dd=2*s[0]; hh=s[1]
        else: continue
        ust=y+hh/2-h(x,z); alt=y-hh/2-h(x,z)
        if ust<1.3: continue
        ax=[float(q)/1000 for q in bx.split(",")]; az=[float(q)/1000 for q in bz.split(",")]
        (T if alt>1.7 else L).append((x,z,ax[0],ax[2],az[0],az[2],w/2,dd/2,ust))
    return L,h,T
def ara(ad,kac=3):
    v=V[ad]; L,h,T=kutular(v); cx,cz=v["ort"]; R=v["yari"]
    H=collections.defaultdict(list)
    for q in L:
        r=math.hypot(q[6],q[7])
        for i in range(int((q[0]-r)//8),int((q[0]+r)//8)+1):
            for j in range(int((q[1]-r)//8),int((q[1]+r)//8)+1): H[(i,j)].append(q)
    def dolu(x,z,pay=0.0):
        for q in H.get((int(x//8),int(z//8)),()):
            dx,dz=x-q[0],z-q[1]
            if abs(dx*q[2]+dz*q[3])<q[6]+pay and abs(dx*q[4]+dz*q[5])<q[7]+pay: return q[8]
        return 0
    def cati(x,z,pay=1.5):                    # saçak, revak, çardak altında durma
        return any(abs((x-q[0])*q[2]+(z-q[1])*q[3])<q[6]+pay and abs((x-q[0])*q[4]+(z-q[1])*q[5])<q[7]+pay for q in T)
    def isin(x,z,a,m):
        s=1.0
        while s<m:
            if dolu(x+math.cos(a)*s,z+math.sin(a)*s): return s
            s+=0.7
        return m
    P=[]
    for r in rec:
        if r[0]!=ad: continue
        w=max([g for d,g in AGIR.get(ad,[]) if re.search(d,r[3])] or [0.25]); P.append((r[1],r[2],w,3.0,r[3]))
    for x,z,w,hy in EK.get(ad,[]): P.append((x,z,w,hy,"eser"))
    out=[]
    x=cx-R+4
    while x<cx+R-4:
        z=cz-R+4
        while z<cz+R-4:
            z+=2.5
            if h(x,z)<0.4 or dolu(x,z,1.6) or cati(x,z): continue
            if any(math.hypot(p[0]-x,p[1]-z)<(5.5 if re.search('servi|incir|dut|koy_|hucre|zanaat|badem|erik|nar_|zeytin|kiyi_b|arkadius',p[4]) else 2.4) for p in P): continue
            yak=[p for p in P if 3<math.hypot(p[0]-x,p[1]-z)<48]
            if len(yak)<2: continue
            I=[isin(x,z,i*math.pi/36,48) for i in range(72)]
            for y in range(0,72,3):
                pu=0; g=collections.Counter()
                fov=[I[(y+k)%72] for k in range(-10,11)]
                yakin=sum(1 for q in fov if q<7)/21; 
                if yakin>0.34: continue
                ya=y*math.pi/36
                for px,pz,w,hy,pn in yak:
                    dx,dz=px-x,pz-z; m=math.hypot(dx,dz); a=math.atan2(dz,dx); f=(a-ya+math.pi)%(2*math.pi)-math.pi
                    if abs(f)>0.80: continue
                    if I[round(a/(math.pi/36))%72]<m-1.6 and hy<8: continue
                    g[pn]+=1; pu+=w*(1.0 if m<18 else 18/m)*(1.0 if abs(f)<0.5 else .6)/(1+0.45*(g[pn]-1))
                pu*=1-yakin; pu*=0.8+0.2*min(1,sum(fov)/21/25)
                out.append((pu,x,z,ya,dict(g)))
        x+=2.5
    out.sort(key=lambda q:-q[0]); sec=[]
    for o in out:
        if all(math.hypot(o[1]-s[1],o[2]-s[2])>14 or abs((o[3]-s[3]+math.pi)%(2*math.pi)-math.pi)>1.5 for s in sec): sec.append(o)
        if len(sec)>=kac: break
    return sec,h
for ad in sys.argv[1:]:
    s,h=ara(ad)
    for pu,x,z,ya,g in s:
        bx,bz=x+math.cos(ya)*18,z+math.sin(ya)*18
        print(ad,round(pu,1),'goz',[round(x/.35,1),round(-z/.35,1)],'bak',[round(bx/.35,1),round(-bz/.35,1)],'h',round(h(x,z),1),round(h(bx,bz),1),dict(sorted(g.items(),key=lambda q:-q[1])[:7]))
