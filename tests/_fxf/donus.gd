extends Node3D
## W20 FX-F: ani dönüş ölçüsü (3 Hikmet chapter3.gd:513 `hikmet.rotation.y = -PI / 2` ve _walk_hikmet face_toward: kişinin
## kökü tek karede 90° dönüyordu).
##   kip=dur (varsayılan): kişi yuru sn v hızla yürür, durduğu karede kökü tek karede don derece döner, sonra kal sn durur.
##   kip=basla: kişi kal sn durur, sonra kökü tek karede don derece döner ve AYNI karede yeni yöne v hızla yuru sn yürür
##     (oyundaki _walk_hikmet: face_toward + doğrusal konum tween'i).
##   kip=yol (W20 FX-F onarım): kişi hep v hızla yürür; kal sn sonra gidiş yönü don derece döner, kökü person.gd kendisi
##     gidiş yönüne lerp_angle(delta*8) ile döndürür (yürürken yol dönüşü; 34o osmanli_isci ayak_kayma adayı).
## Kare başı CSV: kök yönü, görünen gövde (iskelet) yönü, yengeç açısı (gövdenin önü ile kökün gidiş yönü arası), ayakların
## dünya yeri, basılı/adım durumu, iki ayak arası.
## Özet (DONUS satırı): görünen dönüşün kare başı en büyük adımı (°), 90°'nin %90'ına varış süresi, basılı ayağın kilitliyken
## değme noktasının (bilek ile parmak kökünün az kayanı) en çok kayışı (cm; AYAKKAYMA eşiği 6 cm), adım/basış sayısı, en büyük yengeç açısı ve 30°'yi aştığı süre, dönüşten sonraki 1 sn'de
## en büyük ayak arası (m).
## W20 FX-F onarım (çürütücü): GAyak'ın ayak indisi (0 = GDeri zincirinin "l" yanı) zincirin kendi ayak kemiğiyle eşlenir
## (eskiden modelin L_Foot/R_Foot'uyla: ters, basılı ayağın kayışı öbür ayaktan ölçülüyordu).
## taban_kayis_cm / kayma_sn: oyundaki AYAKKAYMA ölçüsünün aynısı (ayak_denet.gd G34d): GAyak.taban_dunya'nın iki ölçümde de
## zemine (2,5 cm) değen taban noktalarının yatay yer değiştirmesinin EN KÜÇÜĞÜ (yuvarlanan/dayanağı çevresinde dönen ayakta
## yerdeki nokta yerinde); temas sürdükçe toplanır (cm). kayma_sn: bu hızın 4 cm/sn'yi aralıksız aştığı en uzun süre
## (oyunda > 0,15 sn = ayak_kayma satırı).
## png=1: xvfb altında dönüşten 0,2 sn önce 1,4 sn sonrasına dek 15 kare/sn kare kaydı (yeni gidiş yönünün yanından).
## godot --headless --fixed-fps 60 --path . res://tests/_fxf/donus.tscn -- model=hikmet,nihat2 cikti=<dizin> [etiket=x]
##   [kip=dur|basla] [don=90] [v=0.87] [yuru=1.5] [kal=2] [fps=60] [png=0]   model=HIKMET: oyundaki Hikmet sınıfı
var _cikti := "user://donus"
var _etiket := "x"
var _kip := "dur"
var _don := 90.0
var _v := 0.87
var _yuru := 1.5
var _kal := 2.0
var _fps := 60.0
var _png := false
const TabanOlc := preload("res://tests/_fxf/taban_olc.gd")


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var modeller: Array = ["hikmet"]
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"model": modeller = Array(kv[1].split(","))
			"cikti": _cikti = kv[1]
			"etiket": _etiket = kv[1]
			"kip": _kip = kv[1]
			"don": _don = float(kv[1])
			"v": _v = float(kv[1])
			"yuru": _yuru = float(kv[1])
			"kal": _kal = float(kv[1])
			"fps": _fps = float(kv[1])
			"png": _png = kv[1] == "1"
	DirAccess.make_dir_recursive_absolute(_cikti)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sira := 0
	for m in modeller:
		var p: Node3D
		if m == "HIKMET":
			p = Hikmet.new()
		else:
			p = Person.new({"coat": Color("6a4a2a")})
			if str(m).begins_with("tip:"):
				p.set_meta("gderi_tip", str(m).substr(4))      # kadro modeli tipi (34o halkı: osm_isci)
			else:
				p.set_meta("gderi_model", m)
			p.set_meta("no_chat", true)
		add_child(p)
		p.position = Vector3(-20.0, 0, -30.0 + sira * 4.0)
		p.rotation.y = PI / 2.0
		sira += 1
		await _olc(p, str(m), kam)
		p.queue_free()
		await get_tree().process_frame
	print("DONUS BITTI")
	get_tree().quit(0)


func _yon(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


func _olc(p: Node3D, ad: String, kam: Camera3D) -> void:
	for i in int(40 * _fps / 60.0):
		await get_tree().process_frame
	var g = p.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("DONUS %s model yok" % ad)
		return
	var sk: Skeleton3D = g.skel
	# GAyak indisi s (0: zincirin "l" yanı) -> o zincirin ayak kemiği
	var ayak_k := [-1, -1]
	var parmak_k := [-1, -1]
	for z: Dictionary in g._zincir:
		if z["tur"] == "bacak":
			var s := 0 if z["yan"] == "l" else 1
			ayak_k[s] = int(z["kem"][2])
			var cc := sk.get_bone_children(ayak_k[s])
			parmak_k[s] = int(cc[0]) if cc.size() > 0 else ayak_k[s]
	var f := FileAccess.open("%s/%s_%s.csv" % [_cikti, _etiket, ad], FileAccess.WRITE)
	f.store_line("t,faz,kok_yon,gorunen_yon,yengec,ayak_ara,A0x,A0z,A1x,A1z,bas0,bas1,adim0,adim1,T0,T1")
	var dt := 1.0 / _fps
	var t := 0.0
	var dondu := false
	var y0 := 0.0
	var en_adim := 0.0
	var onceki := INF
	var varis := -1.0
	var kay := [0.0, 0.0]
	var kay_en := [0.0, 0.0]
	var kay_kare := 0
	var son_ayak: Array = [Vector3.INF, Vector3.INF]
	var son_parmak: Array = [Vector3.INF, Vector3.INF]
	var adim_say := 0
	var onceki_adim := [-1.0, -1.0]
	var onceki_bas := [true, true]
	var yengec_en := 0.0
	var yengec_sure := 0.0
	var ayak_ara_en := 0.0
	var to = TabanOlc.new()      # oyundaki AYAKKAYMA'nın taban ölçüsü
	var basla := _kip == "basla"
	var yol := _kip == "yol"
	var t_don := _kal if basla or yol else _yuru
	var hedef := 0.0
	var t_son := _kal + _yuru
	var png_t := 1.0
	var png_k := 0
	# Modelin iskeleti ile kökün yön farkı (duruşta, dönüş farkı yokken): görünen yön köke göre bu farktan arınır
	var y_fark := wrapf(_yon(sk.global_basis.orthonormalized()) - _yon(p.global_basis), -PI, PI)
	while t < t_son:
		var yuru := true if yol else ((t >= t_don) if basla else (t < _yuru))
		if not dondu and t >= t_don:
			dondu = true
			y0 = _yon(sk.global_basis.orthonormalized()) - y_fark
			if yol:
				hedef = p.rotation.y + deg_to_rad(_don)
			else:
				p.rotation.y += deg_to_rad(_don)
		var ileri := p.global_transform.basis.z.normalized()
		if yol and dondu:
			ileri = Basis(Vector3.UP, hedef).z.normalized()      # kökü person.gd kendisi gidiş yönüne döndürür (_walk_face)
		if yuru:
			p.position += ileri * _v * dt
		if _png:
			# yeni gidiş yönünün solundan (oyundaki tamyan gibi), bel hizası
			var sol := Vector3.UP.cross(ileri).normalized()
			kam.global_position = p.global_position + sol * 3.4 + Vector3(0, 1.0, 0)
		else:
			kam.global_position = p.global_position + Vector3(3.0, 1.6, 3.0)
		kam.look_at(p.global_position + Vector3(0, 0.85, 0))
		await get_tree().process_frame
		if _png:
			await RenderingServer.frame_post_draw      # çizilen kare ölçülür (çizimde aktarım frame_pre_draw'da)
		t += dt
		var gy := _yon(sk.global_basis.orthonormalized()) - y_fark
		var ga = g._ga
		var ayak := []
		var parmak := []
		for s in 2:
			ayak.append(sk.global_transform * sk.get_bone_global_pose(ayak_k[s]).origin)
			parmak.append(sk.global_transform * sk.get_bone_global_pose(parmak_k[s]).origin)
		var bs := [false, false]
		var ad_ := [-1.0, -1.0]
		if ga != null:
			bs = [bool(ga.bas[0]), bool(ga.bas[1])]
			ad_ = [float(ga.adim[0]), float(ga.adim[1])]
		to.kare(p, ga, dt, dondu)
		var yengec := 0.0
		if yuru:
			yengec = absf(rad_to_deg(wrapf(gy - _yon(p.global_basis), -PI, PI)))
		var ara := Vector2((ayak[0] as Vector3).x - (ayak[1] as Vector3).x, (ayak[0] as Vector3).z - (ayak[1] as Vector3).z).length()
		if dondu:
			if onceki != INF:
				en_adim = maxf(en_adim, absf(rad_to_deg(wrapf(gy - onceki, -PI, PI))))
			var gid := absf(rad_to_deg(wrapf(gy - y0, -PI, PI)))
			if varis < 0.0 and gid >= absf(_don) * 0.9:
				varis = t - t_don
			yengec_en = maxf(yengec_en, yengec)
			if yengec > 30.0:
				yengec_sure += dt
			if t - t_don < 1.0:
				ayak_ara_en = maxf(ayak_ara_en, ara)
			for s in 2:
				if (ad_[s] >= 0.0 and onceki_adim[s] < 0.0) or (bs[s] and not onceki_bas[s]):
					adim_say += 1
				onceki_bas[s] = bs[s]
				if bs[s] and son_ayak[s] != Vector3.INF:
					# Değme noktasının kayışı: bilek ile parmak kökünden az kayanı (ayak topuk ya da parmak kökü üstünde
					# dönerken öbür nokta yay çizer; o kayma değildir)
					var d := minf(Vector2((ayak[s] as Vector3).x - (son_ayak[s] as Vector3).x, (ayak[s] as Vector3).z - (son_ayak[s] as Vector3).z).length(),
						Vector2((parmak[s] as Vector3).x - (son_parmak[s] as Vector3).x, (parmak[s] as Vector3).z - (son_parmak[s] as Vector3).z).length())
					kay[s] = float(kay[s]) + d
					if d > 0.004:
						kay_kare += 1
				else:
					kay[s] = 0.0
				kay_en[s] = maxf(float(kay_en[s]), float(kay[s]))
				son_ayak[s] = ayak[s] if bs[s] else Vector3.INF
				son_parmak[s] = parmak[s]
			onceki_adim = ad_.duplicate()
		onceki = gy
		if _png and t >= t_don - 0.2 and t <= t_don + 1.4:
			png_t += dt
			if png_t >= 1.0 / 15.0 - 0.0001:
				png_t = 0.0
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_yan_%02d.png" % [_cikti, _etiket, ad, png_k])
				png_k += 1
		f.store_line("%.3f,%s,%.1f,%.1f,%.1f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%d,%.2f,%.2f,%.2f,%.2f" % [t, "yuru" if yuru else "kal",
			rad_to_deg(_yon(p.global_basis)), rad_to_deg(gy), yengec, ara, ayak[0].x, ayak[0].z, ayak[1].x, ayak[1].z,
			1 if bs[0] else 0, 1 if bs[1] else 0, ad_[0], ad_[1], float(to.son[0]) * 100.0, float(to.son[1]) * 100.0])
	f.close()
	print("DONUS %s kip=%s don=%.0f fps=%.0f kare_en_adim=%.1f varis90=%.2f basili_kayis_cm 0=%.1f 1=%.1f kayan_kare=%d adim=%d yengec_en=%.0f yengec30_sn=%.2f ayak_ara_en=%.2f taban_kayis_cm 0=%.1f 1=%.1f kayma_sn=%.2f" % [
		ad, _kip, _don, _fps, en_adim, varis, float(kay_en[0]) * 100.0, float(kay_en[1]) * 100.0, kay_kare, adim_say,
		yengec_en, yengec_sure, ayak_ara_en, float(to.kayis_en[0]) * 100.0, float(to.kayis_en[1]) * 100.0, float(to.sure_en)])
