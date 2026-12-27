extends Node3D
## Uzaktan görünen anıtlar. Ayasofya: minaresiz gerçek model (ayasofya2), kendi hava perspektifiyle; güneşi alır, gölgeli
## yüzü koyu kalır. (Eskiden düz kutu ve toplardı; motorun üstel pusu 400 m ötede hepsini tek renge indirdiği için ufukta
## kartondan kesilmiş gibi duruyordu.) Kilise: ortak uzak kilise kütlesi (pembe kutu + silindir + top yerine).

const MODEL := "ayasofya2"
const EKSEN := Vector3(-0.0595, 0.0, -0.001)      # kubbenin ortası (model birimi; kutunun ortasında değil)
const ENI := 82.0                                 # s = 1'de modelin boyu (m): kasnak yarıçapı 17 m, kubbe tepesi 51 m

const GOLGE := """
shader_type spatial;
render_mode fog_disabled, shadows_disabled, specular_disabled;
// Hava perspektifi: motorun pusu kapalı. Taban çevresindeki araziyle aynı pusa gömülür, kubbe pusun üstünde kalır; güneş ve
// gölge pusun altından okunur.
uniform sampler2D doku : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 ton : source_color = vec4(1.0);
uniform vec3 pus : source_color = vec3(0.7, 0.72, 0.76);
uniform float pus_guc = 1.0;
uniform float yog = 0.0;
uniform float ust_pus = 0.6;
uniform float taban = 0.0;
uniform float boy = 50.0;
varying float f;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	f = 1.0 - exp(-yog * distance(w, CAMERA_POSITION_WORLD));
	f = min(f, mix(0.97, ust_pus, smoothstep(0.0, 0.55, (w.y - taban) / boy)));
}
void fragment() {
	ALBEDO = texture(doku, UV).rgb * ton.rgb * (1.0 - f);
	EMISSION = pus * pus_guc * f;
	ROUGHNESS = 1.0;
}
"""
static var _golge: Shader = null

var _mat: Array[ShaderMaterial] = []
var _t := 0.0


static func _malzeme(doku: Texture2D, ton: Color, taban: float, boy: float) -> ShaderMaterial:
	if _golge == null:
		_golge = Shader.new()
		_golge.code = GOLGE
	var m := ShaderMaterial.new()
	m.shader = _golge
	if doku != null:
		m.set_shader_parameter("doku", doku)
	m.set_shader_parameter("ton", ton)
	m.set_shader_parameter("taban", taban)
	m.set_shader_parameter("boy", boy)
	return m


## p: yapının tabanı (parent'ın yerelinde), s: ölçek (1 = gerçek boy), yaw: derece. Uzun ekseni z. Model yoksa null döner.
static func ayasofya(parent: Node3D, p: Vector3, s := 1.0, cross := true, yaw := 0.0) -> Node3D:
	if not GModel.acik() or not GModel.var_mi(MODEL):
		return null
	var kok: Node3D = load("res://scripts/level/uzak_anit.gd").new()
	kok.name = "UzakAyasofya"
	kok.position = p
	parent.add_child(kok)
	var b := Basis(Vector3.UP, GModel.on_aci("+x") + deg_to_rad(yaw))
	var g := GModel.kur(kok, MODEL, {"uyum": "olcek", "olcek": ENI * s, "on": "+x", "yaw": yaw, "ofs": -(b * EKSEN) * ENI * s, "gomme": 0.6 * s}, 1)
	if g == null:
		kok.queue_free()
		return null
	var ty := kok.global_position.y if kok.is_inside_tree() else p.y
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var bm := mi.get_active_material(i) as BaseMaterial3D
			var m := _malzeme(bm.albedo_texture if bm else null, bm.albedo_color if bm else Color("a08878"), ty, 50.0 * s)
			mi.set_surface_override_material(i, m)
			kok._mat.append(m)
	if cross:      # kubbenin tepesinde ince altın haç (29 Mayıs öğlenine kadar)
		var alt := _malzeme(null, Color("d0a848"), ty, 50.0 * s)
		kok._mat.append(alt)
		for h: Array in [[0.2, 5.0, Vector3(0, 57.4, 0), 0.0], [0.17, 3.0, Vector3(0, 58.3, 0), PI * 0.5]]:
			var c := CylinderMesh.new()
			c.top_radius = float(h[0]) * s
			c.bottom_radius = float(h[0]) * s
			c.height = float(h[1]) * s
			c.radial_segments = 6
			c.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = c
			mi.material_override = alt
			mi.position = (h[2] as Vector3) * s
			mi.rotation.z = float(h[3])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_walk", true)
			mi.set_meta("no_bake", true)
			kok.add_child(mi)
	return kok


func _ready() -> void:
	_uydur()


func _process(dt: float) -> void:
	_t += dt
	if _t > 0.4:
		_t = 0.0
		_uydur()


## Pusun rengi ve yoğunluğu ortamdan okunur (hava, saat ve gece değişse de yapı arkasındaki araziyle aynı pusta kalır)
func _uydur() -> void:
	if not is_inside_tree():
		return
	var kam := get_viewport().get_camera_3d()
	var env: Environment = kam.environment if kam != null and kam.environment != null else get_world_3d().environment
	for m in _mat:
		m.set_shader_parameter("taban", global_position.y)
		if env == null or not env.fog_enabled:
			m.set_shader_parameter("yog", 0.0)
			continue
		m.set_shader_parameter("yog", env.fog_density)
		m.set_shader_parameter("pus", env.fog_light_color)
		m.set_shader_parameter("pus_guc", env.fog_light_energy)


# ---------------------------------------------------------------- uzak kilise

const TUGLA := [Color("94695a"), Color("8a6252"), Color("9c7462"), Color("84604f")]
const TAS := Color("a89c86")
const KURSUN := Color("707a82")
const KARA := Color("2a2422")


## Kapalı haç planlı küçük kilise: tuğla gövde, taş kuşak, haç kollarında kiremit beşik çatı, köşelerde alçak dam, pencereli
## kasnak, kurşun kubbe, −z ucunda apsis, +z ucunda narteks ve kemerli kapı. r: kasnak ölçüsü (gövde ~1,9 r × 2,6 r).
## Hepsi d'nin birleşik ağına girer (kilise başına üç ayrı düğüm yerine).
static func kilise(d: Dressing, p: Vector3, r: float, yaw := 0.0, kati := true) -> void:
	d.at(p, yaw)
	var h := absi(hash(Vector2i(int(p.x * 3.0), int(p.z * 3.0))))
	var c: Color = TUGLA[h % TUGLA.size()]
	var kir := Color("a8604a") if h % 3 else Color("9c5a44")      # kiremit (Props.cati_mu aralığında: gerçek kiremit dokusu)
	var k := r * 1.0
	var gom := 1.6                                                 # temel yere girer
	# köşe hacimleri (alçak) ve damı
	d.box(Vector3(1.9 * k, 1.02 * k + gom, 1.72 * k), Vector3(0, 0.51 * k - gom * 0.5, 0), c)
	d.box(Vector3(1.98 * k, 0.07 * k, 1.8 * k), Vector3(0, 1.05 * k, 0), kir.darkened(0.12))
	for y: float in [0.34, 0.7]:
		d.box(Vector3(1.94 * k, 0.08 * k, 1.76 * k), Vector3(0, y * k, 0), TAS.darkened(0.12))
	# haç kolları: yüksek, beşik çatılı
	d.box(Vector3(0.86 * k, 1.42 * k + gom, 1.8 * k), Vector3(0, 0.71 * k - gom * 0.5, 0), c.lightened(0.04))
	d.box(Vector3(1.98 * k, 1.42 * k + gom, 0.86 * k), Vector3(0, 0.71 * k - gom * 0.5, 0), c.lightened(0.04))
	d.prism(Vector3(1.0 * k, 0.36 * k, 1.92 * k), Vector3(0, 1.6 * k, 0), kir)
	d.prism(Vector3(1.0 * k, 0.36 * k, 2.1 * k), Vector3(0, 1.6 * k, 0), kir, Vector3(0, 90, 0))
	# kol alınlıklarında üçlü kemerli pencere
	for s: float in [-1.0, 1.0]:
		for q in 3:
			var w := 0.13 * k
			var hh := (0.42 if q == 1 else 0.32) * k
			var z := (q - 1) * 0.22 * k
			d.box(Vector3(0.04, hh, w), Vector3(s * 0.99 * k, 1.0 * k, z), KARA)
			d.cyl(w * 0.5, 0.04, Vector3(s * 0.99 * k, 1.0 * k + hh * 0.5, z), KARA, Vector3(0, 0, 90), 10)
		for z: float in [-0.64, 0.64]:
			d.box(Vector3(0.04, 0.26 * k, 0.12 * k), Vector3(s * 0.955 * k, 0.55 * k, z * k), KARA)
	# kasnak, sekiz pencere, silme, kubbe
	d.cyl(0.52 * k, 0.62 * k, Vector3(0, 1.82 * k, 0), c.lightened(0.05), Vector3.ZERO, 16)
	d.cyl(0.565 * k, 0.07 * k, Vector3(0, 2.15 * k, 0), TAS, Vector3.ZERO, 16)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		d.box(Vector3(0.13 * k, 0.3 * k, 0.06 * k), Vector3(sin(a) * 0.505 * k, 1.92 * k, cos(a) * 0.505 * k), KARA, Vector3(0, rad_to_deg(a), 0))
	d.ball(0.55 * k, Vector3(0, 2.17 * k, 0), KURSUN.darkened(0.1 * float(h % 2)), Vector3(1, 0.74, 1), 16)
	d.cyl(0.02 * k, 0.4 * k, Vector3(0, 2.76 * k, 0), Color("b8963f"), Vector3.ZERO, 6)
	d.cyl(0.018 * k, 0.22 * k, Vector3(0, 2.83 * k, 0), Color("b8963f"), Vector3(0, 0, 90), 6)
	# apsis (−z) ve yarım kubbemsi damı
	d.cyl(0.4 * k, 1.0 * k + gom, Vector3(0, 0.5 * k - gom * 0.5, -0.86 * k), c, Vector3.ZERO, 14)
	d.ball(0.42 * k, Vector3(0, 1.0 * k, -0.86 * k), kir.darkened(0.08), Vector3(1, 0.5, 1), 14)
	for x: float in [-0.2, 0.0, 0.2]:
		d.box(Vector3(0.1 * k, 0.3 * k, 0.05), Vector3(x * k, 0.62 * k, -0.86 * k - sqrt(0.16 - x * x) * k), KARA, Vector3(0, rad_to_deg(asin(x / 0.4)), 0))
	# narteks (+z): alçak ön bölüm, tek eğimli dam, kemerli kapı
	d.box(Vector3(1.9 * k, 0.74 * k + gom, 0.46 * k), Vector3(0, 0.37 * k - gom * 0.5, 1.06 * k), c.darkened(0.05))
	d.box(Vector3(2.0 * k, 0.06 * k, 0.6 * k), Vector3(0, 0.82 * k, 1.08 * k), kir, Vector3(17, 0, 0))
	d.box(Vector3(0.34 * k, 0.46 * k, 0.06), Vector3(0, 0.23 * k, 1.29 * k), KARA)
	d.cyl(0.17 * k, 0.06, Vector3(0, 0.46 * k, 1.29 * k), KARA, Vector3(90, 0, 0), 12)
	for s: float in [-1.0, 1.0]:
		d.box(Vector3(0.12 * k, 0.24 * k, 0.05), Vector3(s * 0.55 * k, 0.44 * k, 1.29 * k), KARA)
	if kati:
		d.solid(Vector3(1.98 * k, 1.6 * k, 2.6 * k), Vector3(0, 0.8 * k, 0.1 * k))
		d.solid(Vector3(0.8 * k, 1.0 * k, 0.8 * k), Vector3(0, 2.0 * k, 0))
