extends Node
## P3 · ordugâhta üç gün, yolun kendisiyle (yol.gd, yol_satir_p3.gd), oyuncunun gözünden ve gerçek tuşla yürüyerek:
##   A) 24o'nun sonu → mutfağın ateşi → 43o; telsizin altı sözü sırayla, altıncıda hedef; otağa yürür, bölümün sahnesi başlar
##   B) 43O.1 → çadır → 25: mutfağa yürür, varınca başlık ve tepsi          C) 43O.2 (gece, aranıyor) → çadır → 25
## Koşu: ET=p3tam SURE=700 bash C:/oyun/arac/kapak_once.sh 10l --adet=0 --bekle=1 --kodbekle=690 \
##   --kod="pl.get_tree().root.add_child(load('res://tests/_cevre/yol_p3_tam.gd').new())"
## Satırlar "YP …"; kareler C:/oyun/kare/p3/tam/
const DIZ := "C:/oyun/kare/p3/tam/"
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
var parca := "ABC"
var Y: GDScript
var t0 := 0
var hata := 0
var en_uzun := 0
var son_ms := 0
var sozler: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_msec()
	_kos.call_deferred()


func _yaz(s: String, a: Variant = "") -> void:
	print("YP %6.1f  %s %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s, a])


func _bak(ad: String, olur: bool, a: Variant = "") -> void:
	if not olur:
		hata += 1
	_yaz(("tamam " if olur else "HATA ") + ad, a)


func _process(_d: float) -> void:
	var n := Time.get_ticks_msec()
	if son_ms > 0:
		en_uzun = maxi(en_uzun, n - son_ms)
	son_ms = n
	var sc := get_tree().current_scene
	if sc and "hud" in sc and is_instance_valid(sc.hud):
		var k := str((sc.hud.simdiki as Dictionary).get("anahtar", ""))
		if k != "" and sc.hud.line_open and (sozler.is_empty() or sozler[-1][0] != k):
			sozler.append([k, (n - t0) / 1000.0, "hedef=" + str(sc.hud._objective.text), "donuk=%s" % sc.player.frozen])


func _bek(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _kadar(k: Callable, en: float) -> bool:
	var t := Time.get_ticks_msec()
	while not k.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > en * 1000.0:
			return false
	return true


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIZ + ad + ".jpg", 0.88)


## Gerçek tuşla yürür: başını hedefe çevirir, W basılı; takılırsa biraz yana döner
func _yuru(pl: Player, hedef: Vector3, yakin: float, en: float, bitti := Callable()) -> bool:
	var t := Time.get_ticks_msec()
	Input.action_press("move_forward")
	var ok := false
	var son := pl.global_position
	var takil := 0
	var yon := 1.0
	while is_instance_valid(pl) and pl.is_inside_tree() and Time.get_ticks_msec() - t < en * 1000.0:
		var d := hedef - pl.global_position
		d.y = 0
		if d.length() < yakin or (bitti.is_valid() and bitti.call()):
			ok = true
			break
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z) + (1.0 * yon if takil > 0 else 0.0), 0.2)
		pl.camera.rotation.x = lerpf(pl.camera.rotation.x, 0.0, 0.1)
		await get_tree().physics_frame
		takil = maxi(0, takil - 1)
		if Engine.get_physics_frames() % 40 == 0:
			if pl.global_position.distance_to(son) < 0.3:
				takil = 50
				yon = -yon
				_yaz("takıldı", pl.global_position)
			son = pl.global_position
	Input.action_release("move_forward")
	return ok


func _yollar(pl: Player, noktalar: Array) -> void:
	for a: Vector3 in noktalar:
		if not await _yuru(pl, a, 1.4, 25.0):
			_yaz("ara noktaya varamadı", [a, pl.global_position])


func _tek(ad: String, sc: Node) -> void:
	var say := func(tur: String) -> int:
		return sc.find_children("*", tur, true, false).filter(func(n: Node) -> bool: return n.get_viewport() == get_viewport()).size()
	var kisi := func(yuz: String) -> int:
		return sc.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Person and n.is_visible_in_tree() and n.face_id == yuz).size()
	var g: int = say.call("DirectionalLight3D")
	var o: int = say.call("WorldEnvironment")
	_bak(ad + " tek güneş, tek ortam, tek Kadri, en çok bir Urban", g == 1 and o == 1 and kisi.call("kadri") == 1 and kisi.call("urban") <= 1,
		[g, o, kisi.call("kadri"), kisi.call("urban")])


func _icerik(ad: String) -> void:
	var y := get_tree().get_nodes_in_group("yan_is").map(func(n: Node) -> String: return str(n.name))
	_yaz(ad + " yan iş", y)
	_yaz(ad + " karşılaşma", is_instance_valid(Y._d._kars))


## Durağa varmış oyuncu E'ye basar; örtü kalkıp yeni bölüm oynanana dek. Süreleri yazar, yeni sahneyi döndürür
func _gec(m: Node, on: String) -> Node:
	var pl: Player = m.player
	await _bek(0.4)
	_bak(on + " durakta odak", pl.focus_id == Y.ODAK, [pl.focus_id, m.hud.prompt_text(), pl.global_position])
	await _cek(on + "_3_durak")
	if pl.focus_id != Y.ODAK:
		Y.gec()
		await _bek(0.8)
	var t1 := Time.get_ticks_msec()
	en_uzun = 0
	pl.interacted.emit(pl.focus_id)
	await _bek(1.4)
	await _cek(on + "_4_dinlen")
	await _bek(2.0)
	if is_instance_valid(m) and get_tree().current_scene == m:
		await _cek(on + "_4b_dinlen")
	var bos := [0]
	var ok := await _kadar(func() -> bool:
		var sc := get_tree().current_scene
		if sc == null and bos[0] == 0:
			bos[0] = Time.get_ticks_msec()
		return sc != null and is_instance_valid(sc) and sc.scene_file_path.contains(String(on.get_slice("_", 1))) and sc.is_node_ready(), 200.0)
	var t2 := Time.get_ticks_msec()
	var n := get_tree().current_scene
	var G: GDScript = load("res://scripts/acikdunya/ortulu_gecis.gd")
	await _kadar(func() -> bool: return G.suren() == null, 60.0)
	var t3 := Time.get_ticks_msec()
	_bak(on + " geçti", ok, n.name if n else "?")
	_yaz(on + " SÜRE: E'den yeni bölüm hazıra %d ms, örtü kalkana %d ms, en uzun kare %d ms, emanet çıkış/giriş" % [t2 - t1, t3 - t1, en_uzun], Emanet.olcum)
	return n


func _baslat(yol: String, betik: String) -> Node:
	var m: Node = (load("res://scenes/%s.tscn" % yol) as PackedScene).instantiate()
	m.set_script(load("res://tests/_cevre/" + betik))
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	await _kadar(func() -> bool: return m.phase in ["son", "end"], 60.0)      # ısınma sürerken oyun durur: son an kurulana dek bekle
	await _bek(2.0)
	return m


func _kos() -> void:
	DirAccess.make_dir_recursive_absolute(DIZ)
	Y = GameState.yol_gd()
	Y.zorla = 1
	var T: GDScript = load("res://scripts/acikdunya/yol_tablo.gd")
	_yaz("tablo", T.satirlar().map(func(s: Dictionary) -> String: return s["id"]))
	GameState.flags["siege_side"] = "O"
	GameState.settings["playtest"] = false
	for e: Node in get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter")):
		e.queue_free()
	await _bek(0.3)
	var n: Node
	if "A" in parca:
		n = await _a(T)
	for son: String in ["43O.1", "43O.2"]:
		if ("B" if son == "43O.1" else "C") in parca:
			# Bölüm yeniden kurulur, ordugâh ayakta kalır (yalnız deneme: 43o'nun ortası atlanır)
			if n and is_instance_valid(n):
				Emanet.tut(n)
				get_tree().current_scene = null
				n.queue_free()
				await _bek(0.3)
			load("res://tests/_cevre/yol_p3_43o.gd").son = son
			var m := await _baslat("chapter43o", "yol_p3_43o.gd")
			Emanet.birak()
			n = await _bc(T, m, son)
	_yaz("SONUÇ hata=%d" % hata)
	get_tree().quit()


func _a(T: GDScript) -> Node:
	var s: Dictionary = T.kimlik("24o>43o")
	var m := await _baslat("chapter24o", "yol_p3_24o.gd")
	var pl: Player = m.player
	_bak("A yol açık", Y.acik_mi() and Y.satir_var(m.scene_file_path, "24O.1"))
	await _cek("a_0_son_soz")
	m.bitir()
	await _bek(1.6)
	_bak("A serbest", not pl.frozen and get_tree().current_scene == m and m.hud._fade.color.a < 0.5, [Y.evre(), m.hud._objective.text])
	await _cek("a_1_serbest")
	_icerik("A")
	await _yollar(pl, [Vector3(-8.0, 0, -1.0)])
	await _cek("a_2_yolda")
	var d: Vector3 = s["durak"]["yer"]
	await _yuru(pl, d, 1.9, 25.0, func() -> bool: return pl.focus_id == Y.ODAK)
	sozler.clear()
	var n := await _gec(m, "a_43o")
	pl = n.player
	_bak("A uyandı", pl.global_position.distance_to(s["cikis"]["yer"]) < 0.6 and not pl.frozen, [pl.global_position, "donuk", pl.frozen, "hedef", n.hud._objective.text])
	await _cek("a_5_uyandi")
	_tek("43o", n)
	await _bek(6.0)
	await _cek("a_6_telsiz")
	await _yollar(pl, [Vector3(-7.0, 0, 1.0), Vector3(-3.0, 0, -8.0)])
	await _cek("a_7_telsiz_yolda")
	await _kadar(func() -> bool: return n.hud._objective.text != "", 60.0)
	_yaz("A hedef açıldı", n.hud._objective.text)
	await _bek(0.5)
	await _cek("a_8_hedef")
	await _yollar(pl, [Vector3(3.5, 0, -16.0), Vector3(3.0, 0, -30.0)])
	await _yuru(pl, s["varis"]["yer"], 0.4, 40.0, func() -> bool: return n.phase == "box")
	await _kadar(func() -> bool: return n.phase == "box", 20.0)
	_bak("A otağda sahne başladı", n.phase == "box", [n.phase, pl.global_position])
	await _bek(2.0)
	await _cek("a_9_otag")
	var tel := sozler.filter(func(x: Array) -> bool: return x[0].begins_with("D43O_")).slice(0, 6)
	_bak("A telsiz sırası", tel.map(func(x: Array) -> String: return x[0]) == ["D43O_N_01", "D43O_N_02", "D43O_T_01", "D43O_N_03", "D43O_T_02", "D43O_N_04"])
	for x: Array in tel:
		_yaz("   söz", x)
	return n


func _bc(T: GDScript, m: Node, son: String) -> Node:
	var on := "b" if son == "43O.1" else "c"
	var s: Dictionary = T.bul("chapter43o", son, "chapter25")
	var pl: Player = m.player
	_bak(on + " satır", not s.is_empty() and Y.satir_var(m.scene_file_path, son), s.get("id", ""))
	m.bitir()
	await _bek(1.6)
	_bak(on + " serbest", not pl.frozen and get_tree().current_scene == m, [Y.evre(), m.hud._objective.text])
	await _cek(on + "_1_serbest")
	_icerik(on)
	if son == "43O.1":
		await _yollar(pl, [Vector3(3.0, 0, -30.0), Vector3(-3.0, 0, -10.0), Vector3(-6.0, 0, 4.0), Vector3(-14.0, 0, 9.5)])
	else:
		await _yollar(pl, [Vector3(-24.5, 0, -12.0), Vector3(-24.5, 0, -1.0)])
	await _cek(on + "_2_yolda")
	var d: Vector3 = s["durak"]["yer"]
	await _yuru(pl, d, 1.6, 40.0, func() -> bool: return pl.focus_id == Y.ODAK)
	sozler.clear()
	var n := await _gec(m, on + "_25")
	pl = n.player
	_bak(on + " uyandı", pl.global_position.distance_to(s["cikis"]["yer"]) < 1.2 and not pl.frozen, [pl.global_position, "hedef", n.hud._objective.text])
	await _cek(on + "_5_uyandi")
	_tek("25", n)
	await _bek(1.0)
	await _yollar(pl, [Vector3(-13.0, 0, 7.0)])
	await _cek(on + "_6_yolda")
	await _yuru(pl, s["varis"]["yer"], 0.6, 40.0, func() -> bool: return Y.evre() == 0)
	_bak(on + " vardı", Y.evre() == 0, pl.global_position)
	var yer := pl.global_position
	await _bek(1.3)
	await _cek(on + "_7_varis")
	await _kadar(func() -> bool: return n.phase == "tray", 20.0)
	await _bek(1.0)
	_bak(on + " tepsi elde, yerinde", n.phase == "tray" and n.tray != null and yer.distance_to(pl.global_position) < 0.6, [n.phase, yer.distance_to(pl.global_position)])
	await _cek(on + "_8_tepsi")
	await _bek(4.0)
	for x: Array in sozler:
		_yaz("   söz", x)
	return n
