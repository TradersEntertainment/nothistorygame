extends "res://tests/_hayvan30b/bolum_kare30b.gd"
## G30c bölüm kareleri: G30b aracı (aynı açılar: oyuncu, hayvan yan/3-4, uzak, 35o ek kareleri) + G30c ek kareleri ve
## TEK ÜSLUP dökümü (DÜZELTME 14): karede görünen her hayvan düğümü (Ox/Horse/Canli_*/kutu öküz) modelli mi prosedürel mi.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_hayvan30c/bolum_kare30c.tscn -- bolum=28o shots=KLASÖR bas=20 [en_cok=2] [onek=once_] [uzak=1] [kare=x,y,z,hx,hy,hz:ad;...]
## Satırlar: HAYVANDOKUM kare=… prosedurel=N kutu=N model=N · HAYVANDOKUM_SATIR … · HAYVANBOLUMKARE …
## "Önce" kareleri HAYVAN_TUM OLMADAN (G30b karıştırmıştı).

var ek_kare := ""
var yat_bekle := false       # yat=1: yalnız yatan öküzler (35o gece konağı; koşumlu yatış kabul karesi)


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2 and kv[0] == "kare":
			ek_kare = kv[1]
		if kv.size() == 2 and kv[0] == "yat":
			yat_bekle = kv[1] == "1"
	super._ready()


func _hayvanlar() -> Array:
	var out: Array = super._hayvanlar()
	if not yat_bekle:
		return out
	var s: Array = []
	for n: Node3D in out:
		if n is Ox and (n as Ox).lying:
			s.append(n)
	return s


func _ek_kareler() -> void:
	await super._ek_kareler()
	var lv = ch.get("level") if ch else null
	# bölüme özel sabit kareler (dünya koordinatı): G30b denetiminde kusurun göründüğü açılar
	var liste: Array = []
	match bolum:
		"2":
			liste = _bolum2()
		"28o":
			liste = _bolum28o()
		"24":
			liste = _bolum24()
	for e: String in ek_kare.split(";", false):
		var p := e.split(":")
		var f := p[0].split_floats(",")
		liste.append([Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), p[1] if p.size() > 1 else "ek"])
	for e: Array in liste:
		_kam.global_position = e[0]
		_kam.look_at(e[1])
		await _kaydet(onek + String(e[2]))
	await _dokum("son")


## Bölüm 2 kızak: takımın önünden ve arkasından (at sırası), kızak kütükleri
func _bolum2() -> Array:
	var out: Array = []
	var team: Node3D = null
	# kızak takımı: modelli öküzün (HayvanModel) "no_bake" işaretli atası (slipway takım düğümü); prosedürel yolda Ox'un atası
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		if (n as HayvanModel).tur != "okuz":
			continue
		var q: Node = n
		while q != null and not q.has_meta("no_bake"):
			q = q.get_parent()
		if q is Node3D:
			team = q
			break
	if team == null:
		for n in get_tree().root.find_children("*", "Ox", true, false):
			team = (n as Node3D).get_parent() as Node3D
			break
	if team == null:
		return out
	var p := team.global_position
	var f := team.global_basis.z.normalized()
	var r := team.global_basis.x.normalized()
	out.append([p + f * 5.5 + r * 2.0 + Vector3(0, 1.7, 0), p + Vector3(0, 1.0, 0), "kizak_on"])
	out.append([p - f * 6.5 + r * 3.0 + Vector3(0, 2.2, 0), p - f * 2.0 + Vector3(0, 0.6, 0), "kizak_arka"])
	out.append([p + r * 6.0 + Vector3(0, 1.6, 0) - f * 1.0, p - f * 1.0 + Vector3(0, 0.9, 0), "kizak_yan"])
	# at sırası: en yakın Dressing atı (Horse/ ya da HayvanModel at)
	var at: Node3D = null
	var en := INF
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var q := n as Node3D
		if not (q.name.begins_with("Horse") or q.name.begins_with("AtPismis")) or not q.is_visible_in_tree():
			continue
		var d := q.global_position.distance_to(p)
		if d < en:
			en = d
			at = q
	if at:
		var a := at.global_position
		out.append([a + Vector3(4.5, 1.8, 4.5), a + Vector3(0, 1.0, 0), "at_sirasi"])
	return out


## 28o: arka plandaki takımlar (uzak sürü), kutu öküzün yeri (topçu ordugâhı gülle arabaları), canlı takımlar
func _bolum28o() -> Array:
	var out: Array = []
	var pl: Node3D = ch.get("player")
	var hz: float = float(ch.get("HAUL_Z")) if ch.get("HAUL_Z") != null else 0.0
	out.append([Vector3(-2.0, 6.0, hz + 6.0), Vector3(-20.0, 1.0, hz + 22.0), "suru"])
	out.append([Vector3(-12.0, 2.5, hz + 10.0), Vector3(-18.0, 1.0, hz + 22.0), "suru_yakin"])
	for k in 3:
		var x: float = [-20.0, 24.0, 48.0][k]
		var z: float = [140.0, 139.0, 138.0][k]
		out.append([Vector3(x + 6.0, 3.0, z - 12.0), Vector3(x, 1.0, z - 3.0), "topcu_araba%d" % k])
	if pl:
		var p := pl.global_position
		out.append([p + Vector3(0, 8.0, -12.0), p + Vector3(0, 0, 25.0), "arka_plan"])
	return out


func _bolum24() -> Array:
	var out: Array = []
	for k in 3:
		var x: float = [-20.0, 24.0, 48.0][k]
		var z: float = [140.0, 139.0, 138.0][k]
		out.append([Vector3(x + 6.0, 3.0, z - 12.0), Vector3(x, 1.0, z - 3.0), "topcu_araba%d" % k])
	return out


func _kaydet(ad: String) -> void:
	await super._kaydet(ad)
	await _dokum(ad)
	if ad.contains("hayvan") and ad.ends_with("_yan"):
		await _maske_doku(ad)


## Madde 9 (stüdyo ↔ bölüm): kameraya en yakın modelli öküz gizlenip boş kare alınır, maskeli doku sapması (studyo30c
## "stud" ile aynı yöntem: olcu.doku_maske, gövde bölgesi)
func _maske_doku(ad: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var en: HayvanModel = null
	var ed := INF
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		var h := n as HayvanModel
		if h.tur != "okuz" or not h.is_visible_in_tree():
			continue
		var d := h.global_position.distance_to(cam.global_position)
		if d < ed:
			ed = d
			en = h
	if en == null:
		return
	var im := get_viewport().get_texture().get_image()
	en.visible = false
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var bos := get_viewport().get_texture().get_image()
	en.visible = true
	var d: Array = OLCU.doku_maske(im, bos, 0.2, 0.8, 0.25, 0.6)
	print("MASKEDOKU kare=%s renk=%s sapma=%.4f doygunluk=%.3f parlaklik=%.3f n=%d uzak=%.1f" % [ad, (en.renk as Color).to_html(false) if en.renk is Color else "-",
		d[0], d[1], d[2], d[3], ed])


## Tek üslup dökümü: kameranın görüş konisindeki (≤ 200 m) hayvan düğümleri. Prosedürel: canli_kit düğümü (Canli_*),
## Quaternius atı (Horse), Ox/Horse modelsiz; kutu: Dressing'in kutu öküzü (adlandırılmış kaynak yok: topçu ordugâhı
## gülle arabalarının önü, x −20/24/48, z 138-140, Dressing ağında; ağın kutusu bu noktaları kapsıyorsa ve köşe rengi
## kutu öküzün renklerinden biri ise). Model: HayvanModel, pişmiş model ağı (HayvanPisir).
func _dokum(ad: String) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var pr := 0
	var md := 0
	var ku := 0
	var satir: Array = []
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var q := n as Node3D
		if not q.is_visible_in_tree():
			continue
		var gp := q.global_position
		if cam.is_position_behind(gp) or gp.distance_to(cam.global_position) > 200.0:
			continue
		var sp := cam.unproject_position(gp)
		var vs := get_viewport().get_visible_rect().size
		if sp.x < -50 or sp.y < -50 or sp.x > vs.x + 50 or sp.y > vs.y + 50:
			continue
		var gn := str((q.get_script() as Script).get_global_name()) if q.get_script() != null else ""
		var tur := ""
		if q is HayvanModel:
			md += 1
			continue
		if q.name.begins_with("Canli_"):
			tur = "prosedurel"
		elif String(q.name).begins_with("Horse") and q.find_children("*", "Skeleton3D", true, false).size() > 0 and q.find_children("*", "HayvanModel", true, false).is_empty():
			tur = "prosedurel_quaternius"
		elif gn in ["Ox", "Horse", "Camel", "Sheep", "Dog", "Donkey", "Goat"] and q.find_children("*", "HayvanModel", true, false).is_empty() and q.get("_hm") == null:
			tur = "prosedurel_" + gn
		if tur != "":
			pr += 1
			satir.append("HAYVANDOKUM_SATIR kare=%s tur=%s yol=%s d=%.1f" % [ad, tur, q.get_path(), gp.distance_to(cam.global_position)])
	# kutu öküz (siege_field._gunners_camp; sur seti 28o, 24, 16, 26…): koordinattan bağımsız, köşe renkli ağlarda kutu
	# öküzün bacak (4a3a2e) ve boynuz (e8e0cc) renkleri 2,5 m içinde birlikte (tek renk eşleşmesi tuğla/çadırda yanlış
	# pozitif veriyordu)
	for w: Vector3 in _kutu_okuzler():
		if not cam.is_position_behind(w) and w.distance_to(cam.global_position) < 200.0:
			var sp2 := cam.unproject_position(w)
			var vs2 := get_viewport().get_visible_rect().size
			if sp2.x > -50 and sp2.y > -50 and sp2.x < vs2.x + 50 and sp2.y < vs2.y + 50:
				ku += 1
				satir.append("HAYVANDOKUM_SATIR kare=%s tur=kutu_okuz konum=%s d=%.1f" % [ad, w, w.distance_to(cam.global_position)])
	for s: String in satir.slice(0, 12):
		print(s)
	print("HAYVANDOKUM kare=%s prosedurel=%d kutu=%d model=%d" % [ad, pr, ku, md])


var _kutu_liste = null

## Kutu öküzlerin dünya konumları (bir kez taranır): köşe renkli ağlarda bacak rengi (4a3a2e) köşeleri, 2,5 m içinde boynuz
## rengi (e8e0cc) ve 2 m içinde kutu gövde/baş rengi (6a5a4a, 8a7a66, 5a4a3a) olanların 1,5 m'lik kümeleri (yalnız bacak +
## boynuz şehir kalabalığında yanlış pozitif veriyordu: Bizans paltosu 4a3a2e)
func _kutu_okuzler() -> Array:
	if _kutu_liste != null:
		return _kutu_liste
	_kutu_liste = []
	var bacak := Color("4a3a2e")
	var boynuz := Color("e8e0cc")
	var govde := [Color("6a5a4a"), Color("8a7a66"), Color("5a4a3a")]
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_COLOR or not (arr[Mesh.ARRAY_COLOR] is PackedColorArray):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var bl: Array = []
			var bo: Array = []
			var gv: Array = []
			for i in mini(v.size(), c.size()):
				var k := c[i]
				if absf(k.r - bacak.r) + absf(k.g - bacak.g) + absf(k.b - bacak.b) < 0.02:
					bl.append(mi.global_transform * v[i])
				elif absf(k.r - boynuz.r) + absf(k.g - boynuz.g) + absf(k.b - boynuz.b) < 0.02:
					bo.append(mi.global_transform * v[i])
				else:
					for g: Color in govde:
						if absf(k.r - g.r) + absf(k.g - g.g) + absf(k.b - g.b) < 0.02:
							gv.append(mi.global_transform * v[i])
							break
			if bl.is_empty() or bo.is_empty() or gv.is_empty():
				continue
			for p: Vector3 in bl:
				var yakin := false
				for q: Vector3 in bo:
					if p.distance_to(q) < 2.5:
						yakin = true
						break
				if yakin:
					yakin = false
					for q: Vector3 in gv:
						if p.distance_to(q) < 2.0:
							yakin = true
							break
				if not yakin:
					continue
				var var_ := false
				for e: Vector3 in _kutu_liste:
					if Vector2(e.x - p.x, e.z - p.z).length() < 1.5:
						var_ = true
						break
				if not var_:
					_kutu_liste.append(p)
					print("KUTUOKUZ_AG yol=%s ag=%s konum=%s" % [mi.get_path(), mi.mesh.resource_name, p])
	print("KUTUOKUZ_TARAMA n=%d %s" % [(_kutu_liste as Array).size(), _kutu_liste])
	return _kutu_liste


static var _kutu_onbellek := {}

## Kutu öküzün köşe renkleri (6a5a4a, 8a7a66, 5a4a3a) noktanın ±3 m'sinde bir Dressing ağında var mı
func _kutu_okuz_var(p: Vector3) -> bool:
	var key := "%s" % p
	if _kutu_onbellek.has(key):
		return _kutu_onbellek[key]
	var hedef := [Color("6a5a4a"), Color("8a7a66")]
	var var_ := false
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var ab := mi.global_transform * mi.get_aabb()
		if not ab.grow(4.0).has_point(Vector3(p.x, ab.get_center().y, p.z)):
			continue
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_COLOR or not (arr[Mesh.ARRAY_COLOR] is PackedColorArray):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for i in mini(v.size(), c.size()):
				var w := mi.global_transform * v[i]
				if Vector2(w.x - p.x, w.z - p.z).length() > 6.0 or w.y - p.y > 3.0:
					continue
				for h: Color in hedef:
					if absf(c[i].r - h.r) + absf(c[i].g - h.g) + absf(c[i].b - h.b) < 0.03:
						var_ = true
						break
				if var_:
					break
			if var_:
				break
		if var_:
			break
	_kutu_onbellek[key] = var_
	return var_
