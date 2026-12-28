extends RefCounted
## GÖZ KIRPMA (ortak parça): model değişmeden, yüz malzemesinin içinde kapanan göz kapağı. Kapağın yeri, biçimi ve ten rengi
## goz_kapak_veri.gd'de (tools/yuz/goz_kapak.py). Kurulum: yüzün gölgelendirici koduna ekle(kod); kişide kur(yuz), her karede adim().
## Ayarlar: ARALIK (sn), KAPAN / DUR / AC (sn), UZAK (m). KIRPMA0=1: kapalı.
##
## Kapak, bakışın kestiği yüz noktasının yüz uzayındaki yerine göre boyanır: ayrı ağ, ayrı çizim yok; kırpmayan yüzde tek bir
## "kapak_g > 0" sorusu kalır. Göz önündeki gözlük çerçevesi, saç ve miğfer derinlikle ayrılır (kapak_z), boyanmaz.

const Evre := preload("res://scripts/veri/evre.gd")
const Veri := preload("res://scripts/npc/goz_kapak_veri.gd")
const GozBak := preload("res://scripts/npc/goz_bak.gd")      # bakan göz bebeği: kapağın ölçülerini ve kare döngüsünü kullanır
static var ACIK := not OS.has_environment("KIRPMA0")

const UZAK := 15.0
const ARALIK := Vector2(2.0, 5.0)
const KAPAN := 0.085          # 2-3 kare
const DUR := 0.035
const AC := 0.165             # 4-5 kare
const EN_SIK := 0.9           # iki kırpma arası en az (ek kırpmalar üst üste binmesin)
const DONUS := 0.30           # baş bu kadar (rad) hızla dönerse kırpar: dönüş bitince (bakış yön değiştirirken kapak açık, gözün önden gittiği görünür)
const DURUL := 0.12           # baş bu kadar geriden geliyorsa hâlâ dönüyor
const UYKU := ["sleep", "doze", "dead"]

const KW := 16                # kapak rengi karosu (goz_kapak.py KW, KH, PAY)
const KH := 10

const BILDIR := """uniform float kapak_g = 0.0;                 // göz kapağı: 0 açık … 1 kapalı (goz_kirpma.gd)
uniform mat4 kapak_m;                        // dünya → yüz (x ekranda sağdaki göze, y yukarı, z öne; birim iki göz arası)
uniform mat4 kapak_sol;                      // sütunlar: göz merkezi + kavis üssü; köşeler u0 v0 u1 v1; üst, alt kavis, derinlik aralığı
uniform mat4 kapak_sag;
uniform sampler2D kapak_doku : source_color, filter_linear, repeat_disable;
vec4 kapak_boya(vec3 w) {
	vec3 p = (kapak_m * vec4(w, 1.0)).xyz;
	bool sag = p.x > 0.0;
	mat4 g = sag ? kapak_sag : kapak_sol;
	p -= g[0].xyz;
	float t = (p.x - g[1].x) / (g[1].z - g[1].x);
	vec4 s = vec4(0.0);
	if (t > -0.06 && t < 1.06 && p.z > g[2].z - 0.10 && p.z < g[2].w + 0.06) {
		float tk = clamp(t, 0.0, 1.0);
		float k = pow(max(4.0 * tk * (1.0 - tk), 1e-5), g[0].w);
		float kv = mix(g[1].y, g[1].w, tk);
		float ust = kv + g[2].x * k + 0.02;
		float alt = kv - g[2].y * k - 0.015;
		float y = max(0.006, 0.6 * fwidth(p.y));
		float ic = smoothstep(-0.05, -0.005, t) * (1.0 - smoothstep(1.005, 1.05, t)) * (1.0 - smoothstep(ust - 2.0 * y, ust + 2.0 * y, p.y))
			* smoothstep(alt - 2.0 * y, alt + 2.0 * y, p.y);
		float bul = alt + 0.22 * (ust - alt);        // kapakların buluştuğu kavis
		float us = mix(ust, bul, kapak_g);
		float al = mix(alt, bul, kapak_g);
		float ort = max(smoothstep(us - y, us + y, p.y), 1.0 - smoothstep(al - y, al + y, p.y));
		vec4 r = vec4(g[1].x - 0.08, min(g[1].y, g[1].w) - g[2].y - 0.08, g[1].z + 0.08, max(g[1].y, g[1].w) + g[2].x + 0.08);
		vec2 q = clamp(vec2((p.x - r.x) / (r.z - r.x) * 16.0, (r.w - p.y) / (r.w - r.y) * 10.0), vec2(0.5), vec2(15.5, 9.5)) / vec2(32.0, 10.0);
		q.x += sag ? 0.5 : 0.0;
		vec3 c = textureLod(kapak_doku, q, 0.0).rgb;
		// göz yuvarlağının üstünde gerilen kapak: kirpik dibi ve kıvrım koyu, ortası açık
		float v = clamp((p.y - us) / max(ust - us, 0.02), 0.0, 1.0);
		float gl = p.y < us ? 0.85 : (0.72 + 0.37 * smoothstep(0.0, 0.45, v)) * (1.0 - 0.24 * smoothstep(0.62, 1.0, v));
		float kaz = 0.016 + 0.020 * abs(tk - 0.5);   // kirpik çizgisi: uzakta bir noktadan ince kalmaz (kesik kesik görünmez), genişledikçe solar
		float kal = max(kaz, 2.6 * y);
		float kir = (1.0 - smoothstep(kal * 0.45, kal, abs(p.y - us))) * smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.94, 1.0, t))
			* min(1.0, kapak_g * 3.0) * 0.85 * min(1.0, 1.35 * kaz / kal);
		s = vec4(mix(c * gl, vec3(0.0103, 0.006, 0.0044), kir), ic * max(ort, kir));
	}
	return s;
}
"""

static var _doku := {}            # ad → ImageTexture
static var _sira: Array = []
static var _bagli := false

var _zayif: WeakRef               # Yuz de bunu tutuyor (kirp): sıkı tutulsa kişi silinince yüzü ve rig'i bellekte kalır
var yuz:                          # Yuz (g_deri_yuz.gd): skel, rig, g.model, g._bas_k, ad
	get: return _zayif.get_ref() if _zayif else null
var g := 0.0                      # şimdiki kapanma
var goz: GozBak                   # null: bebeği seçilmeyen model, GOZBAK0
var _goz_dt := 0.0
var _goz_uzak := 99.0
var _malz: Array = []
var _ara := false
var _yaz := false
var _bas := Vector3.ZERO          # Head kemiğinin dinlenme yeri
var _yer := Transform3D()         # iskelet (dinlenme) → yüz
var _hd := Transform3D()          # Head küresel dinlenmesinin tersi
var _bek := 1.0                   # sıradaki kırpmaya
var _t := -1.0                    # kırpmanın içindeki süre (< 0: kırpmıyor)
var _son := 9.0                   # son kırpmadan beri
var _cift := false
var _huy := 1.0                   # kişinin sıklığı
var _yon := Vector3.ZERO
var _dondu := false               # hızlı dönüş oldu: durulunca kırpar
var _rng := RandomNumberGenerator.new()
var zorla := -1.0                 # denetim (tests/_cevre/yuz_pano): 0-1 sabit kapanma; < 0 kırpma
static var sayac := 0             # denetim: başlayan kırpma
var kez := 0                      # denetim: bu kişinin kırpması


static func var_mi(ad: String) -> bool:
	return ACIK and Veri.M.has(ad)


## Yüz gölgelendiricisine kapağı ekler: doku okunduktan hemen sonra (ten çarpanı, köşe rengi ve ışık kapağa da işler)
static func ekle(kod: String) -> String:
	if not ACIK:
		return kod
	kod = kod.replace("	vec4 albedo_tex = texture(texture_albedo, UV);\n", """	vec4 albedo_tex = texture(texture_albedo, UV);
	vec4 kapak_c = vec4(0.0);
	if (kapak_g > 0.0) {
		kapak_c = kapak_boya((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		albedo_tex.rgb = mix(albedo_tex.rgb, kapak_c.rgb, kapak_c.a);
	}
""")
	kod = kod.replace("		EMISSION = (emission.rgb * emission_tex) * emission_energy;\n", "		EMISSION = (emission.rgb * mix(emission_tex, kapak_c.rgb, kapak_c.a)) * emission_energy;\n")
	return GozBak.ekle(kod.replace("void fragment() {", BILDIR + "void fragment() {"))


## Yüzü sade (ağız kontrastsız) modelin gölgelendiricisi: BaseMaterial3D'nin g_deri.gd'de kurulan ayarlarının eşi + kapak
const SADE := """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_toon, specular_toon, shadows_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float specular = 0.2;
uniform float metallic = 0.0;
uniform float roughness = 0.9;
uniform float rim = 0.12;
uniform float rim_tint = 0.5;
uniform vec4 emission : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform sampler2D texture_emission : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool emission_uv2 = false;

void fragment() {
	vec4 albedo_tex = texture(texture_albedo, UV);
	albedo_tex *= COLOR;
	ALBEDO = albedo.rgb * albedo_tex.rgb;
	METALLIC = metallic;
	SPECULAR = specular;
	ROUGHNESS = roughness;
	RIM = rim;
	RIM_TINT = rim_tint;
	if (emission_energy > 0.0) {
		vec3 emission_tex = texture(texture_emission, emission_uv2 ? UV2 : UV).rgb;
		EMISSION = (emission.rgb * emission_tex) * emission_energy;
	}
}
"""


func kur(y) -> void:
	_zayif = weakref(y)
	var v: Array = Veri.M[y.ad]
	var hi: int = y.skel.find_bone("Head")
	var hr: Transform3D = y.skel.get_bone_global_rest(hi)
	_bas = hr.origin
	_hd = hr.affine_inverse()
	var olc := float(v[0]) * float(y.g.get("_bas_k") if y.g.get("_bas_k") != null else 1.0)
	# Model uzayı (+X ön, +Y yukarı, +Z kişinin sağı) → yüz (x = -Z, y = Y, z = X); başlangıç iki gözün ortası
	var es := _v3(v[1][0])
	var eg := _v3(v[2][0])
	var orta := (es + eg) * 0.5
	var b := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))       # sütunlar: X → z, Y → y, Z → -x
	var bk := olc / float(v[0])
	_yer = Transform3D(b.scaled(Vector3.ONE / olc), Vector3.ZERO) * Transform3D(Basis(), -(_bas + orta * bk))
	_rng.seed = hash(Evre.no(y.kisi))
	if GozBak.var_mi(y.ad):
		goz = GozBak.new()
		goz.kur(y.ad, _rng.seed)
	_huy = _rng.randf_range(0.85, 1.15)
	_bek = _rng.randf_range(0.3, ARALIK.y)


static func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Her kare (yüz kapısı açıkken). konusan: sözü sürüyor; satir: o anki satırın anahtarı (değişince ek kırpma)
func adim(dt: float, uzak: float) -> void:
	if goz:
		_goz_adim(dt, uzak)
	if zorla >= 0.0:
		_koy(zorla)
		return
	if str(yuz.rig.activity) in UYKU or yuz.rig.head.has_node("DeadEyes"):
		_t = -1.0
		_koy(1.0)               # uyuyan ve ölen kırpmaz: gözü kapalıdır
		return
	if uzak > UZAK:
		_t = -1.0
		_koy(0.0)
		return
	_son += dt
	_bek -= dt
	# Baş hızla dönünce göz kırpılır; dönüş ve göz sıçraması sürerken yeni kırpma başlamaz
	var yn: Vector3 = yuz.rig.head.global_basis.z
	if _yon == Vector3.ZERO:
		_yon = yn
	var fark := _yon.angle_to(yn)
	_yon = _yon.slerp(yn, clampf(dt * 5.0, 0.0, 1.0)) if fark > 0.001 and fark < 3.0 else yn
	if fark > DONUS:
		_dondu = true
	if fark > DURUL or (goz != null and goz.sicriyor()):
		_bek = maxf(_bek, 0.06)
	elif _dondu:
		_dondu = false
		iste(0.05)
	if _t < 0.0:
		if _bek > 0.0:
			_koy(0.0)
			return
		_t = 0.0
		sayac += 1
		kez += 1
		_son = 0.0
		_cift = not _cift and _rng.randf() < 0.12           # arada iki kez üst üste
		_bek = 0.30 if _cift else _rng.randf_range(ARALIK.x, ARALIK.y) * _huy
	var on := _t
	_t += dt
	if on < KAPAN and _t >= KAPAN:
		_t = minf(_t, KAPAN + DUR)
		_koy(1.0)               # yavaş karede de göz bir kare tam kapanır
	elif _t < KAPAN:
		_koy(smoothstep(0.0, 1.0, _t / KAPAN))
	elif _t < KAPAN + DUR:
		_koy(1.0)
	else:
		var a := (_t - KAPAN - DUR) / AC
		if a >= 1.0:
			_t = -1.0
			_koy(0.0)
		else:
			_koy(1.0 - (1.0 - (1.0 - a) * (1.0 - a)))


## Ek kırpma (satır başı, cümle sonu, baş dönüşü): son kırpmadan beri EN_SIK geçtiyse
func iste(gecikme := 0.0) -> void:
	if _t < 0.0 and _son > EN_SIK:
		_bek = minf(_bek, gecikme)


func sifirla() -> void:
	_t = -1.0
	_koy(0.0)
	if goz:
		_goz_birak()


## Bebek yakında her kare, çizimden hemen önce başın çizilen yerine göre döner (_yaz_simdi)
func _goz_adim(dt: float, uzak: float) -> void:
	if uzak > GozBak.UZAK or str(yuz.rig.activity) in UYKU:
		_goz_birak()
		return
	if not _ara:
		_bul()
	if _malz.is_empty():
		return
	_goz_dt += dt
	_goz_uzak = uzak
	_siraya()


func _goz_birak() -> void:
	_goz_dt = 0.0
	goz.birak()
	if goz.g == Vector2.ZERO:
		return
	goz.g = Vector2.ZERO
	for m: ShaderMaterial in _malz:
		m.set_shader_parameter("goz_ofs", Vector2.ZERO)


func _koy(yeni: float) -> void:
	if yeni <= 0.0 and g <= 0.0:
		return
	g = yeni
	if not _ara:
		_bul()
	if _malz.is_empty():
		return
	if g <= 0.0:
		for m: ShaderMaterial in _malz:
			m.set_shader_parameter("kapak_g", 0.0)
		return
	_siraya()


func _siraya() -> void:
	if DisplayServer.get_name() == "headless":
		_yaz_simdi()
		return
	# Kemikler kare sonunda yazılır (GDeri._tum, frame_pre_draw): yer çizimden hemen önce, ondan sonra okunur
	if not _bagli:
		_bagli = true
		RenderingServer.frame_pre_draw.connect(_tum)
	if not _yaz:
		_yaz = true
		_sira.append(self)


static func _tum() -> void:
	for k in _sira:
		k._yaz = false
		if k.yuz != null and k.yuz.var_mi and is_instance_valid(k.yuz.skel):
			k._yaz_simdi()
	_sira.clear()


func _yaz_simdi() -> void:
	var sk: Skeleton3D = yuz.skel
	var d := _yer * (sk.global_transform * sk.get_bone_global_pose(yuz._bas_i) * _hd).affine_inverse()
	var m := Projection(d)
	var gz := goz != null and _goz_dt > 0.0
	if gz:
		goz.adim(_goz_dt, yuz, d, _goz_uzak)
		_goz_dt = 0.0
	for x: ShaderMaterial in _malz:
		if gz:
			x.set_shader_parameter("goz_ofs", goz.ofs())
		x.set_shader_parameter("kapak_m", m)
		x.set_shader_parameter("kapak_g", g)


## Kişinin yüz malzemeleri (kişiye özel kopya: Yuz.uzak_kisi) ve göz ölçüleri
func _bul() -> void:
	_ara = true
	var v: Array = Veri.M[yuz.ad]
	var olc := float(v[0])
	var orta := (_v3(v[1][0]) + _v3(v[2][0])) * 0.5
	var pr: Array = []
	for i in 2:
		var d: Array = v[1 + i]
		var e := (_v3(d[0]) - orta) / olc
		var b: Array = d[1]
		pr.append(Projection(Vector4(-e.z, e.y, e.x, float(b[6]) if b.size() > 6 else 0.75), Vector4(b[0], b[1], b[2], b[3]),
			Vector4(b[4], b[5], d[2][0], d[2][1]), Vector4.ZERO))
	for n in yuz.g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count() if mi.mesh else 0:
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and m.shader and m.shader.code.contains("kapak_boya"):
				m.set_shader_parameter("kapak_sol", pr[0])
				m.set_shader_parameter("kapak_sag", pr[1])
				m.set_shader_parameter("kapak_doku", _renk(yuz.ad))
				if goz:
					goz.bagla(m, yuz.ad)
				_malz.append(m)


static func _renk(ad: String) -> ImageTexture:
	var t: ImageTexture = _doku.get(ad)
	if t == null:
		t = ImageTexture.create_from_image(Image.create_from_data(KW * 2, KH, false, Image.FORMAT_RGB8, Marshalls.base64_to_raw(Veri.M[ad][3])))
		_doku[ad] = t
	return t
