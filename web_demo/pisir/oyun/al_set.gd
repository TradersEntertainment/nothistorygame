extends RefCounted
## AL_SET: bölümün gündüz sahnesinden set dökümü. Kareler (kişili, kişisiz), görünen ağlar (ham/set.bin), uzak halka (270 m ötesi),
## yer yüksekliği, ışık değerleri. Kurulum: `await a.al(o)` (o: ortak.gd; tanım: tanim/*.json "set", "kameralar", "halkalar").

var o


func capalar() -> void:
	var ch: Node = o.ch
	var sur = ch.sur
	var gun: Node3D = ch.gun
	o.bilgi["capa"] = {"dunya": Transform3D.IDENTITY, "top": gun.global_transform, "gedik": Transform3D(Basis.IDENTITY, sur.gedik()),
		"mil": (gun.get_node("Pivot") as Node3D).global_transform, "agiz": (gun.get_node("Pivot/Muzzle") as Node3D).global_transform,
		"siperlik": (gun.get_node("Screen") as Node3D).global_transform, "urban": (ch.urban as Node3D).global_transform}
	var s := {}
	for ad in ["teras_y", "ova_y", "hendek_z0", "hendek_z1", "dis_sur_z0", "dis_sur_z1", "dis_yol_y", "dis_yol_on_z", "gedik", "gedik_onu", "depo", "ova_z0", "dolgu_ust"]:
		if sur.has_method(ad) and sur.get_method_argument_count(ad) == 0:
			s[ad] = sur.call(ad)
	o.bilgi["sur"] = s
	var gc = ch.gun_crew
	var g := {}
	for ad in ["aim_spot", "aim_back", "aim_side", "supplies", "hit_radius", "tolerance", "design_elev", "pitch_min", "pitch_max", "yaw_limit", "help_from", "cam_geri", "cam_bekle", "load_radius", "ground_y"]:
		g[ad] = gc.get(ad)
	o.bilgi["top_isi"] = g
	var kisi := []
	for l: Array in [["topcu", ch.crew], ["urban", [ch.urban]], ["surda", ch.yikim.ustunde], ["surda_top", ch.yikim.topcu]]:
		for p in l[1]:
			if is_instance_valid(p):
				kisi.append({"ad": l[0], "yer": p.global_position, "yon": p.global_rotation.y})
	o.bilgi["kisi"] = kisi


## Kişiler, sürüler, parçacıklar, yazılar gizlenir; geri gelen liste gösterince eski hâle döner
func kisileri_gizle() -> Array:
	var l := []
	for n: Node3D in o.agac.root.find_children("*", "Node3D", true, false):
		if not n.visible:
			continue
		if n is GPUParticles3D or n is CPUParticles3D or n is Label3D or n is Sprite3D or (n is GeometryInstance3D or n.get_script() != null) and o.atlanir(n):
			n.visible = false
			l.append(n)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).material_override is ShaderMaterial and "b_kemik" in ((n as MultiMeshInstance3D).material_override as ShaderMaterial).shader.code:
			n.visible = false
			l.append(n)
	o.at()
	return l


func goster(l: Array) -> void:
	for n: Variant in l:
		if is_instance_valid(n):
			n.visible = true


## Yer yüksekliği ızgarası: betiğin bildirdiği zemin ve yukarıdan ışın (çarpışma)
func yukselti(ad: String) -> void:
	var y: Dictionary = o.tanim["set"]["yukselti"]
	var x0 := float(y["x"][0])
	var x1 := float(y["x"][1])
	var z0 := float(y["z"][0])
	var z1 := float(y["z"][1])
	var a := float(y["adim"])
	var en := int((x1 - x0) / a) + 1
	var boy := int((z1 - z0) / a) + 1
	var soz := PackedFloat32Array()
	var isin := PackedFloat32Array()
	for j in boy:
		for i in en:
			var x := x0 + i * a
			var z := z0 + j * a
			var t: float = o.ch.sur.dis_zemin_y(x, z)
			soz.append(t)
			isin.append(o.yer_y(Vector3(x, t, z), 25.0))
		if j % 40 == 0:
			await o.kare()
	var f: FileAccess = o.ac(o.HAM + "yukselti_%s.bin" % ad)
	f.store_var({"x0": x0, "z0": z0, "adim": a, "en": en, "boy": boy, "zemin": soz, "isin": isin})
	f.close()


## Uzak halka: bir noktadan çevreye bakışın `yakin` metreden ötesi, saydam arkalı resimler (birleştirme dışarıda: is/halka.py).
## Gök iki ayrı düz renkli küreyle örtülüp iki kez çekilir; ikisinin farkı saydamlıktır.
func halka(h: Dictionary) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	o.agac.root.add_child(vp)
	var c := Camera3D.new()
	c.near = float(h["yakin"])
	c.far = 5200.0
	c.fov = float(h.get("fov", 40.0))
	vp.add_child(c)
	c.current = true
	var k := {"kok": h["kok"], "yer": h["yer"], "bak": h["yer"], "fov": 60.0}
	var yer: Vector3 = o.nokta(h["kok"], h["yer"])
	if h.has("goz"):
		yer.y = maxf(o.ch.sur.dis_zemin_y(yer.x, yer.z), o.yer_y(yer, 25.0)) + float(h["goz"])
	o.kam.global_position = yer
	o.kam.current = true
	var kure := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 4600.0
	sm.height = 9200.0
	kure.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	kure.material_override = m
	kure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.agac.root.add_child(kure)
	kure.global_position = yer
	var gokler := []
	for n: Node3D in o.agac.root.find_children("*", "Node3D", true, false):
		if n.visible and n.get_script() != null and (n.get_script() as Script).resource_path.get_file() in ["sky_body.gd", "yildiz.gd"]:
			n.visible = false
			gokler.append(n)
	await o.bekle(0.8)
	var n_bak := int(h.get("bakis", 12))
	for i in n_bak:
		c.global_transform = Transform3D(Basis(Vector3.UP, -TAU * i / n_bak), yer)
		for r in 2:
			m.albedo_color = [Color(1, 0, 1), Color(0, 1, 0)][r]
			for q in 3:
				await o.agac.process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.save_png(o.HAM + "halka_%s_%02d_%d.png" % [h["ad"], i, r])
			o.at()
	(o.bilgi.get_or_add("halka", {}) as Dictionary)[h["ad"]] = {"yer": yer, "fov": c.fov, "yakin": c.near, "bakis": n_bak}
	goster(gokler)
	kure.queue_free()
	vp.queue_free()


func al(p_o, _k := {}) -> void:
	o = p_o
	var tn: Dictionary = o.tanim
	capalar()
	o.bilgi["isik_gunduz"] = o.isik_al()
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.agac.paused = true
	for k: Dictionary in tn["kameralar"]["gunduz"]:
		o.ch.gun.get_node("Screen").rotation.x = deg_to_rad(78.0) if k.get("siperlik_acik", true) else 0.0
		await o.cek(k, "oyun_kisili_")
	var gizli := kisileri_gizle()
	for k: Dictionary in tn["kameralar"]["gunduz"]:
		if k.get("yalniz_kisili", false):
			continue
		o.ch.gun.get_node("Screen").rotation.x = deg_to_rad(78.0) if k.get("siperlik_acik", true) else 0.0
		await o.cek(k)
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.biten("set_kare")
	# Döküm: siperlik kapalı (kendi yereliyle yazılır, sonra ayrı parça olur)
	o.ch.gun.get_node("Screen").rotation.x = 0.0
	o.kamera_koy(tn["kameralar"]["gunduz"][0])
	await o.bekle(0.6)
	goster(gizli)
	var d = o.dokum_ac("set")
	var t := Time.get_ticks_msec()
	for n: Node3D in o.gorunenler(o.agac.root):
		if is_instance_valid(n):
			d.dugum(n)
		if Time.get_ticks_msec() - t > 200:
			await o.agac.process_frame
			t = Time.get_ticks_msec()
			o.at()
	d.bitir("set")
	o.biten("set_dokum")
	await yukselti("0")
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.biten("set_yukselti")
	for h: Dictionary in tn["halkalar"].get("gunduz", []):
		await halka(h)
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.agac.paused = false
	o.biten("set")
