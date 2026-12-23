import numpy as np,sys
import os; S=os.environ['S']+'/ham/'
def oku(a):
    b=open(S+a+'.bin','rb').read(); n,t=np.frombuffer(b,np.int32,2); o=8; r=[]
    for w in (3,3,2,2,4): r.append(np.frombuffer(b,'<f4',n*w,o).reshape(n,w)); o+=n*w*4
    return r+[np.frombuffer(b,'<i4',t*3,o).reshape(t,3)]
if __name__=='__main__':
    for a in sys.argv[1:]:
        p,n,uv,uv2,r,f=oku(a); print(a,len(p),p.min(0).round(2),p.max(0).round(2))
        for ax,s,ad in ((0,1,'+x'),(0,-1,'-x'),(1,1,'+y'),(1,-1,'-y'),(2,1,'+z'),(2,-1,'-z')):
            m=n[:,ax]*s>0.8
            if m.any(): q=r[m]; print('  ',ad,m.sum(),'AO',np.percentile(q[:,0],[10,50,90]).round(2),'ton',np.median(uv2[m,1]).round(2),'nem',np.median(q[:,2]).round(2),'kir',np.median(q[:,3]).round(2))
