extends Node3D
## W19-M stüdyo (ölçü aracı; oyun bunu yüklemez): kadro modelleri yan yana; tepki (emote), tepki klibi ve elden ele
## eşya devri senaryolarını SABİT kare adımında oynatır. Her karede her kişinin el, dirsek ve omuz kemiklerini kişinin
## kendi uzayında (dünya ölçüsü, m) CSV'ye yazar; resim=1 ise her kişiyi her açıdan çeker (şerit: tools/w19m/serit.py).
## godot --fixed-fps 30 --path . res://tests/_w19m/stu.tscn -- cikti=<dizin> kim=fatih,nihat2 senaryo=e fps=30 [resim=1]
## Senaryolar (olay zamanları saniye; kare = sn × fps):
##   e[:tür+tür..]  9 tepki (wave, surprise, cheer, point, shrug, arms_cross, laugh, facepalm, think) 5 sn arayla
##   e2[:tür+..]    Tripo tepki klipleri (wave, nod, kahkaha, arms_cross, surprise, cheer) 6 sn arayla
##   kk:<tür>       tepki klibi sürerken (1,0 sn) 2,2 sn'de konuşma başlar, 5,0'da biter
##   ke:<tür>       konuşma başında tepki (3. bölüm Hikmet D3_H_17): konuşma 1,0-6,0 sn, tepki 1,1 sn
##   v              çift sıradaki eşyayı (form) tek sıradakine verir (yüz yüze, ara=1,1 m); esya=<id>, oku=1 okur,
##                  spin=1 alan elinde döndürür (12'de Fatih'in incelemesi: Person.DEVIR_BAK pozu)
##   y              sini (carry tray) 0,5 sn'de alınır, 2,0 sn'de 0,52 m öndeki kütüğe elle konur (Person.put_carry); olc=ölçek
var _kisi: Array = []
var _svs: Array = []
var _dir := ""
var _kare := 0
var _son := 150
var _olay: Array = []
var _boy := Vector2i(400, 400)
var _acilar := ["on34", "yan"]
var _fps := 30.0
var _resim := false
var _csv: FileAccess
var _ver_m: Dictionary = {}
var _onceq: Dictionary = {}
var _em_no := 0


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "7")))
	KumOva.kur(self)
	_dir = _arg("cikti", "/root/is/w19/m/st/deneme")
	DirAccess.make_dir_recursive_absolute(_dir)
	_fps = float(_arg("fps", "30"))
	_resim = _arg("resim", "0") == "1"
	if _arg("aci") != "":
		_acilar = _arg("aci").split(",")
	var ana := Camera3D.new()
	add_child(ana)
	var x := 0.0
	var adlar := _arg("kim", "fatih,nihat2,asker_yeniceri").split(",")
	for ad in adlar:
		var s := Person.new({"coat": Color("6a5a4a"), "pants": Color("3a3a3a"), "hat": "none"})
		s.set_meta("gderi_model", ad)
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		s.name = "K_" + ad
		add_child(s)
		s.position = Vector3(x, 0, 0)
		_kisi.append(s)
		x += 2.4
	ana.position = Vector3(x * 0.5 - 1.2, 1.5, 7.0)
	ana.look_at(Vector3(x * 0.5 - 1.2, 1.1, 0))
	ana.current = true
	if _resim:
		for s: Person in _kisi:
			for aci in _acilar:
				var sv := SubViewport.new()
				sv.size = _boy
				sv.msaa_3d = Viewport.MSAA_2X
				sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				var kam := Camera3D.new()
				kam.fov = 38.0
				kam.near = 0.05
				kam.far = 40.0
				sv.add_child(kam)
				add_child(sv)
				kam.current = true
				_svs.append([s, aci, sv, kam])
	_csv = FileAccess.open(_dir.path_join("kol.csv"), FileAccess.WRITE)
	_csv.store_line("k,t,model,w2,lock,em,talk,anim,held,hLx,hLy,hLz,hRx,hRy,hRz,eLx,eLy,eLz,eRx,eRy,eRz,sLx,sLy,sLz,sRx,sRy,sRz,gLx,gLy,gLz,gRx,gRy,gRz,ix,iy,iz,iqx,iqy,iqz,iqw,nx,ny,nz,ib,dqL,dqR,fLx,fLy,fLz,fRx,fRy,fRz")
	_senaryo(_arg("senaryo", "e"))
	print("STU basla kim=%s senaryo=%s son=%d fps=%.0f" % [",".join(adlar), _arg("senaryo", "e"), _son, _fps])


func _k(sn: float) -> int:
	return int(round(sn * _fps))


## Olay: [kare, Callable]
func _senaryo(sn: String) -> void:
	var tur := sn.split(":")
	if tur[0] == "e" or tur[0] == "e2":
		var liste := "wave+surprise+cheer+point+shrug+arms_cross+laugh+facepalm+think" if tur[0] == "e" else "wave+nod+kahkaha+arms_cross+surprise+cheer"
		if tur.size() > 1:
			liste = tur[1]
		var t := 1.0
		var ara := 5.0 if tur[0] == "e" else 6.0
		for e in liste.split("+"):
			_olay.append([_k(t), _emote.bind(e)])
			t += ara
		_son = _k(t)
	elif tur[0] == "ke":
		_olay.append([_k(1.0), _konus.bind(true)])
		_olay.append([_k(1.1), _emote.bind(tur[1] if tur.size() > 1 else "surprise")])
		_olay.append([_k(6.0), _konus.bind(false)])
		_son = _k(8.0)
	elif tur[0] == "kk":
		# Tepki klibi sürerken konuşma başlar (klip TEPKI_KES içinde bitmeli)
		_olay.append([_k(1.0), _emote.bind(tur[1] if tur.size() > 1 else "arms_cross")])
		_olay.append([_k(2.2), _konus.bind(true)])
		_olay.append([_k(5.0), _konus.bind(false)])
		_son = _k(7.0)
	elif tur[0] == "ky":
		# Tepki klibi sürerken yürümeye başlar (klip yürüyüşte hemen bitmeli; GDERI_TEPKIYURU0=1: eski yol)
		_olay.append([_k(1.0), _emote.bind(tur[1] if tur.size() > 1 else "arms_cross")])
		_olay.append([_k(2.0), _yuru])
		_son = _k(5.0)
	elif tur[0] == "y":
		# W19M onarım 2 (adım 16 drop_carry elle): sini iki elde (carry tray), 1,5 sn'de 0,52 m öndeki kütüğe konur
		# (ara bölüm Edirne: Radu RADU_SINI'de, sini LOG + (0,22, 0,68, 0)); put_carry hızlı otomatik testte eski yola düşer
		GameState.pace = true
		# Sini 0,5 sn'de alınır (kişi önce boşta klibinde: oyunda Radu siniyi almadan önce yürüyordu; 2. karede alınca
		# GDeri hiç klip oynatmamış oluyor, katman 1'e ilk inişte kalça ortalaması sıfırdan başlıyordu: y1 boyun 19 cm/kare)
		_olay.append([_k(0.5), _yuk_kur])
		_olay.append([_k(2.0), _yuk_koy])
		_son = _k(5.0)
	elif tur[0] == "v":
		_olay.append([2, _karsilikli])
		_olay.append([_k(0.7), _ver_tut])
		_olay.append([_k(2.5), _ver])
		_son = _k(6.0)


## Kütük (Props.cyl; edirne_palace eski kütüğü: yarıçap 0,24, üstü 0,66) ve sini: _ver_m'e yazılır (CSV eşya sütunları, ib)
func _yuk_kur() -> void:
	for i in _kisi.size():
		var s: Person = _kisi[i]
		# olc: kişi ölçeği (Radu 0,86: interlude_edirne)
		s.scale = Vector3.ONE * float(_arg("olc", "1"))
		s.carry("tray")
		_ver_m[i] = s._carried
		var kt := Node3D.new()
		add_child(kt)
		kt.global_position = s.global_position + s.global_basis.z * 0.52
		Props.cyl(kt, 0.24, 0.92, Vector3(0, 0.42, 0), Color("8a6a48"), Vector3(0, 0, 90), 8)


func _yuk_koy() -> void:
	for i in _kisi.size():
		_yuk_bir(_kisi[i], i)


func _yuk_bir(s: Person, i: int) -> void:
	var k0 := _kare
	print("YUK bas %d %s" % [_kare, s.get_meta("gderi_model")])
	var t := await s.put_carry(s.global_position + s.global_basis.z * 0.52 + Vector3(0, 0.68, 0))
	if t:
		_ver_m[i] = t
	print("YUK son %d %s sure=%.3f sini=%s" % [_kare, s.get_meta("gderi_model"), (_kare - k0) / _fps, str(t.global_position if t else Vector3.ZERO)])


func _yuru() -> void:
	for s: Person in _kisi:
		print("YURU %d %s" % [_kare, s.get_meta("gderi_model")])
		var tw := s.create_tween()
		tw.tween_property(s, "position", s.position + s.global_basis.z * 2.4, 2.0)


func _konus(v: bool) -> void:
	for s: Person in _kisi:
		s.talking = v
		print("KONUS %d %s %s" % [_kare, s.get_meta("gderi_model"), str(v)])


func _emote(t: String) -> void:
	_em_no += 1
	for s: Person in _kisi:
		_emote_bir(s, t, _em_no)


func _emote_bir(s: Person, t: String, no: int) -> void:
	var m := str(s.get_meta("gderi_model"))
	var g = s.get_node_or_null("GDeri")
	print("EMOTE bas %d %s %s %d olcek=%.3f ef=%d" % [_kare, m, t, no, float(g.get("olcek")) if g else 0.0, Engine.get_process_frames()])
	var k0 := _kare
	await s.emote(t)
	print("EMOTE son %d %s %s %d sure=%.3f" % [_kare, m, t, no, (_kare - k0) / _fps])


## Kişiler çift çift karşılıklı: çift sıradaki verir, tek sıradaki alır (yüz yüze)
func _karsilikli() -> void:
	for i in range(0, _kisi.size() - 1, 2):
		var a: Person = _kisi[i]
		var b: Person = _kisi[i + 1]
		b.position = a.position + Vector3(float(_arg("yan", "0")), float(_arg("yuk", "0")), float(_arg("ara", "1.1")))
		# Oyundaki Fatih 1,08 ölçekli (otag_hall); alan ölçeği
		b.scale = Vector3.ONE * float(_arg("aolc", "1"))
		var yuk := float(_arg("yuk", "0"))
		if yuk > 0.01:
			# Alan yüksekte (10a/12 otağ: Fatih kürsüde, iç oğlanından 0,7 m yukarıda): alanın altına çarpışmalı kürsü (kişi
			# yere oturmayı çarpışmadan okur; çarpışmasız yuk kişiyi zemine indiriyordu)
			var kb := StaticBody3D.new()
			var ks := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.4, yuk, 1.0)
			ks.shape = bs
			kb.add_child(ks)
			var km := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = bs.size
			km.mesh = bm
			kb.add_child(km)
			add_child(kb)
			kb.global_position = Vector3(b.global_position.x, yuk * 0.5, b.global_position.z + 0.35)
		a.face_toward(b.global_position)
		b.face_toward(a.global_position)
		if _arg("alici", "0") == "1":
			# 10a: iç oğlanı formu Nihat'tan alırken gösterme alıcısı (Fatih) arkasında (goster_alici)
			var al := Node3D.new()
			add_child(al)
			al.global_position = b.global_position + (b.global_position - a.global_position).normalized() * 2.0 + Vector3(0, 1.5, 0)
			b.set_meta("goster_alici", al)


func _ver_tut() -> void:
	for i in range(0, _kisi.size() - 1, 2):
		var mdl := Handover.form_model()
		if _arg("esya", "") != "":
			# 12: Tolga'nın eşyası (telefon, küp...) iç oğlanının elinde Fatih'e gider (chapter12 _give_to_fatih ile aynı kurulum)
			mdl.free()
			mdl = Items.build(_arg("esya", ""))
			mdl.scale = Vector3.ONE * 0.6
			Props.strip_outlines(mdl)
		_ver_m[i] = mdl
		(_kisi[i] as Person).hold_item(mdl, _arg("vok", "0") == "1", false)


func _ver() -> void:
	for i in range(0, _kisi.size() - 1, 2):
		var a: Person = _kisi[i]
		var b: Person = _kisi[i + 1]
		print("VER bas %d" % _kare)
		if b.has_method("receive_from") and not OS.has_environment("GDERI_DEVIR0"):
			_ver_bir(b, a, _ver_m[i])
		else:
			var from := a.global_position + Vector3(0, 1.2, 0)
			var g = a.get_node_or_null("GDeri")
			if g != null and g.has_method("el_konumu"):
				from = g.el_konumu("r")
			var mdl := Handover.form_model()
			if _arg("esya", "") != "":
				mdl.free()
				mdl = Items.build(_arg("esya", ""))
				mdl.scale = Vector3.ONE * 0.6
				Props.strip_outlines(mdl)
			a.release_item()
			_ver_m[i] = mdl
			b.receive_item(mdl, from, _arg("oku", "0") == "1", _arg("spin", "0") == "1")


func _ver_bir(b: Person, a: Person, mdl: Node3D) -> void:
	var k0 := _kare
	await b.receive_from(a, mdl, _arg("oku", "0") == "1", _arg("spin", "0") == "1")
	print("VER son %d sure=%.3f" % [_kare, (_kare - k0) / _fps])


func _process(_delta: float) -> void:
	for o in _olay:
		if int(o[0]) == _kare:
			(o[1] as Callable).call()
	for e in _svs:
		var s: Person = e[0]
		var kam: Camera3D = e[3]
		var gb := s.global_basis.orthonormalized()
		var odak := s.global_position + Vector3(0, 1.15, 0)
		var ofs: Vector3 = Vector3(0.9, 0.35, 2.1) if e[1] == "on34" else (Vector3(2.4, 0.2, 0.25) if e[1] == "yan" else Vector3(0, 0.3, 2.3))
		if e[1] == "yan" and _arg("senaryo", "e").begins_with("v"):
			# Devirde iki kişi birlikte: kamera ikisinin ortasına yandan bakar
			var i := _kisi.find(s)
			var es: Person = _kisi[i + 1] if i % 2 == 0 and i + 1 < _kisi.size() else (_kisi[i - 1] if i % 2 == 1 else s)
			odak = (s.global_position + es.global_position) * 0.5 + Vector3(0, 1.15, 0)
			ofs = Vector3(2.6, 0.15, 0.0)
		kam.global_position = odak + gb.x * ofs.x + Vector3.UP * ofs.y + gb.z * ofs.z
		kam.look_at(odak, Vector3.UP)
	_kare += 1
	if _kare > _son:
		_csv.flush()
		get_tree().quit()
		return
	# Başsızda GDeri aktarımı bir sonraki karenin process_frame'inde (g_deri.gd _tum): okunan poz bir kare önceki, aralık aynı
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var k := _kare - 1
	if _resim:
		for e in _svs:
			var s: Person = e[0]
			var img := (e[2] as SubViewport).get_texture().get_image()
			if img != null and not img.is_empty():
				img.save_jpg(_dir.path_join("%s_%s_%03d.jpg" % [str(s.get_meta("gderi_model")), e[1], k]), 0.88)
	var sat := "STUK %d" % k
	for i in _kisi.size():
		var s: Person = _kisi[i]
		var g = s.get_node_or_null("GDeri")
		var r: Rig = s.rig
		var em := str(r.get("emote_tur")) if r.get("emote_tur") != null else ""
		sat += " | %s w2=%.2f lock=%d em=%s talk=%d anim=%s ar=%s er=%.2f al=%s el=%.2f" % [str(s.get_meta("gderi_model")),
			float(g.get("_w2")) if g else -1.0, r.lock, em, 1 if s.talking else 0, str(g.get("_anim")) if g else "",
			str(r.arm_r.rotation.snapped(Vector3.ONE * 0.01)), r.elbow_r.rotation.x if r.elbow_r else 0.0,
			str(r.arm_l.rotation.snapped(Vector3.ONE * 0.01)), r.elbow_l.rotation.x if r.elbow_l else 0.0]
		_satir(k, s, g, r, em, i)
	print(sat)


## CSV satırı: kemikler kişi uzayında; gL/gR elin dünya konumu; i* devredilen eşyanın dünya konumu ve dönüşü
func _satir(k: int, s: Person, g, r: Rig, em: String, i: int) -> void:
	if g == null or g.get("skel") == null:
		return
	var sk := g.get("skel") as Skeleton3D
	var inv := s.global_basis.orthonormalized().inverse()
	var o := s.global_position
	var gx := sk.global_transform
	var el := {}
	for z: Dictionary in g.get("_zincir"):
		if z["tur"] == "bacak":
			# Ayak kemiği (kişi uzayı): G34 dokunuşunun (_hip_sabitle) ayak kayması ölçüsü
			el["f" + str(z["yan"])] = inv * (gx * sk.get_bone_global_pose((z["kem"] as Array)[2]).origin - o)
			continue
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var y: String = z["yan"]
		el["s" + y] = inv * (gx * sk.get_bone_global_pose(kem[0]).origin - o)
		el["e" + y] = inv * (gx * sk.get_bone_global_pose(kem[1]).origin - o)
		el["h" + y] = inv * (gx * sk.get_bone_global_pose(kem[2]).origin - o)
		el["g" + y] = gx * sk.get_bone_global_pose(kem[2]).origin
		el["q" + y] = (gx.basis * sk.get_bone_global_pose(kem[2]).basis).orthonormalized().get_rotation_quaternion()
	if el.size() < 10:
		return
	var held := 1 if r._held != null and is_instance_valid(r._held) else 0
	var sat := "%d,%.4f,%s,%.3f,%d,%s,%d,%s,%d" % [k, k / _fps, str(s.get_meta("gderi_model")), float(g.get("_w2")), r.lock, em,
		1 if s.talking else 0, str(g.get("_anim")), held]
	for a in ["hl", "hr", "el", "er", "sl", "sr", "gl", "gr"]:
		var p: Vector3 = el[a]
		sat += ",%.4f,%.4f,%.4f" % [p.x, p.y, p.z]
	var m: Node3D = null
	for j in _ver_m:
		if j == i or j + 1 == i:
			m = _ver_m[j]
	if m != null and is_instance_valid(m) and m.is_inside_tree():
		var q := m.global_basis.orthonormalized().get_rotation_quaternion()
		sat += ",%.4f,%.4f,%.4f,%.5f,%.5f,%.5f,%.5f" % [m.global_position.x, m.global_position.y, m.global_position.z, q.x, q.y, q.z, q.w]
	else:
		sat += ",,,,,,,"
	# Boyun kemiği (gövdenin yeri; omuz kemiği kol kavuşturunca öne çıkar)
	var nb := int(g.get("_boyun_i"))
	var nv := inv * (gx * sk.get_bone_global_pose(nb).origin - o)
	sat += ",%.4f,%.4f,%.4f" % [nv.x, nv.y, nv.z]
	# ib: devredilen eşyanın ağ kutusuna bu kişinin en yakın elinin uzaklığı (m; eşya tutuluyorsa ~0)
	if m != null and is_instance_valid(m) and m.is_inside_tree():
		var kut := _kutu(m)
		var xi := m.global_transform.affine_inverse()
		var en := 1e9
		for a in ["gl", "gr"]:
			var h: Vector3 = el[a]
			var yl := xi * h
			var c := yl.clamp(kut.position, kut.end)
			en = minf(en, (m.global_transform * c).distance_to(h))
		sat += ",%.4f" % en
	else:
		sat += ","
	# dqL, dqR: el kemiğinin dünya dönüşünün kare başı değişimi (derece; el bileği sıçraması)
	for y in ["l", "r"]:
		var q: Quaternion = el["q" + y]
		var anah := "%d%s" % [i, y]
		sat += ",%.2f" % (rad_to_deg(q.angle_to(_onceq[anah])) if _onceq.has(anah) else 0.0)
		_onceq[anah] = q
	for y in ["l", "r"]:
		var f: Vector3 = el.get("f" + y, Vector3.ZERO)
		sat += ",%.4f,%.4f,%.4f" % [f.x, f.y, f.z]
	_csv.store_line(sat)


## Eşyanın kendi uzayında ağlarının birleşik kutusu
func _kutu(m: Node3D) -> AABB:
	var inv := m.global_transform.affine_inverse()
	var ab := AABB()
	var ilk := true
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := inv * mi.global_transform
		var b := t * mi.mesh.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab
