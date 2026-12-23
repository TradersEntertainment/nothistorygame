import json,sys,math
it={i['id']:i for i in json.load(open('item.json'))}
J=json.load(open('/tmp/claude-0/s/977169568003/scratchpad/is_c/assets/ist3d/ortak/surum.json'))
def inv(i,o):
    a=i['yaw'];dx=o[0]-i['p'][0];dz=o[2]-i['p'][2]
    return (math.cos(a)*dx-math.sin(a)*dz, o[1]-i['p'][1], math.sin(a)*dx+math.cos(a)*dz)
def goster(id,n=60):
    i=it[id];print('==',id,i['p'],i['yaw'],i['k'])
    for c in i['carp'][:n]:
        o=inv(i,c['o']); 
        r=[c[k] for k in('k','s','d','u') if k in c]; t=[k for k in('k','s','d','u') if k in c]
        # yerel yon
        x=c['x'];a=math.degrees(math.atan2(-x[2],x[0])-i['yaw'])
        print('  ',t,[round(v,2) for v in o],r,'don',round((a+180)%360-180),'x',x if abs(math.hypot(x[0],x[2])-1)>.02 else '')
for a in sys.argv[1:]: goster(a)
