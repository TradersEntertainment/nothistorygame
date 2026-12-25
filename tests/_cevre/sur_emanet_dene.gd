extends Node
## AÇIK DÜNYA · P5 denemesi (başsız): sur seti (SurSetSahne) iki BOŞ sahne arasında kurulmadan taşınır; iç surun geçidi yürünür.
##   --is=tasi   41o ayarıyla kur → 37o → 41o → 37o (üç tur): süre, düğüm, bellek; her engel tek tek (genel ayar, gök, onarım,
##               kapı, dolgu, bölümün eklediği düğüm ve lamba); 37o'nun baştan kurulmuş hâliyle karşılaştırma
##   --is=gecit  42b ayarı + ic_gecit: geçit ışınla boş, oyuncu şehirden peribolosa ve geri yürür; 36b'ye taşınca da
##   --is=uyum   28o, 41o, 37o, 32o, 26o, 22o, 42b, 36b ayarları birbirine uyuyor mu (hangi ayar engel)
## Koşu: SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/sur_emanet_dene.tscn --is=tasi
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
const Zemin := preload("res://scripts/level/zemin.gd")
## Bölümlerin bugünkü kuruluş ayarları (41o ve 42b boş hendekle: PLAN 3.5)
const AYAR := {
	"28o": {"saglam": true, "dolgu": 0.0, "kalas": false, "gun_gate": true, "field_keep": [Rect2(-18.0, 120.0, 48.0, 9.0)]},
	"41o": {"saglam": false, "dolgu": 0.0, "kalas": false, "field_keep": [Rect2(-85.0, 119.0, 26.0, 30.0)]},
	"37o": {"saglam": false, "dolgu": 0.0, "kalas": false},
	"32o": {"saglam": false, "dolgu": 0.5},
	"26o": {"saglam": false, "dolgu": 1.0, "romanos_kanat": true, "govde_gorunur": true, "assault_mode": true},
	"22o": {"saglam": false, "dolgu": 0.0},
	"42b": {"saglam": true, "dolgu": 0.0, "kalas": false},
	"36b": {"saglam": true, "dolgu": 0.0, "kalas": false, "poterna_acik": true, "field_keep": [Rect2(-31.9, 36.0, 28.0, 60.0)]},
}

var hata := 0
var sahne: Node3D
var oyuncu: Player


func _ready() -> void:
	_kos.call_deferred()


func _bak(ad: String, olur: bool, ek := "") -> void:
	if not olur:
		hata += 1
	print("SUREMANET %s %s %s" % ["tamam" if olur else "HATA", ad, ek])


func _kare(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _yeni_sahne(ad: String) -> Node3D:
	var s := Node3D.new()
	s.name = "Bolum_" + ad
	s.scene_file_path = "res://scenes/chapter%s.tscn" % ad
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	return s


func _ay(ad: String, ek := {}) -> Dictionary:
	var a: Dictionary = (AYAR[ad] as Dictionary).duplicate()
	a.erase("saglam")
	a.merge(ek, true)
	return a


func _sur(ad: String) -> SurSet:
	return SurSet.yeni("mesoteikhion", AYAR[ad]["saglam"])


## Setin izi: kişi ve yürüyen kalabalık dışında her şey (görünürlük, yer, ışık, kapalı çarpışma) sayılara indirgenir
func _iz(ss: SurSetSahne) -> Dictionary:
	var o := {"dugum": 0, "gorunur": 0, "carp": 0, "kapali": 0, "ag": 0, "isik": 0, "isik_g": 0, "yer": 0.0}
	for n in ss.find_children("*", "", true, false):
		o["dugum"] += 1
		if n is CollisionShape3D:
			o["carp"] += 1
			o["kapali"] += int((n as CollisionShape3D).disabled)
		if n is GeometryInstance3D:
			o["ag"] += 1
			o["gorunur"] += int((n as Node3D).is_visible_in_tree())
			if not n is MultiMeshInstance3D:
				var p := (n as Node3D).global_position
				o["yer"] += absf(p.x) + absf(p.y) + absf(p.z)
		if n is Light3D:
			o["isik"] += 1
			o["isik_g"] += int((n as Node3D).is_visible_in_tree())
	return o


func _gok(ss: SurSetSahne) -> Dictionary:
	var e := ss.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	return {"ust": sm.sky_top_color.to_html(), "ufuk": sm.sky_horizon_color.to_html(), "ortam": e.ambient_light_color.to_html(), "ortam_g": snappedf(e.ambient_light_energy, 0.001),
		"poz": snappedf(e.tonemap_exposure, 0.001), "sis": e.fog_light_color.to_html(), "sis_y": snappedf(e.fog_density, 0.00001),
		"ay": ss.moon.light_color.to_html(), "ay_g": snappedf(ss.moon.light_energy, 0.001), "ay_yon": ss.moon.rotation_degrees.snapped(Vector3.ONE * 0.1)}


func _say(k: Node, tip: String) -> int:
	return k.find_children("*", tip, true, false).size()


func _olc(ad: String) -> Dictionary:
	var o := {"dugum": get_tree().get_node_count(), "yetim": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"nesne": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1)}
	print("SUREMANET olcum %s %s" % [ad, o])
	return o


func _zemin_ayar() -> Array:
	var m := Zemin.malzeme()
	var o: Array = []
	for u in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(u["name"])
		if v is Color or v is float:
			o.append(v)
	return o


func _statikler() -> Dictionary:
	return {"etkin": SurSet.etkin != null, "harita_v2": MapView.v2, "sur_yeni_ayar": SiegeField.flat_y, "zemin": _zemin_ayar().hash()}


func _isin(a: Vector3, b: Vector3) -> Dictionary:
	return sahne.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))


func _kos() -> void:
	var i := "tasi"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--is="):
			i = arg.trim_prefix("--is=")
	var t0 := Time.get_ticks_msec()
	print("SUREMANET basla is=%s acilis=%d ms" % [i, t0])
	match i:
		"gecit":
			await _gecit()
		"uyum":
			await _uyum()
		_:
			await _tasi()
	print("SUREMANET sonuc is=%s hata=%d sure=%d sn" % [i, hata, (Time.get_ticks_msec() - t0) / 1000])
	get_tree().quit()


# ================================================================ uyum

func _uyum() -> void:
	for a: String in AYAR:
		var ss := SurSetSahne.new()      # kurulmaz: yalnız ayar karşılaştırması
		ss.sur = _sur(a)
		ss.field = SiegeField.new()
		var ay := _ay(a)
		for k: String in ay:
			ss.set(k, ay[k])
		ss.field.keep = [Rect2(-8.0, 104.0, 34.0, 30.0)] + ss.field_keep
		var sat := ""
		for b: String in AYAR:
			if a == b:
				continue
			var ist := _ay(b)
			ist["sur"] = _sur(b)
			var u := ss.uymayan(ist)
			sat += " %s=%s" % [b, "ayakta" if u == "" else u]
		print("SUREMANET uyum %s ->%s" % [a, sat])
		ss.field.free()
		ss.free()
	await get_tree().process_frame


# ================================================================ taşıma

func _tasi() -> void:
	sahne = _yeni_sahne("41o")
	var t := Time.get_ticks_usec()
	var ss := SurSetSahne.al(sahne, _sur("41o"), _ay("41o"))
	print("SUREMANET kurulum 41o %.0f ms (sur %.0f set %.0f)" % [(Time.get_ticks_usec() - t) / 1000.0, float(ss.ms["toplam_ms"]), float(ss.ms["set_ms"])])
	await _kare(90)
	var kimlik := ss.get_instance_id()
	var ek: Array = []
	for k: Node in [ss, ss.ova, ss.field, ss.far_gun]:
		for c in k.get_children():
			if not ss._kendi.has(c.get_instance_id()):
				ek.append("%s/%s(%s)" % [k.name, c.name, c.get_class()])
	_bak("set kendiliginden dugum eklemez", ek.is_empty(), str(ek))
	# aşağıdaki bölük (formation) bastığı yerdeki dinlenen kümeyi bilerek kaldırır (ova_yolu.ac), küme taşınan sette geri
	# gelmez: ölçü kümesiz hâlden alınır, kaç düğüm eksildiği yazılır
	var kume0 := ss.find_children("*", "", true, false).size()
	preload("res://scripts/level/ova_yolu.gd").ac(ss.field, Rect2(-40.0 - 8 * 0.8 - 1.0, 123.0 - 4 * 0.8 - 1.0, 8 * 1.6 + 2.0, 4 * 1.6 + 2.0))
	await _kare(3)
	print("SUREMANET bolugun kaldirdigi ova kumesi %d dugum" % (kume0 - ss.find_children("*", "", true, false).size()))
	var iz0 := _iz(ss)
	var gok0 := _gok(ss)
	var st0 := _statikler()
	print("SUREMANET iz kurulu %s\nSUREMANET gok kurulu %s\nSUREMANET statik %s" % [iz0, gok0, st0])
	var ref: Dictionary = {}
	for tur in 3:
		var hedef := "37o" if tur % 2 == 0 else "41o"
		# bölümün yaptıkları: gündüz, onarım, köprü, dolgu, ova birliği, lamba, top çevresi, gizlenen parça, patlama
		ss.make_day()
		ss.set_repair(3 + tur * 3)
		ss.gun_present(false)
		ss.build_great_gun()
		ss.field.formation(Vector3(-40.0, 0, 123.0), Color("b3262d"), 8, 4, Color("2e6a3a"))
		ss.lights.append(Night.torch(sahne, Vector3(-14, 0, 60)))
		(ss.get_child(ss.get_child_count() - 1) as Node).set("visible", false)
		ss.kesim["parca"]["kalas"].tak()
		ss.kesim["parca"]["poterna"].ac(true, false)
		ss.field.bombard = true
		ss.fire_flash()
		await _kare(20)
		ss.make_dawn(0.01)
		await _kare(10)
		var eski := sahne
		_bak("tut", Emanet.tut(sahne), "%s" % ss.emanet_olur())
		var st1 := _statikler()
		_bak("genel ayar yolda durur", st1 == st0, "" if st1 == st0 else str(st1))
		eski.queue_free()
		get_tree().current_scene = null
		await get_tree().process_frame
		await get_tree().process_frame
		sahne = _yeni_sahne(hedef)
		t = Time.get_ticks_usec()
		ss = SurSetSahne.al(sahne, _sur(hedef), _ay(hedef))
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		_bak("ayni set %s" % hedef, ss.get_instance_id() == kimlik, "al=%.1f ms (cikis=%.1f giris=%.1f)" % [ms, Emanet.olcum.get("cikis_ms", -1.0), Emanet.olcum.get("giris_ms", -1.0)])
		await _kare(60)
		_bak("genel ayar", _statikler() == st0, str(_statikler()) if _statikler() != st0 else "")
		_bak("gok ayni", _gok(ss) == gok0, str(_gok(ss)) if _gok(ss) != gok0 else "")
		_bak("tek gok", _say(sahne, "WorldEnvironment") == 1 and _say(sahne, "DirectionalLight3D") == 1, "%d %d" % [_say(sahne, "WorldEnvironment"), _say(sahne, "DirectionalLight3D")])
		var iz := _iz(ss)
		var fark := {}
		for k: String in iz:
			if absf(float(iz[k]) - float(iz0[k])) > (0.5 if k != "yer" else 60.0):
				fark[k] = [iz0[k], iz[k]]
		_bak("set kuruldugu gibi", fark.is_empty(), str(fark))
		var y := _isin(Vector3(6, 3, 9), Vector3(6, -4, 9))
		_bak("zemin kati", not y.is_empty() and absf((y["position"] as Vector3).y) < 0.3, str(y.get("position", "yok")))
		# köprü: kalasın üstünden dibe ışın köprüye değmez (dip kesimin kendi zemini)
		var kz := (ss.sur.hendek_z0() + ss.sur.hendek_z1()) * 0.5
		var kalan := _isin(Vector3(ss.sur.poterna_x(), 3, kz), Vector3(ss.sur.poterna_x(), -14, kz))
		var neye := "bos" if kalan.is_empty() else "%s y %.2f" % [(kalan["collider"] as Node).name, (kalan["position"] as Vector3).y]
		_bak("kalas sokulu", not neye.begins_with("Ahsap_Kalas"), "%s (dip %.2f, z %.1f)" % [neye, ss.sur.hendek_dip_y(), kz])
		_bak("harita", MapView.v2 and get_tree().get_nodes_in_group(MapView.GROUP).size() == 1, str(get_tree().get_nodes_in_group(MapView.GROUP).size()))
		var o := _olc("tur%d %s" % [tur + 1, hedef])
		if ref.is_empty():
			ref = o
		else:
			_bak("dugum artmaz", o["dugum"] <= ref["dugum"] + 5, "%d -> %d" % [ref["dugum"], o["dugum"]])
			_bak("yetim artmaz", o["yetim"] <= ref["yetim"] + 5, "%d -> %d" % [ref["yetim"], o["yetim"]])
			_bak("bellek artmaz", o["mb"] <= ref["mb"] + 8.0, "%.1f -> %.1f MB" % [ref["mb"], o["mb"]])
	# baştan kurulan 37o ile aynı mı
	Emanet.tut(sahne)
	sahne.queue_free()
	Emanet.birak()
	await _kare(5)
	_bak("birak temizler", SurSet.etkin == null and not MapView.v2 and not Emanet.tasiyor, str(_statikler()))
	if OS.get_cmdline_user_args().has("--taze"):
		sahne = _yeni_sahne("37o")
		t = Time.get_ticks_usec()
		ss = SurSetSahne.al(sahne, _sur("37o"), _ay("37o"))
		print("SUREMANET kurulum 37o %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		await _kare(60)
		print("SUREMANET iz taze37o %s" % _iz(ss))
		_bak("taze gok ayni", _gok(ss) == gok0, str(_gok(ss)))


# ================================================================ iç sur geçidi

func _gecit() -> void:
	sahne = _yeni_sahne("42b")
	var h := Hud.new()
	sahne.add_child(h)
	oyuncu = Player.new()
	sahne.add_child(oyuncu)
	oyuncu.global_position = Vector3(-16, 3, -30)
	oyuncu.frozen = true
	var t := Time.get_ticks_usec()
	var s := _sur("42b")
	print("SUREMANET oyuncu ve hud hazir, acilistan %d ms" % Time.get_ticks_msec())
	var ss := SurSetSahne.al(sahne, s, _ay("42b", {"ic_gecit": true, "field_keep": AYAR["36b"]["field_keep"]}))
	print("SUREMANET kurulum 42b+gecit %.0f ms dugum=%d" % [(Time.get_ticks_usec() - t) / 1000.0, get_tree().get_node_count()])
	h.set_fade(0.0)
	await _kare(60)
	var y := s.ic_gecit_yol()
	print("SUREMANET gecit yol=%s poterna_x=%.2f depo=%s" % [y, s.poterna_x(), s.depo()])
	_bak("yol var", y.size() == 5)
	var r := _isin(y[1] + Vector3(0, 1.2, 0), y[3] + Vector3(0, 1.2, 0))
	_bak("kapali kanat keser", not r.is_empty() and absf((r["position"] as Vector3).z - (-1.0)) < 0.5, str(r.get("position", "yok")))
	ss.ic_poterna_ac(true, false)
	await _kare(3)
	for dx: float in [-0.3, 0.0, 0.3]:
		for dy: float in [0.35, 1.2, 1.75]:
			r = _isin(y[0] + Vector3(dx, dy, 0), y[4] + Vector3(dx, dy, 0))
			_bak("acik gecit isin x%+.1f y%.2f" % [dx, dy], r.is_empty(), str(r.get("position", "")))
	await _yuru("sehirden peribolosa", y)
	var g := y.duplicate()
	g.reverse()
	await _yuru("peribolostan sehre", g)
	# 36b'ye kurulmadan
	oyuncu.reparent(self)
	h.reparent(self)
	ss.make_day()
	_bak("tut", Emanet.tut(sahne))
	sahne.queue_free()
	get_tree().current_scene = null
	await get_tree().process_frame
	sahne = _yeni_sahne("36b")
	oyuncu.reparent(sahne)
	h.reparent(sahne)
	t = Time.get_ticks_usec()
	var id := ss.get_instance_id()
	ss = SurSetSahne.al(sahne, _sur("36b"), _ay("36b"))
	_bak("36b ayni set", ss.get_instance_id() == id, "al=%.1f ms cikis=%.1f giris=%.1f" % [(Time.get_ticks_usec() - t) / 1000.0, Emanet.olcum.get("cikis_ms", -1.0), Emanet.olcum.get("giris_ms", -1.0)])
	ss.ic_poterna_ac(true, false)
	await _kare(20)
	await _yuru("36b'de sehirden peribolosa", ss.sur.ic_gecit_yol())
	var pt: Dictionary = ss.sur.a.poterna()
	var ic: Vector3 = ss.sur.c(pt["ic"]["yerel"])
	var sah: Vector3 = ss.sur.c(pt["sahanlik"]["yerel"])
	r = _isin(ic + Vector3(0, 1.2, 0), sah + Vector3(0, 1.2, 0))
	_bak("36b dis poterna acik", r.is_empty(), str(r.get("position", "")))
	await _yuru("peribolostan dis poternaya", [Vector3(-8.0, 0, 9.5), ic, sah])


func _yuru(ad: String, yol: Array) -> void:
	oyuncu.global_position = (yol[0] as Vector3) + Vector3(0, 0.3, 0)
	oyuncu.velocity = Vector3.ZERO
	oyuncu.frozen = false
	await _kare(20)
	var en_dusuk := INF
	var en_yuksek := -INF
	var t := 0.0
	var olur := true
	for i in range(1, yol.size()):
		var h: Vector3 = yol[i]
		var sure := 0.0
		while Vector2(oyuncu.global_position.x - h.x, oyuncu.global_position.z - h.z).length() > 0.35:
			oyuncu.face(h + Vector3(0, 1.5, 0))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			sure += get_physics_process_delta_time()
			en_dusuk = minf(en_dusuk, oyuncu.global_position.y)
			en_yuksek = maxf(en_yuksek, oyuncu.global_position.y)
			if sure > 12.0:
				olur = false
				break
		t += sure
		if not olur:
			break
	Input.action_release("move_forward")
	_bak("yuru " + ad, olur, "%.1f sn y=[%.2f, %.2f] son=%s" % [t, en_dusuk, en_yuksek, oyuncu.global_position.snapped(Vector3.ONE * 0.01)])
