#include "hiz_cekirdek.hpp"

#include <algorithm>
#include <cstdio>
#include <cstdlib>

bool hiz_sayac::acik = false;
namespace hiz {

GDExtensionVariantFromTypeConstructorFunc nesneden_variant = nullptr;
GDExtensionMethodBindPtr mb_unref = nullptr;
bool hata_oldu = false;
int64_t yer_ornek = 0, yer_uye = 0, yer_durgan = 0;
uint64_t olum = 1;

static MB m_get("Object", "get", 2760726917);
static MB m_set("Object", "set", 3776071444);
static MB m_call("Object", "call", 3400424181);
static MB m_get_script("Object", "get_script", 1214101251);
static MB m_base_script("Script", "get_base_script", 278624046);
static MB m_is_class("Object", "is_class", 3927539163);

#ifdef HIZ_OLC
MB *MB::ilk = nullptr;
Olc olc_oku, olc_bag, olc_ayni;
struct OlcAd {
	String ad;
	Olc o;
};
static std::vector<OlcAd *> olc_adlar;
Olc &olc_ad(const char *tur, const String &ad) {
	String k = String(tur) + ad;
	for (OlcAd *a : olc_adlar)
		if (a->ad == k) return a->o;
	olc_adlar.push_back(new OlcAd{ k, Olc() });
	return olc_adlar.back()->o;
}
// Örnekleme profili: SIGPROF'ta yığın; olc_yazdir'ın ilk çağrısı başlatır, ikincisi HIZ_ORNEK dosyasına yazar
#include <dlfcn.h>
#include <execinfo.h>
#include <signal.h>
#include <sys/time.h>
static void *orn[400000][14];
static int orn_n = 0;
static void orn_al(int, siginfo_t *, void *uc) {
	if (orn_n < 400000) backtrace(orn[orn_n++], 14);
}
static void orn_ac(bool ac) {
	struct itimerval t = {};
	if (ac) {
		void *x[2];
		backtrace(x, 2);
		struct sigaction a = {};
		a.sa_sigaction = orn_al;
		a.sa_flags = SA_SIGINFO | SA_RESTART;
		sigaction(SIGPROF, &a, nullptr);
		t.it_interval.tv_usec = t.it_value.tv_usec = 500;
	}
	setitimer(ITIMER_PROF, &t, nullptr);
}
static void orn_yaz() {
	const char *y = getenv("HIZ_ORNEK");
	if (!y) return;
	FILE *f = fopen(y, "w");
	for (int i = 0; i < orn_n; i++) {
		for (int k = 1; k < 14; k++) {
			Dl_info d;
			if (orn[i][k] && dladdr(orn[i][k], &d)) fprintf(f, "%s+%lx ", d.dli_fname && strrchr(d.dli_fname, '/') ? strrchr(d.dli_fname, '/') + 1 : "?", (long)((char *)orn[i][k] - (char *)d.dli_fbase));
		}
		fputc('\n', f);
	}
	fclose(f);
}
void olc_yazdir(bool sifirla) {
	static int kac = 0;
	orn_ac(false);
	if (kac++) orn_yaz();
	struct Son {
		~Son() {
			if (kac == 1) orn_ac(getenv("HIZ_ORNEK") != nullptr);
		}
	} son_;
	std::vector<std::pair<uint64_t, String>> z;
	uint64_t nt = 0, nn = 0;
	auto ek = [&](Olc &o, const String &ad) {
		if (o.n) z.push_back({ o.t, ad + String(" n=") + String::num_int64(o.n) });
		nt += o.t;
		nn += o.n;
		if (sifirla) o = Olc();
	};
	for (MB *m = MB::ilk; m; m = m->sonraki) ek(m->olc, String(m->sinif) + "." + m->ad);
	ek(olc_oku, "UYE_OKU"), ek(olc_bag, "AYNA_BUL"), ek(olc_ayni, "AYNI_YAZIS");
	for (OlcAd *a : olc_adlar) ek(a->o, a->ad);
	std::sort(z.begin(), z.end(), [](auto &a, auto &b) { return a.first > b.first; });
	UtilityFunctions::print("HIZOLC toplam Mdöngü=", (double)nt / 1e6, " çağrı=", (int64_t)nn);
	for (size_t i = 0; i < z.size() && i < 90; i++) UtilityFunctions::print("HIZOLC ", String::num((double)z[i].first / 1e6, 2), " ", z[i].second);
}
#endif
void hata(const char *m) {
	hata_oldu = true;
	static int n = 0;
	if (n++ < 50) UtilityFunctions::push_error(String("HIZ yerel: ") + String::utf8(m));
}
void bos_nesne(const char *ad) {
	hata_oldu = true;
	UtilityFunctions::push_error(String("HIZ yerel: boş nesnede çağrı: ") + ad);
}
const Variant &bos() {
	static Variant *b = new Variant();
	return *b;
}
GDExtensionMethodBindPtr MB::bul() {
	StringName s(sinif), a(ad);
	p = gdi::gdextension_interface_classdb_get_method_bind(s._native_ptr(), a._native_ptr(), ozet);
	if (!p) UtilityFunctions::push_error(String("HIZ yerel: motor işlevi yok: ") + sinif + "." + ad);
	return p;
}
N TK::al() {
	StringName a(ad);
	p = gdi::gdextension_interface_global_get_singleton(a._native_ptr());
	return p;
}

void uye_oku(N o, const StringName &ad, Variant &c) {
	OLC(olc_oku);
	const GDExtensionConstTypePtr d[1] = { ad._native_ptr() };
	gdi::gdextension_interface_object_method_bind_ptrcall(m_get.al(), o, d, c._native_ptr());
}
void uye_yaz(N o, const StringName &ad, const Variant &v) {
	const GDExtensionConstTypePtr d[2] = { ad._native_ptr(), v._native_ptr() };
	gdi::gdextension_interface_object_method_bind_ptrcall(m_set.al(), o, d, nullptr);
}

// nesne bağı: motor nesne ölünce serbest bırakır
static char bag_anahtari;
struct Yok : Ayna {
	bool turu(int) const override { return false; }
};
static Yok yok;
static N betigi(N o) {
	Variant v;
	gdi::gdextension_interface_object_method_bind_ptrcall(m_get_script.al(), o, nullptr, v._native_ptr());
	return ham(v);
}
static void *bag_kur(void *, void *o) {
	N s = betigi(o);
	Ayna *a = s ? ayna_yap(o, s) : nullptr;
	return a ? a : &yok;
}
static void bag_sil(void *, void *, void *b) {
	Ayna *a = (Ayna *)b;
	if (a == &yok) return;
	olum++;
	delete a;
}
static const GDExtensionInstanceBindingCallbacks bag_islev = { bag_kur, bag_sil, nullptr };
Ayna *ayna_bul(N o) {
	OLC(olc_bag);
	return (Ayna *)gdi::gdextension_interface_object_get_instance_binding(o, &bag_anahtari, &bag_islev);
}

void uye_turu_hatasi(const char *ad, const Variant &v) {
	hata_oldu = true;
	UtilityFunctions::push_error(String("HIZ yerel: üyede ") + ad + " bekleniyordu, tür " + String::num_int64(vt(v)));
}

// --- yerleşim: bellek yalnız çekirdek üstünden (geçersiz adreste çökmez) okunur ---
static bool guvenli_oku(const void *adres, void *hedef, size_t n);
#ifdef _WIN32
} // namespace hiz
#include <windows.h>
namespace hiz {
static bool guvenli_oku(const void *adres, void *hedef, size_t n) {
	SIZE_T k = 0;
	return ReadProcessMemory(GetCurrentProcess(), adres, hedef, n, &k) && k == n;
}
#else
} // namespace hiz
#include <fcntl.h>
#include <unistd.h>
namespace hiz {
static bool guvenli_oku(const void *adres, void *hedef, size_t n) {
	static int b[2] = { -1, -1 };
	if (b[0] < 0 && pipe(b) != 0) return false;
	// write() geçersiz adreste EFAULT döner; blok 512 baytı geçmez (boru dolmaz)
	return write(b[1], adres, n) == (ssize_t)n && read(b[0], hedef, n) == (ssize_t)n;
}
#endif
static bool isaretci_mi(uint64_t p) { return p > 0x10000 && p < 0x0001000000000000ull && !(p & 7); }
struct Sonda { // Variant[2] görünüşü: int, float
	int32_t t0, b0;
	int64_t i;
	uint64_t b1;
	int32_t t1, b2;
	double f;
};
static bool sonda_mi(uint64_t q, int64_t i, double f) {
	Sonda s;
	return isaretci_mi(q) && guvenli_oku((void *)q, &s, sizeof(s)) && s.t0 == Variant::INT && s.i == i && s.t1 == Variant::FLOAT && s.f == f;
}
bool yerlesim_bul(N betik) {
	const int64_t A = 0x5A17C0DE1122334, S = 0x5A17C0DE5566778;
	const double B = 1234.5678, T = 8765.4321;
	yer_ornek = yer_uye = yer_durgan = -1;
	Variant ov = cag(betik, StringName("new"));
	Variant dv = cag(betik, StringName("dugum")); // sonda sınıfının Node3D kardeşi
	N o = ham(ov), d = ham(dv);
	if (!o || !d) return false;
	uint64_t n[128], p[64];
	for (int k = 0; k < 128 && yer_uye < 0; k++) {
		if (!guvenli_oku((char *)o + k * 8, &n[k], 8)) break;
		if (!isaretci_mi(n[k])) continue;
		for (int j = 0; j < 64; j++) {
			if (!guvenli_oku((char *)n[k] + j * 8, &p[j], 8)) break;
			if (sonda_mi(p[j], A, B)) {
				yer_ornek = k * 8;
				yer_uye = j * 8;
				break;
			}
		}
	}
	for (int k = 0; k < 256; k++) {
		uint64_t q;
		if (!guvenli_oku((char *)betik + k * 8, &q, 8)) break;
		if (sonda_mi(q, S, T)) {
			yer_durgan = k * 8;
			break;
		}
	}
	bool ok = false;
	if (yer_uye >= 0 && yer_durgan >= 0) {
		// Aynı yer başka sınıftan bir betik nesnesinde de tutmalı; yazılan GDScript'ten okunmalı
		uint64_t i2 = 0, u2 = 0;
		ok = guvenli_oku((char *)d + yer_ornek, &i2, 8) && isaretci_mi(i2) && guvenli_oku((char *)i2 + yer_uye, &u2, 8) && sonda_mi(u2, A + 1, B + 1);
		if (ok) {
			Variant *u = *reinterpret_cast<Variant **>(*reinterpret_cast<char **>((char *)o + yer_ornek) + yer_uye);
			vy(u[1], 42.25);
			Variant r;
			uye_oku(o, StringName("b"), r);
			uye_yaz(o, StringName("a"), Variant((int64_t)77));
			ok = Al<double>::al(r) == 42.25 && Al<int64_t>::al(u[0]) == 77;
			Variant *t = *reinterpret_cast<Variant **>((char *)betik + yer_durgan);
			vy(t[1], 24.5);
			uye_oku(betik, StringName("sb"), r);
			ok = ok && Al<double>::al(r) == 24.5;
			vy(t[1], T);
		}
	}
	cag(d, StringName("free"));
	return ok;
}
static MB m_uyeler("Script", "get_script_property_list", 2915620761);
int uye_sirasi(N betik, const char *ad) {
	// Motor her betiğin kendi üyelerini dizideki sırayla verir; üst betiğinkiler dizide öndedir
	static N son = nullptr;
	static std::vector<String> *adlar = new std::vector<String>();
	if (son != betik) {
		son = betik;
		adlar->clear();
		std::vector<N> z;
		for (N s = betik; s; s = Don<RO>::al(m_base_script.al(), s, nullptr).p) z.push_back(s);
		for (size_t i = z.size(); i-- > 0;) {
			Array l = cg<Array>(m_uyeler, z[i]);
			std::vector<String> x; // önce bu betiğin üyeleri, ardından üstlerinki
			for (int64_t k = 0; k < dz_n(l); k++) {
				Dictionary b = dz_oku(l, k);
				if ((int64_t)b["usage"] & 128) continue; // sınıf başlığı (PROPERTY_USAGE_CATEGORY)
				x.push_back(b["name"]);
			}
			size_t ust = adlar->size();
			for (size_t k = 0; k + ust < x.size(); k++) adlar->push_back(x[k]);
		}
	}
	String a(ad);
	for (size_t i = 0; i < adlar->size(); i++)
		if ((*adlar)[i] == a) return (int)i;
	return -1;
}

bool bol_kapali(const char *ad) {
	static const char *l = getenv("HIZ_KAPALI");
	if (!l || !*l) return false;
	bool ters = *l == '!';
	size_t n = strlen(ad);
	for (const char *p = l + ters; *p;) {
		const char *q = strchr(p, ',');
		size_t m = q ? (size_t)(q - p) : strlen(p);
		if (m == n && !memcmp(p, ad, n)) return !ters;
		p += m + (q != nullptr);
	}
	return ters;
}
Variant nesne_uye(N o, const StringName &ad) {
	Variant r;
	if (!o) {
		hata("boş nesnenin üyesi (get)");
		return r;
	}
	uye_oku(o, ad, r);
	return r;
}
Variant cag_v(N o, const StringName &ad, const Variant **a, int n) {
	if (!o) {
		hata("boş nesnede betik çağrısı");
		return Variant();
	}
	OLC(olc_ad("BETIK ", ad));
	Variant adv(ad), r;
	const GDExtensionConstVariantPtr *son;
	GDExtensionConstVariantPtr d[24];
	d[0] = adv._native_ptr();
	for (int i = 0; i < n && i < 23; i++) d[i + 1] = a[i]->_native_ptr();
	son = d;
	GDExtensionCallError h;
	gdi::gdextension_interface_object_method_bind_call(m_call.al(), o, son, n + 1, r._native_ptr(), &h);
	if (h.error != GDEXTENSION_CALL_OK) {
		hata_oldu = true;
		UtilityFunctions::push_error(String("HIZ yerel: betik çağrısı olmadı: ") + String(ad));
	}
	return r;
}
Variant dcag_v(const Variant &v, const StringName &ad, const Variant **a, int n) {
	if (vt(v) == Variant::OBJECT) return cag_v(ham(v), ad, a, n);
	Variant r;
	GDExtensionCallError h;
	const_cast<Variant &>(v).callp(ad, a, n, r, h);
	if (h.error != GDEXTENSION_CALL_OK) {
		hata_oldu = true;
		UtilityFunctions::push_error(String("HIZ yerel: çağrı olmadı: ") + String(ad));
	}
	return r;
}
Variant dal(const Variant &v, const StringName &ad) {
	if (vt(v) == Variant::OBJECT) {
			Variant r;
		N o = ham(v);
		if (!o) {
			hata("boş nesnenin üyesi");
			return r;
		}
		uye_oku(o, ad, r);
		return r;
	}
	bool ok = false;
	Variant r = v.get_named(ad, ok);
	if (!ok) {
		hata_oldu = true;
		UtilityFunctions::push_error(String("HIZ yerel: üye yok: ") + String(ad));
	}
	return r;
}
void dyaz(Variant &v, const StringName &ad, const Variant &d) {
	if (vt(v) == Variant::OBJECT) {
		N o = ham(v);
		if (!o) hata("boş nesneye yazım");
		else uye_yaz(o, ad, d);
		return;
	}
	bool ok = false;
	v.set_named(ad, d, ok);
	if (!ok) hata("üye yazılamadı");
}
Variant dizin(const Variant &v, const Variant &i) {
	if (vt(v) == Variant::ARRAY && vt(i) == Variant::INT) return dz_oku(*VariantInternal::get_internal_value<Array>(&v), Al<int64_t>::al(i));
	GDExtensionBool ok = false;
	Variant r;
	gdi::gdextension_interface_variant_get(v._native_ptr(), i._native_ptr(), r._native_ptr(), &ok);
	if (!ok) {
		hata_oldu = true;
		UtilityFunctions::push_error(String("HIZ yerel: dizin yok: ") + String(i));
	}
	return r;
}
void dizin_yaz(Variant &v, const Variant &i, const Variant &d) {
	GDExtensionBool ok = false;
	gdi::gdextension_interface_variant_set(v._native_ptr(), i._native_ptr(), d._native_ptr(), &ok);
	if (!ok) hata("dizine yazılamadı");
}
Variant islem(int op, const Variant &a, const Variant &b) {
	Variant r;
	bool ok = false;
	Variant::evaluate((Variant::Operator)op, a, b, r, ok);
	if (!ok) {
		hata_oldu = true;
		UtilityFunctions::push_error(String("HIZ yerel: işlem olmadı ") + String::num_int64(op) + " " + Variant::get_type_name(a.get_type()) + " " + Variant::get_type_name(b.get_type()));
	}
	return r;
}
bool dogru(const Variant &v) {
	switch (vt(v)) {
		case Variant::NIL: return false;
		case Variant::BOOL: return Al<bool>::al(v);
		case Variant::INT: return Al<int64_t>::al(v) != 0;
		case Variant::FLOAT: return Al<double>::al(v) != 0.0;
		case Variant::OBJECT: return ham(v) != nullptr;
		default: return v.booleanize();
	}
}
bool betikten_mi(N o, N betik) {
	if (!o) return false;
	N s = betigi(o);
	while (s) {
		if (s == betik) return true;
		RO t = Don<RO>::al(m_base_script.al(), s, nullptr);
		s = t.p;
	}
	return false;
}
bool sinif_mi(N o, const char *ad) {
	if (!o) return false;
	String s(ad);
	return cg<bool>(m_is_class, o, s);
}
static MB m_load("ResourceLoader", "load", 3358495409);
static TK t_loader("ResourceLoader");
static std::vector<RO> *betikler = nullptr; // betikler kitaplık kapanana dek yaşar
N betik_al(const char *yol) {
	RO r = cg<RO>(m_load, t_loader, String(yol), String(""), (int64_t)1);
	if (!betikler) betikler = new std::vector<RO>();
	betikler->push_back(r);
	return r.p;
}
// Bırakılmazsa betikler motor kapandıktan sonra da durur: "resources still in use at exit" ve Windows'ta çıkışta çökme
void betikleri_birak() {
	std::vector<RO> *b = betikler;
	betikler = nullptr;
	delete b;
}
static MB m_main("Engine", "get_main_loop", 1016888095);
static MB m_root("SceneTree", "get_root", 1757182445);
static MB m_node("Node", "get_node_or_null", 2734337346);
static TK t_engine("Engine");
N oto_al(const char *ad) {
	N a = cg<N>(m_main, t_engine);
	N k = a ? cg<N>(m_root, a) : nullptr;
	return k ? cg<N>(m_node, k, NodePath(String(ad))) : nullptr;
}

Quaternion q_yay(const Vector3 &a, const Vector3 &b) {
	constexpr real_t BIRE_YAKIN = 0.99999975f; // 4.8; motor sonucu ayrıca normalleştirir
	Vector3 n0 = a.normalized(), n1 = b.normalized();
	real_t d = n0.dot(n1);
	if (std::fabs(d) > BIRE_YAKIN) {
		if (d >= 0) return Quaternion();
		// Vector3::get_any_perpendicular
		Vector3 e = n0.cross((std::fabs(n0.x) <= std::fabs(n0.y) && std::fabs(n0.x) <= std::fabs(n0.z)) ? Vector3(1, 0, 0) : Vector3(0, 1, 0)).normalized();
		return Quaternion(e.x, e.y, e.z, 0).normalized();
	}
	Vector3 c = n0.cross(n1);
	real_t s = std::sqrt((1.0f + d) * 2.0f);
	real_t rs = 1.0f / s;
	return Quaternion(c.x * rs, c.y * rs, c.z * rs, s * 0.5f).normalized();
}

double smoothstep_(double a, double b, double s) {
	if (Math::is_equal_approx(a, b)) return UtilityFunctions::smoothstep(a, b, s);
	double t = clampf_((s - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

void Yineleyici::bas() {
	bool ok = false;
	var = v.iter_init(it, ok);
	if (!ok) {
		hata("yinelenemez değer");
		var = false;
	}
}
Variant Yineleyici::al_() {
	bool ok = false;
	return v.iter_get(it, ok);
}
void Yineleyici::ilerle_() {
	bool ok = false;
	var = v.iter_next(it, ok) && ok;
}
uint32_t sz_h(const Variant &k) {
	if (vt(k) == Variant::INT) return sz_hi(*reinterpret_cast<const int64_t *>(vd(k)));
	uint32_t h = (uint32_t)gdi::gdextension_interface_variant_hash(k._native_ptr());
	return h ? h : 1;
}
bool sz_es_yavas(const Variant &a, const Variant &b) {
	int32_t t = vt(a), u = vt(b);
	if (t == Variant::STRING_NAME && u == Variant::STRING) return str_es(String(*reinterpret_cast<const StringName *>(vd(a))), *reinterpret_cast<const String *>(vd(b)));
	if (u == Variant::STRING_NAME && t == Variant::STRING) return str_es(String(*reinterpret_cast<const StringName *>(vd(b))), *reinterpret_cast<const String *>(vd(a)));
	return gdi::gdextension_interface_variant_hash_compare(a._native_ptr(), b._native_ptr());
}

// "biçim" % [dize/sayı, ...]: aynı işaretçiler (dizeler önbellekte tutulduğundan yaşıyor ve değişmiyor) aynı sonuç
struct Bicim {
	String s;
	Variant a[3], y;
	int n = -1;
};
String bicim(const String &s, const Variant &v) {
	static Bicim *b = new Bicim[1024];
	const Variant *d = &v;
	int64_t n = 1;
	if (vt(v) == Variant::ARRAY) {
		const Array &z = *reinterpret_cast<const Array *>(vd(v));
		d = dz_veri(z);
		n = dz_n(z);
	}
	if (n < 1 || n > 3) return islem(Variant::OP_MODULE, s, v);
	uint64_t h = *reinterpret_cast<const uint64_t *>(&s) >> 4;
	for (int64_t i = 0; i < n; i++) {
		int32_t t = vt(d[i]);
		if (t != Variant::STRING && t != Variant::STRING_NAME && t != Variant::INT) return islem(Variant::OP_MODULE, s, v);
		h = h * 31 + (*reinterpret_cast<const uint64_t *>(vd(d[i])) >> (t == Variant::INT ? 0 : 4));
	}
	Bicim &k = b[(h ^ (h >> 17)) & 1023];
	bool ayni = k.n == n && *reinterpret_cast<void *const *>(&k.s) == *reinterpret_cast<void *const *>(&s);
	for (int64_t i = 0; ayni && i < n; i++) ayni = vt(k.a[i]) == vt(d[i]) && *reinterpret_cast<const uint64_t *>(vd(k.a[i])) == *reinterpret_cast<const uint64_t *>(vd(d[i]));
	if (!ayni) {
		k.y = islem(Variant::OP_MODULE, s, v);
		k.s = s;
		k.n = (int)n;
		for (int64_t i = 0; i < n; i++) k.a[i] = d[i];
	}
	return *reinterpret_cast<const String *>(vd(k.y));
}
String str_(const Variant &v) {
	if (vt(v) == Variant::STRING) return *reinterpret_cast<const String *>(vd(v));
	return UtilityFunctions::str(v);
}
double aci_fark_(double a, double b) {
	double f = std::fmod(b - a, Math_TAU);
	return std::fmod(2.0 * f, Math_TAU) - f;
}
Variant nesne_uye_k(N o, const StringName &ad, const int *y) {
	Ayna *a = o ? ayna_bul(o) : nullptr;
	if (a && a->bno && y[a->bno] >= 0) {
		a->tazele();
		return a->u[y[a->bno]];
	}
	return nesne_uye(o, ad);
}

} // namespace hiz
