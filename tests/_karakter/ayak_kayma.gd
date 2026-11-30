extends Node3D
## G25 kayan ayak ölçütü: modelli kişi düz zeminde sabit hızla yürürken/koşarken basan ayağın dünya konumu temas boyunca
## 6 cm'den az kayar. 5 model × 3 hız. Temas: ayak bileği kemiği o ayağın en alçak yüksekliğinin 1,5 cm içinde.
## godot --headless --fixed-fps 60 --path . res://tests/_karakter/ayak_kayma.tscn   (AYAKKAYMA ... / AYAKKAYMA SONUC hata=N)

const ESIK := 0.06
const HIZLAR := [0.9, 1.4, 2.6]

var _hata := 0


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var kurgu := [["imparator", "P_emp"], ["asker_yeniceri", "S_bork"], ["biz_mizrakci", "P_helm"], ["tolga", "P_tolga"], ["urban", "P_urban"]]
	var satir := 0
	for k: Array in kurgu:
		for v: float in HIZLAR:
			var n := _kur(k[1])
			add_child(n)
			n.position = Vector3(-20.0, 0, -30.0 + satir * 3.0)
			satir += 1
			await _yurut(n, k[0], v)
			n.queue_free()
	print("AYAKKAYMA SONUC hata=%d esik=%.2f" % [_hata, ESIK])
	get_tree().quit(1 if _hata > 0 else 0)


func _kur(t: String) -> Node3D:
	match t:
		"P_emp":
			var p := Person.new({"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a")})
			p.set_meta("spk", "SPK_EMPEROR")
			return p
		"P_helm":
			return Person.new({"hat": "helm", "coat": Color("6a4030")})
		"P_tolga":
			return Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez", "skin": Color("e6ad88")})
		"P_urban":
			var u := Person.new({"face": "urban", "coat": Color("6a4a2a")})
			u.set_meta("spk", "SPK_URBAN")
			return u
	return Soldier.new(Color("b3262d"), "stand", "bork")


func _yurut(n: Node3D, ad: String, v: float) -> void:
	for i in 30:
		await get_tree().process_frame
	var g := n.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("AYAKKAYMA %s v=%.1f model yok" % [ad, v])
		_hata += 1
		return
	var iz: Array = [PackedVector3Array(), PackedVector3Array()]
	var k1 := 0
	var t := 0.0
	var dt := 1.0 / 60.0
	# 0,8 sn ısınma (hız ve katman oturur), 3 sn ölçüm
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	while t < 3.8:
		n.position.x += v * dt
		# Kamera yürüyenin 5 m yanında (uzaktakinde iskelet seyrek güncellenir: ölçüt yakın kişi içindir)
		kam.global_position = n.global_position + Vector3(0, 1.5, 5.0)
		await get_tree().process_frame
		t += dt
		if t < 0.8:
			continue
		if g.katman() == 1:
			k1 += 1
		iz[0].append(g.ayak_konumu("l"))
		iz[1].append(g.ayak_konumu("r"))
	kam.queue_free()
	var en_kotu := 0.0
	var temas := 0
	for f in 2:
		var a: PackedVector3Array = iz[f]
		var miny := 1e9
		for p in a:
			miny = minf(miny, p.y)
		var bas := -1
		for i in a.size() + 1:
			var yerde := i < a.size() and a[i].y < miny + 0.015
			if yerde and bas < 0:
				bas = i
			elif not yerde and bas >= 0:
				if i - bas >= 3:
					temas += 1
					var p0 := a[bas]
					var kay := 0.0
					for j in range(bas, i):
						kay = maxf(kay, Vector2(a[j].x - p0.x, a[j].z - p0.z).length())
					en_kotu = maxf(en_kotu, kay)
				bas = -1
	var kotu := en_kotu > ESIK or temas < 2
	if kotu:
		_hata += 1
	print("AYAKKAYMA %s v=%.1f katman1=%d/%d temas=%d en_cok_kayma=%.3f%s" % [ad, v, k1, iz[0].size(), temas, en_kotu, "  HATA" if kotu else ""])
