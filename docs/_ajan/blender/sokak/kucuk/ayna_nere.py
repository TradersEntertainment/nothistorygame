# birikinti hangi cepheyi gösterir: kamera + su noktası -> yansıyan düzlemdeki (x,y); ve cephe noktasını görmek için suyun yeri
import numpy as np, math
K={"ac_a":((-1.2,1.6,10),(0,.6,3)),"karsi":((0,1.6,7.5),(5,2.6,17)),"cadde":((-9,1.6,9.5),(12,1.4,10.5)),"sokak":((.2,1.3,1.6),(0,.8,6))}
def pik(n,p):
    k,h=map(lambda a:np.array(a,float),K[n]); f=h-k; f/=np.linalg.norm(f); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f); t=math.tan(math.radians(36)); d=np.array(p,float)-k; z=d@f; return (round(800+d@r/z/t*450),round(450-d@u/z/t*450)) if z>0 else None
def yans(n,x,z,y=-0.15):
    k=np.array(K[n][0],float); d=np.array([x,y,z])-k; d[1]*=-1; W=17.5 if d[2]>0 else 3.2; t=(W-z)/d[2]; return round(x+d[0]*t,1),round(y+d[1]*t,1)
def su(n,X,Y,y=-0.15):       # cephedeki (X,Y) noktasını gösteren su noktası
    k=np.array(K[n][0],float); W=17.5 if n in("karsi","sokak") else 3.2; a=(k[1]-y); b=(Y-y); s=a/(a+b); return round(k[0]+(X-k[0])*s,2),round(k[2]+(W-k[2])*s,2)
if __name__=="__main__":
    for x,z in ((3.7,9.05),(-0.9,11.65),(0.2,12.0),(-2.1,12.55),(5.6,11.25),(3.0,12.9)): print("karsi su",x,z,"pik",pik("karsi",(x,-.15,z)),"gösterir",yans("karsi",x,z))
    for X,Y in ((-3,1.4),(-1.8,1.4),(-4.5,1.4),(5.3,3.6),(9,2.0),(12,1.5)): q=su("karsi",X,Y); print("karsi cephe",X,Y,"pik",pik("karsi",(X,Y,17.5)),"su",q,pik("karsi",(q[0],-.15,q[1])))
    for X,Y in ((5.5,1.5),(6.4,1.5),(6.4,3.0),(8,1.5)): q=su("ac_a",X,Y); print("ac_a cephe",X,Y,"su",q,pik("ac_a",(q[0],-.15,q[1])))
