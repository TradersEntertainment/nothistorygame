extends Node3D
## Ekransız ölçüm (ElEsya, GDeri avucu). godot --headless --fixed-fps 30 --path . res://tests/_cevre/koy_olc.tscn -- [esya] [model]
##   esya: her kâğıt/kitap/kart/küçük eşya elden masaya konur: en alçak noktanın yüzeyden yüksekliği (−2…+8 mm) ve kapladığı alan / düz alan
##   model: kadrodaki her modelin sağ avucunda küp: altındaki derinin küpün tabanına göre yüksekliği (gömülme −6…+10 mm) ve merkez kayması (<10 mm)
const MASA := 0.74
const KISI := "nihat2"

var _kotu := 0


func _ready() -> void:
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	yer.add_child(cs)
	add_child(yer)
	var kam := Camera3D.new()
	add_child(kam)
	kam.look_at_from_position(Vector3(0, 1.4, 2.6), Vector3(0, 1.1, 0))
	kam.current = true
	await get_tree().create_timer(0.5).timeout
	var ist := OS.get_cmdline_user_args()
	if ist.is_empty() or "esya" in ist:
		await _esyalar()
	if ist.is_empty() or "model" in ist:
		await _modeller()
	print("KOYOLC bitti kotu=", _kotu)
	get_tree().quit()


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Görünen ağların köşeleri (dünya)
static func koseler(n: Node3D) -> PackedVector3Array:
	var l := PackedVector3Array()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh is QuadMesh or not mi.is_visible_in_tree():      # mum halesi eşya değil
			continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				l.append(mi.global_transform * v)
	return l


static func alan(l: PackedVector3Array) -> float:
	var p := PackedVector2Array()
	for v in l:
		p.append(Vector2(v.x, v.z))
	var h := Geometry2D.convex_hull(p)
	var a := 0.0
	for i in h.size() - 1:
		a += h[i].cross(h[i + 1])
	return absf(a) * 0.5


func _esyalar() -> void:
	var p := Person.new((PortraitLooks.LOOKS["SPK_NIHAT"] as Dictionary).duplicate())
	p.set_meta("spk", "SPK_NIHAT")
	p.set_meta("no_chat", true)
	add_child(p)
	await _bekle(1.5)
	var kur := {"form": Handover.form_model, "mektup": Handover.letter_model, "kart_sigorta": Handover.card_model, "kart_buro": Handover.card_model.bind("buro"),
		"onluk": Handover.apron_model, "kaftan": Handover.kaftan_model, "cay": Handover.tea_glass}
	for id in ["phone", "lighter", "book", "chickpeas", "powerbank", "tape", "thermos", "selfie", "cologne", "cube", "spare_fez", "guest_pass", "tezkire"]:
		kur[id] = Handover.item_model.bind(id)
	for ad in ["not_kagidi", "not_yapragi", "banknot", "police", "fotograf", "form_z", "dosya", "acik_defter", "kart_sigorta"]:
		kur["el:" + ad] = _el_model.bind(ad)
	for ad: String in kur:
		for oku in [true, false]:
			var m: Node3D = (kur[ad] as Callable).call()
			if m == null or ElEsya.kutu(m).size.length() < 0.01:
				continue
			if m.get_parent() == null:
				add_child(m)
			m.global_transform = Transform3D(Basis.from_scale(m.scale), Vector3(0, 0.5, 3))
			var duz := alan(_yatir(m, koseler(m)))
			remove_child(m)
			p.rig.tut_ham(m, oku, false)
			await _bekle(0.8)
			var kav := ElEsya.kutu(m).size
			var kh := AABB()
			var inv := m.global_transform.affine_inverse()
			for v in koseler(m):
				kh = AABB(inv * v, Vector3.ZERO) if kh == AABB() else kh.expand(inv * v)
			var kavis: float = (kh.size - kav)[kav.min_axis_index()] * 1000.0
			await ElEsya.koy(p, ElEsya.yatik(m, Vector3(0.28, MASA, 0.42), 0.3), self)
			await _bekle(0.7)
			if not is_instance_valid(m):
				continue
			var l := koseler(m)
			var alt := INF
			for v in l:
				alt = minf(alt, v.y)
			var mm := (alt - MASA) * 1000.0
			var or_ := alan(l) / maxf(duz, 0.00001)
			var iyi := mm > -2.0 and mm < 8.0 and or_ > 0.93 and or_ < 1.07
			_kotu += 0 if iyi else 1
			print("KOYOLC %s %s %s alt=%.1f mm alan=%.2f elde kavis=%.0f mm" % ["iyi " if iyi else "KOTU", ad, "okunan" if oku else "tutulan", mm, or_, kavis])
			m.queue_free()
			await _bekle(0.3)
	p.queue_free()


func _el_model(ad: String) -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.21, 0.29, 0.004), Vector3.ZERO, Color.WHITE)
	return n if EsyaModel.k38_el(n, ad) != null else null


## Elden önceki hâlinin köşeleri, yatık konacağı duruşta (alan karşılaştırması)
func _yatir(m: Node3D, l: PackedVector3Array) -> PackedVector3Array:
	var t := ElEsya.yatik(m, Vector3.ZERO, 0.3) * m.global_transform.affine_inverse()
	var o := PackedVector3Array()
	for v in l:
		o.append(t * v)
	return o


func _modeller() -> void:
	var adlar: Array = []
	for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
		var a := f.trim_suffix(".import").trim_suffix(".remap")
		if a.ends_with(".glb") and not a.get_basename() in adlar:
			adlar.append(a.get_basename())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ad="):
			adlar = Array(a.substr(3).split(","))
	for ad: String in adlar:
		var k := Person.new({"coat": Color("6a5a4a")})
		k.set_meta("gderi_model", ad)
		k.set_meta("no_chat", true)
		add_child(k)
		await _bekle(0.8)
		k.rig.tut_ham(Handover.item_model("cube"), false, false)
		await _bekle(1.0)
		var gd := k.get_node_or_null("GDeri")
		var sat := []
		if gd == null or not gd.giyili():
			print("KOYOLC -    ", ad, " model giyilmedi")
			k.queue_free()
			continue
		await get_tree().process_frame      # başsızda GDeri son pozu bu sinyalde yazar (_tum), ölçü hemen ardından
		sat.append(_deri(gd, k))
		var s: Array = sat[0]
		if s.is_empty():
			print("KOYOLC -    ", ad, " (", gd.ad, ") parmak kemiği ya da avuç tutuşu yok")
		else:
			var iyi: bool = s[0] > -6.0 and s[0] < 10.0 and s[1] < 10.0
			_kotu += 0 if iyi else 1
			print("KOYOLC %s %s (%s) gomulme=%.1f mm kayma=%.1f mm yukari=%.2f el=%.1f cm" % ["iyi " if iyi else "KOTU", ad, gd.ad, s[0], s[1], s[2], s[3]])
		k.queue_free()
		await _bekle(0.05)


## [küpün tabanının üstüne çıkan derinin %90'lık yüksekliği (mm), küp merkezinin bilek–parmak kökü çizgisinin ortasından düzlemdeki kayması,
## avucun yukarı bakışı, bilekten orta parmak köküne (cm)]
func _deri(gd: Node, k: Person) -> Array:
	for z: Dictionary in gd._zincir:
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var b: Dictionary = z.get("kv_b", {})
		if b.is_empty() or gd.avuc_farki(z, k.rig._held) == Vector3.INF:
			return []
		var sk: Skeleton3D = gd.skel
		var gx := sk.global_transform
		var hp := sk.get_bone_global_pose(z["kem"][2])
		var Ra := Basis(Quaternion(hp.basis.orthonormalized()) * (b["hq0"] as Quaternion).inverse())
		var m := k.rig._held.get_child(0) as Node3D
		var kt := ElEsya.kutu(m)
		var inv := m.global_transform.affine_inverse()
		var sc := m.global_basis.get_scale()
		var y := str(b["id"]).get_slice("|", 1)
		var bil := gx * hp.origin
		var kok := gx * sk.get_bone_global_pose(sk.find_bone(y + "Middle1")).origin
		var l: Array = []
		var deri: Dictionary = gd._el_derisi(b)
		for i in (deri["v"] as PackedVector3Array).size():
			if deri["t"][i] == 1:
				continue
			var w: Vector3 = gx * (hp.origin + Ra * (deri["v"][i] - (b["hg"] as Transform3D).origin))
			var q := inv * w
			var u := (w - bil).dot((kok - bil).normalized()) / (kok - bil).length()
			if u > 0.25 and u < 0.95 and q.x > kt.position.x and q.x < kt.end.x and q.z > kt.position.z and q.z < kt.end.z and q.y < kt.end.y:
				l.append((q.y - kt.position.y) * sc.y * 1000.0)
		if l.is_empty():
			print("  bos: bilek=", bil, " kok=", kok, " kup=", m.global_transform * kt.get_center(), " el=", gd.el_cizilen("r"), " deri=", (deri["v"] as PackedVector3Array).size(), " fark=", gd.avuc_farki(z, k.rig._held))
			return [-99.0, 0.0, 0.0, 0.0]
		l.sort()
		var mer := m.global_transform * kt.get_center()
		var o := bil.lerp(kok, 0.64)
		var d := mer - o
		var n: Vector3 = gd.avuc_yeri(z)[1]
		return [l[int(l.size() * 0.9)], (d - n * d.dot(n)).length() * 1000.0, n.y, (kok - bil).length() * 100.0]
	return []
