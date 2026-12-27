extends RefCounted
## BAKAN GÖZ (ortak parça): model değişmeden göz bebeği baktığı yere döner. Sıra hep budur: önce göz, sonra baş, sonra gövde, en son ayak.
## Kurulumsuzdur: yüzü olan herkeste kendi çalışır (goz_kirpma.gd kurar). Bakış yeri sırayla: GozBak.bak(kisi, yer, sn) ile verilen,
## Rig.bak_yer (Donus.bak_yaz, dinle.gd, sohbet.gd), oyuncu (Rig'in bakışı); yoksa göz önüne bakar ve arada küçük sıçrar. GOZBAK0=1: kapalı
##
## Bebek, göz açıklığının önden resmi (goz_bak_veri.gd: tools/yuz/goz_bak.py) içinde kaydırılır: bebek katı kayar, iki yanındaki ak gerilip
## daralır, kapağın çizgisi yerinde kalır. Kapak onun üstüne kapanır.

const Veri := preload("res://scripts/npc/goz_bak_veri.gd")
static var ACIK := not OS.has_environment("GOZBAK0") and not OS.has_environment("KIRPMA0")

const UZAK := 7.0                    # m: ötesinde bebek seçilmez, hesap yok
const YUVAR := 0.165                 # göz yuvarlağının yarıçapı (iki göz arası = 1; insanda 0,19)
const YAN_EN := 0.52                 # rad: göz yana en çok bu kadar (gerisi başın işi)
const UST_EN := 0.05                 # dikeyde az: kapak çizgisi yerinde kaldığından çok inen bebek onu kalınlaştırıyor
const ALT_EN := 0.05
const SICRA := 26.0                  # rad/sn: gözün sıçrama hızı (20° ≈ 14 ms + yavaşlama)
const YAPIS := 0.05                  # rad: bundan küçük fark sıçramasız izlenir
const KUCUK := Vector2(0.03, 0.09)   # rad: tek noktaya bakarken küçük sıçramalar (iki göz, ağız arasında gezinme)
const KUCUK_SN := Vector2(0.45, 1.7)
const BOS := Vector2(0.10, 0.30)     # rad: bakacak yer yokken
const BOS_SN := Vector2(0.9, 3.2)
const META := &"goz_bak"             # [yer, kalan sn]

const BILDIR := """uniform vec2 goz_ofs = vec2(0.0);           // göz bebeğinin kayması (iki göz arası = 1); 0: resim olduğu gibi (goz_bak.gd)
uniform vec4 goz_beb_sol;                    // bebeğin yeri u, v ve yarıçapı (0: önü saçla kapalı, oynamaz)
uniform vec4 goz_beb_sag;
uniform sampler2D goz_doku : source_color, filter_linear, repeat_disable;
vec2 goz_egri(mat4 g, float t) {             // göz açıklığının üst ve alt kenarı
	float k = pow(max(4.0 * t * (1.0 - t), 1e-5), g[0].w);
	float kv = mix(g[1].y, g[1].w, t);
	return vec2(kv + g[2].x * k, kv - g[2].y * k);
}
vec4 goz_boya(vec3 w) {
	vec3 p = (kapak_m * vec4(w, 1.0)).xyz;
	bool sag = p.x > 0.0;
	mat4 g = sag ? kapak_sag : kapak_sol;
	vec4 b = sag ? goz_beb_sag : goz_beb_sol;
	p -= g[0].xyz;
	float gen = g[1].z - g[1].x;
	float t = (p.x - g[1].x) / gen;
	if (b.z <= 0.0 || t <= 0.0 || t >= 1.0 || p.z < g[2].z - 0.10 || p.z > g[2].w + 0.06) {
		return vec4(0.0);
	}
	vec2 kn = goz_egri(g, t);
	float y = max(0.007, 0.6 * fwidth(p.y));
	float ic = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.95, 1.0, t)) * (1.0 - smoothstep(kn.x - 0.018 - y, kn.x - 0.018 + y, p.y))
		* smoothstep(kn.y + 0.018 - y, kn.y + 0.018 + y, p.y);
	if (ic <= 0.0) {
		return vec4(0.0);
	}
	float r = b.z * 1.12;
	bool so = p.x < b.x + goz_ofs.x;
	float e = b.x + (so ? -r : r);                                   // bebeğin bu yandaki kenarı ve gözün bu yandaki köşesi
	float ks = so ? g[1].x + 0.012 : g[1].z - 0.012;
	float yon = so ? 1.0 : -1.0;
	float u = p.x - goz_ofs.x;
	if ((e + goz_ofs.x - p.x) * yon > 0.0) {                         // bebeğin dışı: ak gerilir ya da daralır
		float yeni = max((e + goz_ofs.x - ks) * yon, 0.012);
		float eski = max((e - ks) * yon, 0.02);
		u = ks + yon * clamp((p.x - ks) * yon / yeni, 0.0, 1.0) * eski;
	}
	vec2 k2 = goz_egri(g, clamp((u - g[1].x) / gen, 0.0, 1.0));
	float pay = min(0.018, (k2.x - k2.y) * 0.3);
	float v = clamp(p.y - goz_ofs.y, k2.y + pay, k2.x - pay);
	vec4 a = vec4(g[1].x - 0.08, min(g[1].y, g[1].w) - g[2].y - 0.08, g[1].z + 0.08, max(g[1].y, g[1].w) + g[2].x + 0.08);
	vec2 q = clamp(vec2((u - a.x) / (a.z - a.x) * 64.0, (a.w - v) / (a.w - a.y) * 40.0), vec2(0.5), vec2(63.5, 39.5)) / vec2(128.0, 40.0);
	q.x += sag ? 0.5 : 0.0;
	return vec4(textureLod(goz_doku, q, 0.0).rgb, ic);
}
"""

static var _doku := {}               # ad → ImageTexture

var g := Vector2.ZERO                # gözün başa göre açısı (rad): x ekranda sağa, y yukarı
var _var := false
var _bos := Vector2.ZERO
var _bos_t := 0.0
var _hedefli := false
var _sicrar := false
var _rng := RandomNumberGenerator.new()
var zorla := Vector2.INF             # denetim: sabit açı (sınırlar içinde)


static func var_mi(ad: String) -> bool:
	return ACIK and Veri.M.has(ad)


## goz_kirpma.gd'nin kapak kodu eklendikten SONRA çağrılır (kapak_m, kapak_sol, kapak_sag onundur)
static func ekle(kod: String) -> String:
	if not ACIK or not kod.contains("	vec4 kapak_c = vec4(0.0);\n"):
		return kod
	kod = kod.replace("	vec4 kapak_c = vec4(0.0);\n", """	vec4 goz_c = vec4(0.0);
	if (goz_ofs.x != 0.0 || goz_ofs.y != 0.0) {
		goz_c = goz_boya((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		albedo_tex.rgb = mix(albedo_tex.rgb, goz_c.rgb, goz_c.a);
	}
	vec4 kapak_c = vec4(0.0);
""")
	kod = kod.replace("mix(emission_tex, kapak_c.rgb, kapak_c.a)", "mix(mix(emission_tex, goz_c.rgb, goz_c.a), kapak_c.rgb, kapak_c.a)")
	return kod.replace("void fragment() {", BILDIR + "void fragment() {")


## Bir süre buraya bak (dünya noktası): baş ve gövde arkadan gelir
static func bak(kisi: Node, yer: Vector3, sn := 0.5) -> void:
	kisi.set_meta(META, [yer, sn])


func kur(ad: String, tohum: int) -> void:
	_var = var_mi(ad)
	_rng.seed = tohum


func bagla(m: ShaderMaterial, ad: String) -> void:
	if not _var:
		return
	var v: Array = Veri.M[ad]
	m.set_shader_parameter("goz_beb_sol", Vector4(v[0][0], v[0][1], v[0][2], 0.0))
	m.set_shader_parameter("goz_beb_sag", Vector4(v[1][0], v[1][1], v[1][2], 0.0))
	m.set_shader_parameter("goz_doku", _resim(ad))


static func _resim(ad: String) -> ImageTexture:
	if not _doku.has(ad):
		var im := Image.new()
		im.load_webp_from_buffer(Marshalls.base64_to_raw(Veri.M[ad][2]))
		_doku[ad] = ImageTexture.create_from_image(im)
	return _doku[ad]


## Her kare. yuz: Yuz; dun: dünya → yüz (x ekranda sağdaki göze, y yukarı, z öne). true: bebek yerinden oynuyor
func adim(dt: float, yuz, dun: Transform3D, uzak: float) -> bool:
	if not _var or uzak > UZAK:
		g = Vector2.ZERO
		return false
	if zorla != Vector2.INF:
		g = Vector2(clampf(zorla.x, -YAN_EN, YAN_EN), clampf(zorla.y, -ALT_EN, UST_EN))      # oyunun sınırı denetimde de geçer
		return true
	var h := Vector2.ZERO
	var yer := _yer(yuz, dt)
	var var_h := yer != Vector3.INF
	if var_h:
		var p := dun * yer
		if p.z > 0.2 or absf(p.x) > 0.2:
			h = Vector2(atan2(p.x, maxf(p.z, 0.0)), atan2(p.y, Vector2(p.x, p.z).length()))
	var_h = var_h or yuz.kisi.get("talking") == true      # konuşma kartındaki eş: karşısına bakar
	if var_h != _hedefli:
		_hedefli = var_h
		_bos_t = 0.0
	_bos_t -= dt
	if _bos_t <= 0.0:
		var ar := KUCUK_SN if var_h else BOS_SN
		var en := KUCUK if var_h else BOS
		_bos_t = _rng.randf_range(ar.x, ar.y)
		_bos = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(en.x, en.y) * Vector2(1.0, 0.45)
		if not var_h and _rng.randf() < 0.4:
			_bos = Vector2.ZERO
	h += _bos
	h = Vector2(clampf(h.x, -YAN_EN, YAN_EN), clampf(h.y, -ALT_EN, UST_EN))
	var fark := h - g
	if fark.length() > YAPIS:
		_sicrar = true
	if _sicrar:
		g += fark.limit_length(maxf(SICRA * minf(1.0, 0.25 + fark.length() * 3.0) * dt, 0.0))
		if (h - g).length() < 0.01:
			_sicrar = false
	else:
		g += fark * (1.0 - exp(-30.0 * dt))
	return true


## Göz büyükçe bir bakış değişikliğinin içinde (kırpma bunu bekler)
func sicriyor() -> bool:
	return _sicrar


## Göz artık sürülmüyor (uzakta, uykuda): yarım kalan sıçrama kırpmayı bekletmesin
func birak() -> void:
	_sicrar = false


## Kayma (iki göz arası = 1)
func ofs() -> Vector2:
	return Vector2(sin(g.x), sin(g.y)) * YUVAR if g != Vector2.ZERO else Vector2.ZERO


func _yer(yuz, dt: float) -> Vector3:
	var k: Node3D = yuz.kisi
	if k.has_meta(META):
		var m: Array = k.get_meta(META)
		m[1] = float(m[1]) - dt
		if float(m[1]) > 0.0:
			return m[0]
		k.remove_meta(META)
	var r = yuz.rig
	if r.stare_t > 0.0 and r.bak_yer != Vector3.INF:
		return r.bak_yer
	var ko: bool = k.get("talking") == true
	var lt = k.get("look_target")
	if ko and is_instance_valid(lt) and (lt as Node3D).is_inside_tree():
		var lr = lt.get("rig")
		return (lr.head as Node3D).global_position + Vector3(0, 0.1, 0) if lr != null and lr.get("head") is Node3D else (lt as Node3D).global_position + Vector3(0, 1.5, 0) * float(lt.is_in_group("player"))
	if (r.stare_t > 0.0 or r._glance_on or ko) and is_instance_valid(r._player_ref) and r._player_ref.is_inside_tree():
		var c = r._player_ref.get("camera")
		if c is Node3D and (c as Node3D).global_position.distance_squared_to(k.global_position) < 30.0:
			return (c as Node3D).global_position
	return Vector3.INF
