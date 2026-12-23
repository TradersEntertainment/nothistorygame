# enk.py adlar.. : her modelin yuru ve yuru_hizli en kötü karesi (ad:#k:0:yön)
import json,sys
S='/tmp/claude-0/s/986356826775/scratchpad/'; o=[]
for ad in sys.argv[2:]:
    r=json.load(open(S+'sono/%s.json'%ad))['sonra']
    for h in sys.argv[1].split(','): o.append('%s:#%d:0:%d'%(ad,r[h]['kare'],r[h]['yon']))
print(' '.join(o))
