extends Node3D
## EL TURU: kadro kişileri oyundaki bütün duruş, iş, eşya ve jestlerden geçer; el denetimi (npc/el_denet.gd) her birini ölçer. Bölüm açmadan ortak
## el parçasının önce/sonra sayısı. Görüntüsüz:
##   ELDENET=1 KISI_SIRA0=1 N=200000 SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/el_tur.tscn [--kim=hasan,nihat2] [--poz=es_spear,jest8] [--sn=2.2] [--dilim=0/2]
## poz: bos · tur<N> (GDeri.EL_TUR) · jest<N> · es_<equip> · yuk_<carry> · al_<give_tool> · is_<set_activity> · tut_<Items.build> · oku_<Items.build>
## Çıktı bölümü = poz. Özet: PYTHONUTF8=1 python arac/el_denet_oz.py <klasör>
const Denet := preload("res://scripts/npc/el_denet.gd")
var YAN := 9
var kare := ""            # --kare=<klasör>: pencereli; her poz için susarken ve konuşurken bir kare (--yan=4: yan yana 4 kişi, yakından)

class Vekil extends Node:
	func audit_src(n: Node) -> String:
		return str(n.name)
	func yakin(_p: Vector3, _r: float) -> bool:
		return false

var kim: Array = ["hikmet", "tolga2", "hasan", "huseyin", "nihat2", "kadri", "fatih", "niko2", "theodoros", "giustiniani2", "asker_yeniceri", "azap2", "biz_kadin2",
	"biz_mizrakci", "biz_okcu", "halil2", "zaganos", "cengiz", "hamal"]
var poz: Array = []
var iki: Array = []      # --iki=ARAMA,PARMAK_DISI,GIYSI_CER: her öbek iki kez, önce bu anahtarlar kapalı (kare adı _o), sonra açık (_s)
var sn := 1.5
var sure := 215      # açılıştan beri gerçek sn: dolunca kalan pozlar atlanır ve yazılır
var kayma := Vector3.ZERO
var hizol := false      # --hizol: dirsek/parmak çözümünün kişi başına süresi (µs), yeni ve eski
var ara := 0.0      # --ara=0.25: hareketin içinden de bu aralıkla kare (em_ pozları)


func _pozlar() -> Array:
	var r: Array = ["bos"]
	for i in 10:
		r.append("tur%d" % i)
	for i in 23:
		r.append("jest%d" % i)
	for e in ["spear", "bow", "torch", "lamp", "axe", "shield", "spear_shield", "sword", "sword_shield", "rod", "pick", "flashlight", "fanari", "staff", "flag", "censer"]:
		r.append("es_" + e)
	for e in ["crate", "basket", "sack", "barrel", "tray", "earth"]:
		r.append("yuk_" + e)
	for e in ["hammer", "mallet", "axe", "saw", "shovel", "broom", "ladle", "paddle", "brush", "cleaver", "knife", "pickaxe", "rammer", "handspike", "bucket"]:
		r.append("al_" + e)
	for e in ["sit", "sit_ground", "crouch", "row", "carry", "write", "haul", "sohbet_el", "lean", "lean_down", "hands_behind", "arms_folded", "whittle", "push", "read_ground", "write_desk",
			"hold_paper", "goge_siper", "goge_isaret", "goge_bak", "clap", "otur_tabure", "otur_sandik", "kamera", "nefesli", "stretch_up"]:
		r.append("is_" + e)
	for e in ["phone", "cube", "chickpeas", "thermos", "cologne", "selfie", "tape", "simit"]:
		r.append("tut_" + e)
	r.append_array(["oku_phone", "oku_kitap"])
	for e in ["spear", "sword", "bow", "sword_shield", "kilic"]:
		r.append("com_" + e)
	for e in ["eat", "sip", "sniff", "uzan_ic", "uzan_dis"]:
		r.append("em_" + e)
	return r


func _ready() -> void:
	var dl := Vector2i(0, 1)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--poz="): poz = Array(a.substr(6).split(","))
		elif a.begins_with("--sn="): sn = float(a.substr(5))
		elif a.begins_with("--kare="): kare = a.substr(7)
		elif a.begins_with("--yan="): YAN = int(a.substr(6))
		elif a == "--hizol": hizol = true
		elif a.begins_with("--ara="): ara = float(a.substr(6))
		elif a.begins_with("--iki="): iki = Array(a.substr(6).split(","))
		elif a.begins_with("--sure="): sure = int(a.substr(7))
		elif a.begins_with("--dilim="): dl = Vector2i(int(a.substr(8).split("/")[0]), int(a.substr(8).split("/")[1]))
	if poz.is_empty():
		poz = _pozlar()
	GameState.autotest = false
	Engine.time_scale = 2.0
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60, 1, 60)
	cs.shape = bx
	yer.add_child(cs)
	add_child(yer)
	yer.position.y = -0.5
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var acik := 48.0
	var uzak := 6.0
	cam.fov = 78.0
	if kare != "":
		DirAccess.make_dir_recursive_absolute(kare)
		KumOva.kur(self)
		acik = 29.0
		uzak = 3.3
		cam.fov = 47.0
	cam.look_at_from_position(Vector3(0, 1.5, 0), Vector3(0, 1.3 if kare == "" else 1.05, -3))
	var vk := Vekil.new()
	var ed: Node = Denet.new()
	Denet.DD.BASSIZ = true
	ed.hud = vk
	ed.gir = vk
	var is_: Array = []
	# Bir öbekte hep aynı poz: zorlanan jest bütün kişilere ortaktır
	for i in poz.size():
		if i % dl.y == dl.x:
			for j in range(0, kim.size(), YAN):
				if not iki.is_empty():
					is_.append([poz[i], kim.slice(j, j + YAN), false])
				is_.append([poz[i], kim.slice(j, j + YAN), true])
	print("ELTUR is=%d" % is_.size())
	var t0 := Time.get_ticks_msec()
	while not is_.is_empty() and Time.get_ticks_msec() < sure * 1000:
		var ks: Array = []
		var x: Array = is_.pop_front()
		var pz: String = x[0]
		for n: String in iki:
			(Denet.DD as Object).set(n, x[2])
			(Denet.GDeri as Object).set(n, x[2])
		Rig.KonusGovde.JEST_ZORLA = int(pz.substr(4)) if pz.begins_with("jest") else -1
		for i in (x[1] as Array).size():
			var a := deg_to_rad(-acik + acik * 2.0 * i / maxf(YAN - 1, 1))      # hepsi kameranın önünde: kadraj dışındaki kişi kaba çözülür
			ks.append([_kur(x[1][i], pz, Vector3(sin(a), 0, -cos(a)) * uzak), x[1][i], pz])
		await get_tree().create_timer(0.7).timeout
		for faz in 2:      # susarken, konuşurken
			if faz == 1:
				for k: Array in ks:
					if is_instance_valid(k[0]):
						k[0].talking = true
			if pz.begins_with("em_"):
				for k: Array in ks:
					if is_instance_valid(k[0]):
						_tepki(k[0], pz.substr(3))
			var t := 0.0
			var kn := 0
			while t < sn:
				await get_tree().process_frame
				t += get_process_delta_time()
				ed._sn += get_process_delta_time()
				ed._kes.clear()
				for k: Array in ks:
					var g = _gderi(k[0])
					if g != null and g._kadraj and ed._sirada(g):
						ed._bolum = k[2]
						ed._kisi_olc(g, 1.0, null)
						ed._ol[1] += 1
				ed._ol[0] += 1
				_kapat(ed, false)
				if kare != "" and ara > 0.0 and t >= ara * (kn + 1):
					kn += 1
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%d_%s_%02d.jpg" % [kare, pz, x[1][0], faz, "s" if x[2] else "o", kn], 0.85)
			if kare != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%d_%s.jpg" % [kare, pz, x[1][0], faz, "s" if x[2] else "o"], 0.9)
		_kapat(ed, true)
		if hizol:
			for acik_ in [true, false]:
				for n: String in ["ARAMA", "PARMAK_DISI"]:
					(Denet.DD as Object).set(n, acik_)
				var us := 0
				var say := 0
				for k: Array in ks:
					var g = _gderi(k[0])
					if g != null and g._kadraj:
						var t1 := Time.get_ticks_usec()
						for _i in 120:
							Denet.DD.uygula(g, 0.016)
						us += Time.get_ticks_usec() - t1
						say += 120
				print("ELTUR_US %s %s %.1f" % [pz, "yeni" if acik_ else "eski", us / maxf(say, 1)])
			for n: String in ["ARAMA", "PARMAK_DISI"]:
				(Denet.DD as Object).set(n, true)
		for k: Array in ks:
			k[0].queue_free()
		await get_tree().process_frame
	print("ELTUR tamam %d sn kalan=%d %s" % [(Time.get_ticks_msec() - t0) / 1000, is_.size(), is_[0][0] if not is_.is_empty() else ""])
	ed._ol[2] = 0
	print("ELDENET_SON bolum=tur tur=%d kisi=%d el=0 sn=%.0f" % [ed._ol[0], ed._ol[1], ed._sn])
	ed.free()
	OS.kill(OS.get_process_id())


## Bölüm adı yerine kusurun kendi pozu yazılsın: satırlar poza göre ayrı kapanır
func _kapat(ed: Node, hepsi: bool) -> void:
	var b := {}
	for id: String in ed._acik:
		var e: Dictionary = ed._acik[id]
		if not e.has("poz"):
			e["poz"] = _poz_of(e["src"])
	var tum: Dictionary = ed._acik
	for id: String in tum:
		var p: String = tum[id]["poz"]
		if not b.has(p):
			b[p] = {}
		b[p][id] = tum[id]
	var kal := {}
	for p: String in b:
		ed._bolum = p
		ed._acik = b[p]
		ed._kapat(hepsi)
		kal.merge(ed._acik)
	ed._acik = kal


## Tepki ya da uzanma (yereldeki noktaya; ic: gövdenin öbür yanına)
func _tepki(p: Person, tur: String) -> void:
	if tur.begins_with("uzan"):
		await preload("res://scripts/level/stage.gd").reach(p, p.to_global(Vector3(-0.3 if tur == "uzan_ic" else 0.3, 1.2, 0.6)), 0.5)
	else:
		p.emote(tur)


func _poz_of(src: String) -> String:
	return src.get_slice("|", 1)


func _gderi(p) -> Node:
	if not is_instance_valid(p):
		return null
	for g in preload("res://scripts/npc/g_deri.gd")._hepsi:
		if is_instance_valid(g) and g.kisi == p and g.model != null and g.skel != null and g.rig != null:
			return g
	return null


func _kur(ad: String, pz: String, yer: Vector3) -> Person:
	seed(hash(ad + pz))
	var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": 3})
	p.set_meta("gderi_model", ad)
	p.set_meta("no_chat", true)
	p.set_meta("spk", pz)
	if pz.begins_with("tur"):
		p.set_meta("el_tur", int(pz.substr(3)))
	p.position = yer
	p.rotation.y = atan2(-yer.x, -yer.z)
	add_child(p)
	p.name = "%s|%s|" % [ad, pz]
	var i := pz.find("_")
	var n := pz.substr(i + 1)
	match pz.left(i) if i > 0 else "":
		"es": p.equip(n)
		"yuk": p.carry(n)
		"al": p.give_tool(n)
		"is": p.set_activity(n)
		"com":      # çömelmiş silahlı (siperdeki asker)
			if n == "kilic":
				preload("res://scripts/level/battle_extras.gd").kilic_ver(p)
			else:
				p.equip(n)
			p.set_activity("crouch")
		"tut": p.hold_item(Items.build(n), false, false)
		"oku": p.hold_item(Items.open_book() if n == "kitap" else Items.build(n), true, false)
	return p
