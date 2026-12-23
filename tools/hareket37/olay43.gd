extends Node
## G43 HAREKET OLAYI TARAMASI (yalnız ölçü; deneme kopyasında autoload, OLAY43=1 ile açılır). Bölüm --autotest'le oynarken her
## kişide dört kusuru sayar ve bölüm sonunda en kötüleri yazar:
##   DONUS  görünen gövde 0,133 sn'de DON_EN dereceden çok döndü (adımsız, omuz öncülüğü olmayan savrulma)
##   KLIP   gövde 0,2 sn boyunca KLIP_V m/sn'den hızlı giderken boşta klibi (adım da atmıyor), ya da yerinde dururken yürü/koş klibi
##   TITRE  0,5 sn içinde klip en az üç kez değişti
##   KAYMA  yerdeki tabanın (yerden < 1,2 cm) en az kayan noktası bir basışta KAY_EN cm'den çok kaydı
## Ölçü oyuncunun hızında: PACE=1 (geçişler gerçek süresinde), zaman ölçeği 1. OLAY43=2: her olayı anında da yazar. Örnek: PACE=1 OLAY43=1 OLAYSURE=60 godot --headless --fixed-fps 60 --path . -- --chapter=26 --autotest | grep OLAY43
const DON_EN := 50.0
const KLIP_V := 0.6
const KAY_EN := 5.0
const UZAK := 25.0

var _d := {}
var _t := 0.0
var _say := {}          # tür → sayı
var _kisi := {}         # "tür|ad" → [sayı, en kötü, metin]
var _ornek := 0
var _basis := 0
var _sure := float(OS.get_environment("OLAYSURE"))      # bu kadar oyun saniyesi sonra çık (0: bölüm sonuna dek)
var _bitti := false
const KUTU_EN := 9.0       # bu kadar cm kayanın son yarım saniyesi kare kare yazılır (OLAY43=2; en çok 12 kişi)
var _kutu := 0
var _kutu_t := 0


func _ready() -> void:
	if not OS.has_environment("OLAY43"):
		queue_free()
		return
	process_priority = -1000000      # başsızda GDeri aktarımı karenin başında (process_frame): bütün düğümlerden önce ölç
	process_mode = Node.PROCESS_MODE_ALWAYS


func _yaz_olay(tur: String, ad: String, x: float, m: String) -> void:
	_say[tur] = int(_say.get(tur, 0)) + 1
	if OS.get_environment("OLAY43") == "2":
		print("OLAY43 olay %s %s t=%.2f %s" % [tur, ad, _t, m])
	var k := tur + "|" + ad
	var e: Array = _kisi.get(k, [0, 0.0, ""])
	e[0] += 1
	if x > float(e[1]):
		e[1] = x
		e[2] = "t=%.1f %s" % [_t, m]
	_kisi[k] = e


func _process(dt: float) -> void:
	if get_tree().paused or dt <= 0.0:
		return
	if Engine.time_scale > 1.0:
		Engine.time_scale = 1.0      # autotest 2,5-3 kat hızlı oynatır: kişi 24 kare/sn görür, köşeler ve sıçramalar şişer
	_t += dt
	if _sure > 0.0 and _t > _sure and not _bitti:
		_bitti = true
		get_tree().quit(0)
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam != null else Vector3.ZERO
	var S = load("res://scripts/npc/g_deri.gd")
	for g in S._hepsi:
		if not is_instance_valid(g) or g.model == null or not is_instance_valid(g.kisi) or not g.kisi.is_inside_tree() or not g.kisi.is_visible_in_tree():
			continue
		var c: Node3D = g.kisi
		if kam == null or kp.distance_to(c.global_position) > UZAK:
			_d.erase(g.get_instance_id())
			continue
		var b: Node3D = g.rig.body
		var fw := b.global_basis.z
		var id: int = g.get_instance_id()
		var h: Dictionary = _d.get(id, {})
		var p := b.global_position
		if h.is_empty() or (h["p"] as Vector3).distance_to(p) > maxf(0.6, 7.0 * dt):
			_d[id] = {"p": p, "iz": [], "an": [], "son": {}, "kay": [0.0, 0.0], "kc": -9.0, "dc": -9.0, "tc": -9.0}
			continue
		_ornek += 1
		h["p"] = p
		var iz: Array = h["iz"]
		iz.append([_t, p, atan2(fw.x, fw.z), str(g._anim), "kok=%.3f,%.3f v=%.2f rig=%.2f don=%.0f" % [c.global_position.x, c.global_position.z, g._v34, g.rig.speed, rad_to_deg(g._don_ofs)], c.position])
		while iz.size() > 2 and _t - float(iz[0][0]) > 0.52:
			iz.pop_front()
		var ad := "%s/%s" % [str(c.name).left(18), str(g.ad)]
		var ga = g._ga
		var dik := b.global_basis.y.normalized().y > 0.9
		var par: Node = c.get_parent()
		var ek := "yol=%s/%s an=%s v34=%.2f rig=%.2f w2=%.1f is=%s seyrek=%s kip=%s don_ofs=%.0f lock=%s vy=%.1f wa=%.1f at=%s" % [str(par.get_parent().name).left(14) if par and par.get_parent() else "", str(par.name).left(14) + (":" + (par.get_script() as Script).resource_path.get_file() if par and par.get_script() else ""), g._anim, g._v34, g.rig.speed, g._w2, str(c.get("activity")), str(g._seyrek), str(ga.kip) if ga != null else "-", rad_to_deg(g._don_ofs), str(g.rig.lock), (p.y - float((iz[0][1] as Vector3).y)) / maxf(_t - float(iz[0][0]), 0.01), g._wa, "%.1f,%.1f,%.1f" % [p.x, p.y, p.z]]
		# 0,133 sn ve 0,2 sn önceki örnekler
		var i2 := iz.size() - 1
		var i1 := i2
		while i2 > 0 and _t - float(iz[i2][0]) < 0.2 - 1e-4:
			i2 -= 1
		while i1 > 0 and _t - float(iz[i1][0]) < 0.133 - 1e-4:
			i1 -= 1
		if dik and _t - float(iz[i1][0]) >= 0.12:
			var a := absf(rad_to_deg(wrapf(float(iz[-1][2]) - float(iz[i1][2]), -PI, PI)))
			if a > DON_EN and _t - float(h["dc"]) > 0.6:
				h["dc"] = _t
				_yaz_olay("DONUS", ad, a, "%.0f derece/0,13sn %s" % [a, ek])
		if dik and _t - float(iz[i2][0]) >= 0.19:
			var q: Vector3 = p - (iz[i2][1] as Vector3)
			var v := Vector2(q.x, q.z).length() / (_t - float(iz[i2][0]))
			var hep_bos := true
			var hep_yur := true
			for i in range(i2, iz.size()):
				var yur: bool = str(iz[i][3]) in ["walk", "run"]
				hep_bos = hep_bos and not yur
				hep_yur = hep_yur and yur
			var tirman := c.get_node_or_null("ClimbAnim") != null      # merdivende: yürüyüş klibi beklenmez
			var adimda: bool = ga != null and (float(ga.adim[0]) >= 0.0 or float(ga.adim[1]) >= 0.0)
			if _t - float(h["kc"]) > 0.6:
				# Geminin üstünde duran yolcu yürümüyor: hız taşıyıcısına (ebeveynine) göre
				var yerel: float = (c.position - (iz[i2][5] as Vector3)).length() / (_t - float(iz[i2][0]))
				if hep_bos and v > KLIP_V and yerel > KLIP_V * 0.5 and not adimda and not tirman and str(c.get("activity")) in ["", "<null>"]:
					h["kc"] = _t
					_yaz_olay("KLIP", ad, v, "bosta klip v=%.2f %s" % [v, ek])
				elif hep_yur and v < 0.05:
					h["kc"] = _t
					_yaz_olay("KLIP", ad, 0.5, "yerinde yuruyor v=%.2f %s" % [v, ek])
		var deg := 0
		for i in range(1, iz.size()):
			var x := _tur(str(iz[i][3]))
			if x != _tur(str(iz[i - 1][3])):
				deg += 1
		if deg >= 3 and _t - float(h["tc"]) > 0.6:
			h["tc"] = _t
			_yaz_olay("TITRE", ad, deg, "%d degisim/0,5sn %s" % [deg, ek])
			if _t > 2.0 and _kutu_t < 5 and OS.get_environment("OLAY43") == "2":
				_kutu_t += 1
				for l: Array in iz:
					print("KUTUT43 %s t=%.3f p=%.3f,%.3f yaw=%.0f an=%s %s" % [ad, l[0], (l[1] as Vector3).x, (l[1] as Vector3).z, rad_to_deg(l[2]), l[3], l[4]])
		# Düşen/savrulan (patlama, "fall") yere basmıyor: ayağı kilitlenmez, kayma sayılmaz
		if ga != null and int(ga.kip) > 0 and int(g._seyrek) <= 1 and dik and not (g.rig.activity in Rig.Ayak.KAPSAM_DISI):
			_kayma(h, ga, ad, ek)
		else:
			h["son"] = {}
		_d[id] = h


static func _tur(a: String) -> int:
	return 1 if a == "walk" else (2 if a == "run" else 0)


func _kayma(h: Dictionary, ga, ad: String, ek: String) -> void:
	var g = ga.g
	var iz: Array = h.get_or_add("kutu", [])
	var sat := "t=%.3f kok=%.3f,%.3f yaw=%.0f ofs=%.0f v=%.2f an=%s kip=%d wa=%.2f w2=%.2f ey=%.2f" % [_t, g.kisi.position.x, g.kisi.position.z,
			rad_to_deg(g.kisi.rotation.y), rad_to_deg(g._don_ofs), g._v34, g._anim, ga.kip, g._wa, g._w2, Vector2(g.rig.body.position.x, g.rig.body.position.z).length()]
	for s in 2:
		var p: Array = ga.taban_dunya(s)
		var on: Array = (h["son"] as Dictionary).get(s, [])
		h["son"][s] = p
		if p.is_empty() or on.size() != p.size():
			continue
		var kk: Vector3 = ga._root
		var zy: float = (ga._pt * Vector3(kk.x, float(ga.zg[s]), kk.z)).y
		var en := INF
		for i in p.size():
			var a: Vector3 = p[i]
			var b: Vector3 = on[i]
			# Adım hedefi başka yükseklikteyse (basamak, moloz) zg havadaki ayağın altındaki yer değildir: çok alttaki sayılmaz
			if absf(a.y - zy) < 0.012 and absf(b.y - zy) < 0.012:
				en = minf(en, Vector2(a.x - b.x, a.z - b.z).length())
		var alcak := INF
		for q: Vector3 in p:
			alcak = minf(alcak, q.y - zy)
		sat += " | s%d bas=%s adim=%.2f Y=%.3f y=%.1f kay=%.1f x=%.3f,%.3f ev=%.3f,%.3f lw=%.3f ek=%.2f" % [s, "1" if ga.bas[s] else "0", ga.adim[s], alcak + zy, alcak * 100.0, en * 100.0 if en < INF else -1.0, (p[0] as Vector3).x, (p[0] as Vector3).z, (ga._pt * (ga.ev_h[s] as Vector3)).x, (ga._pt * (ga.ev_h[s] as Vector3)).z, ga.dbg_lw[s], Vector2((ga.ek[s] as Vector3).x, (ga.ek[s] as Vector3).z).length()]
		if float(ga.adim[s]) >= 0.0:
			en = INF      # duruş adımı: havadaki ayak (zg bu sırada zemini değil uçuşun tabanını tutar)
		if en < INF:
			h["kay"][s] += en * 100.0
		else:
			_basis += 1
			if float(h["kay"][s]) > KAY_EN:
				_yaz_olay("KAYMA", ad, h["kay"][s], "%.1f cm s=%d %s" % [h["kay"][s], s, ek])
				if float(h["kay"][s]) > KUTU_EN and _kutu < 12 and OS.get_environment("OLAY43") == "2":
					_kutu += 1
					for l: String in iz:
						print("KUTU43 %s %s" % [ad, l])
					iz.clear()
			h["kay"][s] = 0.0
	iz.append(sat + " | klip=%.2f md=%.1f" % [g.ap.current_animation_position, float(ga.merdiven)])
	if iz.size() > 30:
		iz.pop_front()


func _exit_tree() -> void:
	if not OS.has_environment("OLAY43"):
		return
	print("OLAY43 TOPLAM kisi_kare=%d %s" % [_ornek, str(_say)])
	var l: Array = []
	for k: String in _kisi:
		l.append([k, _kisi[k]])
	l.sort_custom(func(a, b): return float(a[1][1]) > float(b[1][1]) if str(a[0]).get_slice("|", 0) == str(b[0]).get_slice("|", 0) else str(a[0]) < str(b[0]))
	var n := {}
	for e: Array in l:
		var tur := str(e[0]).get_slice("|", 0)
		n[tur] = int(n.get(tur, 0)) + 1
		if int(n[tur]) <= 14:
			print("OLAY43 %s x%d %s" % [e[0], e[1][0], e[1][2]])
