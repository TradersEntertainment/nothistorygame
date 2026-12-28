extends Node
## P1 · gerçek 24o → 43o yolu, oyuncunun gözünden. Koşu (oyun kuyruğu):
##   SURE=700 ET=yol_p1 bash C:/oyun/arac/kapak_once.sh 10l --bekle=1 --kodbekle=9999 \
##     --kod="pl.get_tree().root.add_child(load('res://tests/_cevre/yol_p1_gercek.gd').new())"
## Kareler C:/oyun/kare/ajan/p1/. Sonuç satırları "YG …"
## Tablodaki 24o>43o satırıyla (varsa) koşar; benim = true: aşağıdaki deneme satırıyla ("kart": "varis", son yol yürünür)
const DIZ := "C:/oyun/kare/ajan/p1/"
var benim := false
var on := "t"
var satir := {"id": "24o>43o", "m": "chapter24o", "sonuc": [], "n": "chapter43o", "bitis": [25, 5, 9.0],
	"durak": {"tur": "ates", "yer": Vector3(-4.0, 0, 9.0), "yon": 0.0, "r": 2.6}, "emanet": "",
	"cikis": {"yer": Vector3(-4.0, 0, 6.2), "yon": 0.0}, "varis": {"yer": Vector3(0.6, 0, -27.0), "r": 3.0, "kart": "varis"},
	"icerik": [], "yazi_m": "UI_YOL_REST", "yazi_n": "UI_OBJ43O_OTAG"}
var Y: GDScript
var t0 := 0
var n_kare := 0
var en_uzun := 0.0
var son_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kos.call_deferred()


func _yaz(s: String, a: Variant = "") -> void:
	print("YG %6.1f  %s %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s, a])


func _process(_d: float) -> void:
	var n := Time.get_ticks_msec()
	if son_ms > 0:
		en_uzun = maxf(en_uzun, n - son_ms)
	son_ms = n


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
	get_viewport().get_texture().get_image().save_jpg(DIZ + on + ad.trim_prefix("p1") + ".jpg", 0.9)
	n_kare += 1


## Gerçek tuşla yürür: başını hedefe çevirir, W basılı; varınca ya da süre dolunca bırakır
func _yuru(pl: Player, hedef: Vector3, yakin: float, en: float, bitti := Callable()) -> bool:
	var t := Time.get_ticks_msec()
	Input.action_press("move_forward")
	var ok := false
	var son := pl.global_position
	var takil := 0
	var oyun := 0.0      # süre oyun saatiyle: makine yavaşken fizik geri kalıyor, 60 duvar saniyesinde 14 m yürünüyordu
	while is_instance_valid(pl) and pl.is_inside_tree() and oyun < en and Time.get_ticks_msec() - t < en * 5000.0:
		oyun += get_physics_process_delta_time()
		var d := hedef - pl.global_position
		d.y = 0
		if d.length() < yakin or (bitti.is_valid() and bitti.call()):
			ok = true
			break
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z) + (0.9 if takil > 0 else 0.0), 0.2)
		pl.camera.rotation.x = lerpf(pl.camera.rotation.x, 0.0, 0.1)
		await get_tree().physics_frame
		takil = maxi(0, takil - 1)
		if Engine.get_physics_frames() % 40 == 0:
			if pl.global_position.distance_to(son) < 0.3:
				takil = 45
			son = pl.global_position
	Input.action_release("move_forward")
	return ok


func _kos() -> void:
	DirAccess.make_dir_recursive_absolute(DIZ)
	t0 = Time.get_ticks_msec()
	Y = GameState.yol_gd()
	var T: GDScript = load("res://scripts/acikdunya/yol_tablo.gd")
	_yaz("tablo", T.satirlar().map(func(s: Dictionary) -> String: return s["id"]))
	if benim or T.kimlik("24o>43o").is_empty():
		T.deneme([satir])
		on = "p1"
	else:
		satir = T.kimlik("24o>43o").duplicate(true)
	_yaz("satır", satir)
	GameState.flags["siege_side"] = "O"
	GameState.settings["playtest"] = false
	var eski: Array = get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter"))
	for e: Node in eski:
		e.queue_free()
	await _bek(0.3)
	var m: Node = (load("res://scenes/chapter24o.tscn") as PackedScene).instantiate()
	m.set_script(load("res://tests/_cevre/yol_p1_24o.gd"))
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	await _bek(5.0)
	_yaz("24o kuruldu, yol açık mı", [Y.acik_mi(), Y.satir_var(m.scene_file_path, "24O.1")])
	await _cek("p1_0_son_soz")
	m.bitir()
	await _bek(1.4)
	_yaz("bitti: evre, ekran, serbest", [Y.evre(), m.hud._fade.color.a, not m.player.frozen, get_tree().current_scene == m])
	await _cek("p1_1_serbest")
	var pl: Player = m.player
	var d: Vector3 = satir["durak"]["yer"]
	_yaz("durağa yürüyor", [pl.global_position, d])
	var ok := false
	if on == "t":      # mutfaktan pazarın yanındaki ateşe: tezgâhın çevresinden
		ok = await _yuru(pl, Vector3(-6.0, 0, 1.5), 1.0, 25.0)
		ok = await _yuru(pl, Vector3(4.0, 0, 1.0), 1.0, 25.0)
	ok = await _yuru(pl, d, 6.0, 40.0)
	await _cek("p1_2_yolda")
	en_uzun = 0.0
	ok = await _yuru(pl, d, 2.2, 25.0, func() -> bool: return pl.focus_id == Y.ODAK)
	await _bek(0.5)
	_yaz("durakta: vardı, odak, istem", [ok, pl.focus_id, m.hud.prompt_text(), pl.global_position])
	await _cek("p1_3_durak")
	if pl.focus_id != Y.ODAK:
		Y.gec()
		await _bek(0.8)
		_yaz("yürüyerek olmadı; yolu geç ile", [pl.focus_id])
	pl.interacted.emit(pl.focus_id)
	await _bek(1.0)
	await _cek("p1_4_ortu_iner")
	var t1 := Time.get_ticks_msec()
	await _bek(2.2)
	await _cek("p1_4b_oturur")
	var hemen: bool = satir["varis"]["kart"] == "cikis"
	ok = await _kadar(func() -> bool:
		var sc := get_tree().current_scene
		return Y.evre() == 3 or (hemen and sc != null and sc != m and sc.is_node_ready() and Y.evre() == 0), 200.0)
	var n := get_tree().current_scene
	_yaz("43o kuruldu, N_YOLU", [ok, n.name if n else "?", Time.get_ticks_msec() - t1])
	if not ok:
		get_tree().quit()
		return
	await _kadar(func() -> bool: return load("res://scripts/acikdunya/ortulu_gecis.gd").suren() == null, 40.0)
	await _bek(0.3)
	pl = n.player
	_yaz("uyandı", [pl.global_position, "donuk", pl.frozen, "N adımı", n.is_processing(), "ekran", n.hud._fade.color.a, "hedef", n.hud._objective.text])
	await _cek("p1_5_uyandi")
	if hemen:
		for i in 4:
			await _bek(2.0)
			_yaz("çıkışta kart: evre, konum, donuk, ekran, söz, hedef", [Y.evre(), pl.global_position, pl.frozen, n.hud._fade.color.a, n.hud.chain_busy(), n.hud._objective.text])
			await _cek("p1_6%s_cikis" % "abcd"[i])
		# Bölümün kendi yürüyüşü: telsiz sürerken otağa yürür; son sözde hedef açılmalı, varınca sahne başlamalı
		var yv: Vector3 = satir["varis"]["yer"]
		for ara: Vector3 in [Vector3(-6.0, 0, 1.0), Vector3(4.5, 0, 0.0), Vector3(5.0, 0, -9.0), Vector3(4.0, 0, -17.0), yv]:
			await _yuru(pl, ara, 1.4, 25.0, func() -> bool: return pl.frozen)
		_yaz("otağa vardı: konum, söz, hedef", [pl.global_position, n.hud.chain_busy(), n.hud._objective.text])
		await _kadar(func() -> bool: return pl.frozen, 40.0)
		_yaz("bölümün sahnesi başladı", [pl.frozen, n.phase])
		await _bek(1.5)
		await _cek("p1_7_otag")
		_yaz("bitti kare=%d" % n_kare)
		get_tree().quit()
		return
	en_uzun = 0.0
	var v: Vector3 = satir["varis"]["yer"]
	for ara: Vector3 in [Vector3(4.5, 0, 2.0), Vector3(5.0, 0, -9.0), Vector3(4.0, 0, -17.0)]:      # bayrak direği ve silah çatkılarının yanından
		ok = await _yuru(pl, ara, 1.2, 30.0)
	await _cek("p1_6_son_yol")
	ok = await _yuru(pl, v, 0.5, 40.0, func() -> bool: return Y.evre() == 0)
	_yaz("vardı", [ok, Y.evre(), pl.global_position, "en uzun kare ms", en_uzun])
	if Y.evre() != 0:
		Y.gec()
		await _kadar(func() -> bool: return Y.evre() == 0, 4.0)
		_yaz("yürüyerek olmadı; yolu geç ile", [Y.evre()])
	var gel := pl.global_position
	await _bek(1.1)
	await _cek("p1_7_varis_baslik")
	await _bek(2.2)
	_yaz("bölüm sürüyor: söz, donuk, yer farkı", [n.hud.line_open, pl.frozen, gel.distance_to(pl.global_position)])
	await _cek("p1_8_bolum_surer")
	await _bek(4.0)
	await _cek("p1_9_sonra")
	_yaz("bitti kare=%d" % n_kare)
	get_tree().quit()
