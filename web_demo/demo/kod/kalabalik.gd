class_name Kalabalik
extends Node3D
## KALABALIK: adı olmayan askerler. Tanımdaki her küme bir satır: figürler, yerleri, duruşu ve olaylara tepkisi. Bir küme en çok
## figür × uzaklık basamağı kadar çizimdir; uzak küme üç karede bir yazılır.
##   {"ad", "figur": [adlar], "kok": top|dunya, "yerler": [[x,z],…] | "sira": {"bas":[x,z],"son":[x,z],"sayi":n,"kat":2,"ara":1.4},
##    "y": sabit yükseklik (yoksa zemin), "bak": [x,z] dünya, "dur": [klipler], "olay": {"ates": "irkil", "isabet": "sevin", "gulle": "cekil"},
##    "seyrek": 3}
## olay("ates" | "gulle" | "isabet" | "iska"): cekil = hedefin üstündekiler yana kaçar (gülle kimsenin üstüne düşmez)

var saha: Saha
var _kume: Array = []
var _r := RandomNumberGenerator.new()


func kur(liste: Array, s: Saha) -> void:
	saha = s
	_r.seed = 7
	for d: Dictionary in liste:
		_kur(d)


func _kur(d: Dictionary) -> void:
	var yer: Array = d.get("yerler", []).duplicate()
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
	var fg: Array = d["figur"]
	var l: Array = []
	var bk := Tanim.v2(d.get("bak", [saha.hedef.x, saha.hedef.z]))
	for i in yer.size():
		var f: String = fg[i % fg.size()]
		var tp := Figuran.topluluk(saha, f, d["ad"], int(ceil(yer.size() / float(fg.size()))) + 1)
		tp.seyrek = int(d.get("seyrek", 1))
		var p := Vector3(kok.x + yer[i][0], 0.0, kok.z + yer[i][1])
		p.y = float(d["y"]) if d.has("y") else saha.zemin_y(p.x, p.z)
		var yon := atan2(bk.x - p.x, bk.y - p.z) + _r.randf_range(-0.22, 0.22)
		var dur: Array = d.get("dur", ["dur", "dur2"])
		var k = tp.ekle(p, yon, dur[_r.randi() % dur.size()])
		k.faz = _r.randf()
		k.boy = _r.randf_range(0.96, 1.05)
		k.hiz = _r.randf_range(0.85, 1.15)
		k.renk = Color.WHITE * _r.randf_range(0.86, 1.08)
		l.append({"k": k, "dur": k.klip, "yer": p, "yon": yon, "bek": 0.0, "is": "", "git": INF})
	_kume.append({"d": d, "l": l})


func olay(ad: String) -> void:
	for q: Dictionary in _kume:
		var a: String = q["d"].get("olay", {}).get(ad, "")
		if a == "":
			continue
		for x: Dictionary in q["l"]:
			if a == "cekil":
				var u: float = x["yer"].x - saha.hedef.x
				if absf(u) < float(q["d"].get("cekil_r", 9.0)):
					x["git"] = saha.hedef.x + (signf(u) if u != 0.0 else 1.0) * (float(q["d"].get("cekil_r", 9.0)) + absf(u) * 0.3)
					x["bek"] = _r.randf_range(0.0, 0.35)
			else:
				x["is"] = a
				x["bek"] = _r.randf_range(0.0, 0.6)


func _process(dt: float) -> void:
	for q: Dictionary in _kume:
		for x: Dictionary in q["l"]:
			if x["bek"] > 0.0:
				x["bek"] -= dt
				continue
			var k = x["k"]
			if x["git"] != INF:
				var f: float = x["git"] - x["yer"].x
				if absf(f) < 0.1:
					x["git"] = INF
					k.yon = x["yon"]
					k.oyna("comel" if k.f.klip.has("comel") else "dur", 0.2)
				else:
					k.oyna("kos", 0.12)
					k.yon = PI * 0.5 * signf(f)
					x["yer"].x += clampf(f, -3.6 * dt, 3.6 * dt)
					k.yer = x["yer"]
			elif x["is"] != "":
				k.oyna(x["is"], 0.2)
				x["is"] = ""
				x["son"] = _r.randf_range(3.2, 5.2) if k.f.klip[k.klip][2] else float(k.f.klip[k.klip][3])
			elif x.get("son", 0.0) > 0.0:
				x["son"] -= dt
				if x["son"] <= 0.0:
					k.oyna(x["dur"], 0.4)
