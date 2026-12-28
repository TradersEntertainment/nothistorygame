extends Node3D
## HIZ 44 ölçüm ve eşdeğerlik sahnesi: aynı kişiler, aynı senaryo; süre ölçülür (mod=sure), Godot'un betik profilcisine
## pencere açılır (mod=profil; dinleyen: tests/_hiz44/profil.py) ya da her karede bütün kemiklerin dünya pozu dosyaya
## yazılır (mod=dok; karşılaştıran: tests/_hiz44/kiyas.py). Zaman --fixed-fps ile sabit, tohumlar sabit: iki koşu aynı girdi.
## mod=kare dosya=dizin adim=N: ekranlı koşuda (xvfb-run) her N karede bir görüntü (karşılaştıran: tests/_hiz44/kare_kiyas.py).
## godot --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- sen=konus n=16 mod=sure kare=300
##   sen: dur | yuru | kos | don | konus | yurukon | esya | oku | tasi | otur | is | tirman | karma (her kişi başka iş, sırayla)
##   butce=1e9: KISI_SIRA=1 ile koşarken kişi sırasının süre bütçesi (ms)
##   cizim=1: aktarım (GDeri._tum) pencereli oyundaki gibi kişilerin adımından SONRA koşar. Ekransızda process_frame'dedir (adımdan önce);
##            KISI_SIRA=1 sırayı adımda dağıttığından o düzende tam hesap hiç bitmez: kişi sırası yalnız cizim=1 ile sınanır
##   isik=1:  ayak altı temas gölgesi (temas_golge.gd, temas_esya.gd) ve ışık bağlayıcı (isik.gd) da koşar: duvar, lamba, alev, eşya, günü geceye dönen ortam.
##            Dökümün sonuna bir "kişi" daha eklenir: leke satırları, zemin rengi haritası, ortam ve lamba değerleri (cizim=1 ile kullanın)
##   modeller=a,b,...  ya da  modeller=hepsi parca=k/m (158 modelin k. dilimi)   uzak=5   isin=90 (ısınma karesi)
const VARS := ["nihat2", "fatih", "hikmet", "asker_yeniceri", "biz_erkek4", "buro_riza", "hacli_sovalye", "biz_kesis"]
const ESYA := ["hammer", "sword", "spear", "bow", "shovel", "torch", "lamp", "axe", "bucket", "shield", "broom", "knife"]
const IS := ["sit", "write", "hammer", "stir", "whittle", "sit_ground", "chop", "row", "arms_folded", "hands_behind", "clap", "doze"]
var _arg := {"sen": "dur", "n": "16", "mod": "sure", "kare": "300", "isin": "90", "uzak": "5", "modeller": "", "parca": "", "dosya": "", "autotest": "0", "tohum": "7", "esya": "", "is": "", "adim": "60", "butce": "", "cizim": "0"}
var _ps: Array = []
var _bas: Array = []
var _f := 0
var _t := 0.0
var _t0 := 0
var _sureler: PackedFloat32Array = []
var _sonlar: PackedFloat32Array = []
var _d := {}
var _cam: Camera3D
var _dos: FileAccess
var _bitti := false
var _acik := false
var _son: Node
var _isl0 := 0.0
var _isik: Node = null
var _temas: Node = null
var _ort: Environment = null
var _gun: DirectionalLight3D = null
var _isiklar: Array = []
var _esyalar: Array = []
var _sahnem: Node3D = null


class Son extends Node:
	var ust
	func _process(_d: float) -> void:
		ust._kare_sonu()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	GameState.autotest = str(_arg["autotest"]) == "1"
	if str(_arg["butce"]) != "":      # KISI_SIRA=1 ile eşdeğerlik: bütçe ölçülen süreye bağlı, sınırsız (1e9) verilirse iki yol aynı kişileri hesaplar
		var ks = load("res://scripts/npc/kisi_sirasi.gd")
		ks.BUTCE_AZ = float(_arg["butce"])
		ks.BUTCE_COK = float(_arg["butce"])
		if "_butce_ok" in ks:      # yerel yol açıkken sıra bütçeyi kendisi yarılıyor: sınama bütçesinin üstüne yazmasın
			ks._butce_ok = true
	process_priority = -100000
	seed(int(_arg["tohum"]))
	get_tree().process_frame.connect(_kare_basi)      # GDeri._tum'dan önce bağlanır: aktarım da ölçünün içinde
	_son = Son.new()
	_son.ust = self
	_son.process_priority = 100000
	add_child(_son)
	var z := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 1, 400)
	kb.shape = bx
	z.add_child(kb)
	var gm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	gm.mesh = bm
	z.add_child(gm)
	z.position.y = -0.5
	add_child(z)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.position = Vector3(0, 1.6, float(_arg["uzak"]))
	_cam.current = true
	var ls: Array = []
	if str(_arg["modeller"]) == "hepsi":
		for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
			var ad := f.trim_suffix(".import")
			if ad.ends_with(".glb") and not ad.trim_suffix(".glb") in ls:
				ls.append(ad.trim_suffix(".glb"))
		ls.sort()
		if str(_arg["parca"]) != "":
			var pr := str(_arg["parca"]).split("/")
			var l2: Array = []
			for i in ls.size():
				if i % int(pr[1]) == int(pr[0]):
					l2.append(ls[i])
			ls = l2
	elif str(_arg["modeller"]) != "":
		ls = Array(str(_arg["modeller"]).split(","))
	else:
		for i in int(_arg["n"]):
			ls.append(VARS[i % VARS.size()])
	var n := ls.size()
	for i in n:
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", ls[i])
		s.set_meta("no_chat", true)
		s.name = "k%d_%s" % [i, ls[i]]
		add_child(s)
		s.position = Vector3((i % 8 - 3.5) * 1.4, 0, -1.8 * floorf(i / 8.0))
		_ps.append(s)
		_bas.append(s.position)
	if str(_arg.get("isik", "0")) == "1":
		_isik_kur()
	if str(_arg["mod"]) == "kare":
		var is1 := DirectionalLight3D.new()
		is1.rotation = Vector3(-0.8, 0.6, 0)
		is1.shadow_enabled = true
		add_child(is1)
		RenderingServer.frame_post_draw.connect(_kare_al)
	if str(_arg["mod"]) == "dok":
		_dos = FileAccess.open(str(_arg["dosya"]), FileAccess.WRITE)


func _kare_al() -> void:
	if _f > 0 and _f % int(_arg["adim"]) == 0 and not _bitti:
		get_viewport().get_texture().get_image().save_png("%s/k%04d.png" % [_arg["dosya"], _f])


func _kare_basi() -> void:
	_t0 = Time.get_ticks_usec()


func _bir(ad: String, t: float) -> bool:
	if _t >= t and not _d.has(ad):
		_d[ad] = true
		return true
	return false


func _process(dt: float) -> void:
	if _bitti:
		return
	if _dos != null and _f > 0:
		_dok()
	_f += 1
	_t += dt
	if str(_arg["mod"]) == "kare":      # yazılımla çizimde yalnız kaydedilen kareler çizilsin
		RenderingServer.render_loop_enabled = _f % int(_arg["adim"]) == 0
	var is_ := int(_arg["isin"])
	if _isik != null:
		_isik_adim()
	if _f == 20:
		for i in _ps.size():
			_basla(i, str(_arg["sen"]))
	if _f > 20:
		for i in _ps.size():
			_adim(i, str(_arg["sen"]), dt)
	if _f == is_ + 1 and str(_arg["mod"]) == "profil":
		_acik = true
		EngineDebugger.profiler_enable("servers", true, [16384, str(_arg.get("yerli", "0")) == "1"])
	if _f == is_ + 1:
		_isl0 = _islemci()
	if _f == is_ + 1 or _f == is_ + 1 + int(_arg["kare"]):
		var hy: Object = null if not ResourceLoader.exists("res://scripts/npc/hiz.gd") else load("res://scripts/npc/hiz.gd").al()
		if hy != null and hy.has_method("olcu"):
			hy.olcu(true)      # ölçüm derlemesi: ısınmayı at, sonda yaz
	if _f == is_ + 1 + int(_arg["kare"]):
		_bitir()


## Ana iş parçacığının işlemcide geçen süresi (ms): makine doluyken duvar saatinden güvenilir (yalnız Linux)
func _islemci() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1e6 if f != null else 0.0


func _basla(i: int, sen: String) -> void:
	var s = _ps[i]
	match sen:
		"konus":
			s.set("talking", true)
		"yurukon":
			s.set("talking", true)
		"esya":
			var e: String = str(_arg["esya"]) if str(_arg["esya"]) != "" else ESYA[i % ESYA.size()]
			if e in ["sword", "spear", "bow", "torch", "lamp", "shield"]:
				s.equip(e)
			else:
				s.give_tool(e)
		"oku":
			s.hold_item(_kagit(), 0.0, true)
		"tasi":
			s.carry(["crate", "sack"][i % 2])
		"otur":
			s.set_activity("sit")
		"tirman":      # yarısı merdivene 6-10 basamak çıkar, sonra iner; yanındaki 2. adımda bekler
			var l := Ladder.new(6.0, 14.0, Color("6a4a2c"))
			add_child(l)
			l.position = _bas[i] + Vector3(0, 0, -0.5)
			s.set_meta("climber", true)
			var c: Node = preload("res://scripts/npc/climb_anim.gd").attach(s, l, 0.3, "hiz")
			c.goal = 6.0 + i % 5 if i % 3 != 2 else 2.0
			_d["tir%d" % i] = c
		"is":
			s.set_activity(str(_arg["is"]) if str(_arg["is"]) != "" else IS[i % IS.size()])


func _kagit() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.18, 0.002, 0.26)
	m.mesh = b
	n.add_child(m)
	return n


func _adim(i: int, sen: String, dt: float) -> void:
	var s: Node3D = _ps[i]
	match sen:
		"yuru", "yurukon":
			_gez(i, 1.2, dt)
		"kos":
			_gez(i, 3.2, dt)
		"tirman":
			var c: Node = _d.get("tir%d" % i)
			if c != null and is_instance_valid(c) and _f == 110:
				c.goal = 1.0
		"don":
			if _f % 90 == (i * 7) % 90:
				s.rotation.y += [1.57, -1.57, 3.0, -0.8][(i + _f / 90) % 4]
		"karma":
			_karma(i, dt)


## Kendi hattında gidip gelir (kamera yakında kalsın)
func _gez(i: int, v: float, dt: float) -> void:
	var s: Node3D = _ps[i]
	var yon: float = s.get_meta("yon", 1.0)
	s.position.z += v * yon * dt
	if absf(s.position.z - (_bas[i] as Vector3).z) > 3.0:
		s.set_meta("yon", -signf(s.position.z - (_bas[i] as Vector3).z))


## Bütün hâller arka arkaya (eşdeğerlik): dur, yürü, koş, dön, konuş, yürürken konuş, eşya, konuşarak eşya, otur, kalk, taşı
func _karma(i: int, dt: float) -> void:
	var s = _ps[i]
	var t := _t - 1.0 - 0.05 * (i % 7)      # kişiler aynı karede geçmesin
	var a := "k%d" % i
	if t < 1.0:
		return
	if t < 2.6:
		_gez(i, 1.2, dt)
	elif t < 3.4:
		_gez(i, 3.0, dt)
	elif t < 4.2:
		pass
	elif t < 4.8:
		if _bir(a + "don", 0.0):
			s.rotation.y += [1.57, -1.57, 3.0, -0.8][i % 4]
	elif t < 7.0:
		if _bir(a + "kon", 0.0):
			s.set("talking", true)
	elif t < 8.4:
		_gez(i, 1.1, dt)
	elif t < 9.2:
		if _bir(a + "sus", 0.0):
			s.set("talking", false)
	elif t < 11.0:
		if _bir(a + "esya", 0.0):
			_basla(i, "esya" if i % 3 != 2 else "oku")
		if t > 10.0 and _bir(a + "kon2", 0.0):
			s.set("talking", true)
	elif t < 12.2:
		_gez(i, 1.2, dt)
	elif t < 13.0:
		if _bir(a + "birak", 0.0):
			s.set("talking", false)
			if i % 3 == 2:
				s.release_item()
			else:
				s.drop_tools()
				for e in ["Sword", "Spear", "Bow", "Torch", "Lamp", "Shield"]:
					s.unequip(e)
	elif t < 15.0:
		if _bir(a + "otur", 0.0):
			s.set_activity(IS[i % IS.size()])
	elif t < 16.0:
		if _bir(a + "kalk", 0.0):
			s.set_activity("")
	elif t < 18.0:
		if _bir(a + "tasi", 0.0):
			_basla(i, "tasi")
		if t > 17.0:
			_gez(i, 1.0, dt)


func _kare_sonu() -> void:
	if str(_arg["cizim"]) == "1":
		var gd := preload("res://scripts/npc/g_deri.gd")
		if get_tree().process_frame.is_connected(gd._tum):
			get_tree().process_frame.disconnect(gd._tum)
		gd._tum()
	if _isik != null and _temas != null:
		_isik._kam = _cam
		var t0 := Time.get_ticks_usec()
		_isik._cizimden_once()
		_temas_us.append((Time.get_ticks_usec() - t0) / 1000.0)
	if _bitti or _f <= int(_arg["isin"]):
		return
	_sureler.append(float(Time.get_ticks_usec() - _t0) / 1000.0)
	_sonlar.append(float(preload("res://scripts/npc/g_deri.gd").son_us) / 1000.0)


var _temas_us: PackedFloat32Array = []

## Temas gölgesi ve ışık bağlayıcı sınaması. isik.gd'nin sürekli taraması süre bütçelidir (iki koşuda aynı karede aynı ağa bakmaz):
## eşyalar temas gölgesine burada, sabit karelerde verilir; taramanın yalnız SONUCU (son karedeki sayılar) kıyaslanır
func _isik_kur() -> void:
	_sahnem = Node3D.new()
	add_child(_sahnem)
	var we := WorldEnvironment.new()
	_ort = Environment.new()
	_ort.background_mode = Environment.BG_SKY
	_ort.sky = Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.5, 0.75)
	_ort.sky.sky_material = sm
	_ort.fog_enabled = true
	_ort.fog_density = 0.01
	_ort.adjustment_enabled = true
	_ort.adjustment_saturation = 1.2
	_ort.adjustment_contrast = 1.08
	we.environment = _ort
	_sahnem.add_child(we)
	_gun = DirectionalLight3D.new()
	_gun.rotation = Vector3(-0.8, 0.6, 0)
	_gun.shadow_enabled = true
	_gun.shadow_bias = 0.03
	_sahnem.add_child(_gun)
	# duvar (görünen ağlı), basamak, görünmez katı
	for v: Array in [[Vector3(0, 1.5, -5.2), Vector3(14, 3, 0.3), true], [Vector3(2.5, 0.1, 1.2), Vector3(2, 0.2, 1.4), true], [Vector3(-3, 1.0, 1.6), Vector3(0.2, 2, 2), false]]:
		var k := StaticBody3D.new()
		var ks := CollisionShape3D.new()
		var kb := BoxShape3D.new()
		kb.size = v[1]
		ks.shape = kb
		k.add_child(ks)
		k.position = v[0]
		if v[2]:
			var m := _kutu(v[1], Color(0.62, 0.5, 0.36))
			k.add_child(m)
		_sahnem.add_child(k)
	for i in 5:
		var l: Light3D = SpotLight3D.new() if i == 3 else OmniLight3D.new()
		l.position = Vector3(-4.0 + i * 2.1, 2.1 + 0.2 * (i % 2), 1.0 - 1.3 * (i % 3))
		l.light_energy = 1.0 + 0.4 * i
		l.light_color = Color(1.0, 0.8 - 0.1 * i, 0.5)
		l.set("omni_range", 5.0 + i)
		l.set("spot_range", 7.0)
		l.rotation.x = -1.2 if i == 3 else 0.0
		_sahnem.add_child(l)
		_isiklar.append(l)
	var alev := Node3D.new()
	alev.set_meta("flame", true)
	alev.position = Vector3(3.6, 1.2, 3.2)
	alev.add_child(_kutu(Vector3(0.1, 0.2, 0.1), Color(1, 0.6, 0.2)))
	_sahnem.add_child(alev)
	_isiklar.append(alev)
	for i in 14:
		var m := _kutu(Vector3(0.3 + 0.05 * i, 0.12 + 0.08 * (i % 4), 0.3 + 0.03 * i), Color.from_hsv(i * 0.07, 0.5, 0.6))
		if i % 5 == 4:
			var c := CylinderMesh.new()
			c.top_radius = 0.2
			c.bottom_radius = 0.25
			c.height = 0.5
			m.mesh = c
		m.position = Vector3(-4.5 + 0.7 * i, (m.mesh.get_aabb().size.y) * 0.5, 2.4 + 0.4 * (i % 3))
		m.rotation.y = 0.3 * i
		if i % 6 == 5:      # duvara asılı levha
			m.mesh = BoxMesh.new()
			(m.mesh as BoxMesh).size = Vector3(0.6, 0.9, 0.04)
			m.position = Vector3(-2.0 + 0.6 * i, 1.4, -4.9)
			m.rotation.y = 0.0
		_sahnem.add_child(m)
		_esyalar.append(m)
	_isik = (load("res://scripts/level/isik.gd") as GDScript).new()
	_isik.name = "Isik"
	_isik.process_priority = 99999
	add_child(_isik)


func _kutu(b: Vector3, r: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = b
	m.mesh = x
	var mz := StandardMaterial3D.new()
	mz.albedo_color = r
	m.material_override = mz
	return m


func _isik_adim() -> void:
	if _temas == null and _isik._temas != null:
		_temas = _isik._temas
		if RenderingServer.frame_pre_draw.is_connected(_isik._cizimden_once):      # burada elle çağrılıyor (kişilerin adımından sonra)
			RenderingServer.frame_pre_draw.disconnect(_isik._cizimden_once)
	if _temas == null:
		return
	if _f % 7 == 3:
		for m: MeshInstance3D in _esyalar:
			_temas.esya.aday(m, _cam.global_position)
	# gün → gece → gün; sis başka bir yerden de yazılır (gün akışı gibi)
	var sm := _ort.sky.sky_material as ProceduralSkyMaterial
	if _f > 150 and _f < 420:
		sm.sky_top_color = Color(0.35, 0.5, 0.75).lerp(Color(0.02, 0.03, 0.08), clampf((_f - 150) / 90.0, 0.0, 1.0) if _f < 330 else 1.0 - (_f - 330) / 90.0)
		_gun.light_energy = 1.0 - 0.9 * clampf((_f - 150) / 90.0, 0.0, 1.0)
	if _f == 260:
		_ort.fog_density = 0.02
	if _f == 300:
		_ort.background_mode = Environment.BG_COLOR      # iç mekân
	if _f == 360:
		_ort.background_mode = Environment.BG_SKY
	if _f == 200:
		(_esyalar[3] as Node3D).position.x += 0.4
	if _f == 240:
		(_isiklar[1] as Node3D).queue_free()
	if _f == 280:
		(_esyalar[6] as Node3D).free()
		_esyalar.remove_at(6)
	if _f == 380:
		(_isiklar[5] as Node3D).visible = false
	_cam.position.x = 1.5 * sin(_f * 0.01)
	_cam.rotation.y = 0.5 * sin(_f * 0.02)


func _isik_dok() -> void:
	var y := PackedFloat32Array()
	if _temas != null:
		var n: int = _temas.multimesh.visible_instance_count
		y.append(n)
		y.append_array((_temas._dizi as PackedFloat32Array).slice(0, n * 16))
		var h := hash((_temas._har as Image).get_data())
		y.append_array([h & 0xffff, (h >> 16) & 0xffff, _temas.esya.sayi, _temas.esya._var.size(), _temas.esya._red.size(), _temas.esya._levha.size()])
	y.append_array([_ort.fog_density, _ort.adjustment_saturation, _ort.adjustment_contrast, _isik._gk, _gun.shadow_bias, _gun.shadow_normal_bias])
	for l in _isiklar:
		if is_instance_valid(l) and l is OmniLight3D:
			y.append(l.omni_range)
	var a = _isik._alev_l
	y.append_array([0.0, 0.0, 0.0] if a == null else [a.light_energy, a.global_position.x, a.global_position.y])
	if _f >= int(_arg["isin"]) + int(_arg["kare"]):      # son kare: tarama bitmiştir
		y.append_array([_isik._bitti.size(), _isik._kod.size(), _isik._yamali.size(), _isik._hepsi.size(), _isik._alevler.size(), _isik.lambalar.size(), _isik._gunesler.size(), hash(_isik._env_iz) & 0xffffff])
	_dos.store_32(0)
	_dos.store_32(0)
	_dos.store_32(y.size())
	_dos.store_buffer(y.to_byte_array())


## Kare kaydı: kişi başına [kemik sayısı][dünya pozları 12 float] + eldeki/iskelete bağlı eşyaların dünya dönüşümü + yüz ağırlıkları
func _dok() -> void:
	_dos.store_32(0x4B415245)
	_dos.store_32(_f)
	_dos.store_32(_ps.size() + int(_isik != null))
	for s: Node3D in _ps:
		var g = s.get_node_or_null("GDeri")
		if g == null or not g.giyili():
			g = s.find_child("GDeri", true, false)
		if g == null or not g.giyili():
			_dos.store_32(0)
			_dos.store_32(0)
			_dos.store_32(0)
			continue
		var sk: Skeleton3D = g.skel
		var gx := sk.global_transform
		var a := PackedFloat32Array()
		var n := sk.get_bone_count()
		a.resize(n * 12)
		for b in n:
			_koy(a, b * 12, gx * sk.get_bone_global_pose(b))
		_dos.store_32(n)
		_dos.store_buffer(a.to_byte_array())
		var es: Array = []
		for y in ["_held", "_carried"]:
			var h = s.get(y)
			if h == null and g.rig != null:
				h = g.rig.get(y)
			if h is Node3D and is_instance_valid(h) and h.is_inside_tree():
				es.append(h)
		for c in sk.get_children():
			if c is BoneAttachment3D:
				es.append(c)
				for d in c.get_children():
					if d is Node3D:
						es.append(d)
		for p in [g.rig.elbow_r, g.rig.elbow_l, g.rig.head, g.rig.body]:
			if p is Node3D:
				es.append(p)
				for d in p.get_children():
					if d is Node3D and not d is GeometryInstance3D:
						es.append(d)
		var e := PackedFloat32Array()
		e.resize(es.size() * 12)
		for i in es.size():
			_koy(e, i * 12, (es[i] as Node3D).global_transform)
		_dos.store_32(es.size())
		_dos.store_buffer(e.to_byte_array())
		var yz := PackedFloat32Array()
		for m in g.model.find_children("*", "MeshInstance3D", true, false):
			for k in (m as MeshInstance3D).get_blend_shape_count():
				yz.append((m as MeshInstance3D).get_blend_shape_value(k))
		_dos.store_32(yz.size())
		_dos.store_buffer(yz.to_byte_array())
	if _isik != null:
		_isik_dok()


static func _koy(a: PackedFloat32Array, o: int, t: Transform3D) -> void:
	for k in 3:
		a[o + k] = t.basis.x[k]
		a[o + 3 + k] = t.basis.y[k]
		a[o + 6 + k] = t.basis.z[k]
		a[o + 9 + k] = t.origin[k]


func _bitir() -> void:
	_bitti = true
	if str(_arg["mod"]) == "sure":
		print("HIZ44 islemci sen=%s kisi=%d kisi_basi=%.4f ms (ana iş parçacığı, kare)" % [_arg["sen"], _ps.size(),
			(_islemci() - _isl0) / int(_arg["kare"]) / _ps.size()])
	if _acik:
		EngineDebugger.profiler_enable("servers", false)
	if _dos != null:
		_dos.close()
	if str(_arg["mod"]) == "sure":
		_yaz("kare", _sureler)
		_yaz("aktarim", _sonlar)
		if not _temas_us.is_empty():
			_yaz("temas", _temas_us)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()


func _yaz(ad: String, l: PackedFloat32Array) -> void:
	var s := Array(l)
	s.sort()
	var n := s.size()
	var top := 0.0
	for x in s:
		top += x
	var g = 0
	for p in _ps:
		if p.has_node("GDeri"):
			g += 1
	print("HIZ44 %s sen=%s kisi=%d giyili=%d kare=%d ort=%.3f ortanca=%.3f p95=%.3f enk=%.3f kisi_basi=%.4f ms" % [ad, _arg["sen"], _ps.size(), g, n,
		top / n, s[n / 2], s[int(n * 0.95)], s[n - 1], s[n / 2] / _ps.size()])
