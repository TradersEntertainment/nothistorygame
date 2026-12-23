import json,math,sys
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/977169568003/scratchpad'
d=json.load(open(S+'/is_b_dok.json'))
x0,z0,w,h=d['R']; K=4
def harita(rx,rz,rw,rh,K,out,ekstra=None):
    im=Image.new('RGB',(int(rw*K),int(rh*K)),(60,60,60)); dr=ImageDraw.Draw(im)
    P=lambda x,z:((x-rx)*K,(z-rz)*K)
    renk={0:(120,150,90),1:(190,170,130),2:(150,90,70),3:(90,90,110),4:(40,40,60),5:(150,170,60),6:(200,190,160)}
    nx,nz=d['nx'],d['nz']
    for j in range(nz):
        for i in range(nx):
            x=x0+i*2; z=z0+j*2
            if rx<=x<rx+rw and rz<=z<rz+rh:
                c=list(renk.get(d['occ'][j*nx+i],(255,0,255)))
                H=d['h'][j*nx+i]; f=1.0-0.12*((int(H)%2))
                a=P(x,z); dr.rectangle([a[0],a[1],a[0]+2*K,a[1]+2*K],fill=tuple(int(v*f) for v in c))
    # semt sinirlari
    for j in range(nz-1):
        for i in range(nx-1):
            k=j*nx+i; x=x0+i*2; z=z0+j*2
            if d['mah'][k]!=d['mah'][k+1]: a=P(x+2,z); dr.line([a,(a[0],a[1]+2*K)],fill=(255,0,0))
            if d['mah'][k]!=d['mah'][k+nx]: a=P(x,z+2); dr.line([a,(a[0]+2*K,a[1])],fill=(255,0,0))
    def kutu(c,yaw,a,b,col,fill=None):
        cs,sn=math.cos(yaw),math.sin(yaw)
        pts=[]
        for u,v in((-a/2,-b/2),(a/2,-b/2),(a/2,b/2),(-a/2,b/2)):
            pts.append(P(c[0]+u*cs+v*sn,c[1]-u*sn+v*cs))
        dr.polygon(pts,outline=col,fill=fill)
    for e in d['ev']: kutu(e['c'],e['yaw'],e['dm'][0],e['dm'][2],(60,20,10),(170,80,60))
    for q in d['doku']:
        kutu(q['c'],q['yaw'],q['alan'][0],q['alan'][1],(0,0,255)); a=P(*q['c']); dr.text(a,q['tur'],fill=(0,0,255))
    for q in d['oge']:
        a=P(*q['c']); dr.ellipse([a[0]-3,a[1]-3,a[0]+3,a[1]+3],fill=(255,120,0)); dr.text((a[0]+3,a[1]-4),q['tur'][:9],fill=(90,40,0))
    for q in d['meydan']: a=P(*q['c']); dr.ellipse([a[0]-9*K,a[1]-9*K,a[0]+9*K,a[1]+9*K],outline=(255,255,255))
    for q in d['agac']: a=P(*q); dr.ellipse([a[0]-2,a[1]-2,a[0]+2,a[1]+2],fill=(0,70,0))
    cam=json.load(open('/home/user/nothistorygame/docs/_kanit_semt/s1/kamera.json'))
    for c in cam:
        x,z=c['e']*0.35,-c['n']*0.35
        if rx<=x<rx+rw and rz<=z<rz+rh:
            a=P(x,z)
            for off in(-35,35) if c.get('fov',70)==70 else ():
                t=math.radians(c['yon']+off); dr.line([a,P(x+45*math.sin(t),z-45*math.cos(t))],fill=(255,0,255),width=2)
            dr.text(a,c['ad'],fill=(255,255,0))
    for X in range(int(rx//50*50),int(rx+rw),50): a=P(X,rz); dr.line([a,(a[0],a[1]+6)],fill=(255,255,255)); dr.text((a[0]+2,2),str(X),fill=(255,255,255))
    for Z in range(int(rz//50*50),int(rz+rh),50): a=P(rx,Z); dr.line([a,(a[0]+6,a[1])],fill=(255,255,255)); dr.text((2,a[1]+2),str(Z),fill=(255,255,255))
    if ekstra: ekstra(dr,P,kutu)
    im.save(out)
if __name__=='__main__':
    harita(-1730,-620,500,420,4,S+'/is_b_ara/h1.png')
    harita(-1720,-400,200,200,8,S+'/is_b_ara/h2.png')
