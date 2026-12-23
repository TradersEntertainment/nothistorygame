DIZ=[(-5.25,-1.75,-3.25,3.45),(-3.75,-3.75,3.75,3.75)]
def dolap(x,z,en=40):
    b=None
    for i in range(-en,en+1):
        for j in range(-en,en+1):
            m=math.hypot(i,j)
            if m>en or(b and m>=b[0]):continue
            X_,Z_=x+i,z+j
            if O(X_,Z_)!=0 or dd(X_,Z_)<6:continue
            for yw in range(0,360,20):
                c,q=math.cos(math.radians(yw)),math.sin(math.radians(yw));ok=True
                for a,e,f_,g in DIZ:
                    for u in range(9):
                        for v in range(9):
                            U=a+(f_-a)*u/8;V=e+(g-e)*v/8;px,pz=X_+c*U+q*V,Z_-q*U+c*V
                            if O(px,pz)!=0 or dd(px,pz)<2.2 or any(ic(p,px,pz,.2)for p in P)or any(math.hypot(px-a_,pz-b_)<r_*.8 for a_,b_,r_ in KON)or any(math.hypot(px-a_,pz-b_)<.9 for a_,b_ in AG):ok=False;break
                        if not ok:break
                    if not ok:break
                if ok:b=(m,X_,Z_,yw);break
    if b:KON.append((b[1],b[2],5.0));YL.append(['bostan_dolap',b[1],b[2],b[3],True]);print('dolap',b)
    else:print('YOK dolap',x,z)
for x,z in((-1524,-350),(-1560,-376),(-1474,-352)):dolap(x,z)
for x,z in((-1530,-338),(-1478,-425),(-1580,-430)):koy(YL,'bostan_kulube',x,z,2.6)
for x,z in((-1505,-398),(-1548,-445)):koy(YL,'bostan_kuyu',x,z,2.3)
for x,z in((-1522,-328),(-1470,-395),(-1560,-425),(-1588,-270)):koy(YL,'bostan_gubre',x,z,1.9)
for x,z in((-1408,-328),(-1500,-335),(-1565,-460),(-1482,-318),(-1590,-440)):koy(YL,'koy_samanlik',x,z,3.3)
for x,z in((-1536,-330),(-1500,-425),(-1420,-318)):koy(YL,'bostan_sirik40',x,z,2.2)
for x,z in((-1532,-322),(-1412,-318),(-1470,-300)):koy(YL,'esya_araba_a',x,z,1.6,ol=1.25)
for p in LY:
    if p[0]!='bag' and p[4]*p[5]>=6:
        YL.append(['bostan_korkuluk',round(p[1]+rnd.uniform(-3,3),1),round(p[2]+.4,1),rnd.randrange(360),True])
YL+=cit(LY,lambda p:('bag_kuru60_a',6.4,.55) if p[0]=='bag' else ('bag_dalcit30',3.0,.5))
