extends Node3D
## Duran el giysiye değiyor mu (ekransız): her kişide her dinlenme yeri zorlanır, elin deri noktalarının gövde yüzeyine uzaklığı ölçülür (kemiklerle
## bükülmüş gerçek ağ). en_yakin: elin gövdeye en yakın noktası (mm, eksi: kumaşın içinde); degen: 1 cm içindeki nokta sayısı; derin: en derin giriş (mm)
##   godot --headless --fixed-fps 30 res://tests/_cevre/el_degme.tscn -- [--kim=edison:fig_edi,nihat2,…] [--yer=kenar,bel,kusak,yan]
const KG := preload("res://scripts/npc/konus_govde.gd")
var kim: Array = ["nihat2", "fatih", "hikmet", "firuz", "edison:fig_edi", "tesla:fig_tes", "asker_yeniceri", "einstein", "sezar", "sokrates:fig_sok", "saniye2", "kadri"]
var yer: Array = ["kenar", "bel", "kusak", "yan", "kalp"]
var ks: Array = []
var ag := {}      # kişi sırası → [[ağ örneği, bağ → kemik, bağ pozu, yerler, normaller, kemikler, ağırlıklar, adet, el sınıfı]]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--yer="): yer = Array(a.substr(6).split(","))
	GameState.autotest = true
	KumOva.kur(self)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.2, 9)
	cam.current = true
	for i in kim.size():
		var b: PackedStringArray = String(kim[i]).split(":")
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", b[0])
		p.set_meta("no_chat", true)
		p.position = Vector3((i - kim.size() * 0.5) * 1.1, 0, 0)
		add_child(p)
		if b.size() > 1 and b[1].begins_with("fig_"):
			FigCostume._el_esyasi(b[1].substr(4), p)
		ks.append(p)
	await _bekle(90)
	for j in ks.size():
		_ag_al(j)
	for y: String in yer:
		for p in ks:
			var g = p.get_node_or_null("GDeri")
			if g == null:
				continue
			g._el_tur = 2
			g._din_yer = {"l": y, "r": "kenar" if g._ortulu() else "yan"} if g._tek != "l" else {"r": y}
			g._fxd_onde_durum = 1
			g._fxd_onde_kalan = 99.0
			for z: Dictionary in g._zincir:
				z["yan_ac"] = 1.0 if y == "yan" else 0.0
				z["yer_t"] = 99.0
		for tekrar in 3:
			await _bekle(70 if tekrar == 0 else 25)
			for p in ks:
				var g = p.get_node_or_null("GDeri")
				if g != null:
					for z: Dictionary in g._zincir:
						z["yer_t"] = 99.0
			for j in ks.size():
				var g = ks[j].get_node_or_null("GDeri")
				if g != null and (tekrar == 0 or tekrar == 2):
					_olc(j, "r" if g._tek == "l" else "l", y, tekrar)
	print("DEGME BITTI")
	OS.kill(OS.get_process_id())


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## 0: başka, 1: gövde, 2: Rig 'l' eli, 3: Rig 'r' eli
func _sinif(g, ad: String) -> int:
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol":
			var elk: String = g.skel.get_bone_name(z["kem"][2])
			var on := elk.substr(0, 2)
			if ad == elk or (ad.begins_with(on) and ["Thumb", "Index", "Middle", "Ring", "Pinky"].any(func(x): return x in ad)):
				return 2 if z["yan"] == "l" else 3
	for x: String in ["Hip", "Waist", "Spine", "Pelvis", "Thigh"]:
		if x in ad and not "Twist" in ad:
			return 1
	return 1 if "Thigh" in ad else 0


func _ag_al(j: int) -> void:
	var g = ks[j].get_node_or_null("GDeri")
	ag[j] = []
	if g == null:
		return
	for mi: MeshInstance3D in g.skel.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.skin == null or mi.mesh == null:
			continue
		var kem := PackedInt32Array()
		var pz := []
		var sn := PackedInt32Array()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = g.skel.find_bone(mi.skin.get_bind_name(b))
			kem.append(bi)
			pz.append(mi.skin.get_bind_pose(b))
			sn.append(_sinif(g, g.skel.get_bone_name(bi)) if bi >= 0 else 0)
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			if ar[Mesh.ARRAY_BONES] == null or ar[Mesh.ARRAY_NORMAL] == null:
				continue
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bo = ar[Mesh.ARRAY_BONES]
			var we = ar[Mesh.ARRAY_WEIGHTS]
			var n := int(bo.size() / maxi(v.size(), 1))
			var kl := PackedByteArray()
			for i in v.size():
				var en := 0
				for k in n:
					if we[i * n + k] > we[i * n + en]:
						en = k
				kl.append(sn[bo[i * n + en]])
			ag[j].append([mi, kem, pz, v, ar[Mesh.ARRAY_NORMAL], bo, we, n, kl])


func _nokta(g, a: Array, M: Array, i: int, nor: bool) -> Vector3:
	var o := Vector3.ZERO
	var n: int = a[7]
	for k in n:
		var w: float = a[6][i * n + k]
		if w > 0.0:
			var m: Transform3D = M[a[5][i * n + k]]
			o += (m.basis * (a[4][i] as Vector3) if nor else m * (a[3][i] as Vector3)) * w
	return o


func _olc(j: int, yan: String, y: String, t: int) -> void:
	var g = ks[j].get_node_or_null("GDeri")
	var ws: float = g.skel.global_basis.get_scale().x
	var el: Array = []
	var ms: Array = []
	for a: Array in ag[j]:
		var M := []
		for b in (a[1] as PackedInt32Array).size():
			M.append(g.skel.get_bone_global_pose(maxi(a[1][b], 0)) * (a[2][b] as Transform3D))
		ms.append(M)
		for i in (a[8] as PackedByteArray).size():
			if a[8][i] == (2 if yan == "l" else 3):
				el.append(_nokta(g, a, M, i, false) * ws)
	if el.is_empty():
		print("DEGME %s %s el yok" % [kim[j], y])
		return
	var kutu := AABB(el[0], Vector3.ZERO)
	for e: Vector3 in el:
		kutu = kutu.expand(e)
	kutu = kutu.grow(0.09)
	var gv: Array = []
	for q in ag[j].size():
		var a: Array = ag[j][q]
		for i in (a[8] as PackedByteArray).size():
			if a[8][i] == 1:
				var p := _nokta(g, a, ms[q], i, false) * ws
				if kutu.has_point(p):
					gv.append([p, _nokta(g, a, ms[q], i, true).normalized()])
	var en := INF
	var degen := 0
	var derin := 0.0
	for e: Vector3 in el:
		var u := INF
		var is_ := 0.0
		for v: Array in gv:
			var d := e.distance_squared_to(v[0])
			if d < u:
				u = d
				is_ = (e - (v[0] as Vector3)).dot(v[1])
		if u == INF:
			continue
		var yk := is_ if absf(is_) > 0.6 * sqrt(u) or sqrt(u) < 0.02 else sqrt(u) * signf(is_)
		en = minf(en, absf(yk) if yk > 0.0 else yk)
		if yk < 0.01:
			degen += 1
		derin = minf(derin, yk)
	print("DEGME %-18s %-6s t%d el=%d govde=%d en_yakin=%.0f mm degen=%d (%%%.0f) derin=%.0f mm din=%s ow=%.2f" % [kim[j], y, t, el.size(), gv.size(), en * 1000.0, degen, 100.0 * degen / el.size(), derin * 1000.0,
			g._din_yer, g._fxd_ow])
