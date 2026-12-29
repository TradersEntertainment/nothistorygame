extends RefCounted
## AL_KISI: tanımdaki kişileri oyunun kendi figür pişiricisiyle (kum/birlik_figur.gd) bütün hareketleriyle pişirir; ham/kisi_<ad>.bin.
## Fark: iş aleti de tutturur ("alet": [...]) ve üç yeni klip türü vardır. Kurulum: `await a.al(o, {"yalniz": [...]})`.
##   "alet": iki elli alet elde (gor: hangi alet, aim: işin noktası, it: namluya girip çıkar, hiz: yürürken) · "tepki": Rig'in canlı tepkisi
##   (nod, point, cheer…) · öbürleri pişiricinin kendi türleri (rig, is, poz, ual, dus, hamle)

var o
var Fig
var Pisir
var Esya


func al(p_o, k := {}) -> void:
	o = p_o
	Fig = load("res://scripts/kum/birlik_figur.gd")
	Pisir = load("res://scripts/npc/g_deri_pisir.gd")
	Esya = load("res://scripts/level/items.gd")
	for t: Dictionary in o.tanim["kisiler"]:
		var ad := str(t["ad"])
		if k.has("yalniz") and not ad in k["yalniz"]:
			continue
		await o.adim("kisi_" + ad, func() -> void: _bir(t), 40.0)
	o.biten("kisi")


func _bir(t: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var ham: Dictionary = await _pisir(t)
	if ham.is_empty():
		print("PISIR kisi YOK %s" % t["ad"])
		return
	var tn := {"model": t["model"], "silah": t.get("silah", "")}
	var f = Fig._kur(ham, Pisir.malzeme(Fig._model(tn)))
	f.malz.set_shader_parameter("b_beyaz", Pisir.beyaz_uv(Fig._model(tn)))
	var d = o.dokum_ac("kisi_" + str(t["ad"]))
	var m: ShaderMaterial = f.malz
	d.yaz("figur", 0, {"tanim": t, "ham": ham, "malz": d.malz_no(m), "beyaz": Pisir.beyaz_uv(Fig._model(tn)), "ucgen": f.ucgen})
	d.bitir("kisi_" + str(t["ad"]))
	print("PISIR kisi %s %d ms ucgen=%s kemik=%d satir=%d klip=%s" % [t["ad"], Time.get_ticks_msec() - t0, f.ucgen, int(ham["gen"]) / 3, ham["boy"], (ham["klip"] as Dictionary).keys()])
	o.biten("kisi_" + str(t["ad"]))


## Vector3/Color dizileri tanımdan (JSON) gerçek türe
static func _tur(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}
		for q: Variant in v:
			d[q] = _tur(v[q])
		return d
	if v is String and (v as String).begins_with("#"):
		return Color(v)
	return v


func _pisir(t: Dictionary) -> Dictionary:
	var tasiyan: Node = o.agac.root.get_node("GameState")
	var kisi: Dictionary = _tur(t.get("kisi", {}))
	var p = (load("res://scripts/npc/person.gd") as GDScript).new({"n": int(t.get("n", 3))}.merged(kisi, true))
	var tn := {"model": t["model"], "silah": t.get("silah", "")}
	p.set_meta("gderi_model", Fig._model(tn))
	for m in ["no_talk", "no_chat", "no_yield", "elbos"]:
		p.set_meta(m, true)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	tasiyan.add_child(p)
	p.remove_from_group("persons")
	p.global_position = Vector3(0, -900, 0)
	var silah := str(t.get("silah", ""))
	Fig._silah_ver(p, silah)
	var aletler := {}
	for a: String in t.get("alet", []):
		var n: Node3D = p.give_tool(a, {"activity": "", "aim": Vector3(0.25, 3.0, 0.6), "phase": 0.0, "frozen": true})
		if n != null:
			aletler[a] = n
	o.at()
	var g = Pisir.hazirla(p)
	if g == null:
		tasiyan.remove_child(p)
		p.queue_free()
		return {}
	var la = (load("res://scripts/npc/limb_anim.gd") as GDScript).new()
	p.add_child(la)
	la.set_process(false)
	la.bind(p.rig)
	var s := {"p": p, "g": g, "talim": null, "la": la, "silah": silah, "mizrak": p._elbow_r.get_node_or_null("Spear"), "gonder": [], "kumas": null, "bol": false}
	var parca = await Fig._parcalar(s)
	o.at()
	var tarif: Dictionary = (Fig.TEMEL as Dictionary).duplicate()
	tarif.merge(Fig.TAKIM[Fig.takim(silah)], true)
	tarif.merge(t.get("klip", {}), true)
	for ad: String in tarif.keys():
		if t.has("yalniz") and not ad in t["yalniz"] and not (t.get("klip", {}) as Dictionary).has(ad):
			tarif.erase(ad)
	var sn_ := float(t.get("dur_sn", 5.0))
	for ad: String in ["dur", "dur2", "dur3", "konus_r", "konus_l"]:
		if tarif.has(ad) and (tarif[ad] as Dictionary)["tur"] in ["rig", "is"]:
			tarif[ad] = (tarif[ad] as Dictionary).merged({"sn": sn_, "n": roundi(sn_ * float(Fig.FPS)) + 1}, true)
	s["kol"] = Fig.KOL_YAY if silah == "yay" else Fig.KOL_YAKIN if silah in ["kilic", ""] else []
	var klipler := {}
	var satirlar: Array[PackedFloat32Array] = []
	# Ağın ayrıntı basamakları her eşya eldeyken alınan pozdan kurulur (gizli alet küçük yazılır, sadeleşince yok oluyordu)
	Fig._sifirla(s)
	for a: String in aletler:
		(aletler[a] as Node3D).visible = true
		Esya._tool_pose(p, aletler[a])
	var ilk: PackedFloat32Array = Fig._satir(s, parca)
	for ad: String in tarif:
		var q: Dictionary = tarif[ad]
		var r: Array
		for a: String in aletler:
			(aletler[a] as Node3D).visible = a in q.get("gor", [])
		match str(q["tur"]):
			"alet": r = _klip_alet(s, parca, q, aletler)
			"tepki": r = await _klip_tepki(s, parca, q)
			_: r = await Fig._klip(s, parca, q)
		var vs := 0.45
		if q["tur"] == "ual":
			vs = LimbAnim_hit(la, str(q["k"]))
		klipler[ad] = [satirlar.size(), (r[0] as Array).size(), bool(q.get("d", false)), r[1], r[2], clampf(vs, 0.2, 0.7)]
		satirlar.append_array(r[0])
		await o.kare()
	tasiyan.remove_child(p)
	p.queue_free()
	var ham: Dictionary = Fig._paket(Fig._aglar(parca, ilk), satirlar)
	ham["klip"] = klipler
	ham["bayrak"] = []
	ham["agiz"] = Vector3(0, 1.4, 0.9)
	ham["govde"] = parca.bag.size()
	o.at()
	return ham


static func LimbAnim_hit(la: Object, k: String) -> float:
	var s = la.get_script()
	return float(s.hit_time(k)) / maxf(float(s.length(k)), 0.01)


## İki elli alet: Rig yürür ya da durur, alet işin çizgisine konur, iki el sapa uzanır (level/items.gd _tool_pose)
func _klip_alet(s: Dictionary, parca, t: Dictionary, aletler: Dictionary) -> Array:
	var p = s["p"]
	var r = p.rig
	var out: Array[PackedFloat32Array] = []
	var n := int(t.get("n", 25))
	var sn := float(t.get("sn", 2.0))
	var v := float(t.get("hiz", 0.0))
	var dongu := bool(t.get("d", true))
	Fig._sifirla(s)
	r.lock = 0
	r.speed = v
	if v > 0.0:
		var rs = r.get_script()
		sn = TAU / float(rs.kadans(v))
	for i in 40:
		r.speed = v
		r.update(0.05, false, false)
	if v <= 0.0 and not t.get("it", false):
		Fig._basis_sabit(s, r, t.get("ek", {}))
	var dt := sn / float(n - 1)
	var ek := (3 if v > 0.0 else 8) if dongu else 0
	var aim: Array = t.get("aim", [0.25, 3.0, 0.6])
	for i in n + ek:
		if i > 0:
			for _a in 2:
				r.speed = v
				r.update(dt * 0.5, false, false)
		var f := fposmod(float(i) / float(n - 1), 1.0) if dongu else float(i) / float(n - 1)
		for a: String in t["gor"]:
			var al_: Node3D = aletler.get(a)
			if al_ == null:
				continue
			al_.set_meta("tool_kind", "rammer")      # itme çizgisi tokmağınki: kepçe de namluya sürülür
			al_.set_meta("tool_ram", bool(t.get("it", false)))
			al_.set_meta("tool_ph0", f)
			al_.set_meta("tool_aim", Vector3(aim[0], aim[1], aim[2]))
			Esya._tool_pose(p, al_)
		out.append(Fig._satir_ek(s, parca, {"tur": "is", "ek": t.get("ek", {})}, f) if v <= 0.0 else Fig._satir(s, parca))
	if ek > 0:
		Fig._dikis(out, n, ek, s)
	s.erase("alt")
	s.erase("dip")
	return [out, sn, v * sn]


## Canlı tepki (baş sallama, gösterme, sevinme): kişi gerçek zamanda oynar, kareleri eşit aralığa çekilir
func _klip_tepki(s: Dictionary, parca, t: Dictionary) -> Array:
	var p = s["p"]
	Fig._sifirla(s)
	var n := int(t.get("n", 24))
	var sn := float(t.get("sn", 2.0))
	var ham: Array = []
	var zaman: Array = []
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		await o.agac.process_frame
	p.rig.emote(str(t["k"]))
	var t0 := Time.get_ticks_msec()
	while true:
		await o.agac.process_frame
		var z := (Time.get_ticks_msec() - t0) / 1000.0
		zaman.append(z)
		ham.append(Fig._satir(s, parca))
		o.at()
		if z >= sn:
			break
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.global_position = Vector3(0, -900, 0)
	var out: Array[PackedFloat32Array] = []
	for i in n:
		var z: float = float(zaman[0]) + (sn - float(zaman[0])) * i / float(n - 1)
		var j := 0
		while j < zaman.size() - 2 and float(zaman[j + 1]) < z:
			j += 1
		var w := clampf((z - float(zaman[j])) / maxf(float(zaman[j + 1]) - float(zaman[j]), 0.0001), 0.0, 1.0)
		var a: PackedFloat32Array = ham[j]
		var b: PackedFloat32Array = ham[j + 1]
		var y := PackedFloat32Array()
		y.resize(a.size())
		for q in a.size():
			y[q] = lerpf(a[q], b[q], w)
		out.append(y)
	print("PISIR tepki %s kare=%d" % [t["k"], ham.size()])
	return [out, sn, 0.0]
