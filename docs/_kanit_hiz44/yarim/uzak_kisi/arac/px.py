import sys,numpy as np
_k=open("/home/user/hiz_a/tests/_hiz44/kiyas.py").read(); exec(_k[_k.index("def oku"):_k.index("def fark")])
A,B=oku(sys.argv[1]),oku(sys.argv[2]); kam=sys.argv[3]; n=len(A[-1][1]); K={}
P=lambda Q,f,i: Q[f][1][i][0].view(np.float32).reshape(-1,12)[:,9:].astype(float)
for f in range(61,min(len(A),len(B))):
    fn=A[f][0]; cz=5+75*(0.5+0.5*np.cos(fn*0.0105)) if kam=="git" else float(kam)
    for i in range(n):
        a,b,a0,b0=P(A,f,i),P(B,f,i),P(A,f-1,i),P(B,f-1,i)
        d=np.linalg.norm(a.mean(0)-np.array([0,1.6,cz])); px=2*d*np.tan(np.radians(36))/1080
        k=0 if d<12 else 12 if d<22 else 22 if d<45 else 45 if d<60 else 60
        e=np.linalg.norm(a-b,axis=1).max()
        K.setdefault(k,[]).append((e/px,np.linalg.norm(a-a0,axis=1).max()/px,np.linalg.norm(b-b0,axis=1).max()/px,e*1000))
for k in sorted(K):
    m=np.array(K[k]); print("%2d m+  n=%5d  fark px ort %.2f p95 %.2f enb %.2f (mm p95 %.1f enb %.1f; bit ayni %.0f%%) | adim px/kare eski p99 %.2f enb %.2f yeni p99 %.2f enb %.2f"%(k,len(m),m[:,0].mean(),np.percentile(m[:,0],95),m[:,0].max(),np.percentile(m[:,3],95),m[:,3].max(),100*(m[:,3]==0).mean(),np.percentile(m[:,1],99),m[:,1].max(),np.percentile(m[:,2],99),m[:,2].max()))
