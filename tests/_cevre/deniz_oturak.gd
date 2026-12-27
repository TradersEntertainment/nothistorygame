extends Node3D
## Kürekçi oturağa oturuyor mu: her "row" duruşundaki kişinin kaba etinin altı (CPU'da deri) ile altındaki oturak yüzünün farkı.
## Bölümlerin kurucuları _ready'siz çağrılır (alt sınıf); dünya kurulmaz.
var gruplar: Array = []

func _bol(yol: String) -> Node3D:
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/%s\"\nfunc _ready() -> void:\n\tpass\nfunc _process(_d: float) -> void:\n\tpass\nfunc _physics_process(_d: float) -> void:\n\tpass\nfunc _exit_tree() -> void:\n\tpass\n" % yol
	if s.reload() != OK:
		print("OTUR derlenmedi ", yol)
		return Node3D.new()
	var n: Node3D = s.new()
	add_child(n)
	return n

func _ekle(ad: String, kok: Node3D) -> void:
	kok.position = Vector3(0, 0, 0) if gruplar.is_empty() else Vector3(gruplar.size() * 60.0, 0, 0)
	gruplar.append([ad, kok])

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var c := _bol("chapter19o.gd")
	c._kayik(false)
	_ekle("19o", c)
	c = _bol("chapter19.gd")
	c._build_patrol()
	c.patrol.position = Vector3.ZERO
	c.patrol.visible = true
	c.patrol.process_mode = Node.PROCESS_MODE_INHERIT
	_ekle("19", c)
	c = _bol("chapter17.gd")
	c._galley(12.0, 1.35, Color.BROWN, Color.RED, true)
	_ekle("17kadirga", c)
	c = _bol("chapter17.gd")
	c._chain_skiff()
	_ekle("17kayik", c)
	c = _bol("chapter17.gd")
	c.player = Player.new()
	c._net_boat(Vector3.ZERO, Vector3(0, 0, -10))
	for p in c.find_children("*", "", true, false):
		if p is Person:
			p.look_target = null
	_ekle("17ag", c)
	c = _bol("chapter17o.gd")
	c._enemy(Vector3.ZERO, 9.0)
	_ekle("17o", c)
	var g := Node3D.new()
	add_child(g)
	SeaBattle.war_galley(g, Vector3.ZERO, 0.0, true)
	_ekle("29o38o", g)
	c = _bol("chapter33o.gd")
	c._build_boat()
	_ekle("33o", c)
	g = Node3D.new()
	add_child(g)
	var bt: Node3D = load("res://scripts/level/donanma.gd").kayik(g, Vector3.ZERO, 0.0, 1.0, Color.BROWN, Color.RED, {"kurek": false, "tohum": 3})
	var ad := Person.new({"coat": Color("3a5a6a"), "pants": Color("3a3a3a"), "hat": "none", "mustache": true})
	ad.set_meta("gderi_tip", "venedik_denizci")
	ad.position = load("res://scripts/acikdunya/kayik_yol.gd").KAYIKCI_YERI
	bt.add_child(ad)
	ad.set_activity("row")
	ad.rig.row_phase = Rig.ROW_REST
	_ekle("kayik_yol", g)
	c = _bol("level/galata.gd")
	c._build_rowboat()
	_ekle("galata", c)
	g = Node3D.new()
	add_child(g)
	Horn.kayiklar(g, [Transform3D.IDENTITY, Transform3D(Basis(), Vector3(4, 0, 0))])
	_ekle("horn", g)
	print("OTUR kuruldu ms=", Time.get_ticks_msec() - t0)
	for t in 24:
		await get_tree().create_timer(0.25).timeout
	for gr: Array in gruplar:
		_olc(gr[0], gr[1])
	# Kalabalıktaki (küreksiz pişen) kürekçinin elleri nerede: çizilen kürek oraya konur
	for tip: String in ["osm_isci", "venedik_denizci"]:
		var e := Person.new({"coat": Color.BROWN, "hat": "none"})
		e.set_meta("gderi_tip", tip)
		add_child(e)
		Crowd._pose(e, "row", 0)
		e.rig.row_phase = fmod(6.0 * 0.7, 1.0)
		for _t in 8:
			await get_tree().create_timer(0.25).timeout
			e.rig.row_phase = 0.2
		for gd in e.find_children("*", "", true, false):
			if "_zincir" in gd and "kisi" in gd and gd.skel:
				for z: Dictionary in gd._zincir:
					if z["tur"] == "kol":
						print("OTUR el %s %s %s" % [tip, z["yan"], (e.global_transform.affine_inverse() * (gd.skel.global_transform * gd.skel.get_bone_global_pose(z["kem"][2]).origin)).snapped(Vector3.ONE * 0.01)])
	print("OTUR bitti")
	get_tree().quit()


func _olc(ad: String, kok: Node3D) -> void:
	var kisiler: Array = []
	for p in kok.find_children("*", "", true, false):
		if p is Person and p.activity == "row" or p is Person and p.rig and p.rig.activity == "row":
			kisiler.append(p)
	# Teknenin üste bakan yüzleri (kişiler ve çoklu ağlar dışında)
	var ust: Array = []
	for m in kok.find_children("*", "GeometryInstance3D", true, false):
		var kisi := false
		var a: Node = m
		while a != kok and a != null:
			if a is Person or String(a.name).begins_with("Crowd"):
				kisi = true
				break
			a = a.get_parent()
		if kisi:
			continue
		var ms: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh else null
		if ms == null:
			continue
		var fa := ms.get_faces()
		var x: Transform3D = m.global_transform
		if m.has_meta("xforms"):      # kalaslar: çoklu ağın dönüşümleri görüntüsüzde okunamaz, kurucusu saklar
			fa = PackedVector3Array()
			var kb := ms.get_aabb()
			for t: Transform3D in m.get_meta("xforms"):      # her kalasın kutusunun altı yüzü (kalas ağı ayrıntılı: bellek yiyordu)
				for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
					for k: int in [0, 1, 2, 0, 2, 3]:
						fa.append(t * kb.get_endpoint(f[k]))
		var i := 0
		while i < fa.size():
			var A := x * fa[i]
			var B := x * fa[i + 1]
			var C := x * fa[i + 2]
			i += 3
			var n := (B - A).cross(C - A)
			if absf(n.y) < 0.8 * n.length() or n.length() < 1e-6:
				continue
			ust.append([A, B, C])
	if kisiler.is_empty():
		print("OTUR ", ad, " kisi YOK (kalabalik?) yuz=", ust.size())
	for p: Person in kisiler:
		var gd: Node = null
		for c in p.find_children("*", "", true, false):
			if "_zincir" in c and "kisi" in c:
				gd = c
		if gd == null or gd.skel == null:
			print("OTUR ", ad, " GDERI YOK ", p.position)
			continue
		var sk: Skeleton3D = gd.skel
		var kalca := -1
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b).to_lower()
			if kalca < 0 and ("hip" in bn or "pelvis" in bn):
				kalca = b
		if kalca < 0:
			kalca = 0
		var H := sk.global_transform * sk.get_bone_global_pose(kalca).origin
		var fx := p.global_transform.affine_inverse()
		var h := fx * H
		# Kaba etin altı: kalçanın 9 cm çevresinde, kalçadan aşağıdaki en alçak deri köşesi
		var alt := INF
		var arka := INF
		var on := -INF
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.skin == null or not mi.visible:
				continue
			var kp: Array = []
			for b in mi.skin.get_bind_count():
				var bi := mi.skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(mi.skin.get_bind_name(b))
				kp.append(sk.global_transform * sk.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
			for s in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				if ar[Mesh.ARRAY_BONES] == null:
					continue
				var bo = ar[Mesh.ARRAY_BONES]
				var wg = ar[Mesh.ARRAY_WEIGHTS]
				var nb: int = bo.size() / v.size()
				for i in range(0, v.size(), 2):
					var q := Vector3.ZERO
					for j in nb:
						var ww: float = wg[i * nb + j]
						if ww > 0.0:
							q += ww * ((kp[bo[i * nb + j]] as Transform3D) * v[i])
					var l := fx * q
					if absf(l.x - h.x) < 0.17 and l.y < h.y + 0.1 and l.y > h.y - 0.3:
						if absf(l.z - h.z) < 0.09:
							alt = minf(alt, l.y)
						arka = minf(arka, l.z)
						on = maxf(on, l.z)
		# Altındaki yüz: kalçanın ve 8 cm önünün altında, eti en çok 25 cm geçen en üst yüz
		var sat := "OTUR %-10s %-16s kalca y=%.2f z=%.2f etalt=%.2f arka=%.2f" % [ad, p.get_meta("gderi_model", p.get_meta("gderi_tip", "?")), h.y, h.z, alt, arka]
		for dz: float in [-0.12, 0.0, 0.12]:
			var P := p.global_transform * Vector3(h.x, 0, h.z + dz)
			var en := -INF
			for t: Array in ust:
				var y := _y(t, P)
				if y > en and y < H.y + 0.12:
					en = y
			sat += " | dz%+.2f yuz=%.2f fark=%+.2f" % [dz, en - p.global_position.y, alt - (en - p.global_position.y)]
		print(sat)


func _y(t: Array, P: Vector3) -> float:
	var a: Vector3 = t[0]
	var b: Vector3 = t[1]
	var c: Vector3 = t[2]
	var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(d) < 1e-9:
		return -INF
	var u := ((b.z - c.z) * (P.x - c.x) + (c.x - b.x) * (P.z - c.z)) / d
	var w := ((c.z - a.z) * (P.x - c.x) + (a.x - c.x) * (P.z - c.z)) / d
	if u < 0.0 or w < 0.0 or u + w > 1.0:
		return -INF
	return a.y * u + b.y * w + c.y * (1.0 - u - w)
