import sys,numpy as np
_k=open("/home/user/hiz_a/tests/_hiz44/kiyas.py").read(); exec(_k[_k.index("def oku"):_k.index("def fark")])
A,B=oku(sys.argv[1]),oku(sys.argv[2]); n=len(A[-1][1])
P=lambda Q,f,i: Q[f][1][i][0].view(np.float32).reshape(-1,12)[:,9:].astype(float)
for i in range(n):
    e=[(np.linalg.norm(P(A,f,i)-P(B,f,i),axis=1).max()*1000 if len(A[f][1][i][0]) and len(A[f][1][i][0])==len(B[f][1][i][0]) else -1) for f in range(60,min(len(A),len(B)))]
    e=np.array(e); ilk=[A[60+j][0] for j in range(len(e)) if e[j]>40]
    # 40 mm'yi asan araliklar
    ar=[]; 
    for j in ilk:
        if ar and j-ar[-1][1]<=8: ar[-1][1]=j
        else: ar.append([j,j])
    print("kisi %d ort %.0f p95 %.0f enb %.0f | >40mm: %s"%(i,e.mean(),np.percentile(e,95),e.max()," ".join("%d-%d"%tuple(x) for x in ar[:12])))
