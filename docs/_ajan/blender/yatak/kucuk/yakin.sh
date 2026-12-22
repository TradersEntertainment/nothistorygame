#!/bin/bash
# yakin.sh <çıkış> <a,b,...> : ayrıntı denetim kameraları (yalnız küçük projede)
P=/root/is/kucuk/tests/_cevre; python3 - <<'Y'
P="/root/is/kucuk/tests/_cevre/"; s=open("/home/user/nothistorygame/tests/_cevre/yatak_kare.gd").read()
a=s.index("	var A := {"); b=s.index("	var yalniz")
v=lambda p:"b.world(Vector3(%s,%s,%s))"%p
K={"a_komodin":((-.95,.85,-1.0),(-.42,.52,-1.52),40,1),"b_ceket":((.15,1.35,-.45),(1.,.68,.35),42,0),"c_raf":((-.6,1.6,.6),(-2.,1.52,.1),45,0),"d_sepet":((-.9,1.,.7),(-1.7,.3,1.42),42,0),"e_yer":((.1,1.3,-.2),(.75,0.,-1.0),42,0),"f_masa":((1.,1.45,.2),(1.8,.8,.3),50,0),"g_kapi":((.3,1.4,.4),(1.2,1.1,1.8),50,0),"h_pencere":((0.1,1.5,-.6),(.35,1.45,-1.8),55,0),"i_dolap":((.4,1.5,-.2),(1.45,1.1,-1.5),60,0),"j_yastik":((-.4,1.3,-.6),(-1.3,.6,-1.3),50,1),"k_duvar":((0.,1.6,.2),(-.4,1.6,1.8),60,0)}
s=s[:a]+"	var A := {\n"+"".join('		"%s": [%s, %s, %d.0, %d],\n'%(k,v(p),v(h),f,r) for k,(p,h,f,r) in K.items())+"	}\n"+s[b:]
open(P+"yakin.gd","w").write(s); open(P+"yakin.tscn","w").write(open("/home/user/nothistorygame/tests/_cevre/yatak_kare.tscn").read().replace("yatak_kare.gd","yakin.gd"))
Y
mkdir -p $1; SAHNE=res://tests/_cevre/yakin.tscn /root/is/kare.sh $1 $2 | grep -E "KARE|SCRIPT|Parse"
