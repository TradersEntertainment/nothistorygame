# python3 nokta.py "x z r" ... : yol/ev/çarpışma/su durumu ve yükseklik
import json,sys,math
A='/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/'
occ=json.load(open(A+'occ.json'))['occ'];H=json.load(open(A+'h.json'))['h']
K=[]
for f in('ev','duvar','oge'):
    for k in json.load(open(A+f+'.json')):
        if 'k' in k: K.append((k['o'],k['x'],k['k'],f+' '+str(k.get('n',''))))
for it in json.load(open(A+'item.json')):
    for k in it['carp']:
        if 'k' in k: K.append((k['o'],k['x'],k['k'],it['id']))
S={0:'bos',1:'YOL',2:'EV',3:'kiyi',4:'SU',5:'meydan',6:'avlu'}
def d(x,z,p):
    r=[]
    for o,X,k,ad in K:
        dx=x-o[0];dz=z-o[2]
        if abs(dx)>25 or abs(dz)>25: continue
        n=math.hypot(X[0],X[2]) or 1
        a=(dx*X[0]+dz*X[2])/n;b=(-dx*X[2]+dz*X[0])/n
        if abs(a)<k[0]/2+p and abs(b)<k[2]/2+p: r.append(ad)
    return sorted(set(r))
def oc(x,z): return S.get(occ[round(z+404)][round(x+264)],'?')
def h(x,z): return H[int((z+404)/2)][int((x+264)/2)]
def durum(x,z,r):
    s=set(oc(x+r*math.cos(a),z+r*math.sin(a)) for a in [i*math.pi/4 for i in range(8)])|{oc(x,z)}
    return s,d(x,z,r)
if __name__=='__main__':
    for q in sys.argv[1:]:
        x,z,r=map(float,q.split()); s,c=durum(x,z,r)
        print('%7.1f %7.1f h %.2f %s %s'%(x,z,h(x,z),','.join(sorted(s)),c))
