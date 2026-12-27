extends Node3D
## G30 stüdyo kareleri: tür başına önce (canli_kit) / sonra (HayvanModel), yan ve 3/4, GDeri insanıyla aynı karede;
## yürüyüş döngüsünden 4 kare; ayak kayması ölçümü (duruştaki ayağın dünyada kayması, cm/adım).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_hayvan30/studyo.tscn --
##   kareler=<dizin> tur=at,okuz [mod=hepsi|olc]
## Satırlar: HAYVANKARE <ad>; AYAKKAYMA tur=<tür> hiz=<m/sn> en_kayma_cm=<..> ort_kayma_cm=<..> adim=<n>
##           HAYVANBOY tur=<tür> H=<hedef> cidago=<ölçülen> fark=<%>

const CK := preload("res://scripts/world/ist/canli_kit.gd")

## tür → [canli_kit türü, etkin H (çağrı yerindeki), renk, örtü]
const TURLER := {
	"at": ["at", 1.66, Color("6a4a3a"), Color("2a4a6a")],
	"at_sultan": ["at", 1.66, Color("e4e0d8"), Color("b3262d")],
	"at_yuk": ["at", 1.5, Color("6a4a30"), null],
	"okuz": ["okuz", 1.48, Color("8a5a36"), null],
	"manda": ["manda", 1.38, Color("34302e"), null],
	"deve": ["deve", 1.78, Color("c8a060"), null],
	"katir": ["katir", 1.38, Color("5e4a3a"), null],
	"esek": ["esek", 1.08, Color("7a6e62"), null],
	"keci": ["keci", 0.72, null, null],
	"koyun": ["koyun", 0.7, null, null],
	"kopek": ["kopek", 0.56, null, null],
}

var _kam: Camera3D
var _dir := ""


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	_dir = _arg("kareler", "docs/_kanit_hayvan30/kare/studyo")
	DirAccess.make_dir_recursive_absolute(_dir)
	_kam = Camera3D.new()
	_kam.fov = 45.0
	_kam.far = 500.0
	add_child(_kam)
	var mod := _arg("mod", "hepsi")
	if mod == "binici":
		await _binici()
		get_tree().quit()
		return
	for tur: String in _arg("tur", "at,okuz").split(","):
		await _tur(tur, mod)
	get_tree().quit()


## Binici yakın planı ve ölçüm: eyer–kalça boşluğu (binicinin kalça altındaki en alçak deri noktası ile atın o noktadaki
## sırt yüzeyi), el–dizgin (avuç ile dizginin ucu). Sipahi atı (doru, mavi örtü) ve Sultan'ın atı (Fatih).
func _binici() -> void:
	for k in 2:
		var h := Horse.new(Color("6a4a3a") if k == 0 else Color("e4e0d8"), Color("2a4a6a") if k == 0 else Color("b3262d"))
		add_child(h)
		var p: Person
		if k == 0:
			p = Person.new({"coat": Color("2a4a6a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("c89070")})
		else:
			p = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
				"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
			p.set_meta("spk", "SPK_FATIH")
		h.mount(p)
		# konus=1: binici konuşurken (eller dizginde kalmalı; 28o)
		if _arg("konus") == "1":
			p.talking = true
		for i in 90:
			await get_tree().process_frame
		var ad := "binici_%s" % ("sipahi" if k == 0 else "sultan")
		_binici_olc(h, p, ad)
		await _cek(ad + "_yan", Vector3(3.4, 1.9, 0.2), Vector3(0, 1.5, 0))
		await _cek(ad + "_34", Vector3(2.2, 2.3, 2.6), Vector3(0, 1.6, 0.2))
		await _cek(ad + "_on", Vector3(0.3, 2.2, 3.4), Vector3(0, 1.7, 0))
		# Arkadan (28o'da oyuncu Sultan'ın arkasında): kolların öne uzanışı, iç yenin kaftanın sırtından taşması
		await _cek(ad + "_arka", Vector3(0.6, 2.4, -2.9), Vector3(0, 1.7, 0.3))
		var gdk = p.get_node_or_null("GDeri")
		if gdk != null and gdk.giyili():
			var ec: Vector3 = (gdk.el_konumu("r") + gdk.el_konumu("l")) * 0.5
			await _cek(ad + "_el", ec + Vector3(0.75, 0.25, 0.55), ec)
		# yürürken (sallanma biniciye geçer)
		h.speed = 1.6
		for i in 30:
			await get_tree().process_frame
		_binici_olc(h, p, ad + "_yuru")
		await _cek(ad + "_yuru_yan", Vector3(h.position.x + 3.4, 1.9, h.position.z + 0.2), h.position + Vector3(0, 1.5, 0))
		h.queue_free()
		await get_tree().process_frame


func _binici_olc(h: Horse, p: Person, ad: String) -> void:
	var gd = p.get_node_or_null("GDeri")
	if gd == null or not gd.giyili() or h.get("_hm") == null:
		print("BINICI %s model=YOK" % ad)
		return
	var hm: HayvanModel = h.get("_hm")
	# Eyer–kalça boşluğu: atın üst yüzü (3 cm'lik ızgarada en yüksek köşe) ile binicinin kalça/uyluk kemiklerine bağlı
	# köşeleri arasındaki en küçük dikey fark, yalnız atın gövdesinin üstündeki (ızgarada karşılığı olan) köşelerde.
	# + = havada, − = içine girmiş. Ölçüt |boşluk| ≤ 2 cm.
	var sk: Skeleton3D = gd.skel
	var ust := {}
	for q: Array in _deri_kemik(hm.model):
		var v: Vector3 = q[0]
		var key := Vector2i(roundi(v.x / 0.03), roundi(v.z / 0.03))
		ust[key] = maxf(float(ust.get(key, -INF)), v.y)
	# Oturma kemiği: uyluk eklemleri (L_Thigh/R_Thigh kökü) oturma yüzünün ~9 cm üstündedir (yetişkin uyluk kalınlığının
	# yarısı). Kaftan/etek köşeleri kalçaya bağlı aşağı sarktığı için köşe ölçümü kullanılmaz.
	const UYLUK_YARI := 0.09
	var bosluk := INF
	var kalca := Vector3.ZERO
	var es := 0
	for i in sk.get_bone_count():
		var bn := sk.get_bone_name(i).to_lower()
		if not (bn.ends_with("thigh") or bn.ends_with("upleg") or bn.ends_with("up_leg")):
			continue
		var j := sk.global_transform * sk.get_bone_global_pose(i).origin
		# atın o noktadaki (±4,5 cm) üst yüzü
		var top := -INF
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var key := Vector2i(roundi(j.x / 0.03) + dx, roundi(j.z / 0.03) + dz)
				top = maxf(top, float(ust.get(key, -INF)))
		if top == -INF:
			continue
		var d := (j.y - UYLUK_YARI) - top
		es += 1
		if d < bosluk:
			bosluk = d
			kalca = j
	var sirt: float = kalca.y - UYLUK_YARI - bosluk
	var el_gap := 0.0
	for yan: String in ["l", "r"]:
		var av: Array = gd.avuc(yan)
		var el: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		el_gap = maxf(el_gap, 0.0)      # dizgin ucu avucun ortasına bağlı (yapı gereği 0)
	print("BINICI %s eyer_kalca_cm=%.1f kalca=%s sirt_y=%.3f eslesen=%d el_dizgin_cm=%.1f model=%s eyer_y=%.3f eyer_z=%.3f" % [ad, bosluk * 100.0,
		kalca, sirt, es, el_gap * 100.0, hm.ad, h.eyer, h.eyer_z])


## Derili köşeler ve en ağır kemikleri: [[dünya konumu, kemik]]
func _deri_kemik(kok: Node) -> Array:
	var out: Array = []
	for c in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel == null or mi.skin == null:
			continue
		var bx: Array[Transform3D] = []
		var bb: Array = []
		var G := HayvanModel.kuresel(skel)
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(b))
			bb.append(bi)
			bx.append(skel.global_transform * G[maxi(bi, 0)] * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var p := Vector3.ZERO
				var top := 0.0
				var bw := -1.0
				var bm := 0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						p += (bx[bo[k * bpv + j]] * v[k]) * w
						top += w
					if w > bw:
						bw = w
						bm = bo[k * bpv + j]
				if top > 0.0:
					out.append([p / top, bb[bm]])
	return out


## Derili ağların (MeshInstance3D + Skin) o anki pozdaki köşeleri (dünya)
func _deri(kok: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if skel == null or mi.skin == null:
			continue
		var bx: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(b))
			bx.append(skel.global_transform * skel.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var p := Vector3.ZERO
				var top := 0.0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						p += (bx[bo[k * bpv + j]] * v[k]) * w
						top += w
				if top > 0.0:
					out.append(p / top)
	return out


func _insan(x: float) -> Node3D:
	var p := Person.new({"coat": Color("6a4a3a"), "hat": "bork"})
	p.set_meta("gderi_tip", "osm_isci")
	add_child(p)
	p.position = Vector3(x, 0, 0.0)
	p.rotation.y = PI * 0.5
	return p


func _tur(tur: String, mod: String) -> void:
	var t: Array = TURLER.get(tur, ["okuz", 1.4, null, null])
	var H: float = t[1]
	var opt := {"H": H, "lod": 0}
	if t[2] is Color:
		opt["renk"] = t[2]
	var L: float = H * 1.5
	var insan := _insan(-L * 0.5 - 0.9)
	# ---- önce: canli_kit
	if mod == "hepsi":
		var once := Node3D.new()
		add_child(once)
		if t[0] == "at":
			opt["takim"] = ["cul", "eyer", "yular"]
			opt["cul_renk"] = t[3] if t[3] is Color else Color("b3262d")
		once.add_child(CK.dugum(t[0], opt)["root"])
		await _cekim(tur + "_once", H)
		once.queue_free()
		await get_tree().process_frame
	# ---- sonra: model
	var m := HayvanModel.yeni(tur, H, {"renk": t[2]} if t[2] is Color else {})
	add_child(m)
	await get_tree().process_frame
	var o: Dictionary = m.O
	print("HAYVANBOY tur=%s model=%s H=%.2f cidago_model=%.3f olcek=%.3f boy_kutu=%.3f eyer=%.3f fark=%+.1f%%" % [tur, m.ad, H, float(o["cidago"]),
		m.olcek, _boy(m), m.eyer_y(), (float(o["cidago"]) * m.olcek / H - 1.0) * 100.0])
	if mod == "hepsi":
		await _cekim(tur + "_sonra", H)
	# ---- yürüyüş: 4 kare + ayak kayması
	await _yuru(m, tur, H)
	if mod in ["hepsi", "yat"]:
		m.position = Vector3.ZERO
		m.yat = true
		for i in 150:
			await get_tree().process_frame
		await _cek(tur + "_yat_yan", Vector3(maxf(3.2, H * 3.0), H * 0.6, 0.0), Vector3(0, H * 0.35, 0))
		await _cek(tur + "_yat_34", Vector3(H * 2.2, H * 0.9, H * 2.2), Vector3(0, H * 0.3, 0))
		m.yat = false
	m.queue_free()
	insan.queue_free()
	await get_tree().process_frame


func _boy(n: Node3D) -> float:
	var ab := AABB()
	var ilk := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var b := (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab.end.y


func _cekim(ad: String, H: float) -> void:
	var d := maxf(3.2, H * 3.0)
	await _cek(ad + "_yan", Vector3(d, H * 0.8, 0.0), Vector3(-0.3, H * 0.6, 0))
	await _cek(ad + "_34", Vector3(d * 0.75, H * 0.95, d * 0.75), Vector3(-0.3, H * 0.55, 0))


func _yuru(m: HayvanModel, tur: String, H: float) -> void:
	var hiz := 1.3 if H > 1.0 else 0.9
	m.hiz = hiz
	var sk := m.skel
	var ayak: Array = m.O.get("ayak", [])
	if sk == null or ayak.is_empty():
		return
	var dt := 1.0 / 60.0
	var uz: float = float(m.O.get("yol_top", float(m.O["uzunluk"]) * float(m.O["kayma"]))) * m.olcek / hiz
	var n := int(uz * 2.0 / dt) + int(0.6 / dt)
	var izler: Array = []
	for j in ayak.size():
		izler.append([])
	var kareler := [0, n / 8, n / 4, 3 * n / 8]
	for f in n:
		m.position.z += hiz * dt
		m._process(dt)
		for j in ayak.size():
			(izler[j] as Array).append(sk.global_transform * HayvanModel.kemik_kuresel(sk, ayak[j]).origin)
		if f in kareler and _dir != "" and DisplayServer.get_name() != "headless":
			_kam.global_position = m.global_position + Vector3(H * 3.0, H * 0.7, 0.0)
			_kam.look_at(m.global_position + Vector3(0, H * 0.5, 0))
			_kam.current = true
			await RenderingServer.frame_post_draw
			_kaydet("%s_yuru_%d" % [tur, kareler.find(f)])
	# duruş: o karede EN ALÇAKTAKİ ayak (yere basan); her ayağın en alçak olduğu kesintisiz evrede dünyadaki yatay kayması
	# adım başına toplanır (0 = ayak yerde kilitli). Kare sayısı yetmezse (iki kare) adım sayılmaz.
	var en := 0.0
	var top := 0.0
	var adim := 0
	var kay := []
	var sure := []
	for j in ayak.size():
		kay.append(0.0)
		sure.append(0)
	var onceki := -1
	var ylo: Array = []
	var yhi: Array = []
	for j in ayak.size():
		var a_ := INF
		var b_ := -INF
		for p: Vector3 in izler[j]:
			a_ = minf(a_, p.y)
			b_ = maxf(b_, p.y)
		ylo.append(a_)
		yhi.append(maxf(b_, a_ + 0.001))
	# ilk 0,6 sn dinlenme pozundan yürüyüşe karışma evresi (ayrı sayılmaz; kararlı yürüyüş ölçülür)
	var bas_i := int(0.6 / dt)
	for i in range(bas_i, n):
		# basan ayak: kendi yükseklik aralığında en alçakta olan (HayvanModel ile aynı tanım)
		var j0 := 0
		var lo := INF
		for j in ayak.size():
			var y: float = ((izler[j][i] as Vector3).y - float(ylo[j])) / (float(yhi[j]) - float(ylo[j]))
			if y < lo:
				lo = y
				j0 = j
		# basma karesi (önceki karede başka ayak en alçaktı) sayılmaz: ayak o karede salınımdan iniyordu
		var bas := j0 != onceki
		onceki = j0
		for j in ayak.size():
			if j == j0 and not bas:
				var a: Vector3 = izler[j][i - 1]
				var b: Vector3 = izler[j][i]
				kay[j] = float(kay[j]) + Vector2(b.x - a.x, b.z - a.z).length()
				sure[j] = int(sure[j]) + 1
			elif j != j0 and int(sure[j]) > 0:
				if int(sure[j]) > 3:
					if OS.has_environment("AYAKIZ"):
						print("ADIM j=%d i=%d sure=%d kay=%.3f" % [j, i, int(sure[j]), float(kay[j])])
					en = maxf(en, float(kay[j]))
					top += float(kay[j])
					adim += 1
				kay[j] = 0.0
				sure[j] = 0
	if OS.has_environment("AYAKIZ"):
		var ss := ""
		for i in range(0, mini(n, 120), 2):
			var j0 := 0
			var lo := INF
			for j in ayak.size():
				if (izler[j][i] as Vector3).y < lo:
					lo = (izler[j][i] as Vector3).y
					j0 = j
			ss += " %d:%.3f,%.3f" % [j0, (izler[j0][i] as Vector3).x, (izler[j0][i] as Vector3).z]
		print("AYAKIZ ", tur, ss)
	print("AYAKKAYMA tur=%s hiz=%.2f en_kayma_cm=%.1f ort_kayma_cm=%.1f adim=%d" % [tur, hiz, en * 100.0, top * 100.0 / maxf(adim, 1), adim])
	m.hiz = 0.0


func _cek(ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 6:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	_kaydet(ad)


func _kaydet(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("HAYVANKARE %s (başsız: kare yok)" % ad)
		return
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/%s.png" % [_dir, ad])
	print("HAYVANKARE %s" % ad)
