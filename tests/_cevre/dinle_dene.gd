extends Node3D
## Dinleyenler ve dönüş (scripts/npc/dinle.gd, donus.gd) + sözler arası ara ve son söz payı: görüntüsüz ölçüm.
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/dinle_dene.tscn
const L := [["SPK_VLAD", "D17E_V_POL"], ["SPK_SEHZADE", "D17E_M_POL"], ["SPK_VLAD", "D17E_V_POL_2"], ["SPK_TOLGA", "D17E_T_POL_3"], ["SPK_VLAD", "D17E_V_POL_3"]]
const Dinle := preload("res://scripts/npc/dinle.gd")
const MODEL := {"arkasi_donuk": "biz_erkek", "yarim": "nihat2", "isci": "biz_erkek"}      # modelsiz kişi eski yoldan döner
var player: Player
var hud: Hud
var k := {}
var iz := {}            # ad → [[kare, kök, görünen gövde, baş (dünya), konuşana açı, look_target adı]]
var konusan := ""
var kare := 0
var durdu := -1.0
var saat := 0.0
var sesli := false
var aralar: Array = []


func _kisi(ad: String, spk: String, p: Vector3, yaw: float, n: Node3D) -> void:
	n.position = p
	n.rotation.y = yaw
	if spk != "":
		n.set_meta("spk", spk)
	n.set_meta("no_chat", true)
	if MODEL.has(ad):
		n.set_meta("gderi_model", MODEL[ad])
	add_child(n)
	k[ad] = n
	iz[ad] = []


func _ready() -> void:
	print("DENE hazir ", Time.get_ticks_msec())
	Engine.max_fps = 60
	GameState.autotest = false
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	z.add_child(cs)
	add_child(z)
	player = Player.new()
	add_child(player)
	player.position = Vector3(0, 0, 2.6)
	player.frozen = true
	hud = Hud.new()
	add_child(hud)
	_kisi("vlad", "SPK_VLAD", Vector3(0, 0, 0), 0.0, Person.new({"face": "vlad", "coat": Color("3a2030")}))
	_kisi("mehmed", "SPK_SEHZADE", Vector3(1.7, 0, 0.1), -0.6, Person.new({"coat": Color("203a60")}))
	k["mehmed"].look_target = player      # bölümün olağan bakışı
	_kisi("arkasi_donuk", "", Vector3(-1.6, 0, 1.0), -2.2, Person.new({"coat": Color("7a4a2a"), "hat": "turban"}))
	_kisi("asker", "", Vector3(-2.4, 0, 2.2), 2.9, Soldier.new())
	_kisi("yarim", "", Vector3(1.9, 0, 2.0), -2.6, Person.new({"coat": Color("3c5a34"), "hat": "turban"}))
	_kisi("isci", "", Vector3(3.0, 0, 1.4), 0.4, Person.new({"coat": Color("8a6a4a"), "hat": "turban"}))
	k["isci"].set_activity("hammer")
	_kisi("nobetci", "", Vector3(-3.0, 0, 0.3), 1.0, Soldier.new())
	k["nobetci"].set_meta("garrison", true)
	hud.set_fade(0.0)      # yeni Hud kapkara açılır
	await get_tree().create_timer(2.5).timeout
	print("DENE model_kol ", k.keys().map(func(a: String) -> String: return "%s=%s" % [a, k[a].rig.model_kol]))
	for i in L.size():
		konusan = L[i][0]
		iz_bas(L[i][1])
		await hud.say(L[i][0], L[i][1])
		ozet(L[i])
	var t0 := saat
	hud.fade_to(1.0, 0.4)      # await'siz çağrı: sıra bozulmaz, kararma payla başlar
	while hud._fade.color.a < 0.01 and saat - t0 < 2.0:
		await get_tree().process_frame
	print("DENE son soz -> kararma basladi %.2f sn (hedef 0,35)" % (saat - t0))
	await get_tree().create_timer(3.2).timeout
	print("DENE birakildi: ", k.keys().map(func(a: String) -> String: return "%s=%s" % [a, _ad(k[a].look_target)]))
	print("DENE aralar ", aralar)
	print("DENE bitti")
	get_tree().quit()


func _ad(n: Variant) -> String:
	if n == null:
		return "-"
	if n == player:
		return "oyuncu"
	var f = k.find_key(n)
	return str(f) if f != null else "?"


var basladi := {}
var _once := {}

func iz_bas(_a: String) -> void:
	basladi.clear()
	for a: String in iz:
		iz[a] = []
	kare = 0


func _yaw(n: Node3D) -> float:
	var v := n.global_basis.z
	return atan2(v.x, v.z)


func _process(d: float) -> void:
	if hud == null or konusan == "":
		return
	saat += d
	kare += 1
	var c: bool = hud._voice.playing
	if sesli and not c:
		durdu = saat
	if c and not sesli and durdu >= 0.0:
		aralar.append(snappedf(saat - durdu, 0.01))
	sesli = c
	var h: Node3D = hud.simdiki.get("kisi") if hud.simdiki.get("kisi") != null else player
	if hud._dinle != null and hud.line_open:      # Dinle'nin kişiyi yeni hedefe çevirdiği kare (iki kişi aynı karede dönmemeli)
		for q: Variant in hud._dinle._k:
			var e: Dictionary = hud._dinle._k[q]
			if not basladi.has(q) and e["hedef"] == e["yeni"] and not e["gider"] and _once.get(q) != e["hedef"]:
				basladi[q] = kare
				_once[q] = e["hedef"]
	for a: String in k:
		var n: Node3D = k[a]
		var hedef: Vector3 = h.global_position - n.global_position
		if n == h:
			hedef = (hud._son_muhatap.global_position if hud._son_muhatap else player.global_position) - n.global_position
		var yy := LivePortrait.yuz_yonu(n)
		var bas := atan2(yy.x, yy.z) if yy != Vector3.ZERO else _yaw(n.rig.head)      # görünen modelin yüzü
		iz[a].append([kare, rad_to_deg(_yaw(n)), rad_to_deg(_yaw(n.rig.body)), rad_to_deg(bas),
			absf(rad_to_deg(wrapf(bas - atan2(hedef.x, hedef.z), -PI, PI))), _ad(n.look_target), hud.line_open,
			rad_to_deg(bas + _goz(n)), _ayak(n), yy, saat, absf(rad_to_deg(wrapf(bas + _goz(n) - atan2(hedef.x, hedef.z), -PI, PI))), _kalca(n)])


## Göz bebeğinin başa göre açısı (goz_bak.gd: x bakanın sağına, yani kişinin soluna artı)
func _goz(n: Node3D) -> float:
	var g = n.get_node_or_null("GDeri")
	if g == null or g._yuz == null or g._yuz.kirp == null or g._yuz.kirp.goz == null:
		return 0.0
	return g._yuz.kirp.goz.g.x


## Leğenin iki ayağın ortasına göre yana kayması (cm; + sola): ağırlık hangi bacakta
func _kalca(n: Node3D) -> float:
	var g = n.get_node_or_null("GDeri")
	if g == null or not (g.get("skel") is Skeleton3D):
		return 0.0
	var i: int = g.skel.find_bone("Hip")
	if i < 0:
		return 0.0
	var o := _ayak(n)
	var p: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(i).origin
	return (p - (o[0] + o[1]) * 0.5).dot(n.global_basis.x.normalized()) * 100.0


func _ayak(n: Node3D) -> Array:
	var g = n.get_node_or_null("GDeri")
	if g == null or not (g.get("skel") is Skeleton3D):
		return [Vector3.ZERO, Vector3.ZERO]
	var o := []
	for a in ["L_Foot", "R_Foot"]:
		var i: int = g.skel.find_bone(a)
		o.append(g.skel.global_transform * g.skel.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO)
	return o


## Her kişi için: başın, kökün, görünen gövdenin kımıldamaya başladığı kare; en hızlı an dönüşün neresinde; konuşana bakış payı
func ozet(l: Array) -> void:
	var b := basladi.keys().map(func(q: Variant) -> String: return "%s@%d" % [_ad(q), basladi[q]])
	var ks := basladi.values()
	print("DENE -- %s %s muhatap=%s donmeye baslama kareleri %s ayni kare=%d" % [l[0], l[1], _ad(hud._son_muhatap), b, ks.filter(func(x: int) -> bool: return ks.count(x) > 1).size()])
	for a: String in iz:
		var z: Array = iz[a].filter(func(x: Array) -> bool: return x[6])
		if z.size() < 5:
			continue
		var goz := -1      # göz, baş ve gövdenin hedefe VARDIĞI kare (12° içine girdiği)
		var bas_var := -1
		var govde_var := -1
		var ayak := -1
		var don_en := 0.0      # başın en uzun kıpırtısız anı (yönü 0,8°'den az değişti)
		var bi := 0
		for i in range(1, z.size()):
			if goz < 0 and z[i][11] < 12.0:
				goz = z[i][0] - z[0][0]
			if bas_var < 0 and z[i][4] < 12.0:
				bas_var = z[i][0] - z[0][0]
			if govde_var < 0 and absf(rad_to_deg(wrapf(deg_to_rad(z[i][2] - z[-1][2]), -PI, PI))) < 12.0:
				govde_var = z[i][0] - z[0][0]
			if ayak < 0 and maxf((z[i][8][0] as Vector3).distance_to(z[0][8][0]), (z[i][8][1] as Vector3).distance_to(z[0][8][1])) > 0.03:
				ayak = z[i][0] - z[0][0]
			if (z[i][9] as Vector3).angle_to(z[bi][9]) > deg_to_rad(0.8):
				bi = i
			don_en = maxf(don_en, z[i][10] - z[bi][10])
		var bas := [-1, -1, -1]
		for s in 3:
			for i in range(1, z.size()):
				if absf(rad_to_deg(wrapf(deg_to_rad(z[i][s + 1] - z[0][s + 1]), -PI, PI))) > 3.0:
					bas[s] = z[i][0] - z[0][0]
					break
		var en := 0.0
		var en_k := 0
		for i in range(1, z.size()):
			var v := absf(rad_to_deg(wrapf(deg_to_rad(z[i][2] - z[i - 1][2]), -PI, PI)))
			if v > en:
				en = v
				en_k = z[i][0] - z[0][0]
		# GÖRÜNÜR kıpırtı: başın yönü 4°'den ya da leğen 2 cm'den çok değişti. En uzun kıpırtısız an ve leğenin gezdiği yol
		var gi := 0
		var gor := 0.0
		var kmin := INF
		var kmax := -INF
		for i in range(1, z.size()):
			if (z[i][9] as Vector3).angle_to(z[gi][9]) > deg_to_rad(4.0) or absf(z[i][12] - z[gi][12]) > 2.0:
				gi = i
			gor = maxf(gor, z[i][10] - z[gi][10])
			kmin = minf(kmin, z[i][12])
			kmax = maxf(kmax, z[i][12])
		print("DENE     %-13s gorunur donuk=%.1fsn legen %.1f..%.1f cm soz=%.1fsn" % [a, gor, kmin, kmax, z[-1][10] - z[0][10]])
		var bakan := z.filter(func(x: Array) -> bool: return x[4] < 30.0).size()
		print("DENE   %-13s bakis=%-8s vardi goz@%d bas@%d govde@%d kalkti bas@%d kok@%d govde@%d ayak@%d donuk=%.1fsn don=%.0f enhizli=%.1f/kare@%d bakiyor=%%%d" % [a, z[-1][5], goz, bas_var, govde_var, bas[2], bas[0], bas[1], ayak, don_en,
			rad_to_deg(wrapf(deg_to_rad(z[-1][2] - z[0][2]), -PI, PI)), en, en_k, 100 * bakan / z.size()])
