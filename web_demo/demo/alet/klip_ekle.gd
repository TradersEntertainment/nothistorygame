extends SceneTree
## Pişmiş kişiye, var olan bir klibin duruşundan yeni klip türetir (oyunu açmadan, yeniden pişirmeden). Sırayla: gövde kalçadan eğilir, baş döner,
## kollar eklemden döndürülür (omuz → dirsek → bilek istenen yöne düzelir). Kemik numaraları: alet/kemik_bak.gd. Aynı ad varsa üstüne yazılır.
##   godot --headless --path <demo> -s alet/klip_ekle.gd -- azap_b uzat
## TARIF: kişi → ad → {"kaynak": klip, "faz": [ilk, son], "sure": sn, "n": satır, "dongu": sürekli mi,
##   "egil": {"eklem", "aci": derece ya da [ilk, son], "tam": ilk kemik no (ve üstü tam döner), "yari": [yarı dönenler]},
##   "bas": {"eklem", "don": Vector3 derece, "kemik": [...]},
##   "kollar": [{"omuz", "dirsek", "bilek": eklemlerin kaynaktaki yeri, "kol": [üst kol, dirsek, ön kol kemikleri], "yarim": [omuz kemikleri],
##     "ust", "on": üst ve ön kolun yeni yönü, "vurus": klip boyunca kaç kez vurur, "geri": vurmadan önce ön kol kaç derece kalkar}]}
const URBAN_SAG := {"omuz": Vector3(-0.21, 1.37, -0.02), "dirsek": Vector3(-0.34, 1.09, -0.04), "bilek": Vector3(-0.27, 0.95, 0.17), "yarim": [29],
	"kol": [[30, 31], [72], [32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49]]}
const URBAN_SOL := {"omuz": Vector3(0.21, 1.37, -0.02), "dirsek": Vector3(0.34, 1.12, -0.02), "bilek": Vector3(0.37, 0.92, 0.04), "yarim": [23],
	"kol": [[27, 28], [71], [24, 25, 26, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64]]}
const BAS := [22, 65, 66, 67, 68, 69, 70, 73, 74, 75, 76, 77, 78]
const TARIF := {
	"azap_b": {
		"uzat": {"kaynak": "comel", "faz": [0.30, 0.42], "sure": 1.4, "n": 8, "dongu": true,
			"kollar": [{"omuz": Vector3(0.13, 1.05, 0.15), "dirsek": Vector3(0.155, 0.87, 0.32), "bilek": Vector3(0.20, 0.94, 0.50),
				"kol": [[23, 24], [25, 29], [26, 27]], "ust": Vector3(0.10, -0.10, 1.0), "on": Vector3(0.02, -0.02, 1.0)}]},
	},
	"urban": {
		"tikla": {"kaynak": "dur", "faz": [0.0, 0.3], "sure": 1.41, "n": 25, "dongu": false,      # bandın üstüne üç kez vurur
			"egil": {"eklem": Vector3(0, 0.90, 0), "aci": 17.0, "tam": 18, "yari": [0, 1, 7, 9, 10, 17]},
			"kollar": [URBAN_SAG, {"ust": Vector3(-0.10, -0.42, 1.0), "on": Vector3(0.22, 0.30, 1.0), "vurus": 3, "geri": 34.0}]},
		"kulak": {"kaynak": "dur", "faz": [0.0, 1.0], "sure": 5.0, "n": 14, "dongu": true,      # kulağını tunca verir, avcu üstünde
			"egil": {"eklem": Vector3(0, 0.90, 0), "aci": 40.0, "tam": 18, "yari": [0, 1, 7, 9, 10, 17]},
			"bas": {"eklem": Vector3(0, 1.45, 0.0), "don": Vector3(-20, 58, 0), "kemik": BAS},
			"kollar": [URBAN_SAG, {"ust": Vector3(-0.35, 0.15, 1.0), "on": Vector3(0.10, 0.55, 1.0)},
				URBAN_SOL, {"ust": Vector3(0.18, -0.92, 0.12), "on": Vector3(-0.10, -0.66, 0.74)}]},
	},
}

func _init() -> void:
	var ar := OS.get_cmdline_user_args()
	var y := "res://pismis/kisi/%s.res" % ar[0]
	var r: Resource = load(y)
	var d: Dictionary = r.get_meta("figur")
	var t: Dictionary = TARIF[ar[0]][ar[1]]
	var im: Image = (d["kemik"] as ImageTexture).get_image()
	var q: Array = d["klip"][t["kaynak"]]
	var n: int = t["n"]
	var bas := im.get_height()
	if d["klip"].has(ar[1]) and int(d["klip"][ar[1]][1]) == n and int(d["klip"][ar[1]][0]) != int(q[0]):
		bas = int(d["klip"][ar[1]][0])
	var yeni := Image.create(im.get_width(), maxi(im.get_height(), bas + n), false, im.get_format())
	yeni.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	var kollar: Array = []      # sabit eklem yerleri ayrı yazılmışsa birleştirilir
	for k: Dictionary in t["kollar"]:
		if k.has("omuz"):
			kollar.append(k.duplicate())
		else:
			(kollar[-1] as Dictionary).merge(k, true)
	for i in n:
		var w := i / float(n - 1)
		var u: float = 0.5 - 0.5 * cos(w * TAU) if t["dongu"] and float(t["faz"][1]) < 1.0 else w      # gider gelir: döngü eksiz
		var s := float(q[0]) + lerpf(t["faz"][0], t["faz"][1], u) * (int(q[1]) - 1)
		var a := int(s)
		var b := mini(a + 1, int(q[0]) + int(q[1]) - 1)
		for x in im.get_width():
			yeni.set_pixel(x, bas + i, im.get_pixel(x, a).lerp(im.get_pixel(x, b), s - a))
		var govde := Transform3D.IDENTITY
		if t.has("egil"):
			var e: Dictionary = t["egil"]
			govde = _cevre(Basis(Vector3.RIGHT, deg_to_rad(e["aci"])), e["eklem"])
			for k in range(int(e["tam"]), im.get_width() / 3):
				_yaz(yeni, k, bas + i, govde * _oku(yeni, k, bas + i))
			var yr := _cevre(Basis(Vector3.RIGHT, deg_to_rad(float(e["aci"]) * 0.5)), e["eklem"])
			for k: int in e["yari"]:
				_yaz(yeni, k, bas + i, yr * _oku(yeni, k, bas + i))
		if t.has("bas"):
			var h: Dictionary = t["bas"]
			var dn: Vector3 = h["don"]
			var hx := _cevre(govde.basis * Basis.from_euler(dn * (PI / 180.0)) * govde.basis.inverse(), govde * (h["eklem"] as Vector3))
			for k: int in h["kemik"]:
				if k < im.get_width() / 3:
					_yaz(yeni, k, bas + i, hx * _oku(yeni, k, bas + i))
		for k: Dictionary in kollar:
			_kol(yeni, bas + i, k, govde, w)
	var tx := ImageTexture.create_from_image(yeni)
	d["kemik"] = tx
	if not d["klip_no"].has(ar[1]):
		d["klip_no"][ar[1]] = d["klip_no"].size()
	d["klip"][ar[1]] = [bas, n, t["dongu"], t["sure"], 0.0, q[5]]
	var mz: ShaderMaterial = d["malz"]
	mz.set_shader_parameter("b_kemik", tx)
	mz.set_shader_parameter("b_boy", float(yeni.get_height()))
	var tb: PackedVector4Array = mz.get_shader_parameter("b_klip")
	tb[int(d["klip_no"][ar[1]])] = Vector4(bas, n, 1.0 if t["dongu"] else 0.0, 0.0)
	mz.set_shader_parameter("b_klip", tb)
	r.set_meta("figur", d)
	print("KLIP EKLE %s %s satir=%d..%d no=%d kayit=%d" % [ar[0], ar[1], bas, bas + n - 1, d["klip_no"][ar[1]], ResourceSaver.save(r, y, ResourceSaver.FLAG_COMPRESS)])
	quit()


## Bir kol: eklemler gövdeyle birlikte gitmiştir; üst kol ve ön kol istenen yöne döner. w: klibin payı (vuruşlar için)
func _kol(im: Image, sr: int, k: Dictionary, govde: Transform3D, w: float) -> void:
	var om: Vector3 = govde * (k["omuz"] as Vector3)
	var di: Vector3 = govde * (k["dirsek"] as Vector3)
	var bi: Vector3 = govde * (k["bilek"] as Vector3)
	var ust: Vector3 = (k["ust"] as Vector3).normalized()
	var on: Vector3 = (k["on"] as Vector3).normalized()
	if k.has("vurus"):      # kalkar, iner: 0.72'de değer, az durur
		var f := fposmod(w * int(k["vurus"]), 1.0) if w < 1.0 else 1.0
		var c := smoothstep(0.0, 0.45, f) * (1.0 - smoothstep(0.52, 0.72, f))
		on = on.rotated(Vector3.RIGHT, -deg_to_rad(float(k["geri"])) * c)
		ust = ust.rotated(Vector3.RIGHT, deg_to_rad(float(k["geri"])) * 0.25 * c)
	var x1 := _cevre(Basis(Quaternion((di - om).normalized(), ust)), om)
	var di2 := x1 * di
	var r2 := Basis(Quaternion((bi - di).normalized(), on))
	var x2 := Transform3D(r2, di2 - r2 * di)
	for m: int in k.get("yarim", []):
		_yaz(im, m, sr, Transform3D.IDENTITY.interpolate_with(x1, 0.5) * _oku(im, m, sr))
	for g in 3:
		for m: int in k["kol"][g]:
			var e := x1 if g == 0 else x2 if g == 2 else x1.interpolate_with(x2, 0.5)
			_yaz(im, m, sr, e * _oku(im, m, sr))


static func _cevre(b: Basis, p: Vector3) -> Transform3D:
	return Transform3D(b, p - b * p)


static func _oku(im: Image, k: int, r: int) -> Transform3D:
	var a := im.get_pixel(k * 3, r)
	var b := im.get_pixel(k * 3 + 1, r)
	var c := im.get_pixel(k * 3 + 2, r)
	return Transform3D(Basis(Vector3(a.r, b.r, c.r), Vector3(a.g, b.g, c.g), Vector3(a.b, b.b, c.b)), Vector3(a.a, b.a, c.a))


static func _yaz(im: Image, k: int, r: int, m: Transform3D) -> void:
	for j in 3:
		im.set_pixel(k * 3 + j, r, Color(m.basis.x[j], m.basis.y[j], m.basis.z[j], m.origin[j]))
