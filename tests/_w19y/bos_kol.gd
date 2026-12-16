extends Node3D
## W19Y (w18 a bos_kol'dan): boşta duran kişilerin kolları (GDeri katman 1/2) — ölçü + kare. Ek: BK_STD (aynı karede kişiler
## arası kol açısı standart sapması: abd, on (öne-arka), dir; yalnız katman 1'deki 5+ kişide), BK_ANIM (klip başına el hızı
## p50/p95/maks, göğse göre). Geçiş özeti: python3 -B tools/w19y/bk_gecis.py <çıktı>
## timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" godot --path <proj> --rendering-driver opengl3 --resolution 1600x900
##   --fixed-fps 30 res://tests/_w19y/bos_kol.tscn -- modeller=fatih,nihat2,... [sure=20] [kare=<dizin>] [pencere=3.0,9.5]
##   [anim=look_around] [gecis=4.0,8.0] [seri=1] [kn=24] [bosluk=N] [icinde=N]
## icinde=N: N karede bir BK_ICINDE (ön kol/el köşelerinin gövde HACMİNE girişi: aynı yükseklik/yan kutusunda gövdenin ön ve
## arka yüzü arasında kalan; kollar önde kavuşukken de geçerli, w18 av AV_ICINDE yalnız yana bakıyordu): yüzde/derinlik cm
## Her kare (1/30 sn) kişi başına: anim, w2, kol başına abd (omuz->bilek, gövde koronal düzleminde aşağıyla açı, + dışa),
## uab (üst kol), dir (dirsek), el hızı (m/s). Pencere: o andan kn kare (her 2. oyun karesi = 15 fps) önden JPG.

var _kam: Camera3D
var _kisiler: Array = []   # [ad, Person]
var _onceki := {}
var _t := 0.0
var _kare := 0
var _ozet := {}
var _std := {"abd": [], "on": [], "dir": []}
var _kare_ac := {"abd": [], "on": [], "dir": []}
var _anim_hv := {}
var _son_degisim := {}   # ad -> [klip, değiştiği an]; zorla geçiş ertelemesi için
var _bekleyen := {}      # ad -> true: zorla geçiş, son değişimden 1 sn geçince


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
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
		s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x0 + i * ara, 0, 0)
		_kisiler.append([m, s])
	var gen := ara * adlar.size()
	_kam.fov = float(_arg("fov", "30"))
	var d := maxf(gen * 0.5 / tan(deg_to_rad(_kam.fov * 0.5 * 16.0 / 9.0)) * 1.05, 4.2)
	_kam.position = Vector3(0, 1.0, d)
	_kam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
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
	while _t < sure:
		await get_tree().process_frame
		_t += dt
		_kare += 1
		for e: Array in _kisiler:
			var g = (e[1] as Node).get_node_or_null("GDeri")
			if g == null or not g.giyili():
				continue
			if zorla_anim != "" and g._anim != zorla_anim and g._w2 <= 0.0:
				g._anim = zorla_anim
				g._bos_t = 999.0
				g.ap.play(zorla_anim)
			var sd: Array = _son_degisim.get(e[0], ["", -9.0])
			if g._anim != sd[0]:
				_son_degisim[e[0]] = [g._anim, _t]
				sd = _son_degisim[e[0]]
			for gt in gecis:
				if absf(_t - float(gt)) < dt * 0.5:
					_bekleyen[e[0]] = true
			# Zorla geçiş, kişinin klibi karışım sürerken (son BOS_KARISIM/hız + 0,1 sn) değiştiyse ertelenir: oyunda boşta
			# klibi karışım bitmeden değişmez ve Godot karışım ortasında play()'de sırası değişen örnekleri yeniden
			# çarparak tek karede sıçratır (w19 y ara_bulgu); test oyunun üretmediği geçişi ölçmesin
			var kar_sn: float = float(g.get_script().get_script_constant_map().get("BOS_KARISIM", 0.2)) / maxf(g.ap.speed_scale, 0.1) + 0.1
			if _bekleyen.get(e[0], false) and _t - float(sd[1]) >= kar_sn:
				_bekleyen.erase(e[0])
				g._bos_t = 0.0
				print("BK_GECIS t=%.3f %s" % [_t, e[0]])
		for kk in _kare_ac:
			_kare_ac[kk] = []
		var satir := _olc_hepsi(dt)
		if _kare > 3:
			for kk in _kare_ac:
				var a: Array = _kare_ac[kk]
				if a.size() >= 5:
					var m := 0.0
					for x in a:
						m += x
					m /= a.size()
					var vv := 0.0
					for x in a:
						vv += (x - m) * (x - m)
					(_std[kk] as Array).append(sqrt(vv / a.size()))
		if _arg("bosluk") != "" and _kare % int(_arg("bosluk")) == 0:
			for e: Array in _kisiler:
				var g2 = (e[1] as Node).get_node_or_null("GDeri")
				if g2 != null and g2.giyili():
					print("BK_BOSLUK t=%.3f %s %s %s" % [_t, e[0], g2._anim, _bosluk(g2)])
		if _arg("icinde") != "" and _kare % int(_arg("icinde")) == 0:
			for e: Array in _kisiler:
				var g3 = (e[1] as Node).get_node_or_null("GDeri")
				if g3 != null and g3.giyili():
					print("BK_ICINDE t=%.3f %s %s %s" % [_t, e[0], g3._anim, _icinde(g3)])
		if seri:
			print("BK t=%.3f%s" % [_t, satir])
		if dir != "" and DisplayServer.get_name() != "headless":
			if pk < 0:
				for j in pencere.size():
					if j > pi and _t >= float(pencere[j]):
						pi = j
						pk = 0
						break
			if pk >= 0:
				if pk % 2 == 0:
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.save_jpg(dir.path_join("p%d_%02d.jpg" % [pi, pk / 2]), 0.9)
					print("BK_KARE p%d_%02d t=%.3f%s" % [pi, pk / 2, _t, satir])
				pk += 1
				if pk >= kn * 2:
					pk = -1
	for kk in _std:
		var a: Array = (_std[kk] as Array).duplicate()
		a.sort()
		if not a.is_empty():
			var ust := 0
			for x in a:
				if x > 3.0:
					ust += 1
			print("BK_STD %s kare=%d std p10=%.2f p50=%.2f p90=%.2f  >3 derece: %d%%" % [kk, a.size(), a[int(a.size() * 0.1)], a[a.size() / 2], a[int(a.size() * 0.9)], 100 * ust / a.size()])
	for an in _anim_hv:
		var a: Array = (_anim_hv[an] as Array).duplicate()
		a.sort()
		print("BK_ANIM %s n=%d hv p50=%.2f p95=%.2f maks=%.2f" % [an, a.size(), a[a.size() / 2], a[int(a.size() * 0.95)], a[a.size() - 1]])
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
	get_tree().quit()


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
			# Öne-arka (sagital) üst kol açısı: + öne
			var us := u - dis * u.dot(dis)
			var on := rad_to_deg(us.angle_to(down)) * (1.0 if us.dot(fwd) >= 0.0 else -1.0)
			if _kare > 3 and g._w2 <= 0.0:
				(_kare_ac["abd"] as Array).append(abd)
				(_kare_ac["on"] as Array).append(on)
				(_kare_ac["dir"] as Array).append(dirsek)
				var ak := str(g._anim)
				if not _anim_hv.has(ak):
					_anim_hv[ak] = []
				(_anim_hv[ak] as Array).append(hv)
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
				# Başparmak: kökten uca vektörün el eksenine açısı (rahat elde ~30-45°, açık "C/pençe"de 60-90°) ve uç-işaret orta
				# boğumu uzaklığı (cm; rahat elde uç işaretin yanında, < 3 cm)
				if g._b.has(k + "_Thumb1") and g._b.has(k + "_Thumb4") and g._b.has(k + "_Index2"):
					var t1: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Thumb1"]).origin
					var t4: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Thumb4"]).origin
					var i2: Vector3 = gx * sk.get_bone_global_pose(g._b[k + "_Index2"]).origin
					avuc += " bab=%.0f bui=%.1f" % [rad_to_deg((t4 - t1).angle_to(ax)), (t4 - i2).length() * 100.0]
			satir += " %s abd=%.1f uab=%.1f dir=%.0f hv=%.2f%s" % [k, abd, uab, dirsek, hv, avuc]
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
	return out


## Ön kol ve el köşelerinden gövde hacminin içinde kalanlar: gövde/bacak köşeleri (kol, baş, boyun dışı) 1,5 cm'lik
## (yükseklik, yan) kutularına; kutunun en ön ve en arka derinliği arasında 1 cm'den derin kalan kol köşesi içeride sayılır
func _icinde(g) -> String:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var rb: Basis = (g.rig as Rig).body.global_basis.orthonormalized()
	var up := rb.y
	var fwd := rb.z
	var yan_e := rb.x
	var hip: Vector3 = gx * sk.get_bone_global_pose(g._hip_i).origin
	var kol_p := {"L": [], "R": []}
	var kutu := {}
	const HB := 0.015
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
				var d := gx * p - hip
				var nm := sk.get_bone_name(enb)
				var yan := _kol_mu(nm)
				if yan != "":
					var kk := nm.substr(2)
					if kk.begins_with("Forearm") or kk.begins_with("Hand") or not (kk.begins_with("Upperarm") or kk.begins_with("Clavicle")):
						(kol_p[yan] as Array).append(d)
				elif not nm.begins_with("Head") and not nm.begins_with("Neck"):
					var key := Vector2i(int(floor(d.dot(up) / HB)), int(floor(d.dot(yan_e) / HB)))
					var f := d.dot(fwd)
					var o: Vector2 = kutu.get(key, Vector2(1e9, -1e9))
					kutu[key] = Vector2(minf(o.x, f), maxf(o.y, f))
	var out := ""
	for k in ["L", "R"]:
		var n := 0
		var ic := 0
		var derin := 0.0
		for d: Vector3 in kol_p[k]:
			n += 1
			var key := Vector2i(int(floor(d.dot(up) / HB)), int(floor(d.dot(yan_e) / HB)))
			if not kutu.has(key):
				continue
			var o: Vector2 = kutu[key]
			var f := d.dot(fwd)
			var dd := minf(f - o.x, o.y - f)
			if dd > 0.01:
				ic += 1
				derin = maxf(derin, dd)
		out += " %s_onkol_el=%.1f%%/%.1f" % [k, 100.0 * ic / maxf(n, 1), derin * 100.0]
	return out
