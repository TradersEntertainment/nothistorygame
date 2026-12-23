import json,math
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/977169568003/scratchpad/'
d=json.load(open(S+'is_d_veri.json'))
kam=json.load(open(S+'is_d_kam.json'))
kam=kam if isinstance(kam,list) else kam.get('kare',kam)
R={0:(225,225,215),1:(190,175,150),2:(200,190,170),3:(150,90,80),4:(90,90,90),5:(230,210,150),6:(180,200,150)}
O=6
for ad,a in d['alan'].items():
    x0,z0,w,h=a['rect']; im=Image.new('RGB',(int(w*O),int(h*O)),(255,255,255)); dr=ImageDraw.Draw(im)
    P=lambda x,z:((x-x0)*O,(z-z0)*O)
    for j,s in enumerate(a['occ']):
        for i,c in enumerate(s):
            dr.rectangle([i*2*O,j*2*O,(i+1)*2*O,(j+1)*2*O],fill=R.get(int(c),(255,0,0)))
    for e in a['ev']:
        hi,cx,cz,yw,v,t,dx,dy,dz=e[:9]
        c,s=math.cos(yw),math.sin(yw)
        pts=[P(cx+lx*c+lz*s,cz-lx*s+lz*c) for lx,lz in((-dx/2,-dz/2),(dx/2,-dz/2),(dx/2,dz/2),(-dx/2,dz/2))]
        dr.polygon(pts,outline=(120,30,30),fill=(205,150,120)); 
        fx,fz=cx+s*dz/2,cz+c*dz/2; dr.line([P(cx,cz),P(fx,fz)],fill=(0,0,0))
        dr.text(P(cx,cz),str(hi),fill=(0,0,0))
    for st in a['street']:
        if len(st['pts'])>1: dr.line([P(*p) for p in st['pts']],fill=(0,0,255) if 'ese' in str(st['ad']) else (120,120,255),width=2)
    for id,e in d['eser'].items():
        x,y,z=e['pos']; yw=math.radians(e['yaw']); c,s=math.cos(yw),math.sin(yw)
        for q in e['carp']:
            if q[0]!='k' or len(q)<4: continue
            (sx,sy,sz),(px,py,pz),(rx,ry,rz)=q[1:4]
            a2=math.radians(ry); c2,s2=math.cos(a2),math.sin(a2)
            pts=[]
            for lx,lz in((-sx/2,-sz/2),(sx/2,-sz/2),(sx/2,sz/2),(-sx/2,sz/2)):
                ax,az=px+lx*c2+lz*s2,pz-lx*s2+lz*c2
                pts.append(P(x+ax*c+az*s,z-ax*s+az*c))
            dr.polygon(pts,outline=(0,120,0) if sy<1 else (0,60,160))
        dr.text(P(x,z),id,fill=(200,0,200)); dr.ellipse([P(x,z)[0]-3,P(x,z)[1]-3,P(x,z)[0]+3,P(x,z)[1]+3],fill=(255,0,255))
    for k in kam:
        kk=k if isinstance(k,dict) else kam[k]
        e_,n_=(kk['e'],kk['n']) if 'e' in kk else (kk['x']/0.35,-kk['z']/0.35)
        x,z=e_*0.35,-n_*0.35
        yo=math.radians(kk.get('yon',kk.get('aci',0)))
        X,Y=P(x,z); dr.ellipse([X-4,Y-4,X+4,Y+4],fill=(255,0,0))
        for da in(-0.6,0.6): dr.line([(X,Y),(X+math.sin(yo+da)*60,Y-math.cos(yo+da)*60)],fill=(255,0,0),width=2)
        dr.text((X+6,Y),kk.get('ad','?'),fill=(255,0,0))
    # ızgara 20 m
    for g in range(0,int(w)+1,20): dr.text((g*O,0),str(int(x0+g)),fill=(0,0,0)); dr.line([(g*O,0),(g*O,h*O)],fill=(210,210,210))
    for g in range(0,int(h)+1,20): dr.text((0,g*O),str(int(z0+g)),fill=(0,0,0)); dr.line([(0,g*O),(w*O,g*O)],fill=(210,210,210))
    im.save(S+f'is_d_h_{ad}.png'); print(ad,im.size,len(a['ev']))
