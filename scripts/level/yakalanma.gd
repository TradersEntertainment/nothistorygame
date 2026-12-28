extends RefCounted
## YAKALANMA (ortak parça): yakalanan oyuncu kararıp 40-120 m geriye ışınlanmaz. Yol kısaysa yakalayan onu kolundan tutup yürüterek
## geri götürür; uzunsa birkaç adım götürülür, kısa bir kararmadan sonra YOLUN BAŞINDA değil geçtiği son durakta (ya da yarı yolda) açılır.
## Kurulum (sahnede Player ve Hud yeter):
##   const Yakalanma := preload("res://scripts/level/yakalanma.gd")
##   await Yakalanma.geri(self, KAPI, {"tutan": nobetci, "duraklar": [KAPI, KOPRU, CESME], "soz": func() -> void: hud.bark(…)})
##   await Yakalanma.it(self, kapici.global_position, 2.5)      # eşikte: iki adım geri itilir, kararma yok
## Ayar: "kisa": 14.0 m (hedef bundan yakınsa bütün yol yürünür) · "duraklar": [yer, …] kapıdan içeri doğru sırayla; oyuncunun geçtiği
## sonuncusu seçilir, verilmezse iki yerin ortası · "tutan": yakalayan kişi (yanaşır, bileğinden tutar, önünde yürür) · "doner": true
## (tutan sonra yerine döner) · "soz": Callable, yakalandığı an · "gotur": 3.0 m (uzun yolda kararmadan önce yürünen) · "zemin":
## (x, z) -> y · "bak": açıldığında bakılan yer (yoksa geldiği yön) · "karar": 0.35 sn
## Döner: "yurudu" | "durak" (geri konduğu yer bölümün hesabında başlangıç sayılır). Oyuncunun donukluğu geldiği gibi bırakılır.
## Test botunda anında olur. Ceza, uyarı sayısı ve eşik bölümündür; burada yalnız geri götürme vardır.

const YerSor := preload("res://scripts/level/yer_sor.gd")
const DURAK_PAY := 2.0         # oyuncuya bundan yakın durak "geçilmiş" sayılmaz: yakalandığı yerde açılmasın
const UZAKTA := 1.6            # yürüyüş sonunda hedefe bundan uzaksa yol kapalıydı


static func geri(host: Node, hedef: Vector3, ayar := {}) -> String:
	var agac := host.get_tree()
	var player := agac.get_first_node_in_group("player") as Player
	var hud := agac.get_first_node_in_group("hud") as Hud
	if player == null or hud == null:
		return ""
	var soz: Callable = ayar.get("soz", Callable())
	if soz.is_valid():
		soz.call()
	var bas := player.global_position
	var uzun := _yatay(bas, hedef) > float(ayar.get("kisa", 14.0))
	var varis: Vector3 = durak(bas, hedef, ayar.get("duraklar", [])) if uzun else hedef
	var bak: Vector3 = ayar.get("bak", bas)
	if Stage.fast():
		_koy(host, player, varis, bak, ayar)
		return "durak" if uzun else "yurudu"
	var donuk := player.frozen
	player.frozen = true
	player.velocity = Vector3.ZERO
	var tutan: Node3D = ayar.get("tutan")
	var ev := tutan.global_position if is_instance_valid(tutan) else Vector3.INF
	if ev != Vector3.INF:
		await _tut(tutan, player, ayar)
	var ilk := hedef
	if uzun:      # birkaç adım götürülür: kararma yakalanan yerde değil, götürülürken olur
		ilk = bas + _duz(hedef - bas).normalized() * float(ayar.get("gotur", 3.0))
	var yol := {"suruyor": true}
	if ev != Vector3.INF and is_instance_valid(tutan):
		_yaninda(host, tutan, player, _duz(ilk - bas).normalized(), yol, ayar)
		await Stage.oyuncu_don(player, _goz(player, ilk), 0.45)      # önce tutan yürür, çekilen ardından: bakış da tek karede dönmez
		if not is_instance_valid(player):
			return ""
	await Stage.walk_player(player, ilk, 0.0, Vector3.INF, _yatay(bas, ilk) / Player.WALK + 1.5)
	yol["suruyor"] = false
	if not is_instance_valid(player) or not is_instance_valid(hud) or not host.is_inside_tree():
		return ""
	if uzun or _yatay(player.global_position, hedef) > UZAKTA:      # yolu kapalıysa da kararmadan yer değiştirmez
		var sn := float(ayar.get("karar", 0.35))
		await hud.fade_to(1.0, sn)
		_koy(host, player, varis, bak, ayar)
		if ev != Vector3.INF and is_instance_valid(tutan):
			tutan.global_position = ev
		await agac.create_timer(0.25, false).timeout
		await hud.fade_to(0.0, sn)
	else:
		await Stage.oyuncu_don(player, _goz(player, bak), 0.45)
		if ev != Vector3.INF and is_instance_valid(tutan) and ayar.get("doner", true):
			Stage.approach(tutan, ev, 0.0, 1.8, Vector3.ZERO, ayar.get("zemin", Callable()))
	if is_instance_valid(player):
		player.frozen = donuk
		player.odak_yenile()
	return "durak" if uzun else "yurudu"


## Eşikte durdurulan oyuncu iten kişiden uzağa birkaç adım geri çekilir, yüzü ona dönük kalır
static func it(host: Node, iten: Vector3, m := 2.5) -> void:
	var player := host.get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var yon := _duz(player.global_position - iten)
	if yon.length() < 0.05:
		yon = player.global_basis.z
	var varis := player.global_position + yon.normalized() * m
	if Stage.fast():
		player.global_position = Vector3(varis.x, player.global_position.y, varis.z)
		player.face(_goz(player, iten))
		return
	var donuk := player.frozen
	await Stage.walk_player(player, varis, 0.0, _goz(player, iten), m / Player.WALK + 0.8)
	if is_instance_valid(player):
		player.frozen = donuk


## Oyuncunun geçtiği son durak; hiçbiri yoksa yolun ortası
static func durak(p: Vector3, hedef: Vector3, duraklar: Array) -> Vector3:
	var en := hedef
	var oldu := false
	var toplam := _yatay(p, hedef)
	for d: Vector3 in duraklar:
		if _yatay(d, hedef) < toplam and _yatay(d, p) > DURAK_PAY and _yatay(d, hedef) >= _yatay(en, hedef):
			en = d
			oldu = true
	return en if oldu else (p + hedef) * 0.5


static func _tut(tutan: Node3D, player: Player, ayar: Dictionary) -> void:
	var ara := player.global_position.distance_to(tutan.global_position)
	if ara < 8.0:      # kimin tuttuğu görülsün: arkadan gelene dönülmeden yürütülünce oyuncu kendiliğinden yürüyor sanılıyordu
		Stage.oyuncu_don(player, tutan.global_position + Vector3(0, 1.45, 0), 0.3)
	if ara > 1.3 and ara < 8.0:
		await Stage.approach(tutan, player.global_position, 1.0, 3.2, Vector3.ZERO, ayar.get("zemin", Callable()))
	if not is_instance_valid(tutan) or not is_instance_valid(player) or tutan.global_position.distance_to(player.global_position) > 2.2:
		return
	Stage.face(tutan, player.global_position)
	await Stage.oyuncu_don(player, tutan.global_position + Vector3(0, 1.45, 0), 0.2)
	if not is_instance_valid(tutan) or not is_instance_valid(player):
		return
	if is_instance_valid(player.hand) and player.hand.is_visible_in_tree():
		Stage.grip_hold(tutan, player.hand, [Vector3(0, 0.035, 0.07)], 0.6, 0.0, {"eksen": Vector3.BACK, "r": 0.032})      # bileğinden (17'deki tutuş)
	else:
		Stage.reach(tutan, Stage.player_arm(player), 0.35)
	await player.get_tree().create_timer(0.6, false).timeout


## Tutan, yürüyen oyuncunun önünde, geldiği yanda gider: kimin götürdüğü yol boyu kadrajda, öbür yana geçerken oyuncunun içinden geçmez
static func _yaninda(host: Node, tutan: Node3D, player: Player, yon: Vector3, yol: Dictionary, ayar: Dictionary) -> void:
	var agac := host.get_tree()
	var yan := -0.65 if (tutan.global_position - player.global_position).dot(yon.cross(Vector3.UP)) < 0.0 else 0.65
	while yol["suruyor"] and is_instance_valid(tutan) and is_instance_valid(player) and host.is_inside_tree():
		if not agac.paused:
			var dt := host.get_process_delta_time()
			var hiz := _duz(player.velocity)
			var ileri := hiz.normalized() if hiz.length() > 0.5 else yon
			var d := _duz(player.global_position + ileri.cross(Vector3.UP) * yan + ileri - tutan.global_position)
			var q := tutan.global_position + d.normalized() * minf(d.length(), 4.5 * dt)
			q.y = YerSor.y(host as Node3D, ayar.get("zemin", Callable()), q, tutan.global_position.y) if host is Node3D else q.y
			tutan.global_position = q
			tutan.global_rotation.y = lerp_angle(tutan.global_rotation.y, atan2(ileri.x, ileri.z), minf(1.0, dt * 8.0))
		await agac.process_frame


static func _koy(host: Node, player: Player, yer: Vector3, bak: Vector3, ayar: Dictionary) -> void:
	var y := YerSor.y(host as Node3D, ayar.get("zemin", Callable()), yer, player.global_position.y) if host is Node3D else yer.y
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(yer.x, y + 0.05, yer.z)
	player.face(_goz(player, bak))


static func _goz(player: Player, p: Vector3) -> Vector3:
	return Vector3(p.x, player.global_position.y + 1.4, p.z)


static func _duz(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
