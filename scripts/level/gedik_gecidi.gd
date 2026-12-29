extends RefCounted
## Gedik dövüşlerinde (20 ve 26) rakip gerçekten gedikten içeri girer. Kullanım:
##   const Gecit := preload("res://scripts/level/gedik_gecidi.gd")
##   Gecit.ac(walls)                      # gülle barikatın ortasını yarar (iki yanı ayakta kalır)
##   Gecit.yol(sur, player, dalga, xler, bas_z)   # WaveRunner dalgasına giriş yeri, yol ve varış yazar
##   await Gecit.girsin(self, player, sur)        # "intro" içinde: ilk rakip yarıktan girene dek oyuncu serbest, gediğe bakar
##   Gecit.kapat(walls)                   # ekip yarığı doldurdu
##   await Gecit.iceri_bekle(self, player, hud, sur, walls, {"nobet": nobet, "erler": […]})   # sahne başlamadan: dışarıdaki
##       oyuncu çağrılır, dönmezse iki savunan kolundan içeri getirir; Gecit.iceri_getir aynısını çağırmadan yapar (dışarıda yenildi)
## Eskiden set boydan boya kapalıyken yol barikatın ucundan geçiyordu; orada gövde sığacak yer yoktu, rakipler ova
## yüzünde kalıp "dövüşüyor", oyuncu dakikalarca toprak sete bakıyordu.

const EN := 2.6
const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const GeriCagir := preload("res://scripts/level/geri_cagir.gd")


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


## Oyuncu gediğin dışında mı: moloz sırtının ötesinde ve sur yolunun altında (hendek, teras, ova, dayalı merdiven)
static func disarida(player: Player, sur) -> bool:
	if sur.eski_mi or not is_instance_valid(player):
		return false
	var p := player.global_position
	return p.z > sur.moloz_sirti().z - 0.2 and p.y < sur.dis_yol_y() - 1.0


## Oyuncu hendeğin dibinde mi
static func hendekte(player: Player, sur) -> bool:
	return not sur.eski_mi and player.global_position.y < sur.teras_y() - 2.0


## Dönüşün işareti: hendekteyse sur yakasına dayalı en yakın merdiven (HendekMerdiveni), değilse gedik
static func cikis_yeri(player: Player, sur) -> Vector3:
	if hendekte(player, sur):
		var en: Ladder = null
		for n in player.get_tree().get_nodes_in_group("ladder"):
			var l := n as Ladder
			if l and l.is_visible_in_tree() and l.global_position.y < sur.teras_y() - 2.0 and l.front_dir().z > 0.0 \
					and (en == null or l.global_position.distance_to(player.global_position) < en.global_position.distance_to(player.global_position)):
				en = l
		if en:
			return en.point_at(1.5)
	return sur.gedik() + Vector3(0, 1.6, 0)


## Yarıkta ya da sırtta kalan oyuncu yarığın ortasından içeri yürür (sahne içeride geçecek; kararma yerine)
static func iceri_yuru(player: Player, sur) -> void:
	if sur.eski_mi or Stage.fast() or player.global_position.z < sur.dis_sur_z0() - 0.5 or player.global_position.y > sur.dis_yol_y() - 1.0:
		return
	for q: Vector3 in gecis_yolu(sur, player.global_position, sur.on_rubble(Vector3(sur.gedik().x, 0.0, sur.dis_sur_z0() - 2.2))):
		await Stage.walk_player(player, q, 0.0, q + Vector3(0, 1.4, -4.0), 2.5)
		if not is_instance_valid(player):
			return


## Gedikten geçilir mi (barikat kapalı değil ya da ortası yarık)
static func gecilir(walls: Node3D) -> bool:
	var g = walls.get("gedik_onarim") if walls else null
	return g == null or int(g.get("asama_n")) < 3 or float(g.get("yarik")) > 0.0


## Gediğin dış yamacı: dışarıda yenilen savunanın bırakıldığı yer (azapların eriminin dışında, yarığın önünde)
static func dis_yamac(sur) -> Vector3:
	return sur.on_rubble(Vector3(sur.gedik().x, 0.0, sur.moloz_sirti().z + 1.5))


## İçerisi ile ova arasındaki yürüyüşün durakları (sonu q): yarığın ortası, moloz sırtı, yamacın dibi, hendekte dolgu
static func gecis_yolu(sur, p: Vector3, q: Vector3) -> Array:
	var gx: float = sur.gedik().x
	var z0: float = sur.dis_sur_z0()
	var disa := q.z > p.z
	var x := gx + (clampf(p.x - gx, -0.45, 0.45) if disa else 0.0)      # koşan ikisi yarıktan yan yana geçer
	var d: Array = [Vector3(x, 0, z0 - 2.0), Vector3(x, 0, z0 + 0.4), Vector3(x, 0, sur.moloz_sirti().z), Vector3(x, 0, sur.dis_sur_z1() + 2.4)]
	if maxf(p.z, q.z) > sur.hendek_z0() - 0.6:
		for g: Dictionary in sur.gecisler():
			if String(g["tur"]) == "dolgu":
				var yari := maxf(0.0, float(g["en"]) * 0.5 - 1.4)
				var dx := clampf(gx, float(g["x"]) - yari, float(g["x"]) + yari)
				d.append(Vector3(dx, 0, sur.hendek_z0() - 1.0))
				d.append(Vector3(dx, 0, sur.hendek_z1() + 1.0))
				break
	var az := minf(p.z, q.z)
	var cok := maxf(p.z, q.z)
	var out: Array = []
	for r: Vector3 in d:
		if r.z > az + 0.2 and r.z < cok - 0.2:
			out.append(sur.on_rubble(r) if r.z < sur.hendek_z0() - 1.5 else Vector3(r.x, sur.zemin_y(r.x, r.z), r.z))
	if not disa:
		out.reverse()
	out.append(q)
	return out


## GeriCagir'in gedikteki ayarı. a: "nobet" (SurNobeti; dövüşürken beklenir, askerler gelirken susar), "erler", "hazirla", "sn"
static func _cagri(sahne: Node3D, player: Player, hud, sur, a: Dictionary) -> Dictionary:
	var nobet: Node = a.get("nobet")
	return {"disarida": func() -> bool: return disarida(player, sur),
		"yer": func() -> Vector3: return cikis_yeri(player, sur), "ulasilmaz": func() -> bool: return hendekte(player, sur), "yazi": sahne.tr("UI_GEDIGE_DON"), "yazi_getir": sahne.tr("UI_GEDIGE_GETIR"), "sn": a.get("sn", 12.0),
		"erler": a.get("erler", []), "hazirla": a.get("hazirla", Callable()), "yol": func(p: Vector3, q: Vector3) -> Array: return gecis_yolu(sur, p, q),
		"varis": Vector3(sur.gedik().x, 0.0, sur.dis_sur_z0() - 2.2), "zemin": _bas.bind(sahne, sur),
		"mesgul": func() -> bool: return is_instance_valid(nobet) and nobet.get("hal") == "dovus",
		"al": func(on: bool) -> void:
			if is_instance_valid(nobet):
				nobet.set("enabled", not on),
		"son_care": func() -> void:
			await iceri_al(player, hud, sur, sur.gedik_onu())}


## Askerin bastığı yer: görünen katı; yoksa setin kendi hesabı
static func _bas(x: float, z: float, sahne: Node3D, sur) -> float:
	var y: float = sur.on_rubble(Vector3(x, 0.0, z)).y if z < sur.dis_sur_z1() + 4.0 else sur.zemin_y(x, z)
	var f := Unclip.floor_y(sahne, Vector3(x, y, z), 0.9, 1.6)
	return y if is_nan(f) else f


## Sahne başlamadan oyuncu içeride olsun: dışarıdaysa "Gediğe dön", "sn" içinde dönmezse iki savunan kolundan getirir; kararma yok.
## Barikat kapalıysa ekip ortasını açar, o geçince kapatır. İçerideyse hemen döner.
static func iceri_bekle(sahne: Node3D, player: Player, hud, sur, walls: Node3D, a := {}) -> void:
	if sur.eski_mi or Stage.fast():
		return
	while is_instance_valid(player) and player.has_meta("iceri_cekiliyor"):      # zaten getiriliyor
		await sahne.get_tree().process_frame
	var nobet: Node = a.get("nobet")
	if not is_instance_valid(player) or not (disarida(player, sur) or (is_instance_valid(nobet) and nobet.get("hal") == "dovus")):
		return
	var acti := ac(walls)
	player.set_meta("iceri_cekiliyor", true)      # sınır itmesi ve kısa kararma bu sürede susar (iceride_tut)
	await GeriCagir.bekle(sahne, _cagri(sahne, player, hud, sur, a))
	if is_instance_valid(player):
		player.remove_meta("iceri_cekiliyor")
	if acti:
		kapat(walls)


## Dışarıda yenilen oyuncu yamaçta yatıyor: iki savunan koşup kolundan içeri alır
static func iceri_getir(sahne: Node3D, player: Player, hud, sur, a := {}) -> void:
	if sur.eski_mi or Stage.fast() or not disarida(player, sur) or player.has_meta("iceri_cekiliyor"):
		return
	player.set_meta("iceri_cekiliyor", true)
	Stage.oyuncu_don(player, sur.gedik() + Vector3(0, 1.5, 0), 0.8)      # gelenleri görsün
	await GeriCagir.getir(sahne, _cagri(sahne, player, hud, sur, a))
	if is_instance_valid(player):
		player.remove_meta("iceri_cekiliyor")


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
