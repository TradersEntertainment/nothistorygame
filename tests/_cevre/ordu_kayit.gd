extends Node3D
## Ordugâh öğelerinin (ordugah.gd) yakın katmanları: tek tek kurulum süresi, kayda (level/kurulu_kayit.gd) sığıp sığmadığı ve serilenin
## kurulanla aynı olup olmadığı. UZUN=1 SURE=500 N=900 bash arac/bassiz.sh res://tests/_cevre/ordu_kayit.tscn
##   HER=n: her n'inci öğe (hepsi 1)   AYNI=1: kaydet, ser, özetleri karşılaştır   BOLGE=camp: ordugâh bölümlerinin şehri

const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
var _iz_al: Node


func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	var sah: Node3D = (load("res://tests/_cevre/v2/chapter23.gd") as GDScript).new()
	get_tree().root.add_child(sah)
	IstSehir.parcalar_acik = false
	IstSehir.on_pisirme = false
	var bolge := OS.get_environment("BOLGE")
	if bolge == "camp":
		World1453.build(sah, "camp", [], false)
	else:
		var sr := ByzCity.SUR_RECT
		sr.size.x = IstBaglama.SurHub.HUB_IC_X - sr.position.x
		World1453.build(sah, "byz_walls", [sr, ByzCity.saray_rect()], false)
	IstOrdugah.attach(IstSehir.active.get_parent(), false)
	var y: IstOrdugahYonetici = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is IstOrdugahYonetici:
			y = n
	if y == null:
		print("ORDUKAYIT yonetici yok")
		get_tree().quit(1)
		return
	y.set_process(false)
	_iz_al = (load("res://tests/_cevre/hiz_ist.gd") as GDScript).new()
	var her := maxi(1, int(OS.get_environment("HER")))
	var top := {}
	for tur in 2:      # ikinci tur: ortak ağlar ve malzemeler artık hazır, öğenin kendi süresi görünür
		for i in range(0, y.items.size(), her):
			for lod in 2:
				_bir(y, i, lod, tur, top)
	for a: String in top:
		var t: Array = top[a]
		print("ORDUKAYIT %-22s %3d oge, kur %7.1f ms (en uzun %6.1f), kayit al %7.1f, ser %6.1f (en uzun %5.1f), sigmayan %d %s, farkli %d" % ([a] + t))
	IstSokak.onbellek_bekle()
	_iz_al.free()
	get_tree().quit()


func _bir(y: IstOrdugahYonetici, i: int, lod: int, tur: int, top: Dictionary) -> void:
	var it: Dictionary = y.items[i]
	var a := "tur%d %s/%d" % [tur, it["kind"], lod]
	var t: Array = top.get_or_add(a, [0, 0.0, 0.0, 0.0, 0.0, 0.0, 0, {}, 0])
	var t0 := Time.get_ticks_usec()
	var h := y._kur_host(i, lod)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	t[0] += 1
	t[1] += ms
	t[2] = maxf(t[2], ms)
	if tur == 1:
		t0 = Time.get_ticks_usec()
		var KY: GDScript = load("res://scripts/world/ist/ordugah_kayit.gd") if ResourceLoader.exists("res://scripts/world/ist/ordugah_kayit.gd") else null
		var bul: Callable = KY.ad_bul if KY else IstSehir.OGE.ad_bul
		var al: Callable = KY.ad_al if KY else IstSehir.OGE.ad_al
		var k: Dictionary = KY.al(h) if KY else Kayit.al(h, {"?": bul})
		t[3] += (Time.get_ticks_usec() - t0) / 1000.0
		if k.is_empty():
			t[6] += 1
			t[7][Kayit.neden] = int((t[7] as Dictionary).get(Kayit.neden, 0)) + 1
		else:
			var k2: Dictionary = bytes_to_var(var_to_bytes(k))
			if OS.get_environment("BOY") != "":
				print("ORDUBOY %s %s %d KB" % [it["id"], a, var_to_bytes(k).size() / 1024])
				if OS.get_environment("BOY") == String(it["id"]) or OS.get_environment("BOY") == String(it["kind"]):
					for e: Array in k["k"]:
						var b := var_to_bytes(e).size() / 1024
						if b > 20:
							print("ORDUPAY kaynak %d KB %s %s" % [b, e[0], (str(e[1]) + (" yuz=" + str((e[2]["_surfaces"] as Array).map(func(y: Dictionary) -> int: return y["vertex_count"])) if e[0] == "oz" and (e[2] as Dictionary).has("_surfaces") else "")).left(120)])
					for e: Array in k["d"]:
						for oz: String in e[3]:
							var b := var_to_bytes(e[3][oz]).size() / 1024
							if b > 20:
								print("ORDUPAY dugum %d KB %s %s.%s" % [b, e[1], e[2], oz])
			var ust := Node3D.new()
			add_child(ust)
			t0 = Time.get_ticks_usec()
			var s := Kayit.Serim.new(k2, ust, {"*": al})
			s.adim()
			var sm := (Time.get_ticks_usec() - t0) / 1000.0
			t[4] += sm
			t[5] = maxf(t[5], sm)
			if OS.get_environment("AYNI") != "":
				var k3 := Kayit.al(s.kok, {"?": bul})
				if _iz_al._iz(k) != _iz_al._iz(k3):
					t[8] += 1
					print("ORDUFARK %s %s" % [it["id"], a])
			ust.free()
	h.free()
