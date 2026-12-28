class_name OtagDisi
extends Node3D
## Otağın kapısından görünen ordugâh (OtagHall, giriş +Z): düz, parlayan levhanın yerine oyunun kendi çadırları, tuğları,
## toprağı ve ufku. Işığı yalnız kendi katmanını (KATMAN) aydınlatır; otağın içi aynı kalır.
## Dışarı çıkılabilir: otağın dış bezi, yanlarda ve arkada toprak; dışarıdaki oyuncunun eli güneş alır (KATMAN).
## GDERI_OTAGDISI0=1: eski levha.
const KATMAN := 1 << 15
const ACI := Vector3(-42, 150, 0)      # güneş (gündüz ordugâhıyla aynı)
const YUKSEKLIK := 42.0 * PI / 180.0
const GUNES := 1.15
const DOLGU := 0.3
const GOK_UFUK := Color(0.60, 0.72, 0.80)
const GOK_TEPE := Color(0.10, 0.27, 0.56)
const Z0 := 9.15               # eşik: iç zeminin bittiği yer
const YAN_YER := [[Vector2(105, 110), Vector2(62.4, -45.85)], [Vector2(105, 110), Vector2(-62.4, -45.85)], [Vector2(20, 92), Vector2(0, -55.9)]]      # [boy, orta (x, z)]
const DIS_BEZ := {"r": 9.09, "kapi": 0.205, "ust": 5.0, "tepe": 9.06, "tepe_r": 0.68, "duvar": "otag_kumas", "cati": "otag_tavan",
	"ton": Color(0.92, 0.82, 0.8)}
const IsikKatman := preload("res://scripts/level/isik_katman.gd")
## [x, z, yarıçap, renk, bant]: yolun iki yanında sıralar; öndekiler kapı açıklığını kapatmaz
const CADIR := [
	[-6.2, 21.0, 1.9, 0, 0], [6.6, 23.0, 1.9, 1, 1], [-7.6, 29.5, 2.0, 2, 2], [6.0, 32.0, 1.8, 0, 3],
	[-5.4, 38.5, 1.8, 1, 0], [8.8, 40.5, 2.1, 2, 1], [-11.5, 36.0, 2.1, 0, 1], [13.0, 31.0, 2.0, 1, 2],
	[-4.6, 49.0, 1.8, 2, 3], [4.8, 50.5, 1.9, 0, 0], [-14.0, 24.0, 2.0, 1, 3], [14.5, 21.0, 1.9, 2, 0],
	[-12.5, 50.0, 2.1, 0, 2], [12.0, 53.0, 2.0, 1, 3], [0.8, 61.0, 2.1, 1, 1], [-8.0, 60.0, 1.9, 2, 0], [9.5, 63.0, 1.9, 0, 2],
	[-19.0, 41.0, 2.8, 1, 0], [18.5, 44.0, 2.8, 0, 1]]
## Yanlarda ve arkada ordugâhın devamı: otağ boş kırın ortasında duruyordu. Yalnız oyuncu dışarıdayken görünür (içeriden görülmez)
const CADIR_CEVRE := [
	[-33.5, 14.0, 2.0, 1, 1], [-38.0, 24.0, 2.1, 0, 3], [-34.5, 35.0, 1.9, 2, 0], [-43.5, 9.0, 2.0, 0, 2], [-36.0, 1.5, 1.9, 2, 1], [-47.0, 31.0, 2.8, 1, 0],
	[-28.0, -8.0, 2.1, 1, 3], [-41.0, -11.0, 2.0, 0, 0], [-23.0, -21.0, 1.9, 2, 2], [-34.0, -27.0, 2.8, 0, 1], [-11.0, -27.0, 2.0, 1, 1], [-3.0, -34.0, 2.1, 0, 3],
	[33.0, 16.5, 1.9, 0, 0], [37.5, 26.0, 2.0, 2, 2], [34.0, 37.5, 2.1, 1, 3], [44.0, 12.0, 2.1, 1, 1], [35.0, 3.0, 2.0, 0, 0], [46.5, 33.0, 2.8, 2, 1],
	[29.0, -6.5, 1.9, 2, 3], [40.5, -9.0, 2.1, 1, 2], [24.0, -19.0, 2.0, 0, 1], [35.0, -25.5, 2.8, 1, 0], [10.5, -25.5, 1.9, 2, 0], [18.5, -36.0, 2.0, 1, 2]]
const NOBETCI := [[Vector3(-3.3, 0.0, 10.15), Color("b3262d")], [Vector3(3.3, 0.0, 10.15), Color("2f5fa8")]]      # kapının dışında iki yeniçeri
const DOSEME := Vector2(9.95, 9.2)      # otağın kare iç döşemesinin dışarı taşan köşeleri toprakla örtülür (dışarıdan siyah levhaydı): [yarı en, bezin dışı]
const RENK := [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8")]
const BANT := [Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a"), Color("c98a3a")]


## Saat yürüyorsa (acikdunya/gun_akisi.gd) kapıdan görünen gök, güneş ve gölgeler de saate uyar; yoksa öğle (değişmez)
var _gok_mat: ShaderMaterial
var _golge_mat: ShaderMaterial
var _isiklar: Array = []           # [ışık, gündüz gücü, gündüz rengi]
var _saat_t := 0.0
var _pay := 1.0
var _el_t := 0.0
var _el_disarida := false
var _cevre: Node3D


## Oyuncu eşiğin dışındaysa kameraya bağlı elleri ve eşyası da gün ışığını alır (dışarıda kolu simsiyahtı)
func _el_isigi() -> void:
	var o := get_tree().get_first_node_in_group("player") as Player
	if o == null or o.camera == null:
		return
	var yer := to_local(o.global_position)
	var dis := yer.z > Z0 or Vector2(yer.x, yer.z).length() > DOSEME.y
	_cevre.visible = dis
	if dis or _el_disarida:
		IsikKatman.ver(o.camera, KATMAN, dis)
	_el_disarida = dis


func _process(delta: float) -> void:
	_el_t -= delta
	if _el_t <= 0.0:
		_el_t = 0.2
		_el_isigi()
	_saat_t -= delta
	if _saat_t > 0.0:
		return
	_saat_t = 1.0
	# kurulu değilse yüklenmez: açık dünya betiklerini oyun sürerken derlemek 0,2 sn takılmaydı (hayat_yakin.gd _saat_oku ile aynı kural)
	var ak = load("res://scripts/acikdunya/gun_akisi.gd").ornek if ResourceLoader.has_cached("res://scripts/acikdunya/gun_akisi.gd") else null
	if not is_instance_valid(ak) or not (ak as Node).is_node_ready():
		return
	var y := float(ak.y)
	var pay := smoothstep(-6.0, 14.0, y)
	var alaca := smoothstep(-9.0, 0.0, y) * (1.0 - smoothstep(4.0, 22.0, y))      # güneş ufuktayken kızıllık
	if absf(pay - _pay) + absf(alaca) < 0.002:
		return
	_pay = pay
	var gece_u := Color(0.075, 0.095, 0.17)
	var gece_t := Color(0.012, 0.02, 0.055)
	var u := gece_u.lerp(GOK_UFUK, pay).lerp(Color(0.86, 0.5, 0.3), alaca * 0.7)
	var t := gece_t.lerp(GOK_TEPE, pay)
	_gok_mat.set_shader_parameter("ufuk", Vector3(u.r, u.g, u.b))
	_gok_mat.set_shader_parameter("tepe", Vector3(t.r, t.g, t.b))
	for i in _isiklar.size():
		var l: SpotLight3D = _isiklar[i][0]
		l.light_energy = lerpf(0.13 if i == 0 else 0.1, _isiklar[i][1], pay)      # gece ay ışığı
		l.light_color = Color("9fb4ff").lerp(_isiklar[i][2], pay).lerp(Color("ff9a5a"), alaca * 0.6 if i == 0 else 0.0)
	_golge_mat.set_shader_parameter("koyu", 0.55 * pay * (1.0 - alaca * 0.6))


static func acik() -> bool:
	return GModel.acik() and not OS.has_environment("GDERI_OTAGDISI0")


func _ready() -> void:
	name = "OtagDisi"
	# Toprak eşikten başlar, içeriden taşan döşemenin üstünü örter
	var yer := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(230.0, 130.0)
	yer.mesh = pm
	yer.position = Vector3(0, 0.008, Z0 + 65.0)
	yer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(yer)
	load("res://scripts/level/zemin.gd").kutu_zemin(yer, Color("6e5638"), "kusatma")
	for yy: Array in YAN_YER:      # otağın yanı ve arkası: dışarı çıkan toprağın kesildiğini, altta göğü görüyordu
		var yan := MeshInstance3D.new()
		var ym := PlaneMesh.new()
		ym.size = yy[0]
		yan.mesh = ym
		yan.position = Vector3(yy[1].x, 0.008, yy[1].y)
		yan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(yan)
		load("res://scripts/level/zemin.gd").kutu_zemin(yan, Color("6e5638"), "kusatma")
	_dis_bez()
	_doseme_ustu()
	_cevre = Node3D.new()
	_cevre.name = "Cevre"
	add_child(_cevre)
	var golge: Array = [[Vector2(0, -0.4), 9.2, 9.0, 5.4]]      # otağın kendisi: eşiğin önü gölgede
	for c: Array in CADIR:
		var t := Night.tent(self, Vector3(c[0], 0.0, c[1]), c[2], RENK[c[3]], BANT[c[4]])
		t.rotation.y = atan2(-float(c[0]), 14.0 - float(c[1])) + (float(c[1]) * 1.7 - floorf(float(c[1]) * 1.7) - 0.5) * 0.5
		golge.append([Vector2(c[0], c[1]), float(c[2]) * 0.98, 0.12, 3.1 * float(c[2]) / 1.85 / tan(YUKSEKLIK)])
	for c: Array in CADIR_CEVRE:
		var t := Night.tent(_cevre, Vector3(c[0], 0.0, c[1]), c[2], RENK[c[3]], BANT[c[4]])
		t.rotation.y = atan2(-float(c[0]), 14.0 - float(c[1])) + (float(c[1]) * 1.7 - floorf(float(c[1]) * 1.7) - 0.5) * 0.5
		golge.append([Vector2(c[0], c[1]), float(c[2]) * 0.98, 0.12, 3.1 * float(c[2]) / 1.85 / tan(YUKSEKLIK)])
	# Kapının iki yanında sancak ve tuğ: içeriden bakınca açıklığın kenarlarında
	for s: float in [-1.0, 1.0]:
		GModel.koy(self, "sancak2", Vector3(s * 2.9, 0.0, 17.5), 90.0 * s, {"uyum": "boy", "boy": 3.6, "kat": "kumas"})
		preload("res://scripts/level/tug.gd").koy(self, Vector3(s * 3.4, 0.0, 20.5), 2.9, s * 0.6, int(s > 0.0))
		golge.append([Vector2(s * 2.9, 17.5), 0.07, 0.3, 3.3 / tan(YUKSEKLIK)])
		golge.append([Vector2(s * 3.4, 20.5), 0.05, 0.16, 2.6 / tan(YUKSEKLIK)])
	for o: Array in [["saman_yigini2", Vector3(-9.6, 0, 26.0), 40.0, 1.1], ["ordugah_odun_yigini", Vector3(4.4, 0, 26.5), 65.0, 1.0],
			["saman_yigini2", Vector3(9.4, 0, 28.0), 200.0, 1.0], ["ordugah_odun_yigini", Vector3(-4.6, 0, 33.5), 20.0, 0.9]]:
		var od: bool = o[0] == "ordugah_odun_yigini"
		if GModel.koy(self, o[0], o[1], o[2], GModel.gercek_hedef(o[0], {"kat": "ahsap" if od else "bitki", "carpan": o[3],
				"ton": Color(0.72, 0.74, 0.72) if od else Color.WHITE})) != null:
			golge.append([Vector2(o[1].x, o[1].z), 0.85, 0.5, 0.9 / tan(YUKSEKLIK)])
	# Ufuk: alçak sırtlar ve ağaçlar
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	for i in 15:
		var a := lerpf(-1.35, 1.35, i / 14.0) + rng.randf_range(-0.04, 0.04)
		var r := rng.randf_range(94.0, 118.0)
		Props.ball(self, 30.0, Vector3(sin(a) * r, -1.0, cos(a) * r), Color("77805c").lerp(Color("8f9a8c"), rng.randf()),
			Vector3(1.4, rng.randf_range(0.16, 0.3), 0.7), 28)
	_agaclar(self, rng, 0.85, 0.0, 6.0)
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1454
	_agaclar(_cevre, rng2, 1.9, PI, 0.0)
	for i in 13:      # otağın arkasında kalan ufuk
		var a := lerpf(1.6, TAU - 1.6, i / 12.0) + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(96.0, 116.0)
		Props.ball(self, 30.0, Vector3(sin(a) * r, -1.0, cos(a) * r), Color("77805c").lerp(Color("8f9a8c"), rng.randf()),
			Vector3(1.5, rng.randf_range(0.18, 0.3), 1.5), 20)
	_golgeler(golge)
	_isik(ACI, Color("ffe9c7"), GUNES)
	_isik(Vector3(-60, -20, 0), Color("bcd4ee"), DOLGU)
	_gok()
	for n in find_children("*", "VisualInstance3D", true, false):
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).layers = KATMAN
	_cevre.visible = false
	_nobetciler()


## Kapının dışında nöbet: Sultan'ın otağının önü bomboştu. Yüzleri dışarı dönük, güneş alırlar
func _nobetciler() -> void:
	for n: Array in NOBETCI:
		var g := Soldier.new(n[1], "stand", "bork")
		g.set_meta("no_talk", true)
		g.position = n[0]
		add_child(g)
		_gunes_al(g)


## Kişinin görünen ağları birkaç karede kurulur: kurulunca güneşin katmanına girer
func _gunes_al(g: Node3D) -> void:
	for i in 3:
		await get_tree().create_timer(0.3 + 0.6 * i, false).timeout
		if is_instance_valid(g) and g.is_inside_tree():
			IsikKatman.ver(g, KATMAN)


## Kare döşemenin yuvarlak bezin dışında kalan köşelerinin üstündeki toprak: bezin dibinden döşemenin kenarına halka
func _doseme_ustu() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 96
	for i in N + 1:
		var a := TAU * i / N
		var d := Vector2(sin(a), cos(a))
		var t := minf(DOSEME.x / maxf(absf(d.x), 0.001), (DOSEME.y if d.y > 0.0 else DOSEME.x) / maxf(absf(d.y), 0.001))
		for r: float in [DOSEME.y, maxf(DOSEME.y, t)]:
			st.set_normal(Vector3.UP)
			st.set_uv(d * r)
			st.add_vertex(Vector3(d.x * r, 0.006, d.y * r))
	for i in N:
		for k: int in [0, 2, 1, 2, 3, 1]:
			st.add_index(i * 2 + k)
	var mi := MeshInstance3D.new()
	mi.name = "DosemeUstu"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	load("res://scripts/level/zemin.gd").kutu_zemin(mi, Color("6e5638"), "kusatma")


## Otağın dış yüzü: iç perdenin sırtı dışarıdan simsiyah görünüyordu. Yalnız KATMAN'da: içeriden görünmez, içeriyi aydınlatmaz
func _dis_bez() -> void:
	if not MekanDoku.var_mi(DIS_BEZ["duvar"]) or not MekanDoku.var_mi(DIS_BEZ["cati"]):
		return
	for m: MeshInstance3D in [MekanDoku.halka(self, DIS_BEZ["r"], 0.0, DIS_BEZ["ust"], 40, DIS_BEZ["duvar"], DIS_BEZ["ton"], DIS_BEZ["kapi"], TAU - float(DIS_BEZ["kapi"])),
			MekanDoku.koni(self, float(DIS_BEZ["r"]) + 0.25, DIS_BEZ["tepe_r"], float(DIS_BEZ["ust"]) - 0.03, DIS_BEZ["tepe"], 32, DIS_BEZ["cati"], DIS_BEZ["ton"])]:
		if m != null:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ordugâhın arkasında seyrek ağaç kümeleri (yakın katman: siluetleri göğe düşer). yelpaze: orta yönün iki yanına açı (rad)
func _agaclar(kok: Node3D, rng: RandomNumberGenerator, yelpaze: float, orta: float, z: float) -> void:
	var kit: GDScript = load("res://scripts/level/bitki_kit.gd")
	for t: Array in [["cinar", 9.0, 9], ["mese", 7.5, 12], ["servi", 9.5, 9]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kit.agac_boy(t[0], 0, t[1])
		mm.instance_count = t[2]
		for i: int in t[2]:
			var a := orta + rng.randf_range(-yelpaze, yelpaze)
			var r := rng.randf_range(62.0, 84.0)
			var o := rng.randf_range(0.7, 1.15)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(o, o, o)), Vector3(sin(a) * r, 0.0, z + cos(a) * r)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(mi)


## Güneş ve göğün dolgusu. Bu çizim kipinde yön ışığı katman ayırmaz, içeriyi de aydınlatırdı: uzaktan, sönümsüz spot
## (ışınları paralele yakın) yalnız KATMAN'ı aydınlatır. Gölge haritası bu uzaklıkta bantlaşır; gölgeler _golgeler'de.
func _isik(aci: Vector3, renk: Color, guc: float) -> void:
	var l := SpotLight3D.new()
	l.rotation_degrees = aci
	l.position = Vector3(0, 0, 34.0) + Basis.from_euler(aci * PI / 180.0) * Vector3(0, 0, 130.0)
	l.spot_range = 420.0
	l.spot_angle = 40.0
	l.spot_attenuation = 0.0
	l.spot_angle_attenuation = 0.2
	l.light_color = renk
	l.light_energy = guc
	l.light_specular = 0.0
	l.light_cull_mask = KATMAN
	add_child(l)
	_isiklar.append([l, guc, renk])


## Yere düşen yumuşak gölgeler, tek ağ: her biri güneş yönünde uzanan damla biçimi.
## g: [dip (x, z), dipteki yarıçap, uçtaki yarıçap, uzunluk (cismin boyu / tan güneş yüksekliği)]
func _golgeler(liste: Array) -> void:
	var f := Basis.from_euler(ACI * PI / 180.0) * Vector3(0, 0, -1.0)
	var yon := Vector2(f.x, f.z).normalized()
	var dik := Vector2(-yon.y, yon.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g: Array in liste:
		var r := maxf(g[1], g[2]) + 0.5
		var q := [Vector2(-r, -r), Vector2(r, -r), Vector2(r, g[3] + r), Vector2(-r, g[3] + r)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			var u: Vector2 = q[i]
			var w: Vector2 = (g[0] as Vector2) + dik * u.x + yon * u.y
			st.set_uv(u)
			st.set_uv2(Vector2(g[1], g[2]))
			st.set_color(Color(clampf(g[3] / 16.0, 0.0, 1.0), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(w.x, 0.025, w.y))
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float koyu = 0.55;
varying float boy;
varying vec2 iz;
void vertex() { boy = COLOR.r * 16.0; iz = VERTEX.xz; }
void fragment() {
	if (iz.y < ESIK && length(iz) < 9.2) discard;      // otağın kendi gölgesi içerideki döşemeye binmesin
	vec2 p = vec2(abs(UV.x), UV.y);
	float r1 = UV2.x, r2 = UV2.y, h = max(boy, 0.001);
	float b = clamp((r1 - r2) / h, -0.999, 0.999), a = sqrt(1.0 - b * b);
	float k = dot(p, vec2(-b, a));
	float d = k < 0.0 ? length(p) - r1 : (k > a * h ? length(p - vec2(0.0, h)) - r2 : dot(p, vec2(a, b)) - r1);
	float yum = mix(0.05, 0.4, clamp(UV.y / 6.0, 0.0, 1.0));
	ALBEDO = vec3(0.045, 0.035, 0.03);
	ALPHA = koyu * (1.0 - smoothstep(-yum, yum, d));
}""".replace("ESIK", "%.3f" % (Z0 - 0.08))
	var m := ShaderMaterial.new()
	m.shader = sh
	_golge_mat = m
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Gök: ortam ayarına (Environment) dokunmadan, yalnız içinden görünen kubbe; otağın ortam ışığı ve yansıması değişmez.
func _gok() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 ufuk = vec3(0.60, 0.72, 0.80);
uniform vec3 tepe = vec3(0.10, 0.27, 0.56);
varying vec3 yon;
void vertex() { yon = VERTEX; }
void fragment() {
	float h = clamp(normalize(yon).y, 0.0, 1.0);
	ALBEDO = mix(ufuk, tepe, pow(h, 0.55));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_gok_mat = m
	var sm := SphereMesh.new()
	sm.radius = 150.0
	sm.height = 300.0
	sm.radial_segments = 32
	sm.rings = 16
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
