import numpy as np
g=np.array([-0.25,9.6,60.6])
C={"oyuncu":((0,1.62,2.3),(0,.75,-2.0),72),"yan":((3.2,1.4,1.2),(0,.55,-.2),55),"sehir":((-2.2,1.62,1.2),(4.6,1,20),72),"kopru":((.25,1.5,-1.5),(.25,-8,-29.6),35),"boydan":((-9,1.62,.6),(6,.6,-.7),70),"namlu":((.9,1.25,1),(0,.7,.1),50),"kayik":((-13.75,-7.6,-26.6),(-1.75,-2.1,1.4),72),"disdan":((5,-3,-16),(0,.2,0),50)}
def iz(ad,p):
    a,b,f=C[ad]; o=g+np.array(a); h=g+np.array(b)
    z=(h-o)/np.linalg.norm(h-o); x=np.cross(z,[0,1,0]); x/=np.linalg.norm(x); y=np.cross(x,z)
    d=np.array(p,float)-o; D=d@z
    if D<=0: return None
    k=450/np.tan(np.radians(f/2)); return round(800+k*(d@x)/D),round(450-k*(d@y)/D),round(D,1)
if __name__=="__main__":
    for q in [[12.8,82.6,.98],[14.6,84.2,.6],[20.4,79.6,1.1],[22.2,81.2,.7],[33.5,79.4,1.02],[41.6,77.2,.7],[43.4,78.6,1.1],[1.8,101.5,.8],[.2,103.4,1.12],[2.6,104.6,.58]]: print(q, iz("sehir",(q[0],8,q[1])), iz("boydan",(q[0],8,q[1])))
    for ad in ["namlu","kayik","yan","oyuncu","disdan","kopru"]:
        print(ad,"fici",iz(ad,(-7.6,0,40.3)),"kalas0",iz(ad,(-3.6,0,41.2)),"kalas1",iz(ad,(6.4,0,46.4)))
