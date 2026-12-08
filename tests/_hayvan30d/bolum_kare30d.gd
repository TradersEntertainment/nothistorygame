extends "res://tests/_hayvan30c/bolum_kare30c.gd"
## G30d bölüm kareleri: G30c aracı (aynı açılar, HAYVANDOKUM/KUTUOKUZ) + G30d:
##  - 35o yat=1 (DÜZELTME 21): gece konağına (Engine.time_scale 8, en çok 900 sn) ilerler; `ch.phase` "night" ile
##    başlayıp `level.oxen`'in hepsi yatınca ölçek 1, yatış ≥ 0,99 olunca kareler (yan, 3/4, ön boyunduruk, kağnı + ok +
##    zincir); varamazsa bölümün kendi çekim yolunun yaptığını (make_night, light_camp, update_convoy, lie) araç çağırır
##    ve KONAK_DOGRUDAN yazar. Bölüm kodu değişmez.
##  - 2: at sırası SABİT dünya bakışı (iki kodda aynı; DÜZELTME 23), kızak bağı, boyunduruk rengi (BYRENK).
##  - 28o: topçu arabası bakışları O.z ile (DÜZELTME 11), SURUKESISIM (DÜZELTME 8), gülle arabası (KUTUARABA), sürü donu.
##  - 24: hayvan dökümü (HAYVAN24) ve sissiz kare (DÜZELTME 24).
##   xvfb-run … res://tests/_hayvan30d/bolum_kare30d.tscn -- bolum=28o shots=KLASÖR bas=20 [onek=once_] [uzak=1] [yat=1]

const O30D := preload("res://tests/_hayvan30d/olcu30d.gd")
const AT_BAKIS := [Vector3(-10.6, 0.0, 0.0), Vector3(0, 0, 0)]


func _tam_boy() -> void:
	if bolum == "35o" and yat_bekle:
		await _konak()
		return
	await super._tam_boy()


# ---------------------------------------------------------------- 35o gece konağı

func _konak() -> void:
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 8.0
	var lv = null
	var dogrudan := false
	while true:
		await get_tree().process_frame
		lv = ch.get("level") if ch else null
		if Engine.time_scale < 7.9:
			Engine.time_scale = 8.0                 # bölüm kendi ölçeğini (3) kurarsa
		var ph := String(ch.get("phase")) if ch and ch.get("phase") != null else ""
		var hepsi := lv != null and not (lv.get("oxen") as Array).is_empty()
		if hepsi:
			for o: Ox in lv.get("oxen"):
				if not o.lying:
					hepsi = false
		if ph.begins_with("night") and hepsi:
			break
		if Time.get_ticks_msec() - t0 > 900000 / 8:
			# gerçek süre sınırı: 900 oyun saniyesi (8× ölçekte ~112 sn gerçek)
			break
	var ph2 := String(ch.get("phase")) if ch and ch.get("phase") != null else ""
	print("KONAK_BEKLE faz=%s sure_sn=%.1f" % [ph2, (Time.get_ticks_msec() - t0) / 1000.0])
	if not ph2.begins_with("night") and lv != null:
		dogrudan = true
		lv.make_night()
		lv.light_camp()
		lv.update_convoy(float(ch.get("S_SLOPE1")) + 2.0 if ch.get("S_SLOPE1") != null else 0.0)
		for o: Ox in lv.get("oxen"):
			o.lie(true)
		print("KONAK_DOGRUDAN")
	Engine.time_scale = 1.0
	# yatış tamam (bütün koşumlu öküzlerin _yat_k ≥ 0,99), en çok 30 sn
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
		var tamam := true
		for o: Ox in lv.get("oxen"):
			var hm = o.get("_hm")
			if hm != null and float(hm.get("_yat_k")) < 0.99:
				tamam = false
		if tamam:
			break
	for k in 30:
		await get_tree().process_frame
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await _kaydet(onek + "yat_oyuncu")
	get_tree().paused = true
	_kam.fov = 60.0
	_kam.make_current()
	var oks: Array = lv.get("oxen")
	var wg: Array = lv.get("wagons")
	# arka çift (kağnıya en yakın): oks sırası konvoyda; en arkadaki çift wagons[0]'a en yakın iki öküz
	var q: Vector3 = (wg[0] as Node3D).global_position if not wg.is_empty() else Vector3.ZERO
	var sir: Array = oks.duplicate()
	sir.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(q) < b.global_position.distance_to(q))
	var o0: Node3D = sir[0]
	var a: Vector3 = (o0.global_position + (sir[1] as Node3D).global_position) * 0.5
	# önden bakış en öndeki çiftin önünden (arka çiftin önü bir sonraki çiftin içi)
	var a_on: Vector3 = ((sir[-1] as Node3D).global_position + (sir[-2] as Node3D).global_position) * 0.5
	# çiftin ileri yönü: kağnıdan çifte (öküz düğümünün ekseni konvoyda ters olabilir)
	var f := (a - q)
	f.y = 0.0
	f = f.normalized()
	var r := o0.global_basis.x.normalized()
	var bakis := [[o0.global_position + r * 4.6 + Vector3(0, 1.0, 0) + f * 0.6, o0.global_position + Vector3(0, 0.5, 0) + f * 0.4, "yat_hayvan0_yan"],
		[o0.global_position + (r + f).normalized() * 4.2 + Vector3(0, 1.5, 0), o0.global_position + Vector3(0, 0.55, 0), "yat_hayvan0_34"],
		[a_on + f * 4.6 + Vector3(0, 1.2, 0) + r * 0.3, a_on + Vector3(0, 0.6, 0) + f * 0.6, "yat_boyunduruk_on"],
		[a + r * 4.4 + Vector3(0, 1.3, 0) - f * 1.0, a + Vector3(0, 0.8, 0) - f * 0.5, "yat_boyunduruk_yan"],
		[q + Vector3(4.2, 1.7, 5.0), q + Vector3(0, 0.9, 3.2), "yat_kagni_zincir"]]
	for b: Array in bakis:
		_kam.global_position = b[0]
		_kam.look_at(b[1])
		await _kaydet(onek + String(b[2]))
	if secim != Vector2.ZERO:
		_kam.global_position = bakis[3][0]
		_kam.look_at(bakis[3][1])
		await _kaydet(onek + "yat_secim")
		_isin(secim)
	await _dokum("son")
	print("KONAK dogrudan=%s yatan=%d" % [dogrudan, oks.size()])
	print("HAYVANBOLUMKARE_BITTI n=%d" % oks.size())
	get_tree().quit()


# ---------------------------------------------------------------- bölüme özel kareler

func _ek_kareler() -> void:
	await super._ek_kareler()
	match bolum:
		"2":
			await _bolum2_30d()
		"28o":
			await _bolum28o_30d()
		"24":
			await _bolum24_30d()
		"35o":
			await _bolum35o_30d()


## Bölüm 2 at sırası: SABİT dünya bakışı (taban ve G30d kodunda aynı): kızak takımının yanındaki en yakın at kümesinin
## yerine bağlı değil, ilk atın taban konumuna göre (Dressing çerçevesi rng'den: iki kodda aynı)
func _bolum2_30d() -> void:
	# atların yeri: AtPismis düğümleri (iki kodda da aynı çerçeve ve ilk atın yeri; ikinci at G30d'de 0,8 m yana)
	var atlar: Array = []
	for n in get_tree().root.find_children("AtPismis*", "Node3D", true, false):
		atlar.append(n)
	for n in get_tree().root.find_children("Horse*", "Node3D", true, false):
		atlar.append(n)
	var team: Node3D = null
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		if (n as HayvanModel).tur == "okuz":
			var qn: Node = n
			while qn != null and not qn.has_meta("no_bake"):
				qn = qn.get_parent()
			if qn is Node3D:
				team = qn
				break
	if team == null or atlar.is_empty():
		return
	var p := team.global_position
	atlar.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(p) < y.global_position.distance_to(p))
	var a0: Vector3 = (atlar[0] as Node3D).global_position
	print("ATSIRASI a0=%s n=%d" % [a0, atlar.size()])
	for at: Node3D in atlar.slice(0, 4):
		print("AT konum=%s yaw=%.2f ad=%s" % [at.global_position, at.global_rotation.y, at.name])
	# sabit bakış: ilk atın 5 m yanından ve önünden (atın yaw'ı iki kodda aynı)
	var yb := (atlar[0] as Node3D).global_basis
	var goz := a0 + yb.x.normalized() * 4.0 + yb.z.normalized() * 3.5 + Vector3(0, 1.8, 0)
	_kam.global_position = goz
	_kam.look_at(a0 + yb.x.normalized() * 1.0 + Vector3(0, 0.9, 0))
	await _kaydet(onek + "at_sirasi_sabit")
	# iki atın kutuları arası (kendi yerellerinde, gövde 0,7 × 2,3)
	if atlar.size() >= 2:
		var b: Vector3 = (atlar[1] as Node3D).global_position
		print("ATARA m=%.2f" % a0.distance_to(b))
	# boyunduruk rengi: arka çiftin boyunduruğu ve kızak kütükleri, güneşli yüz (yakın yan kare)
	await _byrenk(team, "2")


func _bolum28o_30d() -> void:
	var O: Vector3 = ch.get("O") if ch.get("O") != null else Vector3.ZERO
	# topçu arabaları O ile (G30c aracı O eklemeden kurmuştu: 24/28o'da boş bakış)
	for k in 3:
		var x: float = [-20.0, 24.0, 48.0][k]
		var z: float = [140.0, 139.0, 138.0][k] + O.z
		_kam.global_position = Vector3(x + 6.0, 3.0, z - 12.0)
		_kam.look_at(Vector3(x, 1.0, z - 3.0))
		await _kaydet(onek + "topcu_araba_o%d" % k)
	_kam.global_position = Vector3(-20.0 + 4.0, 1.8, 140.0 + O.z - 9.5)
	_kam.look_at(Vector3(-20.0, 1.0, 140.0 + O.z - 4.0))
	await _kaydet(onek + "topcu_araba_yakin")
	_suru_kesisim(O)
	_kutu_araba()
	# sürü donu: suru_yakin bakışından örnek renkleri (çoklu ağ renkleri) ve kare
	for n in get_tree().root.find_children("SuruOkuz", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		var d := {}
		if mm.use_colors:
			for i in mm.instance_count:
				d[mm.get_instance_color(i).to_html(false)] = int(d.get(mm.get_instance_color(i).to_html(false), 0)) + 1
		print("SURUDON n=%d renkler=%s" % [mm.instance_count, d])
	var team: Node3D = null
	var tl = ch.get("_ox_teams")
	if tl is Array and not (tl as Array).is_empty():
		team = (tl as Array)[0]["team"]
	if team:
		await _byrenk(team, "28o")


func _bolum35o_30d() -> void:
	var lv = ch.get("level") if ch else null
	if lv == null:
		return
	var wg: Array = lv.get("wagons")
	if wg.is_empty():
		return
	# okun üstten bakışı (iki öküzün arasından; sağrıya değmiyor)
	var q: Vector3 = (wg[0] as Node3D).global_position
	var f := (wg[0] as Node3D).global_basis.z.normalized()
	if secim != Vector2.ZERO:
		# 35o "odun yığını" kaynağı (DÜZELTME 22): kağnı/zincir bakışında pikseldeki ağlar
		_kam.global_position = q + Vector3(4.2, 1.7, 5.0)
		_kam.look_at(q + Vector3(0, 0.9, 3.2))
		await _kaydet(onek + "secim_kagni")
		_isin(secim)
		# ışının zemine çarptığı noktanın 1,5 m çevresindeki bütün düğümler (parçacık, ışık, çoklu ağ örneği dahil)
		var cam := get_viewport().get_camera_3d()
		var vs := get_viewport().get_visible_rect().size
		var ts := Vector2(get_viewport().get_texture().get_size())
		var o := cam.project_ray_origin(secim * vs / ts)
		var dr := cam.project_ray_normal(secim * vs / ts)
		for tt in range(4, 40):
			var w := o + dr * float(tt) * 0.5
			if w.y < ThraceRoad.ground_y(w.x, w.z) + 0.05:
				for n in get_tree().root.find_children("*", "Node3D", true, false):
					var nd := n as Node3D
					if nd.global_position.distance_to(w) < 1.5:
						print("YAKIN35 d=%.2f sinif=%s yol=%s betik=%s" % [nd.global_position.distance_to(w), nd.get_class(), nd.get_path(), nd.get_script().resource_path if nd.get_script() else "-"])
					if nd is MultiMeshInstance3D and (nd as MultiMeshInstance3D).multimesh:
						var mm := (nd as MultiMeshInstance3D).multimesh
						for k in mm.instance_count:
							if (nd.global_transform * mm.get_instance_transform(k).origin).distance_to(w) < 0.8:
								print("YAKIN35_MM yol=%s k=%d ag=%s" % [nd.get_path(), k, mm.mesh.resource_name if mm.mesh else "-"])
				print("YAKIN35_NOKTA %s" % w)
				break
	_kam.global_position = q + f * 3.6 + Vector3(0, 7.0, 0)
	_kam.look_at(q + f * 3.6 + Vector3(0, 0.6, 0) + f * 0.01)
	await _kaydet(onek + "ok_ust")
	var oks: Array = lv.get("oxen")
	var sir: Array = oks.duplicate()
	sir.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(q) < b.global_position.distance_to(q))
	# önden boyunduruk (arka çift)
	if sir.size() >= 2:
		var a: Vector3 = ((sir[0] as Node3D).global_position + (sir[1] as Node3D).global_position) * 0.5
		var ff := (sir[0] as Node3D).global_basis.z.normalized()
		_kam.global_position = a + ff * 4.6 + Vector3(0, 1.6, 0)
		_kam.look_at(a + Vector3(0, 1.1, 0) + ff * 0.6)
		await _kaydet(onek + "boyunduruk_on")
		var ok_node: Node3D = null
		for c in (wg[0] as Node3D).get_children():
			if String(c.name) in ["OkKok", "OkUzanti"]:
				ok_node = c
		var kok = (sir[0] as Node3D).get_parent().get_meta("boyunduruk_kok", null) if (sir[0] as Node3D).get_parent() else null
		var hms: Array = []
		for o: Node3D in sir.slice(0, 2):
			if o.get("_hm") != null:
				hms.append(o.get("_hm"))
		# halka: en arkadaki boyunduruğun kökü
		var by: Node3D = null
		for c in get_tree().root.find_children("Boyunduruk", "Node3D", true, false):
			if by == null or (c as Node3D).global_position.distance_to(q) < by.global_position.distance_to(q):
				by = c
		if ok_node and by:
			var o: Dictionary = O30D.ok(ok_node, wg[0], by.global_position + Vector3(0, -0.03, 0), hms)
			print("OK30D durum=bolum ag_n=%d ucduzlem=%d malzeme_ayni=%s sapma_cm=%.2f kalinlik_oran=%.2f uc_halka_cm=%.1f okuz_cm=%.1f boy_m=%.2f" % [
				o.get("ag_n", 0), o.get("ucduzlem", 0), o.get("malzeme_ayni", false), o.get("sapma_cm", -1.0), o.get("kalinlik_oran", -1.0),
				o.get("uc_halka_cm", -1.0), o.get("okuz_cm", -1.0), o.get("boy_m", -1.0)])
		if by:
			for e: Dictionary in O30D.zeglen(by, hms, 0.0):
				print("ZEGLEN durum=bolum ad=%s zeglen_cap_cm=%.1f/%.1f bag_cap_cm=%.1f cerceve_cm=%.1f bas_cm=%.1f kanca_cm=%.1f kiris_boyun_cm=%.1f" % [
					e["ad"], e["zeglen_cap_cm"][0], e["zeglen_cap_cm"][1], e["bag_cap_cm"], e["cerceve_cm"], e["bas_cm"], e["kanca_cm"], e["kiris_boyun_cm"]])
			await _byrenk(by.get_parent(), "35o", wg[0])
		var _u = kok


func _bolum24_30d() -> void:
	# hayvan dökümü: modelli hayvanlar, hayvan_model metalı çoklu ağ örnekleri, yaşam katmanı (Canli_ / hayat)
	var pl: Node3D = ch.get("player")
	var ref: Vector3 = pl.global_position if pl else Vector3.ZERO
	var liste: Array = []
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var q := n as Node3D
		if not q.is_visible_in_tree():
			continue
		if q is HayvanModel:
			liste.append([q.global_position.distance_to(ref), q.global_position, "HayvanModel:" + (q as HayvanModel).tur])
		elif q is MultiMeshInstance3D and (q.has_meta("hayvan_model") or String(q.name).contains("Hayvan") or String(q.name).contains("Ordu")):
			var mm := (q as MultiMeshInstance3D).multimesh
			if mm == null:
				continue
			for i in mm.instance_count:
				var w := q.global_transform * mm.get_instance_transform(i).origin
				liste.append([w.distance_to(ref), w, "coklu:" + String(q.name)])
		elif String(q.name).begins_with("Canli_"):
			liste.append([q.global_position.distance_to(ref), q.global_position, "canli:" + String(q.name)])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in liste.slice(0, 10):
		print("HAYVAN24 d=%.1f konum=%s tur=%s" % [e[0], e[1], e[2]])
	print("HAYVAN24_OZET n=%d en_yakin=%.1f" % [liste.size(), float(liste[0][0]) if not liste.is_empty() else -1.0])
	# sissiz kare (yalnız araç: ortamın sisi kapanır, kod değişmez)
	var env: Environment = get_viewport().world_3d.environment if get_viewport().world_3d else null
	for w in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		env = (w as WorldEnvironment).environment
	var sis := env.fog_enabled if env else false
	var vsis := env.volumetric_fog_enabled if env else false
	if env:
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
	if not liste.is_empty():
		var w: Vector3 = liste[0][1]
		var yon := (w - ref)
		yon.y = 0.0
		yon = yon.normalized() if yon.length() > 0.1 else Vector3.FORWARD
		var d: float = minf(float(liste[0][0]), 12.0)
		_kam.global_position = w - yon * d + Vector3(0, 2.0, 0) + yon.cross(Vector3.UP) * 3.0
		_kam.look_at(w + Vector3(0, 1.0, 0))
		await _kaydet(onek + "hayvan_sissiz_yakin")
	if pl:
		_kam.global_position = pl.global_position + Vector3(0, 1.7, 0)
		_kam.look_at(pl.global_position + Vector3(0, 1.5, 0) - pl.global_basis.z * 10.0)
		await _kaydet(onek + "hayvan_sissiz_oyuncu")
	if env:
		env.fog_enabled = sis
		env.volumetric_fog_enabled = vsis


# ---------------------------------------------------------------- ölçüler

## Boyunduruk rengi (DÜZELTME 4): yakın yan bakışta boyunduruğun (gizle/göster farkı) güneşli yarısının ortalaması: L*,
## ton, S; aynı karede kağnı/kızak ahşabı (kizak_kok altındaki kütükler ya da kağnı) ile ΔE
func _byrenk(team: Node3D, ad: String, ahsap: Node3D = null) -> void:
	if team == null:
		return
	var by := team.get_meta("boyunduruk_kok", null) as Node3D
	if by == null:
		for c in team.find_children("Boyunduruk", "Node3D", true, false):
			by = c
			break
	if by == null:
		return
	var p := by.global_position
	var tb := team.global_basis
	# yandan, boyunduruk ile kızağın/kağnının ikisi de karede (takımın ekseni boyunca ortaları)
	var ah_p := p
	var ahn: Node3D = ahsap
	if ahn == null:
		for c in team.find_children("Kutuk*", "Node3D", true, false):
			ahn = c
			break
	if ahn != null:
		ah_p = (ahn as Node3D).global_transform * ((ahn as MeshInstance3D).get_aabb().get_center() if ahn is MeshInstance3D else Vector3.ZERO)
	var orta := (p + ah_p) * 0.5
	# sürücü takımın +x yanında yürür: öbür yandan, yüksekçe
	_kam.global_position = orta - tb.x.normalized() * (3.5 + p.distance_to(ah_p) * 0.6) + Vector3(0, 1.6, 0)
	_kam.look_at(orta + Vector3(0, -0.2, 0))
	await _kaydet(onek + "byrenk")
	var A := get_viewport().get_texture().get_image()
	by.visible = false
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var B := get_viewport().get_texture().get_image()
	by.visible = true
	var r: Dictionary = O30D.ort_renk(A, O30D.maske(A, B), true)
	# ahşap: kızak kütükleri (Kutuk adlı ağlar) ya da kağnı
	var ah: Array = []
	if ahsap:
		ah.append(ahsap)
	else:
		for c in team.find_children("Kutuk*", "Node3D", true, false):
			ah.append(c)
		for c in team.find_children("Kizak*", "Node3D", true, false):
			ah.append(c)
	var rk := {}
	if not ah.is_empty():
		for c: Node3D in ah:
			c.visible = false
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var C := get_viewport().get_texture().get_image()
		for c: Node3D in ah:
			c.visible = true
		rk = O30D.ort_renk(A, O30D.maske(A, C), true)
	if int(r.get("n", 0)) > 0:
		print("BYRENK bolum=%s L=%.1f ton=%.1f S=%.2f renk=%s ahsap=%s dE=%.1f n=%d" % [ad, r["L"], r["ton"], r["S"], (r["renk"] as Color).to_html(false),
			(rk["renk"] as Color).to_html(false) if rk.has("renk") else "-", O30C_delta(r, rk), r["n"]])


static func O30C_delta(a: Dictionary, b: Dictionary) -> float:
	if not a.has("renk") or not b.has("renk"):
		return -1.0
	return preload("res://tests/_hayvan30c/olcu30c.gd").delta_e(a["renk"], b["renk"])


## SURUKESISIM (DÜZELTME 8): her çiftin yönlü kutusu 0,5 m büyütülüp engellerle ve öteki çiftlerle kesişimi. önce: taban
## ızgarası (rng 2808 ile yeniden üretilir), sonra: sahnedeki sürü (bölümün `suru_xs` metası; yoksa ızgara)
func _suru_kesisim(O: Vector3) -> void:
	var C28 = load("res://scripts/chapter28o.gd")
	if not C28.has_method("suru_engeller"):
		print("SURUKESISIM arac_yok (taban kodu: chapter28o.suru_engeller yok)")
	var hz: float = ch.get("HAUL_Z") if ch.get("HAUL_Z") != null else 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2808
	var izgara: Array = []
	for i in 28:
		var row := i / 7
		var col := i % 7
		var c := Vector3(-6.0 - col * 3.8 + rng.randf_range(-0.9, 0.9), 0, hz + 17.0 + row * 3.8 + rng.randf_range(-0.7, 0.7))
		var yaw := PI * 0.5 + rng.randf_range(-0.5, 0.5) + (PI if row % 2 == 1 and rng.randf() < 0.3 else 0.0)
		rng.randi()
		izgara.append(Transform3D(Basis(Vector3.UP, yaw), c))
	var sonra: Array = ch.get_meta("suru_xs", izgara) if ch.has_meta("suru_xs") else izgara
	# engeller: sahneden okunanlar bölümün kendi işleviyle (varsa); yoksa yalnız sabit liste (aynı kod araçta)
	var eng: Array = C28.suru_engeller(O, hz, ch._sahne_engeller() if ch.has_method("_sahne_engeller") else []) if C28.has_method("suru_engeller") else _engeller_arac(O, hz)
	for etiket: String in ["once", "sonra"]:
		var xs: Array = izgara if etiket == "once" else sonra
		var n := 0
		var turler := {}
		for i in xs.size():
			var diger: Array = xs.slice(0, i) + xs.slice(i + 1)
			var r: String = C28.suru_cakisir(xs[i], eng, diger) if C28.has_method("suru_cakisir") else ""
			if r != "":
				n += 1
				turler[r] = int(turler.get(r, 0)) + 1
		print("SURUKESISIM_%s n=%d turler=%s cift=%d" % [etiket, n, turler, xs.size()])


func _engeller_arac(_O: Vector3, _hz: float) -> Array:
	return []


## KUTUARABA (DÜZELTME 11): topçu ordugâhı gülle arabalarının yerinde (x −20/24/48, z 138-140 + O) Dressing ağında düz
## renkli kutu/disk/küre ilkelleri: arabanın eski renkleri (WOOD kasa, 4a3020 tekerlek, 8a8478 gülle) 3 m içinde
func _kutu_araba() -> void:
	var O: Vector3 = ch.get("O") if ch.get("O") != null else Vector3.ZERO
	var hedef := [Color("4a3020"), Color("8a8478")]
	var n := 0
	for k in 3:
		var p := Vector3([-20.0, 24.0, 48.0][k], 0, [140.0, 139.0, 138.0][k] + O.z)
		var var_ := false
		for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var ab := mi.global_transform * mi.get_aabb()
			if not ab.grow(3.0).has_point(Vector3(p.x, ab.get_center().y, p.z)):
				continue
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() <= Mesh.ARRAY_COLOR or not (arr[Mesh.ARRAY_COLOR] is PackedColorArray):
					continue
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
				for i in mini(v.size(), c.size()):
					var w := mi.global_transform * v[i]
					if Vector2(w.x - p.x, w.z - p.z).length() > 3.0:
						continue
					var cs := c[i].linear_to_srgb()
					for h: Color in hedef:
						if absf(cs.r - h.r) + absf(cs.g - h.g) + absf(cs.b - h.b) < 0.03:
							var_ = true
					if var_:
						break
				if var_:
					break
			if var_:
				break
		if var_:
			n += 1
		print("KUTUARABA_SATIR araba=%d kutu=%s" % [k, var_])
	print("KUTUARABA n=%d" % n)
