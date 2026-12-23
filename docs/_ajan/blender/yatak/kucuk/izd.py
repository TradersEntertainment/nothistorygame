# izd.py : oda içi noktanın kare piksel yeri. kullanım: izd(kare, (x,y,z))
import numpy as np, math
PIL=np.array((-1.25,.7,-1.25))+np.array((.05,.1,.1)); ST=np.array((-.35,1.62,-.3))
KM={1:(PIL,(1.1,1.15,.9),62),2:(PIL,None,62),3:(PIL,None,62),4:(ST,(-.55,.03,-.75),75),5:(ST,None,75),6:(np.array((.2,1.62,.1)),(1.7,.9,-.5),75),7:(np.array((.3,1.62,1.52)),(-1.2,.6,-.9),75)}
def izd(k,p):
    e,h,fv=KM[k]; f=np.array(h,float)-e; f/=np.linalg.norm(f); r=np.cross(f,(0,1,0)); r/=np.linalg.norm(r); u=np.cross(r,f); t=math.tan(math.radians(fv/2)); d=np.array(p,float)-e; z=d@f; return None if z<=.05 else (round(800+(d@r)/z/t*450),round(450-(d@u)/z/t*450))
if __name__=="__main__":
    print("askı omuz/etek, sol kapak x=1.215"); 
    for y in (2.05,1.95,1.80,1.7,1.6,1.4,1.1,.9): print(y,"6:",[izd(6,(x,y,-1.16)) for x in (.99,1.215,1.44,1.70,1.93)],"7:",[izd(7,(x,y,-1.16)) for x in (.99,1.215,1.44)])
    print("terlik"); 
    for x in (-.3,0,.2,.35,.5):
        for z in (.1,.2,.3,.4,.5,.6): print((x,z),"4",izd(4,(x,.02,z)),"7",izd(7,(x,.02,z)),"1",izd(1,(x,.02,z)))
