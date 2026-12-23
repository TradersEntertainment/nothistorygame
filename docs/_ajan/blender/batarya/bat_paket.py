# bat_paket.py <küme>... | yer | yerlesim : /root/is/cikti → oyunun assets/models/g/batarya (JPG 92 + GLB) ve scripts/world/ist/batarya_yer.gd
import sys, os, shutil, json
from PIL import Image, ImageFilter
G = "/home/user/nothistorygame/assets/models/g/batarya/"; C = "/root/is/cikti/"; SAB = "/home/user/nothistorygame/assets/models/g/top/kucuk_top_"
def keskin(im, e):
    if e == "renk": return im.filter(ImageFilter.UnsharpMask(1.3,95,1)).filter(ImageFilter.UnsharpMask(5,16,0))
    if e == "orm": r,g,b = im.split(); return Image.merge("RGB",(r,g.filter(ImageFilter.UnsharpMask(1.3,60,1)),b))
    return im
def imp(hedef, tur, **ek):
    """içe aktarma ayarı: küçük topunkiyle aynı (yalnız ayarlar; kimlik ve yol Godot'un)"""
    if os.path.exists(hedef+".import"): return
    s = open(SAB+tur+".jpg.import").read(); p = s[s.index("[params]"):]
    for a,b in ek.items(): import re; p = re.sub(r"(?m)^([a-z_]+/)?%s=.*$"%a,lambda m: (m.group(1) or "")+a+"="+b,p)
    open(hedef+".import","w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'+p)
def imp_dizi(hedef, tur, srgb):
    if os.path.exists(hedef+".import"): return
    open(hedef+".import","w").write('[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.9\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=2\nslices/vertical=2\n')
for k in sys.argv[1:]:
    if k == "yerlesim":
        sys.path.insert(0,"/root/is/blender/toplar"); import batarya_yer as Y; f = lambda q: json.dumps(q,separators=(", ",": "))
        open("/home/user/nothistorygame/scripts/world/ist/batarya_yer.gd","w").write("extends RefCounted\n## class_name YOK. OTOMATİK: docs/_ajan/blender/batarya/bat_paket.py yazar (kaynak batarya_yer.py). Elle değiştirme: yer gölgesi aynı listeden pişti.\n## [küme, parça, x, y, z, dönüş y, x, z (derece), ölçek] — topun köküne göre, metre\nconst ESYA := [\n"+"".join("\t%s,\n"%f(q) for q in Y.L)+"]\nconst MESALE := ["+", ".join("Vector3(%g, %g, %g)"%tuple(q) for q in Y.MES)+"]\n"); print("yerleşim",len(Y.L)); continue
    if k == "topek": shutil.copy(C+"bat_topek.glb",G+"bat_topek.glb"); continue
    if k in ("duman","bulut","bulut_aksam"): imp(G+"bat_%s.webp"%k,"renk"); continue
    if k == "yer":
        P = "/root/dv/ist3d-p10/devir/ist3d/p10/cikti/"; a = Image.open(P+"zemin3d_renk.webp"); b = Image.open(P+"zemin3d_normal.jpg").convert("RGB"); A = Image.new("RGBA",(2048,2048)); B = Image.new("RGB",(2048,2048))
        for i,n in enumerate((8,3,1,2)): q = ((n%3)*1024,(n//3)*1024,(n%3+1)*1024,(n//3+1)*1024); A.paste(a.crop(q),((i%2)*1024,(i//2)*1024)); B.paste(b.crop(q),((i%2)*1024,(i//2)*1024))
        A.save(G+"bat_yer_kat.webp",quality=92,method=6,exact=True); B.save(G+"bat_yer_katn.jpg",quality=87,subsampling=0); imp_dizi(G+"bat_yer_kat.webp","renk",1); imp_dizi(G+"bat_yer_katn.jpg","normal",0)
        Image.open(C+"bat_yer_maske.png").save(G+"bat_yer_maske.png",optimize=True); imp(G+"bat_yer_maske.png","orm",fix_alpha_border="false"); Image.open(C+"bat_yer_iz.png").convert("RGB").save(G+"bat_yer_iz.jpg",quality=93,subsampling=0,optimize=True); imp(G+"bat_yer_iz.jpg","orm",fix_alpha_border="false",high_quality="true")
        for q,e in (("bat_yer_boya","jpg"),("bat_ova_boya","jpg")): Image.open(C+q+".png").save(G+q+".jpg",quality=93,subsampling=0,optimize=True); imp(G+q+".jpg","orm",fix_alpha_border="false")
        Image.open(C+"bat_ova_maske.png").save(G+"bat_ova_maske.png",optimize=True); imp(G+"bat_ova_maske.png","orm",fix_alpha_border="false"); shutil.copy(C+"bat_toprak.glb",G+"bat_toprak.glb")
        shutil.copy(C+"bat_yer.glb",G+"bat_yer.glb"); print("yer",[round(os.path.getsize(G+f)/1e6,2) for f in ("bat_yer_kat.webp","bat_yer_katn.jpg","bat_yer_maske.png","bat_yer_iz.jpg")]); continue
    b = []
    for e in ("renk","orm","normal"):
        y = f"{G}{k}_{e}.{'jpg' if e == 'normal' else 'webp'}"; I_ = keskin(Image.open(f"{C}{k}_{e}.png").convert("RGB"),e)
        if e == "normal": I_.save(y,quality=80 if k == "bat_sepet" else 86,subsampling=0,optimize=True)
        else: I_.save(y,quality=90,method=6)
        imp(y,e); b.append(os.path.getsize(y)/1e6)
    shutil.copy(f"{C}{k}.glb",G+k+".glb"); print("PAKET",k,[round(q,2) for q in b],"glb %.2f"%(os.path.getsize(G+k+".glb")/1e6))
