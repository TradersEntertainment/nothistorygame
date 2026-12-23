import sys; from PIL import Image; import numpy as np
A=np.asarray(Image.open(sys.argv[1])).astype(float)/255; L=np.where(A<0.04045,A/12.92,((A+0.055)/1.055)**2.4)@np.array([.2126,.7152,.0722])
o={n:float(np.median(L[y0:y1,x0:x1])) for n,(x0,y0,x1,y1) in dict(As=(1078,255,1098,285),Ag=(1112,255,1145,285),Bs=(1165,240,1190,275),Bg=(1205,240,1250,275)).items()}
print({k:round(v,3) for k,v in o.items()},'A',round(o['As']/o['Ag'],2),'B',round(o['Bs']/o['Bg'],2))
