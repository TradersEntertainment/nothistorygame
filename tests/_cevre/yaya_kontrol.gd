extends Node
## YAYA-1 kanıtı: dolaşan halk (Dressing yürüyenleri, CityLife / IstHayatYakin gövdeleri) tören alanına giriyor mu?
## Bölümü gerçek akışında açar, oyuncuyu alanın içine koyar, SURE oyun saniyesi boyunca her saniye alandaki dolaşanları sayar.
##   godot --headless --fixed-fps 40 --path . res://tests/_cevre/yaya_kontrol.tscn -- bolum=23 [alan=avlu,kapi] [sure=120] [--yaya-eski] [harita=1]
##   … -- bolum=istem    ("E · Konuş" ipucunun konuşma sırasında susması; bölüm kurmaz)
## `--yaya-eski`: "yaya_yok" alanları kapalı (önceki davranış). Satırlar: YAYA …, sonuç YAYAKONTROL PASS/FAIL (--yaya-eski'de OLCUM).

## alan adı → [parça ("ic": iç mahalle yereli, "sur": hub yereli), sahnelenen kişilerin dikdörtgeni (x, z), zemin y]
const ALAN := {
	"avlu": ["ic", Rect2(-32.0, -22.5, 16.0, 17.0), 0.0],            # taht, muhafız ve erkân sıraları, heyet, oyuncu
	"kapi": ["sur", Rect2(26.0, 1.0, 7.0, 8.5), 0.0],                 # 10h: Lütfi, elçi, oyuncu kapının önünde
	"giust": ["sur", Rect2(23.5, -17.0, 6.0, 6.0), 0.0],              # 6b/10h: Giustiniani'yle konuşma
	"sis": ["sur", Rect2(-14.0, -47.5, 7.0, 6.0), 0.0],               # 24 ikinci yarı (Ayasofya parçası): Makarios'la konuşma
	"alay": ["ic", Rect2(-2.3, -30.0, 4.6, 42.0), 0.0],               # 24: ikona alayının yolu (çeşme kıvrımı hariç)
}

var bolum := "23"
var alan := "avlu"
var sure := 120.0
var harita := false
var ch: Node3D
var city: ByzCity


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"bolum": bolum = kv[1]
			"alan": alan = kv[1]
			"sure": sure = float(kv[1])
			"harita": harita = kv[1] == "1"
	GameState.autotest = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if bolum == "istem":
		_istem_denet.call_deferred()
		return
	match bolum:
		"6": GameState.chapter_outcomes[4] = "4b.1"
		"7": GameState.chapter_outcomes[6] = "6b.1"
		"10h", "12b": GameState.chapter_outcomes[8] = "8.1"
		"13":
			GameState.chapter_outcomes[10] = "10H.1"
	_surus.call_deferred()


func _surus() -> void:
	var t0 := Time.get_ticks_msec()
	ch = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	for i in 200:
		await get_tree().physics_frame
		city = ch.get("city") as ByzCity
		if city != null and not get_tree().get_nodes_in_group("sight_dodgers").is_empty():
			break
	if city == null:
		print("YAYAKONTROL FAIL bolum=%s: şehir kurulmadı" % bolum)
		get_tree().quit(1)
		return
	await get_tree().physics_frame
	var yuruyen: Array[Walker] = []
	for w in get_tree().get_nodes_in_group("sight_dodgers"):
		if w is Walker and is_instance_valid((w as Walker).person) and (w as Walker).person.has_meta("walker"):
			yuruyen.append(w)
	var eski := "--yaya-eski" in OS.get_cmdline_user_args()
	print("YAYA bolum=%s kurulum_ms=%d yuruyen=%d eski=%s" % [bolum, Time.get_ticks_msec() - t0, yuruyen.size(), eski])
	for w in yuruyen:
		var ic := city.saray_kok != null and city.saray_kok.is_ancestor_of(w.person)
		var p := (city.saray_kok if ic else city).to_local(w.person.global_position)
		print("YAYA dogus %s (%.1f, %.1f) tohum=%d dugum=%d" % ["ic" if ic else "sur", p.x, p.z, w.seed_value, w.nodes.size()])
	var toplam := 0
	Engine.time_scale = 10.0
	for ad in alan.split(","):
		toplam += await _olc(ad, yuruyen)
	print("YAYAKONTROL %s bolum=%s alan=%s giren=%d ms=%d" % ["OLCUM(eski)" if eski else ("PASS" if toplam == 0 else "FAIL"), bolum, alan, toplam, Time.get_ticks_msec() - t0])
	get_tree().quit(0 if eski or toplam == 0 else 1)


## 12b: İmparator, Sfrancis ve oyuncunun durduğu sur yolu (yeri bölüm hesaplar)
func _suryolu() -> Array:
	var a: Vector3 = ch.get("EMP_AT")
	var b: Vector3 = ch.get("WALL_TOP")
	return ["sur", Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z)).grow(2.5), a.y]


## Oyuncu alanın ortasında; SURE oyun saniyesi boyunca her saniye alandaki dolaşanlar. Dönen: örnek sayısı
func _olc(ad: String, yuruyen: Array[Walker]) -> int:
	if ad == "sis":
		# 24'ün ikinci yarısı: Ayasofya parçası (bölümün kendi geçişi), yeni yürüyenler
		ch.call("_to_ayasofya")
		city = ch.get("city") as ByzCity
		yuruyen = []
		for i in 200:
			await get_tree().physics_frame
			yuruyen.assign(get_tree().get_nodes_in_group("sight_dodgers").filter(func(w: Node) -> bool: return w is Walker and city.is_ancestor_of(w)))
			if i > 6 and not yuruyen.is_empty():
				break
	var spec: Array = _suryolu() if ad == "suryolu" else ALAN[ad]
	var kok: Node3D = city.saray_kok if (spec[0] == "ic" and city.saray_kok != null) else city
	var r: Rect2 = spec[1]
	var orta := kok.to_global(Vector3(r.get_center().x, float(spec[2]) + 0.05, r.get_center().y))
	if harita:
		for w: Walker in yuruyen:
			if kok.is_ancestor_of(w.person) and (kok != city or city.saray_kok == null or w.person.get_parent() == city):
				_harita(kok, w.nodes, r)
				break
	var girdi := 0
	var kisi := {}
	var yol := {}
	var onceki := {}
	var hayat_en := 0
	var sn := 0.0
	var ms := Time.get_ticks_msec()
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	while sn < sure:
		pl.global_position = orta
		await get_tree().create_timer(1.0, false).timeout
		if not is_instance_valid(kok):
			print("YAYA bolum=%s alan=%s: bölüm %d. saniyede bu parçayı söktü (ölçüm yarım; sure= kısalt)" % [bolum, ad, int(sn)])
			return girdi + 1          # yarım ölçüm geçer sayılmaz
		sn += 1.0
		for w in yuruyen:
			if not is_instance_valid(w) or not is_instance_valid(w.person):
				continue
			var g := w.person.global_position
			var id := w.person.get_instance_id()
			yol[id] = float(yol.get(id, 0.0)) + (g.distance_to(onceki[id]) if onceki.has(id) else 0.0)
			onceki[id] = g
			if w.person.is_visible_in_tree() and _icinde(kok, g, r, float(spec[2])):
				girdi += 1
				kisi["yuruyen%d" % id] = int(kisi.get("yuruyen%d" % id, 0)) + 1
		for cl in ch.find_children("CityLife", "Node3D", true, false):
			var n := 0
			for ag in cl.get("agents"):
				if not ag.active or ag.body == null:
					continue
				n += 1
				var g2: Vector3 = (cl as Node3D).to_global(ag.pos) if cl is IstHayatYakin else (ag.body as Node3D).global_position
				if _icinde(kok, g2, r, float(spec[2])):
					girdi += 1
					kisi["%s%d" % ["hayat" if cl is IstHayatYakin else "citylife", ag.body.get_instance_id()]] = 1
			hayat_en = maxi(hayat_en, n)
	var gezen := 0
	for id in yol:
		if float(yol[id]) > 3.0:
			gezen += 1
	print("YAYA bolum=%s alan=%s %d sn: tören alanında dolaşan örnek=%d, ayrı kişi=%d (%s) · yürüyen %d, gezen %d · hayat en çok %d etkin · %d ms" % [bolum, ad,
		int(sn), girdi, kisi.size(), ", ".join(kisi.keys().map(func(k: String) -> String: return k.rstrip("0123456789-") )), yol.size(), gezen, hayat_en, Time.get_ticks_msec() - ms])
	return girdi


## İstem kipi (bolum=istem): bölüm kurmadan, boş zeminde bir yabancı ve bir eşya. Yabancının istemi: konuşma yokken var,
## replik sürerken ve arka plan zincirinde yok, bitince yine var, bakış çekilince silinir. Eşyanın odağı replikte de kalır.
func _istem_denet() -> void:
	var sahne := _IstemSahne.new()
	get_tree().root.add_child(sahne)
	get_tree().current_scene = sahne
	var hud := Hud.new()
	sahne.add_child(hud)
	var pl := Player.new()
	sahne.add_child(pl)
	sahne.player = pl
	# Kökenden uzakta: Hud'un portre stüdyosundaki kişiler kökende durur (2,2 m içinde başka etkileşim → konuşma alanı açılmaz)
	var o := Vector3(60, 0, 60)
	Props.solid(sahne, Vector3(20, 0.2, 20), o + Vector3(0, -0.1, 0), Color.GRAY)
	pl.global_position = o + Vector3(0, 0.05, 0)
	var kadin := Person.new({"coat": Color("6a3a5a"), "robe": Color("6a3a5a"), "skirt": true, "hair": Color("3a2a1e")})
	kadin.position = o + Vector3(0, 0, -1.6)
	kadin.set_meta("walker", true)
	sahne.add_child(kadin)
	var esya := Props.interactable(sahne, "esya_deneme", Vector3(0.8, 1.8, 0.8), o + Vector3(1.8, 0.95, 0))
	pl.frozen = false
	await get_tree().create_timer(1.0).timeout
	var hata := 0
	var bak := func(ad: String, hedef: Vector3, odak: String, istemli: bool) -> int:
		pl.face(hedef)
		for i in 12:
			await get_tree().physics_frame
		var ok: bool = pl.focus_id == odak and (hud.prompt_text() != "") == istemli
		print("YAYA istem %s: odak=\"%s\" istem=\"%s\" %s" % [ad, pl.focus_id, hud.prompt_text(), "tamam" if ok else "HATA"])
		return 0 if ok else 1
	var yuz := o + Vector3(0, 1.4, -1.6)
	print("YAYA istem kurulum: kişi=%s alan=%s susar=%s donuk=%s" % [kadin.global_position, str(kadin.find_children("Interact_*", "", true, false)),
		hud.yabanci_susar(), pl.frozen])
	hata += await bak.call("konuşma yok, yabancıya bakış", yuz, "npc:crowd", true)
	hata += await bak.call("bakış çekildi", o + Vector3(0, 1.4, 5.0), "", false)
	hata += await bak.call("yeniden yabancı", yuz, "npc:crowd", true)
	hud.line_open = true
	hata += await bak.call("replik açık, yabancı", yuz, "", false)
	hata += await bak.call("replik açık, eşya", esya.global_position, "esya_deneme", false)
	hud.line_open = false
	hata += await bak.call("replik bitti, yabancı", yuz, "npc:crowd", true)
	hud._chain_running = 1
	hata += await bak.call("zincirin iki satırı arası, yabancı", yuz, "", false)
	hud._chain_running = 0
	hata += await bak.call("zincir bitti, yabancı", yuz, "npc:crowd", true)
	print("YAYAKONTROL %s bolum=istem hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit(0 if hata == 0 else 1)


class _IstemSahne extends Node3D:
	var player: Player


func _icinde(kok: Node3D, g: Vector3, r: Rect2, y: float) -> bool:
	var p := kok.to_local(g)
	return absf(p.y - y) < 1.5 and r.has_point(Vector2(p.x, p.z))


## Yürüyüş düğümlerinin haritası (2 m'lik göz): o düğüm, # tören alanı, @ alandaki düğüm
func _harita(kok: Node3D, dugum: Array[Vector3], r: Rect2) -> void:
	var var_ := {}
	for n in dugum:
		var p := kok.to_local(n)
		var_[Vector2i(roundi(p.x / 2.0), roundi(p.z / 2.0))] = true
	for z in range(-23, 15):
		var s := ""
		for x in range(-23, 20):
			var ic := r.has_point(Vector2(x * 2.0, z * 2.0))
			s += ("@" if ic else "o") if var_.has(Vector2i(x, z)) else ("#" if ic else ".")
		print("YAYA harita z=%4d %s" % [z * 2, s])
