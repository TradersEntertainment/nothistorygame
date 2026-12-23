extends RefCounted
## v2 ev katmanlarının kademe bağı (kanca-1b-4, yazan S1; bayraksız, yalnız çizim). class_name YOK.
##
## Kök neden: yakın ağ 48 m hücrenin merkezine 70 m'de bitiyor, orta ağ 144 m hücrenin merkezine 70 m'de başlıyordu; iki
## merkez 68 m'ye dek ayrıdır, uçarken yakın hücre hiç kurulmayabilir. Arada kalan ev çizilmiyordu, merdiveni ve tentesi yerdeydi.
##
## Kural: bir ağ ancak yerini alan SAHNEDEYSE gizlenir.
##   büyük orta (144 m)  begin 0; bütün küçük ortaları kurulunca begin = BAS
##   küçük orta (48 m)   visibility_parent = büyük orta: yalnız o yakınlıktan gizlenince görünür; yakın hücre kurulunca begin = NEAR
##   yakın (48 m)        visibility_parent = küçük orta: yalnız o yakınlıktan gizlenince görünür
## Bir hücrenin bütün düğümleri aynı custom_aabb'yi taşır: motor uzaklığı kutunun merkezinden ölçer, hepsi aynı anda döner.

const BAS := 150.0           # ≥ IstSehir.NEAR + iki hücre merkezinin en çok ayrılığı (68 m) + pay
const KUR := 215.0           # küçük ortalar bu uzaklıkta kurulmaya başlar
const BIRAK := 300.0


## Aynı hücrenin düğümleri: ortak kutu (konak uzayında), ortak bitiş
static func _ortak(dg: Array) -> AABB:
	var ab := AABB()
	for i in dg.size():
		var g := dg[i] as GeometryInstance3D
		var b := g.transform * g.get_aabb()
		ab = b if i == 0 else ab.merge(b)
	for g: GeometryInstance3D in dg:
		g.custom_aabb = g.transform.affine_inverse() * ab
	return ab


## _layers2: büyük orta hücresi. dg: o hücrenin 144 m'lik düğümleri
static func kayit(s: Node3D, dg: Array) -> Dictionary:
	if dg.is_empty():
		return {}
	var ab := _ortak(dg)
	for g: GeometryInstance3D in dg:
		g.visibility_range_begin = 0.0
	var rec := {"c": ab.get_center(), "d": dg, "h": [], "n": 0, "tam": false}
	(s.get("_ortalar") as Array).append(rec)
	return rec


## _plan: kurulacak ve bırakılacak büyük hücreler
static func plan(s: Node3D, cp: Vector3, jobs: Array) -> void:
	for rec: Dictionary in s.get("_ortalar"):
		var d := cp.distance_to(rec["c"])
		if d < KUR and not rec["tam"]:
			jobs.append([d - 60.0, ["orta", rec]])
		elif d > BIRAK and int(rec["n"]) > 0:
			_birak(rec)


## Bir iş = bir 48 m'lik hücrenin orta ağı. Hepsi bitince büyük orta yakında gizlenir. true: iş bitmedi
static func kur_bir(s: Node3D, rec: Dictionary) -> bool:
	if rec["tam"]:
		return false
	var h: Array = rec["h"]
	if int(rec["n"]) < h.size():
		var c: Dictionary = h[rec["n"]]
		var t0 := Time.get_ticks_usec()
		var dg: Array = s.call("_orta_dugum", c)
		if not dg.is_empty():
			_ortak(dg)
			for g: GeometryInstance3D in dg:
				g.visibility_range_begin = 0.0
				g.visibility_range_end = 430.0          # 0 olursa motor düğümü bağ dışı sayar
				g.visibility_parent = g.get_path_to(rec["d"][0])
		c["orta"] = dg
		rec["n"] = int(rec["n"]) + 1
		s.call("_hucre_say", "ev_orta", (Time.get_ticks_usec() - t0) / 1000.0)
	if int(rec["n"]) < h.size():
		return true
	rec["tam"] = true
	for g: GeometryInstance3D in rec["d"]:
		g.visibility_range_begin = BAS
	for c: Dictionary in h:
		if c["up"]:
			_bagla(c)
	return false


## _cell_up'ın sonunda: yakın ağ, orta eşi hazırsa ona bağlanır; değilse hazır olana dek gizli bekler (yerini büyük orta tutar)
static func yakin(c: Dictionary) -> void:
	if not c.has("ust"):
		return
	if c["ust"]["tam"]:
		_bagla(c)
	else:
		for g: GeometryInstance3D in c["mm"]:
			g.visible = false


static func _bagla(c: Dictionary) -> void:
	var dg: Array = c.get("orta", [])
	for g: GeometryInstance3D in c["mm"]:
		g.visible = true
		if not dg.is_empty():
			g.visibility_range_end = 0.0
			g.visibility_parent = g.get_path_to(dg[0])
	if not (c["mm"] as Array).is_empty():
		for g: GeometryInstance3D in dg:
			g.visibility_range_begin = 70.0                 # IstSehir.NEAR


## _cell_down: yakın ağ iniyor, orta eşi yakında da görünür
static func yakin_in(c: Dictionary) -> void:
	for g: GeometryInstance3D in c.get("orta", []):
		g.visibility_range_begin = 0.0


static func _birak(rec: Dictionary) -> void:
	rec["tam"] = false
	rec["n"] = 0
	for g: GeometryInstance3D in rec["d"]:
		g.visibility_range_begin = 0.0
	for c: Dictionary in rec["h"]:
		for g: Node in c.get("orta", []):
			g.queue_free()
		c["orta"] = []
		for g: GeometryInstance3D in c["mm"]:
			g.visible = false
