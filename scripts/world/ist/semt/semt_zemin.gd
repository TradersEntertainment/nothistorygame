extends RefCounted
## v2 zemininin semt hâli (yazan S1): arazi ve sokak altı toprağı P10'un 3B zemininden (assets/ist3d/ortak/p10). class_name YOK.
##
## Bayrak bütün şehir içindir: arazi 384 m'lik karolardır, semt semt ayrılmaz; herhangi bir semt açıkken hepsi yeni toprağı alır.
## P10'un gölgelendiricisi eskisinin bütün ayarlarını taşır (köşe rengi ipucu, aşınma maskesi, su_y, yöre paleti), malzeme
## NESNESİ aynı kalır: ordugâhın ve surun aşınma boyası (Zemin.v2_asinma) çalışmaya devam eder. Çarpışma arazinin ağından, değişmez.
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const GD := preload("res://scripts/world/ist/gorsel_dil.gd")
const KLS := "res://assets/ist3d/ortak/p10/"


static func acik() -> bool:
	return Bayrak.var_mi() and ResourceLoader.exists(KLS + "zemin3d.gdshader") and ResourceLoader.exists(KLS + "zemin3d_renk.webp")


## Zemin malzemesine P10'u takar (kapalıysa dokunmadan döner). ad: ışık kaydının adı
static func tak(m: ShaderMaterial, ad: String, ek := {}) -> ShaderMaterial:
	if not acik():
		if m.has_meta("semt_zemin"):             # aynı oturumda bayrak kapandıysa eski toprak geri gelir
			m.shader = m.get_meta("semt_zemin")
			m.remove_meta("semt_zemin")
			GD._uyumlu.erase(m.get_instance_id())
		return m
	GD._uyumlu[m.get_instance_id()] = "zemin"    # GorselDil kuralı P10'a eklenmesin: kendi ışığı ve doygunluğu var, kopya ışık satırını kaçırır
	if not m.has_meta("semt_zemin"):
		m.set_meta("semt_zemin", m.shader)
		m.shader = load(KLS + "zemin3d.gdshader")
		m.set_shader_parameter("d_renk", load(KLS + "zemin3d_renk.webp"))
		m.set_shader_parameter("d_normal", load(KLS + "zemin3d_normal.jpg"))
		m.set_shader_parameter("makro_a", load(KLS + "zemin3d_makro_a.webp"))
		m.set_shader_parameter("makro_b", load(KLS + "zemin3d_makro_b.webp"))
		for k: String in ["doku_var", "doku_yeni", "makro_var"]:
			m.set_shader_parameter(k, 1.0)
		for k: String in ek:
			m.set_shader_parameter(k, ek[k])
	Kit.isik_kat("zemin|" + ad, m)
	return m
