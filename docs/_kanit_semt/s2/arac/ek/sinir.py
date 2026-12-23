import sys,glob,os,gzip,json,struct
import numpy as np
def oku(y):
    h=open(y,'rb').read(); g=gzip.decompress(h[4:]); jl=struct.unpack('<I',g[4:8])[0]; b=json.loads(g[8:8+jl]); o=8+jl; n=int(b['nv'])
    return np.frombuffer(g[o:o+n*12],'<f4').reshape(-1,3), int(b['ni'])//3
for d in sys.argv[1:]:
    for y in sorted(glob.glob(d)):
        v,t=oku(y); a,b=v.min(0),v.max(0)
        print("%-28s x %6.2f..%6.2f  y %6.2f..%6.2f  z %6.2f..%6.2f  üçgen %d"%(os.path.basename(y)[:-4],a[0],b[0],a[1],b[1],a[2],b[2],t))
