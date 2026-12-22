# dikis.py <yer> <grup,> : iki yüzün UV'de de bitişik olduğu uzun kenarlar -> out/<ad>_dikis.png (2048, 1 bit). Pişirme bu çizgide tek tük teksel
#   atlıyor, kenar payı onları yanlış komşudan dolduruyor; paket.py ve golge_son.py maskedeki aykırı tekseli yerel ortancayla değiştirir.
import sys, bpy, numpy as np
from PIL import Image, ImageDraw
O = f"/root/is/blender/{sys.argv[1]}/out/"; N = 2048
for a in sys.argv[2].split(","):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=O+a+".glb"); M = Image.new("L",(N,N),0); d = ImageDraw.Draw(M); s = 0
    for o in [q for q in bpy.data.objects if q.type == 'MESH' and q.data.uv_layers]:
        me = o.data; u = np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get("uv",u); u = u.reshape(-1,2)*N; u[:,1] = N-u[:,1]; E = {}
        for p in me.polygons:
            L = list(p.loop_indices); q = u[L]; al = abs(float(np.dot(q[:,0],np.roll(q[:,1],-1))-np.dot(q[:,1],np.roll(q[:,0],-1))))/2
            if al > 1500: [d.line([tuple(q[i]),tuple(q[(i+1)%len(q)])],fill=255,width=3) for i in range(len(q))]      # büyük yüz: UV yuvarlaması eşleşmese de çizilir
            for i,j in zip(L,L[1:]+L[:1]):
                if abs(u[i]-u[j]).sum() < 10: continue
                k = tuple(sorted((tuple(np.round(u[i]*2).astype(int)),tuple(np.round(u[j]*2).astype(int))))); E[k] = E.get(k,0)+1
        for (x,y),c in E.items():
            if c > 1: d.line([(x[0]/2,x[1]/2),(y[0]/2,y[1]/2)],fill=255,width=3); s += 1
    M.save(O+a+"_dikis.png"); print("DIKIS",a,s,round(float((np.asarray(M) > 0).mean()),4),flush=True)
