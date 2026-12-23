import json,numpy as np
S="/tmp/claude-0/s/545219986531/scratchpad"
J=json.load(open(S+"/izgara/izgara.json")); nx,nz=J["nx"],J["nz"]
occ=np.fromfile(S+"/izgara/occ.bin",np.uint8).reshape(nz,nx); h=np.fromfile(S+"/izgara/h.bin","<f4").reshape(nz,nx); su=np.fromfile(S+"/izgara/su.bin",np.uint8).reshape(nz,nx)
print("occ değerleri",dict(zip(*[x.tolist() for x in np.unique(occ,return_counts=True)])))
m=json.load(open(S+"/merkez.json")); ev=np.array([[e[0],e[1]] for e in J["ev"]])
X=J["x0"]+(np.arange(nx)+.5)*J["G"]; Z=J["z0"]+(np.arange(nz)+.5)*J["G"]; XX,ZZ=np.meshgrid(X,Z)
print("semt            ev<45m  kara_hücre  occ payı(0..5)            kot aralığı")
for s,v in m.items():
    e,n,r=v["merkez"]; x,z=e*.35,-n*.35; d=np.hypot(XX-x,ZZ-z)<45; k=d&(su==0)
    c=[round(float((occ[k]==i).mean()),2) for i in range(6)]
    print(f"{s:15s} {int((np.hypot(ev[:,0]-x,ev[:,1]-z)<45).sum()):4d} {int(k.sum()):6d}  {c}  {h[k].min():.1f}..{h[k].max():.1f}")
