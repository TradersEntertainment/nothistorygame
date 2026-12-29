extends Node3D
## Ordugâhın ve gece sokağının ortak parçaları, düz zeminde, görüntüsüz: YerKurali.ordugah (görev yerleri serbest, otağın yanı ve
## barut izinsiz, çekili kılıç kınına), oyala (taş, kandil, katır), sokak_devriye (kovalar, samana saklanan kurtulur, yakalanan
## götürülür, kararma yok), onune_gec (keser, çekilince döner)
##   N=80 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_ordugah.tscn

const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const Oyala := preload("res://scripts/acikdunya/oyala.gd")
const Devriye := preload("res://scripts/acikdunya/sokak_devriye.gd")
const OnuneGec := preload("res://scripts/npc/onune_gec.gd")
const Sakla := preload("res://scripts/acikdunya/saklanma.gd")

var hud: Hud
var pl: Player
var iyi := 0
var kotu := 0
var karardi := false


func _say(ad: String, ok: bool, ek := "") -> void:
	if ok:
		iyi += 1
	else:
		kotu += 1
	printerr("%s %s%s" % ["GECTI" if ok else "KALDI", ad, (" · " + ek) if ek != "" else ""])


func _process(_d: float) -> void:
	if hud != null:
		karardi = karardi or hud.is_faded()


func _bekle(sn: float, bitince: Callable) -> bool:
	var t := 0.0
	while t < sn:
		t += get_process_delta_time()
		if bitince.call():
			return true
		await get_tree().process_frame
	return bitince.call()


func _koy(p: Vector3, bak: Vector3) -> void:
	pl.global_position = p + Vector3(0, 0.05, 0)
	pl.velocity = Vector3.ZERO
	pl.face(bak + Vector3(0, 1.4, 0))


func _ready() -> void:
	printerr("BASLADI %d ms" % Time.get_ticks_msec())
	Props.solid(self, Vector3(300, 0.4, 300), Vector3(0, -0.2, 0), Color("6a6a60"))
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	add_child(pl)
	_koy(Vector3(0, 0, 10), Vector3(0, 0, 0))
	for i in 20:
		await get_tree().process_frame
	pl.frozen = false
	printerr("SAHNE %d ms" % Time.get_ticks_msec())
	await hud.fade_to(0.0, 0.05)
	karardi = false
	Engine.time_scale = 3.0
	GameState.flags["siege_side"] = "O"
	var ist := OS.get_cmdline_user_args()      # adı verilen kısım: … acik_ordugah.tscn onune
	for k: Array in [["ordugah", _ordugah], ["oyala", _oyala], ["devriye", _devriye], ["onune", _onune]]:
		if ist.is_empty() or k[0] in ist:
			await (k[1] as Callable).call()
	printerr("SONUC gecti=%d kaldi=%d" % [iyi, kotu])
	get_tree().quit()


func _ordugah() -> void:
	# Görevlerin gittiği yerler serbest, otağın yanı ve barut izinsiz: 9 ve 10 (kapı), 43o (Sultan otağın önünde), 24o (ateşler, çadırlar)
	var otag := CampDay.OTAG_POS
	for g: Array in [["9", -50.8, [Vector3(0, 0, -47.6), Vector3(-0.9, 0, -14.4), Vector3(-7.5, 0, -24), CampDay.SPAWN, CampDay.KADRI_FRONT, CampDay.LUTFI_POS]],
			["10", -50.8, [Vector3(0, 0, -47.7), Vector3(0.3, 0, -33.5), Vector3(-8.8, 0, -6.9), Vector3(0.9, 0, -34), Vector3(0.6, 0, -24)]],
			["43o", -54.8, [Vector3(0, 0, -47), Vector3(1, 0, -44.4), Vector3(-0.9, 0, -53.3), Vector3(-16.6, 0, -9.2), Vector3(4.4, 0, -46)]],
			["24o", INF, [Vector3(-12, 0, -2), Vector3(11, 0, -3), Vector3(-4, 0, 9), Vector3(-33, 0, -13), Vector3(-33.5, 0, -5.5), Vector3(-33, 0, 2)]]]:
		var yk: Node = YK.ordugah(self, pl, hud, [], {"kapi_z": g[1]})
		await get_tree().process_frame
		var tikali := ""
		for p: Vector3 in g[2]:
			if yk.nokta_izni(p) > Yer.GOZ:
				tikali += str(p) + " "
		var yan: int = yk.nokta_izni(otag + Vector3(11.0, 0, -4.0))
		var barut: int = yk.nokta_izni(Vector3(3, 0, -21) + CampDay.BARUT_FICI)
		yk.gorev_izni(["otag"])
		var izinli: int = yk.nokta_izni(otag + Vector3(11.0, 0, -4.0))
		_say("%s: görev yerleri açık, otağın yanı ve barut izinsiz" % g[0], tikali == "" and yan == Yer.IZIN and barut == Yer.IZIN and izinli <= Yer.GOZ, "%s yan=%d barut=%d izinli=%d" % [tikali, yan, barut, izinli])
		yk.queue_free()
		await get_tree().process_frame
	# Otağın yanına dolanan: "Dur!", eşlikle dışarı; kovalama yok
	var k: Node = YK.ordugah(self, pl, hud)
	var iz: Array = []
	k.durduruldu.connect(func(_n: Node3D, b: String) -> void: iz.append("dur " + b))
	k.eslik_basladi.connect(func(b: String) -> void: iz.append("eslik " + b))
	k.kovalama_basladi.connect(func(b: String) -> void: iz.append("kovalama " + b))
	_koy(otag + Vector3(11.0, 0, -4.0), otag)
	var dur: bool = await _bekle(40.0, func() -> bool: return "dur otag" in iz)
	var es: bool = await _bekle(20.0, func() -> bool: return "eslik otag" in iz)
	# Eşlik edenin ardından yürür
	var cikti: bool = await _bekle(60.0, func() -> bool:
		if k.kademe == YK.ESLIK:
			for q: Dictionary in k._kadro.get("O", []):
				if String(q["gorev"]) == "eslik":
					var to := ((q["n"] as Node3D).global_position - pl.global_position) * Vector3(1, 0, 1)
					if to.length() > 1.6:
						pl.global_position += to.normalized() * 3.0 * get_process_delta_time()
		return k.nokta_izni(pl.global_position) <= Yer.GOZ)
	_say("otağın yanı: Dur, eşlik, dışarı; kovalama yok", dur and es and cikti and not "kovalama otag" in iz, str(iz))
	# Ordugâhın ortasında koşan durdurulmaz
	await _bekle(14.0, func() -> bool: return false)
	iz.clear()
	_koy(Vector3(0, 0, 0), Vector3(0, 0, -20))
	await _bekle(8.0, func() -> bool:
		pl.global_position += Vector3(5.0 * get_process_delta_time() * (1.0 if pl.global_position.x < 20.0 else 0.0), 0, 0)
		return false)
	_say("ordugâhın ortasında koşan durdurulmaz", iz.is_empty(), str(iz))
	k.queue_free()
	await get_tree().process_frame


func _oyala() -> void:
	var g := Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(g)
	g.global_position = Vector3(0, 0, 40)
	var o: Node = Oyala.kur(self, pl, hud, {"duyan": func() -> Array: return [g], "acik": func() -> bool: return true, "zemin": func(_x: float, _z: float) -> float: return 0.0})
	o.kandil(Vector3(6, 0, 40), 90.0)
	o.hayvan(Vector3(-6, 0, 40), Vector3(-14, 0, 46))
	o.taslar(Vector3(0, 0, 48))
	var n := {"g": 0, "d": 0}
	o.gitti.connect(func(_k: Node3D, _t: String) -> void: n["g"] += 1)
	o.dondu.connect(func(_k: Node3D, _t: String) -> void: n["d"] += 1)
	for d: Dictionary in o._yerler:
		_koy((d["yer"] as Vector3) + Vector3(0, 0, 1.4), d["yer"])
		await _bekle(0.5, func() -> bool: return false)
		var g0: int = n["g"]
		var d0: int = n["d"]
		o._etkilesim(d["id"])
		if d["tur"] == "tas":
			pl.face(Vector3(4, 1.4, 41))
			await _bekle(0.4, func() -> bool: return false)
			o._etkilesim(Oyala.AT_ODAK)
		var a: bool = await _bekle(8.0, func() -> bool: return n["g"] > g0)
		var u: float = g.global_position.distance_to(d["yer"])
		await _bekle(3.0, func() -> bool: return false)
		var b: bool = await _bekle(70.0, func() -> bool: return n["d"] > d0 and d["hal"] == "hazir" and not o.mesgul(g))
		_say("oyalama, %s: gider, bakar, döner" % d["tur"], a and b, "ilk uzaklık %.1f, son yer %s" % [u, g.global_position])
	o.sustur()
	o.queue_free()
	g.queue_free()
	await get_tree().process_frame


func _devriye() -> void:
	_koy(Vector3(60, 0, 60), Vector3(60, 0, 40))
	var y0 := [Yer.SERBEST, Yer.SERBEST]
	var yk: Node = YK.kur(self, pl, hud, {"taraf": "O", "donem": "kusatma", "bolgeler": [Yer.yap("sehir", "sehir", func(_p: Vector3) -> bool: return true, 10,
		{"kural": {"sahip": "B", "O": y0, "B": y0, "": y0, "kagit": [], "kilik": false}})]})
	var araba: Dictionary = yk.saman_arabasi(Vector3(72, 0, 52), 0.0)
	var hat := Devriye.hat(self, pl, Vector3(60, 0, 40), Vector3.RIGHT, 12.0)
	_say("yol bulunur", hat.size() == 2, str(hat))
	var d: Node = Devriye.kur(self, pl, hud, hat, {"geri": Vector3(60, 0, 80), "gizli": yk.gizli, "zemin": func(_x: float, _z: float) -> float: return 0.0})
	await _bekle(1.0, func() -> bool: return false)
	var g: Person = d.d.kisi[0]
	var onune := func() -> void: _koy(g.global_position + g.global_basis.z * 5.0, g.global_position)
	onune.call()
	var kov: bool = await _bekle(10.0, func() -> bool: return d.kovaliyor())
	_koy(araba["giris"], araba["yer"])
	yk._gir(araba)
	var kac: bool = await _bekle(15.0, func() -> bool: return not d.kovaliyor())
	_say("devriye: ışığa gireni kovalar, samana saklanan kurtulur", kov and kac and d.kez == 0)
	yk._cik(true)
	await _bekle(6.0, func() -> bool: return false)
	onune.call()
	karardi = false
	var tut: bool = await _bekle(20.0, func() -> bool: return d.kez == 1)
	var p0 := pl.global_position
	await _bekle(10.0, func() -> bool: return not pl.frozen and pl.global_position.distance_to(p0) > 2.0 and not d.kovaliyor())
	_say("yakalanan birkaç adım götürülür, kararma yok, serbest kalır", tut and not pl.frozen and not karardi and pl.global_position.distance_to(p0) > 2.0, "%.1f m" % pl.global_position.distance_to(p0))
	var donuyor: bool = await _bekle(30.0, func() -> bool: return not d.d._durdu and not d.d.mesgul)
	_say("sonra yoluna döner", donuyor)
	d.birak()
	d.d.queue_free()
	d.queue_free()
	yk.queue_free()
	await get_tree().process_frame


func _onune() -> void:
	var l: Array = []
	for i in 2:
		var g := Person.new({"coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hat": "helm"})
		add_child(g)
		g.global_position = Vector3(-60, 0, -2.1 + i * 4.2)
		l.append(g)
	_koy(Vector3(-54, 0, 0), Vector3(-60, 0, 0))
	var o: Node = OnuneGec.kur(self, pl, hud, {"kisi": l, "yer": [Vector3(-58.6, 0, -0.42), Vector3(-58.6, 0, 0.42)], "yon": PI * 0.5, "yazi": "deneme",
		"engel": {"yer": Vector3(-58.35, 1.2, 0), "boy": Vector3(0.5, 2.4, 4.4)}, "gir": func(p: Vector3, onde: bool) -> bool: return p.x < (-56.7 if onde else -57.2)})
	await _bekle(0.5, func() -> bool: return false)
	var t := 0.0
	while t < 6.0:
		t += get_physics_process_delta_time()
		pl.velocity = Vector3(-3.0, 0, 0)
		pl.move_and_slide()
		await get_tree().physics_frame
	var x := pl.global_position.x
	var on_yer := (l[0] as Node3D).global_position
	var geldi: bool = (l[0] as Node3D).global_position.distance_to(Vector3(-58.6, 0, -0.42)) < 0.45      # yüz arası (player.yuz_ara) onu bir adım geride tutabilir
	_koy(Vector3(-54, 0, 0), Vector3(-60, 0, 0))
	await _bekle(6.0, func() -> bool: return false)
	_say("önüne geçer, geçirmez, çekilince döner", geldi and x > -58.6 and (l[0] as Node3D).global_position.distance_to(Vector3(-60, 0, -2.1)) < 0.3, "x=%.2f geldi=%s önde=%s dönen=%s" % [x, on_yer, o.onde, (l[0] as Node3D).global_position])
	o.queue_free()
