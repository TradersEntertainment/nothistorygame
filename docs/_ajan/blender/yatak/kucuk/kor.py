# kor.py <klasör> <eski> <yeni> [kareler] : kör kıyas takımı (A/B karışık, üç çapa adsız) + anahtar
import random, shutil, secrets, sys, os
o,e,y=sys.argv[1:4]; N=[int(q) for q in (sys.argv[4] if len(sys.argv)>4 else '1,2,3,4,5,6,7').split(',')]
r=random.Random(secrets.randbits(32)); AD=['1_yatis','2_telefon','3_pencere','4_ayakta','5_kapi','6_masa','7_yatak']; K=[]; D=f'/root/is/kor/{o}/'; os.makedirs(D,exist_ok=True); [os.remove(D+f) for f in os.listdir(D)]
for i in N:
    a=AD[i-1]; s=[e,y]; r.shuffle(s)
    for h,k in zip('AB',s): shutil.copyfile(f'/root/is/{k}/{a}.jpg',D+f'kare_{i}{h}.jpg')
    K.append(f'{i}: A={s[0]} B={s[1]}')
c=['c1','c2','c4']; r.shuffle(c)
for n,k in zip((8,9,10),c): shutil.copyfile(f'/root/is/capa/{k}.jpg',D+f'kare_{n}.jpg'); K.append(f'{n}={k}')
open(f'/root/is/kor/{o}_anahtar.txt','w').write('\n'.join(K)); print('\n'.join(K)); [os.utime(D+f,(1,1)) for f in os.listdir(D)]
