import json,glob,os,sys
S='/tmp/claude-0/s/986356826775/scratchpad/sono/'; R={os.path.basename(f)[:-5]:json.load(open(f)) for f in glob.glob(S+'*.json')}
print(len(R),'hata',{a:r['hata'] for a,r in R.items() if r['hata']})
L=[]
for a,r in R.items():
    for h,e in r['sonra'].items(): L.append((e['yama'],e['goz'],a,h,r['once'][h]['yama'],r['once'][h]['goz']))
sik=('dur','konus','kalkis','yuru','yuru_hizli','don','durus')
for ad,hs in (('sık',sik),('kos',('kos','kosu_poz')),('comel/otur',('comel','otur','otur_konus','comel_kalk','otur_kalk'))):
    print('==',ad); print('; '.join('%s:%s y%.2f<%.2f g%.2f<%.2f'%(a,h,y,oy,g,og) for y,g,a,h,oy,og in sorted([l for l in L if l[3] in hs],key=lambda l:-max(l[0],l[1]*.5))[:26]))
import collections
for h in sorted({l[3] for l in L}):
    q=[l for l in L if l[3]==h]; print('%-11s ort göz %.3f<%.3f yama %.3f<%.3f  >0.1: %d<%d'%(h,sum(l[1] for l in q)/len(q),sum(l[5] for l in q)/len(q),sum(l[0] for l in q)/len(q),sum(l[4] for l in q)/len(q),sum(l[0]>.1 for l in q),sum(l[4]>.1 for l in q)))
