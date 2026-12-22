extends Node3D
## W20 FX-E onarım (#7a, çürütücü önemli 5): K1 geçiş karışımı (GDeri _kay_w) ile eşya-el ayrılmasının POZİTİF DENETİMLİ
## her-kare ölçüsü. Katman 1'de (boşta klibi) duran kişilere aynı anda (2,0 sn) eşya verilir; k1 düşer, karışım başlar.
## Her karede KAVRAMAAUDIT'in koşullarıyla (_seyrek 1, görünür, _w2 >= 1, kv_t bu kare, erim içinde) GDeri.kavrama_olc
## ölçülür (denetim 1 sn'de bir ölçüyor; burada her kare). Türler (kişi başına bir):
##   kavra: küçük kavranan eşya (telefon; KAY_ESYA yolu)  goster: gösterilen form (gy_t)  oku: okunan form (_held_read)
##   tepsi: yassı (FX-C)  devir: elden ele (Person.receive_from, veren yanında)
## Satırlar: KAYKARE tur=<> f=<> t=<> kay_w=<> avuc=<> uc=<> (yalnız ölçülebilen karede) ve sonda KAYSONUC tur=<> olculen=<>
## esik_ustu=<> en_avuc=<> en_uc=<>. Yavaş kare: --fixed-fps 3 (dt >= KARISIM: w2 karışımın ilk karesinde 1'e varır).
## konus=1 (pozitif denetim): karışım yalnız k1 düşerken kollar katman 2'de bekliyorsa başlar (_w2k > 0: satır sonu, kol
## dinlenmemiş). Kişi 0,5 sn'den eşyanın geleceği andan 0,3 sn öncesine dek konuşur (talking); eşya satır sonundan 0,3 sn
## sonra ele gelir (W19 K1 tur 2'deki oyun durumu).
## oyun=1: otomatik test kapalı (oyundaki yol; kabzalar yazılmaz): sağ elin kemiği ile tutulan düğümün (Rig.hold_item kabı,
## tutuş noktası) arası karışım karelerinde en çok ve sonda (oyun_karisim_en, oyun_son; m). Başsızda GDeri aktarımı karenin
## başında (process_frame), Rig ondan sonra eşyayı yeniden yazabilir: oyundaki görüntü için ekranlı koşu (xvfb) gerekir, ölçü
## o zaman çizimden sonra (frame_post_draw: GDeri frame_pre_draw'da yerleştirmiş).
## iz=1: her karede her kişinin kolları (KAYIZ: kay_w, w2, kv_t bu karede mi, uzat, kv_tur, ik_bu, el-düğüm).
## godot --headless --fixed-fps 60 --path . res://tests/_fxe/kay_kare.tscn -- [turler=kavra,goster,oku,tepsi,devir] [kim=asker_yeniceri] [konus=1] [oyun=1] [iz=1]

const Ch3 := preload("res://scripts/chapter3.gd")

var _kisi: Array = []      # [tur, Person, (veren)]
var _t := 0.0
var _verildi := false
var _say := {}
## Çizilen karelerde eşyanın sağ el kemiğine göre yeri (oyun=1): [karışım ağırlığı, yer, sol parmak ucu-eşya] — elde duran eşyada sabit
var _elde := {}


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = _arg("oyun", "0") != "1"
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	var turler := _arg("turler", "kavra,goster,oku,tepsi,devir").split(",")
	var x := 0.0
	for tur in turler:
		var s := _kur(_arg("kim", "asker_yeniceri"), Vector3(x, 0, 0))
		var veren: Person = null
		if tur == "devir":
			veren = _kur("nihat2", Vector3(x, 0, 1.1))
			veren.rotation.y = PI
		_kisi.append([tur, s, veren])
		_say[tur] = [0, 0, 0.0, 0.0, 0, 0.0, 0.0]
		x += 2.6
	kam.position = Vector3(x * 0.5 - 1.3, 1.6, 5.0)
	kam.look_at(Vector3(x * 0.5 - 1.3, 1.1, 0))
	kam.current = true
	if not GameState.autotest and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func():
			if _verildi:
				for e: Array in _kisi:
					_olc_oyun(str(e[0]), e[1]))
	print("KAYKARE basla turler=%s fps=%d konus=%s" % [",".join(turler), Engine.physics_ticks_per_second, _arg("konus", "0")])


func _kur(ad: String, p: Vector3) -> Person:
	var s := Person.new({"coat": Color("6a5a4a"), "pants": Color("3a3a3a"), "hat": "none"})
	s.set_meta("gderi_model", ad)
	s.set_meta("no_chat", true)
	s.set_meta("no_talk", true)
	add_child(s)
	s.position = p
	return s


func _ver() -> void:
	for e: Array in _kisi:
		var s: Person = e[1]
		match str(e[0]):
			"kavra":
				var m := Items.build("phone")
				m.scale = Vector3.ONE * 0.6
				s.hold_item(m, false, false)
			"goster":
				s.hold_item(Handover.form_model(), false, false)
			"oku":
				s.hold_item(Handover.form_model(), true, false)
			"tepsi":
				var tray := Node3D.new()
				tray.add_child(Ch3.tepsi_model())
				s.hold_item(tray, false, false)
			"devir":
				var v: Person = e[2]
				v.hold_item(Handover.form_model(), false, false)
				get_tree().create_timer(1.0, false).timeout.connect(func(): s.receive_from(v, null, false, false))


func _process(delta: float) -> void:
	_t += delta
	if _arg("konus", "0") == "1":
		for e: Array in _kisi:
			var gel := 3.0 if str(e[0]) == "devir" else 2.0
			(e[1] as Person).talking = _t >= 0.5 and _t < gel - 0.3
	if not _verildi and _t >= 2.0:
		_verildi = true
		_ver()
	if _verildi and _arg("iz", "0") == "1":
		for e: Array in _kisi:
			_iz(str(e[0]), e[1])
	if _verildi:
		for e: Array in _kisi:
			if GameState.autotest:
				_olc(str(e[0]), e[1])
			elif DisplayServer.get_name() == "headless":
				_olc_oyun(str(e[0]), e[1])
	if _t >= float(_arg("son", "6.0")):
		for e: Array in _kisi:
			var c: Array = _say[e[0]]
			print("KAYSONUC tur=%s olculen=%d esik_ustu=%d en_avuc=%.4f en_uc=%.4f karisimda=%d oyun_karisim_en=%.4f oyun_son=%.4f" % [
				e[0], c[0], c[1], c[2], c[3], c[4], c[5], c[6]])
		_elde_yaz()
		get_tree().quit()


## KAVRAMAAUDIT'in (_kavrama_denetle) koşulları; ölçü kavrama_olc (aynı işlev), her karede
func _olc(tur: String, s: Person) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return
	if int(g.get("_seyrek")) != 1 or not s.is_visible_in_tree() or float(g.get("_w2")) < 1.0:
		return
	var f := Engine.get_process_frames()
	for z: Dictionary in g.get("_zincir"):
		if z["tur"] != "kol" or not z.has("kv_P") or int(z.get("kv_t", -9)) != int(g.get("_son_kare")):
			continue
		if float(z.get("uzat", 1.0)) >= float(g.UZAT_EN) - 0.001:
			continue
		var o: Array = g.kavrama_olc(z, z.get("kv_gx", g.skel.global_transform))
		var c: Array = _say[tur]
		c[0] += 1
		c[2] = maxf(c[2], o[0])
		c[3] = maxf(c[3], o[1])
		if float(g.get("_kay_w")) > 0.0:
			c[4] += 1
		if o[0] > g.KAVRAMA_AVUC or o[1] > g.KAVRAMA_UC:
			c[1] += 1
			print("KAYKARE tur=%s f=%d t=%.3f yan=%s kav=%s kay_w=%.2f avuc=%.4f uc=%.4f" % [tur, f, _t, z["yan"],
				str(z.get("kv_tur", "")), float(g.get("_kay_w")), o[0], o[1]])


## Oyundaki yol (otomatik test kapalı): sağ elin çizilen kemiğinin tutulan eşyanın görünen ağlarının kutusuna uzaklığı
func _olc_oyun(tur: String, s: Person) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili() or s.rig._held == null or not is_instance_valid(s.rig._held):
		return
	var n := s.rig._held as Node3D
	var ab := AABB()
	var ilk := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var la := mi.get_aabb()
		for i in 8:
			var w: Vector3 = mi.global_transform * la.get_endpoint(i)
			ab = AABB(w, Vector3.ZERO) if ilk else ab.expand(w)
			ilk = false
	if ilk:
		return
	var sk: Skeleton3D = g.skel
	for z: Dictionary in g.get("_zincir"):
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var el: Vector3 = sk.global_transform * sk.get_bone_global_pose((z["kem"] as Array)[2]).origin
		var d := el.clamp(ab.position, ab.end).distance_to(el)
		var c: Array = _say[tur]
		if float(g.get("_kay_w")) > 0.0 and float(g.get("_w2")) >= 1.0:
			c[4] += 1
			c[5] = maxf(c[5], d)
		c[6] = d
		var ex := sk.global_transform * sk.get_bone_global_pose((z["kem"] as Array)[2])
		if not _elde.has(tur):
			_elde[tur] = []
		(_elde[tur] as Array).append([float(g.get("_kay_w")), ex.orthonormalized().affine_inverse() * _ag_orta(n), _t])


## Çizilen eşyanın ağ merkezi (gösterilen yaprağın ağını _goster_ele elden yerleştirir, kök düğümü görünmez ve geride kalır)
func _ag_orta(n: Node3D) -> Vector3:
	var q := Vector3.ZERO
	var k := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree():
			q += mi.global_transform * mi.get_aabb().get_center()
			k += 1
	return q / k if k > 0 else n.global_position


## Karışımda eşya elde ne kadar kaydı: son tutuştaki yerine en büyük uzaklık (cm), karışım karelerinde ve kare kare en büyük adım
func _elde_yaz() -> void:
	for tur: String in _elde:
		var l: Array = _elde[tur]
		var son: Vector3 = l[-1][1]
		var en := 0.0
		var adim := 0.0
		var n := 0
		for i in l.size():
			if float(l[i][0]) > 0.0:
				n += 1
				en = maxf(en, (l[i][1] as Vector3).distance_to(son))
				if i > 0:
					adim = maxf(adim, (l[i][1] as Vector3).distance_to(l[i - 1][1]))
		print("KAYSONUC2 tur=%s karisim_kare=%d elde_kayma_en=%.1fcm tek_kare_en=%.1fcm" % [tur, n, en * 100.0, adim * 100.0])

func _iz(tur: String, s: Person) -> void:
	var g = s.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return
	var sk: Skeleton3D = g.skel
	var sat := "KAYIZ tur=%s t=%.3f kay_w=%.2f w2=%.2f son=%d" % [tur, _t, float(g.get("_kay_w")), float(g.get("_w2")), int(g.get("_son_kare"))]
	for z: Dictionary in g.get("_zincir"):
		if z["tur"] != "kol":
			continue
		var el: Vector3 = sk.global_transform * sk.get_bone_global_pose((z["kem"] as Array)[2]).origin
		var d := -1.0
		if s.rig._held != null and is_instance_valid(s.rig._held):
			d = el.distance_to((s.rig._held as Node3D).global_position)
		sat += " | %s kvt=%d uzat=%.3f kv=%s ik=%s d=%.3f" % [z["yan"], int(z.get("kv_t", -9)) - int(g.get("_son_kare")),
			float(z.get("uzat", 1.0)), str(z.get("kv_tur", "")), str(z.get("ik_bu", false)), d]
	print(sat)
