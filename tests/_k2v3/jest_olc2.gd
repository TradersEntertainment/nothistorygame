extends Node3D
## W19K2 konuşma jesti ölçüsü (W18C/W18CV jest_olc.gd'den): iki (ya da daha çok) kişi yan yana, kameraya dönük; gerçek
## replikleri sırayla söyler (süre: mp3 boyu / voice_speed, yoksa HUD PACE formülü). Sahte HUD (grup "hud": line_open,
## simdiki) Rig._hud_satir'ı besler. oyun=1: talking oyundaki gibi tutulur (satır t0..t1 + line_gap 0,35; aynı kişinin art
## arda satırında düşmez: _th/_n yardımcıları, say_chain); oyun=0: her satır arasında 0,35 sn talking=false.
## Her kare (--fixed-fps 30) kişi başına JO satırı: konuşma, jest indisi, el başına jest ağırlığı, w2, anim, iki
## omuz/dirsek/bilek kişinin yerel çerçevesinde (m; x sağ (kişinin), y yukarı, z ileri). Plan kurulunca JO_PLAN.
## Çözümleme: tests/_w19k2/jo_olc.py (adım 4 ölçütleri), tests/_w19k2/ses_hiza.py (jest başı - gerçek ses durağı).
## timeout 300 xvfb-run -a -s "-screen 0 1600x900x24" godot --path <proj> --rendering-driver opengl3 --resolution 960x540
##   --fixed-fps 30 res://tests/_w19k2/jest_olc.tscn -- modeller=fatih,nihat2 satirlar=KEY:0,KEY:1,... cikti=<dosya>
##   (KEY:kişi:süre ile satır süresi verilir) [fps=<n>] (--fixed-fps ile aynı)
##   [oyun=1] [kare=<dizin>] [pencere=t0,t1] [kamkisi=0] [tohum=1] [aci=on34|on|yan] [emote=<satır>:<tür>]
##   [tut=<kişi>] (form gösterir: Rig.hold_item, 12'de Nihat gibi) [erken=<sn>] (talking satır HUD'da açılmadan bu kadar
##   önce yükselir: önceki replik açıkken _say'in talking'i, 12 D12_N_01) [tutt=<sn>] (tut'un eşyayı alma anı; yoksa başta)
##   [birak=<sn>] (release_item: konuşurken eşya bırakma, Handover.take_from; çürütücü k2v2 jo_birak'tan)
##   [sohbet=<sn>] (satır yok: kişiler bu kadar sn ortam sohbeti yapar, Person._ambient_chat; autotest kapalı, no_chat yok;
##   JO satırında soh=chatting)

var _kam: Camera3D
var _kisiler: Array = []
var _t := 0.0
var _f: FileAccess
var _oyun := false
var _emote_yapildi := {}
var _hud: Node     # sahte HUD (grup "hud": line_open, simdiki) — Rig._hud_satir'ı sınar; hud=0 ile yok


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _yerel(s: Node3D, p: Vector3) -> Vector3:
	return s.global_transform.affine_inverse() * p


func _v(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]


func _sure(key: String, metin: String) -> float:
	var path := "res://assets/audio/voice/tr/%s.mp3" % key
	if ResourceLoader.exists(path):
		var vs := load(path) as AudioStream
		if vs:
			return vs.get_length() / GameState.voice_speed()
	var dur := clampf(metin.length() * 0.028, 0.4, 2.2)
	return maxf(dur, clampf(metin.length() * 0.045 + 0.8, 1.4, 8.0))


func _ready() -> void:
	var sohbet := float(_arg("sohbet", "0"))
	GameState.autotest = sohbet <= 0.0
	_oyun = _arg("oyun", "0") == "1"
	seed(int(_arg("tohum", "1")))
	TranslationServer.set_locale("tr")
	if _arg("hud", "1") == "1":
		var sc := GDScript.new()
		sc.source_code = "extends Node\nvar line_open := false\nvar simdiki := {}\n"
		sc.reload()
		_hud = Node.new()
		_hud.set_script(sc)
		_hud.add_to_group("hud")
		add_child(_hud)
	KumOva.kur(self)
	_kam = Camera3D.new()
	add_child(_kam)
	var adlar := _arg("modeller", "fatih,nihat2").split(",")
	var ara := float(_arg("ara", "1.3"))
	var x0 := -ara * (adlar.size() - 1) * 0.5
	for i in adlar.size():
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", adlar[i])
		if sohbet <= 0.0:
			s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(x0 + i * ara, 0, 0)
		_kisiler.append([adlar[i], s, 0.0])
	var tut := int(_arg("tut", "-1"))
	var tutt := float(_arg("tutt", "-1"))
	var birak := float(_arg("birak", "-1"))
	var tutuldu := false
	var birakildi := false
	if tut >= 0 and tutt < 0.0:
		await get_tree().process_frame
		(_kisiler[tut][1] as Person).rig.hold_item(Handover.form_model(), false, false)
		tutuldu = true
	var erken := float(_arg("erken", "0"))
	_f = FileAccess.open(_arg("cikti", "user://jo.txt"), FileAccess.WRITE)
	var tro := TranslationServer.get_translation_object("tr")
	var plan: Array = []   # [t0, t1, kisi, key, metin]
	var t := 1.5
	for sp in (_arg("satirlar").split(",") if sohbet <= 0.0 else PackedStringArray()):
		var parca := sp.split(":")
		var key := parca[0]
		var ki := int(parca[1]) if parca.size() > 1 else 0
		var metin: String = String(tro.get_message(key)) if tro else key
		var d := _sure(key, metin)
		if parca.size() > 2:
			d = float(parca[2])   # KEY:kişi:süre (oyunda satır erken geçilince: k17 Hikmet D3_H_19 0,95 sn)
		plan.append([t, t + d, ki, key, metin])
		t += d + 0.35
	var son := t + 2.0 if sohbet <= 0.0 else sohbet
	for p: Array in plan:
		_f.store_line("JO_SATIR t0=%.3f t1=%.3f p=%d key=%s metin=%s" % [p[0], p[1], p[2], p[3], p[4]])
	var dir := _arg("kare")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var pen: Array = Array(_arg("pencere", "0,0").split_floats(","))
	var kk := int(_arg("kamkisi", "0"))
	var aci := _arg("aci", "on34")
	# fps=<n>: --fixed-fps ile aynı verilir (oyun içi dizi koşusu 0,133 sn adımla işler: fps=7.5)
	var dt := 1.0 / float(_arg("fps", "30"))
	var kare := 0
	while _t < son:
		await get_tree().process_frame
		_t += dt
		kare += 1
		if _hud:
			var acik := false
			for p: Array in plan:
				if _t >= float(p[0]) and _t < float(p[1]) + 0.35:
					acik = true
					if _hud.get("simdiki").get("anahtar", "") != p[3] or _hud.get("line_open") == false:
						_hud.set("simdiki", {"kisi": _kisiler[int(p[2])][1], "spk": "", "anahtar": p[3], "t0": Time.get_ticks_msec(),
							"sure": float(p[1]) - float(p[0]), "ses": true})
			_hud.set("line_open", acik)
		if tut >= 0 and not tutuldu and tutt >= 0.0 and _t >= tutt:
			tutuldu = true
			(_kisiler[tut][1] as Person).rig.hold_item(Handover.form_model(), false, false)
			_f.store_line("JO_TUT t=%.3f" % _t)
		if tut >= 0 and tutuldu and not birakildi and birak >= 0.0 and _t >= birak:
			birakildi = true
			(_kisiler[tut][1] as Person).rig.release_item()
			_f.store_line("JO_BIRAK t=%.3f" % _t)
		for i in _kisiler.size():
			var s: Person = _kisiler[i][1]
			var konus := false
			for p: Array in plan:
				if int(p[2]) == i and _t >= float(p[0]) - erken and _t < float(p[1]) + (0.35 if _oyun else 0.0):
					konus = true
					var em := _arg("emote")
					if em != "" and not _emote_yapildi.has(plan.find(p)) and int(em.split(":")[0]) == plan.find(p):
						_emote_yapildi[plan.find(p)] = true
						s.rig.emote(em.split(":")[1])
						_f.store_line("JO_EMOTE t=%.3f p=%d tur=%s" % [_t, i, em.split(":")[1]])
					if s.talking == false:
						s.rig.mood = Rig.mood_of("", String(p[4]))
			if sohbet > 0.0:
				continue
			if s.talking and not konus:
				s.rig.mood = ""
			s.talking = konus
		_olc()
		for i in _kisiler.size():
			var r: Rig = (_kisiler[i][1] as Person).rig
			# Plan satır başında ya da ses çözümlemesi gelince (1-2 kare sonra) kurulur: t planın satır başı (_jbas) anı
			if r.get("_jplan_say") != null and int(r.get("_jplan_say")) != int(_kisiler[i][2]):
				_kisiler[i][2] = int(r.get("_jplan_say"))
				var tb := _t - (float(r.get("_t")) - float(r.get("_jbas")))
				_f.store_line("JO_PLAN t=%.3f p=%d genel=%s jest=%s vur=%s" % [tb, i, str(r.get("_jgenel")), str(r.get("_jplan")), str(r.get("_jvur"))])
		if kare % 60 == 0:
			_f.flush()
		if dir != "" and _t >= float(pen[0]) and _t <= float(pen[1]) and kare % 2 == 0:
			var s: Person = _kisiler[kk][1]
			var od := YakinKare._odak(s)
			var ileri := s.global_basis.z
			var sag := s.global_basis.x
			_kam.fov = 38.0
			if aci == "on":
				_kam.global_position = od + ileri * 1.9 + Vector3(0, 0.1, 0)
			elif aci == "yan":
				_kam.global_position = od + sag * 1.6 + ileri * 0.4 + Vector3(0, 0.2, 0)
			else:
				_kam.global_position = od + sag * 0.8 + ileri * 1.7 + Vector3(0, 0.3, 0)
			_kam.look_at(od, Vector3.UP)
			_kam.current = true
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.resize(800, 450)
			img.save_jpg(dir.path_join("k_%05d.jpg" % int(round(_t * 1000.0))), 0.9)
	_f.close()
	get_tree().quit()


func _olc() -> void:
	for i in _kisiler.size():
		var s: Person = _kisiler[i][1]
		var g = s.get_node_or_null("GDeri")
		if g == null or not g.giyili():
			continue
		var r: Rig = s.rig
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var ek := ""
		for z: Dictionary in g._zincir:
			if z["tur"] != "kol":
				continue
			var kem: Array = z["kem"]
			var o: Vector3 = gx * sk.get_bone_global_pose(kem[0]).origin
			var d: Vector3 = gx * sk.get_bone_global_pose(kem[1]).origin
			var b: Vector3 = gx * sk.get_bone_global_pose(kem[2]).origin
			ek += " %s_o=%s %s_d=%s %s_b=%s" % [z["yan"], _v(_yerel(s, o)), z["yan"], _v(_yerel(s, d)), z["yan"], _v(_yerel(s, b))]
			var sb := s.global_transform.basis.orthonormalized().inverse()
			var qh := (sb * (gx.basis * sk.get_bone_global_pose(kem[2]).basis).orthonormalized()).get_rotation_quaternion()
			var qf := (sb * (gx.basis * sk.get_bone_global_pose(kem[1]).basis).orthonormalized()).get_rotation_quaternion()
			ek += " %s_q=%.4f,%.4f,%.4f,%.4f %s_f=%.4f,%.4f,%.4f,%.4f" % [z["yan"], qh.x, qh.y, qh.z, qh.w, z["yan"], qf.x, qf.y, qf.z, qf.w]
		# beb: bebeğin kol açıları (sağ x, z, dirsek, sol x, z, dirsek), lock
		var beb := "%.2f,%.2f,%.2f,%.2f,%.2f,%.2f" % [r.arm_r.rotation.x, r.arm_r.rotation.z, r.elbow_r.rotation.x if r.elbow_r else 0.0,
			r.arm_l.rotation.x, r.arm_l.rotation.z, r.elbow_l.rotation.x if r.elbow_l else 0.0]
		_f.store_line("JO t=%.3f p=%d m=%s soh=%d konus=%d gi=%d gt=%.2f jwr=%.3f jwl=%.3f w2=%.3f anim=%s bob=%.3f g=%s gel=%s lock=%d beb=%s ek=%.2f,%.2f,%.2f,%.2f w2k=%s%s" % [
			_t, i, _kisiler[i][0], 1 if s.chatting else 0, 1 if s.talking else 0, r._jest_gi, r._gesture_t, r.jest_agirlik("r"), r.jest_agirlik("l"),
			g._w2, g._anim, sin(r._t * 6.0) * 0.035, "%.2f,%.2f,%.2f,%.2f" % [r._gesture.x, r._gesture.y, r._gesture.z, r._gesture.w],
			"%.2f,%.2f" % [r._gesture_el.x, r._gesture_el.y], r.lock, beb, r.jest_ek.x, r.jest_ek.y, r.jest_ek.z, r.jest_ek.w, str(g.get("_w2k")), ek])
