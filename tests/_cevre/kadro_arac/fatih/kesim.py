from kisi_atlas import *; from scipy.sparse.csgraph import maximum_flow,breadth_first_order; from scipy.sparse import csr_matrix; from scipy.spatial import cKDTree
def oluk_kes(P,I,ic,rh,bant=.007,icbukey=.04):
    """ic: ucgen basina bool (bolge). Sinirin iki yanindaki dar bantta siniri en ucuz (ic bukey oluk) kenarlardan yeniden gecirir. rh: ucgen basina renk oyu (+ ic, - dis)"""
    k=kaynat(P,1e-5); J=k[I]; Q=np.zeros((k.max()+1,3)); Q[k]=P; e=np.concatenate([J[:,[0,1]],J[:,[1,2]],J[:,[2,0]]]); s=np.sort(e,1); t=np.tile(np.arange(len(I)),3); o=np.lexsort((s[:,1],s[:,0])); s,t=s[o],t[o]; es=(s[1:]==s[:-1]).all(1); a,b,ke=t[:-1][es],t[1:][es],s[:-1][es]
    n=np.cross(Q[J[:,1]]-Q[J[:,0]],Q[J[:,2]]-Q[J[:,0]]); n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12; c=Q[J].mean(1); uz=np.linalg.norm(Q[ke[:,0]]-Q[ke[:,1]],axis=1); co=(n[a]*n[b]).sum(1); ck=((c[b]-c[a])*n[a]).sum(1)>0     # ic bukey: komsu merkez onde
    aci=np.degrees(np.arccos(np.clip(co,-1,1))); ce=uz*np.where(ck,1/(1+(aci/14.)**2)+icbukey,1.0)
    sn=ic[a]!=ic[b]; T=cKDTree((Q[ke[sn,0]]+Q[ke[sn,1]])/2); d=T.query(c)[0]; sab=d>bant; N=len(I); S,E=N,N+1; oc=1e6
    u=np.where(sab,np.where(ic,1e3,-1e3),rh*.0006)
    kaynak=np.maximum(u,0); hed=np.maximum(-u,0); r=np.r_[a,b,np.full(N,S),np.arange(N)]; q=np.r_[b,a,np.arange(N),np.full(N,E)]; w=np.r_[ce,ce,kaynak,hed]; G=csr_matrix((np.minimum(w*oc,1e9).astype(np.int32),(r,q)),(N+2,N+2)); G.sum_duplicates(); f=maximum_flow(G,S,E); A=G-f.flow; A.data[A.data<0]=0; A.eliminate_zeros(); g=breadth_first_order(A,S,return_predecessors=False); y=np.zeros(N+2,bool); y[g]=1; return y[:N]
