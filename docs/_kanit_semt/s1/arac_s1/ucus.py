import json,math
# düz uçuş dizisi: Vlanga üstü, 20/40/60/90 m'den, 6 m arayla 6 kare (kademe boşluğu kanıtı)
o=[]
for h in (20,40,60,90):
    for i in range(6): o.append(dict(ad="ucus%d_%d"%(h,i),semt="Vlanga",e=-1700+i*17.14*1.0,n=-480,yon=90,egim=-38,goz=h,fov=70))
json.dump(o,open('/tmp/claude-0/s/977169568003/scratchpad/kam_ucus.json','w'))
