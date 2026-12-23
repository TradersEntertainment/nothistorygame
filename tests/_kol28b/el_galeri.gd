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
		elif a.begins_with("--z="):
			var zp := a.trim_prefix("--z=").split_floats(":")
			z_tara.clear()
			var zz := zp[0]
			while zz <= zp[2] + 1e-5:
				z_tara.append(zz)
				zz += zp[1]
		elif a == "--sol":
			sol = true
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
	if id == "scanner":
		return Player.tarayici_kur()[0]
	if id == "basamak":
		var b := Node3D.new()
		Props.cyl(b, Ladder.BASAMAK_R, 0.3, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 14)
		return b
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
var z_ek := 0.0      # --z=-0.03:0.005:0 (soketin parmak yönündeki payı taranır, en iyi puanlı seçilir)
var z_tara := PackedFloat32Array([0.0])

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
				if a.ends_with("3"):
					if not grup.has(f + "3"):
						grup[f + "3"] = []
					(grup[f + "3"] as Array).append(i)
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
	if id == "basamak":
		_basamak(rig, m)
		return
	var en := [INF, 0.0, "El"]
	for z in z_tara:
		z_ek = z
		for g: String in ["El", "Tum"]:
			var p: float = _uydur_bir(rig, m, id, g, true)["puan"]
			if z_tara.size() > 1:
				print("KOLZ %s %s z=%.3f %s puan=%.4f y=%.3f" % [rig.kol, id, z, g, p, rig.socket.position.y])
			if p < float(en[0]):
				en = [p, z, g]
	z_ek = en[1]
	_uydur_bir(rig, m, id, en[2], false)


## Merdiven basamağı: avuç yastığı ez kadar ezilir, dört parmak iki boğumuyla ayrı ayrı sarar (sabit oranlı kıvrımda orta boğum
## değince uç havada kalıyordu), başparmak alttan karşılar.
var ez := 0.014      # avuç yastığının ezilme payı (başparmak tümseği dahil; oyuncunun gözünden elin arkasında kalır)

func _basamak(rig: HandRig, m: Node3D) -> void:
	rig.pose("basamak")
	var d := _deri_hazir(rig)
	var gr: Dictionary = d["grup"]
	var v: PackedVector3Array = d["v"]
	# Avucun iç yüzü: z dilimlerinde en alttaki el köşesi (başparmak tümseği x < −0,012 sayılmaz)
	var sk := rig._iskelet
	rig._senkron()
	sk.force_update_all_bone_transforms()
	var kb := 0.0
	for i in 4:
		var bi := sk.find_bone(["Isaret", "Orta", "Yuzuk", "Serce"][i] + "1")
		var q: Vector3 = rig.palm.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(bi)).origin
		kb += q.z * 0.25
		print("KOLKOK %s parmak%d %s" % [rig.kol, i, q.snapped(Vector3.ONE * 0.001)])
	for i in 4:
		(rig.fingers[i][0] as Node3D).rotation_degrees.x = 0.0
		(rig.fingers[i][1] as Node3D).rotation_degrees.x = 0.0
	var en := [INF]
	for zi in 6:
		var z := kb + 0.037 - zi * 0.005      # parmak köklerine göre: kolların el boyu 14–19 cm
		rig.socket.position = Vector3(0, -0.12, z)
		rig._senkron()
		var y := -0.12
		while y < -0.02:
			rig.socket.position.y = y + 0.001
			if _parmak_olc(rig, d, kabuk(m), "El").y > ez:
				break
			y += 0.001
		rig.socket.position.y = y
		var pl := kabuk(m)
		var fin: Array = []
		var puan := 0.0
		var yaz := ""
		for i in 4:
			var f: String = PARMAK[i]
			var e := [INF, 0.0, 0.0]
			for a1 in range(0, 91, 6):
				for a2 in range(0, 97, 6):
					(rig.fingers[i][0] as Node3D).rotation_degrees.x = -a1
					(rig.fingers[i][1] as Node3D).rotation_degrees.x = -a2
					rig._senkron()
					var t := _parmak_olc(rig, d, pl, f + "Tum")
					if t.y > 0.0025:
						break
					var p := _parmak_olc(rig, d, pl, f + "3").x + _parmak_olc(rig, d, pl, f).x + t.x - 0.00004 * (a1 + a2)
					if p < float(e[0]):
						e = [p, -a1, -a2]
			(rig.fingers[i][0] as Node3D).rotation_degrees.x = e[1]
			(rig.fingers[i][1] as Node3D).rotation_degrees.x = e[2]
			fin.append([e[1], e[2]])
			puan += minf(float(e[0]), 0.05)
		print("KOLZ %s basamak z=%.3f y=%.3f puan=%.4f parmak=%s" % [rig.kol, z, y, puan, fin])
		if puan < float(en[0]):
			en = [puan, Vector3(0, y, z), fin, pl]
	rig.socket.position = en[1]
	for i in 4:
		(rig.fingers[i][0] as Node3D).rotation_degrees.x = en[2][i][0]
		(rig.fingers[i][1] as Node3D).rotation_degrees.x = en[2][i][1]
	var et := [INF]
	for t0 in range(-40, 11, 10):
		for t1 in range(-70, -29, 10):
			for t2 in range(0, -41, -10):
				(rig.thumb[0] as Node3D).rotation_degrees = Vector3(-20 + t1, 10 + t0, -30)
				(rig.thumb[1] as Node3D).rotation_degrees.x = t2
				(rig.thumb[2] as Node3D).rotation_degrees.x = t2 * 1.2
				rig._senkron()
				var t := _parmak_olc(rig, d, en[3], "BasTum")
				var u := _parmak_olc(rig, d, en[3], "Bas")
				var p := u.x + 4.0 * maxf(0.0, t.y - 0.003) + 0.00004 * (absf(t0 + 10) + absf(t1 + 48) + absf(t2 + 15))
				if p < float(et[0]):
					et = [p, [t0, t1, t2, snappedf(t2 * 1.2, 1.0)], u.x, t.y]
	print("KOLUYDUR %s basamak bas=%s uc_mm=%.1f ic_mm=%.1f" % [rig.kol, et[1], et[2] * 1000.0, et[3] * 1000.0])
	print("KOLGRIP %s \"basamak\": {\"at\": Vector3%s, \"fingers\": %s, \"thumb\": %s}," % [rig.kol, en[1], en[2], et[1]])


const PARMAK := ["Isaret", "Orta", "Yuzuk", "Serce"]


## Bir soket kuralıyla uydurma. grup_at "El": avuç eşyaya ≤ 1 mm (parmaklar tutuş açısında); "Tum": parmaklar ve
## başparmak açıkken bütün el ≤ 1 mm. Puan: parmak uç boşlukları (30 mm'de kesik) + 2 mm üstü giriş cezası.
func _uydur_bir(rig: HandRig, m: Node3D, id: String, grup_at: String, sessiz: bool) -> Dictionary:
	rig.pose(id)
	var d := _deri_hazir(rig)
	var g: Dictionary = rig.tutus(id)
	var satir: Array = []
	var at0: Vector3 = rig.socket.position + Vector3(0, 0, z_ek)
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
