# kor5.py yeni eski : 8 yeni + 3 eski (boydan,kapak,kuyruk) + 3 çapa, adsız karışık iki set
import sys,os,random,shutil,json
S='/tmp/claude-0/s/389989467752/scratchpad/'; C='/home/user/nothistorygame/docs/_kanit_batarya40/capa/'; Y,O=sys.argv[1:3]; E={}
for set_ in('bak_a','bak_b'):
    L=[(('yeni',k),f'{Y}/{k}.jpg') for k in 'kuyruk agiz siper depo boydan kapak aksam gece'.split()]+[(('eski',k),f'{O}/{k}.jpg') for k in('boydan','kapak','kuyruk')]+[(('capa',c),C+c+'.jpg') for c in('c1','c2','c4')]
    while True:
        random.SystemRandom().shuffle(L)
        if all(L[i][0][1]!=L[i+1][0][1] for i in range(len(L)-1)): break
    shutil.rmtree(S+set_,ignore_errors=True); os.makedirs(S+set_); E[set_]={}
    for i,(a,f) in enumerate(L,1): shutil.copy(f,S+set_+'/kare_%02d.jpg'%i); os.utime(S+set_+'/kare_%02d.jpg'%i,(1,1)); E[set_]['kare_%02d'%i]=a
json.dump(E,open('/root/is/esle10.json','w')); print(len(L))
