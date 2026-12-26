extends RefCounted
## EL KÂĞIDI: oyuncunun elinde görünen mürekkepli kâğıt (liste, emir, harita taslağı): küçük resimler, altlarında yazı satırları, biten
## maddede çentik. Elleri de verir: kâğıt sağ elde; sol elde başka yük (demet, kova) varsa o bırakılmaz, yoksa iki el kâğıttadır.
## Kurulum:  ElKagidi.kur(player, {"resim": RESIMLER, "isaret": [1, 0, 2], "sure": 3.0})   # yeni kâğıt eskisinin yerine geçer
## Ayarlar:  VARSAYILAN tablosu; sol yük değişince eller(player, yük) çağrılır (yük: [] ya da [nokta, eksen], kamera yereli)

const Props := preload("res://scripts/level/props.gd")
const VARSAYILAN := {
	"yer": Vector3(0.09, -0.13, -0.4),      # kamera yereli; kol boyundan yakın: uzaktayken karşıdakinin omzuna giriyordu
	"egim": Vector3(-0.12, -0.1, 0.0),
	"boy": Vector2(0.17, 0.24),
	"model": "esya_tezkire_acik",
	"sure": 3.0,                             # sn; 0: birak() çağrılana dek
	"resim": [],                             # her madde bir resim: [[renk sırası, kalınlık, x, y, x, y, …], …], birim kare (−0,5…0,5)
	"isaret": [],                            # maddenin hâli: 0 bekliyor, 1 bitti (çentik), 2 kaçtı (çarpı)
	"sutun": 2,
	"renk": [Color("2a1c12"), Color("2f5f94"), Color("9c2f22")],      # resimlerin renk sırası; ilki yazının mürekkebi
	"baslik": true,
	"tohum": 1453,
	"sol_yuk": Callable(),                   # () -> [] ya da [nokta, eksen]: sol elin öbür yükü
}
const CENTIK := [[-0.022, 0.0, -0.006, -0.018, 0.026, 0.022]]
const CARPI := [[-0.02, -0.018, 0.02, 0.018], [-0.02, 0.018, 0.02, -0.018]]
const UST_PAY := 0.024                       # başlık satırına ve alttaki mühre bırakılan boşluk (m)
const ALT_PAY := 0.051


static func eldeki(player: Node) -> Node3D:
	var k: Variant = player.get_meta("el_kagidi") if player.has_meta("el_kagidi") else null
	return k as Node3D if is_instance_valid(k) and not (k as Node).is_queued_for_deletion() else null


static func kur(player: Player, ayar := {}) -> Node3D:
	var a := VARSAYILAN.duplicate()
	a.merge(ayar, true)
	var eski := eldeki(player)
	if eski:
		eski.free()
	var boy: Vector2 = a["boy"]
	var n := Node3D.new()
	n.name = "ElKagidi"
	n.position = a["yer"]
	n.rotation = a["egim"]
	n.set_meta("ayar", a)
	player.camera.add_child(n)
	player.set_meta("el_kagidi", n)
	Props.box(n, Vector3(boy.x, boy.y, 0.01), Vector3.ZERO, Color("e8dcc0"))
	Props.cyl(n, 0.025, 0.01, Vector3(0, -boy.y * 0.34, 0.01), Color("b3262d"), Vector3(90, 0, 0), 10)
	Props.strip_outlines(n)
	EsyaModel.k38(n, a["model"], {"e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(0, 1, 0), "y": "merkez",
		"kutu": AABB(Vector3(-boy.x * 0.5, -boy.y * 0.5, -0.005), Vector3(boy.x, boy.y, 0.01))})
	_yaz(n, a)
	eller(player, _yuk(a))
	if float(a["sure"]) > 0.0:
		player.get_tree().create_timer(float(a["sure"]), false).timeout.connect(func() -> void:
			if is_instance_valid(n) and is_instance_valid(player) and eldeki(player) == n:
				birak(player))
	return n


## Kâğıt iner; el, varsa öbür yüke döner
static func birak(player: Player) -> void:
	var n := eldeki(player)
	if n == null:
		return
	var a: Dictionary = n.get_meta("ayar")
	n.queue_free()
	if not player.pinned:      # iki eli başka işte (balta sapı, ip) bırakılmaz
		eller(player, _yuk(a))


static func _yuk(a: Dictionary) -> Array:
	var c: Callable = a["sol_yuk"]
	return c.call() if c.is_valid() else []


## Elleri o anki yüke göre koyar. yuk: sol elin tuttuğu şey [nokta, eksen] (kamera yereli), boşsa sol el serbest
static func eller(player: Player, yuk: Array) -> void:
	var n := eldeki(player)
	if n:
		var a: Dictionary = n.get_meta("ayar")
		var yan := Vector3((a["boy"] as Vector2).x * 0.48, -(a["boy"] as Vector2).y * 0.31, 0.004)
		var yer: Vector3 = a["yer"]
		player.show_remote(true)      # yük taşınırken inmiş sağ el kâğıtla kalkar
		if yuk.is_empty():
			player.iki_tut(yer + yan * Vector3(-1, 1, 1), Vector3.UP, yer + yan, Vector3.UP)
		else:
			player.iki_tut(yuk[0], yuk[1], yer + yan, Vector3.UP)
		return
	player.release_both()
	if yuk.is_empty():
		player.free_hold = Vector3.INF
	else:
		player.sol_tut(yuk[0], yuk[1])
	player.show_remote(yuk.is_empty())      # tek elle taşırken sağ el boş, havayı kavrar durmasın


# ---------------------------------------------------------------- mürekkep

static func _yaz(n: Node3D, a: Dictionary) -> void:
	var boy: Vector2 = a["boy"]
	var renk: Array = a["renk"]
	# Kâğıt dalgalı: mürekkep ölçülen yüzeyin kıl payı önüne oturur (5 × 7 ölçüm, arası doğrusal)
	var ad := Vector2(boy.x * 0.82 / 4.0, boy.y * 0.875 / 6.0)
	var bas := Vector2(-ad.x * 2.0, -ad.y * 3.0 + 0.005)
	var yuz: Array = []
	for j in 7:
		for i in 5:
			var z := EsyaModel.on_yuz(n, bas.x + i * ad.x, bas.y + j * ad.y, minf(ad.x, ad.y) * 0.63)
			yuz.append(0.0052 if z == INF else z)
	var der := func(q: Vector2) -> float:
		var u := clampf((q.x - bas.x) / ad.x, 0.0, 3.999)
		var v := clampf((q.y - bas.y) / ad.y, 0.0, 5.999)
		var k := int(u) + int(v) * 5
		return lerpf(lerpf(yuz[k], yuz[k + 1], fmod(u, 1.0)), lerpf(yuz[k + 5], yuz[k + 6], fmod(u, 1.0)), fmod(v, 1.0)) + 0.0009
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a["tohum"])
	var cek := func(yol: PackedVector2Array, en: float, c: Color) -> void:
		for i in yol.size() - 1:
			var p := yol[i]
			var q := yol[i + 1]
			var ileri := (q - p).normalized() * en * 0.4      # köşeler açık kalmasın
			var yan := (q - p).orthogonal().normalized() * en * 0.5
			st.set_color(c.lightened(rng.randf() * 0.12))      # kalem yer yer solar
			for w: Vector2 in [p - ileri - yan, q + ileri - yan, q + ileri + yan, p - ileri - yan, q + ileri + yan, p - ileri + yan]:
				st.add_vertex(Vector3(w.x, w.y, der.call(w)))
	var satir := _satir.bind(cek, rng, renk[0])
	if a["baslik"]:
		satir.call(boy.x * 0.32, -boy.x * 0.3, boy.y * 0.42, boy.y * 0.035)
	var resim: Array = a["resim"]
	var sut := maxi(int(a["sutun"]), 1)
	var sira := ceili(float(resim.size()) / sut)
	var goz := Vector2(boy.x * 0.85 / sut, (boy.y - UST_PAY - ALT_PAY) / maxi(sira, 1))
	var olcek := Vector2(goz.x * 0.61, goz.y * 0.67)
	for h in resim.size():
		var orta := Vector2((h % sut - (sut - 1) * 0.5) * goz.x, boy.y * 0.5 - UST_PAY - goz.y * (h / sut + 0.49))
		for v: Array in resim[h]:
			cek.call(_yol(v, 2, orta, olcek), maxf(float(v[1]) * olcek.y, 0.0013), renk[int(v[0])])
		satir.call(orta.x + goz.x * 0.33, orta.x - goz.x * 0.33, orta.y - goz.y * 0.5, boy.y * 0.02)
		var hal := int((a["isaret"] as Array)[h]) if h < (a["isaret"] as Array).size() else 0
		for c: Array in ([] if hal == 0 else (CENTIK if hal == 1 else CARPI)):
			cek.call(_yol(c, 0, orta, Vector2.ONE), 0.0026, Color("b3201c") if hal == 1 else renk[0])
	var mi := MeshInstance3D.new()
	mi.name = "Murekkep"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


static func _yol(v: Array, bas: int, orta: Vector2, olcek: Vector2) -> PackedVector2Array:
	var yol := PackedVector2Array()
	for i in range(bas, v.size(), 2):
		yol.append(orta + Vector2(float(v[i]), float(v[i + 1])) * olcek)
	return yol


## Akan bir satır el yazısı (okunmaz): bağlı harfler, dik uzunlar, noktalar; sag'dan sol'a
static func _satir(sag: float, sol: float, y: float, boy: float, cek: Callable, rng: RandomNumberGenerator, c: Color) -> void:
	var x := sag
	while x > sol + boy:
		var yol := PackedVector2Array()
		var u := rng.randf_range(2.2, 4.6) * boy
		var x1 := maxf(x - u, sol)
		if rng.randf() < 0.5:
			yol.append(Vector2(x, y + boy))
		while x > x1:
			yol.append(Vector2(x, y + rng.randf_range(-0.12, 0.3) * boy))
			x -= rng.randf_range(0.3, 0.6) * boy
		yol.append(Vector2(x1 - 0.2 * boy, y - rng.randf_range(0.2, 0.6) * boy))
		cek.call(yol, boy * 0.2, c)
		for k in rng.randi_range(1, 2):
			var no := Vector2(rng.randf_range(x1, x1 + u), y + rng.randf_range(0.6, 0.8) * boy)
			cek.call(PackedVector2Array([no, no + Vector2(boy * 0.12, 0.0)]), boy * 0.2, c)
		x = x1 - 0.5 * boy
