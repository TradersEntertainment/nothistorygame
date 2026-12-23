import sys; from PIL import Image; import numpy as np
D=sys.argv[1]; ac=lambda f: np.asarray(Image.open(f'{D}/{f}.jpg').convert('RGB')).astype(float)
G=lambda a: a@[.299,.587,.114]
lin=lambda a: np.where(a/255<=.04045,a/255/12.92,((a/255+.055)/1.055)**2.4)
print('--- bulut: ic sapma, alt yuz (sRGB)')
for f,L in {'boydan':[(860,185,1035,265),(1110,120,1250,215),(620,205,735,265)],'kapak':[(230,275,390,345),(1410,240,1560,300),(480,275,700,330)],'kuyruk':[(230,300,480,360),(1350,265,1590,330)],'aksam':[(80,300,200,350),(720,0,900,100)],'gece':[(270,180,420,250),(640,180,740,260)]}.items():
    a=G(ac(f))
    for x0,y0,x1,y1 in L:
        q=a[y0:y1,x0:x1]; e=np.percentile(q,25); m=q>e if f!='gece' else q>0; print(f,(x0,y0),'sapma',round(float(q[m].std()),1),'alt%10',round(float(np.percentile(q[m],10))),'ust%95',round(float(np.percentile(q[m],95))))
print('--- golgeli toprak K/M ve gunes/golge')
for f,L in {'agiz':[('golge',(480,840,560,880)),('golge2',(590,650,640,690)),('gunes',(420,760,500,800)),('uzak gunes',(700,560,760,580))],'siper':[('golge',(640,760,760,820)),('golge2',(520,800,580,860)),('gunes',(930,780,1040,830)),('gunes2',(1180,800,1280,850))]}.items():
    a=lin(ac(f)); r={}
    for n,(x0,y0,x1,y1) in L: q=np.median(a[y0:y1,x0:x1].reshape(-1,3),0); r[n]=q@[.2126,.7152,.0722]; print(f,n,'L',round(float(r[n]),3),'K/M dogrusal',round(float(q[0]/q[2]),2),'sRGB',np.round(np.median(ac(f)[y0:y1,x0:x1].reshape(-1,3),0)))
