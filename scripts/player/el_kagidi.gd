extends RefCounted
## EL KÂĞIDI: oyuncunun elinde görünen mürekkepli kâğıt (liste, emir, harita taslağı): küçük resimler, altlarında yazı satırları, biten
## maddede çentik. Elleri de verir: kâğıt sağ elde; sol elde başka yük (demet, kova) varsa o bırakılmaz, yoksa iki el kâğıttadır.
## Kurulum:  ElKagidi.kur(player, {"resim": RESIMLER, "isaret": [1, 0, 2], "sure": 3.0})   # yeni kâğıt eskisinin yerine geçer
## Bir kişinin elindeki kâğıda yalnız yazı:  ElKagidi.yaz(dugum, {"boy": Vector2(0.24, 0.32), "satir": 9, "yuz": -1})   # dugum: kâğıt modelinin kökü
## Ayarlar:  VARSAYILAN tablosu; sol yük değişince eller(player, yük) çağrılır (yük: [] ya da [nokta, eksen, sapın yarıçapı], kamera yereli)

const Props := preload("res://scripts/level/props.gd")
const VARSAYILAN := {
	"yer": Vector3(0.09, -0.13, -0.4),      # kamera yereli; kol boyundan yakın: uzaktayken karşıdakinin omzuna giriyordu
	"egim": Vector3(-0.12, -0.1, 0.0),
	"boy": Vector2(0.17, 0.24),
	"model": "esya_tezkire_acik",            # mührü kendinde; "": düz mektup yaprağı ("boy" ölçüsünde, "kagit" renginde)
	"kagit": Color("e8dcc0"),
	"muhur": Color("b3262d"),                # düz yaprağın balmumu; null: mühürsüz
	"yon": "sagdan",                         # yazının yönü: "sagdan" (Arap harfli) ya da "soldan" (Latin, Rum)
	"sure": 3.0,                             # sn; 0: birak() çağrılana dek
	"resim": [],                             # her madde bir resim: [[renk sırası, kalınlık, x, y, x, y, …], …], birim kare (−0,5…0,5)
	"isaret": [],                            # maddenin hâli: 0 bekliyor, 1 bitti (çentik), 2 kaçtı (çarpı)
	"sutun": 2,
	"renk": [Color("2a1c12"), Color("2f5f94"), Color("9c2f22")],      # resimlerin renk sırası; ilki yazının mürekkebi
	"baslik": true,
	"satir": 0,                              # resim yoksa: başlıkla mühür arasına bu kadar satır yazı
	"yuz": 1.0,                              # yazılı yüz: 1 kâğıdın +Z'si, -1 arkası (okuyan o yandaysa)
	"tohum": 1453,
	"sol_yuk": Callable(),                   # () -> [] ya da [nokta, eksen, sapın yarıçapı]: sol elin öbür yükü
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
	if String(a["model"]) == "":
		_duz_yaprak(n, a)
	else:
		Props.box(n, Vector3(boy.x, boy.y, 0.01), Vector3.ZERO, a["kagit"])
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


## Elleri o anki yüke göre koyar. yuk: sol elin tuttuğu şey [nokta, eksen, sapın yarıçapı (isteğe bağlı)] (kamera yereli), boşsa sol el serbest
static func eller(player: Player, yuk: Array) -> void:
	var n := eldeki(player)
	var kalin: float = yuk[2] if yuk.size() > 2 else 0.0
	if n:
		var a: Dictionary = n.get_meta("ayar")
		var yan := Vector3((a["boy"] as Vector2).x * 0.48, -(a["boy"] as Vector2).y * 0.31, 0.004)
		var yer: Vector3 = a["yer"]
		player.show_remote(true)      # yük taşınırken inmiş sağ el kâğıtla kalkar
		if yuk.is_empty():
			player.iki_tut(yer + yan * Vector3(-1, 1, 1), Vector3.UP, yer + yan, Vector3.UP)
		else:
			player.iki_tut(yuk[0], yuk[1], yer + yan, Vector3.UP, 0.0, kalin)
		return
	player.release_both()
	if yuk.is_empty():
		player.free_hold = Vector3.INF
	else:
		player.sol_tut(yuk[0], yuk[1], kalin)
	player.show_remote(yuk.is_empty())      # tek elle taşırken sağ el boş, havayı kavrar durmasın


## Hafif dalgalı, kat izli, kenarı düzensiz tek yaprak; istenirse altında balmumu mühür
static func _duz_yaprak(n: Node3D, a: Dictionary) -> void:
	const NX := 10
	const NY := 14
	var boy: Vector2 = a["boy"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a["tohum"])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NY + 1:
		for i in NX + 1:
			var u := float(i) / NX - 0.5
			var v := float(j) / NY - 0.5
			var kenar := i == 0 or i == NX or j == 0 or j == NY
			var kat := maxf(0.0, 1.0 - absf(absf(v) - 0.17) / 0.05)      # üçe katlanmış mektubun iki kat izi
			st.set_color((a["kagit"] as Color).darkened(0.05 * rng.randf() + 0.09 * kat + (0.1 if kenar else 0.0)))
			st.add_vertex(Vector3(u * boy.x + (rng.randf_range(-0.0012, 0.0012) if kenar else 0.0), v * boy.y,
				0.0025 * sin(u * 5.0 + 1.0) + 0.002 * sin(v * 9.0) - 0.0018 * kat))
	for j in NY:
		for i in NX:
			var q := j * (NX + 1) + i
			for k: int in [q, q + NX + 1, q + 1, q + 1, q + NX + 1, q + NX + 2]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Yaprak"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	n.add_child(mi)
	if a["muhur"] is Color:
		var o := preload("res://scripts/level/ofis.gd").new()
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(boy.x * 0.24, -boy.y * 0.39, 0.002)),
			[[0.0, 0.0], [0.0125, 0.0], [0.0135, 0.002], [0.0115, 0.0042], [0.0085, 0.0034], [0.0, 0.0036]], a["muhur"], 18, "parlak")
		o.kur(n)


# ---------------------------------------------------------------- mürekkep

static func yaz(dugum: Node3D, ayar := {}) -> void:
	var a := VARSAYILAN.duplicate()
	a.merge(ayar, true)
	_yaz(dugum, a)


static func _yaz(n: Node3D, a: Dictionary) -> void:
	var boy: Vector2 = a["boy"]
	var renk: Array = a["renk"]
	var on := float(a["yuz"])
	# Kâğıt dalgalı: mürekkep ölçülen yüzeyin kıl payı önüne oturur (5 × 7 ölçüm, arası doğrusal)
	var ad := Vector2(boy.x * 0.82 / 4.0, boy.y * 0.875 / 6.0)
	var bas := Vector2(-ad.x * 2.0, -ad.y * 3.0 + 0.005)
	var yuz: Array = []
	for j in 7:
		for i in 5:
			var z := EsyaModel.on_yuz(n, (bas.x + i * ad.x) * on, bas.y + j * ad.y, minf(ad.x, ad.y) * 0.63, on)
			yuz.append(0.0052 if z == INF else z * on)
	var der := func(q: Vector2) -> float:
		var u := clampf((q.x - bas.x) / ad.x, 0.0, 3.999)
		var v := clampf((q.y - bas.y) / ad.y, 0.0, 5.999)
		var k := int(u) + int(v) * 5
		return lerpf(lerpf(yuz[k], yuz[k + 1], fmod(u, 1.0)), lerpf(yuz[k + 5], yuz[k + 6], fmod(u, 1.0)), fmod(v, 1.0)) + 0.0009
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK * on)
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
				st.add_vertex(Vector3(w.x * on, w.y, float(der.call(w)) * on))
	var satir := _satir.bind(cek, rng, renk[0], String(a["yon"]) == "soldan")
	if a["baslik"]:
		satir.call(boy.x * 0.32, -boy.x * 0.3, boy.y * 0.42, boy.y * 0.035)
	var resim: Array = a["resim"]
	var ns := int(a["satir"]) if resim.is_empty() else 0
	for i in ns:
		var y := boy.y * 0.5 - UST_PAY - (boy.y - UST_PAY - ALT_PAY) * (i + 1.0) / (ns + 0.5)
		satir.call(boy.x * 0.4, -boy.x * (0.4 if i < ns - 1 else 0.08), y, boy.y * 0.026)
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


## Akan bir satır el yazısı (okunmaz): bağlı harfler, dik uzunlar, noktalar; sag'dan sol'a (ayna: soldan sağa)
static func _satir(sag: float, sol: float, y: float, boy: float, cek_: Callable, rng: RandomNumberGenerator, c: Color, ayna := false) -> void:
	var cek := cek_
	if ayna:
		cek = func(yol: PackedVector2Array, en: float, r: Color) -> void:
			for i in yol.size():
				yol[i].x = sag + sol - yol[i].x
			cek_.call(yol, en, r)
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
