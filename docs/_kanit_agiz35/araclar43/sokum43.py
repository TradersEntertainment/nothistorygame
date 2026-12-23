# sokum43.py <kalıp>: yamalı GLB sökülünce yamasız özgünle (ozg/ ya da ek2/) aynı mı; eski köşelerin yamalı dosyadaki farkı nerede
import sys; K=sys.argv[1]; sys.path.insert(0,'/home/user/nothistorygame/tools/agiz35'); sys.argv=['yama.py']
import yama, json, os, numpy as np
SP='/tmp/claude-0/s/980901168020/scratchpad/'; AY=json.load(open('/home/user/nothistorygame/tools/agiz35/ayar.json'))
def oku(y,sok):
    r=yama.sok(y) if sok else yama.oku2(y); j,b=r[0],r[1]; p=j['meshes'][0]['primitives'][0]
    d={k:yama.acc(j,b,i) for k,i in p['attributes'].items()}; d['I']=yama.acc(j,b,p['indices']).astype(np.int64); return d,len(j['nodes'])
from glb import oku as ho
yama.oku2=ho
for m in AY:
    if m[0]=='_' or not os.path.exists(K%m): continue
    o=SP+('ozg/' if os.path.exists(SP+'ozg/%s.glb'%m) else 'ek2/')+m+'.glb'
    a,na=oku(o,True); y,ny=oku(K%m,True); f=[k for k in a if not np.array_equal(a[k],y[k])]; h,_=oku(K%m,False); n=len(a['POSITION']); g=[]
    for k in a:
        if k=='I': continue
        q=np.nonzero((h[k][:n]!=a[k]).reshape(n,-1).any(1))[0]
        if len(q): t=(a['POSITION'][q,1]-AY[m]['y0'])*1e3; s=np.abs(a['POSITION'][q,2]-AY[m]['z0'])*1e3; g.append('%s %d köşe (t %.0f…%.0f |s|<%.0f)'%(k,len(q),t.min(),t.max(),s.max()))
    print('SOKUM',m,'TAMAM' if not f and na==ny else 'FARK %s %d %d'%(f,na,ny),'| yamalıda değişen eski köşe:',g or 'yok')
