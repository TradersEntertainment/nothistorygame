extends Node
## OYUNCUNUN YOLU: gerçek tuşlarla adım adım yürüt, yüzdür, tırmandır, indir; oyuncunun gözünden kare al. Sahibinin yaptığı yolu yeniden oynamak için.
##   kapak_once.sh 30o --bekle=8 --adet=0 --kodbekle=400 --kod=<senaryo.gd>      # senaryo: kos(ch, pl) içinde
##       var y = load("res://tests/_cevre/yol_oyna.gd").new(); y.dizin = "C:/oyun/kare/…"; y.oyna(ch, pl, [["git", "ova", Vector3(-44, 0, 40)], …])
## Adımlar (ilk iki öğe hep: iş, kare adı):
##   ["git", ad, Vector3 hedef, süre?]     hedefe döner, W basılı (suda da aynı); 1,3 m kalınca biter
##   ["kos", …]                            aynısı, Shift'le
##   ["dal", ad, Vector3 hedef, süre]      Ctrl basılı hedefe yüzer (duvarın altından geçme denemesi); nereye vardığını yazar
##   ["tirman", ad, süre?]                 W basılı, merdivenden inene dek
##   ["in", ad, süre?]                     tepede E, sonra W; dibe varana dek
##   ["bak", ad, Vector3 nokta]            kare alır · ["seri", ad, n, ara]  n kare, ara sn
## Yolda dövüş çıkarsa (SurNobeti) kendi tuşlarıyla dövüşür: kılıcı yakındakine çevirir, kalkan darbede siper alır, açıkta vurur; kareler
## ["dovus"] adıyla dovus_ara sn'de bir. olmez: oyuncunun canı en az 1 kalır (yolun gerisi de görülsün)
## Çıktı: YOLOYNA <ad> yer= sonuc= sn= · suda: en derin ayak ve başın su altında kaldığı süre · YOLOYNA DOVUS kisi= sn= can=
var dizin := "C:/oyun/kare/kapak/yol"
var ara := 1.0
var dovus_ara := 0.5
var olmez := true
var dovusler := 0
var _pl: Player
var _t0 := 0
var _n := 0
var _ad := ""
var _dur := false
var _dip := INF
var _alt_sn := 0.0


func oyna(ch: Node, pl: Player, adimlar: Array) -> void:
	_pl = pl
	ch.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute(dizin)
	_film()
	for a: Array in adimlar:
		if String(a[1]) in atla:
			continue
		_ad = String(a[1])
		_t0 = Time.get_ticks_msec()
		var s := ""
		_dip = INF
		_alt_sn = 0.0
		match String(a[0]):
			"git", "kos", "dal":
				s = await _git(a[2], float(a[3]) if a.size() > 3 else 40.0, String(a[0]))
			"tirman":
				s = await _tirman(float(a[2]) if a.size() > 2 else 25.0)
			"in":
				s = await _in(float(a[2]) if a.size() > 2 else 25.0)
			"bak":
				await _don(a[2], 0.5)
				await _bekle(0.4)
				await kare(_ad)
			"seri":
				for i in int(a[2]):
					await kare("%s_%02d" % [_ad, i])
					await _bekle(float(a[3]))
		_birak()
		if _alt_sn > 0.0:
			s += " dip=%.2f basi_suda=%.1fsn" % [_dip, _alt_sn]
		await kare(_ad + "_son")
		print("YOLOYNA %s yer=%s sonuc=%s sn=%.1f istem=%s" % [_ad, pl.global_position.snapped(Vector3.ONE * 0.1), s, (Time.get_ticks_msec() - _t0) * 0.001, (get_tree().get_first_node_in_group("hud") as Hud).prompt_text()])
	_dur = true
	print("YOLOYNA bitti")


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _birak() -> void:
	for t in ["move_forward", "sprint", "dive", "crouch", "move_back", "sword_block", "move_left", "move_right"]:
		if InputMap.has_action(t):
			Input.action_release(t)


func _don(q: Vector3, sn := 0.0) -> void:
	var g := _pl.camera.global_position
	var a := atan2(-(q.x - g.x), -(q.z - g.z))
	var e := clampf(atan2(q.y - g.y, Vector2(q.x - g.x, q.z - g.z).length()), -1.2, 1.2)
	var k := 1.0 if sn <= 0.0 else 0.0
	while true:
		k = minf(1.0, k + get_process_delta_time() / maxf(sn, 0.01))
		_pl.rotation.y = lerp_angle(_pl.rotation.y, a, k)
		_pl.camera.rotation.x = lerp_angle(_pl.camera.rotation.x, e, k)
		if k >= 1.0:
			return
		await get_tree().process_frame


func _git(q: Vector3, sure: float, tur: String) -> String:
	var t := 0.0
	var takil := 0.0
	var yan := 0
	var son := _pl.global_position
	while t < sure:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		if _duel() != null:
			var yer0 := _pl.global_position
			await _dovus()
			if tur != "donus" and _pl.global_position.distance_to(yer0) > 2.0:      # dövüş yoldan saptırdı: başladığı yere dönüp sürdürür
				if yer0.y - _pl.global_position.y > 4.0:      # merdivende gerilerken aşağı indi: yeniden çıkar
					for q2: Vector3 in yukari:
						await _git(q2, 14.0, "donus")
				await _git(yer0, 9.0, "donus")
			continue
		t += dt
		var su := _su()
		if su and su.get("yuzuyor"):
			_dip = minf(_dip, _pl.global_position.y)
			_alt_sn += dt if _pl.camera.global_position.y < float(su.get("kot")) else 0.0
		var to := q - _pl.global_position
		if Vector2(to.x, to.z).length() < 1.3:
			return "vardi"
		_pl.rotation.y = lerp_angle(_pl.rotation.y, atan2(-to.x, -to.z), 0.12)
		_pl.camera.rotation.x = lerp_angle(_pl.camera.rotation.x, -0.06 if tur != "dal" else -0.25, 0.05)
		if _pl.frozen or _pl.is_down:
			_birak()
			continue
		Input.action_press("move_forward")
		if tur == "kos":
			Input.action_press("sprint")
		if tur == "dal":
			if fmod(t, 2.2) < dt * 1.5:
				Input.action_press("dive")
			else:
				Input.action_release("dive")
		takil = takil + dt if _pl.global_position.distance_to(son) < 0.012 else maxf(0.0, takil - dt)
		son = _pl.global_position
		if takil > 1.6 and tur != "dal":      # duvar köşesine dayandı: oyuncu gibi yana açılıp dolanır, dört denemede olmazsa takıldı
			yan += 1
			if yan > 4:
				return "takildi"
			takil = 0.0
			Input.action_release("move_forward")
			var tus := "move_right" if yan % 2 == 1 else "move_left"
			Input.action_press(tus)
			for i in 40 * (1 + yan / 3):
				await get_tree().physics_frame
				if _duel() != null:
					break
			Input.action_release(tus)
			son = _pl.global_position
	return "sure"


func _su() -> Node:
	for n: Node in get_tree().root.find_children("*", "Node", true, false) if _su_n == null else []:
		if n.get_script() and (n.get_script() as Script).resource_path == "res://scripts/player/su.gd":
			_su_n = n
			break
	return _su_n

var _su_n: Node
var atla: Array = []        # oynanmayacak adımların adları
var yukari: Array = []      # aşağıda kalınca yukarı çıkan yolun noktaları (senaryo verir)


func _duel() -> Duel:
	for c in get_tree().get_first_node_in_group("hud").get_children():
		if c is Duel and (c as Duel).active:
			return c
	return null


## Oyuncunun tuşlarıyla dövüş: bakışı yakındakine döner; darbe gelirken siper (yönü rakibin yönüne), değilse vurur
func _dovus() -> void:
	_birak()
	dovusler += 1
	var d := _duel()
	d.god = d.god or olmez
	var n0 := d.alive_enemies().size()
	var t := 0.0
	var son := 0.0
	var eski := [_ad, ara]
	_ad = "%s_dovus%d" % [_ad, dovusler]
	ara = dovus_ara
	while is_instance_valid(d) and d.active and t < 120.0:
		await get_tree().physics_frame
		if not is_instance_valid(d):
			break
		var dt := get_physics_process_delta_time()
		t += dt
		var e: Duelist = null
		var gelen: Duelist = null
		for r: Duelist in d.alive_enemies():
			if e == null or r.global_position.distance_to(_pl.global_position) < e.global_position.distance_to(_pl.global_position):
				e = r
			if r.state == Duelist.St.WINDUP and r.target == _pl and r.time_to_impact() < 0.4:
				gelen = r
		if e == null:
			continue
		var h := (gelen if gelen else e).global_position - _pl.global_position
		_pl.rotation.y = lerp_angle(_pl.rotation.y, atan2(-h.x, -h.z), 0.16)
		_pl.camera.rotation.x = lerp_angle(_pl.camera.rotation.x, -0.08, 0.08)
		for k in ["move_left", "move_right", "move_forward"]:
			Input.action_release(k)
		if gelen:
			Input.action_press("sword_block")
			if gelen.dir == Duelist.DIR_LEFT:
				Input.action_press("move_left")
			elif gelen.dir == Duelist.DIR_RIGHT:
				Input.action_press("move_right")
			continue
		Input.action_release("sword_block")
		if h.length() > 2.2:
			Input.action_press("move_forward")
		elif t - son > 0.8:
			son = t
			d.attack([Duelist.DIR_LEFT, Duelist.DIR_RIGHT, Duelist.DIR_TOP][int(t * 1.3) % 3])
	_birak()
	print("YOLOYNA DOVUS %d kisi=%d sn=%.1f can=%s yer=%s" % [dovusler, n0, t, str(_pl.get("hp")), _pl.global_position.snapped(Vector3.ONE * 0.1)])
	await _bekle(1.2)
	_ad = eski[0]
	ara = eski[1]


func _tirman(sure: float) -> String:
	var t := 0.0
	var tuttu := false
	while t < sure:
		await get_tree().physics_frame
		if _duel() != null:
			await _dovus()
			continue
		t += get_physics_process_delta_time()
		Input.action_press("move_forward")
		if _pl.ladder != null:
			tuttu = true
		elif tuttu:
			return "cikti"
	return "sure (tuttu=%s)" % tuttu


func _in(sure: float) -> String:
	await _bekle(0.6)
	await kare(_ad + "_istem")
	var ok := false
	for i in 40:      # söz sürerken E sözü geçer: bitince yeniden dener
		ok = _pl.merdiven_inis()
		if ok:
			break
		await _bekle(0.5)
	if not ok:
		var h := get_tree().get_first_node_in_group("hud") as Hud
		var l: Ladder = null
		for n in get_tree().get_nodes_in_group("ladder"):
			if l == null or (n as Ladder).top_exit().distance_to(_pl.global_position) < l.top_exit().distance_to(_pl.global_position):
				l = n
		return "TUTUNAMADI soz=%s zincir=%s yer=%s float=%s en=%s inilir=%s uzak=%.2f" % [h.line_open, h.chain_busy(), _pl.is_on_floor(), _pl.floating, l.top_exit(), l.inilir, l.top_exit().distance_to(_pl.global_position)]
	var t := 0.0
	while t < sure:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		Input.action_press("move_forward")
		if _pl.ladder == null and t > 0.5:
			return "indi"
	return "sure"


func _film() -> void:
	while not _dur:
		await _bekle(ara)
		if not _dur:
			await kare("%s_%03d" % [_ad, _n])


func kare(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%03d_%s.jpg" % [dizin, _n, ad], 0.88)
	_n += 1
