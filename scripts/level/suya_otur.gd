extends Node
## Suya oturan gemi: teknenin gövdesi suya batar, su çizgisinde kırık köpük ve koyu yansıma, hafif inip kalkma ve yatma, gövde gıcırtısı.
## Kur: preload("res://scripts/level/suya_otur.gd").kur(host, Vector3(x, su, z), {"tur": "koka_demirli", "yon": 0.4})   (yer.y = su yüzeyi)
##      Elde hazır tekne varsa: .otur(tekne, {"su_y": su}). Kesit listesinden kuruluyorsa önce: ks = .kesit(ks).
## Ayarlar: AYAR tablosu. tur: donanma.gd _tur adları ("kayik", "kayik_kurek", "koka", "koka_demirli", "koka_venedik", "osm", "osm2",
##      "osm_yelken", "venedik_yelken"); yap: kendi gemini kuran Callable(Node3D). class_name YOK: preload kullan.

const AYAR := {
	"tur": "kayik", "yap": null,
	"kaynak": "res://scripts/level/donanma.gd",      # hazır türleri kuran dosya: static _tur(kök, ad). Başka çağın gemileri için kendi dosyanı ver
	"yon": 0.0, "olcek": 1.0,
	"su_y": INF,          # denizin dünya y'si; INF: teknenin kendi kökü su düzeyindedir
	"hat": 0.0,           # su_y INF iken su çizgisinin teknenin yerelindeki yüksekliği (kökü omurgada olan modelde > 0)
	"en_az": 0.16,        # gövde yüksekliğinin suda kalması gereken en az payı; altındaysa tekne indirilir
	"batik": 0.3,         # indirilince suda kalacak pay
	"indir": true,        # false: yeri değişmez, yalnız uyarır (güvertesinde yürünen, iskeleye bağlı gemi)
	"iz": true, "dalga": 0.2,      # su çizgisi köpüğü; dalga: deniz gölgelendiricisinin dalga boyu
	"salinim": 0.05, "yatma": 0.6, "sure": 2.8,      # m, derece, sn (yarım salınım); salinim 0: kımıldamaz
	"kati": true,         # gövdenin görünmez çarpışması
	"ses": "wood_creak", "ses_ara": 9.0, "ses_uzak": 26.0,      # "" = sessiz
}

const IZ_SH := """shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, diffuse_lambert;
uniform float su_y = 0.0;
uniform float kendi = 0.0;      // 1: su, teknenin kendi yerelinde (örnekli filolar: her teknenin yeri ayrı)
uniform float dalga = 0.2;
varying vec2 yer;
varying float uzak;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	// Tekne yalpalasa da iz suyun üstünde kalır: yükseklik deniz gölgelendiricisinin dalgasından
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	float dl = sin(w.x * 0.13 + t * 1.1) * 0.5 + sin(w.z * 0.19 - t * 0.8) * 0.35 + sin((w.x + w.z) * 0.06 + t * 0.5) * 0.6 + sin((w.x - w.z) * 0.31 + t * 1.7) * 0.15;
	uzak = length(w.xz - INV_VIEW_MATRIX[3].xz);
	w.y = mix(su_y, w.y, kendi) + dl * dalga * mix(0.12, 1.0, smoothstep(5.0, 28.0, uzak)) + 0.03 + min(uzak * 0.0015, 0.22);
	mat4 ters = inverse(MODEL_MATRIX);
	VERTEX = (ters * vec4(w, 1.0)).xyz;
	NORMAL = normalize((ters * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	yer = w.xz;
}
void fragment() {
	float v = UV.y;
	float n = n2(yer * 1.5 + vec2(TIME * 0.13, -TIME * 0.09)) * 0.55 + n2(yer * 4.3 - vec2(TIME * 0.21, 0.0)) * 0.45;
	// Gövdenin koyu yansıması: dalgalarla yarılır, dışa doğru söner
	float koyu = pow(clamp(1.0 - v, 0.0, 1.0), 1.5) * (0.42 + 0.5 * n) * 0.62;
	// Su çizgisinde kırık köpük: kimi yerde ince, kimi yerde yok
	float en = 0.05 + 0.13 * n2(yer * 0.7 + 4.0);
	float kop = (1.0 - smoothstep(en * 0.4, en, v)) * smoothstep(0.4, 0.62, n) * 0.85;
	ALPHA = max(koyu, kop);
	ALBEDO = mix(vec3(0.025, 0.05, 0.06), vec3(0.80, 0.86, 0.88), kop / max(ALPHA, 0.001) * step(0.001, kop));
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""
static var _iz_mat := {}
static var _iz_ag := {}
var _ses := {}
var _ses_t := 3.0


## Hazır tekneyi su yüzeyine koyar; döndürdüğü düğüm teknenin köküdür (kökü su çizgisinde)
static func kur(host: Node3D, yer: Vector3, ayar := {}) -> Node3D:
	var a := AYAR.merged(ayar, true)
	var g := Node3D.new()
	g.name = "Tekne"
	g.position = yer
	g.rotation.y = float(a["yon"])
	g.scale = Vector3.ONE * float(a["olcek"])
	host.add_child(g)
	if a["yap"] is Callable:
		(a["yap"] as Callable).call(g)
	else:
		var k: GDScript = load(String(a["kaynak"]))
		k._tur(g, String(a["tur"]))
		var hat := float((k.get_script_constant_map().get("SU_HATTI", {}) as Dictionary).get(a["tur"], 0.0))
		if hat > 0.0:      # modelin kökü omurgada: su çizgisi köke iner, az su çeken tekne daha çok batırılmaz
			_indir(g, hat)
			a["en_az"] = minf(float(a["en_az"]), 0.05)
	a["su_y"] = INF
	otur(g, a)
	if a["kati"]:
		_kati(g)
	return g


## Tekneyi suya oturtur. Döner: gövdenin suda kalan payı (0-1); gövde bulunamazsa -1
static func otur(tekne: Node3D, ayar := {}) -> float:
	var a := AYAR.merged(ayar, true)
	var su := float(a["su_y"])
	var hat := float(a["hat"])
	var o := olc(tekne, su, hat)
	if o.is_empty():
		return -1.0
	var pay: float = o["pay"]
	if pay < float(a["en_az"]):
		if a["indir"]:
			var dy: float = float(o["alt"]) + float(a["batik"]) * float(o["boy"])      # yerelde: su çizgisinin altında kalacak boy
			if is_finite(su):
				tekne.position.y -= dy * tekne.scale.y
			else:      # kökü su çizgisi sayılan tekne: kök yerinde kalır, içindekiler iner
				_indir(tekne, dy)
			pay = float(a["batik"])
		else:
			push_warning("SUYA_OTUR %s: gövdenin yalnız %%%d'i suda (en az %%%d)" % [tekne.name, roundi(pay * 100.0), roundi(float(a["en_az"]) * 100.0)])
	tekne.set_meta("suda", pay)
	if a["iz"]:
		iz(tekne, su, float(a["dalga"]), hat)
	if float(a["salinim"]) > 0.0:
		salla(tekne, a)
	if String(a["ses"]) != "":
		var n: Node = new()
		n.name = "TekneSesi"
		n._ses = a
		tekne.add_child(n)
	return pay


## Gövdenin su çizgisine göre ölçüsü (tekne yerelinde): alt, ust, boy, pay
static func olc(tekne: Node3D, su_y := INF, hat := 0.0) -> Dictionary:
	var gv := _govde(tekne)
	if gv == null:
		return {}
	var k := gv.mesh.get_aabb()
	var su := _su_yerel(tekne, su_y, hat)
	var alt := k.position.y + gv.position.y - su
	var boy := maxf(k.size.y, 0.01)
	return {"alt": alt, "ust": alt + boy, "boy": boy, "pay": clampf(-alt / boy, 0.0, 1.0)}


## Kesit listesini (LowPoly.hull) suya göre derinleştirir: güverte ve küpeşte yerinde kalır, karina suyun (y 0) altına iner.
## Elle kurulan yeni gemide: g.add_child(LowPoly.hull(SuyaOtur.kesit(ks), …))
static func kesit(ks: Array, batik := 0.33) -> Array:
	var alt := INF
	var ust := 0.0
	for k: Dictionary in ks:
		if float(k["bottom"]) < alt:
			alt = k["bottom"]
			ust = k["top"]
	var hedef := -ust * batik / (1.0 - batik)
	if alt <= hedef:
		return ks
	var son: Array = []
	for k: Dictionary in ks:
		var y := k.duplicate()
		# Baş ve kıçta gövde yukarı kalkar: indirme, o kesitin karinaya yakınlığıyla azalır
		var p := clampf((float(k["top"]) - float(k["bottom"])) / maxf(ust - alt, 0.01), 0.0, 1.0)
		y["bottom"] = float(k["bottom"]) + (hedef - alt) * p
		son.append(y)
	return son


## Hafif inip kalkma (ve yatma): tekne ya da tekne öbeği. a: AYAR alanları salinim, yatma, sure
static func salla(g: Node3D, a := {}) -> void:
	var y := g.position.y
	var rz := g.rotation.z
	var d := float(a.get("salinim", 0.05))
	var yat := deg_to_rad(float(a.get("yatma", 0.0)))
	var sure := float(a.get("sure", 2.8))
	var basla := func() -> void:
		var tw := g.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(g, "position:y", y + d, sure)
		tw.tween_property(g, "position:y", y - d, sure)
		if yat > 0.0:
			var t2 := g.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			t2.tween_property(g, "rotation:z", rz + yat, sure * 1.35)
			t2.tween_property(g, "rotation:z", rz - yat, sure * 1.35)
	if g.is_inside_tree():
		basla.call()
	else:
		g.tree_entered.connect(basla, CONNECT_ONE_SHOT)


## Su çizgisi: gövdeyi saran koyu yansıma ve kırık köpük. su_y INF: teknenin kökü su düzeyindedir (örnekli filoda da doğru kalır)
static func iz(tekne: Node3D, su_y := 0.0, dalga := 0.2, hat := 0.0) -> void:
	if tekne.has_node("SuIzi"):
		return
	var gv := _govde(tekne)
	if gv == null:
		return
	var su := _su_yerel(tekne, su_y, hat) - gv.position.y
	var key := "%d|%.2f" % [gv.mesh.get_instance_id(), su]
	if not _iz_ag.has(key):
		_iz_ag[key] = _iz_agi(gv.mesh, su)
	if _iz_ag[key] == null:
		return
	var mk := "%.2f|%.2f" % [su_y, dalga]
	if not _iz_mat.has(mk):
		var sh := Shader.new()
		sh.code = IZ_SH
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("su_y", su_y if is_finite(su_y) else 0.0)
		m.set_shader_parameter("kendi", 0.0 if is_finite(su_y) else 1.0)
		m.set_shader_parameter("dalga", dalga)
		_iz_mat[mk] = m
	var mi := MeshInstance3D.new()
	mi.name = "SuIzi"
	mi.mesh = _iz_ag[key]
	mi.material_override = _iz_mat[mk]
	mi.position.y = gv.position.y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	mi.visibility_range_end = 260.0
	mi.set_meta("no_walk", true)
	tekne.add_child(mi)


## Denetim: kok'un altındaki LowPoly.hull gövdeleri, su yüzeyi (dünya y) verilince. Döner: [[ad, alt (m, suya göre), pay], …], en kötüsü başta
static func denetle(kok: Node, su_y: float) -> Array:
	var son: Array = []
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.has_meta("govde_ks") and m.mesh and m.is_visible_in_tree():
			var k := m.global_transform * m.mesh.get_aabb()
			son.append([str(m.get_parent().get_path()), snappedf(k.position.y - su_y, 0.01), snappedf(clampf((su_y - k.position.y) / maxf(k.size.y, 0.01), 0.0, 1.0), 0.01)])
	son.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	return son


static func _indir(tekne: Node3D, dy: float) -> void:
	for c in tekne.get_children():
		if c is Node3D:
			(c as Node3D).position.y -= dy


static func _govde(tekne: Node3D) -> MeshInstance3D:
	for c in tekne.get_children():
		if c is MeshInstance3D and c.has_meta("govde_ks") and (c as MeshInstance3D).mesh:
			return c
	return null


## Suyun tekne yerelindeki yüksekliği. Ağaca girmemiş teknede kendi yeri dünya yeri sayılır
static func _su_yerel(tekne: Node3D, su_y: float, hat := 0.0) -> float:
	if not is_finite(su_y):
		return hat
	var t := tekne.global_transform if tekne.is_inside_tree() else tekne.transform
	return (su_y - t.origin.y) / maxf(t.basis.get_scale().y, 0.001)


static func _kati(tekne: Node3D) -> void:
	var gv := _govde(tekne)
	if gv == null:
		return
	var b := StaticBody3D.new()
	b.name = "TekneKati"
	var cs := CollisionShape3D.new()
	cs.shape = gv.mesh.create_convex_shape(true, true)
	cs.position = gv.position
	b.add_child(cs)
	tekne.add_child(b)


## Yakındaki oyuncu gövdenin gıcırtısını duyar
func _process(delta: float) -> void:
	_ses_t -= delta
	if _ses_t > 0.0 or _ses.is_empty():
		return
	_ses_t = float(_ses["ses_ara"]) * randf_range(0.7, 1.5)
	var k := get_viewport().get_camera_3d()
	var g := get_parent() as Node3D
	if k and g and k.global_position.distance_to(g.global_position) < float(_ses["ses_uzak"]):
		Audio.sfx_at(String(_ses["ses"]), g, -16.0, randf_range(0.75, 0.95))


## Gövde ağının su düzlemini kestiği çevre ve dışına taşan kuşak (UV.y: 0 gövdede, 1 dışta)
static func _iz_agi(ag0: Mesh, su: float) -> ArrayMesh:
	var ar := ag0.surface_get_arrays(0)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var zmin := INF
	var zmax := -INF
	var ust := 0.0
	var nok := PackedVector2Array()      # (z, |x|)
	for t in range(0, ix.size(), 3):
		for e in 3:
			var a := v[ix[t + e]]
			var b := v[ix[t + (e + 1) % 3]]
			if (a.y > su) == (b.y > su):
				continue
			var p := a.lerp(b, (a.y - su) / (a.y - b.y))
			nok.append(Vector2(p.z, absf(p.x)))
			zmin = minf(zmin, p.z)
			zmax = maxf(zmax, p.z)
	if nok.size() < 8 or zmax - zmin < 1.0:
		return null
	for p in v:
		ust = maxf(ust, p.y - su)
	var M := clampi(int((zmax - zmin) / 0.6), 10, 40)
	var en := PackedFloat32Array()
	en.resize(M + 1)
	var adim := (zmax - zmin) / M
	for p in nok:
		var i := clampi(roundi((p.x - zmin) / adim), 0, M)
		en[i] = maxf(en[i], p.y)
	for i in range(1, M):      # boş kalan dilim komşularından
		if en[i] <= 0.0:
			en[i] = (en[i - 1] + en[i + 1]) * 0.5
	var cev: Array = []
	for i in M + 1:
		cev.append(Vector2(en[i] if i > 0 and i < M else minf(en[i], 0.06), zmin + adim * i))
	for i in range(M, -1, -1):
		var q: Vector2 = cev[i]
		cev.append(Vector2(-q.x, q.y))
	var tas := clampf(0.8 + 0.4 * ust, 1.0, 2.8)
	var g: RefCounted = load("res://scripts/level/gemi.gd").Ag.new()
	var K := cev.size()
	var yol := 0.0
	for i in K + 1:
		var p: Vector2 = cev[i % K]
		var o: Vector2 = cev[(i - 1 + K) % K]
		var s: Vector2 = cev[(i + 1) % K]
		var yn := (s - o).normalized()
		var dis := Vector2(yn.y, -yn.x)
		if i > 0:
			yol += p.distance_to(o)
		for k in 5:
			var d: Vector2 = p + dis * float([-0.25, 0.0, tas * 0.2, tas * 0.5, tas][k])
			g.v.append(Vector3(d.x, su, d.y))
			g.n.append(Vector3.UP)
			g.c.append(Color.WHITE)
			g.u.append(Vector2(yol, [0.0, 0.0, 0.2, 0.5, 1.0][k]))
	g.izgara(0, K + 1, 5, false)
	return g.bitir()
