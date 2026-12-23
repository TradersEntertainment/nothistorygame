import sys,re,glob,os
import numpy as np
src=open('/tmp/claude-0/s/752809200498/scratchpad/kol_en.py').read(); exec(src[:src.index('for ad in sys.argv')])
g=open('/home/user/nothistorygame/scripts/npc/g_deri.gd').read()
en={m[0]:float(m[1]) for m in re.findall(r'"(\w+)": (1\.\d+)',g[g.index('const EN_MODEL'):g.index('const SIVIL_META')])}
ask=re.findall(r'"(\w+)"',g[g.index('const ASKER_MODEL'):g.index('const EN_INCE_MODEL')]); ince=re.findall(r'"(\w+)"',g[g.index('const EN_INCE_MODEL'):g.index('const EN_KOL_YOK')])
top=[]
for f in sorted(glob.glob(R+'*.glb')):
    ad=os.path.basename(f)[:-4]
    try: j,acc=oku(R+ad+'.glb')
    except Exception as e: continue
    if not j.get('skins'): continue
    sk=j['skins'][0]; N=j['nodes']; nm=[N[i].get('name','') for i in sk['joints']]
    if 'L_Upperarm' not in nm: continue
    ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); P={n:np.linalg.inv(ibm[k])[:3,3] for k,n in enumerate(nm)}
    V=[];J=[];W=[]
    for n in N:
        if 'mesh' in n and 'skin' in n:
            for p in j['meshes'][n['mesh']]['primitives']:
                a=p['attributes']; V.append(acc(a['POSITION'])); J.append(acc(a['JOINTS_0'])); w=acc(a['WEIGHTS_0']).astype(float); W.append(w/np.maximum(w.sum(1,keepdims=True),1e-9))
    V=np.concatenate(V).astype(float);J=np.concatenate(J);W=np.concatenate(W); boy=(P['Head'][1]-V[:,1].min())/0.86
    o={}
    for s_,(a,b) in {'u':('Upperarm','Forearm'),'o':('Forearm','Hand')}.items():
        for y in 'LR':
            m=np.array([n.startswith(y+'_'+a) for n in nm]); w=(W*m[J]).sum(1); s=w>0.6; A=P[y+'_'+a]; d=P[y+'_'+b]-A; L=np.linalg.norm(d); d/=L
            q=V[s]-A; t=q@d/L; r=q-np.outer(t*L,d); e1=np.cross(d,[0,0,1.]); e1/=np.linalg.norm(e1); e2=np.cross(d,e1)
            hw=[]
            for tb in range(4):
                k=(t>0.2+tb*0.15)&(t<=0.35+tb*0.15)
                if k.sum()<4: continue
                for an in range(4):
                    x=r[k]@(np.cos(an*np.pi/4)*e1+np.sin(an*np.pi/4)*e2); hw.append((x.max()-x.min())/2)
            o[s_+y]=np.median(hw)/boy if hw else 0
    e=0.92 if ad in ince else (max(1.29,en.get(ad,0)) if ad in ask else en.get(ad,1.15))
    top.append((max(o['uL'],o['uR'])*e,ad,e,o))
top.sort(reverse=True)
for t in top[:26]+[x for x in top if x[1] in('nihat','buro_riza','hikmet','theodoros','osm_ulema','hamal','fatih','tolga','saniye')]: print('%-20s en %.2f son_ust %.3f  '%(t[1],t[2],t[0]),' '.join('%s %.3f'%x for x in t[3].items()))
print(len(top),'ortanca son üst',np.median([t[0] for t in top]).round(3))
