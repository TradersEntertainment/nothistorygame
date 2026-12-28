extends Node
## P3 · ordugâhta üç gün, yolun kendisiyle (yol.gd, yol_satir_p3.gd), oyuncunun gözünden ve gerçek tuşla yürüyerek:
##   A) 24o'nun sonu → mutfağın ateşi → 43o; telsizin altı sözü sırayla, altıncıda hedef; otağa yürür, bölümün sahnesi başlar
##   D) 25 → ordugâhın sur yanındaki çadır → 32o (tam kurulum örtünün arkasında)
##   B) 43O.1 → çadır → 25: mutfağa yürür, varınca başlık ve tepsi          C) 43O.2 (gece, aranıyor) → çadır → 25
## Koşu: ET=p3tam SURE=700 bash C:/oyun/arac/kapak_once.sh 10l --adet=0 --bekle=1 --kodbekle=690 \
##   --kod="pl.get_tree().root.add_child(load('res://tests/_cevre/yol_p3_tam.gd').new())"
## Satırlar "YP …"; kareler C:/oyun/kare/p3/tam/
const DIZ := "C:/oyun/kare/p3/tam/"
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
var parca := "ABCD"
## Tablodaki satırın eskisi (örtülü); tabloda "perde" var, kimlik() onu bulur
const SATIR_32O := {"id": "25>32o", "m": "chapter25", "sonuc": [], "n": "chapter32o", "bitis": [27, 5, 23.5],
		"durak": {"tur": "cadir", "yer": Vector3(13.979, 0.0, 22.767), "yon": 1.2017, "r": 2.2, "hazir": true},
		"emanet": "",
		"cikis": {},
		"varis": {"kart": "cikis"},
		"kip": "yaya", "icerik": ["yan_is", "karsilasma"], "karsilasma": {"yer": "CAMP", "donem": "siege", "gece": true, "ilk": Vector2(4.0, 8.0)},
		"yazi_m": "UI_YOL_32O|UI_YOL_REST", "yazi_n": ""}
var Y: GDScript
var t0 := 0
var hata := 0
var en_uzun := 0
var son_ms := 0
var sozler: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	t0 = Time.get_ticks_msec()
	_kos.call_deferred()


func _yaz(s: String, a: Variant = "") -> void:
	print("YP %6.1f  %s %s" % [(Time.get_ticks_msec() - t0) / 1000.0, s, a])


func _bak(ad: String, olur: bool, a: Variant = "") -> void:
	if not olur:
		hata += 1
	_yaz(("tamam " if olur else "HATA ") + ad, a)


func _process(_d: float) -> void:
	var n := Time.get_ticks_msec()
	if son_ms > 0:
		en_uzun = maxi(en_uzun, n - son_ms)
	son_ms = n
	var sc := get_tree().current_scene
	if sc and "hud" in sc and is_instance_valid(sc.hud):
		var k := str((sc.hud.simdiki as Dictionary).get("anahtar", ""))
		if k != "" and sc.hud.line_open and (sozler.is_empty() or sozler[-1][0] != k):
			sozler.append([k, (n - t0) / 1000.0, "hedef=" + str(sc.hud._objective.text), "donuk=%s" % sc.player.frozen])


func _bek(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _kadar(k: Callable, en: float) -> bool:
	var t := Time.get_ticks_msec()
	while not k.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t > en * 1000.0:
			return false
	return true


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIZ + ad + ".jpg", 0.88)


## Gerçek tuşla yürür: başını hedefe çevirir, W basılı; takılırsa biraz yana döner
func _yuru(pl: Player, hedef: Vector3, yakin: float, en: float, bitti := Callable()) -> bool:
	var t := Time.get_ticks_msec()
	var rota := _rota(pl, hedef)
	var no := 0
	Input.action_press("move_forward")
	var ok := false
	var son := pl.global_position
	var bas_kare := Engine.get_physics_frames()
	var takil := 0
	var kac := 0                # üst üste kaçıncı takılma: yana, öbür yana, geriye doğru, her seferinde daha uzun
	while is_instance_valid(pl) and pl.is_inside_tree() and Time.get_ticks_msec() - t < en * 1000.0:
		if _yer2(pl.global_position, hedef) < yakin or (bitti.is_valid() and bitti.call()):
			ok = true
			break
		while no < rota.size() - 1 and _yer2(pl.global_position, rota[no]) < 0.6:
			no += 1
		var d := (rota[no] if no < rota.size() - 1 else hedef) - pl.global_position
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z) + ([1.35, -1.35, 2.3, -2.3][kac % 4] if takil > 0 else 0.0), 0.35)
		pl.camera.rotation.x = lerpf(pl.camera.rotation.x, 0.0, 0.1)
		await get_tree().physics_frame
		takil = maxi(0, takil - 1)
		if takil == 1:      # yana kaçtı: oradan yeniden bakar
			rota = _rota(pl, hedef)
			no = 0
		if (Engine.get_physics_frames() - bas_kare) % 40 == 0:      # ilk bakış 40 kare sonra: daha adım atmadan "takıldı" deyip duvara sapıyordu
			if pl.global_position.distance_to(son) < 0.3:
				if takil <= 0 or (Engine.get_physics_frames() - bas_kare) % 80 == 0:
					kac += 1
				takil = 30 + 15 * mini(kac, 6)
				var neye := []      # neye çarptı: ad, üst düğüm, çarpışma kutusu
				for c in pl.get_slide_collision_count():
					var sc := pl.get_slide_collision(c)
					if sc.get_normal().y < 0.6 and sc.get_collider() is Node3D:
						var cn := sc.get_collider() as Node3D
						var ks := sc.get_collider_shape() as CollisionShape3D
						neye.append([str(cn.get_path()).right(70), ks.shape.size if ks != null and ks.shape is BoxShape3D else (ks.shape if ks != null else null), ks.global_position if ks != null else cn.global_position])
				_yaz("takıldı", [pl.global_position, neye])
			son = pl.global_position
	Input.action_release("move_forward")
	return ok


static func _yer2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


const GOZ := 0.6      # yol bulma ızgarası (m)

## Oyuncunun yürüyebileceği yol: 0,6 m'lik ızgarada katı cisimlere bakarak yayılır (zemin, en çok 0,45 m basamak, gövde
## boşluğu), sonra düz görüşle kısaltılır. Hedefe hiç varılamıyorsa söyler ve en yakın yere götürür.
func _rota(pl: Player, hedef: Vector3) -> PackedVector3Array:
	var a := pl.global_position
	if _yer2(a, hedef) < 1.5:
		return PackedVector3Array([hedef])
	var uz := pl.get_world_3d().direct_space_state
	var sk := CylinderShape3D.new()
	sk.radius = 0.36
	sk.height = 1.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sk
	q.collision_mask = pl.collision_mask
	q.exclude = [pl.get_rid()]
	var kutu := Rect2(a.x, a.z, 0, 0).expand(Vector2(hedef.x, hedef.z)).grow(16.0)
	# Göz → zemin yüksekliği (NAN: girilmez). Komşudan gelinen yüksekliğe göre bakılır
	var zemin := {Vector2i.ZERO: a.y}
	var onceki := {Vector2i.ZERO: Vector2i.ZERO}
	var kuyruk: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	var iyi := Vector2i.ZERO
	var iyi_u := _yer2(a, hedef)
	while i < kuyruk.size() and i < 26000:
		var h := kuyruk[i]
		i += 1
		var y: float = zemin[h]
		var p := Vector3(a.x + h.x * GOZ, y, a.z + h.y * GOZ)
		var u := _yer2(p, hedef)
		if u < iyi_u:
			iyi_u = u
			iyi = h
			if u < GOZ:
				break
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n := h + k
			if zemin.has(n):
				continue
			var np := Vector3(a.x + n.x * GOZ, y, a.z + n.y * GOZ)
			if not kutu.has_point(Vector2(np.x, np.z)):
				continue
			var r := uz.intersect_ray(PhysicsRayQueryParameters3D.create(np + Vector3(0, 1.0, 0), np - Vector3(0, 1.2, 0), pl.collision_mask, [pl.get_rid()]))
			if r.is_empty() or absf((r["position"] as Vector3).y - y) > 0.45 or (r["normal"] as Vector3).y < 0.7:
				continue
			np.y = (r["position"] as Vector3).y
			q.transform = Transform3D(Basis(), np + Vector3(0, 0.95, 0))
			if not uz.intersect_shape(q, 1).is_empty():
				continue
			zemin[n] = np.y
			onceki[n] = h
			kuyruk.append(n)
	if iyi_u > 1.6:
		_yaz("YOL YOK: en yakın %.1f m" % iyi_u, [a, hedef, Vector3(a.x + iyi.x * GOZ, zemin[iyi], a.z + iyi.y * GOZ)])
	var iz: Array[Vector2i] = [iyi]
	while iz[-1] != Vector2i.ZERO:
		iz.append(onceki[iz[-1]])
	iz.reverse()
	# Kısaltma: arada kapalı göz yoksa düz gidilir
	var out := PackedVector3Array()
	var c := 0
	while c < iz.size() - 1:
		var e := mini(iz.size() - 1, c + 40)
		while e > c + 1:
			var acik := true
			var adim := maxi(absi(iz[e].x - iz[c].x), absi(iz[e].y - iz[c].y)) * 2
			for m in range(1, adim):
				var o := Vector2(iz[c]).lerp(Vector2(iz[e]), float(m) / adim)
				if not zemin.has(Vector2i(roundi(o.x), roundi(o.y))):
					acik = false
					break
			if acik:
				break
			e -= 1
		c = e
		out.append(Vector3(a.x + iz[c].x * GOZ, zemin[iz[c]], a.z + iz[c].y * GOZ))
	out.append(hedef)
	return out


func _yollar(pl: Player, noktalar: Array) -> void:
	for a: Vector3 in noktalar:
		if not await _yuru(pl, a, 1.4, 25.0):
			_yaz("ara noktaya varamadı", [a, pl.global_position])


func _tek(ad: String, sc: Node) -> void:
	var say := func(tur: String) -> int:
		return sc.find_children("*", tur, true, false).filter(func(n: Node) -> bool: return n.get_viewport() == get_viewport()).size()
	var kisi := func(yuz: String) -> int:
		return sc.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Person and n.is_visible_in_tree() and n.face_id == yuz).size()
	var g: int = say.call("DirectionalLight3D")
	var o: int = say.call("WorldEnvironment")
	_bak(ad + " tek güneş, tek ortam, tek Kadri, en çok bir Urban", g == 1 and o == 1 and kisi.call("kadri") == 1 and kisi.call("urban") <= 1,
		[g, o, kisi.call("kadri"), kisi.call("urban")])


## Bölümün kendi kişilerinden biri taşınan ordugâhın eşyasının içinde mi duruyor
func _icice(ad: String, sc: Node) -> void:
	var sp := get_viewport().world_3d.direct_space_state
	var out: Array = []
	for k: Node in sc.find_children("*", "", true, false):
		if not (k is Person or k is Player) or not (k as Node3D).is_visible_in_tree() or _kamp(k):
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.2
		c.height = 1.1
		q.shape = c
		q.transform = Transform3D(Basis(), (k as Node3D).global_position + Vector3(0, 0.85, 0))
		for r: Dictionary in sp.intersect_shape(q, 8):
			var g: Node = r["collider"]
			if g is StaticBody3D and _kamp(g) and not String(g.name).begins_with("Interact"):
				out.append([k.name if k is Player else k.face_id, (k as Node3D).global_position, str(sc.get_path_to(g)), r["shape"]])
	_yaz(ad + " eşyanın içindeki kişi", [out.size(), out])


func _kamp(n: Node) -> bool:
	while n:
		if n is CampDay:
			return true
		n = n.get_parent()
	return false


func _icerik(ad: String) -> void:
	var y := get_tree().get_nodes_in_group("yan_is").map(func(n: Node) -> String: return str(n.name))
	_yaz(ad + " yan iş", y)
	_yaz(ad + " karşılaşma", is_instance_valid(Y._d._kars))


## Durağa varmış oyuncu E'ye basar; örtü kalkıp yeni bölüm oynanana dek. Süreleri yazar, yeni sahneyi döndürür
func _gec(m: Node, on: String) -> Node:
	var pl: Player = m.player
	await _bek(0.4)
	_bak(on + " durakta odak", pl.focus_id == Y.ODAK, [pl.focus_id, m.hud.prompt_text(), pl.global_position])
	await _cek(on + "_3_durak")
	if pl.focus_id != Y.ODAK:
		Y.gec()
		await _bek(0.8)
	var t1 := Time.get_ticks_msec()
	en_uzun = 0
	pl.interacted.emit(pl.focus_id)
	await _bek(1.4)
	await _cek(on + "_4_dinlen")
	await _bek(2.0)
	if is_instance_valid(m) and get_tree().current_scene == m:
		await _cek(on + "_4b_dinlen")
	var bos := [0]
	var ok := await _kadar(func() -> bool:
		var sc := get_tree().current_scene
		if sc == null and bos[0] == 0:
			bos[0] = Time.get_ticks_msec()
		return sc != null and is_instance_valid(sc) and sc.scene_file_path.contains(String(on.get_slice("_", 1))) and sc.is_node_ready(), 200.0)
	var t2 := Time.get_ticks_msec()
	var n := get_tree().current_scene
	var G: GDScript = load("res://scripts/acikdunya/ortulu_gecis.gd")
	await _kadar(func() -> bool: return G.suren() == null, 60.0)
	var t3 := Time.get_ticks_msec()
	_bak(on + " geçti", ok, n.name if n else "?")
	_yaz(on + " SÜRE: E'den yeni bölüm hazıra %d ms, örtü kalkana %d ms, en uzun kare %d ms, emanet çıkış/giriş" % [t2 - t1, t3 - t1, en_uzun], Emanet.olcum)
	return n


func _baslat(yol: String, betik: String) -> Node:
	var m: Node = (load("res://scenes/%s.tscn" % yol) as PackedScene).instantiate()
	var b: GDScript = load("res://tests/_cevre/" + betik)
	b.take_over_path("res://tests/_cevre/%s.gd" % yol)      # oyun bölümü betiğinin adından tanır (IstBaglama.sahne_bolumu): yoksa 23 eski şehirde kuruluyor
	m.set_script(b)
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	await _kadar(func() -> bool: return m.phase in ["son", "end"], 60.0)      # ısınma sürerken oyun durur: son an kurulana dek bekle
	await _bek(2.0)
	return m


func _kos() -> void:
	DirAccess.make_dir_recursive_absolute(DIZ)
	Y = GameState.yol_gd()
	Y.zorla = 1
	var T: GDScript = load("res://scripts/acikdunya/yol_tablo.gd")
	_yaz("tablo", T.satirlar().map(func(s: Dictionary) -> String: return s["id"]))
	GameState.flags["siege_side"] = "O"
	GameState.settings["playtest"] = false
	for e: Node in get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter")):
		e.queue_free()
	await _bek(0.3)
	var n: Node
	if "A" in parca:
		n = await _a(T)
	for son: String in ["43O.1", "43O.2"]:
		if ("B" if son == "43O.1" else "C") in parca:
			# Bölüm yeniden kurulur, ordugâh ayakta kalır (yalnız deneme: 43o'nun ortası atlanır)
			if n and is_instance_valid(n):
				Emanet.tut(n)
				get_tree().current_scene = null
				n.queue_free()
				await _bek(0.3)
			load("res://tests/_cevre/yol_p3_43o.gd").son = son
			var m := await _baslat("chapter43o", "yol_p3_43o.gd")
			Emanet.birak()
			n = await _bc(T, m, son)
	if "D" in parca:
		if n and is_instance_valid(n):
			Emanet.tut(n)
			get_tree().current_scene = null
			n.queue_free()
			await _bek(0.3)
		var m := await _baslat("chapter25", "yol_p3_25.gd")
		Emanet.birak()
		await _d(T, m)
	_yaz("SONUÇ hata=%d" % hata)
	get_tree().quit()


func _d(T: GDScript, m: Node) -> void:
	T.deneme(T.satirlar() + [SATIR_32O])
	var s: Dictionary = T.kimlik("25>32o")
	var pl: Player = m.player
	_bak("d satır", not s.is_empty() and Y.satir_var(m.scene_file_path, "25.1"), s.get("id", ""))
	m.bitir()
	await _bek(1.6)
	_bak("d serbest", not pl.frozen and get_tree().current_scene == m, [Y.evre(), m.hud._objective.text])
	await _cek("d_1_serbest")
	_yaz("d yer", pl.global_position)
	_icice("25 sonu", m)
	_icerik("d")
	await _yollar(pl, [Vector3(12.0, 0, -12.0), Vector3(17.0, 0, 3.0), Vector3(19.4, 0, 12.0), Vector3(18.6, 0, 19.4)])
	await _cek("d_2_yolda")
	await _yuru(pl, s["durak"]["yer"], 1.6, 40.0, func() -> bool: return pl.focus_id == Y.ODAK)
	await _bek(0.4)
	_bak("d durakta odak", pl.focus_id == Y.ODAK, [pl.focus_id, m.hud.prompt_text(), pl.global_position])
	await _cek("d_3_durak")
	if not "E" in parca:      # 32o'nun kurulumu bir kez ölçüldü (33 sn kapalı)
		return
	sozler.clear()
	var n := await _gec(m, "d_32o")
	pl = n.player
	_yaz("d uyandı", [pl.global_position, "O", n.O, "hedef", n.hud._objective.text, "donuk", pl.frozen, "perde", n.hud._fade.color.a])
	await _cek("d_5_uyandi")
	for i in 3:
		await _bek(2.5)
		await _cek("d_6%s" % "abc"[i])
	_yaz("d oyuncu", [pl.global_position, pl.frozen, n.kadri.global_position])
	for x: Array in sozler:
		_yaz("   söz", x)


func _a(T: GDScript) -> Node:
	var s: Dictionary = T.kimlik("24o>43o")
	var m := await _baslat("chapter24o", "yol_p3_24o.gd")
	var pl: Player = m.player
	_bak("A yol açık", Y.acik_mi() and Y.satir_var(m.scene_file_path, "24O.1"))
	await _cek("a_0_son_soz")
	m.bitir()
	await _bek(1.6)
	_bak("A serbest", not pl.frozen and get_tree().current_scene == m and m.hud._fade.color.a < 0.5, [Y.evre(), m.hud._objective.text])
	await _cek("a_1_serbest")
	_icerik("A")
	await _yollar(pl, [Vector3(-8.0, 0, -1.0)])
	await _cek("a_2_yolda")
	var d: Vector3 = s["durak"]["yer"]
	await _yuru(pl, d, 1.9, 25.0, func() -> bool: return pl.focus_id == Y.ODAK)
	sozler.clear()
	var n := await _gec(m, "a_43o")
	pl = n.player
	_bak("A uyandı", pl.global_position.distance_to(s["cikis"]["yer"]) < 0.6 and not pl.frozen, [pl.global_position, "donuk", pl.frozen, "hedef", n.hud._objective.text])
	await _cek("a_5_uyandi")
	_tek("43o", n)
	_icice("43o", n)
	await _bek(6.0)
	await _cek("a_6_telsiz")
	await _yollar(pl, [Vector3(-7.0, 0, 1.0), Vector3(-3.0, 0, -8.0)])
	await _cek("a_7_telsiz_yolda")
	await _kadar(func() -> bool: return n.hud._objective.text != "", 60.0)
	_yaz("A hedef açıldı", n.hud._objective.text)
	await _bek(0.5)
	await _cek("a_8_hedef")
	await _yollar(pl, [Vector3(3.5, 0, -16.0), Vector3(3.0, 0, -30.0)])
	await _yuru(pl, s["varis"]["yer"], 0.4, 40.0, func() -> bool: return n.phase == "box")
	await _kadar(func() -> bool: return n.phase == "box", 20.0)
	_bak("A otağda sahne başladı", n.phase == "box", [n.phase, pl.global_position])
	await _bek(2.0)
	await _cek("a_9_otag")
	var tel := sozler.filter(func(x: Array) -> bool: return x[0].begins_with("D43O_")).slice(0, 6)
	_bak("A telsiz sırası", tel.map(func(x: Array) -> String: return x[0]) == ["D43O_N_01", "D43O_N_02", "D43O_T_01", "D43O_N_03", "D43O_T_02", "D43O_N_04"])
	for x: Array in tel:
		_yaz("   söz", x)
	return n


func _bc(T: GDScript, m: Node, son: String) -> Node:
	var on := "b" if son == "43O.1" else "c"
	var s: Dictionary = T.bul("chapter43o", son, "chapter25")
	var pl: Player = m.player
	_bak(on + " satır", not s.is_empty() and Y.satir_var(m.scene_file_path, son), s.get("id", ""))
	m.bitir()
	await _bek(1.6)
	_bak(on + " serbest", not pl.frozen and get_tree().current_scene == m, [Y.evre(), m.hud._objective.text])
	await _cek(on + "_1_serbest")
	_icerik(on)
	if son == "43O.1":
		await _yollar(pl, [Vector3(3.0, 0, -30.0), Vector3(-3.0, 0, -10.0), Vector3(-6.0, 0, 4.0), Vector3(-14.0, 0, 9.5)])
	else:
		await _yollar(pl, [Vector3(-24.5, 0, -12.0), Vector3(-25.5, 0, -1.0), Vector3(-25.5, 0, 9.5)])
	await _cek(on + "_2_yolda")
	var d: Vector3 = s["durak"]["yer"]
	await _yuru(pl, d, 1.6, 40.0, func() -> bool: return pl.focus_id == Y.ODAK)
	sozler.clear()
	var n := await _gec(m, on + "_25")
	pl = n.player
	_bak(on + " uyandı", pl.global_position.distance_to(s["cikis"]["yer"]) < 1.2 and not pl.frozen, [pl.global_position, "hedef", n.hud._objective.text])
	await _cek(on + "_5_uyandi")
	_tek("25", n)
	_icice("25", n)
	await _bek(1.0)
	await _yollar(pl, [Vector3(-13.0, 0, 7.0)])
	await _cek(on + "_6_yolda")
	await _yuru(pl, s["varis"]["yer"], 0.6, 40.0, func() -> bool: return Y.evre() == 0)
	_bak(on + " vardı", Y.evre() == 0, pl.global_position)
	var yer := pl.global_position
	await _bek(1.3)
	await _cek(on + "_7_varis")
	await _kadar(func() -> bool: return n.phase == "tray", 20.0)
	await _bek(1.0)
	_bak(on + " tepsi elde, yerinde", n.phase == "tray" and n.tray != null and yer.distance_to(pl.global_position) < 0.6, [n.phase, yer.distance_to(pl.global_position)])
	await _cek(on + "_8_tepsi")
	await _bek(4.0)
	for x: Array in sozler:
		_yaz("   söz", x)
	return n
