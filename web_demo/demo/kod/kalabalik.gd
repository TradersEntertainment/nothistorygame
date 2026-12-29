class_name Kalabalik
extends Node3D
## KALABALIK: adı olmayan askerler. Tanımdaki her küme bir satır: figürler, yerleri, ne yaptıkları ve olaylara tepkisi. Aynı figürün bütün
## kümeleri (aynı seyreklikte) tek toplulukta, uzaklık basamağı başına tek çizimdir; bakışın dışındakiler hiç çizilmez.
##   {"ad", "figur": [adlar], "kok": top|dunya, "y": sabit yükseklik (yoksa zemin), "bak": [x,z] dünya, "seyrek": n karede bir,
##    yerler:  "yerler": [[x,z],…] | "sira": {"bas":[x,z],"son":[x,z],"sayi":n,"kat":2,"ara":1.4} | "dosya": "pismis/ordu_yakin.json" (is_ordu.gd döker)
##    duruş:   "dur": [klipler]      hep o duruş
##             "dongu": [[iş, en az sn, en çok sn, ağırlık], …]      sırayla değişen işler; iş bir klip adıdır ya da:
##                "ok"   okunu kurar, gerer, "hedef" kutusuna atar (figürde nisan + ates varsa)      "tas" taş atar (tas_at klibi)
##                "kay"  birkaç adım yana gider, siner
##             "yol": [[x,z],…]      bu noktalar arasında gider gelir ("yuru": klip, "dur": [durunca], "bekle": [en az, en çok sn])
##             "gez": [x az, x çok]      surun üstünde bu aralıkta gider gelir (yerinde kalan "y" ile)
##    "hedef": [[x,y,z],[x,y,z]]      atılan okun, taşın düştüğü kutu (dünya)
##    "olay":  {"ates": "irkil", "isabet": ["sevin", 0.8], "gulle": "cekil", "karsi_gulle": "sin"}}      ikinci sayı: kişilerin payı;
##             tepki bir klip adı ya da: sin · cekil · ok (yayı olan bir ok atar)
## olay(ad, yer): yer verilirse yalnız 14 m içindekiler. cekil = hedefin üstündekiler yana kaçar (gülle kimsenin üstüne düşmez), öbürleri siner;
## sin = çömelmişse daha da siner, ayaktaysa çömelir. Figürde olmayan klip atlanır.

const SIN := ["sin", "comel", "irkil"]
const SIPERDE := {"siper": true, "bakis": true, "egil": true, "comel": true}

var saha: Saha
var ok: OkAtimi
var _kume: Array = []
const KARAR := 0.1
var _an := 0.0
var _r := RandomNumberGenerator.new()


func kur(liste: Array, s: Saha, demo = null) -> void:
	saha = s
	_r.seed = 7
	if demo:
		ok = OkAtimi.new()
		ok.name = "Oklar"
		add_child(ok)
		ok.kur(s, demo.efekt)
	for d: Dictionary in liste:
		_kur(d)


func _kur(d: Dictionary) -> void:
	var yer: Array = d.get("yerler", []).duplicate()      # [x, z, yon?, figür?, duruş?]
	if d.has("dosya"):
		yer = JSON.parse_string(FileAccess.get_file_as_string("res://" + d["dosya"]))
	if d.has("sira"):
		var q: Dictionary = d["sira"]
		var a := Tanim.v2(q["bas"])
		var b := Tanim.v2(q["son"])
		var yan := (b - a).normalized().orthogonal() * float(q.get("ara", 1.4))
		var n: int = q["sayi"]
		for j in int(q.get("kat", 1)):
			for i in n:
				var p := a.lerp(b, (i + (0.5 if j % 2 else 0.0)) / float(maxi(1, n - 1))) + yan * j
				yer.append([p.x + _r.randf_range(-0.25, 0.25), p.y + _r.randf_range(-0.25, 0.25)])
	var kok := saha.top_yeri if d.get("kok", "top") == "top" else Vector3.ZERO
	var fg: Array = _var(d.get("figur", []))
	var l: Array = []
	var bk := Tanim.v2(d.get("bak", [saha.hedef.x, saha.hedef.z]))
	var sey := int(d.get("seyrek", 1))
	var tpl: Array = []      # kümenin çizildiği topluluklar (başka küme de aynısını kullanabilir)
	for i in yer.size():
		var q: Array = yer[i]
		var f: String = q[3] if q.size() > 3 and ResourceLoader.exists("res://pismis/kisi/%s.res" % q[3]) else fg[i % fg.size()]
		var tp := Figuran.topluluk(saha, f, "" if sey == 1 else "k%d" % sey, 24)
		tp.seyrek = sey
		if not tp in tpl:
			tpl.append(tp)
		var p := Vector3(kok.x + q[0], 0.0, kok.z + q[1])
		p.y = float(d["y"]) if d.has("y") else saha.zemin_y(p.x, p.z)
		var yon := float(q[2]) if q.size() > 2 and q[2] != null else atan2(bk.x - p.x, bk.y - p.z) + _r.randf_range(-0.22, 0.22)
		var dur: Array = [q[4]] if q.size() > 4 else d.get("dur", ["dur", "dur2"])
		var k = tp.ekle(p, yon, dur[_r.randi() % dur.size()])
		k.faz = _r.randf()
		k.tembel = true
		k.boy = _r.randf_range(0.95, 1.05)
		k.hiz = _r.randf_range(0.85, 1.15)
		k.renk = Color.WHITE * _r.randf_range(0.86, 1.08)
		var x := {"k": k, "dur": k.klip, "yer": p, "yon": yon, "bek": 0.0, "is": "", "git": INF, "son": 0.0, "t": _r.randf_range(0.0, 2.5), "sira": [], "an": 0.0, "uyan": 0.0, "har": d.has("yol")}
		if d.has("yol"):
			x["i"] = i % (d["yol"] as Array).size()
			x["t"] = i * 2.3
		l.append(x)
	var don: Array = []      # döngünün bu figürlerde bulunan işleri
	for q: Array in d.get("dongu", []):
		don.append(q)
	_kume.append({"d": d, "l": l, "tp": tpl, "don": don, "kok": kok, "sey": sey, "say": _r.randi() % sey, "i": 0, "uyku": 0, "har": l.duplicate() if d.has("yol") else []})


## Pişmiş dosyası olan figürler (yoksa azap)
static func _var(l: Array) -> Array:
	var o := l.filter(func(f: String) -> bool: return ResourceLoader.exists("res://pismis/kisi/%s.res" % f))
	return o if not o.is_empty() else ["azap"]


func olay(ad: String, yer := Vector3.INF) -> void:
	for q: Dictionary in _kume:
		var v: Variant = q["d"].get("olay", {}).get(ad, "")
		var a: String = v[0] if v is Array else v
		var pay := float(v[1]) if v is Array else 1.0
		if a == "":
			continue
		for x: Dictionary in q["l"]:
			if yer != Vector3.INF and (x["yer"] as Vector3).distance_to(yer) > 14.0 or _r.randf() > pay:
				continue
			x["uyan"] = 0.0
			x["an"] = _an
			q["uyku"] = 0
			if a == "cekil":
				var u: float = x["yer"].x - saha.hedef.x
				var r := float(q["d"].get("cekil_r", 9.0))
				if absf(u) < r:
					x["git"] = saha.hedef.x + (signf(u) if u != 0.0 else 1.0) * (r + absf(u) * 0.3)
					x["bek"] = _r.randf_range(0.0, 0.35)
					x["sira"] = []
				elif absf(u) < r * 2.4:
					x["is"] = "sin"
					x["bek"] = _r.randf_range(0.1, 0.7)
			else:
				x["is"] = a
				x["bek"] = _r.randf_range(0.0, 0.9 if a == "sevin" else 0.35)


## Kümeyi gizle / göster (gece koşusunda batarya arkada kalır). ad: "" hepsi
func gizle(ad: String, evet: bool) -> void:
	for q: Dictionary in _kume:
		if ad == "" or q["d"].get("ad", "") == ad:
			for x: Dictionary in q["l"]:
				x["k"].gorunur = not evet


## Kim ne yapıyor: {küme: {klip: kişi sayısı}} (sınama dökümü)
func ozet() -> Dictionary:
	var o := {}
	for q: Dictionary in _kume:
		var s := {}
		for x: Dictionary in q["l"]:
			s[x["k"].klip] = int(s.get(x["k"].klip, 0)) + 1
		o[q["d"].get("ad", "")] = s
	return o


## Duran kişi işi bitene ya da olay gelene kadar uyur ("uyan" saati); sırayla, KARAR saniyede bir yoklanır (250 kişiye her karede bakmak
## yarım ms tutuyordu). Yer değiştirenler her karede
func _process(dt: float) -> void:
	_an += dt
	for q: Dictionary in _kume:
		var l: Array = q["l"]
		var n := l.size()
		if q["uyku"] >= n:      # hepsi olay bekliyor (arkadaki ordu)
			continue
		for j in mini(n, ceili(n * dt / KARAR)):
			var x: Dictionary = l[q["i"]]
			q["i"] = (q["i"] + 1) % n
			if x["uyan"] == INF:
				q["uyku"] += 1
				continue
			q["uyku"] = 0
			if x["uyan"] <= _an and not x["har"]:
				_bak(q, x)
				if x["git"] != INF:
					x["har"] = true
					q["har"].append(x)
		q["say"] += 1
		if q["har"].is_empty() or q["say"] % q["sey"] != 0:
			continue
		for x: Dictionary in q["har"].duplicate():
			_bak(q, x)
			if x["git"] == INF and not q["d"].has("yol"):
				x["har"] = false
				q["har"].erase(x)


func _bak(q: Dictionary, x: Dictionary) -> void:
	var t: float = _an - x["an"]
	x["an"] = _an
	_adam(q, x, t)
	if x["bek"] > 0.0:
		x["uyan"] = _an + x["bek"]
	elif x["is"] != "" or x["git"] != INF or q["d"].has("gez"):
		x["uyan"] = 0.0
	elif x["son"] > 0.0:
		x["uyan"] = _an + x["son"]
	elif not x["sira"].is_empty() or not q["don"].is_empty():
		x["uyan"] = _an + x["t"]
	else:
		x["uyan"] = 0.0 if x.get("don", false) else INF


func _adam(q: Dictionary, x: Dictionary, dt: float) -> void:
	if x["bek"] > 0.0:
		x["bek"] -= dt
		return
	var k = x["k"]
	if x["git"] != INF:
		var f: float = x["git"] - x["yer"].x
		if absf(f) < 0.1:
			x["git"] = INF
			x["t"] = 0.0
			k.yon = x["yon"]
			k.oyna(_klip(k, ["siper", "comel", "dur"]), 0.2)
			x["son"] = _r.randf_range(1.5, 3.0)
		else:
			var h := 3.6 if absf(f) > 2.5 else 1.5
			k.oyna("kos" if h > 2.0 else "yuru", 0.12)
			k.yon = rotate_toward(k.yon, PI * 0.5 * signf(f), dt * 9.0)
			x["yer"].x += clampf(f, -h * dt, h * dt)
			k.yer = x["yer"]
	elif x["is"] != "":
		var a: String = x["is"]
		x["is"] = ""
		x["sira"] = []
		if a == "ok":
			if k.f.klip.has("nisan") and k.f.klip.has("ates"):
				_okcu(x, _r.randf_range(0.5, 1.1), false)
			return
		if a == "sin":
			a = "sin_siper" if SIPERDE.has(k.klip) and k.f.klip.has("sin_siper") else _klip(k, SIN)
		if not k.f.klip.has(a):
			return
		k.oyna(a, 0.15, _r.randf_range(0.9, 1.12), true)
		x["son"] = _r.randf_range(3.4, 5.6) if k.f.klip[a][2] else float(k.f.klip[a][3]) * 0.96
		x["don"] = true
	elif x["son"] > 0.0:
		x["son"] -= dt
		if x["son"] <= 0.0:
			x["t"] = 0.0
	elif q["d"].has("yol"):
		_yolda(q, x, dt)
	elif q["d"].has("gez") and x["sira"].is_empty() and x["t"] <= 0.0 and _r.randf() < 0.5:
		var g: Array = q["d"]["gez"]
		x["git"] = clampf(x["yer"].x + _r.randf_range(-9.0, 9.0), g[0], g[1])
	elif not x["sira"].is_empty():
		x["t"] -= dt
		if x["t"] <= 0.0:
			var a: Array = x["sira"].pop_front()
			k.oyna(a[0], a[2], a[3], true)
			x["t"] = a[1]
			if a.size() > 4:
				_at(q, x, a[4], a[5])
	elif not q["don"].is_empty():
		x["t"] -= dt
		if x["t"] <= 0.0:
			_sec(q, x)
	elif x.get("don", false):
		x["don"] = false
		k.oyna(x["dur"], 0.4)


## Döngüden yeni iş
func _sec(q: Dictionary, x: Dictionary) -> void:
	var k = x["k"]
	var top := 0.0
	var l: Array = []
	for a: Array in q["don"]:
		var kl: Dictionary = k.f.klip
		if a[0] == "ok" and not (kl.has("nisan") and kl.has("ates")) or a[0] == "tas" and not kl.has("tas_at") or not a[0] in ["ok", "tas", "kay"] and not kl.has(a[0]):
			continue
		l.append(a)
		top += float(a[3])
	if l.is_empty():
		k.oyna(x["dur"], 0.4)
		x["t"] = 5.0
		return
	var u := _r.randf() * top
	var sec: Array = l[0]
	for a: Array in l:
		u -= float(a[3])
		if u <= 0.0:
			sec = a
			break
	var sn := _r.randf_range(sec[1], sec[2])
	match sec[0]:
		"ok":
			_okcu(x, sn, true)
		"tas":
			var v: Array = k.f.klip["tas_at"]
			k.oyna("tas_at", 0.2, 1.0, true)
			x["t"] = float(v[3])
			_at(q, x, "tas", float(v[3]) * 0.6)
		"kay":
			x["git"] = x["yer"].x + _r.randf_range(-1.0, 1.0)
			var e: float = x.get("ev", x["yer"].x)
			x["ev"] = e
			x["git"] = clampf(x["git"], e - 1.1, e + 1.1)
		_:
			k.oyna(sec[0], 0.35, _r.randf_range(0.85, 1.15))
			x["t"] = sn


## Yay: kur (kur = true), ger, bırak
func _okcu(x: Dictionary, sn: float, kur: bool) -> void:
	var kl: Dictionary = x["k"].f.klip
	var h := _r.randf_range(0.9, 1.1)
	x["sira"] = []
	if kur and kl.has("doldur"):
		x["sira"].append(["doldur", float(kl["doldur"][3]) / h * 0.95, 0.3, h])
	x["sira"].append(["nisan", sn, 0.3, 1.0])
	x["sira"].append(["ates", float(kl["ates"][3]), 0.06, 1.0, "ok", float(kl["ates"][3]) * 0.12])
	x["t"] = 0.0
	x["don"] = true


func _at(q: Dictionary, x: Dictionary, tur: String, bek: float) -> void:
	if ok == null or not q["d"].has("hedef"):
		return
	var h: Array = q["d"]["hedef"]
	var a := Tanim.v3(h[0])
	var b := Tanim.v3(h[1])
	var p := Vector3(lerpf(a.x, b.x, _r.randf()), lerpf(a.y, b.y, _r.randf()), lerpf(a.z, b.z, _r.randf()))
	var k = x["k"]
	var on := Vector3(sin(k.yon), 0.0, cos(k.yon))
	ok.at(k.yer + Vector3(0, 1.55, 0) + on * 0.45, p, {"tur": tur, "bek": bek})


## Yol boyunca gidip gelen (su taşıyan)
func _yolda(q: Dictionary, x: Dictionary, dt: float) -> void:
	var k = x["k"]
	x["t"] -= dt
	if x["t"] > 0.0:
		return
	var l: Array = q["d"]["yol"]
	var n := Vector3(q["kok"].x + l[x["i"]][0], 0.0, q["kok"].z + l[x["i"]][1])
	var f: Vector3 = n - x["yer"]
	f.y = 0.0
	var kl := _klip(k, [q["d"].get("yuru", "yuru"), "yuru"])
	if f.length() < 0.15:
		x["i"] = (x["i"] + 1) % l.size()
		var b: Array = q["d"].get("bekle", [2.0, 4.0])
		x["t"] = _r.randf_range(b[0], b[1])
		var dr: Array = q["d"].get("dur", ["dur"])
		k.oyna(_klip(k, [dr[_r.randi() % dr.size()], "dur"]), 0.3)
		return
	var h := maxf(0.9, k.klip_hizi(kl) if k.klip_hizi(kl) > 0.2 else 1.3)
	k.oyna(kl, 0.25)
	k.hiz = 1.0
	for g: Vector3 in [Figuran.goz]:      # oyuncunun içinden geçmez: bekler
		if Vector2(g.x - x["yer"].x, g.z - x["yer"].z).length() < 1.0 and f.dot(g - x["yer"]) > 0.0:
			k.oyna(_klip(k, [q["d"].get("dur", ["dur"])[0], "dur"]), 0.2)
			return
	k.yon = rotate_toward(k.yon, atan2(f.x, f.z), dt * 5.0)
	x["yer"] += f.normalized() * minf(f.length(), h * dt)
	x["yer"].y = saha.zemin_y(x["yer"].x, x["yer"].z) if not q["d"].has("y") else float(q["d"]["y"])
	k.yer = x["yer"]


static func _klip(k, adlar: Array) -> String:
	for a: String in adlar:
		if k.f.klip.has(a):
			return a
	return "dur"
