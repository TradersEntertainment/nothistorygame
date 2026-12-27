extends Node
## Yol ağı ve tarif denemesi (görüntüsüz): bash arac/bassiz.sh res://tests/_cevre/acik_yol_agi.tscn
## Eski dünya ağı oyunun kendi işlevleriyle denetlenir (World1453.is_water, CityPlan); sonra bir oyuncu tarifi izler, sapar, varır.
const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const KAYNAK := preload("res://scripts/acikdunya/yol_kaynak.gd")
const TARIF := preload("res://scripts/acikdunya/yol_tarifi.gd")

var _g: FileAccess
var _hata := 0


func _yaz(s: String) -> void:
	print("YOLAGI " + s)
	if _g:
		_g.store_line(s)
		_g.flush()


func _bak(ad: String, tamam: bool, ek := "") -> void:
	if not tamam:
		_hata += 1
	_yaz("%s %s %s" % ["TAMAM" if tamam else "HATA ", ad, ek])


func _ready() -> void:
	_g = FileAccess.open("D:/oyun_gecici/mini_yol/deneme.txt", FileAccess.WRITE)
	_yaz("hazir %d ms" % Time.get_ticks_msec())
	await _eski()
	await _tarif()
	await _kararlar()
	_yaz("BITTI hata=%d" % _hata)
	get_tree().quit()


func _eski() -> void:
	KAYNAK.iste("eski")
	var t0 := Time.get_ticks_msec()
	while KAYNAK.hazir("eski") == null and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	var ag := KAYNAK.hazir("eski")
	_bak("eski ag yuklendi", ag != null, "ms=%d" % (Time.get_ticks_msec() - t0))
	if ag == null:
		return
	# Sudan geçen kenar (iskele, köprü, su yolu dışında), oyunun kendi su işleviyle 2 m'de bir
	var kotu := 0
	for i in ag.ea.size():
		if ag.et[i] in [AG.SU, AG.ISKELE, AG.KOPRU]:
			continue
		var a: Vector2 = ag.p[ag.ea[i]]
		var b: Vector2 = ag.p[ag.eb[i]]
		var k := maxi(1, int(a.distance_to(b) / 2.0))
		for j in k + 1:
			var q := a.lerp(b, float(j) / k)
			if World1453.is_water(q.x, q.y) and not (ag.et[i] in [AG.KAPI, AG.YOL] and absf(q.x + 706.0) < 8.0):
				kotu += 1
				if kotu < 6:
					_yaz("  su: tur=%d %s %s" % [ag.et[i], a.round(), b.round()])
				break
	_bak("eski: sudan gecen kenar yok", kotu == 0, "kotu=%d / %d" % [kotu, ag.ea.size()])
	# Pişmiş şehir planı bugünkü CityPlan ile aynı mı (plan değişirse ağ yeniden pişirilmeli)
	var g := CityPlan.graph()
	var eksik := 0
	for e: Vector2i in CityPlan._e:
		var m := (CityPlan._p[e.x] + CityPlan._p[e.y]) * 0.5
		var y: Dictionary = ag.en_yakin(m, "yaya")
		if y.is_empty() or float(y["uzak"]) > 1.5:
			eksik += 1
	_bak("eski: sehir plani guncel", eksik <= 4, "eksik=%d / %d" % [eksik, CityPlan._e.size()])
	_yaz("plan kenar %d" % (g["edges"] as Array).size())


func _tarif() -> void:
	MapView.v2 = false
	var alan := Node3D.new()
	alan.transform = World1453.region("byz_aya").affine_inverse()      # bölümün dünyası gibi kaydırılmış ve dönmüş
	alan.add_to_group(MapView.GROUP)
	add_child(alan)
	var pl := CharacterBody3D.new()
	pl.add_to_group("player")
	add_child(pl)
	var t := TARIF.new()
	add_child(t)
	var olay := {"hazir": 0, "sap": 0, "don": 0, "var": 0, "kapi": ""}
	t.yol_hazir.connect(func(_b: float, _s: float) -> void: olay["hazir"] += 1)
	t.saptin.connect(func() -> void: olay["sap"] += 1)
	t.dondun.connect(func(_a: float) -> void: olay["don"] += 1)
	t.vardi.connect(func() -> void: olay["var"] += 1)
	t.kapi_kapali.connect(func(ad: String) -> void: olay["kapi"] = ad)
	var bas := Vector2(-300, -300)
	var son := Vector2(-520, -1380)
	var yere := func(q: Vector2) -> Vector3: return alan.to_global(Vector3(q.x, World1453.surface_h(q.x, q.y), q.y))
	pl.global_position = yere.call(bas)
	t.taraf("bizans")
	t.hedef_ver(yere.call(son))
	await _bekle(func() -> bool: return t.yol_var())
	_bak("tarif: yol geldi", t.yol_var(), "boy=%d m sure=%d sn dolambac=%.2f" % [t.kalan_m(), t.kalan_sn(), t.kalan_m() / bas.distance_to(son)])
	# Oyuncu yolu izler (hızlı: karede 1,2 m); yarıda 40 m yana sapar
	var yol: PackedVector2Array = t.yol()
	var s := AG.birikim(yol)
	var kalan0 := t.kalan_m()
	var y := 0.0
	var kare := 0
	while y < s[s.size() - 1] * 0.4:
		y += 1.2
		pl.global_position = yere.call(AG.boyda(yol, s, y))
		await get_tree().process_frame
		kare += 1
	await _bekle(func() -> bool: return kalan0 - t.kalan_m() > y - 12.0, 2.0)
	_bak("tarif: kalan yol azaliyor", absf(kalan0 - t.kalan_m() - y) < 12.0, "yurunen=%d azalan=%d" % [y, kalan0 - t.kalan_m()])
	_bak("tarif: yolda yeniden hesap yok", olay["hazir"] == 1, str(olay))
	pl.global_position = yere.call(AG.boyda(yol, s, y) + Vector2(38, 24))
	await _bekle(func() -> bool: return olay["hazir"] >= 2, 6.0)
	_bak("tarif: sapinca yeniden hesap", olay["sap"] == 1 and olay["hazir"] == 2, str(olay))
	pl.global_position = yere.call(son + Vector2(2, 1))
	await _bekle(func() -> bool: return olay["var"] > 0, 4.0)
	_bak("tarif: varis", olay["var"] == 1 and not t.yol_var(), str(olay))
	# Kuşatmada surun dışına yol yok: kapıya kadar gelir, kapıyı söyler
	pl.global_position = yere.call(Vector2(-200, -200))
	t.hedef_ver(yere.call(Vector2(30, 457)))
	await _bekle(func() -> bool: return olay["kapi"] != "", 6.0)
	_bak("tarif: kapali kapi", str(olay["kapi"]).begins_with("kara_"), "kapi=%s kalan=%d m" % [olay["kapi"], t.kalan_m()])
	t.taraf("fetih")
	olay["hazir"] = 0
	await _bekle(func() -> bool: return olay["hazir"] > 0, 6.0)
	_bak("tarif: fetihten sonra acik", t.yol_var() and t._tam, "kalan=%d m sure=%d sn" % [t.kalan_m(), t.kalan_sn()])
	# Bütçe: dururken ve yürürken _process
	var us := 0
	for i in 300:
		var u := Time.get_ticks_usec()
		t._process(0.016)
		us += Time.get_ticks_usec() - u
	_bak("tarif: dururken", us / 300.0 < 100.0, "ort=%.1f us" % (us / 300.0))
	yol = t.yol()
	s = AG.birikim(yol)
	us = 0
	for i in 300:
		pl.global_position = yere.call(AG.boyda(yol, s, i * 0.09))
		var u := Time.get_ticks_usec()
		t._process(0.016)
		us += Time.get_ticks_usec() - u
	_bak("tarif: yururken", us / 300.0 < 300.0, "ort=%.1f us" % (us / 300.0))


## Tarifin kararları: yeni tarife geçmez, ağ yenilense de kalır; dur() süren hesabı iptal eder; kaybolup dönen hedef; işaretin yapımı
func _kararlar() -> void:
	var alan := MapView.field(get_tree())
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	pl.global_position = alan.to_global(Vector3(-300, 0, -300))
	var h := {"p": alan.to_global(Vector3(-520, 0, -1380))}
	var hedef := func() -> Variant: return h["p"]
	var bitti := func(t: Node) -> bool: return t.yol_var() and not t.get("_kuyruk") and int(t.get("_is")) < 0
	var t := TARIF.new()
	add_child(t)
	t.taraf("bizans")
	t.kapi("kopru", true)
	t.alan_kapat("yikinti", Rect2(-420, -700, 160, 160))
	t.hedef_ver(hedef)
	await _bekle(func() -> bool: return bitti.call(t))
	_bak("karar: bolumun kapisi ve kapali alani", t.ag().kapi_acik("kopru") and not (t.ag()._yasak as Dictionary).is_empty(), "yasak kenar=%d" % t.ag()._yasak.size())
	KAYNAK._ag.clear()                                   # ağ yeniden kurulur (yol_ekle, dünya geçişi)
	t.hedef_ver(hedef)
	await _bekle(func() -> bool: return bitti.call(t))
	_bak("karar: ag yenilenince kalir", t.ag().kapi_acik("kopru") and not (t.ag()._yasak as Dictionary).is_empty())
	h["p"] = null
	await _bekle(func() -> bool: return not t.yol_var(), 2.0)
	var silindi: bool = not t.yol_var()
	h["p"] = alan.to_global(Vector3(-520, 0, -1380))
	await _bekle(func() -> bool: return t.yol_var(), 6.0)
	_bak("tarif: hedef bir an yok olup doner", silindi and t.yol_var())
	t.hedef_ver(alan.to_global(Vector3(-100, 0, -900)))
	await _bekle(func() -> bool: return int(t.get("_is")) >= 0, 4.0)
	t.dur()
	await get_tree().create_timer(1.2).timeout
	_bak("tarif: dur() suren hesabi iptal eder", not t.yol_var())
	t.queue_free()
	t = TARIF.new()
	add_child(t)
	t.taraf("bizans")
	t.hedef_ver(hedef)
	await _bekle(func() -> bool: return bitti.call(t))
	_bak("karar: yeni tarife gecmez", not t.ag().kapi_acik("kopru") and (t.ag()._yasak as Dictionary).is_empty())
	# Haritadaki iz asıl yolun üstünde: her metrede aradaki uzaklık
	var en := 0.0
	var s: PackedFloat32Array = t.get("_s")
	for i in 100:
		var m := s[s.size() - 1] * i / 99.0
		en = maxf(en, AG.boyda(t.get("_yol"), s, m).distance_to(AG.boyda(t.get("_ciz"), t.get("_cs"), m)))
	_bak("tarif: iz oyuncunun yerinden baslar", en < 3.0, "en cok %.1f m" % en)
	# İki işaret iş parçacığında örülür; ana parçacıkta yalnız sahneye eklenir
	var u := Time.get_ticks_usec()
	t.call("_isaret_hazirla")
	var u1 := Time.get_ticks_usec() - u
	var u2 := 0
	var t0 := Time.get_ticks_msec()
	while (t.get("_isaret") as Array).is_empty() and Time.get_ticks_msec() - t0 < 20000:
		u = Time.get_ticks_usec()
		t.call("_isaret_al")
		u2 = maxi(u2, Time.get_ticks_usec() - u)
		await get_tree().process_frame
	_bak("isaret: ana parcacikta", (t.get("_isaret") as Array).size() == 2 and u2 < 3000, "baslatma=%d us, en uzun kare=%d us, hazir=%d ms" % [u1, u2, Time.get_ticks_msec() - t0])
	t.queue_free()


func _bekle(f: Callable, sn := 25.0) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < sn * 1000.0:
		await get_tree().process_frame
