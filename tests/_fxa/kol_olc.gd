extends Node3D
## W19 FX-A ölçü: ayakta duran kişinin kolları (boşta + konuşma jesti). _w19e/el_kam.gd'den sadeleştirildi.
## timeout 600 nice -n 5 xvfb-run -a -s "-screen 0 1600x900x24" godot --path <proj> --rendering-driver opengl3
##   --resolution 1600x900 --fixed-fps 30 res://tests/_fxa/kol_olc.tscn -- --gderi=1 modeller=fatih,nihat2,H:hikmet
##   [sure=14] [konus=6,10] [yuru=t0,t1,v] [emote=t:tür] [jiz=1] [bosluk=15] [seri=1] [kare=<dizin>] [pencere=4.0,6.0] [kam=on,yan] [kn=12] [ara=1.2]
## "H:" önekli ad Hikmet sınıfıyla (kendi modeli) kurulur. Özet satırları:
##  KO_DURUS  ad yan abd/uab/dir p50 (derece; abd = omuz->bilek koronal açı, + dışa), bosluk (bilek-gövde/giysi yatay boşluğu, cm),
##            el_ic (el köşelerinin gövde/giysi içinde kalan yüzdesi), yalnız boşta (konuşma dışı, katman 1/2 fark etmez)
##  KO_SALIN  ad yan: 0,8 sn ve 4 sn pencerelerde bileğin göğse göre yer değiştirme genişliği (cm; p50 / en az)
##  KO_KONUS  ad yan: konuşma başından bileğin 3 cm kıpırdadığı an (sn), konuşmada el yüksekliği (0 kalça, 1 omuz) p50/maks,
##            omuzdan öne (m) p50, kare başı el hızı (göğse göre, m/s) maks, ikinci fark (cm/kare²) maks; iki el ayna farkı (cm) p50

var _kam: Camera3D
var _kisiler: Array = []   # [ad, düğüm]
var _t := 0.0
var _kare := 0
var _o := {}               # ad -> ölçü sözlüğü
var _kam_d := 5.0


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _kam_ayarla(tur: String) -> void:
	var oy := float(_arg("odak", "1.0"))
	var ky := float(_arg("kamy", "1.2"))
	if tur == "yan":
		_kam.position = Vector3(_kam_d, ky, 0.0)
	elif tur == "on34":
		_kam.position = Vector3(_kam_d * 0.55, ky, _kam_d * 0.85)
	else:
		_kam.position = Vector3(0, ky, _kam_d)
	_kam.look_at(Vector3(0, oy, 0), Vector3.UP)


func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "7")))
	KumOva.kur(self)
	_kam = Camera3D.new()
	add_child(_kam)
	var adlar := _arg("modeller", "fatih,nihat2").split(",")
	var ara := float(_arg("ara", "1.2"))
	var x0 := -ara * (adlar.size() - 1) * 0.5
	for i in adlar.size():
		var m := adlar[i]
		var s: Node3D
		if m.begins_with("H:"):
			s = Hikmet.new()
		else:
			s = Person.new({"coat": Color("6a5a4a")})
			s.set_meta("gderi_model", m)
			s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x0 + i * ara, 0, 0)
		_kisiler.append([m, s])
	_kam.fov = float(_arg("fov", "30"))
	_kam_d = maxf(ara * adlar.size() * 0.5 / tan(deg_to_rad(_kam.fov * 0.5 * 16.0 / 9.0)) * 1.05, 4.2)
	_kam_ayarla("on")
	_kam.current = true
	var sure := float(_arg("sure", "14"))
	var pencere: Array = []
	if _arg("pencere") != "":
		pencere = Array(_arg("pencere").split_floats(","))
	var kn := int(_arg("kn", "12"))
	var dir := _arg("kare")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var kw := PackedFloat64Array()
	if _arg("konus") != "":
		kw = _arg("konus").split_floats(",")
	var bos_n := int(_arg("bosluk", "15"))
	var yw := PackedFloat64Array()
	if _arg("yuru") != "":
		yw = _arg("yuru").split_floats(",")
	# emote=t:tür (ör. 3.0:surprise): o anda kişilerin tepkisi (Rig.emote)
	var emo: Array = []
	for es in _arg("emote").split(",", false):
		emo.append([float(es.get_slice(":", 0)), es.get_slice(":", 1)])
	var pk := -1
	var pi := -1
	while _t < sure:
		await get_tree().process_frame
		var dt := get_process_delta_time() if get_process_delta_time() > 0.0 else 1.0 / 30.0
		_t += dt
		_kare += 1
		while not emo.is_empty() and _t >= float(emo[0][0]):
			var em: Array = emo.pop_front()
			for e: Array in _kisiler:
				var r = (e[1] as Node).get("rig")
				if r != null:
					r.emote(em[1])
			print("KO_EMOTE t=%.3f %s" % [_t, em[1]])
		if yw.size() == 3 and _t >= yw[0] and _t < yw[1]:
			# yuru=t0,t1,v: kişiler o aralıkta kameraya doğru (+z) v m/sn yürür; kamera onlarla gider (yürürken konuşup durma:
			# kollar katman 2'de, alt beden katman 1'de "kol ayrı" yolu)
			for e: Array in _kisiler:
				(e[1] as Node3D).position.z += yw[2] * dt
			_kam.position.z += yw[2] * dt
		if kw.size() >= 2:
			for e: Array in _kisiler:
				var kon := _t >= kw[0] and _t < kw[1]
				if (e[1] as Node).get("talking") != kon:
					(e[1] as Node).set("talking", kon)
					print("KO_KONUSBAS t=%.3f %s %s" % [_t, e[0], str(kon)])
		var satir := _olc(dt, kw)
		if bos_n > 0 and _kare % bos_n == 0 and _kare > 10:
			for e: Array in _kisiler:
				var g = (e[1] as Node).get_node_or_null("GDeri")
				if g == null or not g.giyili():
					continue
				var kon := kw.size() >= 2 and _t >= kw[0] - 0.2 and _t < kw[1] + 1.5
				if not kon:
					_bosluk_icinde(e[0], g)
		if _arg("profil") != "" and _kare == int(float(_arg("profil")) * 30.0):
			for e: Array in _kisiler:
				var g = (e[1] as Node).get_node_or_null("GDeri")
				if g != null and g.giyili():
					_profil_yaz(e[0], g)
		if _arg("seri") == "1":
			print("KO t=%.3f%s" % [_t, satir])
		if _arg("jiz") == "1":
			# Jest izi (yalnız bu ölçü aracında): yay kanalları (kol x/z, dirsek), el ağırlıkları, plan, katman ağırlıkları
			for e: Array in _kisiler:
				var g = (e[1] as Node).get_node_or_null("GDeri")
				if g == null or not g.giyili():
					continue
				var r: Rig = g.rig
				var jy: PackedFloat32Array = r._jy
				var js := "" if jy.size() < 12 else "R(%.2f %.2f %.2f) L(%.2f %.2f %.2f) w(%.2f %.2f)" % [jy[0], jy[1], jy[4], jy[2],
						jy[3], jy[5], jy[10], jy[11]]
				var pl := ""
				for j: Array in r._jplan:
					pl += "[%.2f-%.2f g%d]" % [j[0], j[1], j[2]]
				print("KO_JIZ t=%.3f %s w2=%.2f w2k=%.2f lt=%.2f %s rest_z=%.2f arm_r=%s arm_l=%s el=(%.2f %.2f) plan=%s" % [_t, e[0],
						g._w2, g._w2k, r._t - r._jbas, js, r.arm_rest_z, str(r.arm_r.rotation), str(r.arm_l.rotation),
						r.elbow_r.rotation.x if r.elbow_r else 0.0, r.elbow_l.rotation.x if r.elbow_l else 0.0, pl])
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
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.save_jpg(dir.path_join("p%d_%02d.jpg" % [pi, pk / 2]), 0.9)
					print("KO_KARE p%d_%02d t=%.3f%s" % [pi, pk / 2, _t, satir])
				pk += 1
				if pk >= kn * 2:
					pk = -1
	_ozet(kw)
	get_tree().quit()


static func _yuzde(a: Array, q: float) -> float:
	if a.is_empty():
		return NAN
	var b := a.duplicate()
	b.sort()
	return float(b[clampi(int(round(q * (b.size() - 1))), 0, b.size() - 1)])


func _olc(dt: float, kw: PackedFloat64Array) -> String:
	var satir := ""
	for e: Array in _kisiler:
		var g = (e[1] as Node).get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var ad: String = e[0]
		var o: Dictionary = _o.get(ad, {})
		if o.is_empty():
			_o[ad] = o
		var rig: Rig = g.rig
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var rb: Basis = rig.body.global_basis.orthonormalized()
		var up := rb.y
		var down := -up
		var fwd := rb.z
		var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
		var gogus: Transform3D = gx * sk.get_bone_global_pose(g._b["Spine02"])
		var gogus_inv := gogus.affine_inverse()
		var kon := kw.size() >= 2 and _t >= kw[0] and _t < kw[1]
		var bos := kw.size() < 2 or _t < kw[0] - 0.2 or _t > kw[1] + 1.5
		satir += " | %s %s w2=%.2f" % [ad, g._anim, g._w2]
		var wr_b := {}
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
			# Sagital: omuz->bilek çizgisinin öne açısı (+ öne) ve bileğin kalça ortasına göre önü (cm)
			var ds := dd - dis * dd.dot(dis)
			var sag := rad_to_deg(atan2(ds.dot(fwd), ds.dot(down)))
			var on_cm := (wr - hip).dot(fwd) * 100.0
			var wg := gogus_inv * wr
			var key: String = k
			var iz: Array = o.get("iz_" + key, [])
			iz.append([_t, wg, kon, bos])
			o["iz_" + key] = iz
			if bos and _kare > 10:
				for kv in [["abd", abd], ["uab", uab], ["dir", dirsek], ["sag", sag], ["on", on_cm], ["yan", (wr - hip).dot(dis) * 100.0],
						["shy", (sh - hip).dot(dis) * 100.0], ["ely", (el - hip).dot(dis) * 100.0]]:
					var kk: String = key + "_" + kv[0]
					var a: Array = o.get(kk, [])
					a.append(kv[1])
					o[kk] = a
			# konuşma
			var h := (wr - hip).dot(up) / maxf((sh - hip).dot(up), 0.01)
			var ileri := (wr - sh).dot(fwd)
			var yan := (wr - hip).dot(dis)
			wr_b[k] = Vector3(yan, (wr - hip).dot(up), (wr - hip).dot(fwd))
			if kon:
				# disari: bilek omuz çizgisinin kaç cm dışında (+ dışarı; konuşma jesti gövde önünde olmalı)
				for kv in [["h", h], ["ileri", ileri], ["disari", (yan - (sh - hip).dot(dis)) * 100.0]]:
					var kk: String = key + "_k" + kv[0]
					var a: Array = o.get(kk, [])
					a.append(kv[1])
					o[kk] = a
			satir += " %s abd=%.1f uab=%.1f dir=%.0f h=%.2f" % [k, abd, uab, dirsek, h]
		if kon:
			var ay := (Vector3(wr_b["L"].x - wr_b["R"].x, wr_b["L"].y - wr_b["R"].y, wr_b["L"].z - wr_b["R"].z)).length() * 100.0
			var a2: Array = o.get("ayna", [])
			a2.append(ay)
			o["ayna"] = a2
		satir += " jr=%.2f jl=%.2f lock=%d" % [rig.jest_agirlik("r"), rig.jest_agirlik("l"), rig.lock]
	return satir


func _bosluk_icinde(ad: String, g) -> void:
	var o: Dictionary = _o.get(ad, {})
	var b := _kol_govde(g)
	for k in ["L", "R"]:
		for kv in [["bos", b[k][0]], ["elic", b[k][1]], ["onic", b[k][2]]]:
			if is_nan(float(kv[1])):
				continue
			var kk: String = k + "_" + kv[0]
			var a: Array = o.get(kk, [])
			a.append(kv[1])
			o[kk] = a


func _ozet(kw: PackedFloat64Array) -> void:
	for e: Array in _kisiler:
		var ad: String = e[0]
		var o: Dictionary = _o.get(ad, {})
		if o.is_empty():
			print("KO_OZET %s GIYILMEDI" % ad)
			continue
		for k in ["L", "R"]:
			print("KO_DURUS %-12s %s abd=%.1f uab=%.1f dir=%.1f sag=%.1f on=%.1f yan=%.1f/%.1f/%.1f bosluk=%.1f(p10 %.1f) el_ic=%.0f%% onkol_ic=%.0f%%" % [ad, k,
				_yuzde(o.get(k + "_abd", []), 0.5), _yuzde(o.get(k + "_uab", []), 0.5), _yuzde(o.get(k + "_dir", []), 0.5),
				_yuzde(o.get(k + "_sag", []), 0.5), _yuzde(o.get(k + "_on", []), 0.5),
				_yuzde(o.get(k + "_shy", []), 0.5), _yuzde(o.get(k + "_ely", []), 0.5), _yuzde(o.get(k + "_yan", []), 0.5),
				_yuzde(o.get(k + "_bos", []), 0.5), _yuzde(o.get(k + "_bos", []), 0.1),
				_yuzde(o.get(k + "_elic", []), 0.5), _yuzde(o.get(k + "_onic", []), 0.5)])
			# Salınım: yalnız boşta karelerde 0,8 sn (24 kare) ve 4 sn (120 kare) pencereler, yarı kaydırma
			var iz: Array = o.get("iz_" + k, [])
			var bos_iz: Array = []
			for x: Array in iz:
				if x[3]:
					bos_iz.append(x[1])
			var s := "KO_SALIN %-12s %s" % [ad, k]
			for n in [24, 120]:
				var gen: Array = []
				var i := 10
				while i + n <= bos_iz.size():
					var mn := Vector3.INF
					var mx := -Vector3.INF
					for j in range(i, i + n):
						var p: Vector3 = bos_iz[j]
						mn = mn.min(p)
						mx = mx.max(p)
					gen.append((mx - mn).length() * 100.0)
					i += n / 2
				s += " g%.1fsn=%.2f/%.2f/%.2f" % [n / 30.0, _yuzde(gen, 0.5), _yuzde(gen, 0.0), _yuzde(gen, 1.0)]
			print(s)
			if kw.size() >= 2:
				var p0 := Vector3.INF
				var bas := -1.0
				var hiz: Array = []
				var ikinci: Array = []
				var onceki := Vector3.INF
				var onceki2 := Vector3.INF
				for x: Array in iz:
					var t: float = x[0]
					if t < kw[0] or t > kw[1] + 1.2:
						continue
					var p: Vector3 = x[1]
					if p0 == Vector3.INF:
						p0 = p
					if bas < 0.0 and p.distance_to(p0) > 0.03 and t < kw[1]:
						bas = t - kw[0]
					if onceki != Vector3.INF:
						hiz.append(p.distance_to(onceki) * 30.0)
						if onceki2 != Vector3.INF:
							ikinci.append(((p - onceki) - (onceki - onceki2)).length() * 100.0)
					onceki2 = onceki
					onceki = p
				print("KO_KONUS %-12s %s bas=%.2fsn h=%.2f/%.2f ileri=%.2f disari=%.1f/%.1fcm hiz_maks=%.2f ikinci_maks=%.2f ikinci_p95=%.2f" % [ad, k, bas,
					_yuzde(o.get(k + "_kh", []), 0.5), _yuzde(o.get(k + "_kh", []), 1.0), _yuzde(o.get(k + "_kileri", []), 0.5),
					_yuzde(o.get(k + "_kdisari", []), 0.5), _yuzde(o.get(k + "_kdisari", []), 1.0),
					_yuzde(hiz, 1.0), _yuzde(ikinci, 1.0), _yuzde(ikinci, 0.95)])
		if kw.size() >= 2:
			print("KO_AYNA %-12s p50=%.1fcm" % [ad, _yuzde(o.get("ayna", []), 0.5)])


const KOL_KEM := ["Upperarm", "Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky", "Avuc", "Clavicle"]

static func _kol_mu(nm: String) -> String:
	if nm.length() < 3 or nm[1] != "_":
		return ""
	for k in KOL_KEM:
		if nm.substr(2).begins_with(k):
			return nm.substr(0, 1)
	return ""


## Kol başına [bilek boşluğu (cm; bilek yüksekliğinde ±3 cm, aynı derinlikte ±6 cm gövde/giysi dış ucu ile el/ön kolun iç ucu arası;
## + hava), el köşelerinin gövde/giysi içinde kalan %, ön kolun %]. Gövde: kol, baş ve boyun dışı köşeler.
func _kol_govde(g) -> Dictionary:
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
	var out := {}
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
		var sonuc := []
		# boşluk: bilek yüksekliğinde
		var P: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Hand"]).origin
		var h := (P - hip).dot(up)
		var f := (P - hip).dot(fwd)
		var ic := 1e9
		for q: Vector3 in (el_p[k] as Array) + (on_p[k] as Array):
			var d := q - hip
			if absf(d.dot(up) - h) < 0.03:
				ic = minf(ic, d.dot(dis))
		var dis_uc := -1e9
		for q: Vector3 in govde_p:
			var d := q - hip
			if absf(d.dot(up) - h) < 0.03 and absf(d.dot(fwd) - f) < 0.06:
				dis_uc = maxf(dis_uc, d.dot(dis))
		sonuc.append((ic - dis_uc) * 100.0 if ic < 1e8 and dis_uc > -1e8 else NAN)
		for grup in [el_p[k], on_p[k]]:
			var n := 0
			var icn := 0
			for q: Vector3 in grup:
				var d := q - hip
				var key := Vector2i(int(floor(d.dot(up) / HB)), int(floor(d.dot(fwd) / HB)))
				if not izg.has(key):
					continue
				n += 1
				if float(izg[key]) - d.dot(dis) > 0.005:
					icn += 1
			sonuc.append(100.0 * icn / maxf(n, 1))
		out[k] = sonuc
	return out


## Tanı: yükseklik bantlarında (kalçaya göre) kol dışı köşelerin yana en uzağı (bilek derinliğinin ±6 cm'sinde) ve kolun yanı
func _profil_yaz(ad: String, g) -> void:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
	var up := rb.y
	var fwd := rb.z
	var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
	var pts: Array = []   # [p, bone adı, ağ adı, kol yanı]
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
				var nm := sk.get_bone_name(enb)
				pts.append([gx * p, nm, String(mi.name) + "/" + str(si), _kol_mu(nm)])
	for k in ["L", "R"]:
		var sh: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Upperarm"]).origin
		var wr: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Hand"]).origin
		var dis := sh - hip
		dis -= fwd * dis.dot(fwd) + up * dis.dot(up)
		dis = dis.normalized()
		var f := (wr - hip).dot(fwd)
		print("KO_PROFIL %s %s omuz=(h%.2f y%.2f i%.2f) bilek=(h%.2f y%.2f i%.2f)" % [ad, k, (sh - hip).dot(up), (sh - hip).dot(dis), (sh - hip).dot(fwd),
			(wr - hip).dot(up), (wr - hip).dot(dis), f])
		# Derinliğe göre: (yükseklik bandı x derinlik) en dış gövde yanı
		var hd := 0.10
		while hd > -0.45:
			var sat := "KO_DERIN %s %s h=%.2f" % [ad, k, hd]
			var dz := -0.16
			while dz < 0.24:
				var gm := -1e9
				for e: Array in pts:
					if e[3] != "":
						continue
					var d: Vector3 = (e[0] as Vector3) - hip
					if absf(d.dot(up) - hd) <= 0.025 and absf(d.dot(fwd) - dz) <= 0.02:
						gm = maxf(gm, d.dot(dis))
				sat += " %+.2f:%s" % [dz, ("%.2f" % gm) if gm > -1e8 else "--"]
				dz += 0.04
			print(sat)
			hd -= 0.05
		var hb := 0.35
		while hb > -0.55:
			var gm := -1e9
			var gb := ""
			var km := 1e9
			var gm_on := -1e9
			for e: Array in pts:
				var d: Vector3 = (e[0] as Vector3) - hip
				if absf(d.dot(up) - hb) > 0.025:
					continue
				if e[3] == k:
					km = minf(km, d.dot(dis))
				elif e[3] == "":
					if absf(d.dot(fwd) - f) < 0.06 and d.dot(dis) > gm:
						gm = d.dot(dis)
						gb = "%s %s i%.2f" % [e[1], e[2], d.dot(fwd)]
					gm_on = maxf(gm_on, d.dot(dis))
			print("KO_PROFIL %s %s h=%.2f govde=%.3f (%s) govde_tum=%.3f kol_ic=%.3f" % [ad, k, hb, gm, gb, gm_on, km])
			hb -= 0.05
