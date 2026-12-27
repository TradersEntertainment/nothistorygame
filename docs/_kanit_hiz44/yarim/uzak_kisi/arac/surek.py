import sys,numpy as np
sys.path.insert(0,"/home/user/hiz_a/tests/_hiz44")
_k=open("/home/user/hiz_a/tests/_hiz44/kiyas.py").read(); exec(_k[_k.index("def oku"):_k.index("def fark")])
A,B=oku(sys.argv[1]),oku(sys.argv[2])
gor={}
for x in open(sys.argv[3]):
    if x.startswith("GOR "):
        p=x.split(); gor[int(p[1])]=p[2]
F=min(len(A),len(B)); n=len(A[-1][1])
P=lambda K,f,i: K[f][1][i][0].view(np.float32).reshape(-1,12)[:,9:].astype(float)
sinif={}
donus=[]
for i in range(n):
    gir=None; once=False
    for f in range(60,F):
        fn=A[f][0]; g=gor.get(fn,"0"*n)[i]=="1"
        if g and not once: gir=f
        if not g: once=False; continue
        if len(A[f][1][i][0])==0 or len(B[f][1][i][0])==0: once=g; continue
        a,b=P(A,f,i),P(B,f,i)
        d=np.linalg.norm(a-b,axis=1).max()*1000
        k=f-gir
        va=vb=0
        if once and len(A[f-1][1][i][0]) and len(B[f-1][1][i][0]):
            va=np.linalg.norm(a-P(A,f-1,i),axis=1).max()*1000; vb=np.linalg.norm(b-P(B,f-1,i),axis=1).max()*1000
        s=("ilk" if gir<=61 else "donus")+(" 0" if k==0 else " 1-10" if k<=10 else " 11-60" if k<=60 else " 60+")
        sinif.setdefault(s,[]).append((d,va,vb,i,fn))
        once=True
for s in sorted(sinif):
    l=sinif[s]; d=[x[0] for x in l]; va=[x[1] for x in l]; vb=[x[2] for x in l]; m=max(l,key=lambda x:x[2])
    print("%-12s n=%5d fark mm ort %.1f p95 %.1f enb %.1f | adim mm/kare eski p99 %.1f enb %.1f  yeni p99 %.1f enb %.1f (kisi %d kare %d eski %.1f)"%(s,len(l),np.mean(d),np.percentile(d,95),max(d),np.percentile(va,99),max(va),np.percentile(vb,99),max(vb),m[3],m[4],m[1]))
