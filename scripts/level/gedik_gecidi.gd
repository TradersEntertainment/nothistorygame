extends RefCounted
## Gedik dövüşlerinde (20 ve 26) rakip gerçekten gedikten içeri girer. Kullanım:
##   const Gecit := preload("res://scripts/level/gedik_gecidi.gd")
##   Gecit.ac(walls)                      # gülle barikatın ortasını yarar (iki yanı ayakta kalır)
##   Gecit.yol(sur, player, dalga, xler, bas_z)   # WaveRunner dalgasına giriş yeri, yol ve varış yazar
##   await Gecit.girsin(self, player, sur)        # "intro" içinde: ilk rakip yarıktan girene dek oyuncu serbest, gediğe bakar
##   Gecit.kapat(walls)                   # ekip yarığı doldurdu
## Eskiden set boydan boya kapalıyken yol barikatın ucundan geçiyordu; orada gövde sığacak yer yoktu, rakipler ova
## yüzünde kalıp "dövüşüyor", oyuncu dakikalarca toprak sete bakıyordu.

const EN := 2.6
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")


## Hücum sürerken uzağa düşen gülle: taş gülle patlamaz; sura çarpınca taş kırığı ve toz, toprağa inince toprak savurur
## (havada, ovanın üstünde alev topları açılıyordu)
static func gulle_duser(walls: Node3D, sur, x0: float, x1: float, boy := 0.6) -> void:
	var x := randf_range(x0, x1)
	if randf() < 0.4 and absf(x - sur.gedik().x) > sur.gedik_en() * 0.5 + 1.0:
		var p := Vector3(x, lerpf(sur.teras_y(), sur.dis_yol_y(), randf_range(0.15, 0.75)), sur.dis_sur_z1() + 0.15)
		GulleIzi.tas(walls, p, boy)
		Audio.sfx_at("gulle_duvar", p, -10.0)
	else:
		var y := Vector3(x, sur.teras_y(), randf_range(sur.dis_sur_z1() + 2.5, maxf(sur.dis_sur_z1() + 3.0, sur.hendek_z0() - 0.6)))
		GulleIzi.toprak(walls, y, boy, false)
		Audio.sfx_at("gulle_yer", y, -4.0)


## Yarığı açar. Set kapalıysa (aşama 3-4) ortası devrilir; aşama 1-2'de geçit zaten açık. Açıldıysa true.
static func ac(walls: Node3D, en := EN) -> bool:
	var g = walls.get("gedik_onarim") if walls else null
	if g == null or int(g.get("asama_n")) < 3 or float(g.get("yarik")) > 0.0:
		return false
	g.set("yarik", en)
	g.call("asama", int(g.get("asama_n")))
	return true


## Onarım sayacını ve yarığın enini birlikte kurar (en 0: yarık kapanır). Barikat tek kez yeniden örülür.
static func kur(walls: Node3D, n: int, en := 0.0) -> void:
	var g = walls.get("gedik_onarim")
	if g == null:
		walls.call("set_repair", n)
		return
	var fark := absf(float(g.get("yarik")) - en) > 0.01
	var once := int(g.get("asama_n"))
	g.set("yarik", en)
	walls.call("set_repair", n)
	if fark and once == int(g.get("asama_n")) and once >= 3:
		g.call("asama", once)
		if walls.has_method("_kutudan_cikar"):
			walls.call("_kutudan_cikar")


static func acik(walls: Node3D) -> bool:
	var g = walls.get("gedik_onarim") if walls else null
	return g != null and float(g.get("yarik")) > 0.0


static func kapat(walls: Node3D) -> void:
	if not acik(walls):
		return
	var g = walls.get("gedik_onarim")
	g.set("yarik", 0.0)
	g.call("asama", int(g.get("asama_n")))
	if walls.has_method("_kutudan_cikar"):
		walls.call("_kutudan_cikar")


## Yarığın iç ağzı (peribolos yanı): rakibin sete takılmadan içeri bastığı yer
static func ic_agiz(sur) -> Vector3:
	return sur.on_rubble(sur.gedik() + Vector3(0, 0, sur.dis_sur_z0() - 2.6 - sur.gedik().z))


## Dalganın giriş yeri, yolu ve varış yeri. xler: başlangıç x'leri (sırayla dağıtılır), bas_z: başlangıcın z'si (sayı ya da xler
## boyunda dizi)
static func yol(sur, player: Player, w: Dictionary, xler: Array, bas_z) -> void:
	var gx: float = sur.gedik().x
	var z0: float = sur.dis_sur_z0()
	var etek_z: float = sur.hendek_z0() - 2.6
	var bas: Array = []
	var via: Array = []
	for i in xler.size():
		var x: float = xler[i]
		var bz: float = bas_z[i] if bas_z is Array else bas_z
		var yan := signf(x) if x != 0.0 else 1.0
		bas.append(Vector3(gx + x, sur.zemin_y(gx + x, bz), bz))
		var ara: Array = []
		if bz > etek_z + 0.5:
			ara.append(Vector3(gx + x * 0.8, sur.zemin_y(gx + x * 0.8, etek_z), etek_z))
		ara.append(sur.on_rubble(Vector3(gx + x * 0.4, 0.0, sur.moloz_sirti().z)))
		ara.append(sur.on_rubble(Vector3(gx + yan * 0.45, 0.0, z0 + 0.4)))
		ara.append(sur.on_rubble(Vector3(gx + yan * 0.4, 0.0, z0 - 2.5)))
		via.append(ara)
	w["from"] = bas
	w["via"] = via
	# Varış: oyuncunun yarıktan yana 2,8 m ötesi; oyuncu yarığın ağzındaysa yarığın içi
	var ic := ic_agiz(sur)
	var p := player.global_position
	var to := ic - p
	to.y = 0.0
	var n := 0
	for sp: Dictionary in w["specs"]:
		var s := -0.8 if n % 2 == 0 else 0.8
		if to.length() > 3.4:
			var d := to.normalized()
			sp["pos"] = sur.on_rubble(p + d * 2.8 + d.cross(Vector3.UP) * s)
		else:
			sp["pos"] = sur.on_rubble(Vector3(gx + s * 0.6, 0.0, z0 - 1.4))
		n += 1


## Savunan oyuncu gedikten ovaya çıkamaz (26 oyuncu koşusu: dövüşürken yarıktan dışarı çıkıp surun dış dibinde kaldı, komutanın
## vurulduğu sahneyi dışarıdan izledi). Sırtta yüklenen kalabalık onu geri iter; surdan ovaya düşen kısa bir kararmayla
## gediğin içine çekilir. Her karede çağrılır.
static func iceride_tut(player: Player, hud, sur, delta: float) -> void:
	if sur.eski_mi or not is_instance_valid(player) or player.has_meta("iceri_cekiliyor"):
		return
	var p := player.global_position
	var sinir: float = sur.moloz_sirti().z - 0.4
	if p.z < sinir or p.y > sur.dis_yol_y() - 1.0:
		return
	if absf(p.x - sur.gedik().x) < sur.gedik_en() * 0.5 + 0.5 and p.z < sinir + 2.6:
		player.velocity.z = minf(player.velocity.z, 0.0)
		p.z = move_toward(p.z, sinir, (1.2 + (p.z - sinir) * 5.0) * delta)
		p.y = maxf(p.y, sur.on_rubble(p).y + 0.02)
		player.global_position = p
		return
	if player.frozen or not player.is_on_floor():
		return
	player.set_meta("iceri_cekiliyor", true)
	await iceri_al(player, hud, sur, sur.gedik_onu())
	if is_instance_valid(player):
		player.frozen = false
		player.remove_meta("iceri_cekiliyor")


## Kısa kararmayla surun içindeki yere alınır, gediğe döner (dondurulmuş döner; açmak çağıranın işi)
static func iceri_al(player: Player, hud, sur, yer: Vector3) -> void:
	player.frozen = true
	await hud.fade_to(1.0, 0.3)
	if not is_instance_valid(player):
		return
	player.velocity = Vector3.ZERO
	player.global_position = Person.clear_spot(player.get_tree(), sur.on_rubble(yer), null, 0.8) + Vector3(0, 0.05, 0)
	player.face(sur.gedik() + Vector3(0, 1.4, 0))
	await hud.fade_to(0.0, 0.35)


## Dalganın ilk rakibi yarıktan girene (ya da oyuncunun 4,5 m yakınına gelene) dek bekler; oyuncu serbesttir, başta gediğe
## döner. Rakip can çubuğu ve kilit ancak bundan sonra gelir. Yarıkla oyuncunun arasında duran dost yana yürür (dövüşün
## başını sırtı kapatıyordu); kalsin: yerinden oynatılmayacak kişiler.
static func girsin(scene: Node3D, player: Player, sur, sn := 9.0, kalsin: Array = []) -> void:
	player.face(sur.moloz_sirti() + Vector3(0, 1.4, 0))
	if not GameState.autotest:
		var hedef := Node3D.new()
		scene.add_child(hedef)
		hedef.global_position = sur.gedik() + Vector3(0, 1.4, 0)
		var dusman: Array = scene.get_tree().get_nodes_in_group("duellolar").filter(func(n: Node) -> bool: return n is Duelist and (n as Duelist).team != 0)
		Unclip.clear_line(scene, player.camera.global_position, [hedef], kalsin + [player] + dusman, 0.8)
		hedef.queue_free()
	var esik: float = sur.dis_sur_z0() - 1.6
	var t := 0.0
	while t < sn:
		await scene.get_tree().process_frame
		if not is_instance_valid(scene) or not scene.is_inside_tree() or not is_instance_valid(player):
			return
		if scene.get_tree().paused:
			continue
		t += scene.get_process_delta_time()
		for n in scene.get_tree().get_nodes_in_group("duellolar"):
			var d := n as Duelist
			if d == null or d.team == 0 or not d.alive() or not d.visible:
				continue
			if d.global_position.z < esik or d.global_position.distance_to(player.global_position) < 4.5:
				return
