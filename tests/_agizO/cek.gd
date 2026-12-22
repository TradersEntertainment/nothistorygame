extends Node
## agizO: tests/_agiz33e/cek.gd kopyası; tek fark CSV'de kaş ortasının (Kas_R/Kas_L) ekran yeri (kx, ky) ve ağız köşeleri
## arası ekran genişliği (mw): şerit kırpımı yüz kutusundan (yüz yüksekliği ≈ 2,3 × kaş–ağız). Çizim/akış aynı.
## G33 oyun içi konuşma çekimi (Godot --write-movie ile: 30 kare/sn, sesli). Gerçek bölüm sahnesi yüklenir; kurulum
## oturunca belirtilen konuşan, bölümün kendi kişisi olarak (Hud.find_speaker) repliği Hud.say ile söyler.
## Her replik iki kez çekilir: yakın plan (yüzün önünde, hafif yandan) ve oyun kamerası (bölümün kendi kamerası:
## oyuncunun gözü, Hud konuşana çevirir). Figüran kipinde sahnedeki sohbet eden (chatting) kişilere yakın çekim.
## Çıktı satırları: AGIZ33 BAS/SON kare=<n> (kesim için), kare başına ölçü dosyası (CSV: kare, akış sn'si, kaynak, çene).
## G33c: yakın planda kamera ağızla arasında engel (sahne nesnesi) olmayan açıya kaydırılır (Theodoros 10a: kamera nesnenin
## içine giriyordu) ve arayüz (Hud: seçenek menüsü, altyazı) yakın çekimde gizlenir (23: menü ağzın üstündeydi). Oyun kodu
## değişmez; yalnız çekim aracı.
## G33d: kurulum beklemesi (bekle + bölümün kendi repliği) HIZLI (Engine.time_scale = HIZ): yazılım çiziciyle 12b'de
## kare başına ≈ 2,7 sn; 20 sn'lik bekleme yarım saat sürüyordu. Replik çekimi normal hızda (1,0).
## G33e: oyun kipinde de arayüz gizli.
## Kullanım: godot --path . --write-movie x.avi --fixed-fps 30 res://tests/_agiz33e/cek.tscn -- --bolum=10a
##   --spk=SPK_NIHAT --anahtar=D10A_N_FORM_3 --cikti=/mutlak/dizin [--bekle=4] [--figuran=3] [--kip=yakin,oyun]

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")

var bolum := ""
var spk := ""
var anahtar := ""
var cikti := ""
var bekle := 4.0
var figuran := 0
var kipler: PackedStringArray = ["yakin", "oyun"]
var _kam: Camera3D
var _oyun_kam: Camera3D
var _olc: FileAccess
var _kisi: Node3D
var _kip := ""
var _kayit := false
const HIZ := 6.0
var _bas_basildi := false
var _sbas := -1
var _sbit := 0
var _skon := 0.0
var _sgor := false
var _ssus := 0


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		# sahne kökü olarak açıldık: kalıcı bir kopyayı köke ekle, bölüme geç
		for a in OS.get_cmdline_user_args():
			var kv := a.trim_prefix("--").split("=", true, 1)
			if kv.size() < 2:
				continue
			match kv[0]:
				"bolum": bolum = kv[1]
				"spk": spk = kv[1]
				"anahtar": anahtar = kv[1]
				"cikti": cikti = kv[1]
				"bekle": bekle = float(kv[1])
				"figuran": figuran = int(kv[1])
				"kip": kipler = kv[1].split(",")
		var h: Node = (get_script() as GDScript).new()
		for p in ["bolum", "spk", "anahtar", "cikti", "bekle", "figuran", "kipler"]:
			h.set(p, get(p))
		h.name = "Agiz33Cek"
		get_tree().root.add_child.call_deferred(h)
		get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % bolum)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(cikti)
	Engine.time_scale = HIZ
	await get_tree().create_timer(bekle).timeout
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	if hud == null:
		print("AGIZ33 HATA hud yok")
		get_tree().quit()
		return
	# bölümün kendi akışındaki replik bitsin
	var w := 0.0
	while hud.line_open and w < 20.0:
		await get_tree().process_frame
		w += get_process_delta_time()
	Engine.time_scale = 1.0
	hud._fade.color = Color(0, 0, 0, 0)
	_oyun_kam = get_viewport().get_camera_3d()
	_kam = Camera3D.new()
	_kam.fov = 40.0
	_kam.far = 12.0     # yakın plan: kuşatma bölümlerinde yazılım çiziciyle (llvmpipe) uzak sahne çizimi süreyi aşıyordu
	get_tree().root.add_child(_kam)
	if figuran > 0:
		await _figuranlar(figuran)
	else:
		for k in kipler:
			await _replik(hud, k)
	print("AGIZ33 BITTI")
	get_tree().quit()


func _replik(hud: Hud, kip: String) -> void:
	_kisi = hud.find_speaker(spk)
	if _kisi == null or not is_instance_valid(_kisi) or str(_kisi.get_meta("spk", "")) != spk:
		_kisi = await _yarat(hud)
	if _kisi == null:
		print("AGIZ33 HATA konusan yok spk=%s" % spk)
		return
	var g = _kisi.get_node_or_null("GDeri")
	var yuz = g._yuz if g else null
	print("AGIZ33 KISI spk=%s dugum=%s model=%s yuz=%s" % [spk, _kisi.name, str(g.ad) if g else "-", str(yuz != null)])
	_kip = kip
	_bas_basildi = false
	_sbas = -1
	_sbit = 0
	_sgor = false
	_ssus = 0
	if kip == "yakin":
		_aci = -99.0
		_kamera_yerles(kip)
		_kam.current = true
		hud.visible = false
	else:
		# G33e: oyun kipinde de arayüz (seçenek menüsü, altyazı) gizli: Fatih 12'de menü yüzü kapatıyordu (yalnız çekim
		# aracı; oyun kodu değişmez)
		hud.visible = false
	if kip == "yakin":
		pass
	else:
		# oyun kamerası: bölümün kendi kamerası (oyuncunun gözü); Hud konuşana çevirir
		_kam.current = false
		if _oyun_kam and is_instance_valid(_oyun_kam):
			_oyun_kam.current = true
	await get_tree().create_timer(0.5).timeout
	_olc = FileAccess.open(cikti.path_join("olcu_%s.csv" % kip), FileAccess.WRITE)
	_olc.store_line("kare,konum,kaynak,cene,yuvarlak,genis,konusuyor,ax,ay,kx,ky,mw")
	_kayit = true
	var bas := func(k: String) -> void:
		if k == anahtar or k.begins_with(anahtar + "_"):
			# bölümler konuşanın talking'ini say()'den hemen önce kendileri açar (_h/_t yardımcıları); burada replik
			# sırada beklerken önceki satırın bitişi (_release_listeners) kapatıyordu: satır görününce açık
			if is_instance_valid(_kisi):
				_kisi.set("talking", true)
			_bas_basildi = true
			Engine.time_scale = 1.0
			print("AGIZ33 BAS kip=%s kare=%d" % [kip, Engine.get_frames_drawn()])
	hud.line_shown.connect(bas)
	_kisi.set("talking", true)
	# G33d: hud.say önceki replik kapanana dek (en çok 30 sn) sırada bekler: bu bekleme de hızlı; satır görününce
	# (line_shown → bas) ya da sesi başlayınca (_process) normal hız
	Engine.time_scale = HIZ
	await hud.say(spk, anahtar)
	Engine.time_scale = 1.0
	hud.line_shown.disconnect(bas)
	if is_instance_valid(_kisi):
		_kisi.set("talking", false)
	await get_tree().create_timer(0.6).timeout
	_kayit = false
	print("AGIZ33 SON kip=%s kare=%d" % [kip, Engine.get_frames_drawn()])
	_olc.close()


func _kamera_yerles(kip: String) -> void:
	var rig := _kisi.get("rig") as Rig
	var bas: Vector3 = rig.head.global_position if rig else _kisi.global_position + Vector3(0, 1.6, 0)
	var ileri := _kisi.global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized()
	if kip == "yakin":
		# hedef ağız kemiği (yüzlü modellerde "Agiz"): baş kemiği modele göre boyun hizasında kalıp yüzü kadraj dışı bırakıyordu
		var g = _kisi.get_node_or_null("GDeri")
		var y = g._yuz if g else null
		var hedef := bas + Vector3(0, 0.08, 0)
		if y != null and y.skel != null and y.skel.find_bone("Agiz") >= 0:
			var sk: Skeleton3D = y.skel
			hedef = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz")).origin
		_kam.fov = 30.0
		# G33c: açı bir kez seçilir (0,25 rad; engel varsa sırayla öbür açılar): kameradan ağza ışın kişiden başka bir şeye
		# çarpmamalı ve kamera bir cismin içinde olmamalı
		if _aci < -9.0:
			_aci = 0.25
			for a in [0.25, -0.25, 0.5, -0.5, 0.0, 0.8, -0.8]:
				var kp := hedef + ileri.rotated(Vector3.UP, a) * 0.75 + Vector3(0, -0.08, 0)
				if _acik_mi(kp, hedef):
					_aci = a
					break
			print("AGIZ33 KAMERA aci=%.2f" % _aci)
		_kam.global_position = hedef + ileri.rotated(Vector3.UP, _aci) * 0.75 + Vector3(0, -0.08, 0)
		_kam.look_at(hedef + Vector3(0, -0.11, 0), Vector3.UP)   # ağız kadraj ortasında (alt çeyrek altyazı kutusu)
	else:
		_kam.fov = 60.0
		_kam.global_position = bas + ileri.rotated(Vector3.UP, -0.35) * 2.4 + Vector3(0, 0.05, 0)
		_kam.look_at(bas + Vector3(0, -0.2, 0), Vector3.UP)


var _aci := -99.0


## kameradan ağza (ve ağızdan kameraya: kamera cismin içindeyse içten çarpar) ışın kişinin kendisi dışında engelsiz mi
func _acik_mi(kp: Vector3, hedef: Vector3) -> bool:
	var uzay := _kisi.get_world_3d().direct_space_state
	for yon in [[kp, hedef], [hedef, kp]]:
		var q := PhysicsRayQueryParameters3D.create(yon[0], yon[1])
		q.collide_with_areas = false
		var r := uzay.intersect_ray(q)
		if not r.is_empty():
			var c: Node = r["collider"]
			if c != _kisi and not _kisi.is_ancestor_of(c):
				return false
	return true


func _process(_dt: float) -> void:
	if not _kayit or _olc == null or not is_instance_valid(_kisi):
		return
	if _kip == "yakin":
		_kamera_yerles(_kip)        # kişi kafasını çevirirse kamera izler
	if figuran > 0 and is_instance_valid(_kisi):
		# G33e: oyunun ortam sohbeti eşi olmayan kişide chatting'i hemen kapatıyor (Person._ambient_chat); çekilen figüran
		# sohbet ediyor sayılır (yalnız çekim aracı)
		_kisi.set("chatting", true)
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		return
	# taban kodunda (önce çekimi) son_konum/son_kaynak yok: satır saati × konuşma hızı
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var kn: float = float(y.get("son_konum")) if "son_konum" in y else (hud.satir_konum() * GameState.voice_speed() if hud and hud.line_open else -1.0)
	var kk: String = str(y.get("son_kaynak")) if "son_kaynak" in y else "taban"
	# G33d (12b: replik bölümün kendi akışında söyleniyor, line_shown bu anahtarla gelmiyor; say() dönmüyordu): BAS hiç
	# basılmadıysa satırın sesi baştan (konum < 0,12) başlayıp bittiğinde (20 kare ses yok) BAS/SON buradan basılır, çıkılır
	if not _bas_basildi and figuran == 0:
		if kk == "ses" and kn >= 0.0 and kn < 0.12 and _sbas < 0:
			_sbas = Engine.get_frames_drawn()
			Engine.time_scale = 1.0
		elif _sbas >= 0 and (kk != "ses" or (kn >= 0.0 and kn < _skon - 0.5)):
			_sbit += 20 if kk == "ses" else 1      # satır baştan çalmaya başladı (12b yineliyor): hemen bitir
			if _sbit >= 20:
				print("AGIZ33 BAS kip=%s kare=%d (ses)" % [_kip, _sbas])
				print("AGIZ33 SON kip=%s kare=%d" % [_kip, Engine.get_frames_drawn()])
				_olc.flush()
				_kayit = false
				print("AGIZ33 BITTI")
				get_tree().quit()
				return
		elif _sbas >= 0:
			_sbit = 0
		if kk == "ses":
			_skon = kn
	# G33d: ağız kemiğinin ekrandaki yeri (şerit kırpımı ağzı ortalasın; kişi bölümden bölüme farklı yerde duruyor)
	var ap := Vector2(-1, -1)
	var kp := Vector2(-1, -1)
	var mw := -1.0
	var kam := get_viewport().get_camera_3d()
	if kam and y.skel and y.skel.find_bone("Agiz_R") >= 0 and y.skel.find_bone("Agiz_L") >= 0:
		var sk: Skeleton3D = y.skel
		var orta := 0.5 * (sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin + sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin)
		ap = kam.unproject_position(sk.global_transform * orta)
		if sk.find_bone("Kas_R") >= 0 and sk.find_bone("Kas_L") >= 0:
			var ko := 0.5 * (sk.get_bone_global_pose(sk.find_bone("Kas_R")).origin + sk.get_bone_global_pose(sk.find_bone("Kas_L")).origin)
			kp = kam.unproject_position(sk.global_transform * ko)
		mw = kam.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin).distance_to(
			kam.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin))
	# G33d (23: say() satır bitince dönmüyordu, seçenek menüsünü bekliyor): BAS basıldıktan sonra ses 40 kare yoksa SON
	if _bas_basildi and figuran == 0:
		if kk == "ses":
			_sgor = true
			_ssus = 0
		elif _sgor:
			_ssus += 1
			if _ssus >= 40:
				print("AGIZ33 SON kip=%s kare=%d" % [_kip, Engine.get_frames_drawn()])
				_olc.flush()
				_kayit = false
				print("AGIZ33 BITTI (zorla)")
				get_tree().quit()
				return
	_olc.store_line("%d,%.4f,%s,%.4f,%.4f,%.4f,%d,%.1f,%.1f,%.1f,%.1f,%.2f" % [Engine.get_frames_drawn(), kn, kk,
		float(y.w["agiz_ac"]), float(y.w["agiz_o"]), float(y.w["agiz_e"]), int(_kisi.get("talking") == true), ap.x, ap.y, kp.x, kp.y, mw])


## Sohbet eden figüranlar: en yakın n tanesine sırayla 4'er saniye yakın çekim
func _figuranlar(n: int) -> void:
	var adaylar: Array = []
	var kam := _oyun_kam if _oyun_kam else get_viewport().get_camera_3d()
	for c in get_tree().get_nodes_in_group("npc") + get_tree().current_scene.find_children("*", "Person", true, false):
		if not c is Person or c in adaylar or not (c as Node3D).is_visible_in_tree():
			continue
		# figüran: görünür, yüzlü, adlı konuşan değil (adlılar repliklerde konuşan yolundan sürülür)
		var g = c.get_node_or_null("GDeri")
		if g == null or g._yuz == null or str(c.get_meta("spk", "")) in Hud.SPEAKER_FACE \
				or str(c.get("face_id")) in Hud.SPEAKER_FACE.values() or c.get("talking") == true:
			continue
		adaylar.append(c)
	if kam:
		adaylar.sort_custom(func(a, b): return (a as Node3D).global_position.distance_to(kam.global_position) \
			< (b as Node3D).global_position.distance_to(kam.global_position))
	var secili: Array = []
	for c in adaylar:
		(c as Person).chatting = true
		secili.append(c)
		if secili.size() >= n:
			break
	if secili.is_empty():
		print("AGIZ33 HATA figuran yok")
	for i in secili.size():
		_kisi = secili[i]
		_kip = "yakin"
		_aci = -99.0
		_kamera_yerles("yakin")
		_kam.current = true
		_olc = FileAccess.open(cikti.path_join("olcu_figuran%d.csv" % i), FileAccess.WRITE)
		_olc.store_line("kare,konum,kaynak,cene,yuvarlak,genis,konusuyor,ax,ay,kx,ky,mw")
		_kayit = true
		print("AGIZ33 BAS kip=figuran%d kare=%d kisi=%s model=%s" % [i, Engine.get_frames_drawn(), _kisi.name,
			str(_kisi.get_node("GDeri").ad)])
		await get_tree().create_timer(12.0).timeout
		_kayit = false
		print("AGIZ33 SON kip=figuran%d kare=%d" % [i, Engine.get_frames_drawn()])
		_olc.close()


## Konuşan bölümün bu anında sahnede değilse (sonra gelir): aynı spk ile kişi oyuncunun 2 m önüne konur (model, ışık ve
## sahne bölümün kendisi; GDeri modeli spk'den çözer)
var _yaratilan: Node3D = null
func _yarat(_hud: Hud) -> Node3D:
	if _yaratilan and is_instance_valid(_yaratilan):
		return _yaratilan
	var kam := _oyun_kam if _oyun_kam else get_viewport().get_camera_3d()
	if kam == null:
		return null
	# önce bölümün kendi (henüz gizli) kişisi: 10a'da Nihat gelişine dek gizli durur
	var n: Node3D = null
	var fid: String = Hud.SPEAKER_FACE.get(spk, "")
	for c in get_tree().get_nodes_in_group("persons_hikmet" if spk == "SPK_HIKMET" else "persons"):
		if c is Node3D and (c.get_meta("spk", "") == spk or c.get_meta("speaker", "") == spk or (fid != "" and c.get("face_id") == fid)):
			n = c
			break
	if n:
		n.visible = true
		print("AGIZ33 BOLUMUN_KISISI %s" % n.name)
	else:
		var ay := {"coat": Color("5a4a3a"), "pants": Color("2a2a2a")}
		if fid != "":
			ay["face"] = fid           # oyuncu karakteri (Tolga) gibi bölümde NPC'si olmayanlar: yüz modeli face'ten çözülür
		if fid == "tolga":
			ay["coat"] = Color("23262d")   # Esleme._tolga_ad: Tolga modeli kılıktan (fesli takım) çözülür
			ay["hat"] = "fez"
		n = Hikmet.new() if spk == "SPK_HIKMET" else Person.new(ay)
		n.set_meta("spk", spk)
		get_tree().current_scene.add_child(n)
	var ileri := -kam.global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized()
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var taban := pl.global_position if pl else kam.global_position - Vector3(0, 1.6, 0)
	n.global_position = taban + ileri * 2.6
	n.look_at(n.global_position - ileri, Vector3.UP)     # yüzü (+Z) kameraya
	n.rotate_y(PI)
	if n.global_basis.z.dot(-ileri) < 0.0:
		n.rotate_y(PI)
	await get_tree().create_timer(1.5).timeout
	print("AGIZ33 YARATILDI spk=%s konum=%s" % [spk, str(n.global_position)])
	_yaratilan = n
	return n
