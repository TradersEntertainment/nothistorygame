import json; from yerlesim import esle
def Y(X,Z,H): p,_=esle(X,Z); return [round(p[0]/.35,2),round(-p[1]/.35,2),H]
def V(x,z,H): return [round(x/.35,2),round(-z/.35,2),H]
def W(x,z,H): return V(701.75+x,-486.5+z,H)
K={"uskudar":{"g1":{"goz":[2900,1900,1.7],"bak":V(1057,-657,3.0),"fov":70},"g2":{"goz":Y(12,-9,1.7),"bak":Y(-14,-33,2.2),"fov":70},"deniz_bak":{"goz":[2900,1900,1.7],"bak":Y(5,6,.4),"fov":70},"bag":{"goz":V(1006,-637,2.2),"bak":V(990,-612,0.6),"fov":70},"g1b":{"goz":[2900,1900,1.7],"bak":Y(-20,-30,1.5),"fov":70},"g1c":{"goz":[2900,1900,1.7],"bak":Y(20,-30,1.5),"fov":70},
 "t60":{"goz":Y(14,34,60),"bak":Y(0,-30,0),"fov":60},"deniz":{"goz":Y(30,190,4),"bak":Y(-4,-20,2),"fov":40},"sokak":{"goz":Y(-3,-52,1.7),"bak":Y(-5,-20,1.2),"fov":70},"kuyu":{"goz":Y(1.5,-13.5,1.7),"bak":Y(16,-9.5,.8),"fov":70},"ahir":{"goz":V(980.5,-645.5,1.7),"bak":V(977.5,-630,1.4),"fov":70},"evler":{"goz":Y(-3,-34,1.7),"bak":Y(16,-46,2.5),"fov":70},"kus90":{"goz":Y(120,60,90),"bak":Y(-20,-70,0),"fov":60}},
 "kiz_kulesi":{"kayik":{"goz":W(-24,-36,1.6),"bak":W(-1,-6,5.2),"fov":70},"m120":{"goz":W(92,-69,3.0),"bak":W(0,0,5.5),"fov":26},"m120b":{"goz":W(-112,-52,3.0),"bak":W(0,0,5.5),"fov":26},"m500":{"goz":W(-470,-190,6),"bak":W(0,0,6),"fov":14},"kus":{"goz":W(-46,-50,60),"bak":W(0,0,0),"fov":50},"avlu":{"goz":W(-6.5,-5.5,1.75+1.07),"bak":W(3,3,3.5),"fov":75}}}
json.dump(K,open('/home/user/nothistorygame/docs/_kanit_semt/s3/arac/uskudar/kamera.json','w'),indent=1)
