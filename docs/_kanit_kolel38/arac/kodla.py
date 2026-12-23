# kodla.py <hedef_dizin> <tohum> <dizi_dizini>/<serit adı (serit_ ve .jpg yok)>=<ana kişi> ... : rastgele kodlu kopya + liste
import sys,random,shutil,os,json
h,t=sys.argv[1],int(sys.argv[2]); L=[x.split('=',1) for x in sys.argv[3:]]
os.makedirs(h,exist_ok=True); r=random.Random(t); r.shuffle(L); m={}; o=[]
for i,(f,k) in enumerate(L):
    d,a=os.path.split(f); s=f'{d}/serit_{a}.jpg'
    if not os.path.exists(s): print('YOK',s); continue
    kod='%02d'%(i+1); shutil.copy(s,f'{h}/{kod}.jpg'); m[kod]=[f,k]; o.append(f'{kod}.jpg: {k}')
json.dump(m,open(h+'_anahtar.json','w'),ensure_ascii=False,indent=0); open(h+'/liste.txt','w').write('\n'.join(o)+'\n'); print(len(o))
