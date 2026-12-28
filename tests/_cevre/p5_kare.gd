extends RefCounted
## P5 anları, oyuncunun kendi kamerasından (p5_tur.gd listesinde {"an": "hucum26o", "b": "26o", "evre": ""}). Kareler: kare/gece28/P5/<an>_<ad>.jpg
const DIZIN := "C:/oyun/kare/gece28/P5/"
var ch: Node3D
var pl: Player
var hud: Hud
var ad := ""


func _sn(s: float) -> void:
	await ch.get_tree().create_timer(s, false).timeout


func _cek(e: String) -> void:
	pl.camera.make_current()
	await ch.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := ch.get_viewport().get_texture().get_image()
	im.save_jpg("%s%s_%s.jpg" % [DIZIN, ad, e], 0.88)
	print("P5KARE %s_%s" % [ad, e])


func _seri(on: String, n: int, ara: float) -> void:
	for i in n:
		await _cek("%s%d" % [on, i])
		await _sn(ara)


func _yer(p: Vector3, bak: Vector3) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = p + Vector3(0, 0.05, 0)
	pl.face(bak)


func _bekle(kosul: Callable, sn := 90.0) -> bool:
	var t := 0.0
	while t < sn and is_instance_valid(ch) and not kosul.call():
		await ch.get_tree().process_frame
		t += ch.get_process_delta_time()
	return t < sn


func _dok(l: Array, bas: String) -> void:
	for k in l:
		if is_instance_valid(k) and k is Node3D:
			var r = k.get("rig")
			print("P5KISI %s %s yer=%s is=%s duruş=%s konus=%s" % [bas, k.name, (k as Node3D).global_position.snapped(Vector3.ONE * 0.1),
				k.get_node(^"VarisIsi").get("is_adi") if k.has_node(^"VarisIsi") else ("yuruyor" if k.has_meta("stage_walk") else "-"),
				str(r.get("activity")) if r is Object and is_instance_valid(r) else "?", k.get("talking")])


func kos(p_ch: Node, p_pl: Node, s: Dictionary) -> void:
	ch = p_ch
	pl = p_pl
	hud = ch.get("hud")
	ad = str(s["an"])
	DirAccess.make_dir_recursive_absolute(DIZIN)
	await call("an_" + ad)
	print("P5KARE %s bitti" % ad)


## 26o ilk dalga: hendeğin kıyısından gediğe bakış, sonra dolgunun üstünden
func an_hucum26o() -> void:
	await _bekle(func() -> bool: return not (ch.get("attackers") as Array).is_empty() and ch.get("phase") == "o1", 120.0)
	var sur = ch.get("sur")
	var gedik: Vector3 = sur.gedik() + Vector3(0, 1.0, 2.0)
	pl.frozen = true
	var z: float = sur.hendek_z1() + 1.4
	_yer(Vector3(4.6, ch.call("_zemin_o", 4.6, z), z), gedik)
	var geldi := await _bekle(func() -> bool: return (ch.get("attackers") as Array).any(func(a) -> bool: return is_instance_valid(a) and a.global_position.z < 23.0), 45.0)
	print("P5KARE hucum26o geldi=", geldi)
	await _sn(4.0)
	_dok(ch.get("attackers"), "kiyi")
	await _seri("kiyi", 5, 2.2)
	_yer(Vector3(2.6, ch.call("_zemin_o", 2.6, 30.0), 30.0), gedik)
	await _seri("dolgu", 5, 2.0)
	_dok(ch.get("attackers"), "dolgu")


## 22: fıçı kucakta, sonra kule yanarken sucular
func an_fici22() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "barrels" and not pl.frozen, 90.0)
	await _sn(1.0)
	ch.call("_take")
	await _sn(1.4)
	await _cek("kucak_duz")
	pl.face(pl.global_position + -pl.global_basis.z * 3.0 + Vector3(0, 0.6, 0))
	await _sn(0.5)
	await _cek("kucak_asagi")
	var kule: Vector3 = (ch.get("tower") as Node3D).global_position
	pl.face(kule + Vector3(0, 7.0, 0))
	await _sn(0.6)
	await _cek("kucak_kule")
	_dok(ch.get("_sucular"), "once")
	ch.call("_burn", 1)
	await _sn(1.5)
	await _seri("yangin1_", 2, 1.5)
	if (ch.get("_sucular") as Array).is_empty():
		ch.call("_sucu_koy", false)
	await _sn(3.4)
	await _cek("sucu")
	ch.call("_sucu_kac")
	await _seri("kacis", 3, 0.8)
	ch.call("_burn", 2)
	await _sn(2.0)
	await _seri("yangin2_", 2, 2.0)


## 22o: merdiveni tutan olmadı, ustalar kendileri iner
func an_usta22o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "rescue", 60.0)
	await _sn(0.5)
	var k: Vector3 = (ch.get("tower") as Node3D).global_position
	_yer(k + Vector3(2.6, 0, 9.0), k + Vector3(0, 4.0, 2.6))
	await _cek("once")
	ch.call("_kendileri_iner")
	await _seri("iner", 8, 0.9)


## 24o: fırtına ve dinişi
func an_firtina24o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "storm", 60.0)
	await _sn(3.0)
	await _seri("firtina", 4, 2.0)
	ch.call("_yagis_diner", 4.5)
	await _seri("diner", 5, 1.2)


## 37o: kalası geçemeyeni Turgut geçirir
func an_kalas37o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "plank", 60.0)
	await _sn(1.0)
	_yer(Vector3(float(ch.get("PLANK_X")) + 0.6, float(ch.get("PLANK_Y")), float(ch.get("EDGE_Z")) + 1.4), (ch.get("turgut") as Node3D).global_position + Vector3(0, 1.4, 0))
	ch.call("_elinden_gecir", false)
	await _seri("gecirir", 10, 0.6)


## 30o: boru çalarken surun dışındaki oyuncu yerinde kalır
func an_disarida30o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") in ["fight", "tower"], 90.0)
	await _sn(1.0)
	var p := Vector3(4.0, 0, 9.0)
	p.y = Blachernae.slope_y(p.z)
	_yer(p, Vector3(-2.0, 7.0, 0.0))
	pl.frozen = false
	ch.call("_retreat_fade")
	await _seri("boru", 4, 1.6)
	pl.face((ch.get("wounded") as Node3D).global_position + Vector3(0, 0.6, 0))
	await _seri("yarali", 4, 1.5)


## 20: barikat tamken son gülle bir sıra açar; ardından gedik dövüşü
func an_yarik20() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "work" and not pl.frozen, 120.0)
	ch.set("repair", 10)
	(ch.get("walls") as Node).call("set_repair", 10)
	pl.frozen = true
	var g: Vector3 = ch.get("sur").gedik_onu()
	_yer(g + Vector3(1.2, 0, -0.6), g + Vector3(0, 1.6, 4.0))
	ch.set("phase", "duel")
	(ch.get("fight") as Node).call("geri_cek", true)
	await _sn(1.0)
	await _cek("tam")
	ch.call("_yarik_ac")
	await _sn(0.8)
	await _seri("yarik", 5, 0.7)
	pl.frozen = false
	ch.call("_breach_duel")
	await _seri("dovus", 8, 2.0)


## 20o: akşam bataryanın önünde açılış, ustanın ardından yürüyüş, gece durduğu yer
func an_aksam20o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "evening" and not pl.frozen and not hud.is_faded(), 90.0)
	await _sn(0.8)
	await _seri("batarya", 3, 1.6)
	var u: Vector3 = ch.call("_aksam_usta")
	_yer(u + Vector3(-3.4, 0, -11.5), (ch.get("sur").gedik() as Vector3) + Vector3(0, 4.0, 0))
	await _sn(1.2)
	await _seri("aciklik", 2, 1.0)
	(ch.get("cam") as Node).set("done", true)
	await _sn(1.0)
	_yer(u + Vector3(-1.6, 0, 1.6), u + Vector3(0, 1.5, 0))
	print("P5KARE aksam yer=", pl.global_position)
	await _bekle(func() -> bool: return ch.get("phase") == "assault" and not pl.frozen and not hud.is_faded(), 60.0)
	await _sn(0.6)
	print("P5KARE gece yer=", pl.global_position)
	await _seri("gece", 4, 1.6)


## 36b: siperdeki dövüş ve kalkan yakma, oyuncu kıyıdan bakar
func an_siper36b() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "fight", 90.0)
	await _sn(2.0)
	await _seri("dovus", 6, 2.0)
	await _bekle(func() -> bool: return ch.get("phase") == "burn", 60.0)
	await _seri("yakma", 4, 2.0)


## 20o dönüşü ("tur": "yuru", "evre": "geri"): bölümün yürüyen botu yaralıyı alıp ovaya taşır; usta bacağını sarar, azap el kaldırır
func an_yarali20o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "evening" and not pl.frozen and not hud.is_faded(), 90.0)
	var sur = ch.get("sur")
	ch.set("phase", "deneme")
	ch.call("_make_night")
	var z: float = sur.hendek_z1() + 6.0
	_yer(Vector3(1.0, sur.dis_zemin_y(1.0, z), z), Vector3(1.0, 1.0, 0.0))
	ch.call("_yarali_dus")
	var y := ch.get("_yarali") as Node3D
	y.global_position = Vector3(1.6, sur.dis_zemin_y(1.6, z - 2.0), z - 2.0)
	var u := ch.get("urban") as Node3D
	u.global_position = Vector3(4.6, sur.dis_zemin_y(4.6, z + 6.0), z + 6.0)
	pl.face(y.global_position + Vector3(0, 0.6, 0))
	await _sn(0.8)
	await _cek("yerde")
	ch.call("_yarali_al")
	await _sn(2.2)
	await _cek("omuzda")
	pl.face(u.global_position + Vector3(0, 1.4, 0))
	Input.action_press("move_forward")
	await _seri("yuruyor", 2, 0.9)
	Input.action_release("move_forward")
	ch.call("_yarali_indir")
	ch.call("_yarali_sarilir")
	await _seri("sarar", 8, 0.7)


## 20o gece: hücumda koşulan yer ve gediğin tepesindeki dövüş ("evre": "rush" beklenmez, akşamdan kurulur)
func an_tepe20o() -> void:
	await _bekle(func() -> bool: return ch.get("phase") == "assault" and not pl.frozen and not hud.is_faded(), 200.0)
	var ks := InputEventAction.new()
	ks.action = "interact"
	var u := ch.get("urban") as Node3D
	_yer(u.global_position + Vector3(0.6, 0, 3.0), u.global_position + Vector3(0, 1.4, 0))
	for i in 240:
		if ch.get("phase") == "rush":
			break
		if i % 4 == 0:
			ks.pressed = not ks.pressed
			Input.parse_input_event(ks.duplicate())
		await _sn(0.5)
	print("P5KARE tepe hedef=", ch.get("_tepe_yer"), " evre=", ch.get("phase"))
	if ch.get("phase") != "rush":
		return
	var at: Vector3 = ch.get("_tepe_yer")
	_yer(at + Vector3(0, 0.4, 5.5), at + Vector3(0, 1.4, -2.0))
	await _seri("kosu", 2, 0.8)
	_yer(at + Vector3(0, 0.2, 0.6), at + Vector3(0, 1.4, -4.0))
	await _seri("dovus", 7, 2.2)
