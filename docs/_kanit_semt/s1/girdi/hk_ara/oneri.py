import sys;sys.path.insert(0,'/root/is/w23/semt/hk_ara')
import say;from say import *
Y=[('Blakhernai',-3150,3200),('Kaligaria',-3230,2790),('Khora (Kariye)',-3440,2490),('Petra',-2960,2760),('Balat (Kynegos)',-2700,2800),('Phanarion (Fener)',-2480,2440),('Pammakaristos',-2860,2330),('Petrion',-2340,2170),('Ayakapı (Ag. Theodosia)',-2060,2030),('Aspar çevresi',-2620,1800),('Platea (Cibali)',-1830,1800),('Zeugma (Unkapanı)',-1650,1500),('Pantokrator (Zeyrek)',-2010,1330),('Havariyun',-2500,1130),('Vefa / Kemer',-1700,850),('Vigla (Drungaris)',-1380,1120),('Venedik mahallesi (Perama)',-1080,980),('Amalfi',-850,880),('Pisa',-690,820),('Neorion',-520,790),('Prosphorion / Eugenios',-220,700)]
kal={'Neorion','Venedik mahallesi','Amalfi/Pisa iskeleleri','Zeugma (Unkapanı)','Pantokrator','Havariyun','Petra (Fener)','Fener','Blakherna','Kariye (Khora)'}
say.AD=[a for a in say.AD if a[0] not in kal]+Y
acc={};st=20
for e in range(-3720,560,st):
    for n in range(600,3700,st):
        if not ic((e,n),P['R_YARIMADA']) or(n<700 and e<-700): continue
        a=say.ad((e,n));d=acc.setdefault(a,[0,1e9,-1e9,1e9,-1e9]);d[0]+=1;d[1]=min(d[1],e);d[2]=max(d[2],e);d[3]=min(d[3],n);d[4]=max(d[4],n)
for a,x,y in Y:
    d=acc.get(a);print(a,(x,y),'dunya(%d,%d)'%(x*.35,-y*.35),'ic' if ic((x,y),P['R_YARIMADA']) else 'DISARI',d and '%.1f ha gercek, %.2f ha dunya, e %d..%d n %d..%d'%(d[0]*.04,d[0]*.04*.1225,*d[1:]))
