extends Node
## KIYI TARAMASI (ekransız): denize açılan her bölümde oyuncunun yapabileceği dört şeye bakar.
##   a  altından yüzülen kara: açık denizden DALARAK (Ctrl) varılan, üstünde basılan kara olan yer (duvarın, zeminin altı; iskele ve gemi doğal)
##   b  yan yüzü olmayan kenar: denize bakan kara kenarında suyun hizasında, altında ya da üstünde duvar/yamaç yok (levha havada bitiyor)
##   c  çıkılıp inilemeyen merdiven (Ladder.inilir kapalı)
##   d  çıkışsız kıyı: yüzülen suyun yürünerek ya da kenarına tutunarak çıkılan yeri yok / en uzak noktasından çıkışa kaç m
##   y  bölümün alanında yüzme var mı (yoksa oyuncu suyun dibinde yürür)
## UZUN=1 SURE=600 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kiyi_tara.tscn --sira=30o,17o,18 --bekle=6
## Çıktı: KIYI <bölüm> … satırları; KIYIOZET <bölüm> | a | b | c | d | y (log/savas30/kiyi_tablo.md bunlardan yazılır)

const ADIM := 2.0
const EN := 130.0      # oyuncunun başlangıcından her yana en çok (m)

const Su := preload("res://scripts/player/su.gd")
var _pl: Player
var _engelli := 0
var surucu := false
var _isler: PackedStringArray = []
var _bekle := 6.0
var _uz: PhysicsDirectSpaceState3D
var _sy := 0.0


func _ready() -> void:
	if not surucu:
		var r: Node = (load("res://tests/_cevre/kiyi_tara.gd") as GDScript).new()
		r.surucu = true
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sira="):
			_isler = a.trim_prefix("--sira=").split(",", false)
		elif a.begins_with("--bekle="):
			_bekle = float(a.trim_prefix("--bekle="))
	for b in _isler:
		await _bolum(b)
	print("KIYITARA bitti %d" % _isler.size())
	get_tree().quit()


func _bolum(b: String) -> void:
	var yol := "res://scenes/chapter%s.tscn" % b
	if not ResourceLoader.exists(yol):
		print("KIYIOZET %s | sahne yok" % b)
		return
	GameState.reset_run()
	var n := b.to_int()
	if n in preload("res://scripts/bolum_sirasi.gd").ORDER:
		GameState.ensure_defaults_for(12)
		if b.ends_with("o"):
			GameState.flags["siege_side"] = "O"
	elif n > 1:
		GameState.ensure_defaults_for(mini(n, GameState.LATEST_CHAPTER))
	seed(1453)
	var ch: Node = (load(yol) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	await get_tree().create_timer(_bekle).timeout
	var t := 0.0
	var ww: Node = get_tree().get_first_node_in_group("world_walk")
	while ww and not ww.get("done") and t < 60.0:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	await get_tree().physics_frame
	await _olc(b, ch, ww)
	ch.queue_free()
	for i in 6:
		await get_tree().process_frame


func _isin(a: Vector3, c: Vector3, maske := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, c, maske)
	q.hit_from_inside = false
	return _uz.intersect_ray(q)


## Sütun: [en üst kara y'si (yok: -INF), adı, dibin y'si, 1 m derinde açık mı]
func _sutun(x: float, z: float, k: SphereShape3D) -> Array:
	var ust := -INF
	var ad := ""
	var dip := -INF
	var h := _isin(Vector3(x, _sy + 26.0, z), Vector3(x, _sy - 7.0, z))
	if not h.is_empty():
		var y: float = (h["position"] as Vector3).y
		if y > _sy + 0.12:
			ust = y
			var o: Node = h["collider"]
			ad = _adlandir(o)
		else:      # yukarıdan inen ilk yüz dibin kendisi (altı oyuk kabuğun içine bakılmasın)
			dip = y
	var s := PhysicsShapeQueryParameters3D.new()
	s.shape = k
	s.collision_mask = 1
	var acik := false
	for d: float in ([-0.9] if ust == -INF else [-1.9]):      # açıkta yüzeyden, karanın altında dalarak
		s.transform = Transform3D(Basis(), Vector3(x, _sy + d, z))
		acik = _uz.intersect_shape(s, 1).is_empty()
	if ust > -INF:
		var d := _isin(Vector3(x, _sy - 0.02, z), Vector3(x, _sy - 9.0, z))
		if not d.is_empty():
			dip = (d["position"] as Vector3).y
	return [ust, ad, dip, acik]


## Çarpışanın kimliği: atalarının verilmiş adları ve betikleri (kendiliğinden "@Node3D@12" adları atlanır), biçiminin boyu
func _adlandir(o: Node) -> String:
	var l: Array = []
	var e := o
	while e != null and e != get_tree().root and l.size() < 5:
		var ad := String(e.name)
		var bt: Script = e.get_script()
		if not ad.begins_with("@"):
			l.push_front(ad if bt == null else "%s(%s)" % [ad, bt.resource_path.get_file().get_basename()])
		elif bt != null:
			l.push_front("(%s)" % bt.resource_path.get_file().get_basename())
		e = e.get_parent()
	var ek := ""
	for c in o.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null:
			var sh := (c as CollisionShape3D).shape
			ek = " %s%s" % [sh.get_class().trim_suffix("Shape3D"), " %.0f×%.0f×%.0f" % [sh.size.x, sh.size.y, sh.size.z] if sh is BoxShape3D else ""]
			break
	return "/".join(l) + ek


func _olc(b: String, ch: Node, ww: Node) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Player
	_pl = pl
	_engelli = 0
	var kal: Array = []
	for l in get_tree().get_nodes_in_group("ladder"):
		if not (l as Ladder).inilir and (l as Ladder).top_exit().y - (l as Node3D).global_position.y > 1.5:      # yerde yatan merdiven sayılmaz
			kal.append("%s y=%.1f boy=%.1f%s" % [(l as Node3D).global_position.snapped(Vector3.ONE * 0.1), (l as Ladder).top_exit().y, (l as Ladder).height, "" if (l as Node3D).is_visible_in_tree() else " gizli"])
	for s: String in kal:
		print("KIYI %s c %s" % [b, s])
	if pl == null:
		print("KIYIOZET %s | oyuncu yok" % b)
		return
	var kendi := []
	for n in ch.find_children("*", "Node", true, false) + get_tree().root.find_children("Su", "Node", true, false):
		var sc: Script = n.get_script()
		if sc and sc.resource_path == "res://scripts/player/su.gd" and not kendi.has(n):
			kendi.append(n)
	var deniz := ww != null
	if ww:
		_sy = ww.get("_sea_y")
	elif not kendi.is_empty():
		_sy = kendi[0].kot
		deniz = true
	if not deniz:
		# Yüzme düğümü yokluğu denizin yokluğu demek değil (17'nin deniz suru, 33o'nun rıhtımı): görünen su yüzeyi varsa ölçülmedi denir
		var su := _gorunen_su(ch)
		if su.is_empty():
			print("KIYIOZET %s | a=0 | b=0 | c=%d | deniz yok (dünya kurulmuyor) | y=-" % [b, kal.size()])
		else:
			print("KIYIOZET %s | a=? | b=? | c=%d | SU GORUNUYOR AMA OLCULMEDI (yuzme dugumu yok): %s | y=-" % [b, kal.size(), ", ".join(su.slice(0, 4))])
		return
	_uz = pl.get_world_3d().direct_space_state
	var o := pl.global_position
	var w: Node3D = ww.get("world") if ww else null
	var ters := w.global_transform.affine_inverse() if w else Transform3D.IDENTITY
	var n := int(EN / ADIM)
	var g := n * 2 + 1
	var suda := PackedByteArray()      # 1 m derinde açık ve dip derin
	suda.resize(g * g)
	var ust := PackedFloat32Array()
	ust.resize(g * g)
	var dip := PackedFloat32Array()
	dip.resize(g * g)
	var ad: Array = []
	ad.resize(g * g)
	var k := SphereShape3D.new()
	k.radius = 0.3
	var alan_su := 0
	var acik_su := PackedInt32Array()
	for j in g:
		for i in g:
			var x := o.x + (i - n) * ADIM
			var z := o.z + (j - n) * ADIM
			var q := j * g + i
			var wp := ters * Vector3(x, _sy, z)
			var dunya_su := w != null and World1453.is_water(wp.x, wp.z)
			var icte: bool = ww != null and ww.call("_in_keep", wp)
			var c := _sutun(x, z, k)
			ust[q] = c[0]
			ad[q] = c[1]
			dip[q] = c[2]
			var ks := kendi.any(func(e) -> bool: return e.ayar["kendi"] and not (e.ayar["alan"] as Array).is_empty() and e._alanda(Vector3(x, _sy, z)))
			if not c[3] or not (dunya_su or ks or (icte and c[2] < _sy - 1.2 and ust[q] == -INF)):
				continue
			if float(c[2]) > _sy - (1.1 if ust[q] == -INF else 2.6):
				continue
			suda[q] = 1
			alan_su += 1
			if ust[q] == -INF:
				acik_su.append(q)
	if acik_su.size() < 20:
		print("KIYIOZET %s | a=0 | b=0 | c=%d | yakında deniz yok (su %d kare) | y=-" % [b, kal.size(), acik_su.size()])
		return
	# açık denizden yüzerek varılan hücreler (altı oyuk kara dâhil)
	var gor := PackedByteArray()
	gor.resize(g * g)
	var sira := acik_su.duplicate()
	for q in sira:
		gor[q] = 1
	var bas := 0
	while bas < sira.size():
		var q := sira[bas]
		bas += 1
		for y: int in _komsu(q, g):
			if gor[y] == 0 and suda[y] == 1 and _gecer(o + Vector3((q % g - n) * ADIM, _sy - o.y, (q / g - n) * ADIM), o + Vector3((y % g - n) * ADIM, _sy - o.y, (y / g - n) * ADIM), ust[y] > -INF or ust[q] > -INF):
				gor[y] = 1
				sira.append(y)
	var alt := {}
	var b_say := {}
	var cikis := PackedInt32Array()
	var yuzme_yok := 0
	for q in g * g:
		if gor[q] == 0:
			continue
		var x := o.x + (q % g - n) * ADIM
		var z := o.z + (q / g - n) * ADIM
		if ust[q] > -INF:
			_yaz(alt, String(ad[q]), Vector3(x, ust[q], z))
		else:
			var wp := ters * Vector3(x, _sy, z)
			if ww and ww.call("_in_keep", wp) and not kendi.any(func(e) -> bool: return e.ayar["kendi"] and e._alanda(Vector3(x, _sy, z))) \
					and not (ww.has_method("yuzulur_mu") and ww.call("yuzulur_mu", Vector3(x, _sy, z))):
				yuzme_yok += 1
		var cik := false
		for y: int in _komsu(q, g):
			if gor[y] == 1:
				continue
			var kx := o.x + (y % g - n) * ADIM
			var kz := o.z + (y / g - n) * ADIM
			var kara := ust[y] if ust[y] > -INF else dip[y]
			if kara > _sy - 1.15 and kara < _sy + 1.0:
				cik = true
			if ust[y] == -INF or ust[y] > _sy + 14.0 or ust[q] > -INF:
				continue
			var yok := ""
			for d: float in [0.25, -0.5, -1.0]:
				if d > 0.0 and ust[y] < _sy + 0.5:
					continue
				var a := Vector3(x, _sy + d, z)
				var c := Vector3(kx, _sy + d, kz)
				if _isin(a, a + (c - a) * 1.35).is_empty():
					yok += "%+.1f " % d
			if yok != "":
				_yaz(b_say, "%s [%s]" % [ad[y], yok.strip_edges()], Vector3(kx, ust[y], kz))
		if cik:
			cikis.append(q)
	for l in get_tree().get_nodes_in_group("ladder"):      # sudan tutunulan merdiven de çıkıştır
		var p: Vector3 = (l as Node3D).global_position
		if p.y < _sy + 0.3:
			cikis.append(clampi(int(roundf((p.z - o.z) / ADIM)) + n, 0, g - 1) * g + clampi(int(roundf((p.x - o.x) / ADIM)) + n, 0, g - 1))
	# en uzak yüzülen noktanın çıkışa yüzme uzaklığı
	var uz := PackedInt32Array()
	uz.resize(g * g)
	uz.fill(-1)
	var s2 := PackedInt32Array()
	for q in cikis:
		uz[q] = 0
		s2.append(q)
	bas = 0
	var en := 0
	while bas < s2.size():
		var q := s2[bas]
		bas += 1
		en = maxi(en, uz[q])
		for y: int in _komsu(q, g):
			if gor[y] == 1 and uz[y] < 0:
				uz[y] = uz[q] + 1
				s2.append(y)
	var a_top := _dok(b, "a", alt)
	var b_top := _dok(b, "b", b_say)
	var cx := "yok" if cikis.is_empty() else "%d yer, en uzağı %d m" % [cikis.size(), int(en * ADIM)]
	print("KIYIOZET %s | a=%d (altı açık ama su.gd sokmaz: %d) | b=%d | c=%d | su=%d kare, çıkış %s | y=%s" % [b, a_top, _engelli, b_top, kal.size(), alan_su, cx, "var" if yuzme_yok == 0 else "YOK (%d kare)" % yuzme_yok])


## İki kare arasında yüzen gövde geçer mi: yüzeyde (ayaktan göze) ya da dalarak (karanın altı: dalış 1,35 m, gövde 1,5 m)
func _gecer(a: Vector3, c: Vector3, dalarak: bool) -> bool:
	for d: float in ([-1.35, -2.0, -2.6] if dalarak else [-1.05, -0.5, 0.1]):
		if not _isin(a + Vector3(0, d, 0), c + Vector3(0, d, 0)).is_empty():
			return false
	if dalarak and _pl and Su.kara_alti(_pl, c + Vector3(0, -1.35, 0), _sy):      # su.gd karanın altına sokmaz
		_engelli += 1
		return false
	if dalarak:      # sığ dipte (kumsalın sualtı rafı) dalınamaz: iki uçta da gövde boyunca su açık olmalı
		for u: Vector3 in [a, c]:
			if not _isin(u + Vector3(0, -1.25, 0), u + Vector3(0, -2.75, 0)).is_empty():
				return false
	return true


func _komsu(q: int, g: int) -> Array:
	var l: Array = []
	var i := q % g
	if i > 0:
		l.append(q - 1)
	if i < g - 1:
		l.append(q + 1)
	if q >= g:
		l.append(q - g)
	if q < g * (g - 1):
		l.append(q + g)
	return l


func _yaz(s: Dictionary, a: String, p: Vector3) -> void:
	if not s.has(a):
		s[a] = {"n": 0, "k": AABB(p, Vector3.ZERO)}
	s[a]["n"] += 1
	s[a]["k"] = (s[a]["k"] as AABB).expand(p)


func _dok(b: String, tur: String, s: Dictionary) -> int:
	var t := 0
	var l := s.keys()
	l.sort_custom(func(x: String, y: String) -> bool: return s[x]["n"] > s[y]["n"])
	for a: String in l:
		t += int(s[a]["n"])
	for a: String in l.slice(0, 14):
		var k: AABB = s[a]["k"]
		print("KIYI %s %s %d × %s  (%.0f, %.1f, %.0f)…(%.0f, %.1f, %.0f)" % [b, tur, s[a]["n"], a, k.position.x, k.position.y, k.position.z, k.end.x, k.end.y, k.end.z])
	return t


## Su gölgelendiricisiyle çizilen, görünür yüzeyler: "ad boy yer" (yüzme düğümü olmayan bölümler için)
func _gorunen_su(kok: Node) -> Array:
	var o: Array = []
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var mt: Material = m.material_override if m.material_override else (m.get_active_material(0) if m.mesh.get_surface_count() > 0 else null)
		if mt is ShaderMaterial and (mt as ShaderMaterial).shader and "water" in (mt as ShaderMaterial).shader.resource_path:
			var k := m.global_transform * m.get_aabb()
			o.append("%s %.0fx%.0f m y=%.1f" % [String(m.get_parent().name), k.size.x, k.size.z, k.position.y + k.size.y * 0.5])
	return o
