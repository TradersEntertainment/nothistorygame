import sys; sys.path.insert(0,'/tmp/claude-0/s/752809200498/scratchpad')
import numpy as np,bpy
from omuz_oyun import D
from omuz_olc import rot
from PIL import Image,ImageDraw
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
from mathutils import Vector
S='/tmp/claude-0/s/752809200498/scratchpad/'
m=D(S+'ag1','fatih'); n=len(m.P)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def axq(ax,t):
    K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K@K
def kur(y,mod,par):
    f=m.pos[y+'Forearm'];u=m.pos[y+'Upperarm'];h=m.pos[y+'Hand'];b=np.linalg.norm(h-f); ek=(f-u)/np.linalg.norm(f-u)+(h-f)/b; ek/=np.linalg.norm(ek)
    d=m.P-f; s=d@ek/b; rv=d-np.outer(s,ek)*b; r=np.linalg.norm(rv,axis=1)/b
    k=(m.kol(y)>.5)&(s<1.05); F=m.F[k[m.F].all(1)]; E=np.vstack([F[:,[0,1]],F[:,[1,2]]]); A=sp.csr_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(n,n)); nc,lab=connected_components(A,False)
    dis=np.zeros(n,bool); ic=np.zeros(n,bool)
    for c in np.unique(lab[k]):
        q=(lab==c)&k
        if q.sum()<15: continue
        (dis if s[q].max()<.7 else ic)[q]=True
    G=lambda nm: sum((m.W[:,m.k[y+x]] for x in nm if y+x in m.k))
    U=G(['Upperarm','UpperarmTwist01','UpperarmTwist02']); Ar=G(['ForearmDirsek']); Fo=G(['Forearm','ForearmTwist01','ForearmTwist02','Hand']+[x[2:] for x in m.k if x.startswith(y) and any(z in x for z in('Thumb','Index','Middle','Ring','Pinky'))])
    top=U+Ar+Fo; on=m.on-(m.on@ek)*ek; on/=np.linalg.norm(on)
    if mod:
        c=np.einsum('ij,j->i',rv,on)/np.maximum(np.linalg.norm(rv,axis=1),1e-9)
        ff=ss(par[0],par[1],c); hs=ss(-.22,0,s); hf=ss(0,.22,s)
        f2=hf*ff*par[2]; u2=(1-hs)+hs*(1-ff)*par[3]; a2=np.clip(1-f2-u2,0,1)
        if par[0]==9: f2=hf*par[1]; u2=1-hs; a2=np.clip(1-f2-u2,0,1)
        if len(par)==7:
            gu0,gu1,ua,f0_,fb,c0,c1=par; F_=ss(c0,c1,c); hs=ss(gu0,gu1,s); f2=ss(0,.25,s)*(fb+(f0_-fb)*F_); u2=np.minimum((1-hs)+hs*(1-F_)*ua,1-f2); a2=1-u2-f2
        for X,v in ((U,u2),(Ar,a2),(Fo,f2)): X[dis]=(v*top)[dis]
    ny=np.cross(m.P[m.F[:,1]]-m.P[m.F[:,0]],m.P[m.F[:,2]]-m.P[m.F[:,0]]); astar=dis[m.F].all(1)&((ny*rv[m.F].mean(1)).sum(1)<0)
    return dict(astar=astar,f=f,u=u,h=h,b=b,ek=ek,U=U,Ar=Ar,Fo=Fo,dis=dis,ic=ic,on=on,y=y,s=s)
def poz(z,bend):
    f,u=z['f'],z['u']; dis=m.sol if z['y']=='L_' else -m.sol
    Ru=rot(f-u,-m.up+.15*dis+.05*m.on); # üst kol sarkık
    # dirsek: ön kol öne
    ax=np.cross(z['ek'],z['on']); ax/=np.linalg.norm(ax); RF=axq(ax,np.radians(bend)); RA=axq(ax,np.radians(bend/2))
    d=m.P-f; kay=(1/np.cos(np.radians(bend/2))-1)*.24*.8*z['b']*(-(z['on']*np.cos(np.radians(bend/2))-z['ek']*np.sin(np.radians(bend/2))))
    Q=z['U'][:,None]*d+z['Ar'][:,None]*(d@RA.T+kay)+z['Fo'][:,None]*(d@RF.T); w=(z['U']+z['Ar']+z['Fo'])[:,None]
    Q=Q+(1-w)*d
    P=(f-u)+Q; P=(w*(P@Ru.T))+(1-w)*(m.P-u)
    return P,Ru@(f-u)
def ciz(P,z,merk,gz,yol):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.use_denoising=False; sc.render.resolution_x=sc.render.resolution_y=420; sc.render.image_settings.file_format='JPEG'
    X=(P-merk)/m.boy; X=np.c_[X@m.sol,-X@m.on,X@m.up]
    asf=z['astar']
    if asf.mean()>0 and (asf.sum()>(z['dis'][m.F].all(1).sum()*.5)): asf=z['dis'][m.F].all(1)&~asf
    for q,rg in ((asf,(.9,.8,.05)),(z['dis'],(.75,.3,.08)),(z['ic'],(.03,.35,.18)),(~(z['dis']|z['ic']),(.35,.35,.37))):
        F=m.F[q] if q is asf else m.F[z['dis'][m.F].all(1)&~asf] if q is z['dis'] else m.F[q[m.F].any(1) if rg[0]<.7 and rg[1]>.34 and rg[2]>.3 else q[m.F].all(1)]; F=F[np.linalg.norm(X[F].mean(1),axis=1)<.3]
        me=bpy.data.meshes.new('m'); me.from_pydata(X.tolist(),[],F.tolist()); me.shade_smooth(); ob=bpy.data.objects.new('o',me); sc.collection.objects.link(ob); mt=bpy.data.materials.new('g'); mt.use_nodes=True; mt.node_tree.nodes['Principled BSDF'].inputs[0].default_value=(*rg,1); me.materials.append(mt)
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.angle=.4; g=Vector(gz).normalized(); co.location=g*.62; co.rotation_euler=(-g).to_track_quat('-Z','Y').to_euler()
    li=bpy.data.lights.new('l','SUN'); li.energy=3; lo=bpy.data.objects.new('l',li); lo.rotation_euler=(.7,.5,.3); sc.collection.objects.link(lo); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.6,1)
    sc.render.filepath=yol; bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    T=[]; ay=[(0,None)]+[(1,eval(x)) for x in sys.argv[3:]]; bend=float(sys.argv[2])
    for y in ('L_','R_'):
        for mod,par in ay:
            z=kur(y,mod,par); P,dk=poz(z,bend); sg=1 if y=='L_' else -1
            for gz in ((sg*1,-.45,.12),(sg*.35,-1,.15)):
                ciz(P,z,dk+.02*m.boy*m.on,gz,S+'st/_z.jpg'); im=Image.open(S+'st/_z.jpg').copy(); ImageDraw.Draw(im).text((5,5),y+str(par),fill=(255,255,0)); T.append(im)
    k=2*len(ay); o=Image.new('RGB',(k*420,len(T)//k*420)); [o.paste(t,((i%k)*420,i//k*420)) for i,t in enumerate(T)]; 
    if o.width>1920: o=o.resize((1920,o.height*1920//o.width))
    o.save(S+'st/%s.jpg'%sys.argv[1],quality=90)
