extends Node3D
## tur8 tanı: okunan yaprak (Rig.hold_item read). Fatih, Hikmet, Nihat, Theodoros form ve mektubu okur; önden, 3/4, yandan
## ve omuz üstünden kare; BURIZ ve el ölçüleri.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/oku_kare.tscn --
##   kareler=<dizin> [kim=fatih,hikmet] [esya=form|letter|card]

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const Kesisim := preload("res://tests/_karakter/kesisim.gd")

const KISILER := {
	"fatih": [{"coat": Color("2a6a3a"), "hat": "turban"}, "SPK_FATIH"],
	"hikmet": [{"coat": Color("6a5a4a")}, "SPK_HIKMET"],
	"nihat": [{"coat": Color("6a6a6a"), "hat": "fedora", "face": "nihat", "mustache": true}, "SPK_NIHAT"],
	"theodoros": [{"coat": Color("4a3a6a")}, "SPK_THEODOROS"],
	"imparator": [{"coat": Color("6a2a4a")}, "SPK_EMPEROR"],
	"vlad": [{"coat": Color("4a2a2a")}, "SPK_VLAD"],
}

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _esya() -> Node3D:
	match _arg("esya", "form"):
		"letter":
			return Handover.letter_model()
		"card":
			# Bölüm 3'ün kartviziti gibi (chapter3._card_model): düğüm + yatık iki kutu (kart ve mavi şerit)
			var c := Node3D.new()
			Props.box(c, Vector3(0.09, 0.055, 0.003), Vector3.ZERO, Color("f7f3ea"), Vector3(90, 0, 0))
			Props.box(c, Vector3(0.09, 0.008, 0.0035), Vector3(0, 0.0005, -0.021), Color("2a4a8a"), Vector3(90, 0, 0))
			return c
	return Handover.form_model()


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "/tmp/oku_kare")
	DirAccess.make_dir_recursive_absolute(dir)
	_kam = Camera3D.new()
	add_child(_kam)
	var kisiler: Array = []
	var x := 0.0
	for ad: String in _arg("kim", "fatih,hikmet,nihat,theodoros").split(","):
		var k: Array = KISILER[ad]
		var s := Person.new(k[0])
		s.set_meta("spk", k[1])
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		add_child(s)
		s.position = Vector3(x, 0, 0)
		kisiler.append([ad, s])
		x += 4.0
	for i in 6:
		await get_tree().process_frame
	# esya=yok: eşyasız ayakta duruş (rahat el); yakın el kareleri yine çekilir
	for e: Array in kisiler:
		var s0: Person = e[1]
		if _arg("esya", "form") != "yok":
			await s0.receive_item(_esya(), s0.global_position + Vector3(0.9, 1.1, 0.3), true)
	for i in 90:
		await get_tree().process_frame
	for e: Array in kisiler:
		var s: Person = e[1]
		var g = s.get_node_or_null("GDeri")
		print("OKUKARE kisi=%s model=%s" % [e[0], str(g.ad) if g and g.giyili() else "YOK"])
		_olc(e[0], g, s)
		var p := s.global_position
		var ileri := s.global_basis.z
		var sag := s.global_basis.x
		await _cek(dir, "%s_on" % e[0], p + ileri * 1.6 + Vector3(0, 1.4, 0), p + Vector3(0, 1.2, 0))
		_olc(e[0] + "_sonra", g, s)
		if _arg("yakin") == "1" and g != null and g.giyili():
			var sk: Skeleton3D = g.skel
			var ri := sk.find_bone("R_Hand")
			var li := sk.find_bone("L_Hand")
			for pair in [["R", ri], ["L", li]]:
				if pair[1] < 0:
					continue
				var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(pair[1]).origin
				await _cek(dir, "%s_el%s_on" % [e[0], pair[0]], hp + ileri * 0.55 + Vector3(0, 0.1, 0), hp)
				await _cek(dir, "%s_el%s_ust" % [e[0], pair[0]], hp + Vector3(0, 0.55, 0) + ileri * 0.05, hp)
				await _cek(dir, "%s_el%s_dis" % [e[0], pair[0]], hp + sag * (0.5 if pair[0] == "L" else -0.5) + Vector3(0, 0.1, 0), hp)
		await _cek(dir, "%s_on34" % e[0], p + ileri * 1.3 - sag * 0.8 + Vector3(0, 1.5, 0), p + Vector3(0, 1.2, 0))
		await _cek(dir, "%s_yan" % e[0], p - sag * 1.5 + ileri * 0.4 + Vector3(0, 1.4, 0), p + Vector3(0, 1.2, 0))
		await _cek(dir, "%s_omuz" % e[0], p - ileri * 0.35 + sag * 0.25 + Vector3(0, 1.95, 0), p + ileri * 0.4 + Vector3(0, 1.15, 0))
		# Oyundaki yakın karenin yan açısı (YakinKare "yan") ve deri ile yaprağın kesişimi (iki el)
		var od := YakinKare._odak(s)
		await _cek(dir, "%s_yan2" % e[0], od + sag * 1.6 + ileri * 0.4 + Vector3(0, 0.2, 0), od)
		var hn: Node3D = s.rig._held
		var kit: Node3D = hn.get_child(0) if hn != null and hn.get_child_count() > 0 else null
		if kit != null and g != null and g.giyili():
			var kk: AABB = g._yaprak(kit)
			var kc: Vector3 = kit.global_transform * kk.get_center()
			var nl := Vector3.ZERO
			nl[kk.get_shortest_axis_index()] = 1.0
			var kn := (kit.global_basis * nl).normalized()
			var bi: int = g.skel.find_bone("Head")
			var bas: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(bi).origin if bi >= 0 else s.global_position + Vector3(0, 1.6, 0)
			var gz := (bas - kc)
			print("KARTGOZ kisi=%s uzak=%.2fm yuz_aci=%.0f kart_y=%.2f bas_y=%.2f" % [e[0], gz.length(), rad_to_deg(acos(absf(kn.dot(gz.normalized())))), kc.y - s.global_position.y, bas.y - s.global_position.y])
		if kit != null:
			print("KESISIM kisi=%s sag %s" % [e[0], Kesisim.olc(g, kit, "r")])
			print("KESISIM kisi=%s sol %s" % [e[0], Kesisim.olc(g, kit, "l")])
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.fov = 38.0
	_kam.global_position = goz
	_kam.look_at(hedef, Vector3.UP)
	_kam.current = true
	await get_tree().create_timer(0.5).timeout
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


## Parmak uçlarının yaprağa göre yeri: yaprak düzlemine işaretli uzaklık (+: okuyana bakan yüz tarafı) ve en yakın yan kenardan
## içeri uzaklık (cm)
func _olc(ad: String, g, s: Person) -> void:
	if g == null or not g.giyili():
		return
	var hn: Node3D = s.rig._held
	if hn == null or hn.get_child_count() == 0:
		print("OKUOLC %s esya yok" % ad)
		return
	var kit := hn.get_child(0) as Node3D
	var mi: MeshInstance3D = kit if kit is MeshInstance3D else kit.find_children("*", "MeshInstance3D", true, false)[0]
	var ab := mi.get_aabb()
	var xf := mi.global_transform
	var ni := ab.size.min_axis_index()
	var nl := Vector3.ZERO
	nl[ni] = 1.0
	var N := (xf.basis * nl).normalized()
	var goz := s.global_position + Vector3(0, 1.6, 0)
	var C := xf * ab.get_center()
	if N.dot(goz - C) < 0.0:
		N = -N
	var ax: Array = [0, 1, 2]
	ax.erase(ni)
	var skel: Skeleton3D = g.skel
	var gx := skel.global_transform
	print("OKUOLC %s yaprak=%s N=%s" % [ad, str(ab.size * xf.basis.get_scale()), str(N)])
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
		var out := " el=%s" % skel.get_bone_name(z["kem"][2])
		var b: Dictionary = z.get("kv_b", {})
		if not b.is_empty():
			# okuma çimdiği elde yazılan pozla aynı ara'yla (GDeri._oku_ara: dar çimdik açılır); dogal = ara 0
			var kal := (ab.size * xf.basis.get_scale()).abs()
			var ara: float = g._oku_ara(b, minf(kal.x, minf(kal.y, kal.z)))
			var cp: Dictionary = Kavrama.cimdik_poz(b, gx.basis.get_scale().x, ara)
			var cp0: Dictionary = Kavrama.cimdik_poz(b, gx.basis.get_scale().x)
			var u: Vector3 = cp["u"]
			var f0: Vector3 = b["f0"]
			out += " aralik=%.1fcm dogal=%.1fcm u_f0=%.0f yari=%.2f" % [float(cp["aralik"]) * gx.basis.get_scale().x * 100.0, float(cp0["aralik"]) * gx.basis.get_scale().x * 100.0, rad_to_deg(u.angle_to(f0)), Kavrama.parmak_yari(b) * 100.0]
		for f in ["Hand", "Thumb4", "Index4", "Index2", "Middle4", "Ring4", "Pinky4"]:
			var bi := skel.find_bone(y + f)
			if bi < 0:
				continue
			var w := gx * skel.get_bone_global_pose(bi).origin
			var yl := xf.affine_inverse() * w
			var ic := 1e9
			for a: int in ax:
				var yari := ab.size[a] * 0.5
				ic = minf(ic, yari - absf(yl[a] - ab.get_center()[a]))
			out += " %s(d=%.1f,ic=%.1f)" % [f, N.dot(w - C) * 100.0, ic * xf.basis.get_scale()[0] * 100.0]
		out += _bilek_olc(skel, z["kem"], y, N)
		out += _yelpaze_olc(skel, y)
		print("OKUOLC %s %s%s" % [ad, y, out])


## Parmak yelpazesi (pozda): avuç düzleminde işaret/yüzük/serçenin ortaya göre açısı (+ işaret tarafı; derece) ve işaret
## ile serçe uçlarının uzaklığı (cm). Dinlenmedeki yelpaze tools/model/parmak_topla.py ile aynı ölçü
func _yelpaze_olc(sk: Skeleton3D, y: String) -> String:
	var gp := func(n: String) -> Vector3:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y + n)).origin
	for n in ["Index1", "Index4", "Middle1", "Middle4", "Ring1", "Ring4", "Pinky1", "Pinky4"]:
		if sk.find_bone(y + n) < 0:
			return ""
	var f: Vector3 = ((gp.call("Middle4") as Vector3) - gp.call("Middle1")).normalized()
	var k: Vector3 = (gp.call("Index1") as Vector3) - gp.call("Pinky1")
	k = (k - f * k.dot(f)).normalized()
	var n := f.cross(k)
	var out := " yelpaze"
	for p in ["Index", "Ring", "Pinky"]:
		var d: Vector3 = (gp.call(p + "4") as Vector3) - gp.call(p + "1")
		d -= n * d.dot(n)
		out += " %s=%+.0f" % [p.substr(0, 1), rad_to_deg(atan2(d.dot(k), d.dot(f)))]
	out += " uc_IP=%.1fcm kivrim" % (((gp.call("Index4") as Vector3) - gp.call("Pinky4")).length() * 100.0)
	for p in ["Index", "Middle", "Ring", "Pinky"]:
		out += " %s=" % p.substr(0, 1)
		for j in [1, 2, 3]:
			var bi := sk.find_bone("%s%s%d" % [y, p, j])
			var q := sk.get_bone_rest(bi).basis.get_rotation_quaternion().inverse() * sk.get_bone_pose_rotation(bi)
			out += "%s%.0f" % ["" if j == 1 else "/", rad_to_deg(q.get_angle())]
	return out


## Bilek: ön kol (dirsek→bilek) ile el (bilek→orta parmak kökü) arası bükülme (avuca +) ve sapma (başparmak yanına +),
## dinlenmedeki açılardan farkı (derece; jest_kare._aci); başparmağın ucu ile işaretin yastığının (uç boğumunun %60'ı)
## yaprak düzlemindeki uzaklığı (cm; N yaprağın normali) ve başparmağın uç boğumunun (IP) bükülmesi (derece)
func _bilek_olc(sk: Skeleton3D, kem: Array, y: String, N: Vector3) -> String:
	var poz := _aci(sk, kem, y, false)
	var dn := _aci(sk, kem, y, true)
	var out := " bilek=%.0f sapma=%.0f (dinlenme %.0f/%.0f)" % [poz.x - dn.x, poz.y - dn.y, dn.x, dn.y]
	var gx := sk.global_transform
	var gp := func(n: String) -> Vector3:
		return gx * sk.get_bone_global_pose(sk.find_bone(y + n)).origin
	for n in ["Thumb2", "Thumb3", "Thumb4", "Index3", "Index4"]:
		if sk.find_bone(y + n) < 0:
			return out
	var tu: Vector3 = gp.call("Thumb4")
	var yas: Vector3 = (gp.call("Index3") as Vector3).lerp(gp.call("Index4"), 0.6)
	var dd := tu - yas
	dd -= N * dd.dot(N)
	var t2: Vector3 = gp.call("Thumb2")
	var t3: Vector3 = gp.call("Thumb3")
	out += " bas_isaret=%.1fcm bas_ip=%.0f" % [dd.length() * 100.0, rad_to_deg((t3 - t2).angle_to(tu - t3))]
	return out


## x: bükülme (avuç yönüne +), y: sapma (başparmak yönüne +); derece (jest_kare._aci)
func _aci(sk: Skeleton3D, kem: Array, y: String, dinlenme: bool) -> Vector2:
	var gp := func(i: int) -> Vector3:
		return (sk.get_bone_global_rest(i) if dinlenme else sk.get_bone_global_pose(i)).origin
	var mi := sk.find_bone(y + "Middle1")
	var ii := sk.find_bone(y + "Index1")
	var pi := sk.find_bone(y + "Pinky1")
	var ti := sk.find_bone(y + "Thumb1")
	if mi < 0 or ii < 0 or pi < 0:
		return Vector2(NAN, NAN)
	var dir: Vector3 = gp.call(kem[1])
	var bil: Vector3 = gp.call(kem[2])
	var f := (bil - dir).normalized()
	var h := ((gp.call(mi) as Vector3) - bil).normalized()
	var yanv := ((gp.call(ii) as Vector3) - (gp.call(pi) as Vector3)).normalized()
	# Avuç normali: el ekseni ile yan eksenin çarpımı, başparmak kökü avuç içine doğru önde
	var nv := h.cross(yanv).normalized()
	if ti >= 0 and ((gp.call(ti) as Vector3) - bil).dot(nv) < 0.0:
		nv = -nv
	var fh := f.dot(h)
	return Vector2(rad_to_deg(atan2(-f.dot(nv), fh)), rad_to_deg(atan2(-f.dot(yanv), fh)))
