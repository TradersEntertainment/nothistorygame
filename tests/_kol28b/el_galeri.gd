extends Node3D
## G28b el galerisi ve tutuş ölçümü (tests/_tolga28/el_kare.gd temelli; DÜZELTME 14–15).
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . --resolution 1920x1080 \
##     res://tests/_kol28b/el_galeri.tscn -- --out=DİZİN --kol=kol_tolga [--only=remote,phone] [--sol] [--olc] [--isik=gece|ic]
## --kol= boş: prosedürel el (önce). Kareler: <kol|prosedurel>_<tutuş>_fp.png (oyuncu kamerası, oyunun FOV'u) ve _yan.png
## (avuca 0,3 m yan plan). --olc: her tutuşta derili köşeler (CPU deri hesabı) ile eşyanın dışbükey kabuğu arası:
##   ic_mm   : elin herhangi bir köşesinin kabuğun içine girişi (en derin; ölçüt ≤ 2)
##   uc_mm   : her parmağın uç boğumu köşelerinin kabuğa en yakın mesafesi (sarılan tutuşlarda ölçüt ≤ 4)
##   uzama   : kenar uzaması (en büyük poz/rest oranı; ölçüt ≤ 1,5)
## Satır: "KOLOLC <kol> <tutuş> ic_mm=… uc_mm=[…] uzama=…"

const ITEMS := ["remote", "phone", "lighter", "book", "chickpeas", "powerbank", "tape", "thermos", "selfie", "cologne", "cube"]
const HAND_BASE := Vector3(0.24, -0.19, -0.4)       # Player._hand_base
const HAND_ROT := Vector3(12, -14, 0)
const FREE_BASE := Vector3(-0.2, -0.17, -0.38)
const FREE_ROT := Vector3(12, 14, 0)

var out := "user://kol_galeri"
var only: Array = []
var kol := "kol_tolga"
var olc := false
var uydur := false
var sol := false
var isik := "gun"
var yumruk := false         # --yumruk (silindirle): kök ve uç boğum ayrı ayrı kıvrılır, başparmak parmakların üstüne kapanır
var silindir := 0.0        # --silindir=<yarıçap m>: eşya yerine düz sap (kılıç kabzası); --only=lighter ile silindir tutuşu uydurulur
var fov := 72.0
var e: Environment


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
		elif a.begins_with("--kol="):
			kol = a.trim_prefix("--kol=")
		elif a == "--olc":
			olc = true
		elif a == "--uydur":
			uydur = true
		elif a == "--sol":
			sol = true
		elif a == "--yumruk":
			yumruk = true
		elif a.begins_with("--silindir="):
			silindir = float(a.trim_prefix("--silindir="))
		elif a.begins_with("--isik="):
			isik = a.trim_prefix("--isik=")
		elif a.begins_with("--fov="):
			fov = float(a.trim_prefix("--fov="))
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _sahne() -> Camera3D:
	var env := WorldEnvironment.new()
	e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	if isik == "gece":
		e.background_color = Color("0b1020")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("5a6a9a")
		e.ambient_light_energy = 0.35
		sun.light_color = Color(0.62, 0.7, 0.95)
		sun.light_energy = 0.25
		var fener := OmniLight3D.new()
		fener.position = Vector3(0.6, 1.4, -0.6)
		fener.light_color = Color("ffb060")
		fener.light_energy = 1.6
		fener.omni_range = 4.0
		add_child(fener)
		e.fog_enabled = true
		e.fog_light_color = Color("1a2340")
		e.fog_density = 0.04
	elif isik == "ic":
		e.background_color = Color("3a3a36")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("d8cfbf")
		e.ambient_light_energy = 0.4
		sun.light_energy = 0.0
		var lamba := OmniLight3D.new()
		lamba.position = Vector3(0.3, 2.6, -1.0)
		lamba.light_color = Color("fff1d8")
		lamba.light_energy = 1.4
		lamba.omni_range = 6.0
		lamba.shadow_enabled = true
		add_child(lamba)
		Props.box(self, Vector3(4, 3, 0.2), Vector3(0, 1.5, -2.5), Color("8a7a62"))
	else:
		e.background_color = Color("9fc2e0")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("d8e2ee")
		e.ambient_light_energy = 0.45
		sun.light_energy = 0.9
	env.environment = e
	add_child(env)
	add_child(sun)
	Props.box(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("6f7a5a"))
	Props.box(self, Vector3(60, 3, 0.3), Vector3(0, 1.5, -14), Color("7a6a58"))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = fov
	cam.near = 0.02
	add_child(cam)
	return cam


func _run() -> void:
	var cam := _sahne()
	var ad := kol if kol != "" else "prosedurel"
	var hand := Node3D.new()
	hand.position = HAND_BASE
	hand.rotation_degrees = HAND_ROT
	cam.add_child(hand)
	var t0 := Time.get_ticks_usec()
	var rig := HandRig.new()
	rig.kol = kol
	hand.add_child(rig)
	print("KOLKUR %s ilk_kurulum_ms=%.1f model=%s" % [ad, (Time.get_ticks_usec() - t0) / 1000.0, rig.model_mi()])
	var side := Camera3D.new()
	side.fov = 40.0
	side.near = 0.01
	cam.add_child(side)
	await get_tree().process_frame
	var liste: Array = ITEMS.duplicate()
	for x in only:
		if not x in liste:
			liste.append(x)          # tabloda olmayan tutuş (scanner)
	for id in liste:
		if not only.is_empty() and not id in only:
			continue
		if sol:
			break
		hand.visible = true
		for c in rig.socket.get_children():
			c.queue_free()
		rig.pose(id)
		var m := _model(id)
		Props.strip_outlines(m)
		rig.attach(m)
		cam.make_current()
		await _shot(out.path_join("%s_%s_fp.png" % [ad, id]))
		if uydur and rig.model_mi() and id != "open":
			if yumruk:
				await _yumruk(rig, m, id)
			else:
				_uydur(rig, m, id)
			await _shot(out.path_join("%s_%s_uydu_fp.png" % [ad, id]))
		if olc and rig.model_mi():
			_olc(rig, m, id)
		if id == "remote":
			rig.press(1.0)
			await _shot(out.path_join("%s_%s_bas.png" % [ad, id]))
			rig.press(0.0)
		var hc := cam.to_local(rig.socket.global_position)
		side.position = hc + Vector3(0.3, 0.06, 0.02)
		side.look_at(rig.socket.global_position, Vector3.UP)
		side.make_current()
		await _shot(out.path_join("%s_%s_yan.png" % [ad, id]))
		print("KOLGALERI ", ad, " ", id)
	if sol:
		hand.visible = false
		var fh := Node3D.new()
		fh.position = FREE_BASE
		fh.rotation_degrees = FREE_ROT
		cam.add_child(fh)
		var lr := HandRig.new()
		lr.kol = kol
		lr.position = Vector3(-0.02, -0.05, 0.0)
		lr.scale = Vector3(-1, 1, 1)
		fh.add_child(lr)
		await get_tree().process_frame
		lr.palm.rotation_degrees = Vector3.ZERO
		# Player._animate_free_hand'in duruşları: açık, kulaç, tutunma, yumruk
		var durus := [["acik", -15.0, Vector3(0, -0.0, 0), 0.0, 0.0], ["kulac", -12.0, Vector3(0.1, 0.05, -0.1), -60.0, 10.0],
			["tutunma", -80.0, Vector3(0.05, 0.12, -0.15), -25.0, 38.0], ["yumruk", -85.0, Vector3(0.05, 0.05, -0.05), 0.0, 0.0]]
		for d: Array in durus:
			fh.position = FREE_BASE + (d[2] as Vector3)
			var aim: Vector3 = fh.position - Vector3(-0.2, -0.45, 0.12)
			var q := Quaternion(Basis.looking_at(aim.normalized(), Vector3.UP))
			q = q * Quaternion(Vector3(0, 0, 1), deg_to_rad(d[3])) * Quaternion(Vector3(1, 0, 0), deg_to_rad(d[4]))
			fh.quaternion = q
			lr.curl(d[1])
			cam.make_current()
			await _shot(out.path_join("%s_sol_%s_fp.png" % [ad, d[0]]))
			if olc and lr.model_mi():
				_olc(lr, null, "sol_" + String(d[0]))
			var hc := cam.to_local(lr.palm.global_position)
			side.position = hc + Vector3(-0.3, 0.06, 0.02)
			side.look_at(lr.palm.global_position, Vector3.UP)
			side.make_current()
			await _shot(out.path_join("%s_sol_%s_yan.png" % [ad, d[0]]))
		print("KOLGALERI ", ad, " sol")
	get_tree().quit()


func _model(id: String) -> Node3D:
	if silindir > 0.0:
		var g: Dictionary = HandRig.GRIPS[id]
		var k := Node3D.new()
		Props.cyl(k, silindir / float(g["s"]), 0.13 / float(g["s"]), g["grip"], Color("4a2e1c"), Vector3.ZERO, 14)
		return k
	if id == "scanner":
		return Player.tarayici_kur()[0]
	if id == "cube":
		return Items.build(id)
	if id != "remote":
		return Items.build(id)
	var r := Node3D.new()
	Props.box(r, Vector3(0.05, 0.022, 0.15), Vector3(0, -0.012, -0.07), Color("1f2229"))
	Props.box(r, Vector3(0.058, 0.035, 0.1), Vector3(0, -0.04, -0.06), Color("7d8794"))
	Props.cyl(r, 0.005, 0.12, Vector3(0.018, -0.02, -0.12), Color("2b2f3a"), Vector3(-60, 0, 0), 4)
	Props.box(r, Vector3(0.064, 0.064, 0.022), Vector3(0, -0.026, -0.05), Color("c98a3a"))
	Props.box(r, Vector3(0.064, 0.064, 0.022), Vector3(0, -0.026, -0.1), Color("c98a3a"), Vector3(0, 0, 4))
	for i in 3:
		Props.box(r, Vector3(0.008, 0.004, 0.008), Vector3(-0.012 + i * 0.012, 0.0, -0.035), Color("9aa0a8"))
	Props.cyl(r, 0.011, 0.008, Vector3(0, 0.001, -0.125), Color("ff3b30"), Vector3.ZERO, 8, -1.0, 1.5)
	Props.strip_outlines(r)
	if EsyaModel.acik():
		EsyaModel.kumanda(r)
	return r


# ------------------------------------------------------------------ ölçüm

## Derili köşeler (dünya uzayı) ve baskın kemik; CPU'da doğrusal karışım derisi (Godot'nun GPU'da yaptığının aynısı).
static func derili(rig: HandRig) -> Dictionary:
	var mi: MeshInstance3D = null
	for n in rig.find_children("*", "MeshInstance3D", true, false):
		if (n as Node).has_meta("kol_model"):
			mi = n
	var sk := rig._iskelet
	var ar := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var skin := mi.skin
	# bind indeksi → kemik
	var M := []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		M.append(sk.global_transform * sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	var out := PackedVector3Array()
	out.resize(v.size())
	var bas := PackedInt32Array()
	bas.resize(v.size())
	var nb := bo.size() / v.size()          # 4 ya da 8 etki
	for i in v.size():
		var p := Vector3.ZERO
		var en := 0.0
		for k in nb:
			var w := we[i * nb + k]
			if w <= 0.0:
				continue
			p += ((M[bo[i * nb + k]] as Transform3D) * v[i]) * w
			if w > en:
				en = w
				bas[i] = bo[i * nb + k]
		out[i] = p
	return {"p": out, "bas": bas, "mi": mi, "idx": ar[Mesh.ARRAY_INDEX], "rest": v}


## Eşyanın dışbükey kabuğu: dünya uzayında yüz düzlemleri (dışa normal).
static func kabuk(m: Node3D) -> Array:
	var pts := PackedVector3Array()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(si)
			for q: Vector3 in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				pts.append(mi.global_transform * q)
	if pts.size() < 4:
		return []
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var dm := sh.get_debug_mesh()
	var tri: PackedVector3Array = dm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ix = dm.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var c := Vector3.ZERO
	for q in sh.points:
		c += q
	c /= float(sh.points.size())
	var pl: Array = []
	# debug ağı çizgi olabilir: noktalarla kendi kabuk düzlemlerimizi kuralım (Geometry3D)
	var planes := Geometry3D.build_box_planes(Vector3.ONE)   # yer tutucu
	planes = []
	var hull := ConvexPolygonShape3D.new()
	hull.points = sh.points
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	# Godot'nun Geometry3D'sinde dışbükey kabuk yok; nokta bulutundan quickhull yerine yüz örnekleme: her üç nokta
	# kümesi pahalı. Basit yol: debug ağının üçgenleri (yüzey çizgileri değilse) yoksa kutu.
	var tekil := {}                       # eş düzlemli üçgenler tek düzlem (ölçüm hızı)
	if dm.surface_get_primitive_type(0) == Mesh.PRIMITIVE_TRIANGLES:
		var n_ := tri.size() if ix == null else (ix as PackedInt32Array).size()
		for t in range(0, n_, 3):
			var a0: Vector3 = tri[t] if ix == null else tri[ix[t]]
			var a1: Vector3 = tri[t + 1] if ix == null else tri[ix[t + 1]]
			var a2: Vector3 = tri[t + 2] if ix == null else tri[ix[t + 2]]
			var nn := (a1 - a0).cross(a2 - a0)
			if nn.length() < 1e-12:
				continue
			nn = nn.normalized()
			if nn.dot(a0 - c) < 0:
				nn = -nn
			var pp := Plane(nn, a0)
			var key := "%d|%d|%d|%d" % [roundi(nn.x * 50), roundi(nn.y * 50), roundi(nn.z * 50), roundi(pp.d * 1000)]
			if not tekil.has(key):
				tekil[key] = true
				pl.append(pp)
	else:
		# çizgi kipinde: noktaların kendisinden yönlü kutu yerine yön örneklemeli destek düzlemleri (162 yön)
		for i in 162:
			var phi := acos(1.0 - 2.0 * (i + 0.5) / 162.0)
			var th := PI * (1.0 + sqrt(5.0)) * i
			var d := Vector3(cos(th) * sin(phi), cos(phi), sin(th) * sin(phi))
			var mx := -INF
			for q in sh.points:
				mx = maxf(mx, d.dot(q))
			pl.append(Plane(d, mx))
	return pl


static func isaretli(pl: Array, p: Vector3) -> float:
	var m := -INF
	for x: Plane in pl:
		m = maxf(m, x.distance_to(p))
	return m


func _olc(rig: HandRig, m: Node3D, id: String) -> void:
	var d := derili(rig)
	var P: PackedVector3Array = d["p"]
	var bas: PackedInt32Array = d["bas"]
	var sk := rig._iskelet
	var skin := (d["mi"] as MeshInstance3D).skin
	var adlar := []
	for b in skin.get_bind_count():
		adlar.append(skin.get_bind_name(b) if skin.get_bind_name(b) != "" else sk.get_bone_name(skin.get_bind_bone(b)))
	# kenar uzaması (el köşeleri: Kol kemiğine bağlı olmayanlar)
	var ix: PackedInt32Array = d["idx"]
	var R: PackedVector3Array = d["rest"]
	var uz := 1.0
	for t in range(0, ix.size(), 3):
		for k in 3:
			var a := ix[t + k]
			var b := ix[t + (k + 1) % 3]
			var lr := R[a].distance_to(R[b])
			if lr < 1e-5:
				continue
			uz = maxf(uz, P[a].distance_to(P[b]) / lr)
	var sat := "KOLOLC %s %s uzama=%.2f" % [rig.kol, id, uz]
	if m != null:
		var pl := kabuk(m)
		if not pl.is_empty():
			var ic := 0.0
			var ic_ad := ""
			var uc := {}
			for i in P.size():
				var s := isaretli(pl, P[i])
				var ad := String(adlar[bas[i]])
				if ad == "Kol":
					continue
				if -s > ic:
					ic = -s
					ic_ad = ad
				if ad.ends_with("3") or ad.ends_with("2"):
					var f := ad.substr(0, ad.length() - 1)
					uc[f] = minf(float(uc.get(f, INF)), maxf(s, 0.0))
			var uc_s := []
			for f in ["Isaret", "Orta", "Yuzuk", "Serce", "Bas"]:
				uc_s.append("%s:%.1f" % [f, float(uc.get(f, INF)) * 1000.0])
			sat += " ic_mm=%.1f (%s) uc_mm=[%s]" % [ic * 1000.0, ic_ad, ", ".join(uc_s)]
	print(sat)


## Tutuş uydurma (GRIPS_MODEL önerisi): her parmak için kıvrım katsayısı k (kök ve uç açısı × k) taranır; eşyanın dışbükey
## kabuğuna girişi ≤ 1,5 mm kalan en büyük k seçilir. Satır: "KOLUYDUR <kol> <tutuş> <parmak> k=… uc_mm=… ic_mm=…" ve
## en sonda GRIPS_MODEL girdisi ("KOLGRIP …").
var _deri_on := {}

func _deri_hazir(rig: HandRig) -> Dictionary:
	if not _deri_on.is_empty():
		return _deri_on
	var mi: MeshInstance3D = null
	for n in rig.find_children("*", "MeshInstance3D", true, false):
		if (n as Node).has_meta("kol_model"):
			mi = n
	var ar := mi.mesh.surface_get_arrays(0)
	var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var nb := bo.size() / (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var skin := mi.skin
	var adlar := []
	for b in skin.get_bind_count():
		adlar.append(String(skin.get_bind_name(b)) if String(skin.get_bind_name(b)) != "" else rig._iskelet.get_bone_name(skin.get_bind_bone(b)))
	var grup := {}
	var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var en := 0.0
		var eb := 0
		for k in nb:
			if we[i * nb + k] > en:
				en = we[i * nb + k]
				eb = bo[i * nb + k]
		var a: String = adlar[eb]
		for f in ["Isaret", "Orta", "Yuzuk", "Serce", "Altinci", "Bas"]:
			if a.begins_with(f) and (a.ends_with("2") or a.ends_with("3")):
				if not grup.has(f):
					grup[f] = []
				(grup[f] as Array).append(i)
		if a.begins_with("Bas"):
			if not grup.has("BasTum"):
				grup["BasTum"] = []
			(grup["BasTum"] as Array).append(i)
		if a != "Kol":
			if not grup.has("Tum"):
				grup["Tum"] = []
			(grup["Tum"] as Array).append(i)
		for f in ["Isaret", "Orta", "Yuzuk", "Serce", "Altinci"]:
			if a.begins_with(f):
				if not grup.has(f + "Tum"):
					grup[f + "Tum"] = []
				(grup[f + "Tum"] as Array).append(i)
		var g2 := "El" if a == "El" else ""
		if g2 != "":
			if not grup.has(g2):
				grup[g2] = []
			(grup[g2] as Array).append(i)
	_deri_on = {"mi": mi, "v": v, "bo": bo, "we": we, "nb": nb, "grup": grup}
	var gs := {}
	for k2 in grup:
		gs[k2] = (grup[k2] as Array).size()
	print("KOLDERI adlar=%s grup=%s" % [str(adlar), str(gs)])
	return _deri_on


func _parmak_olc(rig: HandRig, d: Dictionary, pl: Array, f: String) -> Vector2:
	var sk := rig._iskelet
	sk.force_update_all_bone_transforms()
	var mi: MeshInstance3D = d["mi"]
	var skin := mi.skin
	var M := []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		M.append(sk.global_transform * sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	var v: PackedVector3Array = d["v"]
	var bo: PackedInt32Array = d["bo"]
	var we: PackedFloat32Array = d["we"]
	var nb: int = d["nb"]
	var ic := 0.0
	var uc := INF
	for i: int in (d["grup"].get(f, []) as Array):
		var p := Vector3.ZERO
		for k in nb:
			var w := we[i * nb + k]
			if w > 0.0:
				p += ((M[bo[i * nb + k]] as Transform3D) * v[i]) * w
		var s := isaretli(pl, p)
		ic = maxf(ic, -s)
		uc = minf(uc, maxf(s, 0.0))
	return Vector2(uc, ic)


func _uydur(rig: HandRig, m: Node3D, id: String) -> void:
	if kabuk(m).is_empty():
		return
	var a := _uydur_bir(rig, m, id, "El", true)
	var b := _uydur_bir(rig, m, id, "Tum", true)
	_uydur_bir(rig, m, id, "El" if float(a["puan"]) <= float(b["puan"]) else "Tum", false)


## Bir soket kuralıyla uydurma. grup_at "El": avuç eşyaya ≤ 1 mm (parmaklar tutuş açısında); "Tum": parmaklar ve
## başparmak açıkken bütün el ≤ 1 mm. Puan: parmak uç boşlukları (30 mm'de kesik) + 2 mm üstü giriş cezası.
func _uydur_bir(rig: HandRig, m: Node3D, id: String, grup_at: String, sessiz: bool) -> Dictionary:
	rig.pose(id)
	var d := _deri_hazir(rig)
	var g: Dictionary = rig.tutus(id)
	var satir: Array = []
	var at0: Vector3 = rig.socket.position
	var en_dy := -0.06
	if grup_at == "Tum":
		for i in 4:
			(rig.fingers[i][0] as Node3D).rotation_degrees.x = 0.0
			(rig.fingers[i][1] as Node3D).rotation_degrees.x = 0.0
		(rig.thumb[1] as Node3D).rotation_degrees.x = 0.0
		(rig.thumb[2] as Node3D).rotation_degrees.x = 0.0
	rig._senkron()
	for kk in range(0, 81):
		var dy := 0.02 - kk * 0.001
		rig.socket.position = at0 + Vector3(0, dy, 0)
		var r := _parmak_olc(rig, d, kabuk(m), grup_at)
		if r.y <= 0.001:
			en_dy = dy
			break
	rig.socket.position = at0 + Vector3(0, en_dy, 0)
	var pl := kabuk(m)
	var at_yeni := Vector3(snappedf(rig.socket.position.x, 0.001), snappedf(rig.socket.position.y, 0.001), snappedf(rig.socket.position.z, 0.001))
	satir.append("KOLUYDUR %s %s soket=%s dy_mm=%.0f at=%s" % [rig.kol, id, grup_at, en_dy * 1000.0, str(at_yeni)])
	var fin: Array = (g["fingers"] as Array).duplicate(true)
	var th: Array = (g["thumb"] as Array).duplicate()
	var adlar := ["Isaret", "Orta", "Yuzuk", "Serce"]
	# Başparmak: yön (yana t0, öne-aşağı t1) ızgarası × kıvrım; tümü (Bas1..3) ≤ 1,5 mm, uç boşluğu en küçük
	var en_t := [th[0], th[1], 0.0, 0.0]
	var en_p := INF
	for a0 in range(-45, 46, 15):
		for a1 in range(-45, 46, 15):
			var t0 := float(th[0]) + a0
			var t1 := float(th[1]) + a1
			(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + t1, 10 + t0, -30)
			for kk in range(0, 16):
				var k := kk * 0.1
				(rig.thumb[1] as Node3D).rotation_degrees.x = float(th[2]) * k if absf(float(th[2])) > 5.0 else -40.0 * k
				(rig.thumb[2] as Node3D).rotation_degrees.x = float(th[3]) * k if absf(float(th[3])) > 5.0 else -35.0 * k
				rig._senkron()
				var rt := _parmak_olc(rig, d, pl, "BasTum")
				if rt.y > 0.0015:
					break
				var ru := _parmak_olc(rig, d, pl, "Bas")
				var puan := ru.x + 0.00005 * (absf(a0) + absf(a1))
				if puan < en_p:
					en_p = puan
					en_t = [t0, t1, (rig.thumb[1] as Node3D).rotation_degrees.x, (rig.thumb[2] as Node3D).rotation_degrees.x]
	(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + float(en_t[1]), 10 + float(en_t[0]), -30)
	(rig.thumb[1] as Node3D).rotation_degrees.x = float(en_t[2])
	(rig.thumb[2] as Node3D).rotation_degrees.x = float(en_t[3])
	rig._senkron()
	th = [snappedf(float(en_t[0]), 1.0), snappedf(float(en_t[1]), 1.0), snappedf(float(en_t[2]), 1.0), snappedf(float(en_t[3]), 1.0)]
	var rb := _parmak_olc(rig, d, pl, "Bas")
	var toplam := minf(rb.x, 0.03)
	satir.append("KOLUYDUR %s %s Bas yon=%s uc_mm=%.1f ic_tum_mm=%.1f" % [rig.kol, id, str(th), rb.x * 1000.0, _parmak_olc(rig, d, pl, "BasTum").y * 1000.0])
	for i in 4:
		var f: String = adlar[i]
		var base: Array = fin[i]
		var en_k := 0.0
		var en_r := Vector2(INF, 0)
		var bos := true
		for kk in range(0, 61):
			var k := kk * 0.05
			if absf(float(base[0]) * k) > 105.0 or absf(float(base[1]) * k) > 110.0:
				break                    # anatomik sınır: daha fazla kıvrılmaz (eşyaya erişemeyen parmak yumrukta kalır)
			(rig.fingers[i][0] as Node3D).rotation_degrees.x = float(base[0]) * k
			(rig.fingers[i][1] as Node3D).rotation_degrees.x = float(base[1]) * k
			rig._senkron()
			var r := _parmak_olc(rig, d, pl, f)
			var rt := _parmak_olc(rig, d, pl, f + "Tum")
			if f == "Serce" and d["grup"].has("AltinciTum"):        # kaftan kolunun altıncı parmağı serçeyi izler
				rt.y = maxf(rt.y, _parmak_olc(rig, d, pl, "AltinciTum").y)
			if rt.y <= 0.0015:
				en_k = k
				en_r = Vector2(r.x, rt.y)
				if r.x <= 0.004:
					bos = false
			else:
				bos = false
				break
		(rig.fingers[i][0] as Node3D).rotation_degrees.x = float(base[0]) * en_k
		(rig.fingers[i][1] as Node3D).rotation_degrees.x = float(base[1]) * en_k
		fin[i] = [snappedf(float(base[0]) * en_k, 1.0), snappedf(float(base[1]) * en_k, 1.0)]
		rig._senkron()
		toplam += minf(en_r.x, 0.03)
		satir.append("KOLUYDUR %s %s %s k=%.2f uc_mm=%.1f ic_mm=%.1f%s" % [rig.kol, id, f, en_k, en_r.x * 1000.0, en_r.y * 1000.0,
			" bosta" if bos else ""])
	var ic := _parmak_olc(rig, d, pl, "Tum").y
	toplam += 10.0 * maxf(0.0, ic - 0.002)
	satir.append("KOLGRIP %s \"%s\": {\"at\": Vector3%s, \"fingers\": %s, \"thumb\": %s}," % [rig.kol, id, str(at_yeni), str(fin), str(th)])
	if not sessiz:
		for x: String in satir:
			print(x)
	return {"puan": toplam}


## KILIÇ YUMRUĞU: kumanda/çakmak uydurması parmağı ilk değdiği yerde bırakıyor, başparmağı avuçtan dışarı dikiyordu. Burada
## önce avuç sapa oturur; her parmakta kök kıvrımı × uç kıvrımı taranır: sapa ≤ 2 mm giren, ucu sapa değen, en çok saran seçilir.
## Başparmak: ucu sapın avuca uzak yanında, işaret ile orta parmağın üstüne gelsin; parmak kemiklerine 9 mm'den yakın geçmesin.
func _yer(rig: HandRig, f: String) -> Array:
	var sk := rig._iskelet
	sk.force_update_all_bone_transforms()
	var o := []
	var P := rig.palm.global_transform.affine_inverse() * sk.global_transform
	for n in 3:
		o.append(P * sk.get_bone_global_pose(sk.find_bone(f + str(n + 1))).origin)
	var u: Vector3 = o[2] + ((o[2] as Vector3) - (o[1] as Vector3)).normalized() * 0.0
	var son: Transform3D = P * sk.get_bone_global_pose(sk.find_bone(f + "3"))
	var d := _deri_hazir(rig)
	var en := 0.0
	var skin := (d["mi"] as MeshInstance3D).skin
	var bi := -1
	for b in skin.get_bind_count():
		var nm := String(skin.get_bind_name(b))
		if (nm if nm != "" else sk.get_bone_name(skin.get_bind_bone(b))) == f + "3":
			bi = b
	var uc := Vector3.ZERO
	for i: int in d["grup"][f]:
		var q: Vector3 = skin.get_bind_pose(bi) * (d["v"] as PackedVector3Array)[i]
		if q.length() > en and int((d["bo"] as PackedInt32Array)[i * int(d["nb"])]) == bi:
			en = q.length()
			uc = q
	u = son * (uc * 0.85)
	o.append(u)
	return o


const KOK_PAY := 0.024


func _yumruk(rig: HandRig, m: Node3D, id: String) -> void:
	rig.pose(id)
	var d := _deri_hazir(rig)
	var pl := kabuk(m)
	var at := Vector3(0, -silindir - 0.03, -0.064)
	for i in 4:
		(rig.fingers[i][0] as Node3D).rotation_degrees.x = 0.0
		(rig.fingers[i][1] as Node3D).rotation_degrees.x = 0.0
	(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20, 40, -30)
	(rig.thumb[1] as Node3D).rotation_degrees.x = 0.0
	(rig.thumb[2] as Node3D).rotation_degrees.x = 0.0
	rig._senkron()
	var kokz := 0.0                      # sap, dört parmağın kökünün hemen bilek yanında (kol modelleri farklı boyda)
	for f: String in ["Isaret", "Orta", "Yuzuk", "Serce"]:
		kokz += (_yer(rig, f)[0] as Vector3).z * 0.25
	at.z = kokz + KOK_PAY
	at.x = ((_yer(rig, "Isaret")[0] as Vector3).x + (_yer(rig, "Serce")[0] as Vector3).x) * 0.5
	print("KOLYUMRUK %s kokler=%s kokz=%.4f" % [rig.kol, str(["Isaret", "Orta", "Yuzuk", "Serce"].map(func(f): return _yer(rig, f)[0])), kokz])
	for kk in 50:
		rig.socket.position = at + Vector3(0, 0.012 - kk * 0.001, 0)
		pl = kabuk(m)
		if _parmak_olc(rig, d, pl, "El").y <= 0.0015:
			break
	at = rig.socket.position.snapped(Vector3.ONE * 0.001)
	rig.socket.position = at
	pl = kabuk(m)
	print("KOLYUMRUK %s at=%s" % [rig.kol, str(at)])
	var fin := []
	var adlar := ["Isaret", "Orta", "Yuzuk", "Serce"]
	for i in 4:
		var f: String = adlar[i]
		var en := [-1e9, 0.0, 0.0, Vector2.ZERO]
		for a in range(-20, -100, -4):
			(rig.fingers[i][0] as Node3D).rotation_degrees.x = a
			for b in range(-20, -112, -4):
				(rig.fingers[i][1] as Node3D).rotation_degrees.x = b
				rig._senkron()
				var rt := _parmak_olc(rig, d, pl, f + "Tum")
				if f == "Serce" and d["grup"].has("AltinciTum"):
					rt.y = maxf(rt.y, _parmak_olc(rig, d, pl, "AltinciTum").y)
				if rt.y > 0.002:
					continue
				var o := _yer(rig, f)
				# uç, sapın eksenine yakın olsun (sarma) ve sapı dolanmış olsun (avuç yönünden açı)
				var v := Vector2((o[3] as Vector3).y - at.y, (o[3] as Vector3).z - at.z)
				var puan := -v.length() * 1000.0 + (v.y - v.x) * 800.0 - maxf(0.0, v.x + 0.008) * 4000.0      # uç, sapın avuca uzak yanında ve bileğe doğru
				if puan > en[0]:
					en = [puan, a, b, rt]
		(rig.fingers[i][0] as Node3D).rotation_degrees.x = en[1]
		(rig.fingers[i][1] as Node3D).rotation_degrees.x = en[2]
		rig._senkron()
		fin.append([en[1], en[2]])
		print("KOLYUMRUK %s %s kok=%d uc=%d ic_mm=%.1f uc_yer=%s" % [rig.kol, f, en[1], en[2], (en[3] as Vector2).y * 1000.0, str(((_yer(rig, f)[3] as Vector3) - at) * 1000.0)])
	var par := [_yer(rig, "Isaret"), _yer(rig, "Orta")]
	var hedef := at + Vector3(-0.018, -(silindir + 0.007) * 0.77, (silindir + 0.007) * 0.64)      # sapın bileğe bakan yanı, parmak uçlarının karşısı
	var eb := [1e9, 0, 0, 0, 0]
	if OS.has_environment("BASGAL"):      # BASGAL="t0,t1,t2,t3;…": başparmak seçme kareleri
		var no := 0
		for x: String in OS.get_environment("BASGAL").split(";"):
			var q := x.split_floats(",")
			(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + q[1], 10 + q[0], -30)
			(rig.thumb[1] as Node3D).rotation_degrees.x = q[2]
			(rig.thumb[2] as Node3D).rotation_degrees.x = q[3]
			rig._senkron()
			print("BASGAL %d %s ic_mm=%.1f uc=%s" % [no, x, _parmak_olc(rig, d, pl, "BasTum").y * 1000.0, str(((_yer(rig, "Bas")[3] as Vector3) - at) * 1000.0)])
			await _shot(out.path_join("bas_%s_%02d.png" % [rig.kol, no]))
			no += 1
		return
	for t0 in range(-180, 31, 15):
		for t1 in range(-105, 46, 15):
			(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + t1, 10 + t0, -30)
			for t2 in range(0, -76, -15):
				for t3 in range(0, -76, -15):
					(rig.thumb[1] as Node3D).rotation_degrees.x = t2
					(rig.thumb[2] as Node3D).rotation_degrees.x = t3
					rig._senkron()
					var o := _yer(rig, "Bas")
					var puan := (o[3] as Vector3).distance_to(hedef) * 1000.0
					if puan > eb[0]:
						continue
					var yakin := 1.0
					for pr: Array in par:
						for n in 3:
							for q in 2:
								var c := Geometry3D.get_closest_points_between_segments(o[1 + q], o[2 + q], pr[n], pr[n + 1])
								yakin = minf(yakin, c[0].distance_to(c[1]))
					puan += maxf(0.0, 0.0125 - yakin) * 4000.0
					if puan > eb[0]:
						continue
					puan += maxf(0.0, _parmak_olc(rig, d, pl, "BasTum").y - 0.002) * 6000.0
					if puan < eb[0]:
						eb = [puan, t0, t1, t2, t3, yakin * 1000.0]
	(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + eb[2], 10 + eb[1], -30)
	(rig.thumb[1] as Node3D).rotation_degrees.x = eb[3]
	(rig.thumb[2] as Node3D).rotation_degrees.x = eb[4]
	rig._senkron()
	print("KOLYUMRUK %s Bas hedef=%s %s ic_mm=%.1f uc_yer=%s" % [rig.kol, str((hedef - at) * 1000.0), str(eb), _parmak_olc(rig, d, pl, "BasTum").y * 1000.0, str(((_yer(rig, "Bas")[3] as Vector3) - at) * 1000.0)])
	print("KOLGRIP %s \"kilic\": {\"at\": Vector3%s, \"fingers\": %s, \"thumb\": %s}," % [rig.kol, str(at), str(fin), str([eb[1], eb[2], eb[3], eb[4]])])
