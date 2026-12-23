"""G35 ağız biçimi: halkalı dudak, dudak içi, ağız boşluğu; diş yayları, dil; bıyık = deri satırlarında kabartma. Her ağız şekli (DURUM) aynı köşe
düzeninin başka konumudur → karışım şekli (blend shape) farkı.

Halka düzeni: N sütun (0 sağ köşe σ=+1, N/4 üst orta, N/2 sol köşe, 3N/4 alt orta). Satırlar dıştan içe:
  deri (KD satır, kesim halkasına fermuarla dikilir) → dudak kenarı → dudağın kabarık ön yüzü → ıslak temas çizgisi →
  iç yüz → dudak-diş eti cebi → ağız boşluğu halkaları → gırtlak.
Birimler: H = hw / 2,6 (yan cm), V (dikey cm), X = V·1,05 (ön cm). Çene inişi KEMİKTEN gelir (Jaw ağırlığı), buradaki
durumlar dinlenme uzayındaki ek biçimdir."""
import numpy as np

N = 64
KD = 8           # deri satırı (kesim halkası hariç, dudak kenarı hariç)

# --- dudak kesiti: (v: dudak kırmızısı yüksekliği payı, o: öne taşma payı)
KESIT = [(1.00, 0.10), (0.80, 0.52), (0.52, 0.92), (0.26, 1.00), (0.07, 0.72), (0.00, 0.30),     # kenar … temas
         (0.05, -0.25), (0.35, -0.70), (0.95, -0.95)]                                          # iç ıslak yüz, cep
ND = len(KESIT)
BOSLUK = 5       # ağız boşluğu halkası


def durum(**k):
    d = dict(en=1.0, kose=0.0, kose_ileri=0.0, ust=-0.022, alt=-0.022, us=2.3, uq=0.62, ileri=0.0, ileri_alt=None, donme_u=0.0,
             donme_a=0.0, hu=1.0, ha=1.0, tu=1.0, ta=1.0, yuv=0.0, cene=0.0, geri_alt=0.0, kivrim=0.0, ic_isik=1.0,
             dis_isik=1.0, yanak=0.0, dil=0.0, dil_geri=0.0, dil_on=0.0, dil_in=0.0, dil_yan=0.0, dis_u=0.0, dis_a=0.0)
    d.update(k)
    return d


# en: köşe yarı genişliği çarpanı; kose: köşe yukarı (V); kose_ileri: köşe öne (X); ust/alt: temas çizgisi ortasının ek
# açılması (V; alt aşağı +, çenenin inişine ek; dinlenmede eksi: dudaklar birbirine biner, aradan diş rengi sızmaz); ileri: dudakların öne çıkması (X); donme: kesitin dışa kıvrılması (derece,
# + dışa); hu/ha: kırmızı yükseklik çarpanı; tu/ta: kalınlık; yuv: halka yuvarlaklığı (köşede de tam dudak); cene: tam çene
# açısı payı; dis_u / dis_a: üst diş yukarı, alt diş aşağı-geri çekilir (V; yuvarlak ağızda dişler dudağın ardında); geri_alt: alt dudak geri (X); ic_isik / dis_isik: ağız içi ve diş aydınlığı (gölgelendirici)
DURUM = {
    "M": durum(en=1.01, hu=0.80, ha=0.80, tu=0.90, ta=0.94, donme_u=-13, donme_a=-13, ust=-0.03, alt=-0.03, ileri=-0.05, ic_isik=0.6),
    "F": durum(en=1.04, ust=0.26, alt=-0.10, cene=0.13, geri_alt=0.85, donme_a=-34, ha=0.72, ta=0.9, donme_u=8, hu=0.92, kose=0.02,
               dis_isik=0.95, ic_isik=0.6),
    "A": durum(en=0.96, ust=0.50, alt=0.05, cene=1.00, us=2.15, uq=0.52, donme_u=6, donme_a=10, tu=0.95, ta=0.98, kose=-0.02, yuv=0.25, dil_yan=1.0),
    "E": durum(en=1.10, ust=0.34, alt=0.06, cene=0.62, us=2.5, uq=0.60, donme_u=4, donme_a=4, tu=0.86, ta=0.86, hu=0.92, ha=0.92,
               kose=0.07, kose_ileri=-0.08, yuv=0.15, dil_yan=0.85),
    "I": durum(en=1.14, ust=0.32, alt=0.08, cene=0.35, us=2.7, uq=0.58, tu=0.82, ta=0.84, hu=0.89, ha=0.89, kose=0.11,      # 1,22 ve .20'de her ı/i sırıtma okunuyordu
               kose_ileri=-0.12, yuv=0.08, dis_isik=0.92, dil_yan=1.0),
    "O": durum(en=0.52, ust=0.24, alt=-0.10, cene=0.66, us=2.0, uq=0.50, ileri=0.75, donme_u=24, donme_a=26, tu=1.14, ta=1.17, hu=1.08,
               ha=1.04, yuv=0.80, kose=-0.02, kose_ileri=0.72, ic_isik=1.35, dis_isik=0.80,
               dis_u=-0.07, dis_a=0.95, dil_geri=0.45, dil_in=0.0, dil_yan=2.4, dil_on=1.4),
    "U": durum(en=0.38, ust=0.03, alt=0.02, cene=0.29, us=2.0, uq=0.50, ileri=1.20, donme_u=32, donme_a=34, tu=1.24, ta=1.20, hu=1.0,
               ha=0.98, yuv=0.86, kose=0.0, kose_ileri=1.12, ic_isik=1.90, dis_isik=0.80,          # küçük halkanın içi düz siyah delik okunmasın: dil görünür, iç aydınlık
               dis_u=-0.16, dis_a=0.80, dil_geri=0.40, dil_in=1.0, dil_yan=1.7),
    "S": durum(en=0.96, ust=0.20, alt=0.16, cene=0.10, dis_isik=0.97, ic_isik=0.80, us=3.0, uq=0.58, tu=0.86, ta=0.86, hu=0.92, ha=0.9, kose=0.03, donme_u=6,
               donme_a=8, yuv=0.1, dil_yan=0.9),
    "SH": durum(en=0.58, ust=0.24, alt=0.28, cene=0.12, us=2.2, uq=0.52, ileri=0.85, dis_u=-0.20, dis_a=0.05, dil_in=0.80,      # ç/ş: dişler birbirine yakın görünür, dil arkada kalır
                 donme_u=28, donme_a=30, tu=1.15, ta=1.15, yuv=0.75,
                kose_ileri=0.55, dis_isik=0.90, ic_isik=0.76, dil_yan=0.7),
    "T": durum(en=0.95, ust=0.055, alt=0.05, cene=0.20, dis_isik=0.95, ic_isik=0.80, us=2.05, uq=0.62, tu=0.95, ta=0.95, yuv=0.18, kose=0.0, dil=1.0, dil_yan=1.0),
    "GUL": durum(en=1.16, kose=0.62, kose_ileri=-0.18, tu=0.88, ta=0.90, hu=0.9, ha=0.92, yanak=1.0),
    "UZ": durum(en=0.98, kose=-0.42, tu=1.0, ta=1.05, yanak=-0.3),
    # DUD: uzaklık payı (ses değil): kamera 1,2 m'den 2,5 m'ye uzaklaşırken dudak kırmızısı 1,35 katına büyür (uzaktan okunsun)
    "DUD": durum(en=1.0, hu=1.35, ha=1.35, tu=1.12, ta=1.18, dis_u=-0.16),
    # YK: yuvarlak KAPALI dudak. o/u'nun yanındaki ünsüzde ve m/b/p'de dudak daralmadan önce büzülür (aralıktan bağımsız)
    "YK": durum(en=0.48, ileri=0.92, kose_ileri=0.86, tu=1.10, ta=1.08, hu=1.04, ha=1.0, dil_in=1.0, donme_u=8, donme_a=8, yuv=0.55, us=2.0,
                ust=-0.022, alt=-0.022),
}
SIRA = list(DURUM)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Agiz:
    def __init__(self, ay, B, halka, jaw_o, jaw_aci):
        """ay: ayar; B(s,t): taban; halka: kesim halkası yerel (s,t,x) sıralı; jaw_o: çene menteşesi (x,y); jaw_aci: rad"""
        self.ay, self.B = ay, B
        self.hw = ay["hw"]; self.H = self.hw / 2.6; self.V = ay["V"]; self.X = self.V * 1.05
        self.hu = ay.get("ust_boy", 0.55); self.ha = ay.get("alt_boy", 0.80)       # kırmızı yüksekliği (V)
        self.tu = ay.get("ust_kal", 0.42); self.ta = ay.get("alt_kal", 0.55)       # öne taşma (X)
        self.egri = ay.get("egri", 0.0)                                             # dinlenmede köşe yüksekliği (V)
        self.halka = halka
        self.jaw_o, self.jaw_aci = jaw_o, jaw_aci
        ph = 2 * np.pi * np.arange(N) / N
        self.phi = ph
        self.sig = np.cos(ph)
        self.ust = np.sin(ph) >= -1e-9
        self.kose = np.abs(np.sin(ph)) < 1e-9
        self.kalan = np.abs(np.sin(ph))
        # halka üzerindeki hedef nokta: sütun açısına göre (halka açısı köşe-orta eşlemesi)
        a = np.unwrap(np.arctan2(halka[:, 1], halka[:, 0]))
        if a[-1] < a[0]:
            raise ValueError("halka ters")
        self.h_a = a
        # sütun açısı → halka açısı: yayın uzunluğuna göre (çeyreklerde kutuplar eşlenir)
        L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([halka, halka[:1]])[:, :2], axis=0), axis=1))])
        self.h_L = L
        aa = np.concatenate([a, [a[0] + 2 * np.pi]])
        kut = np.array([0, 0.5, 1, 1.5, 2]) * np.pi
        # kutup açılarının halka uzunluğu
        def La(x):
            x = (x - aa[0]) % (2 * np.pi) + aa[0]
            return np.interp(x, aa, L)
        q = np.array([La(k) for k in kut[:4]] + [La(kut[0]) + L[-1]])
        for i in range(1, 5):
            while q[i] < q[i - 1]:
                q[i] += L[-1]
        self.sut_L = np.interp(ph, kut, q) % L[-1]
        hp = np.vstack([halka, halka[:1]])
        self.dis = np.stack([np.interp(self.sut_L, L, hp[:, k]) for k in range(3)], 1)     # (s,t,x)
        # halka köşesinin kesirli sütunu (doku U, ağırlık)
        q2 = np.interp(np.linspace(0, 2 * np.pi, 721), kut, q)
        self.h_sut = np.interp(np.where(L[:-1] < q[0], L[:-1] + L[-1], L[:-1]), q2, np.linspace(0, N, 721)) % N
        self.rest = self.konum(durum())

    # ------------------------------------------------------------------ dudak
    def temas(self, d):
        """Temas çizgisi (sütun başına s, t) ve iç/dış yönü"""
        sg = self.sig; c = self.kalan
        op = np.power(np.clip(1 - np.abs(sg) ** d["us"], 0, 1), d["uq"])
        rest = self.egri * np.abs(sg) ** 2.0
        t = rest + d["kose"] * np.abs(sg) ** 2.5
        if self.ay.get("yay", 0.05):      # üst dudak ortası inen küçük yumru: temas çizgisi hafif dalgalı
            # ağız açıldıkça söner (alt dudakta tümüyle): yoksa O ve A'da alt dudağın ortası sivri uç olur
            ya = self.ay.get("yay", 0.05) * np.where(self.ust, 1 - 0.5 * smooth(0.05, 0.6, d["cene"]), 1 - smooth(0.02, 0.30, d["cene"]))
            t = t - ya * np.exp(-(sg / 0.16) ** 2) + 0.35 * ya * np.exp(-((np.abs(sg) - 0.38) / 0.2) ** 2)
        ek = np.where(self.ust, d["ust"], -d["alt"]) * op
        s = d["en"] * self.hw * sg
        return s, (t + ek) * self.V, op

    def konum(self, d):
        """→ dict: deri [KD,N,3], dudak [ND,N,3], (s,t,x) yerel"""
        s, t, op = self.temas(d)
        ust = self.ust
        sg = self.sig
        # kesit kalınlığı yan profili: köşede ince (yuvarlak ağızda köşede de tam)
        env = np.power(np.clip(1 - np.abs(sg) ** 2.6, 0, 1), 0.60)
        env = np.maximum(env, 0.16)
        env = env * (1 - d["yuv"]) + d["yuv"] * (0.60 + 0.40 * env)
        # köşede üst ve alt aynı kesite gelir (yuvarlak ağızda köşede genişlik/kalınlık basamağı olmasın)
        kk = smooth(0.0, 0.62, self.kalan)
        cift = lambda a, b: np.where(ust, a, b) * kk + 0.5 * (a + b) * (1 - kk)
        # dudak ortada dolgun, köşeye doğru incelir (alt dudak belirgin): eşit kalın halka gibi durmaz; yuvarlak ağızda az
        ince = 1 - (1 - 0.6 * d["yuv"]) * np.where(ust, 0.14, self.ay.get("alt_ince", 0.36)) * smooth(0.10, 1.0, np.abs(sg)) ** 1.3
        ince = ince * np.where(ust, 1.0, 1 + 0.07 * np.exp(-(sg / 0.42) ** 2))
        hu = cift(self.hu * d["hu"], self.ha * d["ha"]) * self.V * env * ince
        kal = cift(self.tu * d["tu"], self.ta * d["ta"]) * self.X * env * ince
        # üst dudakta yay (cupid): kenar yüksekliği ortada çukur, iki yanda tepe
        yay = np.where(ust, 1 + 0.20 * np.exp(-((np.abs(sg) - 0.22) / 0.13) ** 2) - 0.16 * np.exp(-(sg / 0.10) ** 2), 1.0)
        yay = 1 + (yay - 1) * (1 - 0.65 * d["yuv"])          # büzülen ağızda sivri çift tepe olmasın
        # yön: açıklık eğrisinin dış normali (yuvarlak ağızda köşede yana)
        k = d["yuv"]
        yn = np.stack([sg * (0.10 + 0.90 * k), np.where(ust, 1.0, -1.0) * np.maximum(self.kalan, 0.02 if k else 0.0) ** (0.35 + 0.65 * k)], 1)
        ks = self.kose
        yn[ks] = np.stack([sg[ks], np.zeros(ks.sum())], 1)
        yn /= np.linalg.norm(yn, axis=1, keepdims=True) + 1e-12
        # öne çıkma: ortada tam, köşede kose_ileri
        il = d["ileri"] * self.X * (0.55 + 0.45 * env) if d["ileri"] >= 0 else d["ileri"] * self.X * env
        il = np.where(ust, il, il * (1.0 if d["ileri_alt"] is None else d["ileri_alt"]) - d["geri_alt"] * self.X * op)
        ko = d["kose_ileri"] * self.X
        il = il * (1 - np.abs(sg) ** 4) + ko * np.abs(sg) ** 4
        # taban: dudak satırları temas noktasındaki tabandan (kesit yön boyunca tabanı izler)
        rh = np.radians(cift(d["donme_u"], d["donme_a"])) * (0.35 + 0.65 * env)
        out = np.zeros((ND, N, 3))
        for r, (v, o) in enumerate(KESIT):
            vv = v * hu * (yay if r == 0 else (1 + (yay - 1) * v))
            oo = o * kal
            if r >= 6:             # iç yüz: kalınlıktan bağımsız derinlik
                oo = o * 0.62 * self.X * (0.45 + 0.55 * env)
                vv = v * cift(self.hu, self.ha) * self.V * (0.4 + 0.6 * env)
            # donme (+): kırmızı yüz öne-dışa açılır: kesit dışa kıvrılır (kenar geriye, temas öne)
            v2 = vv * np.cos(rh) + oo * np.sin(rh) * 0.35
            o2 = oo * np.cos(rh) - vv * np.sin(rh)
            ss = s + yn[:, 0] * v2 * (self.H / self.V) * 0.8
            tt = t + yn[:, 1] * v2
            # taban: dudak kırmızısında yarı yarıya temas noktasının tabanı (dudak dik durur)
            b = 0.5 * self.B(ss, tt) + 0.5 * self.B(s, t)
            out[r] = np.stack([ss, tt, b + il + o2 + self.ay.get("on", 0.0) * self.X * env], 1)
        # temas: dinlenmede üst ve alt hafif geçmeli (aralıktan ışık sızmasın)
        return dict(dudak=out)

    def deri(self, d):
        """Deri satırları: dinlenme satırı + dudak kenarının farkı × sönüş"""
        k0 = self.rest["dudak"][0]
        r = (np.arange(KD) + 0.5) / KD          # 0 kesim halkası … 1 dudak kenarı
        r = r ** 0.9
        out = np.zeros((KD, N, 3))
        dl = self.konum(d)["dudak"][0] - k0 if d is not None else np.zeros_like(k0)
        for i, u in enumerate(r):
            st = self.dis[:, :2] * (1 - u) + k0[:, :2] * u
            x = self.B(st[:, 0], st[:, 1])
            # kenarlarda: halkada gerçek yüzey, dudakta dudak kenarı
            e0 = (self.dis[:, 2] - self.B(self.dis[:, 0], self.dis[:, 1])) * (1 - smooth(0, 0.35, u))
            e1 = (k0[:, 2] - self.B(k0[:, 0], k0[:, 1])) * smooth(0.45, 1.0, u) ** 1.4
            out[i] = np.stack([st[:, 0], st[:, 1], x + e0 + e1 + self.kabartma(st[:, 0], st[:, 1], u)], 1)
            f = smooth(0.0, 1.0, u) ** 1.15
            out[i] += dl * f
            if d is not None and self.ay.get("biyik"):
                # bıyık ağız köşesiyle birlikte toplanır: yan hareket bıyığın boyunca (üst yarı) halkaya daha yakın yerde de sürer
                fy = smooth(0.0, 1.0, u ** 0.70)
                out[i][:, 0] += dl[:, 0] * np.maximum(fy - f, 0.0) * smooth(-0.55, 0.0, np.where(self.ust, self.kalan, -self.kalan))
            if d is not None and d["yanak"]:
                # gülümseme: ağız köşesinin dışında yanak kabarır, köşede küçük kıvrım
                g = np.exp(-((np.abs(self.sig) - 0.98) / 0.25) ** 2) * np.exp(-((u - 0.45) / 0.28) ** 2)
                out[i][:, 2] += d["yanak"] * 0.28 * self.X * g
        return out

    def kabartma(self, s, t, u):
        """Bıyık hacmi: derinin kendisi kabarır (ayrı levha yok; kenarı boyayla birlikte tene iner). Alt kenarda dudağın
        önüne taşan küçük basamak, burun altında oluk, kollarda uca doğru incelir."""
        bi = self.ay.get("biyik")
        if not bi:
            return 0.0
        from boya import biyik_alfa, egri
        g = biyik_alfa(self.ay, s, t, False, 1.5)
        tu, ta = egri(bi["ust"], s), egri(bi["alt"], s)
        h = np.clip((t - ta) / np.maximum(tu - ta, 1e-4), 0, 1)
        pr = np.sin(np.pi * np.clip(0.30 + 0.66 * h, 0, 1)) ** 0.8                # en dolgun yeri alt üçte birde
        ol = 1 - bi.get("orta_oluk", 0.18) * np.exp(-(s / (0.10 * bi["yar"])) ** 2)
        return bi.get("kal", 0.5) * self.X * g * pr * ol * smooth(0.0, 0.22, u)

    def bosluk(self):
        """Ağız boşluğu halkaları (dinlenme; duruma bağlı fark yok, yalnız çene kemiği) (s,t,x)"""
        b0 = self.B(np.zeros(1), np.zeros(1))[0]
        out = np.zeros((BOSLUK, N, 3))
        for i in range(BOSLUK):
            u = (i + 1) / BOSLUK
            a = self.hw * (0.98 - 0.52 * u ** 1.6)
            up = self.V * (1.05 - 0.45 * u ** 1.5)
            dn = self.V * (1.35 - 0.75 * u ** 1.5)
            der = self.X * (1.35 + 3.6 * u)
            s = a * self.sig
            t = np.where(self.ust, up, -dn) * np.power(self.kalan, 0.7)
            yan = (np.abs(self.sig) ** 2) * self.X * 1.3 * (1 - 0.6 * u)
            out[i] = np.stack([s, t, b0 - der - yan * 0.6], 1)
        return out

    # ------------------------------------------------------------------ çene ağırlığı
    def cene_w(self):
        """dudak sütunlarının Jaw payı (köşede KW, alt ortada 1, üstte 0)"""
        KW = 0.42
        alt = KW + (1 - KW) * np.power(self.kalan, 0.85)
        ust = KW * np.power(np.abs(self.sig), 7.0)
        w = np.where(self.ust, ust, alt)
        w[self.kose] = KW
        return w

    def deri_say(self):
        return KD
