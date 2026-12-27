import sys,numpy as np
_k=open("/home/user/hiz_a/tests/_hiz44/kiyas.py").read(); exec(_k[_k.index("def oku"):_k.index("def fark")])
A,B=oku(sys.argv[1]),oku(sys.argv[2]); i=int(sys.argv[3])
P=lambda Q,f,i: Q[f][1][i][0].view(np.float32).reshape(-1,12)[:,9:].astype(float)
E=lambda Q,f,i: Q[f][1][i][0].view(np.float32).reshape(-1,12)
s=[]
for f in range(60,min(len(A),len(B))):
    a,b=P(A,f,i),P(B,f,i); e=np.linalg.norm(a-b,axis=1)*1000
    s.append((A[f][0],e.max(),int(e.argmax()),e[0],a[0][2]))
for q in range(0,len(s),int(sys.argv[4]) if len(sys.argv)>4 else 12): print("f=%d enb=%.1f mm kemik=%d kok=%.2f z=%.2f"%s[q])
