extends Node3D
## 0.99.138 eşya tutma kareleri (sahibi: "oyunda hiç kimse eşyaları tutmuyor", 17e: Mehmed'in kitabı havada, kollar açık).
## Bebeğe bağlanan eşya yolları modelli kişide: koltuk altı (tuck), okuma (hold_item read), bağdaşta okuma (read_ground),
## yazma (write), yontma (whittle), yay (equip bow), tepsi (carry tray), bardak (emote sip), konuşma jesti (talking).
## Her kişi için tam boy (önden 3/4), sol/sağ yandan ve eşyanın yakın planı; ESYAELKARE satırı: eşya kutusuna en yakın
## elin (koltukta üst kolun) uzaklığı.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/esya_tutma_kare.tscn --
##   kareler=<dizin> [turler=a,b] [ek=sonra]

const GDeri := preload("res://scripts/npc/g_deri.gd")

## [ad, kişi kurulumu, spk ya da gderi_tip, eşya yolu, yakın plan yanı]
const TURLER := [
	["sehzade_koltuk", "cocuk", "SPK_SEHZADE", "tuck", "l"],
	["sehzade_koltuk_konusur", "cocuk", "SPK_SEHZADE", "tuck_talk", "l"],
	["sehzade_okur", "cocuk", "SPK_SEHZADE", "hold_read", "r"],
	["sehzade_yerde_okur", "cocuk", "SPK_SEHZADE", "read_ground", "r"],
	["vlad_yontar", "cocuk", "SPK_VLAD", "whittle", "r"],
	["radu_yay", "cocuk", "SPK_RADU", "bow", "l"],
	["katip_yazar", "yetiskin", "SPK_GURANI", "write", "r"],
	["halil_konusur", "yetiskin", "SPK_HALIL", "talk", "r"],
	["esnaf_tepsi", "yetiskin", "osm_esnaf", "tray", "r"],
	["esnaf_bardak", "yetiskin", "osm_esnaf", "sip", "r"],
]

var _kam: Camera3D
var _kisiler: Array = []


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _kitap() -> Node3D:
	var b := Node3D.new()
	Props.box(b, Vector3(0.2, 0.05, 0.27), Vector3.ZERO, Color("8a1c24"))
	Props.box(b, Vector3(0.19, 0.04, 0.005), Vector3(0, 0, 0.136), Color("efe6cf"))
	Props.box(b, Vector3(0.01, 0.052, 0.27), Vector3(-0.1, 0, 0), Color("c49a45"))
	return b


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/esya_tutma_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	var ek := _arg("ek", "sonra" if GDeri.acik() else "once")
	var secili := _arg("turler", "")
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var x := 0.0
	for t: Array in TURLER:
		if secili != "" and not t[0] in secili.split(","):
			continue
		var look := {"coat": Color("3a7a3a"), "robe": Color("4a8a4a"), "hat": "turban", "child": t[1] == "cocuk",
			"skin": Color("e0b08a")}
		if t[1] == "yetiskin":
			look = {"coat": Color("3a4a3a"), "robe": Color("3a4a3a"), "hat": "turban", "beard": true, "skin": Color("d9a07a")}
		var s := Person.new(look)
		if str(t[2]).begins_with("SPK_"):
			s.set_meta("spk", t[2])
		else:
			s.set_meta("gderi_tip", t[2])
		s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x, 0, 0)
		_kisiler.append([t, s])
		x += 5.0
	for i in 6:
		await get_tree().process_frame
	for e: Array in _kisiler:
		var t: Array = e[0]
		var s: Person = e[1]
		match str(t[3]):
			"tuck":
				s.tuck(_kitap())
			"tuck_talk":
				s.tuck(_kitap())
				s.talking = true
			"hold_read":
				s.hold_item(Items.open_book(), true)
			"read_ground", "whittle", "write":
				s.set_activity(t[3])
			"bow":
				s.equip("bow")
			"talk":
				s.talking = true
			"tray":
				s.carry("tray")
			"sip":
				pass
	for i in 60:
		await get_tree().process_frame
	for e: Array in _kisiler:
		var t: Array = e[0]
		var s: Person = e[1]
		var g := s.get_node_or_null("GDeri")
		var model := str(g.ad) if g and g.giyili() else "YOK"
		var p: Vector3 = s.global_position
		var ileri := s.global_basis.z
		var sol := -s.global_basis.x
		var boy := 1.1 if t[1] == "cocuk" else 1.4
		if str(t[3]) == "sip":
			(s.get("rig") as Rig).emote("sip")
			await get_tree().create_timer(0.35).timeout
		print("ESYAELKARE tur=%s model=%s %s" % [t[0], model, _olc(s, g)])
		await _cek(dir, "esya_%s_boy_%s" % [t[0], ek], p + ileri * 2.6 + s.global_basis.x * 1.1 + Vector3(0, boy, 0), p + Vector3(0, boy * 0.68, 0))
		await _cek(dir, "esya_%s_sol_%s" % [t[0], ek], p + sol * 2.4 + ileri * 0.5 + Vector3(0, boy * 0.85, 0), p + Vector3(0, boy * 0.62, 0))
		await _cek(dir, "esya_%s_sag_%s" % [t[0], ek], p - sol * 2.4 + ileri * 0.5 + Vector3(0, boy * 0.85, 0), p + Vector3(0, boy * 0.62, 0))
		var hedef := _esya_merkez(s)
		if hedef != Vector3.INF:
			var yon := (sol if t[4] == "l" else -sol) * 0.55 + ileri * 0.75 + Vector3(0, 0.15, 0)
			await _cek(dir, "esya_%s_yakin_%s" % [t[0], ek], hedef + yon, hedef)
		if str(t[3]) in ["talk", "tuck_talk"]:
			# Jestler zamanla değişir: üç an
			for k in 3:
				await get_tree().create_timer(1.1).timeout
				await _cek(dir, "esya_%s_jest%d_%s" % [t[0], k, ek], p + ileri * 2.6 + s.global_basis.x * 0.6 + Vector3(0, boy, 0), p + Vector3(0, boy * 0.68, 0))
	get_tree().quit()


## Kişinin bebeğine bağlı (kollar, gövde) görünür eşyaların ortak kutusunun merkezi
func _esya_merkez(s: Person) -> Vector3:
	var ab := _esya_kutu(s)
	return ab.get_center() if ab.size != Vector3.ZERO else Vector3.INF


func _esya_kutu(s: Person) -> AABB:
	var g := s.get_node_or_null("GDeri")
	var gizli: Array = g._gizli if g and g.giyili() else []
	var ab := AABB()
	var ilk := true
	var kokler: Array = []
	var rg: Rig = s.get("rig")
	for kk in [rg.arm_l, rg.arm_r, rg.elbow_l, rg.elbow_r, rg.body]:
		if kk:
			kokler.append(kk)
	for kk: Node3D in kokler:
		for c in kk.get_children():
			if not c is Node3D or String(c.name) in ["Wrist", "Baked", "GDeriModel"] or c in [rg.elbow_l, rg.elbow_r, rg.arm_l, rg.arm_r, rg.head]:
				continue
			for m in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				if mi.mesh == null or not mi.is_visible_in_tree() or gizli.has(mi):
					continue
				if g and g.giyili() and g.model.is_ancestor_of(mi):
					continue
				var la := mi.get_aabb()
				for i in 8:
					var w: Vector3 = mi.global_transform * la.get_endpoint(i)
					ab = AABB(w, Vector3.ZERO) if ilk else ab.expand(w)
					ilk = false
	return ab


func _olc(s: Person, g) -> String:
	if g == null or not g.giyili():
		return "esya_el=-"
	var ab := _esya_kutu(s)
	if ab.size == Vector3.ZERO:
		return "esya_el=yok"
	var gx: Transform3D = g.skel.global_transform
	var en := 1e9
	var kol := 1e9
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var el: Vector3 = gx * g.skel.get_bone_global_pose(z["kem"][2]).origin
		en = minf(en, el.clamp(ab.position, ab.end).distance_to(el))
		var a: Vector3 = gx * g.skel.get_bone_global_pose(z["kem"][0]).origin
		var b: Vector3 = gx * g.skel.get_bone_global_pose(z["kem"][1]).origin
		for i in 9:
			var q := a.lerp(b, i / 8.0)
			kol = minf(kol, q.clamp(ab.position, ab.end).distance_to(q))
	return "esya_el=%.3f esya_ustkol=%.3f esya_boy=%.2f,%.2f,%.2f katman=%d" % [en, kol, ab.size.x, ab.size.y, ab.size.z, g.katman()]


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.fov = 30.0 if ad.contains("_yakin_") else 40.0
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP)
	_kam.current = true
	# GDeri kameraya uzaklığı yarım saniyede bir ölçer (uzaktaki kişide kol yazılmaz): yaklaştıktan sonra bekle
	await get_tree().create_timer(0.6).timeout
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))
