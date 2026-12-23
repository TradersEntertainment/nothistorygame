# serbest alan haritası: python3 bos.py x0 z0 x1 z1 -> 2 m ızgara; '.' boş, r yol, h ev payı, # çarpışma, a avlu, m meydan, ~ su; yükseklik ayrı
import json,sys,math
A='/tmp/claude-0/s/977169568003/scratchpad/is_c_ara/'
x0,z0,x1,z1=map(float,sys.argv[1:5]);ad=float(sys.argv[5]) if len(sys.argv)>5 else 2
occ=json.load(open(A+'occ.json'))['occ'];H=json.load(open(A+'h.json'))['h']
K=[]
for f in('ev','duvar','oge'):
    for k in json.load(open(A+f+'.json')):
        if 'k' in k and abs(k['o'][0]-(x0+x1)/2)<(x1-x0)/2+12 and abs(k['o'][2]-(z0+z1)/2)<(z1-z0)/2+12: K.append((k['o'],k['x'],k['k']))
for it in json.load(open(A+'item.json')):
    for k in it['carp']:
        if 'k' in k and abs(k['o'][0]-(x0+x1)/2)<(x1-x0)/2+12 and abs(k['o'][2]-(z0+z1)/2)<(z1-z0)/2+12: K.append((k['o'],k['x'],k['k']))
def dolu(x,z,p=.5):
    for o,X,k in K:
        dx=x-o[0];dz=z-o[2];n=math.hypot(X[0],X[2]) or 1
        a=(dx*X[0]+dz*X[2])/n;b=(-dx*X[2]+dz*X[0])/n
        if abs(a)<k[0]/2+p and abs(b)<k[2]/2+p: return True
    return False
S={0:'.',1:'r',2:'h',3:'y',4:'~',5:'m',6:'a'}
xs=[];x=x0
while x<=x1: xs.append(x);x+=ad
print('       '+''.join('%-5d'%xs[i] if i%5==0 else '' for i in range(len(xs))))
z=z0
while z<=z1:
    r=''.join('#' if dolu(x,z) else S.get(occ[round(z+404)][round(x+264)],'?') for x in xs)
    y=[H[int((z+404)/2)][int((x+264)/2)] for x in (x0,(x0+x1)/2,x1)]
    print('%6.0f '%z+r+'  '+' '.join('%.1f'%v for v in y));z+=ad
