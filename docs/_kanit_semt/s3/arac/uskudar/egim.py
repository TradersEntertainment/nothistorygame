import numpy as np
S='/tmp/claude-0/s/883452612122/scratchpad/uskudar/'
H=np.fromfile(S+'h.raw',dtype='<f4').reshape(501,621)
def h(x,z):
    x=np.asarray(x,float)-640; z=np.asarray(z,float)+900
    i=np.floor(x).astype(int); j=np.floor(z).astype(int); u=x-i; v=z-j
    return (H[j,i]*(1-u)+H[j,i+1]*u)*(1-v)+(H[j+1,i]*(1-u)+H[j+1,i+1]*u)*v
if __name__=='__main__':
    f=np.array([1015.,-665.])
    e=2
    g=np.array([(h(f[0]+e,f[1])-h(f[0]-e,f[1]))/(2*e),(h(f[0],f[1]+e)-h(f[0],f[1]-e))/(2*e)])
    print('gradyan',g,np.hypot(*g)); up=g/np.hypot(*g); sea=-up; along=np.array([-sea[1],sea[0]])
    print('deniz yonu',sea,'boyunca',along)
    for t in range(-60,40,4):
        p=f+sea*t; print(t, p.round(1), h(*p).round(2))
    print('halka');
    for r in (5,10,15,20,25):
        print(r,[round(float(h(*(f+r*np.array([np.cos(a),np.sin(a)])))),1) for a in np.linspace(0,2*np.pi,13)[:-1]])
