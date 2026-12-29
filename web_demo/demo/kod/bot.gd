class_name Bot
extends Node
## BOT (?bot=1): demoyu kendi kendine oynar. Oyuncunun girdisini (Girdi) yazar, adımların "istek" sözlüğünü okur; ayrı bir yol yoktur.
## Seçenekler: ?sec=bant|birak · ?yag=1 (halkadan kayarak dökmeyi bitirir) · ?iska=1 (her adımda ilk atışı bilerek kısa düşürür; 11.5: surların üstünden aşırır) · ?atla=60 (koşuda o z'den sonra Boşluğu basılı tutar) · ?dur=1 (hiçbir şey yapmaz)

var d: Demo
var _bek := 0.0
var _iska := {}
var _dol := 0.0
var _yol := Vector3.ZERO
var _yol_t := 0.0


func kur(p: Demo) -> void:
	d = p
	d.girdi.bot = true
	process_priority = -200      # Demo.kare_oldu'dan önce


func _process(dt: float) -> void:
	var g := d.girdi
	g.yon = Vector2.ZERO
	g.bakis = Vector2.ZERO
	g.ver("kullan", false)
	g.ver("sec1", false)
	g.ver("sec2", false)
	if d.kopru.param("atla") != "" and d.akis.simdi == "kosu":
		g.ver("gec", d.oyuncu.yer.z < float(d.kopru.param("atla")))
	var i := d.istek
	_bek -= dt
	if i.is_empty() or d.kopru.param("dur") == "1":
		return
	if i.has("nisan"):
		_nisan(i, dt)
	elif i.has("ritim"):
		g.ver("kullan", i["ritim"] and _bek <= 0.0)
		if i["ritim"] and _bek <= 0.0:
			_bek = 0.3
	elif i.has("sec"):
		_dol += dt
		if _dol > 1.4:
			_dol = 0.0
			g.ver("sec2" if d.kopru.param("sec", "bant") == String(i["sec"][1]) else "sec1", true)
	elif i.get("vur", false):      # tekrar tekrar basılacak iş (tepedeki kalkan)
		_dol += dt
		if _dol > 0.42:
			_dol = 0.0
			g.ver("kullan", true)
	elif i.has("kac") and (d.oyuncu.yer - i["kac"]).length() < float(i["kac_r"]) + (0.5 if d.kopru.param("yag") == "1" else 4.0):
		var k: Vector3 = d.oyuncu.yer - i["kac"]
		k.y = 0
		var on := Vector3(0, 0, 1) if d.kopru.param("yag") == "1" else Vector3(0.75, 0, 1).normalized()
		_git(on, true)
		if d.kopru.param("yag") == "1":
			_bak(i["bak"], dt)
			g.ver("kullan", bool(i.get("basili", false)))
	elif i.has("git"):
		var f: Vector3 = i["git"] - d.oyuncu.yer
		f.y = 0
		if f.length() > float(i.get("yakin", 1.5)):
			_yol_t -= dt
			if _yol_t <= 0.0:
				_yol_t = 0.3
				_yol = i["git"] if i.get("duz", false) else Yol.bul(d.oyuncu.yer, i["git"])[0]
			var h := _yol - d.oyuncu.yer
			h.y = 0
			_git(h.normalized() if h.length() > 0.05 else f.normalized(), true)
			_bak(i["git"] + Vector3(0, 1.2, 0), dt)
		else:
			if i.has("bak"):
				_bak(i["bak"], dt)
			if i.get("yap", false) and _bek <= 0.0:
				_bek = 0.6
				g.ver("kullan", true)
		if i.get("basili", false) and f.length() < 5.0:
			g.ver("kullan", true)
	elif i.get("basili", false):
		g.ver("kullan", true)


func _nisan(i: Dictionary, dt: float) -> void:
	var h: Vector2 = i["nisan"]
	if d.kopru.param("iska") != "" and not _iska.has(d.akis.simdi):      # iska=1: kısa düşer · iska=<derece>: o açıyla (11.5: surların üstünden)
		h.y = -1.0 if d.kopru.param("iska") == "1" else float(d.kopru.param("iska"))
	var f: Vector2 = h - (i["simdi"] as Vector2)
	var k: Dictionary = d.tanim["top"]
	var hz := 5.0 * dt
	# "simdi" bir kare eskidir: farkın tamamını birden kapatmak düşük kare hızında sonsuz salınım yapar
	var g := (f * 0.35).clampf(-hz, hz)
	d.girdi.bakis = Vector2(-g.x / float(k["fare_yon"]), -g.y / float(k["fare_aci"]))
	if f.length() < 0.06:
		_dol += dt
		if _dol > 1.1:
			_dol = 0.0
			_iska[d.akis.simdi] = true
			d.girdi.ver("kullan", true)
	else:
		_dol = 0.0


func _git(v: Vector3, kos: bool) -> void:
	var y := Basis(Vector3.UP, d.oyuncu.bas_yon).inverse() * v
	d.girdi.yon = Vector2(y.x, -y.z)
	d.girdi.ver("kos", kos)


func _bak(p: Vector3, dt: float) -> void:
	var f := p - d.oyuncu.goz()
	var y := atan2(-f.x, -f.z)
	var e := atan2(f.y, Vector2(f.x, f.z).length())
	var k := deg_to_rad(float(d.tanim["oyuncu"]["fare"]))
	d.girdi.bakis = Vector2(-angle_difference(d.oyuncu.bas_yon, y), -(e - d.oyuncu.bas_egim)) / k * minf(1.0, dt * 6.0)
