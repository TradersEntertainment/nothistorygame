exec(open('/tmp/claude-0/s/752809200498/scratchpad/kol_en.py').read().split('for ad in')[0])
ad=sys.argv[1]
j,acc=oku(R+ad+'.glb'); sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
print(nm)
V=[];J=[];W=[];F=[];o=0
for n in N:
    if 'mesh' in n and 'skin' in n:
        for p in j['meshes'][n['mesh']]['primitives']:
            a=p['attributes']; v=acc(a['POSITION']); V.append(v); J.append(acc(a['JOINTS_0'])); w=acc(a['WEIGHTS_0']).astype(float); W.append(w/w.sum(1,keepdims=True)); F.append(acc(p['indices']).reshape(-1,3)+o); o+=len(v)
V=np.concatenate(V).astype(float);J=np.concatenate(J);W=np.concatenate(W);F=np.concatenate(F)
print(len(V),len(F))
from PIL import Image,ImageDraw
fa=np.array(['Forearm' in n or 'Hand' in n for n in nm]); ua=np.array(['Upperarm' in n for n in nm]); cl=np.array(['Clavicle' in n for n in nm])
c=np.stack([(W*fa[J]).sum(1),(W*ua[J]).sum(1),(W*cl[J]).sum(1)],1).clip(0,1)
im=Image.new('RGB',(2100,760),(110,110,110)); dr=ImageDraw.Draw(im)
def ciz(ox,h,v,d,sg):
    P=np.stack([ox+h*650,740-v*650+0],1); z=(V[F]@np.eye(3)[d]).mean(1)*sg
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; L=0.45+0.55*np.abs(n[:,d])
    for i in np.argsort(z):
        if n[i,d]*sg<0: continue
        col=(c[F[i]].mean(0)*200+55)*L[i]; dr.polygon([tuple(P[k]) for k in F[i]],fill=tuple(int(x) for x in col))
ciz(350,-V[:,2],V[:,1],0,-1); ciz(1050,V[:,2],V[:,1],0,1); ciz(1750,V[:,2],V[:,0]+0.6,1,1)
im.save('/tmp/claude-0/s/752809200498/scratchpad/st/pel_%s.png'%ad)
