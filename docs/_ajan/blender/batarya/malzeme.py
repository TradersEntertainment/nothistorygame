# malzeme.py — top dökümhanesi malzemeleri: dökme tunç, yontma meşe, dövme demir, kendir halat, çuval, deri, toprak, sepet, taş gülle.
# Yükseklikler METRE. Desenler 'yer' (topun kendi yeri), 'lif' (parçanın damarı) ve 'cev' (açı, boy, r) koordinatından okunur.
from araz import *
import malz, sus
from malz import M, hx
class M2(M):
    def __init__(s, ad):
        super().__init__(ad); s.yer = s.attr("yer").outputs["Vector"]; s.lif = s.attr("lif").outputs["Vector"]; s.cev = s.attr("cev").outputs["Vector"]; s.ad = ad
    def rs(s,k): return s.mat('FRACT',s.mat('MULTIPLY',s.rnd,k))
    def top_(s,*a):
        o = a[0]
        for b in a[1:]: o = s.mat('ADD',o,b)
        return o
    def car(s,*a):
        o = a[0]
        for b in a[1:]: o = s.mat('MULTIPLY',o,b)
        return o
    def cik(s,a,b): return s.mat('SUBTRACT',a,b)
    def enb(s,*a):
        o = a[0]
        for b in a[1:]: o = s.mat('MAXIMUM',o,b)
        return o
    def ters(s,a): return s.mat('SUBTRACT',1.,a)
    def vek(s,x,y,z):
        d = s.n("ShaderNodeCombineXYZ"); [s.bag(q,d.inputs[i]) for i,q in enumerate((x,y,z))]; return d.outputs[0]
    def kay(s,v,o): d = s.n("ShaderNodeVectorMath",operation='ADD'); s.bag(v,d.inputs[0]); s.bag(o,d.inputs[1]); return d.outputs[0]
    def uzak(s,v,c,r0,r1,ol=(1,1,1)):
        """c'ye r0'dan yakın 1, r1'den uzak 0. ol: eksen ölçeği (yassı küre)"""
        d = s.n("ShaderNodeVectorMath",operation='DISTANCE'); s.bag(s.olc(v,ol),d.inputs[0]); s.bag(tuple(a*b for a,b in zip(c,ol)),d.inputs[1]); return s.ara(d.outputs["Value"],r0,r1,1.,0.)
    def top3(s,a,b): return s.kay(a,b)
    def resim(s,ad,u,v):
        d = s.n("ShaderNodeTexImage",interpolation='Cubic',extension='REPEAT'); d.image = sus.harita(ad); s.bag(s.vek(u,v,0.),d.inputs["Vector"]); return s.ayir(d.outputs["Color"])[0]
    def yon(s): g = s.n("ShaderNodeNewGeometry"); return s.ayir(g.outputs["Normal"])     # dünya normali; [2] = yukarı
    def kuytu(s, mes, a=0.35, b=0.95, n=10):
        d = s.n("ShaderNodeAmbientOcclusion",samples=n); d.inputs["Distance"].default_value = mes; return s.ara(d.outputs["AO"],a,b,1.,0.)
_c = {}
def bir(ad, f):
    if ad not in _c: _c[ad] = f(M2(ad))
    return _c[ad]
def sifirla(): _c.clear(); sus._im.clear()
def k_(c,q): return tuple(min(1.,x*q) for x in c)
# ------------------------------------------------------------------ tunç
def tunc2(ad, sus_=(), falya=None, agiz=None, ol=1.0, elde=(), rag=0.15, pas=1.0, isk=1.0, yama=(), duz_=False, delik=None, fdel=None):
    """dökme tunç. sus_: [(harita, zmerkez, en, tekrar, yükseklik m, r alt sınırı)] çevre kuşağı ya da ("hac",x,z,çap,yük,r) madalyon (üstte) ya da ("yuz",harita,r merkez,en,tekrar,yük) ağız alnında halka
    falya: (x,y,z) ağızotu isi; agiz: ağız z'si; elde: [(merkez, r)] el değip parlayan yerler; delik: namlu içi yarıçapı; ol: ayrıntı ölçeği (dev top 3); rag: namlu yarıçapı"""
    dl_ = delik or rag*0.40; fr_ = fdel or 0.0125*ol      # fr_: ağızotu deliğinin yarıçapı
    def f(m):
        y = m.yer; d = m.ayir(y); x_,y_,z_ = d[0],d[1],d[2]; aci = m.mat('ARCTAN2',x_,y_); rr = m.mat('SQRT',m.top_(m.car(x_,x_),m.car(y_,y_)))
        cs = m.vek(m.car(z_,1.),m.car(m.mat('COSINE',aci),rag),m.car(m.mat('SINE',aci),rag))
        g = m.gur(y,5./ol,6,0.60); g2 = m.gur(y,21./ol,6,0.64); g3 = m.gur(y,75./ol,5,0.68); ince = m.gur(y,260./ol,3,0.7)
        # döküm izleri: mala (çevre) çizgileri, ince dalga, gözenek, soğuk birleşme çizgisi
        mala = m.gur(m.olc(cs,(230./ol,2.2/rag*0.15,2.2/rag*0.15)),1.,4,0.62); mala = m.car(m.cik(mala,0.5),m.ara(m.gur(y,3.2/ol,3),0.36,0.62,0.15,1.))
        gz = m.vor(m.kay(y,m.olc(m.n_renk(y,40./ol),(0.004*ol,)*3)),115./ol); gc = m.ayir(m.vor(m.kay(y,m.olc(m.n_renk(y,40./ol),(0.004*ol,)*3)),115./ol,'F1',"Color"))[0]; gm = m.car(m.ara(m.gur(y,5.0/ol,4,0.6),0.52,0.67),m.ara(gc,0.35,0.95,0.,1.)); goz = m.car(m.ara(gz,0.05,m.karf(gc,0.10,0.34),1.,0.),m.ara(gm,0.,0.25))
        ib = m.kay(y,m.olc(m.n_renk(y,22./ol),(0.010*ol,)*3)); ig = m.vor(ib,30./ol); ic1 = m.ayir(m.vor(ib,30./ol,'F1',"Color")); iri = m.car(m.ara(ig,0.02,m.karf(ic1[0],0.03,0.19),1.,0.),m.mat('GREATER_THAN',ic1[1],0.925)); goz = m.enb(goz,iri)          # seyrek iri boşluk
        sg = m.gur(m.olc(cs,(9./ol,1.1/rag*0.15,1.1/rag*0.15)),1.,4,0.55); soguk = m.car(m.ara(m.mat('ABSOLUTE',m.cik(sg,0.5)),0.,0.012,1.,0.),m.ara(m.gur(y,2.4/ol,3),0.52,0.62))
        el0 = 0.
        for c,r0 in elde: el0 = m.enb(el0,m.uzak(y,c,r0*0.35,r0*1.15))
        hamy = m.car(m.ara(m.gur(y,4.2/ol,4,0.6),0.44,0.62,0.10,1.),m.ters(m.car(el0,0.85)) if elde else 1.)      # ham kalmış döküm yüzü
        H = m.top_(m.car(m.cik(g2,0.5),0.00016*ol**0.7),m.car(m.cik(g3,0.5),hamy,0.00052*ol**0.7),m.car(mala,0.0006*ol**0.6),m.car(goz,-0.0009*ol**0.6),m.car(soguk,-0.0003*ol**0.6),m.car(m.cik(ince,0.5),hamy,0.00045*ol**0.6))
        # vuruk: seyrek darbe eziği, ağız yüzünde sık; dibi koyu, kenarı parlak
        vv = m.kay(y,m.olc(m.n_renk(y,34./ol),(0.030*ol,)*3)); vd = m.vor(vv,24./ol); vc = m.ayir(m.vor(vv,24./ol,'F1',"Color")); vm = m.mat('GREATER_THAN',vc[1],m.karf(m.ara(m.cik(z_,agiz),0.03*ol,0.10*ol),0.76,0.955) if agiz is not None else 0.955); vr = m.karf(vc[0],0.05,0.20); vk = m.car(m.ara(m.mat('DIVIDE',vd,vr),0.35,1.,1.,0.),vm); vb = m.car(m.ara(m.mat('ABSOLUTE',m.cik(m.mat('DIVIDE',vd,vr),1.02)),0.,0.30,1.,0.),vm); H = m.top_(H,m.car(vk,-0.00095*ol**0.6))
        dyv = m.kuytu(0.011*ol**0.8,0.22,0.80,8)      # dar yivde birikmiş kir
        if agiz is not None: tor = m.car(m.ara(m.cik(z_,agiz),0.004*ol,0.012*ol,1.,0.),m.ara(m.gur(y,14./ol,3),0.36,0.60)); torn = m.gur(m.vek(m.car(rr,520./ol),m.car(m.mat('COSINE',aci),0.9),m.car(m.mat('SINE',aci),0.9)),1.,3,0.6); H = m.top_(H,m.car(tor,m.cik(torn,0.5),0.00095*ol**0.6))      # alın yüzünde eğe/torna izi
        # kabartma süs
        tasma = 0.; oyuk = 0.; sm = 0.; SH = 0.
        for q in sus_:
            ra_ = q[0] == "hac"
            if q[0] == "hac": _,x0,z0,cap,yk,ra = q; u = m.mat('ADD',m.mat('DIVIDE',m.cik(m.car(aci,ra),x0),cap),0.5); v = m.cik(0.5,m.mat('DIVIDE',m.cik(z_,z0),cap)); kes = m.car(m.ara(m.mat('SQRT',m.top_(m.car(m.cik(u,0.5),m.cik(u,0.5)),m.car(m.cik(v,0.5),m.cik(v,0.5)))),0.485,0.495,1.,0.),m.mat('GREATER_THAN',y_,0.))
            elif q[0] == "yuz": _,hr,r0_,en,tk,yk = q; u = m.car(aci,tk/TAU); v = m.top_(0.5,m.mat('DIVIDE',m.cik(rr,r0_),en)); kes = m.car(m.ara(m.mat('ABSOLUTE',m.cik(v,0.5)),0.49,0.5,1.,0.),m.mat('LESS_THAN',m.cik(z_,agiz),0.03*ol)); q = (hr,)
            else: hr,z0,en,tk,yk,ra = q; u = m.car(aci,tk/TAU); v = m.cik(0.5,m.mat('DIVIDE',m.cik(z_,z0),en)); kes = m.ara(m.mat('ABSOLUTE',m.cik(v,0.5)),0.49,0.5,1.,0.)
            kes = m.car(kes,m.mat('GREATER_THAN',rr,ra)) if len(q) > 1 else kes; t = m.car(m.resim(q[0],u,v),kes); SH = m.top_(m.car(t,yk),SH); tasma = m.enb(tasma,t); oyuk = m.enb(oyuk,m.car(kes,m.ara(t,0.05,0.55,1.,0.),1.))
        for (yx,yz,yr) in yama:      # döküm boşluğuna çakılmış tunç tapa
            u = m.cik(m.car(aci,rag),yx); v = m.cik(z_,yz); q = m.mat('SQRT',m.top_(m.car(u,u),m.car(v,v))); hal = m.car(m.ara(m.mat('ABSOLUTE',m.cik(q,yr)),0.,0.0016*ol,1.,0.),m.mat('GREATER_THAN',y_,-0.2*rag)); H = m.top_(H,m.car(hal,-0.0012*ol**0.7)); sm = m.enb(sm,hal)
        H = m.top_(H,SH)
        # kuytu: geometri AO + kabartma dipleri
        kg = m.kuytu(0.035*ol**0.8,0.30,0.92,12); kg = m.car(kg,m.karf(m.uzak(y,falya,0.10*ol,0.15*ol),1.,0.45)) if falya else kg; ka = m.enb(kg,m.car(goz,0.7),m.car(sm,0.8)); ks = m.enb(ka,m.car(oyuk,0.66)); ka2 = m.kuytu(0.13*ol**0.8,0.35,0.95,12)
        n_ = m.yon(); ust = m.ara(n_[2],-0.1,0.9); elle_ = m.car(m.karf(ust,0.30,1.),m.ara(m.gur(y,2.7/ol,3,0.5),0.34,0.62,0.40,1.)); dar_ = m.car(m.kenar(0.0095*ol**0.8,0.03,0.24),m.ara(g3,0.30,0.56),m.ara(m.gur(y,9./ol,4,0.6),0.36,0.56,0.25,1.)); kenar = m.car(elle_,m.enb(dar_,m.car(m.kenar(0.018*ol**0.8,0.016,0.19),m.ara(m.top_(m.car(g2,0.5),m.car(g3,0.5)),0.32,0.60,0.25,1.))),m.ters(m.ara(ka,0.10,0.55))); sirt = m.enb(m.car(kenar,0.95),m.car(vb,m.ara(g3,0.45,0.60),0.15),m.car(m.ara(tasma,0.62,0.95),m.ara(g2,0.28,0.56,0.35,0.95)))
        # renkler: ham tunç -> kahverengi oksit -> zeytin/gri patina -> kuytuda bakır yeşili
        ham = m.kar(m.ara(g2,0.32,0.68),hx("71522f"),hx("8f6e40")); ham = m.kar(m.ara(m.rnd,0.,1.,0.,0.12),ham,hx("836a40"))
        n_ = m.yon(); alt_k = m.car(m.ara(n_[2],0.10,-0.75),m.ara(g2,0.30,0.60,0.55,1.),0.40)      # gölgede kalan karın: koyu oksit
        ok = m.ara(m.top_(m.car(g,0.34),m.car(g2,0.34),m.car(g3,0.24),m.car(ince,0.08)),0.40,0.60); a = m.kar(m.car(ok,0.80),ham,m.kar(m.ara(g3,0.35,0.7),hx("48321c"),hx("68492a"))); yas = m.car(m.ara(m.gur(y,2.6/ol,6,0.64),0.44,0.60),m.ters(m.car(el0,0.8)) if elde else 1.); a = m.kar(m.car(yas,0.66),a,m.kar(g3,hx("352a1a"),hx("5c4c2e")))
        a = m.kar(alt_k,a,hx("33241a")); a = m.kar(m.car(m.ara(ince,0.50,0.70),0.20),a,hx("3a2a14"))
        cz1 = m.gur(m.vek(m.top_(m.car(x_,60./ol),m.car(z_,14./ol)),m.car(y_,60./ol),m.car(z_,3.5/ol)),1.,3,0.55); cz2 = m.gur(m.vek(m.car(x_,9./ol),m.top_(m.car(y_,9./ol),7.),m.top_(m.car(z_,75./ol),m.car(x_,22./ol))),1.,3,0.55); ciz = m.car(m.enb(m.ara(m.mat('ABSOLUTE',m.cik(cz1,0.5)),0.,0.009,1.,0.),m.ara(m.mat('ABSOLUTE',m.cik(cz2,0.5)),0.,0.008,1.,0.)),m.ara(m.gur(y,6.5/ol,4,0.6),0.48,0.62)); H = m.top_(H,m.car(ciz,-0.00018*ol**0.6))      # ince kullanım çizikleri
        a = m.kar(m.car(m.ara(m.car(mala,1.),-0.10,0.14),0.09),a,hx("80623a"))
        zey = m.car(m.ara(m.gur(y,3.4/ol,6,0.62),0.44,0.66),m.ara(g3,0.30,0.62,0.35,1.),m.karf(ust,0.45,0.95)); a = m.kar(m.car(zey,0.30),a,m.kar(g2,hx("45432f"),hx("66684f")))
        yb = m.gur(y,13./ol,6,0.70); ys = m.car(m.enb(m.car(ka,m.ara(yb,0.34,0.58,0.15,1.)),m.car(oyuk,m.ara(yb,0.46,0.70,0.04,0.62)),m.car(ka2,m.ara(yb,0.50,0.64,0.,0.72))),pas); ak = m.car(m.ara(m.gur(m.vek(m.car(x_,46./ol),m.car(y_,3.2/ol),m.car(z_,46./ol)),1.,4,0.6),0.55,0.72),m.ara(m.gur(y,2.6/ol,3),0.52,0.68),0.34*pas); ys = m.mat('MINIMUM',m.enb(ys,ak),1.)
        a = m.kar(m.car(m.ara(ka2,0.18,0.85),m.ara(yb,0.32,0.60,0.35,1.),0.50),a,hx("2a1e14")); a = m.kar(m.enb(m.car(ks,0.70),m.car(goz,0.95),m.car(dyv,m.ara(g2,0.30,0.55,0.5,1.),0.82)),a,hx("1a120b")); a = m.kar(m.car(ys,m.ters(m.car(goz,0.8)),0.80),a,m.kar(m.ara(g3,0.32,0.70),hx("3b4a38"),hx("728065")))
        kuf = m.car(m.enb(m.ara(kg,0.24,0.66),m.car(ak,m.ara(ka2,0.10,0.45),1.6)),m.ara(m.top_(m.car(yb,0.80),m.car(g3,0.20)),0.455,0.585),m.ters(m.car(goz,0.8)),min(1.,pas),m.ara(m.gur(y,9.5/ol,5,0.66),0.475,0.575)); kob = m.gur(m.kay(y,m.olc(m.n_renk(y,24./ol),(0.022*ol,)*3)),11./ol,6,0.72); kle = m.car(m.ara(m.top_(m.car(kob,0.72),m.car(g3,0.20),m.car(ka2,0.30),m.car(m.gur(y,2.3/ol,3,0.5),0.16)),0.722,0.775),m.ters(m.car(goz,0.8)),m.ters(m.car(el0,0.9)) if elde else 1.,min(1.,pas)); kuf = m.enb(kuf,kle); a = m.kar(m.car(m.ara(m.top_(m.car(kob,0.72),m.car(g3,0.20),m.car(ka2,0.30),m.car(m.gur(y,2.3/ol,3,0.5),0.16)),0.640,0.735),0.78),a,hx("29231a")); kuf = m.car(kuf,m.ara(m.gur(y,4.2/ol,3,0.5),0.47,0.60)); a = m.kar(m.car(kuf,0.76),a,m.kar(m.ara(m.gur(y,30./ol,4,0.65),0.34,0.64),hx("3b5146"),hx("76917f")))
        # parlayan yerler: sırt + el değen
        el = 0.
        for c,r0 in elde: el = m.enb(el,m.uzak(y,c,r0*0.35,r0))
        el = m.car(el,m.ara(m.top_(m.car(g2,0.25),m.car(g3,0.45),m.car(ince,0.30)),0.38,0.60,0.30,1.),m.ters(ks)) if elde else 0.
        sr_ = m.car(m.ara(n_[2],0.55,0.98),m.ara(m.gur(y,3.0/ol,4,0.6),0.36,0.60,0.15,1.),0.16)      # üst sırt: el, bez ve hava değen şerit
        pr = m.car(m.mat('MINIMUM',m.enb(m.car(sirt,0.88),m.car(el,0.62),sr_),1.),m.ters(m.car(alt_k,0.8)),m.ters(m.car(kuf,0.85))); a = m.kar(pr,a,m.kar(g3,hx("ab7f42"),hx("d2a562")))
        # is
        si = 0.
        if falya: fx,fy,fz = falya; fd = m.uzak(m.kay(m.kay(y,m.olc(m.n_renk(y,12./ol),(0.050*ol,)*3)),m.olc(m.n_renk(y,45./ol),(0.014*ol,)*3)),(fx+0.032*ol,fy+0.020*ol,fz+0.072*ol),0.055*ol,0.225*ol,(1.10,0.70,0.66)); yel = m.gur(m.vek(m.car(x_,34./ol),m.car(y_,34./ol),m.car(z_,6./ol)),1.,4,0.6); isf = m.gur(m.kay(y,m.olc(m.n_renk(y,9./ol),(0.05*ol,)*3)),19./ol,6,0.70); fd = m.car(m.mat('POWER',fd,1.10),m.ara(isf,0.25,0.72,0.80,1.06),m.ara(yel,0.22,0.74,0.80,1.),m.ara(m.top_(m.car(g3,0.5),m.car(ince,0.5)),0.28,0.66,0.74,1.)); cn_ = m.uzak(m.kay(y,m.olc(m.n_renk(y,30./ol),(0.016*ol,)*3)),(fx+0.008*ol,fy+0.008*ol,fz+0.008*ol),0.036*ol,0.070*ol); si = m.car(fd,1.45,m.ters(m.car(m.enb(dar_,m.car(tasma,0.5)),m.ters(cn_),0.70))); kul = m.car(m.uzak(m.kay(y,m.olc(m.n_renk(y,40./ol),(0.03*ol,)*3)),(fx+0.015*ol,fy-0.005*ol,fz+0.022*ol),0.012*ol,0.100*ol),m.ara(m.top_(m.car(isf,0.55),m.car(g3,0.25),m.car(ince,0.20)),0.46,0.60),m.ters(m.uzak(y,(fx,fy,fz),fr_*1.5,fr_*2.2,(1.,0.02,1.)))); si = m.enb(si,m.car(cn_,m.ara(g2,0.30,0.60,0.74,0.94)))
        if agiz is not None:
            zz = m.cik(z_,agiz); yy = m.gur(m.vek(m.car(z_,3./ol),m.car(m.mat('COSINE',aci),3.),m.car(m.mat('SINE',aci),3.)),1.6,5,0.62); b = m.ara(m.top_(zz,m.car(m.cik(yy,0.5),-0.42*ol)),0.01*ol,0.26*ol,1.,0.); rn = m.gur(y,0.62/rag,7,0.66); sv = m.gur(m.vek(m.car(m.mat('COSINE',aci),1.1),m.car(m.mat('SINE',aci),1.1),3.7),1.,2,0.5); isn = m.gur(m.vek(m.car(m.mat('COSINE',aci),7.5),m.car(m.mat('SINE',aci),7.5),m.mat('DIVIDE',rr,rag*1.4)),1.,4,0.62); ic_ = m.ara(m.top_(rr,m.car(m.cik(rn,0.5),-0.16*rag),m.car(m.cik(sv,0.5),-0.30*rag),m.car(m.cik(isn,0.5),-0.26*rag),m.car(m.cik(m.gur(y,26./ol,5,0.7),0.5),-0.10*rag),m.car(y_,-0.20)),dl_*0.95,dl_+0.80*rag,1.,0.); ic_ = m.car(m.top_(m.car(m.mat('POWER',ic_,1.15),1.05),0.03),m.ara(m.top_(m.car(g3,0.5),m.car(ince,0.5)),0.26,0.64,0.72,1.))
            pah_ = m.car(m.ara(rr,dl_*1.02,dl_*1.05),m.ara(rr,dl_*1.13,dl_*1.22,1.,0.),m.mat("LESS_THAN",zz,0.03*ol),m.ara(m.top_(m.car(g2,0.5),m.car(g3,0.5),m.car(y_,-0.6/rag*0.15)),0.36,0.58,0.15,1.)); cz_ = m.gur(m.vek(m.car(m.mat('COSINE',aci),17.),m.car(m.mat('SINE',aci),17.),m.car(z_,2.4/ol)),1.,3,0.6); icm = m.car(m.ara(rr,dl_*1.02,dl_*1.05,1.,0.),m.mat("LESS_THAN",zz,1.2*ol)); alt_ = m.ara(m.mat('DIVIDE',y_,dl_),-0.15,-0.95); surt = m.car(icm,m.ara(m.top_(cz_,m.car(alt_,0.16)),0.50,0.70),m.karf(m.ara(zz,0.05*ol,0.75*ol),1.,0.25))
            a = m.kar(m.car(tor,m.ara(torn,0.50,0.72),0.42),a,hx("a37b45")); a = m.kar(m.car(tor,m.ara(torn,0.48,0.30),0.45),a,hx("2a1d12"))      # eğe izi renkte de okunur
            si = m.enb(si,m.car(b,m.karf(m.ara(zz,0.004*ol,0.03*ol),ic_,m.karf(ust,0.34,0.72)),m.ara(g3,0.25,0.55,0.55,1.)))
            si = m.car(m.enb(si,m.car(icm,m.karf(m.ara(zz,0.02*ol,0.10*ol),0.86,1.))),m.ters(m.car(pah_,0.45)),m.ters(m.car(surt,m.karf(m.ara(zz,0.015*ol,0.06*ol),0.08,0.))))      # namlu içi: dudakta sıyrık, içeride mat kurum
            si = m.enb(si,m.car(m.ara(zz,0.02*ol,0.55*ol,1.,0.),m.ara(m.gur(y,7./ol,5,0.65),0.34,0.64,0.06,0.42),m.karf(ust,0.45,1.),m.ters(m.car(kenar,0.7)),m.ters(icm)))
            pr = m.car(pr,m.karf(m.ara(rr,dl_+0.16*rag,dl_+0.44*rag),m.karf(m.ara(zz,0.012*ol,0.03*ol),0.25,1.),1.),m.ters(m.car(icm,0.9)))      # is altında kalan alın yüzünde parlak benek olmaz      # namlunun önünde ince is perdesi
        if falya or agiz is not None:
            si = m.mat("MINIMUM",m.car(si,1.45*isk),1.); a = m.kar(m.car(si,0.95),a,m.kar(m.ara(g3,0.3,0.7),hx("0d0a08"),hx("261d16")))
            if falya: a = m.kar(m.car(kul,0.20,m.ters(m.ara(ka,0.25,0.75))),a,m.kar(g3,hx("6a6156"),hx("9a9080"))); fk = m.car(m.kenar(0.004*ol**0.8,0.04,0.26),m.ara(g3,0.28,0.50),m.uzak(y,falya,0.10*ol,0.16*ol),m.ters(m.ara(ka,0.35,0.8))); dh = m.mat('SQRT',m.top_(m.mat('POWER',m.cik(x_,fx),2.),m.mat('POWER',m.cik(z_,fz),2.))); hk = m.car(m.ara(dh,fr_*2.6,fr_*2.9),m.ara(dh,fr_*3.1,fr_*3.6,1.,0.),m.ara(g3,0.30,0.52,0.30,1.),m.mat('GREATER_THAN',y_,fy-0.05*ol)); kd_ = m.car(m.ara(m.top_(dh,m.car(m.cik(g3,0.5),fr_*1.2)),fr_*1.15,fr_*2.7,1.,0.),m.mat('GREATER_THAN',y_,fy-0.10*ol)); a = m.kar(m.car(fk,0.92),a,hx("b98a55")); a = m.kar(m.car(hk,0.25),a,hx("8f6a3f")); a = m.kar(m.car(kd_,0.95),a,hx("050403")); pr = m.car(m.enb(pr,fk,m.car(hk,0.3)),m.ters(m.car(kd_,0.95)))
            if agiz is not None: a = m.kar(m.car(icm,m.ara(zz,0.002*ol,0.024*ol,0.72,1.),m.ters(m.car(surt,m.ara(zz,0.01*ol,0.05*ol,0.12,0.)))),a,m.kar(m.ara(m.gur(y,44./ol,5,0.7),0.46,0.66),hx("020202"),m.kar(m.ara(zz,0.010*ol,0.09*ol),m.kar(m.ara(cz_,0.42,0.60),hx("0a0806"),hx("241a12")),hx("050403")))); H = m.top_(H,m.car(icm,m.cik(m.gur(y,60./ol,5,0.7),0.5),0.0032*ol**0.6))      # namlu içi derine doğru kapkara
            if agiz is not None: ca = m.car(m.kenar(0.012*ol,0.05,0.35),m.ara(g3,0.46,0.60),m.ara(m.cik(z_,agiz),0.02*ol,0.06*ol,1.,0.),m.ters(icm),m.ara(rr,dl_+0.34*rag,dl_+0.48*rag)); a = m.kar(m.car(ca,0.85),a,hx("bf8a50")); pr = m.enb(pr,ca,m.car(pah_,0.45))
        else: si = 0.
        ort = m.enb(m.car(ys,0.92),m.car(zey,0.15),m.car(kuf,0.95),si); met = m.car(m.ters(ort),m.karf(ok,1.,0.80)); met = m.enb(met,m.car(pr,m.ters(m.car(si,0.75))))
        p = m.karf(g2,0.30,0.42); p = m.karf(m.enb(ok,yas),p,m.karf(m.ara(m.top_(m.car(g2,0.5),m.car(g3,0.5)),0.36,0.62),0.40,0.64)); p = m.karf(ort,p,0.82); p = m.karf(si,p,0.93) if (falya or agiz is not None) else p; p = m.karf(m.car(ks,0.8),p,0.80); p = m.karf(m.car(pr,m.ters(m.car(si,0.4))),p,m.karf(m.ara(m.top_(m.car(g2,0.4),m.car(g3,0.6)),0.38,0.62),0.17,0.40)); p = m.top_(p,m.car(m.cik(ince,0.5),0.07))
        return m.son(a,p,met,H,1.0,bevel=0.0024*ol**0.8)
    return bir(ad,f)
# ------------------------------------------------------------------ meşe
def mese2(h="6f563a", gri=0.45, yag=(), camur=0.0, halka=1.0, kes=1.0, ad="", koyu=1.0, pah=0.004, balta=1.0, cubuk=None, pasli=(), toz=("5e4d38","83705a"), jant=None, eski=0.0, civata=(), ton=1.0, asin_=(), budak=(), agar=1.0, camur_h=0.20, yarik=0.0):
    """yontma meşe: halka yayları, gözenek, budak, boyuna çatlak, keser izi; güneşte ağarma, yağ/is lekesi, dipte çamur. halka: desen iriliği. pasli: [(eksen, merkez, yarı)] demir kuşak altından sızan pas; jant: (r0, r1, güç) teker çevresinde toz"""
    def f(m):
        c = hx(h); derz = 0.
        if cubuk:                                       # (tahta sayısı, ortalama yarıçap)
            nc,Rc = cubuk; cd = m.ayir(m.cev); ti = m.mat('ADD',m.car(cd[0],nc/TAU),0.0); fr = m.mat('FRACT',ti); no = m.mat('MODULO',m.mat('ADD',m.mat('FLOOR',ti),nc*4.),float(nc)); m.rnd = m.mat('FRACT',m.car(m.mat('SINE',m.mat('ADD',m.car(no,12.9898),m.car(m.rnd,9.)) ),43758.5453)); tw = TAU*Rc/nc
            m.lif = m.vek(cd[1],m.car(m.cik(fr,0.5),tw),m.cik(cd[2],Rc)); derz = m.ara(m.car(m.mat('MINIMUM',fr,m.ters(fr)),tw),0.0008,0.0034,1.,0.)
        l = m.lif; q = m.ayir(l); r1,r2,r3 = m.rs(7.31),m.rs(13.7),m.rs(29.3); of = m.vek(m.car(r1,40.),m.car(r2,40.),m.car(r3,40.)); p = m.kay(l,of); w = m.yer; hl = halka
        # budak: seyrek; halkalar çevresinden dolanır
        bv = m.olc(p,(1.5/hl**0.5,4.2/hl**0.5,4.2/hl**0.5)); bd = m.vor(bv,1.); bs = m.ayir(m.vor(bv,1.,'F1',"Color"))[0]; bvar = m.ara(bs,0.60,0.64)
        for (by_,bz_,br_) in budak: wd = m.ayir(m.kay(w,m.olc(m.n_renk(w,14.),(0.022,)*3))); db = m.car(m.mat('SQRT',m.top_(m.mat('POWER',m.car(m.cik(wd[1],by_+0.011),1.25),2.),m.mat('POWER',m.car(m.cik(wd[2],bz_+0.011),0.80),2.))),0.078/br_); bvar = m.enb(m.car(bvar,m.mat('GREATER_THAN',db,0.40)),m.mat('LESS_THAN',db,0.40)); bd = m.mat('MINIMUM',bd,db)
        bk = m.car(m.ara(bd,0.30,0.05),bvar); bi = m.car(m.ara(bd,0.085,0.070),bvar)
        # ağacın özü parçanın dışında: kesitte yay, yüzde uzun kemer
        dy = m.top_(q[1],m.car(m.cik(r1,0.5),0.30*hl),m.car(m.cik(m.gur(m.vek(m.car(q[0],0.9/hl),r1,5.),1.,2),0.5),0.16*hl)); dz = m.top_(q[2],m.karf(m.mat('GREATER_THAN',r2,0.5),m.karf(r3,0.06*hl,0.24*hl),m.karf(r3,-0.24*hl,-0.06*hl)),m.car(m.cik(m.gur(m.vek(m.car(q[0],0.9/hl),r2,9.),1.,2),0.5),0.16*hl))
        R0 = m.mat('SQRT',m.top_(m.car(dy,dy),m.car(dz,dz))); R0 = m.top_(R0,m.car(m.cik(m.gur(m.olc(p,(1.4/hl,9./hl,9./hl)),1.,4,0.55),0.5),0.030*hl),m.car(bk,0.030*hl))
        hal = m.gur(m.vek(m.car(R0,150./hl),r3,0.),1.,2,0.5); ge = m.gur(m.vek(m.car(R0,42./hl),r1,3.),1.,2,0.5)                      # yıl halkası + geniş bant
        lif = m.gur(m.olc(p,(3.6/hl,130./hl,130./hl)),1.,4,0.70); goz = m.car(m.ara(m.gur(m.olc(p,(8./hl,170./hl,170./hl)),1.,2,0.5),0.60,0.70),m.ara(hal,0.62,0.42)); leke = m.gur(w,2.6/hl**0.4,6,0.62); ince = m.gur(p,120./hl,3)
        a = m.kar(m.ara(ge,0.34,0.66),k_(c,1.22),k_(c,0.72)); a = m.kar(m.ara(hal,0.49,0.61,0.,0.62),a,k_(c,0.44)); a = m.kar(m.ara(lif,0.42,0.55,0.66,0.),a,k_(c,0.38)); a = m.kar(m.car(goz,0.72),a,k_(c,0.20)); lif2 = m.gur(m.olc(p,(2.4/hl,64./hl,64./hl)),1.,3,0.62); a = m.kar(m.ara(lif2,0.40,0.49,0.60,0.),a,k_(c,0.34)); a = m.kar(m.ara(lif2,0.54,0.68,0.,0.34),a,k_(c,1.55))
        a = m.kar(m.car(m.rnd,min(0.8,0.46*ton)),a,k_(hx("4c3a28"),1.)); a = m.kar(m.ara(m.rs(17.9),0.5,1.,0.,min(0.75,0.50*ton)),a,hx("8f7350")); a = m.kar(m.ara(m.rs(41.3),0.62,1.,0.,min(0.62,0.26*ton)),a,m.kar(lif,hx("4a433a"),hx("8c8372"))) if ton > 1.2 else a; a = m.kar(m.ara(m.rs(53.9),0.66,1.,0.,min(0.50,0.20*ton)),a,m.kar(lif,hx("3f2414"),hx("84532f"))) if ton > 1.2 else a
        a = m.kar(m.car(m.ara(bk,0.05,0.95),0.56),a,k_(c,0.40)); a = m.kar(m.car(bi,0.80),a,m.kar(m.ara(m.gur(m.vek(m.car(bd,90.),r1,0.),1.,1),0.4,0.6),hx("3a2616"),hx("5a3b21")))
        # çatlaklar: damar boyunca kılcal + birkaç derin yarık
        cn = m.gur(m.olc(p,(0.95/hl,24./hl,24./hl)),1.,3,0.45); ct = m.car(m.ara(m.mat('ABSOLUTE',m.cik(cn,0.5)),0.002,0.013,1.,0.),m.ara(m.gur(m.olc(p,(1.1/hl,3.5/hl,3.5/hl)),1.,2),0.545-0.025*eski,0.62-0.025*eski),kes,m.ara(m.attr("ucg").outputs["Fac"],0.22,0.50,1.,0.)); a = m.kar(m.car(ct,0.80),a,hx("1a110a"))
        yar = 0.; ez = 0.
        if eski > 0:                                    # yaşlı kalas: birkaç uzun kuruma yarığı, darbe ezikleri, koyu çizik
            yn = m.gur(m.kay(m.olc(p,(0.17/hl,7.0/hl,7.0/hl)),m.vek(3.,m.car(m.cik(m.gur(m.olc(p,(14./hl,30./hl,30./hl)),1.,3,0.6),0.5),0.09),0.)),1.,2,0.35); ym = m.car(m.ara(m.gur(m.olc(p,(1.5/hl,2.4/hl,2.4/hl)),1.,2),0.52-yarik,0.64-yarik),m.ara(m.gur(m.olc(p,(12./hl,3./hl,3./hl)),1.,3,0.6),0.30,0.55,0.25,1.)); yar = m.car(m.ara(m.mat('ABSOLUTE',m.cik(yn,0.5)),0.0015,m.karf(ym,0.002,0.0095),1.,0.),ym,eski,m.ara(m.attr("ucg").outputs["Fac"],0.22,0.50,1.,0.)); a = m.kar(m.car(yar,0.92),a,hx("120b06"))
            ev = m.vor(m.kay(m.olc(w,(1.,1.,1.)),m.olc(m.n_renk(w,30.),(0.012,)*3)),13./hl**0.5); em = m.ayir(m.vor(m.kay(m.olc(w,(1.,1.,1.)),m.olc(m.n_renk(w,30.),(0.012,)*3)),13./hl**0.5,'F1',"Color")); ez = m.car(m.ara(ev,m.karf(em[0],0.06,0.24),0.02,0.,1.),m.mat('GREATER_THAN',em[1],0.70),eski); a = m.kar(m.car(ez,0.42),a,k_(c,0.34))
            cz = m.car(m.ara(m.mat('ABSOLUTE',m.cik(m.gur(m.olc(m.kay(w,m.vek(m.car(q[1],0.8),m.car(q[0],0.9),0.)),(2.2,19.,19.)),1.,2,0.4),0.5)),0.,0.006,1.,0.),m.ara(m.gur(w,4.,3),0.54,0.64),eski); a = m.kar(m.car(cz,0.55),a,k_(c,1.65))
        # baş kesit: yıl halkaları, özden dışa kılcal çatlak, koyulaşmış gözenek
        bas = m.ara(m.attr("ucg").outputs["Fac"],0.72,0.92); ey = m.top_(q[1],m.car(m.cik(r1,0.5),0.045*hl)); ez_ = m.top_(q[2],m.car(m.cik(r3,0.5),0.040*hl)); R1_ = m.top_(m.mat('SQRT',m.top_(m.car(ey,ey),m.car(ez_,ez_))),m.car(m.cik(m.gur(m.vek(m.car(q[1],9./hl),m.car(q[2],9./hl),r2),1.,3,0.5),0.5),0.020*hl)); ao_ = m.mat('ARCTAN2',ez_,ey); R0 = R1_; hb = m.gur(m.vek(m.car(R1_,170./hl),r3,0.),1.,2,0.55); isin = m.gur(m.vek(m.car(ao_,26.),m.car(R0,2.0/hl),r1),1.,3,0.55); ic_c = m.car(m.ara(m.mat('ABSOLUTE',m.cik(m.gur(m.vek(m.car(ao_,2.6),m.car(R0,1.6/hl),r2),1.,3,0.5),0.5)),0.,0.020,1.,0.),bas,m.ara(R0,0.004*hl,0.014*hl))
        bk_ = m.kar(m.ara(hb,0.40,0.60),k_(c,1.02),k_(c,0.36)); bk_ = m.kar(m.ara(R1_,0.004*hl,0.012*hl,0.75,0.),bk_,k_(c,0.22)); bk_ = m.kar(m.ara(isin,0.40,0.62,0.12,0.),bk_,k_(c,0.30)); bk_ = m.kar(ic_c,bk_,hx("130c07")); a = m.kar(m.car(bas,0.88),a,bk_)
        # keser/rende izi ve ağarma
        ks_ = m.gur(m.vek(m.car(q[0],15./hl**0.7),m.car(q[1],3.),m.top_(m.car(q[2],3.),m.car(r2,30.))),1.,2,0.4); n_ = m.yon(); ust = m.ara(n_[2],-0.2,0.95); a = m.kar(m.car(m.ara(ks_,0.32,0.50,0.30,0.),min(1.,balta),m.ters(bas)),a,k_(c,0.34)); a = m.kar(m.car(m.ara(ks_,0.56,0.70,0.,0.20),min(1.,balta),m.ters(bas)),a,k_(c,1.6))
        ag = m.car(m.ara(leke,0.38,0.66,0.25,1.),m.karf(ust,0.45,agar),gri); a = m.kar(ag,a,m.kar(m.ara(m.top_(m.car(lif,0.6),m.car(hal,0.4)),0.34,0.66),hx("a39b8a"),hx("5c5548")))
        a = m.kar(m.ara(m.gur(w,2.1/hl**0.4,6,0.64),0.46,0.70,0.,0.58),a,hx("2b2017")); a = m.kar(m.car(m.ara(m.gur(m.olc(p,(2.,14./hl,14./hl)),1.,4,0.6),0.54,0.72),0.35),a,hx("241a11")); ke = m.car(m.kenar(0.010*hl**0.5,0.02,0.25),m.ara(m.gur(p,20./hl**0.5,4),0.36,0.62),m.ara(m.gur(w,7.5/hl**0.5,4,0.6),0.49,0.58,0.,1.)); ky = m.car(m.kenar(0.014*hl**0.5,0.02,0.22),m.ters(m.ara(m.gur(w,7.5/hl**0.5,4,0.6),0.43,0.55)),m.ara(m.gur(p,14./hl**0.5,4),0.34,0.58)); a = m.kar(m.car(ky,0.62),a,hx("241a10")); a = m.kar(m.car(ke,0.46),a,k_(c,1.75)); kt = m.enb(m.kuytu(0.035*hl**0.5,0.25,0.80,12),m.car(m.kuytu(0.11*hl**0.5,0.30,0.95,12),0.85)); a = m.kar(m.car(kt,0.84),a,hx("150e08"))
        if cubuk: a = m.kar(m.car(derz,0.92),a,hx("0d0805"))
        for (cn_,r0,g_) in asin_:                       # sürtünüp ağarmış, lifi açılmış yer (kuyruk, el tutulan kenar)
            su = m.car(m.uzak(m.kay(w,m.olc(m.n_renk(w,8.),(0.10,)*3)),cn_,r0*0.35,r0),m.ara(m.gur(m.olc(p,(5.,60.,60.)),1.,4,0.65),0.34,0.60,0.15,1.),m.karf(m.kenar(0.022,0.015,0.20),0.42,1.),g_); a = m.kar(su,a,m.kar(lif,k_(c,1.35),hx("b09a78")))
        yg = 0.
        for (cn_,r0,g_) in yag: yg = m.enb(yg,m.car(m.uzak(m.kay(w,m.olc(m.n_renk(w,9.),(0.10*r0/0.2,)*3)),cn_,r0*0.45,r0),g_))
        if yag: yg = m.car(yg,m.ara(leke,0.28,0.50,0.45,1.)); a = m.kar(m.car(yg,0.80),a,m.kar(m.ara(lif,0.35,0.7),hx("120d08"),hx("2a1d11")))
        if camur > 0: d = m.ayir(m.dunya)[2]; cm = m.car(m.ara(m.top_(d,m.car(m.cik(m.gur(m.dunya,7.,6,0.66),0.5),-0.22*hl**0.5)),0.02,camur_h*hl**0.5,1.,0.),m.ara(m.gur(m.dunya,30.,5,0.7),0.30,0.55,0.35,1.),camur); a = m.kar(m.car(cm,0.85),a,m.kar(ince,hx(toz[0]),hx(toz[1])))
        for (cn_,r0) in civata:                         # demirin meşede açtığı mürekkep karası leke, aşağı akar
            dl = m.uzak(m.kay(w,m.olc(m.n_renk(w,22.),(0.030,)*3)),(cn_[0]+0.015,cn_[1]+0.015-r0*0.55,cn_[2]+0.015),r0*0.35,r0,(1.,0.55,1.25)); a = m.kar(m.car(dl,m.ara(lif,0.30,0.62,1.,0.55),0.66),a,hx("1c1613"))
        for (ek,c0,yr) in pasli:
            d = m.ayir(w)[ek]; ps = m.car(m.ara(m.mat('ABSOLUTE',m.cik(m.top_(d,m.car(m.cik(m.gur(w,26.,4,0.65),0.5),0.05)),c0)),yr,yr+0.040,1.,0.),m.ara(m.gur(w,17.,5,0.7),0.36,0.62,0.15,0.85)); a = m.kar(m.car(ps,0.85),a,m.kar(ince,hx("2c1c10"),hx("5a3d20")))
        if jant: d = m.ayir(w); rj = m.mat('SQRT',m.top_(m.car(d[1],d[1]),m.car(d[2],d[2]))); cm = m.car(m.ara(m.top_(rj,m.car(m.cik(m.gur(w,9.,6,0.68),0.5),0.30)),jant[0],jant[1]),m.ara(m.gur(w,34.,5,0.7),0.30,0.58,0.25,1.),jant[2]); a = m.kar(m.mat("MINIMUM",m.car(cm,0.80),1.),a,m.kar(ince,hx(toz[0]),hx(toz[1]))); sic_ = m.car(m.ara(m.top_(m.car(m.gur(m.olc(p,(7.,26.,26.)),1.,6,0.70),0.62),m.car(m.gur(w,6.,4,0.6),0.38),m.car(m.ara(rj,jant[0]*0.6,jant[1]),0.075)),0.565,0.620),0.40); a = m.kar(sic_,a,m.kar(ince,hx("2e2419"),hx("53442f")))
        pz = m.karf(lif,0.68,0.88); pz = m.karf(yg,pz,0.44) if yag else pz
        H = m.top_(m.car(yar,-0.0050*hl**0.7),m.car(ez,-0.0024*hl**0.5),m.car(ic_c,-0.0030*hl**0.7),m.car(m.cik(lif,0.5),0.0011*hl**0.7),m.car(m.cik(lif2,0.5),0.0015*hl**0.7),m.car(m.cik(hal,0.5),-0.0007*hl**0.7),m.car(ct,-0.0030*hl**0.7),m.car(goz,-0.0004*hl),m.car(m.cik(ks_,0.5),0.0042*balta*hl**0.8),m.car(m.cik(ince,0.5),0.0004*hl),m.car(bk,0.0012*hl),m.car(m.ara(bd,0.075,0.09,0.,1.) if False else bi,-0.0007*hl))
        if cubuk: H = m.top_(H,m.car(derz,-0.0045),m.car(m.cik(m.rnd,0.5),0.0022))
        return m.son(a,pz,0.,H,1.0,bevel=pah)
    return bir("mese2"+str(cubuk)+h+ad+str(gri)+str(halka)+str(camur)+str(balta)+str(eski)+str(ton)+str(agar)+str(budak)+str(camur_h)+str(yarik),f)
# ------------------------------------------------------------------ demir
def demir2(h="3a3836", ol=1.0, pas=0.45, ad="", asin=1.0, yol=None):
    """dövme demir: çekiç yüzleri, tufal, sürtünen kenarda açık demir, kuytuda ve damarda koyu pas"""
    def f(m):
        c = hx(h); w = m.yer; of = m.vek(m.car(m.rnd,31.),m.car(m.rs(5.3),17.),0.); v = m.kay(w,of); g = m.gur(v,9./ol,6,0.64); g2 = m.gur(v,46./ol,5,0.68); ince = m.gur(v,210./ol,3,0.7)
        ck = m.vor(m.kay(v,m.olc(m.n_renk(v,18./ol),(0.02*ol,)*3)),36./ol,'SMOOTH_F1'); ck2 = m.vor(v,62./ol,'SMOOTH_F1'); a = m.kar(m.ara(g2,0.25,0.78),k_(c,0.74),k_(c,1.10)); a = m.kar(m.ara(ck,0.2,0.6,0.,0.18 if yol else 0.22),a,k_(c,1.35))
        tf = m.ara(m.gur(v,24./ol,6,0.7),0.56,0.63); a = m.kar(m.car(tf,0.30),a,hx("292827")); kt = m.kuytu(0.03*ol**0.7,0.30,0.92,10)
        ps = m.mat('MINIMUM',m.top_(m.car(m.ara(m.top_(m.car(g,0.5),m.car(g2,0.25),m.car(ince,0.25)),0.42,0.66),0.80),m.car(kt,m.ara(g2,0.30,0.55),0.9)),1.); ps = m.car(ps,pas); a = m.kar(m.car(ps,0.92),a,m.kar(m.ara(m.top_(m.car(g2,0.5),m.car(ince,0.5)),0.36,0.64),hx("33211a"),hx("573a2a"))); a = m.kar(m.car(kt,0.62),a,hx("0f0b08"))
        ke = m.car(m.kenar(0.005*ol**0.6,0.03,0.28),m.ara(g2,0.30,0.55),asin); 
        if yol: d = m.ayir(w); rj = m.mat('SQRT',m.top_(m.car(d[1],d[1]),m.car(d[2],d[2]))); tb = m.ara(rj,yol*0.9840,yol*0.9905); ke = m.enb(m.car(ke,m.ters(m.car(tb,0.6))),m.car(tb,m.ara(m.mat('ABSOLUTE',d[0]),yol*0.108,yol*0.05,0.30,1.),m.ara(m.top_(m.car(m.gur(m.vek(m.car(d[0],150.),m.car(d[1],11.),m.car(d[2],11.)),1.,5,0.68),0.30),m.car(m.gur(v,11./ol,5,0.66),0.45),m.car(g2,0.25)),0.40,0.62,0.12,0.66))); an = m.mat('FRACT',m.top_(m.car(m.mat('ARCTAN2',d[2],d[1]),5./TAU),0.13)); an = m.car(m.cik(an,0.5),TAU*yol/5.); ekl = m.car(m.ara(m.mat('ABSOLUTE',m.top_(an,m.car(d[0],0.35))),0.0014,0.0048,1.,0.),m.ara(rj,yol*0.90,yol*0.93)); bnd = m.car(m.ara(m.top_(an,m.car(d[0],0.35)),0.,0.0060),m.ara(an,0.060,0.075,1.,0.),m.ara(rj,yol*0.90,yol*0.93))      # yere sürtünen taban; beş parçalı şeridin bindirme ekleri
        if yol:      # tufal (oksit, metal değil) üstünde pas: çivi dibinden, bindirme ekinden ve iç kenardan başlar
            a = m.kar(m.karf(m.gur(v,5.5/ol,4,0.6),0.70,0.92),a,m.kar(m.ara(m.top_(m.car(g2,0.6),m.car(ck2,0.6)),0.35,0.75),hx("23201d"),hx("3f3a34")))
            fa = m.mat('FRACT',m.top_(m.car(m.mat('ARCTAN2',d[2],d[1]),10./TAU),0.5-0.2*10./TAU+10.)); ya_ = m.car(m.cik(fa,0.5),TAU*yol/10.); cv_ = m.mat('SQRT',m.top_(m.car(ya_,ya_),m.car(d[0],d[0],0.7)))
            yak = m.enb(m.ara(cv_,0.012,0.075,1.,0.),m.car(m.ara(m.mat('ABSOLUTE',an),0.004,0.060,1.,0.),0.9),m.car(m.ara(rj,yol*0.985,yol*0.935),0.80))
            pob = m.ara(m.top_(m.car(m.gur(m.kay(v,m.olc(m.n_renk(v,26./ol),(0.016*ol,)*3)),13./ol,6,0.72),0.72),m.car(ince,0.20),m.car(yak,0.24)),0.555,0.635); a = m.kar(m.car(pob,0.86),a,m.kar(m.ara(m.top_(m.car(g2,0.6),m.car(ince,0.4)),0.36,0.64),hx("28180f"),hx("553219"))); ps = m.car(pob,0.95)
        a = m.kar(m.car(ke,0.82),a,hx("7b746a" if yol else "8a857c"))
        if yol: a = m.kar(m.car(ekl,0.9),a,hx("0c0907")); cmy = m.car(m.ara(m.top_(m.car(m.gur(v,8.5/ol,6,0.68),0.75),m.car(g2,0.25)),0.585,0.640),m.karf(tb,0.50,0.12)); a = m.kar(m.car(cmy,0.55),a,m.kar(ince,hx("4a3c2c"),hx("7f6d53"))); ps = m.enb(ps,m.car(cmy,0.9))      # çemberde kurumuş çamur
        p = m.karf(g2,0.50,0.64); p = m.karf(ps,p,0.84); p = m.karf(ke,p,0.42); me_ = m.car(m.ters(m.car(ps,0.85)),m.karf(m.enb(ke,m.car(m.karf(g2,0.35,0.60),0.55)),0.42,0.88))
        if yol: p = m.karf(ke,m.karf(ps,m.karf(g2,0.42,0.60),0.86),0.34); me_ = m.car(m.ters(m.car(ps,0.92)),m.karf(ke,0.28,0.95))
        ckg = m.ara(m.gur(v,7./ol,3,0.55),0.38,0.62,0.10,1.); H = m.top_(m.car(ck,ckg,(0.0019 if yol else 0.0020)*ol**0.8),m.car(ck2,ckg,(0.0008 if yol else 0.0010)*ol**0.8),m.car(m.cik(g2,0.5),0.0010*ol**0.8),m.car(m.cik(ince,0.5),0.0004*ol**0.8),m.car(tf,-0.0004),m.car(ps,m.cik(ince,0.4),0.0010))
        if yol: H = m.top_(H,m.car(ekl,-0.0013),m.car(bnd,0.0013))
        return m.son(a,p,me_,H,1.0,bevel=0.002*ol**0.6)
    return bir("demir2"+h+ad+str(ol)+str(pas)+str(asin)+str(yol),f)
# ------------------------------------------------------------------ lif, bez, deri, post
def ip2(h="a58a5e", kol=3, ada=0.075, ol=1.0, ad=""):
    """bükülü kendir halat: üç kol, iplik ve tüy (cev koordinatından). ada: bir tam dönüşün boyu (m)"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); rr = d[2]; t = m.mat('FRACT',m.top_(m.car(d[0],kol/TAU),m.mat('DIVIDE',d[1],ada/kol*3.))); s = m.mat('ABSOLUTE',m.cik(t,0.5)); kl = m.mat('SQRT',m.enb(0.,m.cik(1.,m.car(s,s,3.7))))
        ip_ = m.mat('SINE',m.top_(m.car(t,TAU*4.),m.mat('DIVIDE',d[1],ada*0.16))); w = m.dunya; g = m.gur(w,7.,5,0.6); g2 = m.gur(w,240./ol,4,0.75)
        a = m.kar(m.ara(g,0.3,0.7),k_(c,0.70),k_(c,1.12)); a = m.kar(m.ara(ip_,-0.8,0.4,0.42,0.),a,k_(c,0.35)); a = m.kar(m.ara(g2,0.4,0.75,0.,0.45),a,k_(c,1.45)); a = m.kar(m.ara(kl,0.10,0.62,0.90,0.),a,k_(c,0.10)); a = m.kar(m.car(m.kuytu(0.03),0.55),a,k_(c,0.16)); a = m.kar(m.ara(m.gur(w,3.,5),0.52,0.70,0.,0.55),a,hx("3b2f20"))
        H = m.top_(m.car(kl,rr,0.42),m.car(ip_,rr,0.040),m.car(m.cik(g2,0.5),rr,0.16)); return m.son(a,0.93,0.,H,1.0,bevel=0.)
    return bir("ip2"+h+str(kol)+str(ada)+ad,f)
def bez2(h="a08a62", ol=1.0, is_=0.5, dokum=980., ad="", dikis=(), kat=None):
    """kaba keten/kendir çuval bezi: dokuma, kir, barut tozu"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); u = m.car(d[0],d[2]); s1 = m.mat('SINE',m.car(u,dokum/ol)); s2 = m.mat('SINE',m.car(d[1],dokum/ol)); dk = m.car(s1,s2); w = m.dunya; g = m.gur(w,6.,6,0.62); g2 = m.gur(w,38.,5,0.68); ip_ = m.gur(m.vek(m.car(u,26.),m.car(d[1],420.),0.),1.,3); ip2_ = m.gur(m.vek(m.car(u,420.),m.car(d[1],26.),7.),1.,3)
        a = m.kar(m.ara(g,0.3,0.7),k_(c,0.72),k_(c,1.10)); a = m.kar(m.ara(m.top_(m.car(ip_,0.5),m.car(ip2_,0.5)),0.38,0.62,0.40,0.),a,k_(c,0.48)); a = m.kar(m.ara(dk,-0.2,-0.9,0.,0.40),a,k_(c,0.30)); a = m.kar(m.car(m.kuytu(0.05),0.75),a,k_(c,0.15)); a = m.kar(m.car(m.ara(m.gur(w,8.,6,0.66),0.36,0.66),m.enb(m.ara(d[1],0.02,0.13,1.,0.),m.ara(d[1],0.27,0.36)),is_),a,hx("26211c"))
        ke = m.car(m.ara(g2,0.55,0.75),0.25); a = m.kar(ke,a,k_(c,1.5)); kk = 0.
        if kat:                                     # boğaza toplanan kırışık: kat = (sayı, y0, y1, derinlik)
            n,y0,y1,dr = kat; yy = m.ara(d[1],y0,y1); aci = m.top_(m.car(d[0],float(n)),m.car(m.cik(m.gur(w,16.,3,0.5),0.5),5.0)); s = m.mat('SINE',aci); s = m.car(m.mat('ABSOLUTE',s),1.); kk = m.car(m.cik(s,1.),yy,dr); a = m.kar(m.car(m.ara(s,0.45,0.05),yy,0.60),a,k_(c,0.28)); bu = m.gur(m.olc(w,(1.,0.45,1.)),11.,3,0.5); kk = m.top_(kk,m.car(m.mat('ABSOLUTE',m.cik(bu,0.5)),dr*1.6))
        return m.son(a,0.94,0.,m.top_(m.car(dk,0.00035*ol),m.car(m.cik(g2,0.5),0.0016),m.car(m.cik(ip_,0.5),0.0006),kk),1.0,bevel=0.)
    return bir("bez2"+h+ad+str(is_),f)
def deri2(h="4e3420", ad=""):
    def f(m):
        c = hx(h); w = m.yer; g = m.gur(w,8.,6,0.6); v = m.vor(m.kay(w,m.olc(m.n_renk(w,60.),(0.003,)*3)),210.,'DISTANCE_TO_EDGE'); kr = m.ara(m.mat('ABSOLUTE',m.cik(m.gur(w,16.,4,0.6),0.5)),0.,0.02,1.,0.); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.6),k_(c,1.25)); ke = m.car(m.kenar(0.006,0.03,0.3),m.ara(m.gur(w,60.,4),0.35,0.6)); a = m.kar(m.car(ke,0.7),a,k_(c,2.4)); a = m.kar(m.car(kr,0.5),a,k_(c,0.35)); a = m.kar(m.car(m.kuytu(0.03),0.7),a,k_(c,0.12))
        return m.son(a,m.karf(g,0.48,0.70),0.,m.top_(m.car(m.ara(v,0.,0.25),0.0004),m.car(m.cik(g,0.5),0.003),m.car(kr,-0.0008)),1.0,bevel=0.002)
    return bir("deri2"+h+ad,f)
def post2(h="b9ab8c"):
    """koyun postu (sünger): kıvırcık tutam, ucunda is"""
    def f(m):
        c = hx(h); w = m.yer; k = m.vor(m.kay(w,m.olc(m.n_renk(w,45.),(0.022,)*3)),105.,'SMOOTH_F1'); g = m.gur(w,9.,5); i = m.gur(w,300.,4,0.75); a = m.kar(m.ara(k,0.15,0.75),k_(c,1.15),k_(c,0.38)); a = m.kar(m.ara(i,0.4,0.7,0.35,0.),a,k_(c,0.5)); a = m.kar(m.ara(g,0.36,0.62,0.25,0.88),a,hx("1b1714")); return m.son(a,0.95,0.,m.top_(m.car(k,-0.011),m.car(i,0.0022)),1.0,bevel=0.)
    return bir("post2"+h,f)
def kara(h="0b0a09"):
    """namlu içi: kurum"""
    def f(m): c = hx(h); g = m.gur(m.yer,30.,5,0.7); return m.son(m.kar(g,k_(c,0.7),k_(c,2.2)),0.92,0.,m.car(g,0.002),1.0,bevel=0.)
    return bir("kara"+h,f)
# ------------------------------------------------------------------ toprak, taş, sepet
def toprak2(h="6a5239", ad=""):
    def f(m):
        c = hx(h); w = m.yer; g = m.gur(w,5.,7,0.66); g2 = m.gur(w,34.,6,0.70); v = m.vor(m.kay(w,m.olc(m.n_renk(w,20.),(0.03,)*3)),24.); ck = m.vor(w,38.); cr = m.ayir(m.vor(w,38.,'F1',"Color"))[0]; tas_ = m.car(m.ara(ck,0.30,0.22),m.ara(cr,0.72,0.74)); a = m.kar(m.ara(g,0.3,0.7),k_(c,0.62),k_(c,1.12)); a = m.kar(m.ara(g2,0.35,0.70),k_(c,0.45) if False else a,a); a = m.kar(m.ara(g2,0.40,0.66,0.55,0.),a,k_(c,0.40)); a = m.kar(tas_,a,m.kar(cr,hx("8a8071"),hx("6b6153"))); a = m.kar(m.car(m.kuytu(0.06),0.6),a,k_(c,0.2))
        return m.son(a,0.96,0.,m.top_(m.car(m.cik(g2,0.5),0.016),m.car(m.ara(v,0.1,0.8),-0.010),m.car(tas_,0.006)),1.0,bevel=0.)
    return bir("toprak2"+h+ad,f)
def gulle2(h="a49c8c", ol=1.0, ad=""):      # küçük güllede gözenek ve barut kiri baskın
    """yontma taş gülle: murç izi, damar, kırık, el/toprak kiri"""
    def f(m):
        c = hx(h); w = m.kay(m.lif,m.vek(m.car(m.rnd,50.),m.car(m.rs(7.7),50.),m.car(m.rs(3.1),50.))); g = m.gur(w,5./ol,6,0.62); g2 = m.gur(w,28./ol,6,0.70); yz = m.vor(m.kay(w,m.olc(m.n_renk(w,9./ol),(0.05*ol,)*3)),17./ol,'SMOOTH_F1'); mc = m.gur(m.vek(m.car(m.ayir(w)[0],30./ol),m.car(m.ayir(w)[1],150./ol),m.car(m.ayir(w)[2],30./ol)),1.,3,0.6); ince = m.gur(w,160./ol,4,0.75); mr = m.vor(m.kay(m.olc(w,(1.,1.7,1.)),m.olc(m.n_renk(w,14./ol),(0.02*ol,)*3)),58./ol,'SMOOTH_F1')
        a = m.kar(m.ara(g,0.32,0.68),k_(c,0.74),k_(c,1.10)); a = m.kar(m.ara(m.rnd,0.2,1.,0.,0.60),a,hx("6f6759")); a = m.kar(m.ara(m.rs(5.9),0.6,1.,0.,0.45),a,hx("a08f74")); a = m.kar(m.ara(mr,0.12,0.6,0.,0.52),a,k_(c,0.55)); a = m.kar(m.ara(ince,0.58,0.75,0.,0.45),a,k_(c,0.45)); a = m.kar(m.ara(g2,0.60,0.78,0.,0.6),a,k_(c,1.35))
        dm = m.car(m.ara(m.mat('ABSOLUTE',m.cik(m.gur(w,2.2/ol,5,0.6),0.5)),0.,0.050,1.,0.),m.ara(m.gur(w,1.5/ol,2),0.46,0.58)); a = m.kar(m.car(dm,0.20),a,k_(c,1.35)); kr = m.ara(m.gur(w,3.4/ol,6,0.64),0.655,0.675); a = m.kar(m.car(kr,0.55),a,k_(c,1.32)); kt = m.kuytu(0.10*ol**0.7,0.25,0.95,10); a = m.kar(m.car(kt,0.70),a,hx("33291d")); d = m.yon(); a = m.kar(m.car(m.ara(d[2],0.1,-0.8),0.55),a,hx("5b4a35"))
        return m.son(a,m.karf(g2,0.80,0.95),0.,m.top_(m.car(mr,0.0017*ol**0.8),m.car(yz,-0.0100*ol**0.8),m.car(m.cik(mc,0.5),0.0022*ol**0.8),m.car(m.cik(g2,0.5),0.0026*ol**0.8),m.car(m.cik(ince,0.5),0.0012*ol**0.7),m.car(kr,-0.0060*ol**0.8)),1.0,bevel=0.)
    return bir("gulle2"+h+ad+str(ol),f)
def sepet2(n=14, h=1.6, rr=0.64, sira=0.036, ad="", k_o=1.0, taze=0.):
    """örme sepet: n dikme, sıra sıra önden/arkadan geçen söğüt dallar (cev koordinatı). Aralıkta karanlık ve sızan toprak"""
    def f(m):
        d = m.ayir(m.cev); w = m.yer; y = m.top_(d[1],m.car(m.cik(m.gur(m.vek(m.car(m.mat('COSINE',d[0]),2.),m.car(m.mat('SINE',d[0]),2.),m.car(d[1],3.)),1.,3),0.5),0.055)); t = m.mat('DIVIDE',y,sira); no = m.mat('FLOOR',t); fr = m.mat('FRACT',t); hs = lambda k: m.mat('FRACT',m.car(m.mat('SINE',m.car(no,k)),437.585)); r1,r2 = hs(12.989),hs(78.233)
        u = m.mat('ABSOLUTE',m.cik(fr,0.5)); kl = m.karf(r1,0.40,0.50); dal = m.mat('SQRT',m.enb(0.,m.cik(1.,m.mat('POWER',m.mat('DIVIDE',u,kl),2.)))); s = m.mat('SINE',m.top_(m.car(d[0],n/2.),m.car(no,math.pi))); H1 = m.top_(m.car(dal,sira*0.55),m.car(s,0.016*k_o),m.car(m.mat('LESS_THAN',dal,0.02),-0.05))
        dk = m.mat('ABSOLUTE',m.cik(m.mat('FRACT',m.top_(m.car(d[0],n/TAU),0.5)),0.5)); dk = m.mat('DIVIDE',m.car(dk,TAU*rr/n),0.026*k_o); H2 = m.top_(m.car(m.mat('SQRT',m.enb(0.,m.cik(1.,m.car(dk,dk)))),0.026*k_o),-0.010*k_o); onde = m.mat('GREATER_THAN',H1,H2); H = m.enb(H1,H2,-0.022*k_o)
        ug = m.vek(m.car(d[0],rr*7.),m.car(no,3.17),m.car(fr,2.)); lf = m.gur(ug,1.,5,0.62); ince = m.gur(m.vek(m.car(d[0],rr*9.),m.car(d[1],420.),0.),1.,4,0.7); a = m.kar(r2,hx("6d5233"),hx("8d7148")); a = m.kar(m.ara(r1,0.68,0.72),a,hx("5a4a35")); a = m.kar(m.ara(m.rs(3.),0.,1.,0.,0.2),a,hx("7f7358")); a = m.kar(m.ara(lf,0.36,0.66,0.45,0.),a,hx("33251a")); a = m.kar(m.ara(ince,0.4,0.7,0.35,0.),a,hx("3a2a1b"))
        gri = m.car(m.ara(m.gur(w,4.,5,0.6),0.42,0.66),0.55); a = m.kar(gri,a,m.kar(ince,hx("6f675a"),hx("9b9180"))); sd = m.kar(m.gur(m.vek(m.car(d[0],60.),m.car(d[1],4.),0.),1.,4),hx("3f2f20"),hx("74593a")); a = m.kar(onde,sd,a)
        cuk = m.ara(H,-0.020*k_o,0.008*k_o,1.,0.); top__ = m.kar(m.gur(w,55.,4),hx("2a2017"),hx("5d4a33")); a = m.kar(m.ara(H,-0.020*k_o,-0.012*k_o,1.,0.),a,top__) if taze == 0 else m.kar(taze,a,m.kar(r2,hx("8a6c41"),hx("a88a58"))); a = m.kar(m.car(cuk,0.72),a,hx("140e08")); a = m.kar(m.car(m.kuytu(0.10),0.6),a,hx("120c07")); zz = m.ayir(m.dunya)[2]; cm = m.car(m.ara(m.top_(zz,m.car(m.cik(m.gur(w,8.,5),0.5),-0.3)),0.02,0.30,1.,0.),0.75); a = m.kar(cm,a,hx("66543d"))
        return m.son(a,0.90,0.,m.top_(m.car(H,1.0),m.car(m.cik(ince,0.5),0.002),m.car(m.cik(lf,0.5),0.003)),1.0,bevel=0.)
    return bir("sepet2"+str(n)+str(sira)+ad,f)
def kabuk2(h="4b3b2b", soy=0.5, ad="", yum=0.0):
    """kabuğu yer yer soyulmuş doğal dal (cev koordinatı: açı, boy, r)"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.yer; r1 = m.rs(3.7); u = m.vek(m.car(m.mat('COSINE',d[0]),d[2]),m.top_(d[1],m.car(r1,9.)),m.car(m.mat('SINE',d[0]),d[2]))
        g = m.gur(u,9.,5,0.62); g2 = m.gur(u,60.,5,0.68); yv = m.vor(m.kay(m.olc(u,(1.,0.28,1.)),m.olc(m.n_renk(u,30.),(0.014,)*3)),62.,'DISTANCE_TO_EDGE'); ck = m.ara(yv,0.02,0.16,1.,0.); hal = m.ara(m.mat('ABSOLUTE',m.cik(m.gur(m.olc(u,(4.,70.,4.)),1.,3,0.5),0.5)),0.,0.03,1.,0.)
        kb = m.kar(m.ara(g2,0.3,0.7),k_(c,0.70),k_(c,1.35)); kb = m.kar(m.ara(g,0.5,0.7,0.,0.5),kb,hx("77705f")); kb = m.kar(m.car(ck,0.85),kb,hx("150e09")); kb = m.kar(m.car(hal,0.35),kb,k_(c,1.9))
        lf = m.gur(m.olc(u,(170.,4.,170.)),1.,4,0.68); od = m.kar(m.ara(lf,0.34,0.66),hx("9c7f55"),hx("6b5234")); od = m.kar(m.ara(g,0.40,0.70,0.,0.45),od,hx("7d7364")); bd = m.vor(m.olc(u,(1.,0.55,1.)),7.5); od = m.kar(m.ara(bd,0.10,0.06),od,hx("2e1e12"))
        sy = m.top_(m.gur(m.olc(u,(1.,0.42,1.)),11.,4,0.55),m.car(m.cik(g2,0.5),0.10)); s = m.ara(sy,0.60-0.20*soy,0.615-0.20*soy); ken = m.car(m.ara(sy,0.575-0.20*soy,0.60-0.20*soy),m.ters(s)); a = m.kar(s,kb,od); a = m.kar(m.car(ken,0.7),a,hx("2a1c12")); a = m.kar(m.car(m.kuytu(0.04),0.75),a,hx("120b07")); zz = m.ayir(m.dunya)[2]; a = m.kar(m.car(m.ara(m.top_(zz,m.car(m.cik(g,0.5),-0.25)),0.01,0.16,1.,0.),0.8),a,hx("66543d"))
        if yum: a = m.kar(yum,a,m.kar(m.ara(lf,0.34,0.66),m.kar(m.ara(g,0.35,0.65),hx("7d6647"),hx("6a553b")),hx("56442f")))        # el değmiş, tozlu dal: kabuk ile soyuk yer yakın tonda (huş gibi benek olmasın)
        return m.son(a,m.karf(s,0.92,0.74),0.,m.top_(m.car(m.ters(s),0.0030),m.car(ck,m.ters(s),-0.0032),m.car(m.cik(g2,0.5),0.0016),m.car(m.cik(lf,0.5),s,0.0009),m.car(hal,m.ters(s),0.0006)),1.0,bevel=0.)
    return bir("kabuk2"+h+str(soy)+ad+str(yum),f)
def saman2(h="93805c", ad=""):
    """saman/eski halat tapa: birbirine dolanmış saplar, iki sicim sarımı (cev: açı, boy, r)"""
    def f(m):
        c = hx(h); d = m.ayir(m.cev); w = m.lif; n1 = m.n_renk(w,30.); k1 = m.kay(w,m.olc(n1,(0.024,)*3)); s1 = m.vor(m.olc(k1,(26.,430.,26.)),1.,'F1',"Color"); v1 = m.vor(m.olc(k1,(26.,430.,26.)),1.); k2 = m.kay(w,m.olc(n1,(-0.026,)*3)); v2 = m.vor(m.olc(k2,(390.,44.,40.)),1.); s2 = m.vor(m.olc(k2,(390.,44.,40.)),1.,'F1',"Color"); sec = m.ara(m.gur(w,26.,3),0.47,0.53)
        t1,t2 = m.ayir(s1)[0],m.ayir(s2)[1]; t = m.karf(sec,t1,t2); v = m.karf(sec,v1,v2); a = m.kar(t,k_(c,0.66),k_(c,1.32)); a = m.kar(m.ara(v,0.48,0.95,0.,0.80),a,hx("2c2010")); g = m.gur(w,16.,5,0.65); a = m.kar(m.ara(g,0.46,0.70,0.,0.55),a,hx("4a3a22"))
        y = m.mat('ABSOLUTE',m.cik(m.mat('ABSOLUTE',m.top_(d[1],m.car(m.cik(m.gur(w,30.,2),0.5),0.010))),0.016)); sc = m.ara(y,0.0022,0.0032,1.,0.); bk = m.mat('SINE',m.top_(m.car(d[0],26.),m.car(d[1],1400.))); a = m.kar(sc,a,m.kar(m.ara(bk,-0.6,0.6),hx("4c3c24"),hx("8b7347"))); ck = m.ara(y,0.0032,0.0075,1.,0.); a = m.kar(m.car(ck,m.ters(sc),0.6),a,hx("1c1408")); a = m.kar(m.car(m.kuytu(0.03),0.75),a,hx("150e06"))
        return m.son(a,0.93,0.,m.top_(m.car(v,-0.0030),m.car(t,0.0014),m.car(sc,0.0034),m.car(m.ara(y,0.,0.012,1.,0.),-0.0040),m.car(m.cik(g,0.5),0.004)),1.0,bevel=0.)
    return bir("saman2"+h+ad,f)
def bakir2(h="8a5536"):
    """dövme bakır (kepçe)"""
    def f(m):
        c = hx(h); w = m.yer; ck = m.vor(m.kay(w,m.olc(m.n_renk(w,20.),(0.01,)*3)),70.,'SMOOTH_F1'); g = m.gur(w,14.,6,0.65); g2 = m.gur(w,60.,5); ok = m.ara(g,0.25,0.75); a = m.kar(ok,k_(c,0.95),hx("55382a")); kt = m.kuytu(0.03); a = m.kar(m.car(kt,0.8),a,hx("2a1d14")); a = m.kar(m.car(m.ara(g2,0.60,0.72),m.ara(g,0.5,0.7),0.6),a,hx("6c8672")); a = m.kar(m.car(m.kenar(0.004,0.03,0.3),0.8),a,hx("c98a60"))
        return m.son(a,m.karf(ok,0.46,0.66),m.karf(ok,0.95,0.70),m.top_(m.car(ck,0.0016),m.car(m.cik(g2,0.5),0.0006)),1.0,bevel=0.001)
    return bir("bakir2"+h,f)
def barut2():
    """iri taneli kara barut"""
    def f(m): w = m.yer; v = m.vor(w,260.); r = m.ayir(m.vor(w,260.,'F1',"Color"))[0]; g = m.gur(w,18.,5); return m.son(m.kar(m.car(r,m.ara(v,0.6,0.2)),hx("0c0b0b"),hx("3b3935")),0.72,0.,m.top_(m.car(m.ara(v,0.,0.6,1.,0.),0.0035),m.car(m.cik(g,0.5),0.02)),1.0,bevel=0.)
    return bir("barut2",f)
def kor2():
    """fitilin yanan ucu"""
    def f(m): g = m.gur(m.yer,220.,4,0.7); return m.son(m.kar(m.ara(g,0.40,0.62),hx("2a1a14"),hx("ff7a26")),0.9,0.,m.car(g,0.001),1.0,bevel=0.)
    return bir("kor2",f)
def su2():
    return bir("su2",lambda m: m.son(m.kar(m.gur(m.yer,9.,4),hx("1b2526"),hx("38423f")),0.03,0.,m.car(m.gur(m.yer,16.,2),0.003),1.0,bevel=0.))
