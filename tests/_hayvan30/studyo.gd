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
	for tur: String in _arg("tur", "at,okuz").split(","):
		await _tur(tur, mod)
	get_tree().quit()


func _insan(x: float) -> Node3D:
	var p := Person.new({"coat": Color("6a4a3a"), "hat": "bork"})
	p.set_meta("gderi_tip", "osm_halk")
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
	var uz: float = float(m.O["uzunluk"]) * float(m.O["kayma"]) * m.olcek / hiz
	var n := int(uz * 2.0 / dt)
	var izler: Array = []
	for j in ayak.size():
		izler.append([])
	var kareler := [0, n / 8, n / 4, 3 * n / 8]
	for f in n:
		m.position.z += hiz * dt
		m._process(dt)
		sk.force_update_all_bone_transforms() if sk.has_method("force_update_all_bone_transforms") else null
		for j in ayak.size():
			(izler[j] as Array).append(sk.global_transform * sk.get_bone_global_pose(ayak[j]).origin)
		if f in kareler and _dir != "":
			_kam.global_position = m.global_position + Vector3(H * 3.0, H * 0.7, 0.0)
			_kam.look_at(m.global_position + Vector3(0, H * 0.5, 0))
			_kam.current = true
			await RenderingServer.frame_post_draw
			_kaydet("%s_yuru_%d" % [tur, kareler.find(f)])
	# duruş: ayağın en alçak %15'inde; ardışık duruş karelerinde dünyadaki yatay kayma, adım başına toplam
	var en := 0.0
	var top := 0.0
	var adim := 0
	for j in ayak.size():
		var iz: Array = izler[j]
		var lo := INF
		var hi := -INF
		for p: Vector3 in iz:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
		var lim := lo + (hi - lo) * 0.15
		var kay := 0.0
		var ici := false
		for i in range(1, iz.size()):
			var a: Vector3 = iz[i - 1]
			var b: Vector3 = iz[i]
			if a.y <= lim and b.y <= lim:
				kay += Vector2(b.x - a.x, b.z - a.z).length()
				ici = true
			elif ici:
				en = maxf(en, kay)
				top += kay
				adim += 1
				kay = 0.0
				ici = false
	print("AYAKKAYMA tur=%s hiz=%.2f en_kayma_cm=%.1f ort_kayma_cm=%.1f adim=%d" % [tur, hiz, en * 100.0, top * 100.0 / maxf(adim, 1), adim])
	m.hiz = 0.0


func _cek(ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_kaydet(ad)


func _kaydet(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("HAYVANKARE %s (başsız: kare yok)" % ad)
		return
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/%s.png" % [_dir, ad])
	print("HAYVANKARE %s" % ad)
