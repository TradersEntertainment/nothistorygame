extends Node3D
## tur8 tanı: okunan yaprak (Rig.hold_item read). Fatih, Hikmet, Nihat, Theodoros form ve mektubu okur; önden, 3/4, yandan
## ve omuz üstünden kare; BURIZ ve el ölçüleri.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_karakter/oku_kare.tscn --
##   kareler=<dizin> [kim=fatih,hikmet] [esya=form|letter|card|letter12|vlad|gazete|tezkire|yok]

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const Kesisim := preload("res://tests/_karakter/kesisim.gd")

const KISILER := {
	"fatih": [{"coat": Color("2a6a3a"), "hat": "turban"}, "SPK_FATIH"],
	"hikmet": [{"coat": Color("6a5a4a")}, "SPK_HIKMET"],
	"nihat": [{"coat": Color("6a6a6a"), "hat": "fedora", "face": "nihat", "mustache": true}, "SPK_NIHAT"],
	"theodoros": [{"coat": Color("4a3a6a")}, "SPK_THEODOROS"],
	"imparator": [{"coat": Color("6a2a4a")}, "SPK_EMPEROR"],
	"vlad": [{"coat": Color("4a2a2a")}, "SPK_VLAD"],
	"lutfi": [{"coat": Color("3a6b3a"), "hat": "turban"}, "SPK_LUTFI"],
	"s2026e": [{"coat": Color("3a3a4a")}, ""],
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
		"letter12":
			# chapter12._letter_model(false) gibi: 24 × 32 cm, mühürlü (Fatih 12. bölümde okur)
			var n := Node3D.new()
			Props.box(n, Vector3(0.24, 0.004, 0.32), Vector3.ZERO, Color("efe2c4"))
			for k in 6:
				Props.box(n, Vector3(0.17 - (k % 2) * 0.03, 0.002, 0.008), Vector3(-0.01, 0.003, -0.1 + k * 0.035), Color("4a3a2a"))
			Props.cyl(n, 0.028, 0.01, Vector3(0, 0.006, 0.11), Color("a8182a"), Vector3.ZERO, 12)
			Props.strip_outlines(n)
			return n
		"vlad":
			# Edirne 1443: Vlad'ın okuduğu 20 × 27 cm kâğıt
			var pv := Node3D.new()
			Props.box(pv, Vector3(0.2, 0.004, 0.27), Vector3.ZERO, Color("f7f3ea"))
			Props.box(pv, Vector3(0.2, 0.0045, 0.035), Vector3(0, 0.001, -0.11), Color("2a4a8a"))
			return pv
		"gazete":
			# 1977/2026 figüranlarının gazetesi (36 × 26 × 1 cm)
			var pg := Node3D.new()
			Props.box(pg, Vector3(0.36, 0.26, 0.01), Vector3.ZERO, Color("f4f1ea"))
			return pg
		"tezkire":
			var pt := Node3D.new()
			var tez := Items.build("tezkire")
			pt.add_child(tez)
			tez.rotation_degrees = Vector3(-90, 0, 0)
			tez.scale = Vector3.ONE * 0.8
			Props.strip_outlines(pt)
			return pt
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
		if k[1] != "":
			s.set_meta("spk", k[1])
		else:
			s.set_meta("gderi_tip", "s2026_erkek")
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		add_child(s)
		s.position = Vector3(x, 0, 0)
		kisiler.append([ad, s])
		x += 4.0
	for i in 6:
		await get_tree().process_frame
	# bas_yaw=<rad>: eşya alınmadan önce baş o yana bakınıyor (oyunda rastgele bakınma ya da oyuncuya bakış; okurken baş
	# kâğıda dönmeli, BASBAKIS)
	if _arg("bas_yaw") != "":
		for e: Array in kisiler:
			var r0 = (e[1] as Person).rig
			r0._look_yaw = float(_arg("bas_yaw"))
			r0._look_pitch = 0.0
			r0._look_t = 1000.0
		for i in 60:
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
		_yan2_olc(e[0], g, s, od + sag * 1.6 + ileri * 0.4 + Vector3(0, 0.2, 0))
		_bas_olc(e[0], g, s)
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
	_yuk_olc(ad, g, s, mi, ab)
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
		out += _avuc_olc(skel, y, xf, ab, N, ni)
		out += _yelpaze_olc(skel, y)
		print("OKUOLC %s %s%s" % [ad, y, out])


## Avucun yaprağa göre duruşu: avuç normalinin (başparmak kökü yanı) yatayın üstündeki açısı (avuc_yuk, derece), avuç
## ortasının (bilek ile dört parmak kökünün ortası) yan kenarın dışındaki uzaklığı (avuc_yan, cm; + kâğıdın yanında) ve alt
## kenarın üstündeki yüksekliği (avuc_alt, cm; eksi: kâğıdın altında). inceleme14 ve w17 sınaması ("tepsi"): önden avucu
## yukarı açık el alt köşenin altında, kâğıdı alttan taşıyor gibi; yan kenarı kavrayan el kâğıdın yanında (avuc_yan > 0),
## alt kenarın üstünde. tepsi=1: avuç ortası alt kenarın altında ve kâğıdın yanından içeride, ya da avuç 35°'den çok yukarı
func _avuc_olc(sk: Skeleton3D, y: String, xf: Transform3D, ab: AABB, N: Vector3, ni: int) -> String:
	var gx := sk.global_transform
	var gp := func(n: String) -> Vector3:
		return gx * sk.get_bone_global_pose(sk.find_bone(y + n)).origin
	for n in ["Hand", "Index1", "Middle1", "Ring1", "Pinky1", "Thumb1"]:
		if sk.find_bone(y + n) < 0:
			return ""
	var pc: Vector3 = ((gp.call("Hand") as Vector3) + gp.call("Index1") + gp.call("Middle1") + gp.call("Ring1") + gp.call("Pinky1")) / 5.0
	var nv: Vector3 = ((gp.call("Middle1") as Vector3) - gp.call("Hand")).cross((gp.call("Index1") as Vector3) - gp.call("Pinky1")).normalized()
	if ((gp.call("Thumb1") as Vector3) - gp.call("Hand")).dot(nv) < 0.0:
		nv = -nv
	var sc := xf.basis.get_scale()
	var C := xf * ab.get_center()
	var ui := -1
	var en_u := -1.0
	for a in 3:
		if a == ni:
			continue
		var v := Vector3.ZERO
		v[a] = 1.0
		var w := (xf.basis * v).normalized()
		if absf(w.y) > en_u:
			en_u = absf(w.y)
			ui = a
	var uv := Vector3.ZERO
	uv[ui] = 1.0
	var Uw := (xf.basis * uv).normalized()
	if Uw.y < 0.0:
		Uw = -Uw
	var Mw := N.cross(Uw).normalized()
	var yari_u := ab.size[ui] * sc[ui] * 0.5
	var yari_m := ab.size[3 - ni - ui] * sc[3 - ni - ui] * 0.5
	var q := pc - C
	var yan := absf(q.dot(Mw)) - yari_m
	var alt := q.dot(Uw) + yari_u
	var ayuk := rad_to_deg(asin(clampf(nv.y, -1.0, 1.0)))
	var tepsi := (alt < 0.0 and yan < 0.0) or ayuk > 35.0
	return " avuc_yuk=%.0f avuc_yan=%.1f avuc_alt=%.1f tepsi=%d" % [ayuk, yan * 100.0, alt * 100.0, 1 if tepsi else 0]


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


## Okunan yaprağın ve kolların yüksekliği (yere göre, m): baş kemiği; kol başına omuz, dirsek, el, ön kolun eğimi (derece,
## yukarı +), elin ve dirseğin omuzdan önde uzaklığı; yaprağın üst ve alt kenarı, ortası, ortasının omuzların ortasından
## önde uzaklığı. Okunan form kemer hizasındaydı (inceleme15: kâğıt ortası 1,25, alt kenar kemerin altında)
func _yuk_olc(ad: String, g, s: Person, mi: MeshInstance3D, ab: AABB) -> void:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var y0 := s.global_position.y
	var wp := func(i: int) -> Vector3:
		return gx * sk.get_bone_global_pose(i).origin
	var out := "OKUYUK %s" % ad
	var ust := -INF
	var alt := INF
	for i in 8:
		var q := mi.global_transform * ab.get_endpoint(i)
		ust = maxf(ust, q.y)
		alt = minf(alt, q.y)
	var bi: int = sk.find_bone("Head")
	if bi >= 0:
		out += " bas=%.3f" % ((wp.call(bi) as Vector3).y - y0)
	var ileri := s.global_basis.z.normalized()
	var omz := Vector3.ZERO
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var y := sk.get_bone_name(z["kem"][2]).substr(0, 2)
		var o: Vector3 = wp.call(z["kem"][0])
		var d: Vector3 = wp.call(z["kem"][1])
		var e: Vector3 = wp.call(z["kem"][2])
		omz += o * 0.5
		var f := e - d
		# Dirseğin omuzdan dışa (kendi yanına) uzaklığı (m): "tavuk kanadı" / "kol çok açık" denetimi
		var dis_y := s.global_basis.x.normalized() * signf((o - s.global_position).dot(s.global_basis.x))
		out += " %s omuz=%.3f dirsek=%.3f el=%.3f onkol_egim=%.0f el_on=%.3f dirsek_on=%.3f dirsek_dis=%.3f" % [y, o.y - y0, d.y - y0, e.y - y0,
			rad_to_deg(asin(clampf(f.normalized().y, -1.0, 1.0))), (e - o).dot(ileri), (d - o).dot(ileri), (d - o).dot(dis_y)]
	out += " kagit_ust=%.3f kagit_alt=%.3f kagit_orta=%.3f kagit_on=%.3f" % [ust - y0, alt - y0, (ust + alt) * 0.5 - y0,
		((mi.global_transform * ab.get_center()) - omz).dot(ileri)]
	print(out)


## Yandan (oyundaki "3yan" açısı, kam: kameranın yeri) yakın elin yaprağa göre duruşu (cm): yaprağın elin en alçak
## noktasının altında kalan boyu (alt_tasma; yaprağın düzlemindeki yukarı yön boyunca) ve en yüksek noktasının üstünde
## kalan boyu (ust_tasma), dört parmağın uçlarının yaprak düzlemine işaretli uzaklığı (uc_dik; + okuyana bakan yüz yanı),
## parmak boğumlarının (başparmak dışında) düzleme dik yayılımı (kalinlik: yumruk kalın, yaprağın ardına yatan el ince) ve
## elin dış kenardan dışarı taşması (dis). inceleme15 (10a/12 Fatih ve Nihat 3yan, iki puanlayıcı 5–6): "kâğıt yumruğun
## içinden şiş gibi geçiyor"
func _yan2_olc(ad: String, g, s: Person, kam: Vector3) -> void:
	if g == null or not g.giyili():
		return
	var hn: Node3D = s.rig._held
	if hn == null or hn.get_child_count() == 0:
		return
	var kit := hn.get_child(0) as Node3D
	var mi: MeshInstance3D = kit if kit is MeshInstance3D else kit.find_children("*", "MeshInstance3D", true, false)[0]
	var ab := mi.get_aabb()
	var xf := mi.global_transform
	var sc := xf.basis.get_scale()
	var ni := ab.size.min_axis_index()
	var C := xf * ab.get_center()
	var nl := Vector3.ZERO
	nl[ni] = 1.0
	var N := (xf.basis * nl).normalized()
	var goz := s.global_position + Vector3(0, 1.6, 0)
	if N.dot(goz - C) < 0.0:
		N = -N
	# Düzlemde yukarıya en yakın eksen (Uw) ve öbürü (Mw)
	var ui := -1
	var en_u := -1.0
	for a in 3:
		if a == ni:
			continue
		var v := Vector3.ZERO
		v[a] = 1.0
		var w := (xf.basis * v).normalized()
		if absf(w.y) > en_u:
			en_u = absf(w.y)
			ui = a
	var uv := Vector3.ZERO
	uv[ui] = 1.0
	var Uw := (xf.basis * uv).normalized()
	if Uw.y < 0.0:
		Uw = -Uw
	var Mw := N.cross(Uw).normalized()
	var yari_u := ab.size[ui] * sc[ui] * 0.5
	var yari_m := ab.size[3 - ni - ui] * sc[3 - ni - ui] * 0.5
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	# Yakın el: kameraya yakın el kemiği
	var yak := ""
	var en_d := INF
	for y in ["R_", "L_"]:
		var hi := sk.find_bone(y + "Hand")
		if hi < 0:
			continue
		var dd := (gx * sk.get_bone_global_pose(hi).origin).distance_to(kam)
		if dd < en_d:
			en_d = dd
			yak = y
	if yak == "":
		return
	var alt := INF
	var ust := -INF
	var dmin := INF
	var dmax := -INF
	var dis := -INF
	var isr := signf((gx * sk.get_bone_global_pose(sk.find_bone(yak + "Hand")).origin - C).dot(Mw))
	var uc := ""
	for p in ["Hand", "Thumb1", "Thumb2", "Thumb3", "Thumb4", "Index1", "Index2", "Index3", "Index4", "Middle1", "Middle2",
			"Middle3", "Middle4", "Ring1", "Ring2", "Ring3", "Ring4", "Pinky1", "Pinky2", "Pinky3", "Pinky4"]:
		var bi := sk.find_bone(yak + p)
		if bi < 0:
			continue
		var w := gx * sk.get_bone_global_pose(bi).origin
		var q := w - C
		alt = minf(alt, q.dot(Uw))
		ust = maxf(ust, q.dot(Uw))
		dis = maxf(dis, q.dot(Mw) * isr - yari_m)
		if not p.begins_with("Thumb") and p != "Hand":
			dmin = minf(dmin, q.dot(N))
			dmax = maxf(dmax, q.dot(N))
		if p.ends_with("4") and not p.begins_with("Thumb"):
			uc += "%s%.1f" % ["" if uc == "" else "/", q.dot(N) * 100.0]
	print("YAN2OLC kisi=%s yakin=%s alt_tasma=%.1f ust_tasma=%.1f uc_dik=%s kalinlik=%.1f dis=%.1f" % [ad, yak.substr(0, 1),
		(alt + yari_u) * 100.0, (yari_u - ust) * 100.0, uc, (dmax - dmin) * 100.0, dis * 100.0])


## Okuyanın başı yaprağa bakıyor mu: baş kemiğinin dinlenmeden dönmesiyle gövdenin önü, yaprağın ortasına yönle arası açı
## (derece) ve bu yönün gövdeye göre yana dönüşü (yaw, derece; + kişinin soluna). inceleme15 10a_nihat_oku_1on34: baş yana,
## kameraya dönüktü
func _bas_olc(ad: String, g, s: Person) -> void:
	if g == null or not g.giyili():
		return
	var hn: Node3D = s.rig._held
	if hn == null or hn.get_child_count() == 0:
		return
	var sk: Skeleton3D = g.skel
	var bi := sk.find_bone("Head")
	if bi < 0:
		return
	var gx := sk.global_transform
	var ileri := s.global_basis.z.normalized()
	var Rh := sk.get_bone_global_pose(bi).basis.orthonormalized() * sk.get_bone_global_rest(bi).basis.orthonormalized().inverse()
	var on := (gx.basis.orthonormalized() * (Rh * (gx.basis.orthonormalized().inverse() * ileri))).normalized()
	var kit := hn.get_child(0) as Node3D
	var mi: MeshInstance3D = kit if kit is MeshInstance3D else kit.find_children("*", "MeshInstance3D", true, false)[0]
	var C := mi.global_transform * mi.get_aabb().get_center()
	var bp := gx * sk.get_bone_global_pose(bi).origin
	var sag := s.global_basis.x.normalized()
	print("BASBAKIS kisi=%s aci=%.0f yaw=%.0f egim=%.0f" % [ad, rad_to_deg(on.angle_to((C - bp).normalized())),
		rad_to_deg(atan2(on.dot(sag), on.dot(ileri))), rad_to_deg(asin(clampf(on.y, -1.0, 1.0)))])
