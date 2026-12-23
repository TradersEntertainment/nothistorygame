import json,math
F='/home/user/nothistorygame/docs/_kanit_semt/s2/kamera_y4.json'
K=json.load(open(F))
def cer(o,y): return lambda a,b:[round(o[0]+a*math.cos(y)+b*math.sin(y),2),round(o[1]-a*math.sin(y)+b*math.cos(y),2)]
def g(p,q,bh=4.0,fov=70,h=1.7): return {"grup":"v2","x":p[0],"z":p[1],"h":h,"bak":q,"bak_h":bh,"fov":fov}
def tepe(p,q,fov=60,h=60): return g(p,q,2,fov,h)
KAM={}
P=cer((-225.737,-266.038),-0.4638)
KAM['pisa']={'g1':g(P(-21,-1.5),P(-34,16),5.0,74),'g2':g(P(-9.5,6.6),P(24,9.5),4.5),'t60':tepe(P(-8,-52),P(-10,6))}
exec(open('kam_ek.py').read()) if __import__('os').path.exists('kam_ek.py') else None
for k,v in KAM.items():
    K.setdefault(k,{}).update(v)
json.dump(K,open(F,'w'),ensure_ascii=False,indent=1); print(list(K))
