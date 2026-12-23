# IST3D ortak ağ yazıcısı (.i3d). Bütün paketler ağı YALNIZ bununla yazar. Girdi zaten Godot ekseninde (x sağ, y yukarı, +z = dışarı/sokak), metre.
import gzip, json, struct, numpy as np
AK = {"kirec_a":0,"kirec_b":1,"kirec_c":2,"moloz":3,"mermer":4,"tugla_a":5,"tugla_b":6,"harc":7,"doseme_a":8,"doseme_b":9,"siva_a":10,"siva_b":11,"siva_c":12,"kerpic":13,
      "tahta":14,"kiris":15,"yanik":16,"kiremit":17,"toprak":18,"camur":19,"ot":20,"demir":21,"kumas":22,"hasir":23}
def yaz(yol, konum, normal, uv, renk, ozel, dizin, uv2=None, **bilgi):
    """konum,normal (n,3) f; uv (n,2) = metre/2; renk (n,4) 0..1 = (gök, yer, kir, ton 0,5 nötr); ozel (n,4) = (katman 0..23 ya da 31 = uzak sayfa: uv2 zorunlu, palet 0..127, nem 0..1, gevşeklik 0..1);
    dizin (m,3): dıştan bakınca SAAT YÖNÜ (Godot). Blender ağının üçgeni ters çevrilip verilir."""
    p=np.asarray(konum,"<f4"); n=np.asarray(normal,"<f4"); u=np.asarray(uv,"<f4"); c=np.clip(np.rint(np.asarray(renk,float)*255),0,255).astype(np.uint8); oz=np.asarray(ozel,float); k_,pl=np.rint(oz[:,0]).astype(np.int64),np.rint(oz[:,1]).astype(np.int64); nm,gv=(np.clip(np.rint(oz[:,q]*63),0,63).astype(np.int64) for q in (2,3))
    assert 0<=k_.min() and ((k_<24)|((k_==31)&(uv2 is not None))).all() and 0<=pl.min() and pl.max()<128; o=(k_+32*pl+4096*nm+262144*gv).astype("<f4")          # 24 bit: tam temsil edilir
    i=np.asarray(dizin,"<i4")
    assert len(p)==len(n)==len(u)==len(c)==len(o) and i.max()<len(p) and np.isfinite(p).all()
    a,b,d=(p[i[:,k]] for k in range(3)); yuz=np.cross(d-a,b-a); ters=(yuz*(n[i].sum(1))).sum(1)<0
    assert ters.mean()<.002, f"üçgen yönü ters: %{100*ters.mean():.1f}"          # saat yönü sınaması
    alan=np.linalg.norm(yuz,axis=1)/2; assert (alan>1e-9).all(), "sıfır alanlı üçgen"
    b={"bicim":"I3D1","nv":len(p),"ni":int(i.size),"uv2":uv2 is not None,"alt":p.min(0).round(4).tolist(),"ust":p.max(0).round(4).tolist(),"ucgen":len(i),"alan_m2":round(float(alan.sum()),3),**bilgi}
    j=json.dumps(b,ensure_ascii=False).encode(); j+=b" "*(-len(j)%4)
    g=b"I3D1"+struct.pack("<I",len(j))+j+p.tobytes()+n.tobytes()+u.tobytes()+(np.asarray(uv2,"<f4").tobytes() if uv2 is not None else b"")+c.tobytes()+o.tobytes()+i.reshape(-1).tobytes()
    open(yol,"wb").write(struct.pack("<I",len(g))+gzip.compress(g,9,mtime=0)); return b
