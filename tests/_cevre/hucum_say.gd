extends Node
## HÜCUMDA İŞSİZ KALANI SAYAR (npc/kosu_agi.gd koşanları): yerinde koşan, bir işi olmadan (siper, merdiven, gedik) duran, çıplak duvara varan.
##   bash arac/kapak.sh <bölüm> --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/hucum_say.gd").new().basla(ch, pl, {"sn": 60, "once": "ch.hucum.basla()"})'
## izle: true → sura varmak üzere olan bir koşan seçilir, varışı ve sonraki saniyeleri yandan çekilir (onek, kare, ara)
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const ADIM := 0.25
const KOSU := [KosuAgi.KOS, KosuAgi.HUCUM, KosuAgi.KAC, KosuAgi.SENDELE, KosuAgi.BAK]
var _o := {}
var _ch: Node
var _pl: Node3D


func basla(ch: Node, pl: Node3D, o := {}) -> void:
	_ch = ch
	_pl = pl
	_o = o
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ch.get("hud") != null:
		ch.hud.menu_kapali = true
	await get_tree().create_timer(float(o.get("bekle", 9.0))).timeout
	if o.has("once"):
		var e := Expression.new()
		if e.parse(str(o["once"]), ["ch", "pl"]) != OK:
			print("SAYIM soz: ", e.get_error_text())
		else:
			e.execute([ch, pl], self)
		await get_tree().create_timer(float(o.get("once_sn", 1.0))).timeout
	if o.get("izle", false):
		await _izle()
	else:
		await _say(float(o.get("sn", 60.0)))
	_ust_uste()
	print("SAYIM bitti")
	get_tree().quit()


## Yeri başka üçlünün yerine düşen siperler
func _ust_uste() -> void:
	for a in agilar():
		var t: Variant = a.get_parent().get("tasi")
		if not is_instance_valid(t):
			continue
		var n := 0
		for i in t._s.size():
			for j in i:
				var d: Vector3 = t._s[i].yer - t._s[j].yer
				if absf(d.x) < 1.6 and absf(d.z) < 1.5:
					n += 1
					print("SAYIM üst üste siper %d %d: %s %s" % [i, j, t._s[i].yer, t._s[j].yer])
		print("SAYIM %s: siper %d, üst üste çift %d" % [a.get_parent().name, t._s.size(), n])


## once: "betik('res://tests/_cevre/x.gd')" → sahneyi hücum anına getiren küçük betik: kur(ch, pl)
func betik(yol: String) -> void:
	var n: Node = load(yol).new()
	add_child(n)
	n.kur(_ch, _pl)


func agilar() -> Array:
	return get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == KosuAgi and (n as Node3D).is_visible_in_tree())


func _merdivenler() -> Array:
	return get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return (n is Ladder or n.name.begins_with("TasinanMerdiven")) and (n as Node3D).is_visible_in_tree())


## Durduğu yerde bir işi var mı: "" yok, yoksa adı
func _isi(a: Node3D, no: int, p: Vector3, md: Array) -> String:
	var u := a.get_parent()
	if u.get("_run") != null and _yol(u, no) <= 0.02:
		return "saf"      # ovadaki safına döndü
	var t: Variant = u.get("tasi")
	if is_instance_valid(t):
		for i in t._s.size():
			if t._s[i].kisi.has(no) and Vector2(t.siper_yer(i).x - p.x, t.siper_yer(i).z - p.z).length() < 2.4:
				return "siper"
	for m: Node3D in md:
		if Vector2(m.global_position.x - p.x, m.global_position.z - p.z).length() < 2.6:
			return "merdiven"
	var s: Variant = u.get("sur")
	if s != null and absf(p.x - s.gedik().x) < s.gedik_en() * 0.5 + 6.0:
		return "gedik"
	return ""


func _duvar(p: Vector3, yon: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p + Vector3(sin(yon) * 3.0, 1.2, cos(yon) * 3.0), 1)
	return not _pl.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _say(sn: float) -> void:
	var l := agilar()
	var iz: Array = []
	for a in l:
		var k: Array = []
		for i in a.sayi():
			k.append({"y": [], "yerinde": false, "issiz": false, "kosuyor": false})
		iz.append(k)
	var t := 0.0
	var yerinde := 0
	var takili := 0
	var issiz := 0
	var duvar := 0
	var varis := {}
	var kosan := 0.0
	var bak := 0
	while t < sn:
		await get_tree().create_timer(ADIM, false).timeout
		t += ADIM
		bak += 1
		if _o.has("dok") and fposmod(t, 5.0) < ADIM * 0.5:
			_dok(l, t)
		var md := _merdivenler()
		for ai in l.size():
			var a: Node3D = l[ai]
			for i in a.sayi():
				var k = a._kisi[i]
				var z: Dictionary = iz[ai][i]
				if k.gizli or k.taze or a.dususuyor(i):
					z["y"].clear()
					z["yerinde"] = false
					z["issiz"] = false
					z["kosuyor"] = false
					continue
				var p: Vector3 = a.yer(i)
				var kos: bool = k.hal in [KosuAgi.KOS, KosuAgi.HUCUM, KosuAgi.KAC]
				if kos != z.get("kos", not kos):      # yeni kalkan ya da yeni duran: saniyelik yolu baştan ölçülür
					z["kos"] = kos
					(z["y"] as Array).clear()
					z["kapali"] = 0.0
					z["kosu_klip"] = 0.0
				(z["y"] as Array).append(p)
				if (z["y"] as Array).size() > 5:
					(z["y"] as Array).pop_front()
				if (z["y"] as Array).size() < 5:
					continue
				var yol: float = (z["y"][0] as Vector3).distance_to(p)      # son 1 sn
				if kos and yol > 1.0:
					z["kosuyor"] = true
					z["yerinde"] = false
					z["issiz"] = false
					z["kapali"] = 0.0
					z["kosu_klip"] = 0.0
					kosan += 1.0
				elif kos and yol < 0.25:
					# Çizilen klip koşu mu (önü kapalı kalan durur çizilir), yoksa yalnız yolunun açılmasını mı bekliyor
					z["kapali"] = float(z.get("kapali", 0.0)) + ADIM
					var cizilen: int = k.a if k.w1 >= 0.5 else k.b
					z["kosu_klip"] = float(z.get("kosu_klip", 0.0)) + ADIM if cizilen in KOSU else 0.0
					if z["kosu_klip"] >= 0.75 and not z["yerinde"]:
						z["yerinde"] = true
						yerinde += 1
						print("SAYIM yerinde koşan no %d %s sn %.1f" % [i, p, t])
					if is_equal_approx(z["kapali"], 3.0):
						takili += 1
						print("SAYIM 3 sn önü kapalı no %d %s sn %.1f %s" % [i, p, t, _hali(a, i)])
				elif not kos and yol < 0.25 and not z["issiz"]:
					z["issiz"] = true
					var isi := _isi(a, i, p, md)
					if z["kosuyor"]:
						varis[isi if isi != "" else "yok"] = int(varis.get(isi if isi != "" else "yok", 0)) + 1
					if isi == "" and z["kosuyor"] and k.hal != KosuAgi.COMEL:
						issiz += 1
						var d := _duvar(p, k.d1)
						duvar += 1 if d else 0
						print("SAYIM işsiz duran no %d %s hal %s duvar %s sn %.1f %s" % [i, p, KosuAgi.KLIP[k.hal], d, t, _hali(a, i)])
					elif isi == "" and z["kosuyor"]:
						print("SAYIM çömelen, işi yakında değil no %d %s sn %.1f %s" % [i, p, t, _hali(a, i)])
					z["kosuyor"] = false
	var n := 0
	for a in l:
		n += a.sayi()
	print("SAYIM %.0f sn, koşan kişi %d, aynı anda koşan ortalama %.0f: yerinde koşan %d, 3 sn önü kapalı %d, işsiz duran %d, çıplak duvara varan %d, varışlar %s" % [sn, n, kosan / maxi(bak, 1), yerinde, takili, issiz, duvar, varis])


## Koşanın yolda ne kadarını aldığı (assault.gd dizi, night_army.gd nesne)
func _yol(u: Node, i: int) -> float:
	var r: Variant = u.get("_run")[i]
	return float(r[3]) if r is Array else float(r.ph)


## Bütün koşanların ve çevredeki engellerin o anki yeri, hedefi, hızı: tıkanıklık çözümlemesi için dosyaya (satır başına bir an)
func _dok(l: Array, t: float) -> void:
	var f := FileAccess.open(str(_o["dok"]), FileAccess.READ_WRITE if FileAccess.file_exists(str(_o["dok"])) else FileAccess.WRITE)
	f.seek_end()
	for ai in l.size():
		var a: Node3D = l[ai]
		var kisi: Array = []
		for i in a.sayi():
			var k = a._kisi[i]
			var y: float = _yol(a.get_parent(), i) if a.get_parent().get("_run") != null and not a.get_parent() is SiegeChaos else 0.0
			kisi.append([i, snappedf(k.y1.x, 0.01), snappedf(k.y1.z, 0.01), snappedf(k.h.x, 0.01), snappedf(k.h.z, 0.01), snappedf(k.v, 0.01), k.hal, int(k.gizli or k.taze), int(a.dususuyor(i)), snappedf(y, 0.001)])
		var eng: Array = []
		for j in range(a._n, a._px.size()):
			if a._hc[j] >= 0:
				eng.append([snappedf(a._px[j], 0.01), snappedf(a._pz[j], 0.01), snappedf(a._pr[j], 0.01)])
		f.store_line(JSON.stringify({"t": t, "agi": ai, "sahip": a.get_parent().get_script().resource_path.get_file(), "kisi": kisi, "engel": eng}))


## Dökümde: yolun neresinde, neyi bekliyor, siperi ne kadar uzakta
func _hali(a: Node3D, i: int) -> String:
	var u := a.get_parent()
	if u.get("_run") == null:
		return ""
	var r: Variant = u.get("_run")[i]
	if r is Array:
		return str(r)
	var s: Variant = u.get("_siper")[r.siper]
	return "yol %.2f gec %.1f evre %d siper %d hız %.1f" % [r.ph, r.gec, s.evre, r.siper, r.hiz]


func _izle() -> void:
	var a: Node3D
	var no := -1
	for _tur in 400:
		for b: Node3D in agilar():
			var u := b.get_parent()
			if u.get("_run") == null:
				continue
			for i in b.sayi():
				var k = b._kisi[i]
				if k.gizli or k.taze or b.dususuyor(i) or k.hal != KosuAgi.KOS:
					continue
				var f := _yol(u, i)
				var q: Vector3 = b.yer(i)
				if f < 0.8 or f > 0.93 or _o.has("x") and absf(q.x) > float(_o["x"]) or _o.has("xen") and absf(q.x) < float(_o["xen"]):
					continue
				a = b
				no = i
				break
			if no >= 0:
				break
		if no >= 0:
			break
		await get_tree().create_timer(0.1).timeout
	if no < 0:
		print("SAYIM izle: varan yok")
		return
	var kam: Camera3D = _pl.camera
	var g := Camera3D.new()
	g.far = 3000.0
	g.cull_mask = kam.cull_mask
	g.attributes = kam.attributes
	g.fov = 62.0
	add_child(g)
	var r: Variant = a.get_parent().get("_run")[no]
	var son: Vector3 = a.get_parent().to_global(r[1] if r is Array else r.dip)
	son.y = a.zemin.call(son.x, son.z)
	var gz := son + Vector3(5.2, 0, 5.4)
	gz.y = maxf(a.zemin.call(gz.x, gz.z), son.y) + 1.75
	g.global_position = gz
	g.look_at(son + Vector3(0, 1.0, 0))
	g.current = true
	for f in int(_o.get("kare", 20)):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%02d.jpg" % [_o["onek"], f], 0.88)
		print("SAYIM izle %02d no %d yer %s hal %s yol %.2f" % [f, no, a.yer(no), KosuAgi.KLIP[a._kisi[no].hal], _yol(a.get_parent(), no)])
		await get_tree().create_timer(float(_o.get("ara", 0.5))).timeout
