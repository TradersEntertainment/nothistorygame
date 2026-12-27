extends Node3D
## Yer kuralı (scripts/acikdunya/yer_kurali.gd) mantık denemesi, görüntüsüz: izin tablosu, iki dünyanın bölgeleri, şüphe basamakları
## (dur → kâğıt, dur → eşlik, kovalama → yakalanma, samanla kurtulma), dışarısı uzakken salma, kapatınca toplama, kare bütçesi.
##   SURE=240 N=80 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_kural.tscn --autotest [--yalniz=izinli,yasak,uzak,toplama,butce]
##   (makine doluyken hepsi 240 sn'ye sığmıyor: --yalniz ile iki koşuda)

const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")

var hud: Hud
var pl: Player
var yk: Node
var iyi := 0
var kotu := 0
var iz: Array = []


func _say(ad: String, ok: bool, ek := "") -> void:
	if ok:
		iyi += 1
	else:
		kotu += 1
	printerr("%s %s%s" % ["GECTI" if ok else "KALDI", ad, (" · " + ek) if ek != "" else ""])


func _ready() -> void:
	printerr("BASLA %d ms" % Time.get_ticks_msec())
	var yalniz: PackedStringArray = ["tablo", "izinli", "yasak", "uzak", "toplama", "butce"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--yalniz="):
			yalniz = a.get_slice("=", 1).split(",")
	if "tablo" in yalniz:
		_tablo()
		_dunyalar()
	Props.solid(self, Vector3(160, 0.4, 160), Vector3(0, -0.2, 0), Color("6a6a60"))
	Props.solid(self, Vector3(14, 4, 0.5), Vector3(0, 2, 30), Color("8a8a80"))      # görüşü kesen duvar
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, -20)
	for i in 20:
		await get_tree().process_frame
	pl.frozen = false
	hud.set_fade(0.0)      # Hud siyah açılır, perdeyi bölüm kaldırır: kapalıyken kural bekler
	Engine.time_scale = 4.0
	GameState.flags["siege_side"] = "O"
	GameState.flags["fez"] = false
	var isler := {"izinli": _izinli_yer, "yasak": _yasak_yer, "uzak": _uzak_yer, "toplama": _toplama, "butce": _butce}
	for ad: String in isler:
		if ad in yalniz:
			await (isler[ad] as Callable).call()
	printerr("SONUC gecti=%d kaldi=%d" % [iyi, kotu])
	get_tree().quit()


# ---------------------------------------------------------------- saf hesap

func _k(tur: String, taraf: String, gece := false, kilik := "sade", kagit := [], donem := "kusatma", gosterildi := false) -> int:
	return int(Yer.izin({"id": "x", "tur": tur, "onc": 1}, {"taraf": taraf, "kilik": kilik, "kagit": kagit, "gece": gece, "donem": donem}, gosterildi)["kademe"])


func _tablo() -> void:
	var l := [
		["Osmanlı yanlısı ordugâhta gündüz serbest", _k("ordugah", "O"), 0], ["gece göz üstünde", _k("ordugah", "O", true), 1],
		["Bizans yanlısı ordugâhta yasak", _k("ordugah", "B"), 3], ["fesle yalnız sorulur", _k("ordugah", "B", false, "fesli"), 2],
		["tezkire düşman saydırmaz", _k("ordugah", "B", false, "sade", ["tezkire"]), 2], ["gösterince serbest", _k("ordugah", "B", false, "sade", ["tezkire"], "kusatma", true), 0],
		["otağ herkese izinli", _k("otag", "O", false, "osmanli"), 2], ["otağda Bizans izni geçmez", _k("otag", "O", false, "sade", ["guest_pass"], "kusatma", true), 2],
		["kuşatmada şehir Osmanlı yanlısına yasak", _k("sehir", "O"), 3], ["fetihten sonra serbest", _k("sehir", "O", false, "sade", [], "fetih"), 0],
		["kapı gündüz göz, gece izin", _k("kapi", "B") * 10 + _k("kapi", "B", true), 12], ["kaftanla şehirde göz çeker", _k("sehir", "B", false, "osmanli"), 1],
		["Galata tarafsız: gündüz göz, gece izin", _k("galata", "O") * 10 + _k("galata", "O", true), 12], ["kuşatmadan önce ordugâh yok", _k("ordugah", "B", false, "sade", [], "once"), 0]]
	var bozuk := ""
	for x: Array in l:
		if x[1] != x[2]:
			bozuk += "%s (%d, beklenen %d) " % x
	_say("izin tablosu (%d kural)" % l.size(), bozuk == "", bozuk)


func _dunyalar() -> void:
	var a := Yer.v1()
	var ot := World1453.to_world("camp", CampDay.OTAG_POS)
	var kf := World1453.to_world("camp", CampDay.KADRI_FRONT)
	var l1 := [["otag", ot], ["ordugah", kf], ["kapi", Vector3(0 + World1453.LAND_GATES[2], 0, 5)], ["sur_ustu", Vector3(100, 12, -2)], ["", Vector3(100, 0, 30)],
		["sehir", Vector3(-200, 10, -600)], ["kapi", Vector3(-700, 0, -520)], ["halic_sehir", Vector3(-705, 0, -700)], ["galata", World1453.region("galata").origin],
		["saray", World1453.LANDMARKS["blachernae_palace"]]]
	var b1 := ""
	for x: Array in l1:
		var t := String(Yer.bul(a, x[1]).get("tur", ""))
		if t != x[0]:
			b1 += "%s->%s " % [x[0], t]
	_say("eski dünya: %d bölge, %d nokta" % [a.size(), l1.size()], b1 == "", b1)
	# Kurulumun nereye gittiği: İstanbul kurulu oyunda betikler ve arazi zaten yüklü, geriye yalnız son sayı kalır
	var t0 := Time.get_ticks_usec()
	var ord: GDScript = load("res://scripts/world/ist/ordugah.gd")
	var ms := [(Time.get_ticks_usec() - t0) / 1000.0]
	t0 = Time.get_ticks_usec()
	IstGeo.sehir_ici(0.0, 0.0)
	ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	t0 = Time.get_ticks_usec()
	ord.call("plan")
	ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	t0 = Time.get_ticks_usec()
	var b := Yer.v2()
	ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	var l2: Array = [["sehir", Vector3(0, IstGeo.h(0, 60), 60)]]
	var og := IstBaglama._otag_v2()
	l2.append(["otag", Vector3(og.x, 0, og.y)])
	var gm := IstGeo.w(-500.0, 1750.0)
	l2.append(["galata", Vector3(gm.x, IstGeo.h(gm.x, gm.z), gm.z)])
	for y: Dictionary in IstGeo.yerler():
		var w: Vector3 = y["w"]
		if String(y["ad"]) == "Topkapı":
			l2.append(["kapi", Vector3(w.x, IstGeo.h(w.x, w.z), w.z)])
		elif String(y["ad"]) == "Blakhernai Sarayı":
			l2.append(["saray", Vector3(w.x, IstGeo.h(w.x, w.z), w.z)])
	var ks := IstGeo.yol("kara_suru")
	var km := ks[ks.size() / 2]
	l2.append(["sur_ustu", Vector3(km.x, IstGeo.h(km.x, km.y) + 9.0, km.y)])
	l2.append(["ordugah", Vector3(og.x + 60.0, 0, og.y + 40.0)])
	var b2 := ""
	for x: Array in l2:
		var t := String(Yer.bul(b, x[1]).get("tur", ""))
		if t != x[0]:
			b2 += "%s->%s " % [x[0], t]
	t0 = Time.get_ticks_usec()
	for i in 200:
		Yer.bul(b, l2[i % l2.size()][1])
	_say("İstanbul v2: %d bölge, %d nokta" % [b.size(), l2.size()], b2 == "", b2 + "betik %.0f, arazi %.0f, ordugâh planı %.0f, bölgeler %.1f ms; bir arama %.0f us" % (ms + [(Time.get_ticks_usec() - t0) / 200.0]))


# ---------------------------------------------------------------- yaşayan sahne

## z > 0 bölge; z < 0 dışarısı
func _bolge(kural: Dictionary, ek := {}) -> Array:
	var e := {"kural": kural}
	e.merge(ek)
	return [Yer.yap("deneme", "ordugah", func(p: Vector3) -> bool: return p.z > 0.0, 10, e)]


func _yeni(kural: Dictionary, ops := {}) -> void:
	if is_instance_valid(yk):
		yk.queue_free()
		await get_tree().process_frame
	GameState.flags["pocket"] = []
	pl.global_position = Vector3(0, 0.05, -4)
	pl.rotation.y = PI      # +z'ye bakar
	ops["bolgeler"] = _bolge(kural)
	yk = YK.kur(self, pl, hud, ops)
	yk.olc = true
	iz = []
	yk.kademe_degisti.connect(func(e: int, y: int, _b: String): iz.append("%d>%d" % [e, y]))
	yk.kagit_gosterildi.connect(func(k: String, _b: String): iz.append("kagit:" + k))
	yk.serbest.connect(func(_b: String, y: Vector3, c: bool): iz.append("serbest%s z=%.0f" % ["(cadir)" if c else "", y.z]))
	yk.yakalandi.connect(func(_b: String): iz.append("yakalandi"))
	yk.kovalama_bitti.connect(func(_k2: bool): iz.append("kacti"))
	yk.gizlendi.connect(func(t: String): iz.append("gizli:" + t))
	await get_tree().process_frame


func _git(hedef: Vector3, hiz: float, sn: float, bitince := Callable()) -> void:
	var t := 0.0
	while t < sn:
		var d := get_physics_process_delta_time()
		t += d
		if bitince.is_valid() and bitince.call():
			return
		if not pl.frozen and not pl.pinned:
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


func _nobetci() -> Node3D:
	for l: Array in yk._kadro.values():
		for k: Dictionary in l:
			if String(k["gorev"]) == "eslik":
				return k["n"]
	return null


func _izinli_yer() -> void:
	var izinli := {"sahip": "O", "O": [Yer.IZIN, Yer.IZIN], "kagit": ["tezkire"], "kilik": false}
	# 1) kâğıtsız: devriye gelir, dur der, dışarı kadar götürür
	await _yeni(izinli)
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	var ok := await _bekle(40.0, func() -> bool: return yk.kademe == YK.ESLIK)
	_say("kâğıtsız: dur, sonra eşlik", ok, " ".join(iz))
	var t := 0.0
	while t < 60.0 and yk.kademe == YK.ESLIK:
		var n := _nobetci()
		if n != null and pl.global_position.distance_to(n.global_position) > 2.6:
			await _git(n.global_position, 2.8, 0.2)
		else:
			await get_tree().physics_frame
		t += 0.2
	_say("eşlikle dışarı çıktı", pl.global_position.z < 0.5 and yk.caught == 0 and "serbest" in " ".join(iz), "z=%.1f · %s" % [pl.global_position.z, " ".join(iz)])
	# 2) tezkireyle: gösterir, serbest
	await _yeni(izinli)
	GameState.flags["pocket"] = ["tezkire"]
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	ok = await _bekle(40.0, func() -> bool: return "kagit:tezkire" in iz)
	await _bekle(6.0, func() -> bool: return false)
	_say("tezkireyle bırakıldı", ok and yk.kademe <= 1 and int(yk.izin["kademe"]) == 0, " ".join(iz))
	# 2b) konuşurken girip duran: söz bitince kıpırdamasa da görülür
	await _yeni(izinli)
	hud.line_open = true
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	await _bekle(3.0, func() -> bool: return false)
	var sakin: bool = yk.kademe == YK.SAKIN
	hud.line_open = false
	ok = await _bekle(40.0, func() -> bool: return yk.kademe >= YK.DUR)
	_say("konuşurken girip duranı söz bitince görürler", sakin and ok, " ".join(iz))
	# 3) görev izni: kimse karışmaz
	await _yeni(izinli)
	yk.gorev_izni(["ordugah"])
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	await _bekle(12.0, func() -> bool: return false)
	_say("görev izni", iz.is_empty() and yk.kusku == 0.0, " ".join(iz))


func _yasak_yer() -> void:
	var yasak := {"sahip": "B", "O": [Yer.YASAK, Yer.YASAK], "kagit": [], "kilik": false}
	# 4) düşman yeri: kovalar, yakalar, çadırdan salar; can gitmez
	await _yeni(yasak, {"cadir": {"B": Vector3(30, 0, -12)}})
	var hp := pl.hp
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	var ok := await _bekle(60.0, func() -> bool: return "yakalandi" in iz)
	await _bekle(8.0, func() -> bool: return not pl.frozen and not yk._busy)
	_say("yasak yer: kovaladı, yakaladı, çadırdan saldı", ok and pl.global_position.distance_to(Vector3(30, 0, -12)) < 1.5 and pl.hp == hp, "can %.0f · %s" % [pl.hp, " ".join(iz)])
	# 5) kaçış: koşar, samana girer. Girerken 9 m'den yakından görüldüyse çekip çıkarırlar, görülmediyse ararlar ve bırakırlar.
	#    Nöbetçinin çıktığı yer rastgele: görülmeden girilen bir deneme olana dek (en çok 5) yinelenir, her birinde sonuç kurala uymalı
	var s: Dictionary = {}
	var odak := ""
	var uydu := true
	var kurtuldu := false
	var denemeler: Array = []
	for i in 5:
		if not s.is_empty():
			(s["dugum"] as Node).queue_free()
		await _yeni(yasak)
		s = yk.saman_arabasi(Vector3(0, 0, 34), 0.0)
		await _git(Vector3(9.5, 0, 16), 3.0, 10.0, func() -> bool: return yk.kademe == YK.KOVALAMA)
		ok = await _bekle(30.0, func() -> bool: return yk.kademe == YK.KOVALAMA)
		await _git(Vector3(9.5, 0, 27), 5.2, 6.0)
		await _git(Vector3(8.5, 0, 33), 5.2, 3.0)
		await _git(s["giris"], 5.2, 4.0)
		await _bekle(1.0, func() -> bool: return pl.zone_focus != "")
		odak = pl.zone_focus
		pl.interacted.emit(odak)
		var goruldu: bool = yk._gizli_gorundu
		var bitti := await _bekle(40.0, func() -> bool: return "kacti" in iz or "yakalandi" in iz)
		denemeler.append("%s: %s" % ["görüldü" if goruldu else "görülmedi", " ".join(iz)])
		uydu = uydu and ok and bitti and "gizli:saman" in iz and ("yakalandi" if goruldu else "kacti") in iz
		if not goruldu:
			kurtuldu = "kacti" in iz
			break
		await _bekle(8.0, func() -> bool: return not pl.frozen and not yk._busy)
	_say("samana saklandı, bulamadılar", uydu and kurtuldu, "odak=%s · %s" % [odak, " | ".join(denemeler)])
	await _bekle(0.6, func() -> bool: return false)
	var icinde: bool = yk.gizli() and pl.pinned
	pl.interacted.emit(pl.zone_focus)
	_say("samandan çıktı", icinde and not pl.pinned and not yk.gizli() and absf(pl.eye_height - pl.eye_rest) < 0.01)
	(s["dugum"] as Node).queue_free()
	# 6) görev yerinde çalma: gören yoksa sayılmaz, gören askerin önünde sayılır
	await _yeni({"sahip": "O", "O": [Yer.SERBEST, Yer.SERBEST], "kagit": [], "kilik": true})
	await _git(Vector3(0, 0, 10), 3.0, 6.0)
	var yok: bool = yk.olay("calma")
	var asker := Person.new({"coat": Color("b3262d"), "hat": "bork", "mustache": true})
	add_child(asker)
	asker.global_position = Vector3(0, 0, 15)
	asker.rotation.y = PI
	await _bekle(0.5, func() -> bool: return false)
	var bos: bool = yk._gozcu.is_empty()      # serbest yerde tarama yok: olay() kendisi bakmalı
	var var_: bool = yk.olay("calma")
	ok = await _bekle(20.0, func() -> bool: return "1>2" in iz or "0>2" in iz)
	_say("çalma: yalnız gören varsa", not yok and bos and var_ and ok, "liste boştu %s · %s" % [bos, " ".join(iz)])
	asker.queue_free()
	# 7) sırada oturma: yanına gelince istem, oturunca göz iner, zıplama tuşu kaldırır
	await _yeni({"sahip": "O", "O": [Yer.GOZ, Yer.GOZ], "kagit": [], "kilik": true})
	var b: Dictionary = yk.bank(Vector3(3, 0, 8), 0.0)
	await _git(b["giris"], 3.0, 8.0)
	await _bekle(1.0, func() -> bool: return pl.zone_focus != "")
	pl.interacted.emit(pl.zone_focus)
	await _bekle(0.8, func() -> bool: return false)
	var oturdu: bool = pl.pinned and pl.seated and yk.gizli() and pl.eye_height < 1.2
	Input.action_press("jump")
	await _bekle(0.3, func() -> bool: return false)
	Input.action_release("jump")
	var kalkti := await _bekle(0.6, func() -> bool: return not pl.pinned)
	var tepe := [pl.global_position.y]
	await _bekle(0.8, func() -> bool:
		tepe[0] = maxf(tepe[0], pl.global_position.y)
		return false)
	_say("sıraya oturdu, kalktı, zıplamadı", oturdu and kalkti and not pl.seated and absf(pl.eye_height - pl.eye_rest) < 0.05 and tepe[0] < 0.3,
		"oturdu %s, kalktı %s, en yüksek %.2f m, göz %.2f · %s" % [oturdu, kalkti, tepe[0], pl.eye_height, " ".join(iz)])
	(b["dugum"] as Node).queue_free()
	# 8) Trespass yerine: içeri giren yakalanıp güvenli yere bırakılır
	yk.queue_free()
	pl.global_position = Vector3(0, 0.05, -4)
	yk = YK.trespass_gibi(self, pl, hud, func(p: Vector3) -> bool: return p.z > 0.0, func() -> Vector3: return Vector3(-9, 0, -9), Vector3(6, 0, 20))
	yk.olc = true
	await _git(Vector3(0, 0, 12), 3.0, 8.0)
	ok = await _bekle(40.0, func() -> bool: return yk.caught == 1 and not yk._busy)
	_say("Trespass bağlantısıyla aynı", ok and pl.global_position.distance_to(Vector3(-9, 0, -9)) < 1.0 and yk is Trespass)
	# 9) yakalanırken kural kaldırılırsa oyuncu donuk, ekran karanlık kalmaz
	await _yeni(yasak)
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	ok = await _bekle(60.0, func() -> bool: return "yakalandi" in iz)
	yk.queue_free()
	await _bekle(1.5, func() -> bool: return false)
	_say("yakalanırken kaldırıldı", ok and not pl.frozen and not hud.is_faded())
	# 10) kalabalığa karışma
	await _yeni({"sahip": "O", "O": [Yer.GOZ, Yer.GOZ], "kagit": [], "kilik": true}, {"kalabalik": func(_p: Vector3) -> int: return 4})
	await _git(Vector3(0, 0, 8), 3.0, 5.0)
	await _bekle(0.5, func() -> bool: return false)
	_say("kalabalığa karıştı", yk.karisti)


## z > 0 baştan sona kurallı; asıl çevre 1400 m
func _genis(kural: Dictionary, ops := {}, tur := "ordugah") -> void:
	await _yeni(kural, ops)
	yk.bolgeler = [Yer.yap("deneme", tur, func(p: Vector3) -> bool: return absf(p.x) < 1400.0 and absf(p.z) < 1400.0, 10, {"kural": kural})]
	yk._bolge_p = Vector3.INF


func _uzak_yer() -> void:
	var izinli := {"sahip": "O", "O": [Yer.IZIN, Yer.IZIN], "kagit": ["tezkire"], "kilik": false}
	# 11) dışarısı çok uzak (ordugâhın ortası): uyarıp salar; ne eşlik ne kovalama yinelenir
	await _genis(izinli)
	pl.global_position = Vector3(0, 0.05, 5)
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	var ok := await _bekle(40.0, func() -> bool: return "serbest" in " ".join(iz))
	await _git(Vector3(12, 0, 14), 3.0, 8.0)
	await _git(Vector3(-6, 0, 10), 3.0, 8.0)
	await _bekle(30.0, func() -> bool: return false)
	var yazi := " ".join(iz)
	_say("yerin ortasında uyarıp salar, yinelemez", ok and yazi.count("serbest") == 1 and yk.caught == 0 and yk.kademe <= 1 and int(yk.izin["kademe"]) == Yer.GOZ, yazi)
	# 12) düşman yerinin ortası: yakalanınca çadırdan salınır, çıkacak kadar süre tanınır, sonra yeniden yasak
	var yasak := {"sahip": "B", "O": [Yer.YASAK, Yer.YASAK], "kagit": [], "kilik": false}
	await _genis(yasak, {"cadir": {"B": Vector3(30, 0, -12)}})
	ok = await _bekle(60.0, func() -> bool: return "serbest(cadir)" in " ".join(iz))
	await _bekle(20.0, func() -> bool: return false)
	var bir: bool = yk.caught == 1 and int(yk.izin["kademe"]) == Yer.GOZ
	var bitti := await _bekle(90.0, func() -> bool: return int(yk.izin["kademe"]) == Yer.YASAK)
	_say("düşman yerinin ortasında süre tanır", ok and bir and bitti, " ".join(iz))
	# 13) çadır yerin içinde, Tolga kıpırdamıyor: bir kez kolundan tutulup dışarı bırakılır, çadıra dönülmez
	await _yeni(yasak, {"cadir": {"B": Vector3(0, 0, 25)}})
	await _git(Vector3(0, 0, 14), 3.0, 8.0)
	ok = await _bekle(60.0, func() -> bool: return "serbest(cadir)" in " ".join(iz))
	await _bekle(80.0, func() -> bool: return pl.global_position.z < 0.5 and not yk._busy)
	await _bekle(15.0, func() -> bool: return false)
	_say("çadırdan sonra yürümeyeni dışarı çıkarır, döngü yok", ok and pl.global_position.z < 0.5 and yk.caught == 2, "z=%.1f · %s" % [pl.global_position.z, " ".join(iz)])
	# 14) gerçek ordugâhın ortası (eski dünya): çıkış bulunur, izinli ve karada
	await _yeni(yasak)
	yk.bolgeler = Yer.v1()
	yk._cerceve_oto = true
	yk._ops["taraf"] = ""
	yk._ops["saat"] = func() -> float: return 23.0
	yk._son_sahip = "O"
	yk._kisi_yenile()
	yk._last_safe = Vector3.INF
	Props.solid(self, Vector3(3000, 0.4, 3000), Vector3(0, -0.7, 0), Color("6a6a60"))
	pl.global_position = Vector3(0, 0.05, 450)
	await get_tree().physics_frame
	await get_tree().physics_frame
	yk._bolge_bak(pl.global_position)
	var t0 := Time.get_ticks_usec()
	var c: Vector3 = yk._cikis_bul()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var onc := int(yk.izin["kademe"])
	var id := String(yk.bolge.get("id", ""))
	yk._eslik_et(null)
	_say("ordugâhın ortasından çıkış", onc == Yer.IZIN and c != Vector3.INF and yk.nokta_izni(c) <= Yer.GOZ and not World1453.is_water(c.x, c.z) and yk.kademe == YK.SAKIN and int(yk.izin["kademe"]) == Yer.GOZ,
		"%s kademe %d → çıkış %s, %.0f m, %.1f ms · %s" % [id, onc, c.snappedf(1.0), c.distance_to(pl.global_position), ms, " ".join(iz)])
	# 15) otağın önü: gece ordugâhı da kâğıt soruyor, oraya kadar götürür
	var ot := World1453.to_world("camp", CampDay.OTAG_POS)
	pl.global_position = Vector3(ot.x, 0.05, ot.z)
	yk._temiz.clear()
	yk._bolge_bak(pl.global_position)
	id = String(yk.bolge.get("id", ""))
	yk._eslik_et(null)
	_say("otağdan ordugâha eşlik", id == "otag" and yk.kademe == YK.ESLIK and String(Yer.bul(yk.bolgeler, yk._cikis).get("id", "")) == "ordugah" and int(yk.izin["kademe"]) == Yer.IZIN,
		"%s → %.0f m ötede %s" % [id, yk._yatay_v(yk._cikis, pl.global_position), Yer.bul(yk.bolgeler, yk._cikis).get("id", "")])
	pl.global_position = Vector3(0, 0.05, -4)


## Ara sahne, kapatma, kaldırma: hiçbir şey asılı kalmaz
func _toplama() -> void:
	var goz := {"sahip": "O", "O": [Yer.GOZ, Yer.GOZ], "kagit": [], "kilik": true}
	var yasak := {"sahip": "B", "O": [Yer.YASAK, Yer.YASAK], "kagit": [], "kilik": false}
	var otur := func() -> Dictionary:
		var b: Dictionary = yk.bank(Vector3(3, 0, 8), 0.0)
		await _git(b["giris"], 3.0, 8.0)
		await _bekle(1.0, func() -> bool: return pl.zone_focus != "")
		return b
	# 16) otururken: ara sahne taşır · sustur · enabled = false
	var b := ""
	for nasil: String in ["sahne", "sustur", "kapat"]:
		await _yeni(goz)
		var s: Dictionary = await otur.call()
		pl.interacted.emit(pl.zone_focus)
		await _bekle(0.8, func() -> bool: return false)
		if not (pl.pinned and yk.gizli()):
			b += nasil + ": oturmadı; "
		var yer := Vector3(-20, 0.05, -20)
		match nasil:
			"sahne":
				hud.cinematic = true
				pl.frozen = true
				pl.global_position = yer
				await _bekle(1.0, func() -> bool: return false)
				hud.cinematic = false
				pl.frozen = false
			"sustur":
				yk.sustur()
				if pl.pinned:
					b += "sustur: hemen bırakmadı; "
				pl.global_position = yer
			"kapat":
				yk.enabled = false
				await _bekle(0.5, func() -> bool: return false)
				yer = s["giris"]
		Input.action_press("move_forward")
		await _bekle(0.7, func() -> bool: return false)
		Input.action_release("move_forward")
		await _bekle(0.5, func() -> bool: return false)
		if pl.pinned or pl.seated or yk.gizli() or absf(pl.eye_height - pl.eye_rest) > 0.05 or pl.global_position.distance_to(yer) > 9.0 or pl.global_position.distance_to(yer) < 0.3 or hud.prompt_text() != "":
			b += "%s: sabit %s oturur %s göz %.2f yer %s istem '%s'; " % [nasil, pl.pinned, pl.seated, pl.eye_height, pl.global_position.snappedf(0.1), hud.prompt_text()]
		(s["dugum"] as Node).queue_free()
	_say("otururken ara sahne, sustur, kapatma", b == "", b)
	# 17) bölümün odak işlevi istemi silse de sıranın istemi kalır; kural kaldırılınca gider; atta (pinned) E sıraya gitmez
	await _yeni(goz)
	var sil := func(_id: String) -> void: hud.set_prompt("")
	pl.focus_changed.connect(sil)
	var s2: Dictionary = await otur.call()
	await _bekle(0.6, func() -> bool: return false)
	var kaldi := hud.prompt_text()
	yk._gizle_bak(Vector3(0, 0, -50))
	pl.pinned = true
	yk._gizle_bak(pl.global_position)
	var bagli: bool = pl.zone_focus == "" and yk._yakin.is_empty()
	yk._gir(s2)
	bagli = bagli and not yk.gizli()
	pl.pinned = false
	yk._gizle_bak(pl.global_position)
	await _bekle(0.3, func() -> bool: return false)
	var once := hud.prompt_text()
	yk.queue_free()
	await _bekle(0.3, func() -> bool: return false)
	_say("istem kalır, kaldırılınca gider, atta sıraya geçmez", kaldi != "" and once != "" and hud.prompt_text() == "" and bagli and pl.zone_focus == "", "'%s' → '%s', atta %s" % [kaldi, hud.prompt_text(), bagli])
	pl.focus_changed.disconnect(sil)
	(s2["dugum"] as Node).queue_free()
	# 17b) kolla: X oturur, A kaldırır; istem kol düğmesiyle yazılır, kalkınca silinir
	await _yeni(goz)
	s2 = await otur.call()
	await _bekle(0.3, func() -> bool: return false)
	var kol := func(d: JoyButton) -> void:
		for bas: bool in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = d
			e.pressed = bas
			e.pressure = 1.0 if bas else 0.0
			Input.parse_input_event(e)
			await _bekle(0.25, func() -> bool: return false)
	var klavye := hud.prompt_text()
	await kol.call(JOY_BUTTON_X)
	await _bekle(0.8, func() -> bool: return false)
	var kolda := hud.prompt_text()
	var oturdu: bool = yk.gizli() and pl.pinned
	await kol.call(JOY_BUTTON_A)
	await _bekle(0.5, func() -> bool: return false)
	var kalkti: bool = not yk.gizli() and not pl.pinned
	pl.global_position = Vector3(-20, 0.05, 8)
	await _bekle(0.6, func() -> bool: return false)
	_say("kolla oturur, kalkar", oturdu and kalkti and kolda != "" and not kolda.contains("E") and hud.prompt_text() == "", "klavyede '%s', kolda '%s', sonda '%s'" % [klavye, kolda, hud.prompt_text()])
	(s2["dugum"] as Node).queue_free()
	GameState.pad = false
	# 18) kovalanırken kaldırılır ve kapatılır: çubuk, uyarı, müzik gider; kapatınca nöbetçi donmaz
	b = ""
	for nasil: String in ["kaldir", "kapat"]:
		Audio.music("camp")
		var m0 := Audio.current_music()
		await _yeni(yasak)
		await _git(Vector3(0, 0, 14), 3.0, 8.0)
		await _bekle(40.0, func() -> bool: return yk.kademe == YK.KOVALAMA and hud._chase_box.visible)
		if not hud._chase_box.visible:
			b += nasil + ": çubuk hiç açılmadı; "
		if nasil == "kaldir":
			yk.queue_free()
		else:
			yk.enabled = false
		await _bekle(0.3, func() -> bool: return false)
		if hud._chase_box.visible or hud._qte.visible or Audio.current_music() != m0:
			b += "%s: çubuk %s uyarı %s müzik %s; " % [nasil, hud._chase_box.visible, hud._qte.visible, Audio.current_music()]
		if nasil == "kapat":
			pl.rotation.y = 0.0
			var gitti := await _bekle(40.0, func() -> bool: return not yk._acik_kadro)
			if not gitti or yk._goz.visible:
				b += "kapat: nöbetçi kaldı; "
	_say("kovalanırken kaldırma, kapatma", b == "", b)
	pl.rotation.y = PI
	# 19) göz karartmanın altında ve karanlıkta kapalı
	await _yeni(goz)
	await _git(Vector3(0, 0, 8), 3.0, 5.0)
	yk.kusku = 15.0
	yk._goz.goster(0.15, 0)
	var acik: bool = yk._goz.visible and yk._goz.get_index() < hud._fade.get_index()
	pl.frozen = true
	for i in 4:      # süre değil kare sayılır: yavaş makinede 0,2 sn tek kareye sığıyor, kuralın karesi henüz işlememiş oluyordu
		await get_tree().process_frame
	_say("göz karartmanın altında, ara sahnede kapalı", acik and not yk._goz.visible, "açıktı %s, kapandı %s" % [acik, not yk._goz.visible])
	pl.frozen = false
	# 20) kalabalık: yerin kendi askeri sayılmaz, halk sayılır
	await _yeni(goz)
	await _git(Vector3(0, 0, 10), 3.0, 6.0)
	var sonuc: Array = []
	for hat: String in ["bork", "scarf"]:
		var l: Array = []
		for i in 3:
			var p := Person.new({"coat": Color("8a5a3a"), "hat": hat})
			p.set_meta("no_talk", true)
			if hat == "scarf":
				p.set_meta("street_role", "WOMB")
			add_child(p)
			p.global_position = pl.global_position + Vector3(-1.5 + i * 1.5, 0, 1.6)
			l.append(p)
		yk._tara_basla()
		while yk._li < yk._liste.size():
			yk._tara_adim()
		sonuc.append([yk._kalabalik, yk._gozcu.size()])
		for p: Node in l:
			p.free()
	_say("nöbetçiler kalabalık sayılmaz", sonuc == [[0, 3], [3, 0]], str(sonuc))
	# 21) yazılar: Bizans yanlısına, yan tutmayana 'düşman tarafı', 'kendi tarafına attı' denmez
	yk._ops["taraf"] = "B"
	yk._kisi_yenile()
	var kb: String = yk._kart(false, true, "B")
	yk._ops["taraf"] = "O"
	yk._kisi_yenile()
	_say("yakalanma kartı tarafa göre", kb != tr("UI_TRESPASS_CAUGHT") and yk._kart(false, true, "B") == tr("UI_TRESPASS_CAUGHT") and yk._kart(false, false, "B") != tr("UI_TRESPASS_CAUGHT"), "'%s'" % kb)
	# 22) altyazıdaki ad konuşanın kendisi: gören sarıklı azapsa "Yeniçeri" yazılmaz
	await _yeni({"sahip": "O", "B": [Yer.IZIN, Yer.IZIN], "kagit": [], "kilik": false})
	await _git(Vector3(0, 0, 8), 3.0, 5.0)
	var adlar: Array = []
	for hat: String in ["azap", "bork"]:
		var p := Person.new({"coat": Color("8a5a3a"), "hat": hat})
		p.set_meta("no_talk", true)
		add_child(p)
		p.global_position = pl.global_position + Vector3(0, 0, 3)
		await _bekle(20.0, func() -> bool: return not hud.street_busy())
		yk._soyle(p, "dur", true)
		await get_tree().process_frame
		adlar.append(hud.last_line_name)
		p.free()
	_say("altyazıdaki ad konuşanın kendisi", adlar == ["UI_STREET_AZAP", "UI_STREET_JAN"], str(adlar))
	# 23) çadır: karanlıktaki yazı gibi arkasında salınır; arkası doluysa önünde
	await _yeni(yasak)
	var cadir: Node3D = yk.nobetci_cadiri("B", Vector3(30, 0, -12), 0.0)
	var yerler: Array = []
	for dolu: bool in [false, true]:
		if dolu:
			Props.solid(self, Vector3(3, 2.4, 1.6), Vector3(30, 1.2, -15.4), Color("8a8a80"))
			await get_tree().physics_frame
			await get_tree().physics_frame
		await _git(Vector3(0, 0, 14), 3.0, 8.0)
		await yk._catch()
		await _bekle(8.0, func() -> bool: return not yk._busy)
		yerler.append(roundi(pl.global_position.z * 10.0))
	cadir.queue_free()
	_say("çadırın arkasında, doluysa önünde salınır", yerler == [-154, -86], str(yerler))


func _butce() -> void:
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	var l: Array = []
	await _yeni({"sahip": "O", "O": [Yer.SERBEST, Yer.SERBEST], "kagit": [], "kilik": true})
	await _git(Vector3(0, 0, 8), 3.0, 5.0)
	await _bekle(2.0, func() -> bool: return false)
	l.append(await _olc("duran", Vector3.INF, 3.0))
	l.append(await _olc("yuruyen", Vector3(20, 0, 20), 3.0))
	await _yeni({"sahip": "B", "O": [Yer.YASAK, Yer.YASAK], "kagit": [], "kilik": false})
	for i in 160:
		var p := Person.new({"coat": Color("8a6a4a")})
		p.set_meta("no_talk", true)
		add_child(p)
		p.process_mode = Node.PROCESS_MODE_DISABLED      # kendi işi kareyi 100 ms'ye çıkarmasın; kuralın taradığı kişi sayısı aynı
		p.global_position = Vector3(-30 + (i % 20) * 3.0, 0, 40 + (i / 20) * 2.5)
	await _git(Vector3(0, 0, 12), 3.0, 8.0)
	await _bekle(20.0, func() -> bool: return yk.kademe == YK.KOVALAMA)
	l.append(await _olc("kovalanan (160 kişilik kalabalıkta)", Vector3(60, 0, 10), 8.0, 5.2))
	_dokum()
	var en := 0.0
	var yz := ""
	for x: Array in l:
		en = maxf(en, x[1])
		yz += "%s ort %.0f us, ortanca %d, yüzde 95'i %d altı, en uzun %d, saniyede %.0f kare; " % x
	_say("kare bütçesi (ortalama 300 us altı)", en < 300.0, yz)


func _olc(ad: String, hedef: Vector3, sn: float, hiz := 3.0) -> Array:
	yk.us_l = PackedInt32Array()
	var b0 := Time.get_ticks_usec()
	if hedef == Vector3.INF:
		await _bekle(sn, func() -> bool: return false)
	else:
		await _git(hedef, hiz, sn)
	var u: PackedInt32Array = yk.us_l
	var hizi := u.size() * 1e6 / (Time.get_ticks_usec() - b0)
	u.sort()
	var t := 0.0
	# Makine doluyken işletim sistemi süreci birkaç kez durduruyor: en uzun %2 ortalamaya katılmaz (ayrıca yazılır)
	var n := maxi(1, u.size())
	var son := maxi(1, int(n * 0.98))
	for i in son:
		t += u[i]
	return [ad, t / son, u[n / 2], u[int(n * 0.95)], u[-1], hizi]


## Kovalama karesinin parçaları: hangisi kaç us (gerçek kişi modeliyle)
func _dokum() -> void:
	var g: Person = null
	var kt: Dictionary = {}
	for x: Dictionary in yk._kadro.get(yk._son_sahip, []):
		if String(x["gorev"]) != "yok":
			g = x["n"]
			kt = x
			break
	if g == null:
		return
	var y0 := g.global_position
	var kaydir := func() -> void: g.global_position += Vector3(0.001, 0, 0)
	var l := {"konum yaz": kaydir, "yol dene": func() -> void: Unclip.free_step(g, Vector3(0.4, 0, 0)),
		"zemin": func() -> void: Unclip.floor_y(g, y0, 0.9, 2.5), "adım": func() -> void: yk._yuru(kt, y0 + Vector3(9, 0, 0), 4.7, 1.0, 0.0),
		"görüş": func() -> void: yk._bakan(), "tara": func() -> void:
			yk._tara_basla()
			yk._tara_adim(), "düşün": func() -> void: yk._dusun(0.0, pl.global_position), "kadro": func() -> void: yk._kadro_yurut(0.0),
		"kadro yürür": func() -> void: yk._kadro_yurut(0.016), "bütün kare": func() -> void: yk._kare(0.016), "düello grubu": func() -> void: get_tree().get_nodes_in_group("active_duel").is_empty(),
		"göz çiz": func() -> void: yk._goz.goster(0.8, 4, false), "sayaç": func() -> void: yk._kov_yaz(0.5, true)}
	var yz := ""
	for ad: String in l:
		var u := PackedInt32Array()
		for i in 41:
			var t0 := Time.get_ticks_usec()
			(l[ad] as Callable).call()
			u.append(Time.get_ticks_usec() - t0)
		u.sort()
		yz += "%s %d, " % [ad, u[20]]
	printerr("DOKUM (us, ortanca) " + yz)
