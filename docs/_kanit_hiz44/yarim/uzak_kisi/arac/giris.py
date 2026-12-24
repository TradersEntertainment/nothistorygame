import sys,numpy as np
_k=open("/home/user/hiz_a/tests/_hiz44/kiyas.py").read(); exec(_k[_k.index("def oku"):_k.index("def fark")])
A,B=oku(sys.argv[1]),oku(sys.argv[2]); gor={}
for x in open(sys.argv[3]):
    if x.startswith("GOR "): p=x.split(); gor[int(p[1])]=p[2]
n=len(A[-1][1]); P=lambda K,f,i: K[f][1][i][0].view(np.float32).reshape(-1,12)[:,9:].astype(float)
for i in range(n):
    on=None
    for f in range(60,min(len(A),len(B))):
        g=gor.get(A[f][0],"0"*n)[i]=="1"
        if g and on is False and len(A[f][1][i][0]) and len(B[f][1][i][0]):
            a,b=P(A,f,i),P(B,f,i); e=np.linalg.norm(a-b,axis=1)*1000
            # ayni kok altinda (govde kaymasi cikmis) ve ort
            e0=np.linalg.norm((a-a[0])-(b-b[0]),axis=1)*1000
            print("kisi %d kare %d enb %.0f mm (kemik %d) ort %.0f mm kok %.0f mm"%(i,A[f][0],e.max(),e.argmax(),e.mean(),e[0]))
        on=g
