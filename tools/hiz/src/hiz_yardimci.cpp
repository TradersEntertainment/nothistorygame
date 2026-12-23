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
	int64_t n = u ? (int64_t) * (reinterpret_cast<uint64_t *>(u) - 1) : 0;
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
static MB m_load("ResourceLoader", "load", 3358495409);
static TK t_loader("ResourceLoader");
N yukle_kaynak(const String &yol) {
	RO r = cg<RO>(m_load, t_loader, yol, String(""), (int64_t)1);
	sakla(r.v);
	return r.p;
}

bool duzen_sina() {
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
	if (*(reinterpret_cast<uint32_t *>(dz_veri(z)) - 4) != 1) return false; // tek sahip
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
