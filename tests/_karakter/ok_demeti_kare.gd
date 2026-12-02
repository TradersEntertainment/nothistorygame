extends Node3D
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
## Ok demeti karesi (Blades.ok_demeti): eski demet (önce) ile yenisi yan yana, yakın plan; Bölüm 0/26'daki gibi kolun
## altında taşınan iki demet (birinci kişi); Bölüm 26 ok deposu (kapak üstü ve yana yaslı demetler).
## Kullanım: godot --path . res://tests/_karakter/ok_demeti_kare.tscn -- kareler=<dizin>
## Satır: OKDEMETIKARE <dosya>

var _kam: Camera3D


func _arg(k: String, v: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.trim_prefix(k + "=")
	return v


## 0.99.136'daki demet (karşılaştırma için birebir kopya)
func _eski(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var am := Assault.arrow_mesh()
	for k in 18:
		var a := k * 2.4
		var r := 0.02 + (k % 3) * 0.022
		var mi := MeshInstance3D.new()
		mi.mesh = am
		n.add_child(mi)
		mi.position = Vector3(cos(a) * r, sin(a) * r, (k % 4) * 0.02 - 0.03)
		mi.rotation.z = a
	for z: float in [-0.18, 0.2]:
		Props.cyl(n, 0.075, 0.035, Vector3(0, 0, z), Color("8a7048"), Vector3(90, 0, 0), 10)
	return n


func _cek(ad: String, dir: String) -> void:
	for i in 8:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var f := "%s/okdemeti_%s.png" % [dir, ad]
	img.save_png(f)
	print("OKDEMETIKARE ", f)


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/okdemeti_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	# Yan yana, yerde (yarıçap kadar yukarıda): solda eski, sağda yeni
	var e := _eski(self)
	e.position = Vector3(-0.35, 0.09, 0)
	e.rotation = Vector3(0, 0.5, 0)
	var y := BattleExtras.arrow_bundle(self)
	y.position = Vector3(0.35, Blades.DEMET_R, 0)
	y.rotation = Vector3(0, 0.5, 0)
	# Ok deposu (Bölüm 26'nın kurulumu birebir: gerçek sandık, yanında yığın, uca yaslı üç demet)
	var W := Vector3(4.0, 0, 0)
	var dr := Blades.DEMET_R
	var eg := 0.3
	var sandik := GModel.koy(self, "esya_ok_sandigi", W, 0.0, {"uyum": "boy", "boy": 0.55, "kat": "ahsap", "gomme": 0.02})
	print("OKDEMETIKARE sandik=", sandik != null)
	# Sandığın dış hattı kalkar: demetler, mızraklar ve karakter modelleriyle tek görsel dil (Fable ikinci tur)
	for n: Node in (sandik.find_children("*", "MeshInstance3D", true, false) if sandik != null else []):
		var gm := n as MeshInstance3D
		for si in gm.mesh.get_surface_count():
			var sm := gm.get_surface_override_material(si) as BaseMaterial3D
			if sm != null and sm.next_pass != null:
				sm = sm.duplicate() as BaseMaterial3D
				sm.next_pass = null
				gm.set_surface_override_material(si, sm)
	var ux := 0.534
	for k in 5:
		var bd := BattleExtras.arrow_bundle(self)
		var ust := k >= 3
		var z := (float(k) - 1.0) * dr * 2.0 if not ust else (float(k) - 3.5) * dr * 2.0
		var yy := dr + (dr * sqrt(3.0) if ust else 0.0)
		bd.position = W + Vector3(-ux - 0.1 - 0.48, yy, z)
		bd.rotation = Vector3(0, PI * 0.5, k * 1.3)
	# Öbür uçta üç demetlik ikinci yığın (altta iki, üstte bir; uçlar sandığa dönük). Sandığın gövdesi alçak (kenar
	# 0,255 m, kalkık kapak 0,53): uca yaslanan demetin ağırlık merkezi dayanağın üstünde kalıp içeri devrilirdi
	for k in 3:
		var bd := BattleExtras.arrow_bundle(self)
		var ust := k == 2
		bd.position = W + Vector3(ux + 0.1 + 0.48, dr + (dr * sqrt(3.0) if ust else 0.0), 0.0 if ust else (k * 2.0 - 1.0) * dr)
		bd.rotation = Vector3(0, -PI * 0.5, k * 2.1)
	for i in 30:
		await get_tree().process_frame
	_kam.global_position = Vector3(0.0, 0.55, 1.25)
	_kam.look_at(Vector3(0, 0.06, 0), Vector3.UP)
	await _cek("yanyana", dir)
	_kam.global_position = Vector3(0.62, 0.18, 0.42)
	_kam.look_at(Vector3(0.38, Blades.DEMET_R, 0.12), Vector3.UP)
	await _cek("yakin", dir)
	_kam.global_position = W + Vector3(1.2, 1.35, 2.3)
	_kam.look_at(W + Vector3(-0.3, 0.3, 0), Vector3.UP)
	await _cek("depo", dir)
	_kam.global_position = W + Vector3(1.75, 0.5, 0.9)
	_kam.look_at(W + Vector3(0.9, 0.1, 0), Vector3.UP)
	await _cek("depo_yan", dir)
	_kam.global_position = W + Vector3(-1.0, 0.45, 0.75)
	_kam.look_at(W + Vector3(-0.9, 0.08, 0), Vector3.UP)
	await _cek("yigin", dir)
	# Birinci kişi: kamera göz hizasında, demetler Bölüm 0'daki gibi kolun altında (kamera çocuğu)
	_kam.fov = 75.0
	_kam.global_position = Vector3(-6.0, 1.6, 0)
	_kam.rotation = Vector3.ZERO
	for ad: String in ["tasima_eski", "tasima"]:
		var c := Node3D.new()
		c.position = Vector3(0.32, -0.5, -0.75)
		c.rotation = Vector3(0.2, 0.9, 0.35)
		_kam.add_child(c)
		for k in 2:
			var bd := _eski(c) if ad == "tasima_eski" else BattleExtras.arrow_bundle(c)
			bd.position = Vector3(k * 0.14, -k * 0.05, k * 0.06)
		Props.strip_outlines(c)
		await _cek(ad, dir)
		c.queue_free()
	get_tree().quit()
