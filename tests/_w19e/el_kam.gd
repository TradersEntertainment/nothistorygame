extends Node3D
## W19E (w18 A bos_kol + AV el_kam'dan): boşta/konuşan kişilerin kolu ve eli (GDeri katman 1/2) — ölçü + kare.
## timeout 300 xvfb-run -a -s "-screen 0 1600x900x24" godot --path <proj> --rendering-driver opengl3 --resolution 1600x900
##   --fixed-fps 30 res://tests/_w19e/el_kam.tscn -- modeller=fatih,nihat2,... [sure=20] [kare=<dizin>] [pencere=3.0,9.5]
##   [kam=on,arka] [konus=5,8] [seri=1] [icinde=30] [bosluk=30] [emote=3.0:surprise,7.0:wave] [yakin=1] [kn=24] [sivil=1]
## Her kare kişi başına: anim, w2, kol başına abd (omuz->bilek koronal açı, + dışa), uab (üst kol), dir (dirsek), hv (göğse
## göre el hızı m/s), bsap/bsag (bilek koronal/sagital sapma), bab/bui (başparmak-el ekseni açısı, uç-işaret boğumu cm).
## EK: dt kare başına (sabit adım 15/30 fps); emote= anlarında Person.emote; elin dünyada kare başı yer değiştirmesi (cm, EK_EL);
## yerdeki ayağın dünya yatay kayması (cm, AYAK_OZET); yakin=1: kişi başına iki el yakın görüntüsü (SubViewport, pencerede).
var _kam: Camera3D
var _kisiler: Array = []   # [ad, Person]
var _onceki := {}
var _t := 0.0
var _kare := 0
var _ozet := {}
var _kam_d := 5.0
var _kamlar: Array = []

## W18AV: kam=on|arka (pencere başına, virgüllü); odak=<y> (m) ve fov ile kalça/el yüksekliğine yakınlaşma
func _kam_ayarla(tur: String) -> void:
	var oy := float(_arg("odak", "0.95"))
	var ky := float(_arg("kamy", "1.0"))
	var z := _kam_d if tur != "arka" else -_kam_d
	_kam.position = Vector3(0, ky, z)
	_kam.look_at(Vector3(0, oy, 0), Vector3.UP)


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "7")))
	KumOva.kur(self)
	_kam = Camera3D.new()
	add_child(_kam)
	var adlar := _arg("modeller", "fatih,nihat2").split(",")
	var ara := float(_arg("ara", "1.0"))
	var x0 := -ara * (adlar.size() - 1) * 0.5
	for i in adlar.size():
		var m := adlar[i]
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", m)
		if _arg("sivil") == "1":
			s.set_meta("gderi_sivil", true)   # asker modelini giyen sivil (iç oğlanı: EN 1,15)
		s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x0 + i * ara, 0, 0)
		_kisiler.append([m, s])
	var gen := ara * adlar.size()
	_kam.fov = float(_arg("fov", "30"))
	var d := maxf(gen * 0.5 / tan(deg_to_rad(_kam.fov * 0.5 * 16.0 / 9.0)) * 1.05, 4.2)
	_kam_d = d
	_kam_ayarla("on")
	_kam.current = true
	var sure := float(_arg("sure", "20"))
	var pencere: Array = []
	if _arg("pencere") != "":
		pencere = Array(_arg("pencere").split_floats(","))
	var gecis: Array = []
	if _arg("gecis") != "":
		gecis = Array(_arg("gecis").split_floats(","))
	var kn := int(_arg("kn", "24"))
	var dir := _arg("kare")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var seri := _arg("seri") == "1"
	var zorla_anim := _arg("anim")
	var dt := 1.0 / 30.0
	var pk := -1     # pencere kare sayacı
	var pi := -1
	var emoteler: Array = []
	for es in _arg("emote").split(",", false):
		emoteler.append([float(es.get_slice(":", 0)), es.get_slice(":", 1), false])
	if _arg("yakin") == "1":
		_yakin_kur()
	while _t < sure:
		await get_tree().process_frame
		dt = get_process_delta_time() if get_process_delta_time() > 0.0 else 1.0 / 30.0
		_t += dt
		_kare += 1
		for em: Array in emoteler:
			if not em[2] and _t >= float(em[0]):
				em[2] = true
				for e: Array in _kisiler:
					(e[1] as Person).emote(str(em[1]))
				print("EK_EMOTE t=%.3f %s" % [_t, em[1]])
		if _arg("konus") != "":
			var kw := _arg("konus").split_floats(",")
			for e: Array in _kisiler:
				var kon := _t >= kw[0] and _t < kw[1]
				if (e[1] as Node).get("talking") != kon:
					(e[1] as Node).set("talking", kon)
					print("AV_KONUS t=%.3f %s %s" % [_t, e[0], str(kon)])
		for e: Array in _kisiler:
			var g = (e[1] as Node).get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			if zorla_anim != "" and g._anim != zorla_anim and g._w2 <= 0.0:
				g._anim = zorla_anim
				g._bos_t = 999.0
				g.ap.play(zorla_anim)
			for gt in gecis:
				if absf(_t - float(gt)) < dt * 0.5:
					g._bos_t = 0.0
					print("BK_GECIS t=%.3f %s" % [_t, e[0]])
		var satir := _olc_hepsi(dt)
		_ek_olc(emoteler)
		if _arg("bosluk") != "" and _kare % int(_arg("bosluk")) == 0:
			for e: Array in _kisiler:
				var g2 = (e[1] as Node).get_node_or_null("GDeri")
				if g2 != null and g2.giyili():
					print("BK_BOSLUK t=%.3f %s %s %s" % [_t, e[0], g2._anim, _bosluk(g2)])
		if _arg("icinde") != "" and _kare % int(_arg("icinde")) == 0:
			for e: Array in _kisiler:
				var g3 = (e[1] as Node).get_node_or_null("GDeri")
				if g3 != null and g3.giyili():
					print("AV_ICINDE t=%.3f %s %s %s" % [_t, e[0], g3._anim, _icinde(g3)])
		if seri:
			print("BK t=%.3f%s" % [_t, satir])
		if dir != "" and DisplayServer.get_name() != "headless":
			if pk < 0:
				for j in pencere.size():
					if j > pi and _t >= float(pencere[j]):
						pi = j
						pk = 0
						if _arg("kam") != "":
							var kl := _arg("kam").split(",")
							_kam_ayarla(kl[mini(j, kl.size() - 1)])
						break
			if pk >= 0:
				if pk % 2 == 0:
					_yakin_izle()
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.save_jpg(dir.path_join("p%d_%02d.jpg" % [pi, pk / 2]), 0.9)
					for yv: Array in _yakinlar:
						var yi := (yv[2] as SubViewport).get_texture().get_image()
						if yi != null and not yi.is_empty():
							yi.save_jpg(dir.path_join("y%d_%s_%s_%02d.jpg" % [pi, yv[0], yv[1], pk / 2]), 0.92)
					print("BK_KARE p%d_%02d t=%.3f%s" % [pi, pk / 2, _t, satir])
				pk += 1
				if pk >= kn * 2:
					pk = -1
	for e: Array in _kisiler:
		var o: Dictionary = _ozet.get(e[0], {})
		if o.is_empty():
			print("BK_OZET %s GIYILMEDI" % e[0])
			continue
		var s := "BK_OZET %-14s" % e[0]
		for k in ["L_abd", "R_abd", "L_uab", "R_uab", "L_dir", "R_dir", "L_hv", "R_hv"]:
			var a: Array = (o.get(k, []) as Array).duplicate()
			a.sort()
			if a.is_empty():
				continue
			s += " %s=%.1f/%.1f/%.1f/%.1f" % [k, a[0], a[a.size() / 2], a[int(a.size() * 0.99)], a[a.size() - 1]]
		s += " sicra(hv>0.5)=%d anim=%s" % [int(o.get("sicra", 0)), ",".join(o.get("anims", []))]
		print(s)
		# Ayak: yerdeki (en alçak yüksekliğinin 1,5 cm içinde) ayağın dünya yatay kayması, katman 1 / katman 2 (cm, cm/sn)
		var ay := "AYAK_OZET %-14s" % e[0]
		for k in ["k1", "k2"]:
			for f in ["L", "R"]:
				var top := float(o.get("ay_%s_%s" % [k, f], 0.0))
				var sn := float(o.get("ay_%s_t" % k, 0.0))
				ay += " %s_%s=%.1fcm(%.2fcm/sn)" % [k, f, top, top / maxf(sn, 1e-3)]
		print(ay)
		var em: Array = o.get("em", [])
		for x: Array in em:
			print("EK_EMOTE_OZET %-14s %s tepe_kare=%.1fcm t=%.3f (lock=%d w2=%.2f) son_kare=%.1fcm" % [e[0], x[0], x[1], x[2], x[3], x[4], x[5]])
	get_tree().quit()


## EK ölçü: elin dünyada kare başı yer değiştirmesi (emote penceresinde tepe ve kilit bitişinden sonraki 0,5 sn tepesi),
## yerdeki ayağın dünya yatay kayması
var _ek_onceki := {}
func _ek_olc(emoteler: Array) -> void:
	for e: Array in _kisiler:
		var g = (e[1] as Node).get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var o: Dictionary = _ozet.get(e[0], {})
		if o.is_empty():
			continue
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var r: Rig = (e[1] as Person).rig
		var mx := 0.0
		for k in ["L", "R"]:
			var wr: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Hand"]).origin
			var key: String = e[0] + k + "_w"
			if _ek_onceki.has(key) and _kare > 3:
				mx = maxf(mx, wr.distance_to(_ek_onceki[key]) * 100.0)
			_ek_onceki[key] = wr
			# ayak
			var fb: int = g._b.get(k + "_Foot", -1)
			if fb >= 0:
				var fp: Vector3 = gx * sk.get_bone_global_pose(fb).origin
				var fk: String = e[0] + k + "_f"
				var mn := float(o.get("ay_min_" + k, 1e9))
				mn = minf(mn, fp.y)
				o["ay_min_" + k] = mn
				if _ek_onceki.has(fk) and _kare > 10 and fp.y < mn + 0.015:
					var dd := Vector2(fp.x - (_ek_onceki[fk] as Vector3).x, fp.z - (_ek_onceki[fk] as Vector3).z).length() * 100.0
					var kk := "k1" if float(g._w2) <= 0.0 else "k2"
					o["ay_%s_%s" % [kk, k]] = float(o.get("ay_%s_%s" % [kk, k], 0.0)) + dd
				_ek_onceki[fk] = fp
		var kk2 := "k1" if float(g._w2) <= 0.0 else "k2"
		if _kare > 10:
			o["ay_%s_t" % kk2] = float(o.get("ay_%s_t" % kk2, 0.0)) + get_process_delta_time()
		# emote penceresi: tetikten 3,5 sn; kilit 0'a inince "son" penceresi (0,5 sn)
		if not o.has("em"):
			o["em"] = []
		for i in emoteler.size():
			var em: Array = emoteler[i]
			if not em[2] or _t > float(em[0]) + 3.5:
				continue
			var lst: Array = o["em"]
			while lst.size() <= i:
				lst.append([str(emoteler[lst.size()][1]), 0.0, 0.0, 0, 0.0, 0.0, -1.0])
			var x: Array = lst[i]
			if mx > float(x[1]):
				x[1] = mx
				x[2] = _t
				x[3] = r.lock
				x[4] = float(g._w2)
			if r.lock == 0 and float(x[6]) < 0.0 and _t > float(em[0]) + 0.1:
				x[6] = _t
			if float(x[6]) >= 0.0 and _t <= float(x[6]) + 0.5:
				x[5] = maxf(float(x[5]), mx)
			if mx > 10.0:
				print("EK_EL t=%.3f %s %.1fcm lock=%d w2=%.2f" % [_t, e[0], mx, r.lock, float(g._w2)])


## Yakın el görüntüsü: kişi başına iki SubViewport (sol/sağ el), kamera elin dış-önünden 0,5 m
var _yakinlar: Array = []
func _yakin_kur() -> void:
	for e: Array in _kisiler:
		for k in ["L", "R"]:
			var sv := SubViewport.new()
			sv.size = Vector2i(480, 480)
			sv.msaa_3d = Viewport.MSAA_2X
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var kam := Camera3D.new()
			kam.fov = 40.0
			kam.near = 0.03
			sv.add_child(kam)
			add_child(sv)
			kam.current = true
			_yakinlar.append([e[0], k, sv, kam, e[1]])


func _yakin_izle() -> void:
	for yv: Array in _yakinlar:
		var g = (yv[4] as Node).get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var k: String = yv[1]
		var wr: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Hand"]).origin
		var m1: Vector3 = gx * sk.get_bone_global_pose(g._b.get(k + "_Middle1", g._b[k + "_Hand"])).origin
		var c := (wr + m1) * 0.5
		var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
		var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
		var dis := c - hip
		dis -= rb.y * dis.dot(rb.y) + rb.z * dis.dot(rb.z)
		dis = dis.normalized() if dis.length() > 1e-4 else rb.x
		var kam: Camera3D = yv[3]
		(yv[2] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		kam.global_position = c + rb.z.normalized() * 0.62 + dis * 0.30 + Vector3.UP * 0.04
		kam.look_at(c, Vector3.UP)


func _olc_hepsi(dt: float) -> String:
	var satir := ""
	for e: Array in _kisiler:
		var g = (e[1] as Node).get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var o: Dictionary = _ozet.get(e[0], {})
		if o.is_empty():
			o = {"anims": [], "sicra": 0}
			_ozet[e[0]] = o
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
		var down := -rb.y
		var fwd := rb.z
		var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
		var gogus: Transform3D = gx * sk.get_bone_global_pose(g._b["Spine02"])
		var gogus_inv := gogus.affine_inverse()
		var gol := gx.basis.get_scale().y   # model birimi -> dünya
		var an := "%s%s" % [g._anim, "" if g._w2 <= 0.0 else "(w2=%.2f)" % g._w2]
		if (o["anims"] as Array).is_empty() or (o["anims"] as Array).back() != an.split("(")[0]:
			(o["anims"] as Array).append(an.split("(")[0])
		satir += " | %s %s" % [e[0], an]
		for k in ["L", "R"]:
			var sh: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Upperarm"]).origin
			var el: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Forearm"]).origin
			var wr: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Hand"]).origin
			var dis := sh - hip
			dis -= fwd * dis.dot(fwd) + down * dis.dot(down)
			dis = dis.normalized()
			var dd := wr - sh
			var dk := dd - fwd * dd.dot(fwd)
			var abd := rad_to_deg(dk.angle_to(down)) * (1.0 if dk.dot(dis) >= 0.0 else -1.0)
			var u := el - sh
			var uk := u - fwd * u.dot(fwd)
			var uab := rad_to_deg(uk.angle_to(down)) * (1.0 if uk.dot(dis) >= 0.0 else -1.0)
			var dirsek := rad_to_deg(u.angle_to(wr - el))
			var key: String = e[0] + k
			var hv := 0.0
			# el hızı GÖĞSE GÖRE (gövde dönüşü/eğilmesi çıkarılmış: yalnız kolun kendi hareketi), m/s
			var wr_g := gogus_inv * wr
			if _onceki.has(key):
				hv = (gogus.basis * (wr_g - (_onceki[key] as Vector3))).length() / dt
			_onceki[key] = wr_g
			if _kare > 3:
				for kv in [["abd", abd], ["uab", uab], ["dir", dirsek], ["hv", hv]]:
					var kk: String = k + "_" + kv[0]
					if not o.has(kk):
						o[kk] = []
					(o[kk] as Array).append(kv[1])
				if hv > 0.5:
					o["sicra"] = int(o["sicra"]) + 1
					print("BK_SICRA t=%.3f %s %s %s hv=%.2f abd=%.1f" % [_t, e[0], an, k, hv, abd])
			# Avuç yönü: parmak uçlarının (kıvrık parmaklar avuca doğru) el eksenine dik bileşeni; içe (uyluğa) bakıyorsa
			# 'ice' açısı küçük, geriye bakıyorsa 'geri' açısı küçük. Doğal sarkık elde avuç uyluğa bakar (ice < 35°)
			var avuc := ""
			if g._b.has(k + "_Middle1") and g._b.has(k + "_Middle4"):
				var m1: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Middle1"]).origin
				var uc := Vector3.ZERO
				var kok := Vector3.ZERO
				for f in ["Index", "Middle", "Ring"]:
					uc += gx * sk.get_bone_global_pose(g._b[k + "_" + f + "4"]).origin
					kok += gx * sk.get_bone_global_pose(g._b[k + "_" + f + "1"]).origin
				var ax := (m1 - wr).normalized()
				var nv := (uc - kok) / 3.0
				nv -= ax * nv.dot(ax)
				if nv.length() > 1e-5:
					nv = nv.normalized()
					avuc = " ice=%.0f geri=%.0f" % [rad_to_deg(nv.angle_to(-dis)), rad_to_deg(nv.angle_to(-fwd))]
				# Bilek yan sapması (koronal düzlemde el ekseni ile ön kol arası; + = parmaklar dışa, "kovboy/pençe")
				var fa := (wr - el).normalized()
				var fak := fa - fwd * fa.dot(fwd)
				var axk := ax - fwd * ax.dot(fwd)
				var bsap := rad_to_deg(fak.angle_to(axk)) * (1.0 if (axk.normalized() - fak.normalized()).dot(dis) >= 0.0 else -1.0)
				var bsag := rad_to_deg((fa - dis * fa.dot(dis)).angle_to(ax - dis * ax.dot(dis)))
				avuc += " bsap=%.0f bsag=%.0f" % [bsap, bsag]
				# El çerçevesinde bilek (gövde düzleminden bağımsız): rud = radyal(+ başparmağa)/ulnar sapma, flx = avuca bükülme
				if g._b.has(k + "_Index1") and g._b.has(k + "_Pinky1") and nv.length() > 1e-5:
					var yv: Vector3 = (gx * sk.get_bone_global_pose(g._b[k + "_Index1"]).origin) - (gx * sk.get_bone_global_pose(g._b[k + "_Pinky1"]).origin)
					yv = (yv - ax * yv.dot(ax)).normalized()
					var pn := nv.normalized()
					avuc += " rud=%.0f flx=%.0f" % [rad_to_deg(atan2(-fa.dot(yv), fa.dot(ax))), rad_to_deg(atan2(-fa.dot(pn), fa.dot(ax)))]
				# Başparmak: kökten uca vektörün el eksenine açısı (rahat elde ~30-45°, açık "C/pençe"de 60-90°) ve uç-işaret orta
				# boğumu uzaklığı (cm; rahat elde uç işaretin yanında, < 3 cm)
				if g._b.has(k + "_Thumb1") and g._b.has(k + "_Thumb4") and g._b.has(k + "_Index2"):
					var t1: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Thumb1"]).origin
					var t4: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Thumb4"]).origin
					var i2: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Index2"]).origin
					avuc += " bab=%.0f bui=%.1f" % [rad_to_deg((t4 - t1).angle_to(ax)), (t4 - i2).length() * 100.0]
			# Jest ağırlığı (bebek yanı zincirden: 'r' çoğu modelde anatomik sol L_)
			var jw := 0.0
			for z: Dictionary in g._zincir:
				if z["tur"] == "kol" and z["kem"][0] == g._b[k + "_Upperarm"]:
					jw = (g.rig as Rig).jest_agirlik(z["yan"])
			satir += " %s abd=%.2f uab=%.1f dir=%.0f hv=%.2f jw=%.2f%s" % [k, abd, uab, dirsek, hv, jw, avuc]
	return satir


const KOL_KEM := ["Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc", "Clavicle"]

static func _kol_mu(nm: String) -> String:
	if nm.length() < 3 or nm[1] != "_":
		return ""
	for k in KOL_KEM:
		if nm.substr(2).begins_with(k):
			return nm.substr(0, 1)
	return ""


## Kol ile gövde arası yatay boşluk (cm, dünya): bilek ve dirsek yüksekliğinde ±3 cm bantta, aynı derinlikte (±6 cm) gövde/bacak/
## etek köşelerinin dışa en uç noktası ile o yandaki ön kol/el köşelerinin içe en uç noktası arası. + hava (A-pozu), − iç içe.
func _bosluk(g) -> String:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
	var up := rb.y
	var fwd := rb.z
	var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
	var kol_p := {"L": [], "R": []}
	var govde_p: Array = []
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var skin := mi.skin
		var bb := PackedInt32Array()
		var bt: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
			bt.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(b) if bi >= 0 else Transform3D())
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			for k in range(0, v.size(), 2):
				var p := Vector3.ZERO
				var enw := -1.0
				var enb := -1
				for j in bpv:
					var w := we[k * bpv + j]
					if w <= 0.0:
						continue
					var bix := bo[k * bpv + j]
					p += ((bt[bix] as Transform3D) * v[k]) * w
					if w > enw:
						enw = w
						enb = bb[bix]
				if enb < 0:
					continue
				var pw := gx * p
				var yan := _kol_mu(sk.get_bone_name(enb))
				if yan != "":
					(kol_p[yan] as Array).append(pw)
				elif not sk.get_bone_name(enb).begins_with("Head") and not sk.get_bone_name(enb).begins_with("Neck"):
					govde_p.append(pw)
	var out := ""
	for k in ["L", "R"]:
		var sh: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Upperarm"]).origin
		var dis := sh - hip
		dis -= fwd * dis.dot(fwd) + up * dis.dot(up)
		dis = dis.normalized()
		for nk in [["bilek", k + "_Hand"], ["dirsek", k + "_Forearm"]]:
			var P: Vector3 = gx * sk.get_bone_global_pose(g._b[nk[1]]).origin
			var h := (P - hip).dot(up)
			var f := (P - hip).dot(fwd)
			var ic := 1e9
			for q: Vector3 in kol_p[k]:
				var d := q - hip
				if absf(d.dot(up) - h) < 0.03:
					ic = minf(ic, d.dot(dis))
			var dis_uc := -1e9
			for q: Vector3 in govde_p:
				var d := q - hip
				if absf(d.dot(up) - h) < 0.03 and absf(d.dot(fwd) - f) < 0.06:
					dis_uc = maxf(dis_uc, d.dot(dis))
			out += " %s_%s=%s" % [k, nk[0], ("%.1f" % ((ic - dis_uc) * 100.0)) if ic < 1e8 and dis_uc > -1e8 else "na"]
			if _arg("bosayr") == "1" and nk[0] == "bilek":
				out += "(f=%d merkez=%.1f ic=%.1f govde=%.1f)" % [Engine.get_process_frames(), (P - hip).dot(dis) * 100.0, ic * 100.0, dis_uc * 100.0]
	return out


## W18AV: kolun gövdeye/giysiye GİRMESİ. Gövde (kol/baş dışı) köşeleri 1,5 cm yükseklik x 1,5 cm derinlik hücrelerine; hücre
## başına o yandaki en dış yanal uç. El (Hand+parmak) ve ön kol köşesi, aynı hücrede gövdenin dış ucundan PAY'dan fazla içerideyse
## "içeride". Çıktı: yan başına el %içeride / en derin (cm), ön kol %içeride / en derin (cm).
func _icinde(g) -> String:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
	var up := rb.y
	var fwd := rb.z
	var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
	var el_p := {"L": [], "R": []}
	var on_p := {"L": [], "R": []}
	var govde_p: Array = []
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var skin := mi.skin
		var bb := PackedInt32Array()
		var bt: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
			bt.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(b) if bi >= 0 else Transform3D())
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			for k in v.size():
				var p := Vector3.ZERO
				var enw := -1.0
				var enb := -1
				for j in bpv:
					var w := we[k * bpv + j]
					if w <= 0.0:
						continue
					var bix := bo[k * bpv + j]
					p += ((bt[bix] as Transform3D) * v[k]) * w
					if w > enw:
						enw = w
						enb = bb[bix]
				if enb < 0:
					continue
				var pw := gx * p
				var nm := sk.get_bone_name(enb)
				var yan := _kol_mu(nm)
				if yan != "":
					var kk := nm.substr(2)
					if kk.begins_with("Forearm"):
						(on_p[yan] as Array).append(pw)
					elif not kk.begins_with("Upperarm") and not kk.begins_with("Clavicle"):
						(el_p[yan] as Array).append(pw)
				elif not nm.begins_with("Head") and not nm.begins_with("Neck"):
					govde_p.append(pw)
	var out := ""
	var HB := 0.015
	for k in ["L", "R"]:
		var sh: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Upperarm"]).origin
		var dis := sh - hip
		dis -= fwd * dis.dot(fwd) + up * dis.dot(up)
		dis = dis.normalized()
		var izg := {}
		for q: Vector3 in govde_p:
			var d := q - hip
			var key := Vector2i(int(floor(d.dot(up) / HB)), int(floor(d.dot(fwd) / HB)))
			izg[key] = maxf(float(izg.get(key, -1e9)), d.dot(dis))
		for grup in [["el", el_p[k]], ["onkol", on_p[k]]]:
			var n := 0
			var ic := 0
			var derin := 0.0
			for q: Vector3 in grup[1]:
				var d := q - hip
				var key := Vector2i(int(floor(d.dot(up) / HB)), int(floor(d.dot(fwd) / HB)))
				if not izg.has(key):
					continue
				n += 1
				var fark: float = float(izg[key]) - d.dot(dis)
				if fark > 0.005:
					ic += 1
					derin = maxf(derin, fark)
			out += " %s_%s=%.0f%%/%.1f" % [k, grup[0], 100.0 * ic / maxf(n, 1), derin * 100.0]
	return out
