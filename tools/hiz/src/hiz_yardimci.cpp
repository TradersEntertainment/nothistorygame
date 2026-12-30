#include "hiz_yardimci.hpp"

namespace hiz {

int derinlik = 0;
static std::vector<Variant> saklanan;

void giris_bas() { derinlik++; }
void giris_son() {
	if (--derinlik == 0 && !saklanan.empty()) saklanan.clear();
}
Variant sakla(const Variant &v) {
	saklanan.push_back(v);
	return v;
}

Array tipli_dizi(int tur, const Array &a) {
	Array r;
	r.set_typed(tur, StringName(), Variant());
	for (int64_t i = 0; i < dz_n(a); i++) r.push_back(dz_oku(a, i));
	return r;
}
Array aralik(int64_t a, int64_t b, int64_t adim) {
	Array r;
	if (adim > 0)
		for (int64_t i = a; i < b; i += adim) r.push_back(i);
	else if (adim < 0)
		for (int64_t i = a; i > b; i += adim) r.push_back(i);
	return r;
}
static MB m_sabit("Script", "get_script_constant_map", 2382534195);
static MB m_ust("Script", "get_base_script", 278624046);
bool sira_kur(N betik, const char *const *ad, int *y) {
	for (int i = 0; ad[i]; i++) {
		y[i] = uye_sirasi(betik, ad[i]);
		if (y[i] < 0) {
			hata(ad[i]);
			return false;
		}
	}
	return true;
}
static bool ayni_deger(const Variant &a, const Variant &b) {
	if (vt(a) != vt(b)) return false;
	int32_t t = vt(a);
	if (t == Variant::FLOAT) return Al<double>::al(a) == Al<double>::al(b) || (std::isnan(Al<double>::al(a)) && std::isnan(Al<double>::al(b)));
	if (t == Variant::BOOL) return Al<bool>::al(a) == Al<bool>::al(b);
	if (t == Variant::INT || t >= Variant::OBJECT || t == Variant::STRING || t == Variant::STRING_NAME) return *(int64_t *)vd(a) == *(int64_t *)vd(b); // aynı nesne/dizi
	return a == b;
}
bool sira_kur_st(N betik, const char *const *ad, const int *sira, int *y) {
	Variant *u = *reinterpret_cast<Variant **>((char *)betik + yer_durgan);
	int64_t n = u ? (int64_t) * (reinterpret_cast<uint64_t *>(u) - hiz_sayac::COW_BOY) : 0;
	for (int i = 0; ad[i]; i++) {
		Variant v;
		uye_oku(betik, StringName(ad[i]), v);
		if (sira[i] >= n || !ayni_deger(u[sira[i]], v)) {
			hata(ad[i]);
			return false;
		}
		y[i] = sira[i];
	}
	return true;
}
Dictionary sabitler(N betik) { return cg<Dictionary>(m_sabit, betik); }
N ust_betik(N betik) { return cg<RO>(m_ust, betik).p; }
N ic_betik(N dis, const char *ad) { // iç sınıf dış betiğin sabitlerinde durur; o yaşadıkça yaşar (betik_al dıştakini tutar)
	Variant v;
	if (dis) uye_oku(dis, StringName(ad), v);
	return ham(v);
}
N yeni_nesne(const char *sinif) {
	StringName s(sinif);
	return gdi::gdextension_interface_classdb_construct_object2(s._native_ptr());
}
Callable nesne_islev(N o, const StringName &ad) {
	static GDExtensionPtrConstructor k = gdi::gdextension_interface_variant_get_ptr_constructor(GDEXTENSION_VARIANT_TYPE_CALLABLE, 2);
	Callable c;
	const GDExtensionConstTypePtr a[2] = { &o, ad._native_ptr() };
	k(c._native_ptr(), a);
	return c;
}
struct Sirala_ {
	bool (*f)(void *, const Variant &, const Variant &);
	void *v;
};
static void sirala_cag(void *u, const GDExtensionConstVariantPtr *a, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *h) {
	const Sirala_ *s = static_cast<Sirala_ *>(u);
	h->error = GDEXTENSION_CALL_OK;
	bool b = n == 2 && s->f(s->v, *reinterpret_cast<const Variant *>(a[0]), *reinterpret_cast<const Variant *>(a[1]));
	*reinterpret_cast<Variant *>(r) = Variant(b);
}
void dizi_sirala(const Array &a, bool (*f)(void *, const Variant &, const Variant &), void *v) {
	Sirala_ s{ f, v };
	GDExtensionCallableCustomInfo2 b = {};
	b.callable_userdata = &s;
	b.token = static_cast<void *>(gdi::library);
	b.call_func = sirala_cag;
	Callable c;
	gdi::gdextension_interface_callable_custom_create2(c._native_ptr(), &b);
	const_cast<Array &>(a).sort_custom(c);
}
static MB m_load("ResourceLoader", "load", 3358495409);
static TK t_loader("ResourceLoader");
N yukle_kaynak(const String &yol) {
	RO r = cg<RO>(m_load, t_loader, yol, String(""), (int64_t)1);
	sakla(r.v);
	return r.p;
}

// Sözlük ve dize yerleşimi: kendi bakışımız motorunkiyle her boyda aynı mı
static bool sina_dustu(int n) {
	UtilityFunctions::push_warning("HIZ yerel: yerleşim sınaması " + String::num_int64(n));
	return false;
}
#define SINA(n) sina_dustu(n)
static bool sozluk_sina() {
	String a("isik"), b = String("isi") + String("k"), c("isil"), e;
	if (str_n(a) != 5 || !str_es(a, b) || str_es(a, c) || !str_es(e, String("")) || str_es(a, e)) return SINA(1);
	if (!sn_es(StringName("hiz_x"), StringName(String("hiz_") + "x")) || sn_es(StringName("hiz_x"), StringName("hiz_y"))) return SINA(2);
	Dictionary bosz;
	// ilk bakış öncesi: başlık alanları anlamlı mı (yanlış yerleşimde işaretçi izlenmez)
	if (sz_p(bosz)->n != 0 || sz_p(bosz)->salt != nullptr || sz_bul(bosz, (int64_t)1)) return SINA(3);
	Dictionary d;
	d[String("a")] = (int64_t)41;
	if (sz_p(d)->n != 1 || sz_p(d)->kap >= HASH_TABLE_SIZE_MAX || !sz_p(d)->el || !sz_p(d)->hs || sz_p(d)->bas != sz_p(d)->son) return SINA(4);
	if (vt(sz_p(d)->bas->k) != Variant::STRING || vt(sz_p(d)->bas->v) != Variant::INT || Al<int64_t>::al(sz_p(d)->bas->v) != 41) return SINA(5);
	for (int64_t i = 0; i < 700; i++) {
		d[i * i - 300] = i;
		d[String("k") + String::num_int64(i)] = -i;
		d[StringName(String("s") + String::num_int64(i))] = i * 2;
		d[Vector3(i, 1, 2)] = i * 3;
		if (i % 50 && i > 5) continue;
		if ((int64_t)sz_p(d)->n != d.size()) return SINA(6);
		for (int64_t j = 0; j <= i; j++) {
			Variant *x = sz_bul(d, j * j - 300), *y = sz_bul(d, V(String("k") + String::num_int64(j))), *z = sz_bul(d, V(StringName(String("s") + String::num_int64(j))));
			Variant *w = sz_bul(d, V(Vector3(j, 1, 2))), *q = sz_bul(d, V(StringName(String("k") + String::num_int64(j)))); // ad ↔ dize aynı anahtar
			if (!x || !y || !z || !w || q != y) return SINA(7);
			if (Al<int64_t>::al(*x) != j || Al<int64_t>::al(*y) != -j || Al<int64_t>::al(*z) != j * 2 || Al<int64_t>::al(*w) != j * 3) return SINA(8);
			if (sz_bul(d, -(j + 1000)) || sz_bul(d, V(String("yok") + String::num_int64(j)))) return SINA(9);
		}
	}
	sz_yaz(d, (int64_t)-300, 2.5);
	sz_yaz(d, (int64_t)-77777, String("yeni"));
	if ((double)d[-300] != 2.5 || (String)d[-77777] != String("yeni")) return SINA(10);
	Dictionary o = d.duplicate(false);
	o.make_read_only();
	return sz_p(o)->salt != nullptr && sz_bul(o, (int64_t)-300) != nullptr;
}

// Değer türlerinin başvuru sayaçları (hiz_sayac.hpp): önce motorun kendi kopyası sayacı beklenen yerde artırıyor mu,
// sonra satır içi kopya ve yıkım aynı sayıyı bırakıyor mu
template <class T, class S>
static bool sayac_tek(const T &x, S *s) {
	const S n = *s;
	if (n < 1 || n > 1000) return false;
	{
		T a(x), b(a), c;
		c = b;
		if (*s != n + 3) return false;
		Variant v(x), y(v), z;
		z = y;
		if (*s != n + 6 && *s != n + 4) return false; // Packed*Array: Variant'lar tek nesneyi paylaşır
		c = T();
		z = Variant();
		if (*s != n + 4 && *s != n + 3) return false;
	}
	return *s == n;
}
static bool sayac_sina() {
	if (sizeof(void *) != 8 || sizeof(Variant) != 24 || sizeof(Array) != 8 || sizeof(Dictionary) != 8 || sizeof(String) != 8 || sizeof(StringName) != 8 || sizeof(PackedVector3Array) != 16) return false;
	Array a;
	a.push_back(String("a") + String("b"));
	Dictionary d;
	d[String("x")] = a;
	String t = String("sayac") + String("_sina");
	StringName n(String("hiz_") + t);
	PackedVector3Array p;
	p.push_back(Vector3(1, 2, 3));
	PackedStringArray q;
	q.push_back(t);
	for (int tur = 0; tur < 2; tur++) { // 0: motorun işlevleri, 1: satır içi
		hiz_sayac::acik = tur == 1;
		if (!sayac_tek(a, *reinterpret_cast<uint32_t **>(&a)) || !sayac_tek(d, *reinterpret_cast<uint32_t **>(&d)) || !sayac_tek(n, *reinterpret_cast<uint32_t **>(&n))) return false;
		if (!sayac_tek(t, *reinterpret_cast<uint64_t **>(&t) - hiz_sayac::COW_SAYAC) || !sayac_tek(p, reinterpret_cast<uint64_t **>(&p)[1] - hiz_sayac::COW_SAYAC) || !sayac_tek(q, reinterpret_cast<uint64_t **>(&q)[1] - hiz_sayac::COW_SAYAC)) return false;
		// Variant'taki Packed*Array başvurusu ve NodePath
		Variant v(p), w(NodePath("a/b"));
		uint32_t *s = *reinterpret_cast<uint32_t **>(vd(v)) + 2, *u = *reinterpret_cast<uint32_t **>(vd(w));
		if (*s != 1 || *u != 1) return false;
		{
			Variant x(v), y(w);
			if (*s != 2 || *u != 2) return false;
			if (((PackedVector3Array)x).size() != 1 || !(x == v) || (NodePath)y != NodePath("a/b")) return false;
		}
		if (*s != 1 || *u != 1) return false;
		Transform3D e(Basis(Quaternion(0.1f, 0.2f, 0.3f, 0.9f).normalized()), Vector3(4, 5, 6));
		Variant g(e), h(g), b(e.basis);
		if (vt(g) != Variant::TRANSFORM3D || vt(b) != Variant::BASIS || **reinterpret_cast<Transform3D **>(vd(g)) != e || **reinterpret_cast<Basis **>(vd(b)) != e.basis) return false;
		if (*reinterpret_cast<void **>(vd(g)) == *reinterpret_cast<void **>(vd(h))) return false; // kopya ayrı yer tutmalı (yerinde yazıyoruz)
		// Yalın türler ve boş dize
		const Variant l[] = { Variant(), Variant(true), Variant((int64_t)-5), Variant(2.25), Variant(Vector2(1, 2)), Variant(Vector2i(1, 2)), Variant(Rect2(1, 2, 3, 4)), Variant(Rect2i(1, 2, 3, 4)), Variant(Vector3(1, 2, 3)), Variant(Vector3i(1, 2, 3)), Variant(Vector4(1, 2, 3, 4)), Variant(Vector4i(1, 2, 3, 4)), Variant(Plane(1, 0, 0, 4)), Variant(Quaternion(0, 0, 0, 1)), Variant(Color(1, 2, 3, 4)), Variant(RID()), Variant(String()), Variant(StringName()) };
		for (const Variant &x : l) {
			Variant y(x), z;
			z = y;
			if (vt(z) != vt(x) || !dogru(islem(Variant::OP_EQUAL, z, x))) return false;
		}
	}
	if (a.size() != 1 || (String)a[0] != String("ab") || d.size() != 1 || t != String("sayac_sina") || p.size() != 1 || (String)q[0] != t) return false;
	return true;
}

bool duzen_sina() {
	hiz_sayac::acik = false;
	if (!sayac_sina()) {
		hiz_sayac::acik = false;
		return sina_dustu(1000);
	}
	if (!sozluk_sina()) return false;
	Variant a(1.5), b(Vector3(1, 2, 3)), c((int64_t)7), d(true), q(Quaternion(0.1f, 0.2f, 0.3f, 0.4f));
	if (vt(a) != Variant::FLOAT || *(double *)vd(a) != 1.5) return false;
	if (vt(b) != Variant::VECTOR3 || *(Vector3 *)vd(b) != Vector3(1, 2, 3)) return false;
	if (vt(c) != Variant::INT || *(int64_t *)vd(c) != 7 || vt(d) != Variant::BOOL || *(bool *)vd(d) != true) return false;
	if (vt(q) != Variant::QUATERNION || ((Quaternion *)vd(q))->z != 0.3f) return false;
	Array z;
	if (dz_n(z) != 0) return false;
	z.push_back(2.5);
	z.push_back(Vector3(4, 5, 6));
	if (dz_n(z) != 2 || vt(dz_veri(z)[0]) != Variant::FLOAT || *(double *)vd(dz_veri(z)[0]) != 2.5 || vt(dz_veri(z)[1]) != Variant::VECTOR3) return false;
	if (*(reinterpret_cast<uint64_t *>(dz_veri(z)) - hiz_sayac::COW_SAYAC) != 1) return false; // tek sahip
	Array y = z.duplicate(false);
	dz_yaz(y, 0) = Variant(9.0);
	if (*(double *)vd(dz_oku(z, 0)) != 2.5 || *(double *)vd(dz_oku(y, 0)) != 9.0) return false;
	z.make_read_only();
	if (*reinterpret_cast<void **>(*reinterpret_cast<char **>(&z) + 24) == nullptr) return false;
	PackedVector3Array p;
	p.push_back(Vector3(7, 8, 9));
	p.push_back(Vector3(1, 0, 0));
	PA<PackedVector3Array> pa(p);
	if (pa.n() != 2 || pa.d()[0] != Vector3(7, 8, 9)) return false;
	PA<PackedVector3Array> pb = pa; // paylaşım
	pa_yaz(pb, 1, Vector3(3, 3, 3));
	if (pa_oku(pa, 1) != Vector3(3, 3, 3)) return false;
	N o = gdi::gdextension_interface_global_get_singleton(StringName("Engine")._native_ptr());
	if (ham(nesne_v(o)) != o) return false;
	return true;
}

} // namespace hiz
