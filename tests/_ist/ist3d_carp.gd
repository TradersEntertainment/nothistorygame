extends "res://tests/_ist/ist3d_tezgah.gd"
## IST3D çarpışma sözleşmesi (ŞARTNAME §6.1, §11.4): bölge bayrak KAPALI ve AÇIK iki kez kurulur; her CollisionShape3D'nin türü, ölçüsü,
## dünya dönüşümü, katmanı, maskesi ve grubu sıralanıp karşılaştırılır. Satırlar birebir eşit olmalı. Rastgele sıra da denetlenir: ev planı
## ile kişilerin ve düğümlerin yeri aynı olmalı (kit yalnız ÇİZİMİ keser).
##   godot --headless --path . res://tests/_ist/ist3d_carp.tscn -- --ist3d-ara          (tezgâh: 15 sn)
##   … -- bolum=1 [--ist3d=cadde --ist3d-ara]     GERÇEK bölümün _stage altı; bir kez bayraksız, bir kez bayraklı koşulur, satırlar elle/betikle kıyaslanır
## Satırlar: IST3DCARP kapali|acik carp=N karma=K dugum=N karma=K · IST3DCARP OZET PASS|FAIL fark=N

## Neden yenilendi: KARAR 7 (23 Aralık) `gunduz_duman` güneşini bilerek −48,150'den −46,130'a çevirdi (docs/_kanit_ist3d/KARAR_7_GUNES.md; GOZ_ARA11 bu kaydın yenilenmesini
## istedi). Bayraksız kurulumun yalnız bu iki satırı, birebir metniyle, yeni açının satırı sayılır; kapsam ve eşik (fark 0) aynıdır. Eski ya da yeni açı bir daha
## değişirse satır eşleşmez ve sınama düşer.
const GUNES_BASVURU := {
	"DirectionalLight3D (0.000, 0.000, 0.000) (-0.838, 2.618, 0.000)": "DirectionalLight3D (0.000, 0.000, 0.000) (-0.803, 2.269, 0.000)",
	"Node3D (234.196, 520.201, -405.639) (-0.838, 2.618, 0.000)": "Node3D (372.497, 503.538, -312.562) (-0.803, 2.269, 0.000)",
}


func _is() -> void:
	pass


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await get_tree().process_frame
	if arg.has("bolum"):
		await _bolum()
		get_tree().quit()
		return
	var s: Array = []
	for yeni: bool in [false, true]:
		await kur(yeni)
		for i in 90:                          # kişiler doğdukları yerden yere iner (1,5 sn): iki kurulum da aynı durağan hâlde okunur
			await get_tree().physics_frame
		s.append([satirlar(_stage), yerler(_stage)])
		yaz("acik" if yeni else "kapali", s[-1])
		if yeni and kit == null:
			print("IST3DCARP OZET FAIL kit kurulmadı")
			get_tree().quit(1)
			return
		_stage.free()
		await get_tree().process_frame
	var basvuru: Array = (s[0][1] as Array).map(func(l: String) -> String: return GUNES_BASVURU.get(l, l))
	var f := fark(s[0][0], s[1][0]) + fark(basvuru, s[1][1])
	print("IST3DCARP OZET %s fark=%d" % ["PASS" if f == 0 and s[0][0].size() > 0 else "FAIL", f])
	get_tree().quit(0 if f == 0 else 1)


func _bolum() -> void:
	GameState.settings["auto_advance"] = false
	var ch := (load("res://scenes/chapter31o.tscn") as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	var t0 := Time.get_ticks_msec()
	while ch.get("city") == null and Time.get_ticks_msec() - t0 < 400000:
		await get_tree().process_frame
	var st: Node = ch.get("_stage")
	# v2 şehrinin çarpışması akışla gelir: şekil sayısı 5 sn değişmeyene kadar beklenir (en çok 60 sn), yarım akış kıyaslanmaz
	var son := -1
	var durgun := 0
	var toplam := 0
	while durgun < 10 and toplam < 120:
		for i in 30:
			await get_tree().physics_frame
		var n := st.find_children("*", "CollisionShape3D", true, false).size()
		durgun = durgun + 1 if n == son else 0
		son = n
		toplam += 1
	print("IST3DCARP akis durgun=%s sn=%.1f" % [durgun >= 10, toplam * 0.5])
	var kitli := false
	for c in st.get_children():
		kitli = kitli or c.has_meta("ist3d")
	# v2 şehrinin uzak parçaları (|x| > 60 m) akışla, süreye bağlı gelir: oyun alanı ayrı satırda kıyaslanır, tamamı da yazılır
	var hepsi := satirlar(st)
	var alan := hepsi.filter(func(l: String) -> bool:
		var o := l.get_slice(" | ", 1).get_slice("(", 4).trim_suffix(")").split_floats(",")
		return absf(o[0]) <= 60.0 and o[2] >= -100.0 and o[2] <= 40.0)
	yaz("bolum kit=%s oyun_alani" % kitli, [alan, yerler(ch.get("city"))])
	yaz("bolum kit=%s hepsi" % kitli, [hepsi, []])
	if arg.has("dok"):
		var f := FileAccess.open(arg["dok"], FileAccess.WRITE)
		f.store_string("\n".join(PackedStringArray(satirlar(st) + yerler(ch.get("city")))))


static func yaz(ad: String, s: Array) -> void:
	print("IST3DCARP %s carp=%d karma=%d dugum=%d karma=%d" % [ad, s[0].size(), "\n".join(PackedStringArray(s[0])).hash(), s[1].size(), "\n".join(PackedStringArray(s[1])).hash()])


static func fark(a: Array, b: Array) -> int:
	var n := 0
	var sa := {}
	for x in a:
		sa[x] = int(sa.get(x, 0)) + 1
	for x in b:
		sa[x] = int(sa.get(x, 0)) - 1
	for x in sa:
		if sa[x] != 0:
			n += absi(sa[x])
			if n <= 12:
				print("IST3DCARP FARK %+d %s" % [-sa[x], x])
	return n


static func satirlar(kok: Node) -> Array:
	var out: Array = []
	for c: CollisionShape3D in kok.find_children("*", "CollisionShape3D", true, false):
		var g := c.global_transform
		var p := c.get_parent() as CollisionObject3D
		var sh := c.shape
		var o := ""
		if sh is BoxShape3D:
			o = "kutu %v" % (sh as BoxShape3D).size
		elif sh is CylinderShape3D:
			o = "silindir %.4f %.4f" % [(sh as CylinderShape3D).radius, (sh as CylinderShape3D).height]
		elif sh is SphereShape3D:
			o = "kure %.4f" % (sh as SphereShape3D).radius
		elif sh is CapsuleShape3D:
			o = "kapsul %.4f %.4f" % [(sh as CapsuleShape3D).radius, (sh as CapsuleShape3D).height]
		elif sh is ConvexPolygonShape3D:
			o = "disbukey %d %d" % [(sh as ConvexPolygonShape3D).points.size(), str((sh as ConvexPolygonShape3D).points).hash()]
		elif sh is ConcavePolygonShape3D:
			o = "ag %d %d" % [(sh as ConcavePolygonShape3D).get_faces().size(), str((sh as ConcavePolygonShape3D).get_faces()).hash()]
		elif sh != null:
			o = sh.get_class()
		var gr: Array = p.get_groups().filter(func(q): return not String(q).begins_with("_")).map(func(q): return String(q)) if p != null else []
		gr.sort()
		out.append("%s | %.4v %.4v %.4v %.4v | %d %d %s %s" % [o, g.basis.x, g.basis.y, g.basis.z, g.origin, p.collision_layer if p != null else -1, p.collision_mask if p != null else -1, c.disabled, gr])
	out.sort()
	return out


## Kişi ve eşya gövdelerinin yeri (rastgele sıranın tanığı), kit hariç bütün Node3D sayısı
static func yerler(kok: Node) -> Array:
	var out: Array = []
	for n in kok.find_children("*", "Node3D", true, false):
		var k: Node = n
		var kit_ := false
		while k != null and k != kok.get_parent():
			if k.has_meta("ist3d"):
				kit_ = true
				break
			k = k.get_parent()
		if kit_:
			continue
		var q := n as Node3D
		if q is Person or q is Light3D or q is Marker3D or (q.get_parent() == kok):
			out.append("%s %.3v %.3v" % [q.get_class(), q.global_position, q.global_rotation])
	out.sort()
	return out
