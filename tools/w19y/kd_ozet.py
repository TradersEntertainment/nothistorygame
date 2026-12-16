# kol_dinamik CSV özeti (b/ozet.py'den): faz başına hız, anim, oynatma hızı, kol salınımı, periyot, el sıçraması,
# walk<->run geçiş sayısı, Hip yer aralığı; '_dur'/'_ani'/'_yav' fazlarında dirsek iniş süresi.
import csv,sys,math,collections
def ozet(p):
    r=list(csv.DictReader(open(p)))
    fz=collections.OrderedDict()
    for x in r: fz.setdefault(x['faz'],[]).append(x)
    print('##',p)
    onceki=None
    for k,v in fz.items():
        v2=v[len(v)//4:] if len(v)>20 else v
        def rng(c,vv=v2):
            a=[float(x[c]) for x in vv]; return min(a),max(a)
        Lf=rng('Lflex');Rf=rng('Rflex');Le=rng('Lel');Re=rng('Rel');La=rng('Labd');Ra=rng('Rabd')
        hiz=rng('hiz'); w2=rng('w2'); hx=rng('hipx')
        anims=collections.Counter(x['anim'] for x in v2)
        gec=sum(1 for i in range(1,len(v)) if v[i]['anim']!=v[i-1]['anim'] and {v[i]['anim'],v[i-1]['anim']}<={'walk','run'})
        def per(c):
            a=[float(x[c]) for x in v2]; m=sum(a)/len(a)
            zc=sum(1 for i in range(1,len(a)) if (a[i-1]-m)*(a[i]-m)<0)
            d=float(v2[-1]['t'])-float(v2[0]['t']); return 2*d/zc if zc else float('nan')
        mj=0
        for i in range(1,len(v)):
            for y in 'LR':
                d=math.dist([float(v[i][y+'hx']),float(v[i][y+'hy']),float(v[i][y+'hz'])],[float(v[i-1][y+'hx']),float(v[i-1][y+'hy']),float(v[i-1][y+'hz'])])
                mj=max(mj,d)
        # yanal uzaklık (elin gövde yanından), en az
        lz=min(min(float(x['Lhz']),float(x['Rhz'])) for x in v2)
        ek=''
        if k.endswith(('_yav','_ani','dur2','_dur')):
            # dirsek inişi: önceki fazın son dirseğinden bu fazın son 0,3 sn ortalamasına; %90->%10 arası süre
            for y in 'LR':
                a=[(float(x['t']),float(x[y+'el'])) for x in v]
                e0=a[0][1]; e1=sum(q[1] for q in a[-18:])/18.0
                if abs(e0-e1)<5: continue
                t90=next((t for t,e in a if abs(e-e1)<=0.9*abs(e0-e1)),None); t10=next((t for t,e in a if abs(e-e1)<=0.1*abs(e0-e1)),None)
                ek+=' %sel %.0f->%.0f t(90->10)=%s'%(y,e0,e1,'%.2f'%(t10-t90) if (t10 and t90) else 'na')
        print(f"{k:9s} v={rng('v')[0]:.2f}-{rng('v')[1]:.2f} anim={dict(anims)} gec={gec} hiz={hiz[0]:.2f}-{hiz[1]:.2f} w2={w2[0]:.1f}-{w2[1]:.1f} "
              f"Lfl={Lf[0]:.0f}..{Lf[1]:.0f}(pp{Lf[1]-Lf[0]:.0f}) Rfl={Rf[0]:.0f}..{Rf[1]:.0f}(pp{Rf[1]-Rf[0]:.0f}) "
              f"abd L{La[0]:.0f}..{La[1]:.0f} R{Ra[0]:.0f}..{Ra[1]:.0f} el L{Le[0]:.0f}..{Le[1]:.0f} R{Re[0]:.0f}..{Re[1]:.0f} "
              f"perL={per('Lflex'):.2f} perR={per('Rflex'):.2f} hipx={hx[0]:.3f}..{hx[1]:.3f} yan_min={lz:.3f} el/kare={mj:.3f}{ek}")
for p in sys.argv[1:]: ozet(p)
