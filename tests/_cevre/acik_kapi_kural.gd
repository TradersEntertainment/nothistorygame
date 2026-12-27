extends Node3D
## Kara surunun kapıları (world/ist/eski_kapi.gd) ve sur önü kuralı (acikdunya/sur_onu.gd), görüntüsüz:
##   bölüm gününe göre hâl · kapalı kapıdan geçilmez, açıktan geçilir, oynanırken açılıp kapanır · eski dünyanın bölgeleri
##   · surdan önce uyarı, dönene bir şey yok, dinlemeyen geri çekilir, can gitmez · yasak yerde uyarı süresi
##   N=80 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_kapi_kural.tscn --autotest

const Kapi := preload("res://scripts/world/ist/eski_kapi.gd")
const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")

var hud: Hud
var pl: Player
var yk: Node
var iyi := 0
var kotu := 0
var iz: Array = []
var t_iz: Array = []
var saat := 0.0


func _say(ad: String, ok: bool, ek := "") -> void:
	if ok:
		iyi += 1
	else:
		kotu += 1
	printerr("%s %s%s" % ["GECTI" if ok else "KALDI", ad, (" · " + ek) if ek != "" else ""])


func _process(d: float) -> void:
	saat += d


func _ready() -> void:
	_tarih()
	_yerler()
	Props.solid(self, Vector3(200, 0.4, 200), Vector3(0, -0.2, 0), Color("6a6a60"))
	await _gecis()
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, 60)
	for i in 20:
		await get_tree().process_frame
	pl.frozen = false
	await hud.fade_to(0.0, 0.05)
	Engine.time_scale = 3.0
	GameState.flags["siege_side"] = "O"
	GameState.flags["fez"] = false
	await _surdan()
	printerr("SONUC gecti=%d kaldi=%d" % [iyi, kotu])
	get_tree().quit()


func _tarih() -> void:
	var kapali := ["2", "4", "7", "8y", "9", "10", "10z", "11", "12", "13", "16", "17", "17o", "18", "18b", "19", "19o", "20", "22", "24", "24o",
		"25", "26", "26o", "28o", "29", "29o", "30o", "32o", "36b", "37o", "41o", "42b", "43o", "44b"]
	var acik := ["38o", "39o", "31o", "27", "33o", "35o", "", "x"]
	var b := ""
	for c: String in kapali:
		if not Kapi.kusatma_mi(c):
			b += c + " acik "
	for c: String in acik:
		if Kapi.kusatma_mi(c):
			b += c + " kapali "
	if Kapi.kusatma_mi("26", "byz_aya") or not Kapi.kusatma_mi("25", "byz_aya"):
		b += "26 aya"
	_say("kapının günü: %d bölüm" % (kapali.size() + acik.size() + 2), b == "", b)


func _yerler() -> void:
	var a := Yer.v1()
	var ne := func(p: Vector3) -> String: return String(Yer.bul(a, p).get("tur", ""))
	var on := Vector3(37, 0, 20)
	var ic := Vector3(37, 0, 5)
	var h := Vector3(100, -5, 30)
	var o1 := "%s %s %s" % [ne.call(ic), ne.call(on), ne.call(h)]
	Kapi.kusatma = true
	for x: String in Kapi.AD:
		Kapi._durum[x] = false
	var o2 := "%s %s %s" % [ne.call(ic), ne.call(on), ne.call(h)]
	Kapi._durum["romanos"] = true
	var o3 := "%s %s %s" % [ne.call(ic), ne.call(on), ne.call(h)]
	Kapi.kusatma = false
	Kapi._durum = {}
	_say("bölgeler: barışta, kuşatmada, açık kapıda", o1 == "kapi kapi " and o2 == "kapi sur_onu sur_onu" and o3 == "kapi kapi sur_onu", "%s / %s / %s" % [o1, o2, o3])


func _bos(z0: float, z1: float, x := 0.0, y := 1.2) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, z0), Vector3(x, y, z1), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _gecis() -> void:
	var o := {"gw": 7.0, "zi0": -3.8, "zo0": 16.2, "gi": 4.6, "gd": 4.6, "dar": true, "zm0": 25.8, "zm1": 35.1, "md": 6.0}
	Kapi._durum = {"romanos": false, "pege": true}
	var k := Kapi.kur(self, "romanos", 0.0, o)
	var k2 := Kapi.kur(self, "pege", 60.0, o)
	for i in 3:
		await get_tree().physics_frame
	var kap := true
	for x: float in [-3.3, -1.0, 0.0, 1.0, 3.3]:
		for y: float in [0.3, 2.4, 4.2]:
			kap = kap and not _bos(24.0, 10.0, x, y) and not _bos(8.0, -10.0, x, y)
	_say("kapalı kapı: 15 ışından geçen yok", kap)
	_say("açık kapı boydan boya geçilir", _bos(24.0, -12.0, 60.0) and _bos(24.0, -12.0, 58.0) and _bos(24.0, -12.0, 62.0))
	_say("adıyla bulunur", Kapi.bul(get_tree(), "romanos") == k and Kapi.bul(get_tree(), "pege") == k2 and Kapi.bul(get_tree(), "yok") == null)
	var ag := func(n: Node) -> int: return n.find_children("*", "GeometryInstance3D", true, false).size()
	var s0 := "%d ağ (kapalı), %d ağ (açık)" % [ag.call(k), ag.call(k2)]
	k.ac(false)
	for i in 4:
		await get_tree().physics_frame
	var a1: bool = _bos(24.0, -12.0) and k.acik and Kapi.acik_kurulsun("romanos")
	k.kapat(false)
	for i in 4:
		await get_tree().physics_frame
	_say("oynanırken açılır, kapanır", a1 and not _bos(24.0, 10.0) and not k.acik, s0)
	Kapi._durum = {}
	k.queue_free()
	k2.queue_free()
	await get_tree().process_frame


func _git(hedef: Vector3, hiz: float, sn: float, bitince := Callable()) -> void:
	var t := 0.0
	while t < sn:
		var d := get_physics_process_delta_time()
		t += d
		if bitince.is_valid() and bitince.call():
			return
		if not pl.frozen:
			var to := hedef - pl.global_position
			to.y = 0
			if to.length() <= 0.15:
				return
			pl.global_position += to.normalized() * minf(hiz * d, to.length())
		await get_tree().physics_frame


func _bekle(sn: float, bitince: Callable) -> bool:
	var t := 0.0
	while t < sn:
		t += get_process_delta_time()
		if bitince.call():
			return true
		await get_tree().process_frame
	return bitince.call()


func _yeni(bolge: Array) -> void:
	if is_instance_valid(yk):
		yk.queue_free()
		await get_tree().process_frame
	GameState.flags["pocket"] = []
	pl.global_position = Vector3(0, 0.05, 60)
	yk = YK.kur(self, pl, hud, {"bolgeler": bolge})
	iz = []
	t_iz = []
	yk.kademe_degisti.connect(func(e: int, y: int, _b: String): iz.append("%d>%d" % [e, y]); t_iz.append(saat))
	yk.yakalandi.connect(func(_b: String): iz.append("yaylim"); t_iz.append(saat))
	yk.serbest.connect(func(_b: String, y: Vector3, _c: bool): iz.append("serbest z=%.0f" % y.z); t_iz.append(saat))
	await get_tree().process_frame


func _an(ne: String) -> float:
	for i in iz.size():
		if String(iz[i]).begins_with(ne):
			return t_iz[i]
	return -1.0


func _surdan() -> void:
	var y3 := [Yer.YASAK, Yer.YASAK]
	var on := [Yer.yap("sur_onu", "sur_onu", func(p: Vector3) -> bool: return p.z < 43.0 and p.z > 16.7, 65,
		{"kural": {"sahip": "B", "O": y3, "": [Yer.IZIN, Yer.YASAK], "kagit": [], "kilik": false}, "uzaktan": true,
			"gozcu": func(p: Vector3) -> Vector3: return Vector3(p.x, 10.0, 19.0)})]
	var hp := pl.hp
	# 1) uyarıyı dinleyip dönen
	await _yeni(on)
	await _git(Vector3(0, 0, 20), 3.0, 20.0, func() -> bool: return yk.kademe == 2)
	var uyari := _an("1>2") if _an("1>2") > 0.0 else _an("0>2")
	var z := pl.global_position.z
	await _git(Vector3(0, 0, 50), 3.0, 12.0)
	await _bekle(8.0, func() -> bool: return yk.kademe == 0)
	_say("uyarıyı duyup dönene bir şey olmaz", uyari > 0.0 and yk.caught == 0 and yk.kademe == 0 and yk._kadro.is_empty(), "uyarı z=%.0f · %s" % [z, " ".join(iz)])
	# 2) dinlemeyen: yaylım, geri çekilir; nöbetçi dışarı çıkmaz, can gitmez
	await _yeni(on)
	await _git(Vector3(0, 0, 20), 3.0, 40.0, func() -> bool: return "yaylim" in iz)
	var ok := await _bekle(20.0, func() -> bool: return not yk._busy and "yaylim" in iz)
	var ara := _an("yaylim") - maxf(_an("1>2"), _an("0>2"))
	_say("dinlemeyen geri çekilir, can gitmez", ok and ara > 2.5 and pl.global_position.z > 42.5 and pl.hp == hp and yk._kadro.is_empty() and not pl.frozen,
		"uyarıdan yaylıma %.1f sn, %d ok, z=%.0f · %s" % [ara, yk._sur.ok, pl.global_position.z, " ".join(iz)])
	# 3) yan tutmamış Tolga gündüz yalnız seslenilir
	GameState.flags.erase("siege_side")
	await _yeni(on)
	await _git(Vector3(0, 0, 22), 3.0, 14.0)
	await _bekle(12.0, func() -> bool: return false)
	_say("yan tutmayana yalnız seslenirler", yk.kademe == 2 and yk.caught == 0 and yk._sur.ok == 0, " ".join(iz))
	GameState.flags["siege_side"] = "O"
	# 4) yasak yerde "Dur!" ile kovalama arası
	await _yeni([Yer.yap("deneme", "sehir", func(p: Vector3) -> bool: return p.z < 50.0, 10, {"kural": {"sahip": "B", "O": y3, "kagit": [], "kilik": false}})])
	await _git(Vector3(0, 0, 40), 3.0, 8.0)
	ok = await _bekle(60.0, func() -> bool: return yk.kademe == 4)
	var u2 := maxf(_an("1>2"), _an("0>2"))
	_say("yasak yerde önce uyarı, sonra kovalama", ok and u2 > 0.0 and _an("2>4") - u2 >= 2.9, "%.1f sn · %s" % [_an("2>4") - u2, " ".join(iz)])
	yk.sustur()
