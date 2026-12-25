extends Node
## Kayık yolunun kareleri: Galata rıhtımında (10g) iskele, kendi kayığın, kayıkçı ve devriye kurar, sürer, oyuncunun gözünden
## ve dışarıdan çeker; gerçek dünyada karşı kıyıya geçer, iskeleden düşünce nereye döndüğüne bakar. "WW", "YOL" satırları günlükte.
##   ET=kayik_kare bash C:/oyun/arac/kapak.sh 10g --bekle=12 --kodbekle=400 --kod='var n = load("res://tests/_cevre/acik_kayik_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Çıktı: C:/oyun/kare/kapak/kayik_*.jpg
const Kayik := preload("res://scripts/acikdunya/kayik_yol.gd")

var ch: Node
var pl: Player
var hud: Hud
var kam: Camera3D


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kadar(kosul: Callable, en_cok: float) -> bool:
	var t := 0.0
	while t < en_cok and not kosul.call():
		await get_tree().process_frame
		t += get_process_delta_time()
	return kosul.call()


func kaydet(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/kayik_%s.jpg" % ad, 0.93)
	print("KAPAK kayik_%s" % ad)


## Oyuncunun gözünden (ekran yazılarıyla)
func goz(ad: String) -> void:
	pl.camera.current = true
	hud.visible = true
	await get_tree().create_timer(0.25, true, false, true).timeout
	await kaydet(ad)


## Dışarıdan (yazısız)
func dis(ad: String, c: Vector3, b: Vector3, fov := 50.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	hud.visible = false
	await get_tree().create_timer(0.35, true, false, true).timeout
	await kaydet(ad)
	hud.visible = true
	pl.camera.current = true


## Bölümün açılış konuşması bakışı rıhtıma çeviriyor: çekimden önce yeniden pruvaya
func one(k: Kayik) -> void:
	pl.face(k.tekne.to_global(Vector3(0, 1.1, -8)))


## Bölümün açılış sözleri sürerken çekim olmaz: E ile geçilir
func konusma_gec() -> void:
	var t := 0.0
	while ch.get("phase") != "free" and t < 40.0:
		for on: bool in [true, false]:
			var e := InputEventAction.new()
			e.action = "interact"
			e.pressed = on
			Input.parse_input_event(e)
			await sn(0.12)
		t += 0.24
	print("KARE bölüm serbest: %s" % ch.get("phase"))


## Yumruğun ortasının sap ekseninden ekranda görünen sapması (göz doğrusuna dik uzaklık, m)
func sapma(k: Kayik) -> float:
	if pl._both_r == Vector3.INF or k._tut_w < 1.0:
		return 0.0
	var ters := pl.camera.global_transform.affine_inverse()
	var en := 0.0
	for i in 2:
		var g: OarGrip = k._kavrama[i]
		var el: Node3D = pl.free_hand if i == 0 else pl.hand
		var y := el.transform * Player.YUMRUK
		var h := ters * g.handle_point
		var n := y.normalized().cross((ters * g.lock_point - h).normalized())
		if n.length() > 0.05:
			en = maxf(en, absf(h.dot(n.normalized())))
	return en


## Karşı kıyının haritası (6 m gözler): + kara, # katı, . su; oraya yol ve arama süresi
func harita(k: Kayik, kk: Vector3) -> void:
	if kk == Vector3.INF:
		return
	for z in range(int(kk.z) + 4, int(kk.z) - 50, -6):
		var l := ""
		for x in range(-166, 99, 6):
			l += "+" if k.ortam.der(x, z) < 0.4 else ("#" if k._kati_var(Vector3(x, 0, z), Vector3(x, 0, z), 3.0, 3.0) else ".")
		print("YOL harita %4d %s" % [z, l])
	for ad: String in ["UI_MAP_CITY", "UI_MAP_HORN"]:
		if k.ortam.iskeleler.has(ad):
			var t0 := Time.get_ticks_usec()
			var r := k._rota(k._cikis_noktasi(), k._acik_nokta(k.ortam.iskeleler[ad][0]))
			print("YOL %s %s %.1f ms neden=%s" % [ad, r.map(func(v: Vector3) -> Vector3: return v.round()), (Time.get_ticks_usec() - t0) / 1000.0, k._neden])
	var t1 := Time.get_ticks_usec()
	var r2 := k._rota(k._cikis_noktasi(), Vector3(kk.x + 6.0, 0, kk.z + 8.0))
	print("YOL kapalı varış boş=%s %.1f ms" % [r2.is_empty(), (Time.get_ticks_usec() - t1) / 1000.0])


func _ready() -> void:
	pl = ch.get("player")
	hud = ch.get("hud")
	await konusma_gec()
	ch.set_process(false)
	ch.set_physics_process(false)
	hud.set_objective("")
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	kam.cull_mask = pl.camera.cull_mask
	kam.attributes = pl.camera.attributes
	var o := Kayik.ortam_eski(World1453.region("galata"))
	var eski_der := o.derinlik
	o.derinlik = func(x: float, z: float) -> float: return maxf(float(eski_der.call(x, z)), 1.6) if z > 0.3 and z < 40.0 else float(eski_der.call(x, z))
	# Bölüm Galata'nın önünde rıhtımı kendi kurar: oranın derinliği dünyanın arazisinden okunmaz
	Kayik.iskele_kur(ch, o, "UI_MAP_GALATA", Vector3(-34, o.su_y + 0.82, 0.0), Vector3(0, 0, 1), 9.0)
	# Karşı kıyı (Şehir): gerçek dünyanın kıyısında tahta iskele
	var kk := Kayik.kiyi_bul(o, Vector3(-34, 0, 60), Vector3(0, 0, 1), 700.0)
	print("KARE su %.2f karşı kıyı %s derinlik 60'ta %.1f, 150'de %.1f" % [o.su_y, kk, o.der(-34, 60), o.der(-34, 150)])
	if kk != Vector3.INF:
		Kayik.iskele_kur(ch, o, "UI_MAP_CITY", kk + Vector3(0, 0.95, 1.0), Vector3(0, 0, -1), 10.0)
	var k2 := Kayik.kiyi_bul(o, Vector3(34, 0, 60), Vector3(0, 0, 1), 700.0)
	if k2 != Vector3.INF:
		Kayik.iskele_kur(ch, o, "UI_MAP_HORN", k2 + Vector3(0, 0.95, 1.0), Vector3(0, 0, -1), 10.0)
	var kn: Kayik = Kayik.new()
	var kc: Kayik = Kayik.new()
	for k: Kayik in [kn, kc]:
		k.ortam = o
		k.oyuncu = pl
		k.hud = hud
		k.girdi_disari = {"yok": true}
	kc.kayikci = true
	ch.add_child(kn)
	ch.add_child(kc)
	kn.iskeleye_koy("UI_MAP_GALATA")
	kc.iskeleye_koy("UI_MAP_GALATA")
	pl.frozen = false
	pl.global_position = Vector3(-34, o.su_y + 0.84, 4.6)
	await sn(1.5)
	harita(kc, kk)
	# --- kendi kayığı: eller
	await kn.bin_()
	await sn(1.2)
	await goz("a1_oturdu")
	for g0: Dictionary in [{"ileri": true}, {"sol": true}, {"yok": true}, {"ileri": true}]:
		kn.girdi_disari = g0
		await sn(1.0)
		var enk := 0.0
		var son := Time.get_ticks_msec() + 3000
		while Time.get_ticks_msec() < son:
			await get_tree().process_frame
			enk = maxf(enk, sapma(kn))
		print("KARE el sapma %s en çok %.1f cm" % [g0, enk * 100.0])
	Engine.time_scale = 0.12      # yavaş: her karede evre belli
	for q: Array in [["a2_cekis", 0.05, 0.2], ["a3_bitis", 0.34, 0.46], ["a4_geri_alis", 0.6, 0.75]]:
		await kadar(func() -> bool: return kn._f[0] > q[1] and kn._f[0] < q[2], 1.2)
		one(kn)
		await goz(q[0])
	one(kn)
	pl.camera.rotation.x = -0.55
	await kadar(func() -> bool: return kn._f[0] > 0.05 and kn._f[0] < 0.3, 1.2)
	await goz("a5_eller")
	pl.camera.rotation.x = 0.0
	pl.rotate_y(1.25)
	await goz("a6_sola_bakis")
	one(kn)
	var p: Vector3 = kn.tekne.global_position
	var ya: Vector3 = kn.tekne.global_transform.basis.x
	var il: Vector3 = -kn.tekne.global_transform.basis.z
	await dis("a7_iskarmoz", p + ya * 2.1 + il * 0.6 + Vector3(0, 1.5, 0), p + ya * 0.8 - il * 0.7 + Vector3(0, 0.75, 0), 45.0)
	Engine.time_scale = 1.0
	kn.girdi_disari = {"sol": true}
	await sn(1.3)
	one(kn)
	await goz("a8_donus")
	kn.girdi_disari = {"yok": true}
	# --- uyarılar
	kn._uyari("sig")
	await goz("b1_sig")
	kn._uyari("zincir")
	await goz("b2_zincir")
	hud.set_qte("")
	# --- bağlama çubuğu
	kn.koy((o.iskeleler["UI_MAP_GALATA"][0]["yer"] as Vector3) + Vector3(0.4, 0, 1.2), PI)
	await sn(0.4)
	await kadar(func() -> bool: return not kn._yakin_yer.is_empty(), 3.0)
	one(kn)
	await goz("b3_yanas")
	kn.girdi_disari = {"e": true}
	await sn(0.2)
	kn.girdi_disari = {"yok": true}
	await kadar(func() -> bool: return kn.iskelede != "", 6.0)
	await sn(0.4)
	pl.face((kn._yer["baba"] as Vector3) + Vector3(0, -0.2, 0))
	kn.girdi_disari = {"e": true}
	await sn(0.35)
	Engine.time_scale = 0.05
	await goz("b4_baglama")
	Engine.time_scale = 1.0
	await sn(1.0)
	kn.girdi_disari = {"yok": true}
	await sn(0.3)
	# --- devriye (açık suda)
	kn.koy(Vector3(-34, 0, 60), PI)
	var g := Kayik.devriye_kur(ch, o, [Vector3(-34, 0, 108), Vector3(20, 0, 108), Vector3(20, 0, 160)], {"hiz": 2.0})
	o.yasak = func(_p: Vector3) -> bool: return true
	o.karar = func(_g: Node3D) -> String: return "don"
	var olay: Array = []
	kn.devriye.connect(func(n: String, _g: Node3D) -> void: olay.append(n))
	kn.girdi_disari = {"yok": true}
	Engine.time_scale = 4.0
	await kadar(func() -> bool: return "seslendi" in olay, 60.0)
	Engine.time_scale = 1.0
	pl.face(g.global_position + Vector3(0, 1.5, 0))
	await goz("c1_seslendi")
	Engine.time_scale = 4.0
	await kadar(func() -> bool: return "don" in olay, 60.0)
	Engine.time_scale = 1.0
	pl.face(g.global_position + Vector3(0, 1.5, 0))
	await goz("c2_yaninda")
	p = kn.tekne.global_position
	print("DEVRIYE %s uzaklık %.1f" % [olay, p.distance_to(g.global_position)])
	await dis("c3_disaridan", p + Vector3(16, 6, -6), p.lerp(g.global_position, 0.5) + Vector3(0, 0.5, 0), 55.0)
	o.yasak = Callable()
	o.devriyeler.clear()
	g.queue_free()
	# --- kumda bırakılmış kayık
	kn.iskeleye_koy("UI_MAP_GALATA")
	await kn.in_()
	# --- kayıkçı: iskele seçimi, yolcu
	pl.global_position = kc._yer["cikis"]
	await sn(0.6)
	pl.face(kc.tekne.global_position + Vector3(0, 0.6, 0))
	await sn(0.4)
	await goz("d1_istem")
	kc.bin_()
	await kadar(func() -> bool: return hud.is_choosing(), 6.0)
	await goz("d2_secim")
	var hedef := "UI_MAP_CITY" if o.iskeleler.has("UI_MAP_CITY") else "UI_MAP_HORN"
	var l: Array = o.iskeleler.keys().filter(func(ad: String) -> bool: return ad != kc.iskelede)
	hud._choice_made.emit(l.find(hedef))
	if not await kadar(func() -> bool: return not kc._yol.is_empty(), 5.0):
		print("YOL yok neden=%s" % kc._neden)
	print("YOL %s" % [kc._yol.map(func(v: Vector3) -> Vector3: return v.round())])
	var t0 := Time.get_ticks_usec()
	kc._rota(kc._yer_konum, kc._yol[-1] if not kc._yol.is_empty() else kc._yer_konum)
	print("YOL arama %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await sn(6.0)
	await goz("d3_yolcu")
	kc._kalk(true)
	await sn(0.8)
	kc.denge = 0.62
	await sn(0.1)
	await goz("d4_ayakta")
	kc._kalk(false)
	# --- karşı kıyı, WorldWalk ile iskeleden düşme
	Engine.time_scale = 6.0
	var en_az := [INF]
	var vardi := await kadar(func() -> bool:
		if kc._suzme.is_empty() and kc._kati_var(kc._yer_konum, kc._yer_konum, 0.5, 1.5):
			en_az[0] = 0.0
		return kc.bagli, 400.0)
	Engine.time_scale = 1.0
	print("YOL vardı=%s iskele=%s katıya girdi=%s" % [vardi, kc.iskelede, en_az[0] == 0.0])
	await sn(0.5)
	await goz("e1_karsi_kiyi")
	await kc.in_()
	await sn(0.8)
	var iner := pl.global_position
	await goz("e2_iskelede")
	pl.global_position = kc.tekne.global_position + kc.tekne.global_transform.basis.x * 4.0 * signf((kc.tekne.global_position - iner).dot(kc.tekne.global_transform.basis.x)) + Vector3(0, -0.3, 0)
	await sn(3.0)
	print("WW indiği yer %s, düşüp döndüğü yer %s, uzaklık %.1f" % [iner.round(), pl.global_position.round(), iner.distance_to(pl.global_position)])
	# --- gece
	for n in ch.find_children("*", "WorldEnvironment", true, false) + ch.find_children("*", "DirectionalLight3D", true, false):
		n.free()
	preload("res://scripts/level/night.gd").environment(ch)
	o.gece = true
	kn.iskeleye_koy("UI_MAP_GALATA")
	await kn.bin_()
	kn.koy(Vector3(-34, 0, 40), PI)
	kn.girdi_disari = {"ileri": true}
	await sn(3.0)
	one(kn)
	await goz("f1_gece")
	print("KARE bitti durum=%s hiz=%.2f" % [kn.durum, kn.hiz])
	get_tree().quit()
