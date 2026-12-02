class_name IstEvEgme
extends RefCounted
## G29b: ev3 modelinin çarpışmaya oturtulması (düzlem tabanlı parçalı doğrusal eğme; docs/_ajan/gorev/G29b_ev.md).
##
## Çarpışma (IstEvler.shapes) DEĞİŞMEZ; model ona uyar. Tablo (EGME_TABLO) başsız araçla üretilir
## (tests/_ev29b/egme.tscn; ölçüm sondanın tanımıyla): anahtar "ad!sınıf" (DÜZELTME 6: model × sınıf), değer denetim
## noktaları. Çalışma zamanı yalnız tabloyu okur ve GModel.pismis_ag çıktısının köşelerine uygular (DÜZELTME 1).
##
## Eğme (model yereli → ev yereli), sıra (DÜZELTME 5):
##   0) ezme (DÜZELTME 8): zemin kat cephesinin 0,25 m'den (ek x aralığında 0,05 m'den) çok önüne taşan köşeler (tente,
##      sundurma, tezgâh ve direkleri; kat çizgisinin 0,2 m altına dek, ek aralığında kat çizgisine dek) cephenin 0,06 m
##      ARKASINA (duvar örter; +0,03'te ezilmiş bez/direk cephede lacivert şerit olarak görünüyordu: kare kanıtı); saçak altında yan duvarın 0,15 m'den çok dışına taşanlar (modelin
##      kendi dış merdiveni) yan+0,03'e çekilir. Yerine prosedürel ek ağı ayrı MultiMesh'le gelir (IstEvModel.ek_ag).
##   1) y: [0, kat çizgisi, saçak, sırt/dam] parçalı doğrusal; son noktanın üstü ötelenir.
##   2) z: y bandına göre (zemin kat / üst kat; sınırda 0,2 m harmanlama) [arka, cephe] parçalı doğrusal; cephe
##      düzleminin önündeki her şey (payanda, çıkma altı, saçak çıkıntısı) ölçeklenmez, cepheyle ötelenir. Çatı üst kat
##      bandını izler.
##   3) x: [sol, sağ] yan duvarlar; dışı ötelenir.
## Normaller köşe başına yerel Jacobi'nin ters-devriğiyle (köşegen) döner.

const EGME_TABLO := "res://scripts/world/ist/ev29b_egme.json"
const HARMAN := 0.2

static var _t := {}
static var _ok := false


static func tablo() -> Dictionary:
	if not _ok:
		_ok = true
		var f := FileAccess.open(EGME_TABLO, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary and (d as Dictionary).get("egme") is Dictionary:
				_t = d["egme"]
	return _t


## "ad!sınıf" → kayıt ({} yoksa)
static func kayit(anahtar: String) -> Dictionary:
	return tablo().get(anahtar, {})


## Tablo dışından (araç) kayıt yüklemek için
static func kur(t: Dictionary) -> void:
	_t = t
	_ok = true


## Parçalı doğrusal (artan denetim noktaları ms → ts); aralık dışı ötelenir (eğim 1)
static func pl(x: float, ms: Array, ts: Array) -> float:
	var n := ms.size()
	if n == 0:
		return x
	if x <= float(ms[0]):
		return x - float(ms[0]) + float(ts[0])
	for i in range(1, n):
		var a := float(ms[i - 1])
		var b := float(ms[i])
		if x <= b:
			var k := (x - a) / maxf(b - a, 1e-6)
			return lerpf(float(ts[i - 1]), float(ts[i]), k)
	return x - float(ms[n - 1]) + float(ts[n - 1])


static func dpl(x: float, ms: Array, ts: Array) -> float:
	var n := ms.size()
	if n < 2 or x <= float(ms[0]) or x >= float(ms[n - 1]):
		return 1.0
	for i in range(1, n):
		if x <= float(ms[i]):
			return (float(ts[i]) - float(ts[i - 1])) / maxf(float(ms[i]) - float(ms[i - 1]), 1e-6)
	return 1.0


## Ezme (0): model yerelinde; döner [nokta, ezildi_mi (0 yok, 1 cephe, 2 yan)]
static func ez(p: Vector3, e: Dictionary) -> Array:
	var ez_: Dictionary = e.get("ez", {})
	if ez_.is_empty():
		return [p, 0]
	var on := float(ez_.get("on", 99.0))
	var ony := float(ez_.get("ony", -1.0))
	# ek x aralıklarında (tente/sundurma üstü) ezme kat çizgisine dek: modelin payandası ek üstündeki duruş yerine girmesin
	var esik := 0.25
	for b in ez_.get("bolge", []):
		if p.x >= float(b[0]) and p.x <= float(b[1]):
			ony = maxf(ony, float(b[2]))
			esik = 0.05
	# (direk ayakları da: yalnız üstü ezilen direk cepheye eğik çubuk olurdu)
	if p.y < ony and p.z > on + esik:
		return [Vector3(p.x, p.y, on - 0.06), 1]
	var yy := float(ez_.get("yany", -1.0))
	if p.y < yy:
		var sag := float(ez_.get("sag", 99.0))
		var sol := float(ez_.get("sol", -99.0))
		if p.x > sag + 0.15:
			return [Vector3(sag + 0.03, p.y, p.z), 2]
		if p.x < sol - 0.15:
			return [Vector3(sol - 0.03, p.y, p.z), 2]
	return [p, 0]


static func _w(y: float, e: Dictionary) -> float:
	var g := float(e.get("gfm", -1.0))
	if g < 0.0:
		return 0.0
	return smoothstep(g - HARMAN * 0.5, g + HARMAN * 0.5, y)


static func nokta(p: Vector3, e: Dictionary) -> Vector3:
	var q: Vector3 = ez(p, e)[0]
	return _harita(q, e)


static func _harita(q: Vector3, e: Dictionary) -> Vector3:
	var X: Array = e["x"]
	var Y: Array = e["y"]
	var Z0: Array = e["z0"]
	var Z1: Array = e.get("z1", Z0)
	var w := _w(q.y, e)
	var z := lerpf(pl(q.z, Z0[0], Z0[1]), pl(q.z, Z1[0], Z1[1]), w)
	return Vector3(pl(q.x, X[0], X[1]), pl(q.y, Y[0], Y[1]), z)


static func _jac(q: Vector3, e: Dictionary) -> Vector3:
	var X: Array = e["x"]
	var Y: Array = e["y"]
	var Z0: Array = e["z0"]
	var Z1: Array = e.get("z1", Z0)
	var w := _w(q.y, e)
	return Vector3(dpl(q.x, X[0], X[1]), dpl(q.y, Y[0], Y[1]), lerpf(dpl(q.z, Z0[0], Z0[1]), dpl(q.z, Z1[0], Z1[1]), w))


## Üçgen listesi (get_faces) eğilir (araç ve ışın sorguları)
static func yuzler(f: PackedVector3Array, e: Dictionary) -> PackedVector3Array:
	if e.is_empty():
		return f
	var out := PackedVector3Array()
	out.resize(f.size())
	for i in f.size():
		out[i] = nokta(f[i], e)
	return out


## Disk önbelleği (DÜZELTME 7; kalıp evler.gd _ob_*): eğilmiş + LOD'lu ağ user://ist_onbellek/ev3e/ altında, malzemesiz;
## okurken malzemeler kaynak ağdan (aynı yüzey sırası). İmza: bu dosya, tablo, GModel ve katalog.
static var ob_say := {}
static var _ob_imza := ""

static func _ob_yol(ck: String, i: int) -> String:
	if _ob_imza == "":
		_ob_imza = IstSokak.onbellek_imza(["res://scripts/world/ist/ev_egme.gd", EGME_TABLO, "res://scripts/world/gmodel.gd", GModel.KATALOG])
		if IstSokak._ob_kip() != "yok":
			DirAccess.make_dir_recursive_absolute(IstSokak.ONBELLEK_DIR + "ev3e")
			IstSokak.onbellek_dokun("ev3e", _ob_imza)
			IstSokak.onbellek_buda("ev3e", _ob_imza, "ev3e/", func(fn: String) -> String:
				return fn.substr(0, 20) if fn.length() > 21 and fn.ends_with(".res") else "")
	return IstSokak.ONBELLEK_DIR + "ev3e/%s_%s_%d.res" % [_ob_imza, ck.md5_text().substr(0, 16), i]


## Ağlar (GModel.pismis_ag çıktısı) eğilir: yeni ağ, LOD'lar yeniden üretilir (malzemeler aynı). ck: önbellek anahtarı
static func aglar(kaynak: Array, e: Dictionary, ck := "") -> Array:
	if e.is_empty():
		return kaynak
	return ob_ag(ck, kaynak, func() -> Array: return _aglar(kaynak, e))


## Önbellekli ağ üretimi: ck boşsa doğrudan kur; kaynak: malzemelerin alınacağı (aynı yüzey sıralı) ağlar
static func ob_ag(ck: String, kaynak: Array, kur: Callable) -> Array:
	if ck != "" and not (IstSokak._ob_kip() in ["yok", "yaz"]):
		var okunan: Array = []
		for i in kaynak.size():
			var yol := _ob_yol(ck, i)
			var m: ArrayMesh = (ResourceLoader.load(yol, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh) if FileAccess.file_exists(yol) else null
			if m == null or m.get_surface_count() != (kaynak[i] as Mesh).get_surface_count():
				okunan.clear()
				break
			for si in m.get_surface_count():
				m.surface_set_material(si, (kaynak[i] as Mesh).surface_get_material(si))
			okunan.append(m)
		if okunan.size() == kaynak.size():
			ob_say["oku"] = int(ob_say.get("oku", 0)) + 1
			return okunan
	var out: Array = kur.call()
	if ck != "" and IstSokak._ob_kip() != "yok":
		for i in out.size():
			var kopya := (out[i] as ArrayMesh).duplicate() as ArrayMesh
			for si in kopya.get_surface_count():
				kopya.surface_set_material(si, null)
			ResourceSaver.save(kopya, _ob_yol(ck, i), ResourceSaver.FLAG_COMPRESS)
		ob_say["yaz"] = int(ob_say.get("yaz", 0)) + 1
	return out


static func _aglar(kaynak: Array, e: Dictionary) -> Array:
	var out: Array = []
	for m: Mesh in kaynak:
		var im := ImporterMesh.new()
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nv := PackedVector3Array()
			nv.resize(vs.size())
			var ns = arr[Mesh.ARRAY_NORMAL]
			var has_n: bool = ns is PackedVector3Array and (ns as PackedVector3Array).size() == vs.size()
			var nn := PackedVector3Array()
			if has_n:
				nn.resize(vs.size())
			for i in vs.size():
				var r := ez(vs[i], e)
				var q: Vector3 = r[0]
				nv[i] = _harita(q, e)
				if has_n:
					var k := int(r[1])
					if k == 1:
						nn[i] = Vector3(0, 0, 1)
					elif k == 2:
						nn[i] = Vector3(signf(vs[i].x), 0, 0)
					else:
						var j := _jac(q, e)
						var n0: Vector3 = (ns as PackedVector3Array)[i]
						nn[i] = Vector3(n0.x / maxf(j.x, 1e-3), n0.y / maxf(j.y, 1e-3), n0.z / maxf(j.z, 1e-3)).normalized()
			arr[Mesh.ARRAY_VERTEX] = nv
			if has_n:
				arr[Mesh.ARRAY_NORMAL] = nn
			arr[Mesh.ARRAY_TANGENT] = null
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_material(si))
		im.generate_lods(25.0, 60.0, [])
		out.append(im.get_mesh())
	return out


## Aday listesi (tablo "aday": "v|tip" → ["ad!sınıf", …]; eğme sınırı içinde, sınırdan küçüğe sıralı)
static func aday_var() -> bool:
	tablo()
	return _aday_ok() and not _ad.is_empty()


static var _ad := {}
static var _ad_ok := false

static func _aday_ok() -> bool:
	if not _ad_ok:
		_ad_ok = true
		var f := FileAccess.open(EGME_TABLO, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary and (d as Dictionary).get("aday") is Dictionary:
				_ad = d["aday"]
	return true


static func aday(v: int, tip: String) -> Array:
	return aday_k("%d|%s" % [v, tip])


static func aday_k(k: String) -> Array:
	_aday_ok()
	return (_ad.get(k, []) as Array).duplicate()


## Araç: aday tablosunu bellekte kur
static func aday_kur(a: Dictionary) -> void:
	_ad = a
	_ad_ok = true
