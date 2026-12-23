extends Node3D
## garaj_kare2.tscn -- out=<dizin> : altı kamera, floresan sabit (SONUK=1: titreyip söndüğü an). YALNIZ=oyuncu,sag… KISISIZ=1: Hikmet yok. DISARI=1: kapı yarım açık.
## Kameralar tests/_cevre/garaj_kare.gd ile aynı; fazladan yakın bakışlar (y_…).
const K := {"y_koli2": [Vector3(3.85, 1.0, 2.75), Vector3(2.9, 0.35, 2.3)], "y_koli": [Vector3(1.7, 1.0, 2.9), Vector3(3.4, 0.4, 2.35)], "y_ayak": [Vector3(-0.95, 0.10, 1.05), Vector3(-0.40, 0.10, 0.33)], "y_ayak2": [Vector3(0.45, 1.62, 1.75), Vector3(-0.38, 0.0, 0.33)], "oyuncu": [Vector3(0, 1.62, 2.3), Vector3(0, 1.3, -1.6)], "hikmet": [Vector3(0.45, 1.62, 1.75), Vector3(-0.6, 1.25, 0.2)], "sol": [Vector3(-0.6, 1.62, 1.6), Vector3(-3.4, 1.15, -0.8)],
	"sag": [Vector3(0.8, 1.62, 0.6), Vector3(3.4, 1.35, -1.2)], "panel": [Vector3(0.75, 1.6, 0.35), Vector3(1.6, 1.0, -1.1)], "kapi": [Vector3(-1.2, 1.62, -0.6), Vector3(0.4, 0.9, 3.6)],
	"y_ayna": [Vector3(2.5, 1.6, 1.5), Vector3(3.9, 1.3, 1.95)], "y_tezgah": [Vector3(-2.2, 1.6, 0.2), Vector3(-3.4, 1.0, -0.2)], "y_raf": [Vector3(2.4, 1.6, 0.1), Vector3(3.8, 1.3, 0.2)], "y_kol": [Vector3(0.3, 1.5, 1.5), Vector3(0.0, 0.3, 3.0)],
	"a_ic": [Vector3(3.70, 1.45, 1.95), Vector3(1.79, 1.42, 2.92)], "y_kose": [Vector3(-2.2, 1.6, 1.4), Vector3(-3.4, 1.0, 3.0)], "arka": [Vector3(0.6, 1.62, -0.3), Vector3(-0.6, 1.3, 3.0)], "ac_b": [Vector3(0.0, 0.55, 3.6), Vector3(-0.55, 1.3, 0.35)], "cerceve": [Vector3(-1.9, 1.6, -1.2), Vector3(-2.6, 1.8, -3.0)], "yuz": [Vector3(-0.25, 1.56, 1.05), Vector3(-0.53, 1.5, 0.36)]}

const POZLAR := [[Vector3.UP, 0.55], [Vector3.RIGHT, -0.95], [Vector3.BACK, 0.6]]
var POZ := POZLAR.map(func(p): return Basis(p[0], p[1]))

func _ready() -> void:
	seed(int(OS.get_environment("TOHUM")) if OS.has_environment("TOHUM") else 2)      # konuşma planı rastgele: kareler tekrarlanabilsin
	var out := "/root/is/k0/kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var g := Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	var h := Hikmet.new()
	h.position = Vector3(-0.55, 0, 0.35)
	h.rotation.y = 0.25
	add_child(h)
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	var sonuk := OS.get_environment("SONUK") == "1"
	g._flicker_t = 1e9
	g.fluoro_light.light_energy = 0.35 if sonuk else 1.3
	g.fluoro_tube.material_override = Props.mat(Color("e8f4ff"), 0.3 if sonuk else 2.5)
	for i in 12:
		await get_tree().process_frame
	# Isınma: kişinin duruş geçişleri gerçek kare hızında otursun (--fixed-fps 60 ile; çizimsiz). ISIN = kare sayısı
	if OS.has_environment("ISIN"):
		get_viewport().disable_3d = true
		var sk: Skeleton3D = null
		for n in h.find_children("*", "Skeleton3D", true, false):
			if (n as Skeleton3D).find_bone("L_Foot") >= 0:
				sk = n
		for i in int(OS.get_environment("ISIN")):
			await get_tree().process_frame
			if OS.has_environment("ISIN_OLC") and i % 20 == 0 and sk:
				var a := h.global_transform.affine_inverse() * sk.global_transform
				var f := func(b: String) -> Vector3: return a * sk.get_bone_global_pose(sk.find_bone(b)).origin
				var l: Vector3 = f.call("L_Foot")
				var r: Vector3 = f.call("R_Foot")
				var k: Vector3 = f.call("Head")
				print("ISIN %d  sol(%.2f %.2f) sag(%.2f %.2f) bas(%.2f %.2f) ara %.2f" % [i, l.x, l.z, r.x, r.z, k.x, k.z, l.x - r.x])
		get_viewport().disable_3d = false
	# Temas gölgeleri wip/isik36'nın dosyalarıyla (temas_golge.gd, temas_esya.gd: yalnız bu küçük projede durur, birleşmede isik.gd bağlar)
	var tg: Node = null
	if ResourceLoader.exists("res://scripts/npc/temas_golge.gd"):
		tg = (load("res://scripts/npc/temas_golge.gd") as GDScript).new()
		add_child(tg)
		for n in h.find_children("*", "", true, false):
			if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("g_deri.gd"):
				tg.ekle(n)
		for l in g.find_children("*", "Light3D", true, false):
			if (l is OmniLight3D or l is SpotLight3D) and not (l as Light3D).shadow_enabled and (l as Light3D).light_cull_mask & 1:
				tg.lambalar.append(l)
		print("TEMAS kisi=", tg._kisi.size(), " lamba=", tg.lambalar.size())
		if OS.has_environment("ISIN"):      # garaj ayak altı lekesini hafifletmek için düğümü en geç 2,5 sn'de bir arar
			get_viewport().disable_3d = true
			for i in 170:
				await get_tree().process_frame
			get_viewport().disable_3d = false
			var tn := get_tree().root.find_child("Temas", true, false) as GeometryInstance3D
			print("KARE TEMAS hafif=", tn != null and tn.material_override != null)
	# Dış hat taraması (GARAJ2_ek2 madde 1): görünen ağların hiçbirinde ikinci geçiş kalmamalı
	var hat: Array[String] = []
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var ml: Array = [mi.material_override, mi.material_overlay]
		for i in mi.mesh.get_surface_count():
			ml.append(mi.get_active_material(i))
		for m in ml:
			if m != null and (m as Material).next_pass != null and not String(g.get_path_to(mi)) in hat:
				hat.append(String(g.get_path_to(mi)))
				print("KARE HATLI ", g.to_local(mi.global_position), " ", mi.mesh, " ", mi.get_aabb().size, " ", m)
	print("KARE DISHAT gorunur next_pass=", hat.size(), " ", hat)
	var ek := "_sonuk" if sonuk else ("_acik" if g.outside else ("_bos" if OS.get_environment("KISISIZ") == "1" else ""))
	var goz := Node3D.new()
	add_child(goz)
	for k in OS.get_environment("YALNIZ").split(","):
		h.visible = k in ["hikmet", "oyuncu", "yuz", "ac_b", "y_ayak", "y_ayak2", "y_koli"] and OS.get_environment("KISISIZ") != "1"
		c.global_position = K[k][0]
		c.look_at(K[k][1])
		# Kişili karelerde oyundaki konuşma anı (bölüm 3, D3_H_17: oyuncuya bakar, planlı el hareketi); JEST = kaçıncı kare, 0: bekleme duruşu
		var jk := int(OS.get_environment("JEST")) if OS.has_environment("JEST") else 120
		if h.visible and jk > 0:
			goz.position = c.global_position
			h.look_target = goz
			h.talking = true
			if h.rig.has_method("_jplan_metin"):
				h.rig.call("_jplan_metin", tr("D3_H_17"), 9.0, "D3_H_17")
			get_viewport().disable_3d = true
			for i in jk:
				await get_tree().process_frame
			get_viewport().disable_3d = false
		if OS.get_environment("TOZSUZ") == "1":
			for n in g.find_children("*", "CPUParticles3D", true, false):
				(n as Node3D).visible = false
		if OS.has_environment("NOKTA"):      # NOKTA=x,y : ekranın o noktasına düşen küçük ağlar ve toz zerreleri
			var np := OS.get_environment("NOKTA").split_floats(",")
			for n in get_tree().root.find_children("*", "VisualInstance3D", true, false):
				var vi := n as VisualInstance3D
				if not vi.is_visible_in_tree() or vi is Light3D:
					continue
				var kt := vi.global_transform * vi.get_aabb()
				if not c.is_position_behind(kt.get_center()) and c.unproject_position(kt.get_center()).distance_to(Vector2(np[0], np[1])) < 25.0:
					print("KARE NOKTA ", vi.get_path(), " ", kt, " kat=", vi.layers)
		for i in 4:
			await get_tree().process_frame
			for q in 3:      # halkalar her karede aynı anda dursun (turlar karşılaştırılabilsin); açılar oyunda geçilen açılar
				g.rings[q].transform.basis = POZ[q]
			if tg:
				for id in g.items:
					for m in (g.items[id]["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
						tg.esya.aday(m, c.global_position)
				await get_tree().physics_frame
				for q in 3:
					tg.guncelle(0.25)
		await RenderingServer.frame_post_draw
		if OS.has_environment("NOKTA"):
			for ay: Mirror in g.find_children("*", "Mirror", true, false):
				ay._vp.get_texture().get_image().save_png("%s/%s_aynaici.png" % [out, k])
		get_viewport().get_texture().get_image().save_jpg("%s/%s%s.jpg" % [out, k, ek], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
