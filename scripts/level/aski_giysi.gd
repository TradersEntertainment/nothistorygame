extends Node3D
## Askılıkta duran giysi (kaftan, palto, üniforma): iki ayaklı dikme, kol sırığı ve üstünde dökümlü kumaş; çarpışması hazır.
## Kurulum: AskiGiysi.kur(host, yer, ayar): yer zemindeki nokta, ön yüzü +z. Renkler ve kesim ayardan. Ayarlar: VARSAYILAN.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const VARSAYILAN := {
	"yaw": 0.0,                                # radyan
	"renk": Color(0.56, 0.05, 0.055),          # kumaş (doğrusal renk: ekranda daha açık görünür)
	"sus": Color(0.68, 0.42, 0.13),            # yaka, ön ve etek şeridi
	"boy": 1.52, "etek": 0.36, "kol": 0.86, "agiz": 0.1,      # kesim: boy, etek eni, kol boyu, kol ağzı (m)
	"aski": 1.86,                              # yakanın yüksekliği (m)
	"agac": Color("5a3a22"),
	"kati": true,
}

static var _mal: ShaderMaterial

## Dimi dokuma, iplik oynaması, kenarda hafif hav; içi (arka yüz) karanlık
const KUMAS := """shader_type spatial;
render_mode cull_disabled;
varying vec3 op; varying vec3 on;
float h3(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float g3(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(i), h3(i + vec2(1, 0)), f.x), mix(h3(i + vec2(0, 1)), h3(i + vec2(1, 1)), f.x), f.y); }
void vertex() { op = VERTEX; on = NORMAL; }
void fragment() {
	vec2 q = abs(on.x) > abs(on.z) ? op.zy : op.xy;
	float uz = clamp(1.0 - length(fwidth(q)) * 260.0, 0.0, 1.0);      // uzakta iplik titremesin
	float dimi = sin((q.x + q.y) * 1500.0) * 0.5 + 0.5;
	float ip = g3(q * vec2(420.0, 60.0)) * 0.5 + g3(q * vec2(60.0, 420.0)) * 0.5;
	float leke = g3(q * 9.0) * 0.6 + g3(q * 23.0) * 0.4;
	vec3 c = pow(COLOR.rgb, vec3(1.22));      // sRGB çevrimi bu çizicide fazla: renkler kararıyor
	c *= mix(1.0, 0.80 + 0.26 * dimi, uz) * (0.84 + 0.30 * ip) * (0.90 + 0.18 * leke);
	float ken = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	c = mix(c, c * 1.5 + 0.02, ken * 0.55);
	if (!FRONT_FACING) c *= 0.35;
	ALBEDO = c; ROUGHNESS = 0.96; SPECULAR = 0.16;
}
"""


static func kur(host: Node, yer: Vector3, a := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/aski_giysi.gd") as GDScript).new()
	var ayar := VARSAYILAN.merged(a, true)
	n.name = "AskiGiysi"
	n.position = yer
	n.rotation.y = ayar["yaw"]
	host.add_child(n)
	var h: float = ayar["aski"]
	Mutfak.direkler(n, [[Vector3(-0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0, -0.05, 0.34), Vector3(0, 1.0, 0.0), 0.026],
		[Vector3(0, 0.96, 0), Vector3(0, h + 0.07, 0), 0.028], [Vector3(-0.36, h - 0.08, 0), Vector3(0.36, h - 0.07, 0), 0.02]], ayar["agac"], 17)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ag(st, {"yer": Vector3(0, h, 0), "yaw": 0.0, "renk": ayar["renk"], "sus": ayar["sus"], "boy": ayar["boy"],
		"etek": ayar["etek"], "kol": ayar["kol"], "agiz": ayar["agiz"], "faz": 1.3})
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Giysi"
	mi.mesh = st.commit()
	mi.material_override = kumas()
	n.add_child(mi)
	if ayar["kati"]:
		Mutfak.kati(n, Vector3(0.8, h - 0.06, 0.5), Vector3(0, h * 0.5, 0))
	return n


## Giysi kumaşı (paylaşılan tek malzeme; renk köşeden gelir)
static func kumas() -> ShaderMaterial:
	if _mal == null:
		_mal = ShaderMaterial.new()
		_mal.shader = Shader.new()
		_mal.shader.code = KUMAS
	return _mal


## Omuzdan inen, eteğe doğru kıvrımı artan gövde ve iki kol; dış yüzler dışa sarılı. Çağıran st.generate_normals() der.
## g: yer (yaka), yaw, renk, sus, boy, etek, kol, agiz, faz; istenirse kusak ve cizgi (renk), on: false (önü şeritsiz)
static func ag(st: SurfaceTool, g: Dictionary) -> void:
	var renk: Color = g.renk
	var sus: Color = g.get("sus", renk.darkened(0.35))
	var faz: float = g.get("faz", 0.0)
	var xf := Transform3D(Basis(Vector3.UP, g.yaw), g.yer)
	const N := 48
	const M := 32
	for i in M:
		for j in N:
			for r: Array in _iki_ucgen(i, j):
				# Renk yüzün ortasından: şerit ve kuşak kenarı keskin
				var t := pow((float(i) + 0.5) / M, 1.25)
				var a := TAU * (float(j) + 0.5) / N
				var c := renk
				if t > 0.965 or t < 0.05 or (absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.10 and g.get("on", true)):      # +z ön
					c = sus
				if g.has("kusak") and t > 0.40 and t < 0.49:
					c = g.kusak
				if g.has("cizgi") and int(floor(a / TAU * 20.0)) % 4 == 0:
					c = g.cizgi
				t = pow(float(r[0]) / M, 1.25)
				a = TAU * float(r[1]) / N
				st.set_color(c.darkened(0.42 * smoothstep(0.3, 1.0, t) * (0.5 - 0.5 * sin(a * 7.0 + faz))))      # kıvrım dibi
				st.add_vertex(xf * govde(g, t, a))
	const K := 12
	for sx: float in [-1.0, 1.0]:
		for i in K:
			for j in K:
				for r: Array in _iki_ucgen(i, j):
					var t := float(r[0]) / K
					var a := TAU * float(r[1]) / K
					var bas := smoothstep(0.0, 0.16, t)      # omuzda dikişe daralır: kol ağzı açık boru gibi durmasın
					var rr := lerpf(0.052, float(g.get("agiz", 0.062)), t) * (1.0 + 0.10 * sin(t * 17.0 + a * 2.0 + faz)) * lerpf(0.10, 1.0, sqrt(bas))
					var orta := Vector3(sx * lerpf(0.150, 0.190 + 0.045 * sin(t * 1.6), sqrt(bas)), -0.062 - t * float(g.get("kol", 0.56)), 0.012 * sin(t * 4.0 + faz) + 0.03 * t)
					st.set_color(sus if i >= K - 1 else renk.darkened(0.10 + 0.12 * t))
					st.add_vertex(xf * (orta + Vector3(cos(a) * rr * 0.9, sin(a) * rr * 0.25 * (1.0 - t), sin(a) * rr)))


static func _iki_ucgen(i: int, j: int) -> Array:
	return [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]


## Gövdenin yüzeyi: t yakadan eteğe 0..1, a çevre açısı (PI/2 ön); düğme, yaka gibi ekler de buradan yer alır
static func govde(g: Dictionary, t: float, a: float) -> Vector3:
	var faz: float = g.get("faz", 0.0)
	var kusak := g.has("kusak")
	var om := smoothstep(0.0, 0.10, t)
	var bel := smoothstep(0.12, 0.40, t)
	var alt := smoothstep(0.42, 1.0, t)
	var en := lerpf(lerpf(lerpf(0.055, 0.205, om), 0.165 if kusak else 0.19, bel), float(g.get("etek", 0.25)), alt)
	var de := lerpf(lerpf(lerpf(0.05, 0.085, om), 0.075 if kusak else 0.10, bel), 0.13, alt)
	var f := 1.0 + smoothstep(0.30, 1.0, t) * (0.13 * sin(a * 7.0 + faz) + 0.07 * sin(a * 11.0 + faz * 2.3 + t * 3.0)) + 0.02 * sin(a * 4.0 + t * 14.0 + faz)
	var y := -t * float(g.get("boy", 1.05)) - absf(cos(a)) * 0.045 * om * (1.0 - smoothstep(0.1, 0.3, t))
	return Vector3(cos(a) * en * f, y, sin(a) * de * f)
