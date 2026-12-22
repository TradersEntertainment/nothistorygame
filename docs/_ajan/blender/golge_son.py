# golge_son.py <yer> <grup,> : <ad>_golge_ham.png -> <ad>_golge.png (golge_pis.py'nin son işlemi; ışın atmaz)
#   1) üçgen köşegeninde pişmeyen tek tük tekseller ve 4 cm'den ince oluk gölgeleri kapanır (olukların koyusu zaten temas karartmasında)
#   2) lambanın kendi abajuru gölge almaz: o yüzlerin adası tam aydınlık (komşu adanın payı oraya taşıyordu)
import sys, math, bpy, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import grey_closing, median_filter, gaussian_filter, distance_transform_edt, binary_dilation
YER = sys.argv[1]; O = f"/root/is/blender/{YER}/out/"; L = (0.0,-3.0,2.53)
for a in sys.argv[2].split(","):
    A = np.asarray(Image.open(O+a+"_golge_ham.png").convert("L")).astype(np.float32); n = A.shape[0]; bos = np.asarray(Image.open(O+a+"_orm.png").convert("RGB").resize((n,n),Image.NEAREST))[...,1] == 0; bos = binary_dilation(bos,iterations=2); ix = distance_transform_edt(bos,return_distances=False,return_indices=True); A = A[ix[0],ix[1]]; m = binary_dilation(np.asarray(Image.open(O+a+"_dikis.png").resize((n,n),Image.NEAREST)) > 0,iterations=2); o_ = median_filter(A,9); A = np.where(m&(np.abs(A-o_) > 18),o_,A); k = {"oda":7,"zemin":5,"mob":5}.get(a,5); B = grey_closing(A,(k,k)); B = gaussian_filter(B,0.7)
    if a == "oda":
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=O+a+".glb"); M = Image.new("L",(n,n),0); d = ImageDraw.Draw(M); s = 0
        for o in [q for q in bpy.data.objects if q.type == 'MESH' and q.data.uv_layers]:
            uv = o.data.uv_layers[0].data; W = o.matrix_world
            for p in o.data.polygons:
                c = W@p.center
                if math.hypot(c.x-L[0],c.y-L[1]) < 0.36 and c.z > L[2]-0.12: q = [(uv[i].uv.x*n,(1-uv[i].uv.y)*n) for i in p.loop_indices]; d.polygon(q,fill=255,outline=255); d.line(q+q[:1],fill=255,width=4); s += 1
        B = np.maximum(B,np.asarray(M).astype(np.float32)); print("abajur yüzü",s)
    Image.fromarray(np.clip(B,0,255).astype(np.uint8)).save(O+a+"_golge.png"); print("GOLGE_SON",a,round(float(A.mean()),1),"->",round(float(B.mean()),1),flush=True)
