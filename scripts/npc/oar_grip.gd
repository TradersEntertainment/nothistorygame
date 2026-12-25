class_name OarGrip
extends Node
## Kürekçinin elleri küreğin sapında. Kürek kendi başına sallanmaz: her karede kürekçinin çekiş evresinden
## (Rig.row_phase; 0 = pala suya girer) sapın gideceği yer bulunur (yakalayışta önde, bitişte karnının önünde),
## palanın yüksekliği (çekerken suyun içinde, geri alırken suyun üstünde, yatık) seçilir; kürek ıskarmozun çevresinde
## o yöne döner, gövde uzanmak için öne eğilir / çekerken geriye yaslanır, iki el (Rig.reach) sapa oturur.
## Bütün Person ve bölüm _process'lerinden sonra çalışır (PRIORITY): kürek ve eller aynı karede, son sözle.
## Kürekçisi olmayan kürek ya hayalet bir kürekçinin yerinden aynı yolla döner (Tolga'nın yeri, `phantom`), ya da
## dinlenir (`rest`: sap içeride, pala suyun hemen üstünde, kıpırdamaz).
## Kürek düğümü (make_oar): kökü ıskarmozda; yerel +x * side palaya doğru, sap öbür yanda.

const PRIORITY := 100
const METER_CATCH := 0.81      # RowMeter'in iyi penceresinin ortası: pala o anda suya girer
const DRIVE := 0.42            # çekişin evredeki payı (gerisi geri alış)
const TEMPO := 0.55            # kendi temposuyla çeken (row_phase -1): saniyede çekiş
const Z_FIN := 0.18            # sapın kürekçinin önündeki uzaklığı: bitiş / yakalayış
const Z_CATCH := 0.85
const LEAN_FIN := -0.15
const LEAN_CATCH := 0.38
const R_REST := 0.3
const R_BEKLE := 0.56          # kürek başında bekleyen kürekçi: sap göğsüne yapışık değil, kolları önde (eller düğüm gibi okunuyordu)
const LEAN_BEKLE := 0.17
const EL_ARA := 0.3            # iki elle tutulan sapta avuçların arası (en az)

var rower: Node3D              # rig'i olan kürekçi (Person, Soldier); null ise hayalet
var frame: Node3D              # hayaletin yeri ve yönü
var oars: Array = []           # [{"node": Node3D, "hand": "both" | "auto", "x": float}]
var water_y := 0.0
var phase := Rig.ROW_REST      # hayaletin evresi (bölüm yazar)
var push := false              # hayalet pruvaya bakıyor: sapı iterek çeker
var reach_miss := 0.0          # son karede ellerin sapa kalan en büyük uzaklığı (test)
var handle_point := Vector3.INF  # hayalette: sapın tutulan noktası (dünya); oyuncunun eli buraya gider
var lock_point := Vector3.INF    # hayalette: ıskarmoz (dünya); el sap ile bunun arasında bir yeri de tutabilir
var _boat: Node3D
var _seat: Transform3D
var _w := 0.0
## Pala suya girip çıkarken su teması (yayma P0): girişte halka + damla, çekişte palanın ardında küçük köpük, çıkışta
## damla. Kamera SPLASH_FAR m'den uzaksa atlanır. false: kapalı (sessiz, efektsiz kürek).
var splash := true
const SPLASH_FAR := 40.0
var _cam_clear := 0.0            # hayalet kürek: sap ucu kameradan uzak tutulur (0..1)
var _cam_clear_on := false
var _own_splash := false          # sahne pala halkasını kendisi yazıyor (Slipway): OarGrip üretmez
static var _snd_t := 0


func _ready() -> void:
	process_priority = PRIORITY


## Kürek kur: `lock` teknenin yerelinde ıskarmoz, `side` +1 / -1 (yerel x yönünde dışarı). İçeride `inboard` m sap,
## palanın ortası dışarıda `outboard` m. Iskarmozda iki kısa dikme (kürek bunlara dayanır, havada durmaz).
static func make_oar(boat: Node3D, lock: Vector3, side: float, inboard: float, outboard: float, r := 0.04,
		blade := Vector2(0.7, 0.22), pin := 0.16) -> Node3D:
	var p := Node3D.new()
	p.position = lock
	p.set_meta("side", side)
	p.set_meta("inboard", inboard)
	p.set_meta("blade", outboard)
	boat.add_child(p)
	# ASCI 44: beşgen çubuk + düz levha + topuzdu; sapın tutulan ucu ince, ıskarmozda deri sargı, palaya doğru incelen gövde
	var tut := minf(r, 0.026)
	p.set_meta("sap_r", tut)
	var mi := MeshInstance3D.new()
	mi.name = "Kurek"
	mi.mesh = _kurek_ag(inboard, outboard, r, tut, blade)
	if side < 0.0:
		mi.rotation.y = PI
	mi.material_override = _kurek_mat()
	p.add_child(mi)
	if pin > 0.0:
		for dz: float in [-0.075, 0.075]:
			Props.cyl(boat, 0.022, pin + 0.1, lock + Vector3(0, -pin * 0.5 + 0.05, dz), Color("4a3422"), Vector3.ZERO, 4)
	rest(p)
	return p


static var _kurek_aglar := {}
static var _kurek_m: StandardMaterial3D

static func _kurek_mat() -> StandardMaterial3D:
	if _kurek_m == null:
		_kurek_m = Props.fici_mat().duplicate()
		_kurek_m.cull_mode = BaseMaterial3D.CULL_BACK
	return _kurek_m


## Kürek ağı: ıskarmoz başlangıçta, pala +x yönünde (yatık: yüzü ±y), sap −x yönünde. Kesit x boyunca elips [x, ry, rz, renk]
static func _kurek_ag(ic: float, dis: float, r: float, tut: float, pala: Vector2) -> ArrayMesh:
	var key := "%.2f|%.2f|%.3f|%.3f|%.2f|%.2f" % [ic, dis, r, tut, pala.x, pala.y]
	if _kurek_aglar.has(key):
		return _kurek_aglar[key]
	var C := Color("a98556")
	var D := Color("4a3624")
	var p0 := dis - pala.x * 0.5
	var p1 := dis + pala.x * 0.5
	var g := minf(0.34, ic * 0.55)
	var k: Array = [[-ic - 0.012, 0.0, 0.0, C], [-ic - 0.008, tut * 0.8, tut * 0.8, C], [-ic, tut * 1.12, tut * 1.12, C], [-ic + 0.02, tut * 1.1, tut * 1.1, C],
		[-ic + 0.035, tut, tut, C], [-ic + g, tut, tut, C], [-ic + g + 0.07, r, r, C], [-0.13, r * 1.05, r * 1.05, C], [-0.125, r * 1.22, r * 1.22, D],
		[0.125, r * 1.22, r * 1.22, D], [0.13, r * 1.05, r * 1.05, C], [p0 * 0.6, r * 0.9, r * 0.9, C], [p0 - 0.05, r * 0.72, r * 0.72, C],
		[p0 + pala.x * 0.12, r * 0.55, pala.y * 0.26, C], [p0 + pala.x * 0.3, r * 0.36, pala.y * 0.42, C], [p0 + pala.x * 0.72, 0.011, pala.y * 0.5, C],
		[p1 - 0.03, 0.009, pala.y * 0.47, C], [p1, 0.006, pala.y * 0.38, C], [p1 + 0.004, 0.0, 0.0, C]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 12
	for i in k.size():
		var o: Array = k[maxi(i - 1, 0)]
		var n: Array = k[mini(i + 1, k.size() - 1)]
		var eg := -((float(n[1]) + float(n[2])) - (float(o[1]) + float(o[2]))) * 0.5 / maxf(float(n[0]) - float(o[0]), 0.004)
		for j in S + 1:
			var a := TAU * j / S
			var ry := maxf(float(k[i][1]), 0.0005)
			var rz := maxf(float(k[i][2]), 0.0005)
			var nn := Vector3(0, cos(a) / ry, sin(a) / rz).normalized()
			nn.x = clampf(eg, -3.0, 3.0)
			st.set_normal(nn.normalized())
			st.set_color(k[i][3])
			st.add_vertex(Vector3(k[i][0], cos(a) * ry, sin(a) * rz))
	for i in k.size() - 1:
		for j in S:
			var a := i * (S + 1) + j
			var c := a + S + 1
			for q: int in [a, c, c + 1, a, c + 1, a + 1]:
				st.add_index(q)
	_kurek_aglar[key] = st.commit()
	return _kurek_aglar[key]


## Kürekçiye kürek(ler)ini bağla. `list`: [[kürek, "both"]] (iki elle tek kürek) ya da [[sol, "auto"], [sağ, "auto"]]
## (her ele bir kürek: en yakın omuz). Kürekçinin çocuğu olur (kürekçiyle silinir).
static func attach(p_rower: Node3D, list: Array, p_water_y := 0.0) -> OarGrip:
	var g := OarGrip.new()
	g.rower = p_rower
	g.water_y = p_water_y
	for it: Array in list:
		g.oars.append({"node": it[0], "hand": it[1], "x": 0.0 if it[1] == "both" else 0.2 * signf(_lateral(p_rower, it[0]))})
	p_rower.add_child(g)
	return g


## Kürekçisi olmayan ama çekilen kürek (oyuncunun yeri): `seat` teknenin yerelinde hayalet kürekçinin duruşu (+z bakar).
static func phantom(boat: Node3D, seat: Transform3D, list: Array, p_water_y := 0.0, p_push := false) -> OarGrip:
	var f := Node3D.new()
	f.transform = seat
	boat.add_child(f)
	var g := OarGrip.new()
	g.frame = f
	g.water_y = p_water_y
	g.push = p_push
	for it: Array in list:
		g.oars.append({"node": it[0], "hand": it[1], "x": 0.0 if it[1] == "both" else 0.2 * signf(_lateral(f, it[0]))})
	f.add_child(g)
	return g


## RowMeter evresinden çekiş evresi (pala iyi pencerenin ortasında suya girer).
static func meter(p: float) -> float:
	return fmod(p - METER_CATCH + 1.0, 1.0)


static func _lateral(fr: Node3D, oar: Node3D) -> float:
	return (fr.transform.basis.inverse() * (oar.position - fr.position)).x


## Dinlenen kürek: teknenin ortasına dik, pala suyun hemen üstünde, yatık.
static func rest(oar: Node3D, p_water_y := 0.0, raise := 0.15) -> void:
	if not oar.is_inside_tree():
		return
	var side: float = oar.get_meta("side", 1.0)
	var boat := oar.get_parent() as Node3D
	var hd := -boat.global_transform.basis.x.normalized() * side
	hd.y = 0.0
	hd = hd.normalized()
	var t := oar.global_position
	var a := asin(clampf((t.y - (p_water_y + raise)) / float(oar.get_meta("blade", 2.0)), -0.9, 0.9))
	_pose(oar, hd * cos(a) + Vector3.UP * sin(a), 0.0)


## Küreği yönelt: `u` ıskarmozdan sapa (dünya), `roll` palanın sap çevresinde dönüşü (0 yatık, PI/2 dik).
static func _pose(oar: Node3D, u: Vector3, roll: float) -> void:
	var side: float = oar.get_meta("side", 1.0)
	var xw := (-u * side).normalized()
	var y0 := (Vector3.UP - xw * Vector3.UP.dot(xw)).normalized()
	var z0 := xw.cross(y0)
	var yw := y0 * cos(roll) + z0 * sin(roll)
	var zw := -y0 * sin(roll) + z0 * cos(roll)
	var par := oar.get_parent() as Node3D
	var pb := par.global_transform.basis.orthonormalized() if par else Basis()
	oar.basis = pb.inverse() * Basis(xw, yw, zw)


func _process(delta: float) -> void:
	var fr := rower if rower else frame
	if fr == null or not is_instance_valid(fr) or not fr.is_inside_tree():
		return
	if _boat == null:
		_boat = fr.get_parent() as Node3D
		_seat = fr.transform
		# Bölüm 2'nin kızağı (Slipway) kayığın pala halkasını kendisi yazıyor: çift halka/ses olmasın
		var an: Node = _boat
		while an:
			if an is Slipway:
				_own_splash = true
				break
			an = an.get_parent()
	if fr.get_parent() != _boat:
		return      # kayıktan indi
	var rig: Rig = null
	if rower:
		rig = rower.get("rig")
		if rig == null or rig.activity != "row" or rig.arm_l == null or rig.arm_r == null:
			return
	var ph: float = rig.row_phase if rig else phase
	var resting := ph <= Rig.ROW_REST + 0.5
	if ph < 0.0 and not resting:
		ph = fmod(GameState.play_time * TEMPO, 1.0)      # duraklatmada akmaz
	_w = move_toward(_w, 0.0 if resting else 1.0, delta * 1.5)
	# Çekiş: r 1 yakalayış (sap önde) → 0 bitiş; depth 1 pala suda
	var rp: float
	var depth := 0.0
	if ph < DRIVE:
		rp = 0.5 + 0.5 * cos(PI * ph / DRIVE)
		depth = 1.0 - smoothstep(DRIVE - 0.06, DRIVE + 0.02, ph)
	else:
		rp = 0.5 - 0.5 * cos(PI * (ph - DRIVE) / (1.0 - DRIVE))
		depth = smoothstep(0.93, 1.0, ph)
	var r := lerpf(R_BEKLE if rig else R_REST, rp, _w)
	if rig and _w < 1.0:      # beklerken sap dalgayla hafifçe gidip gelir; bütün sıra aynı anda
		r += (1.0 - _w) * 0.05 * sin(GameState.play_time * 1.15)
	depth *= _w
	var blade_y := water_y + lerpf(lerpf(0.12, 0.32, _w), -0.12, depth)
	var roll := depth * PI * 0.5
	var sg := _boat.global_transform * _seat
	var rz := (1.0 - r) if push else r
	var lean := lerpf(LEAN_BEKLE, lerpf(LEAN_FIN, LEAN_CATCH, r), _w)
	var body: Node3D = rig.body if rig else null
	if body:
		body.rotation.x = lean
	var sy := 0.0
	if rig:
		sy = (rig.arm_l.global_position.y + rig.arm_r.global_position.y) * 0.5
	# Kürekler
	var poses: Array = []
	for e: Dictionary in oars:
		var o: Node3D = e["node"]
		if not is_instance_valid(o) or not o.is_visible_in_tree():
			poses.append(null)
			continue
		var inboard: float = o.get_meta("inboard", 0.8)
		var bl: float = o.get_meta("blade", 2.5)
		var t := o.global_position
		var q := sg * Vector3(e["x"], 0.8, lerpf(Z_FIN, Z_CATCH, rz))
		if rig == null and _cam_clear > 0.0:
			# Oyuncunun küreği (hayalet): sap ucu kameranın dibine geliyordu (Bölüm 17: ön planda bulanık dev kütük).
			# Sap kürekçinin önünde, ıskarmoz yanına kayık ve biraz alçakta döner; el sapı yine tutar (oar_hold).
			# Sapın yatay yönü ıskarmozdan q'ya: q ıskarmoz çizgisine doğru (kameranın önüne) kayınca kürek bordaya daha
			# dik durur, sap ucu kameranın yanından değil önünden geçer.
			var lz := (fr.transform.basis.inverse() * (o.position - fr.position)).z
			var zz := lerpf(Z_FIN, Z_CATCH, rz)
			q = sg * Vector3(e["x"], 0.8, lerpf(zz, lz + (zz - Z_FIN) * 0.8 + signf(zz - lz) * 0.35, _cam_clear))
		var hd := q - t
		hd.y = 0.0
		hd = hd.normalized() if hd.length() > 0.01 else -_boat.global_transform.basis.x * float(o.get_meta("side", 1.0))
		var sa := clampf((t.y - blade_y) / bl, -0.9, 0.9)
		if rig:
			# Sap kürekçinin karnı ile göğsü arasında kalsın (ulaşılmaz yükseklikte pala suya girmez, el sapı bırakmaz)
			var grip_d := inboard - (0.25 if e["hand"] == "both" else 0.07)
			var hy := clampf(t.y + grip_d * sa, sy - 0.55, sy + 0.06)
			sa = clampf((hy - t.y) / grip_d, -0.9, 0.9)
		var u := hd * cos(asin(sa)) + Vector3.UP * sa
		_pose(o, u, roll)
		poses.append([o, t, u.normalized(), inboard])
		if splash and not _own_splash:
			_splash_tick(e, o, bl, depth)
	if rig == null:
		if not poses.is_empty() and poses[0] != null:
			var p0: Array = poses[0]
			handle_point = (p0[1] as Vector3) + (p0[2] as Vector3) * (float(p0[3]) - 0.22)
			lock_point = p0[1]
			# Sap ucu kameraya 0,75 m'den yakın geldiyse sap bundan sonra kameradan uzakta döner (kalıcı, yumuşak geçiş)
			var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
			var tip := (p0[1] as Vector3) + (p0[2] as Vector3) * float(p0[3])
			if cam and (_cam_clear_on or cam.global_position.distance_to(tip) < 1.0):
				_cam_clear_on = true
				_cam_clear = move_toward(_cam_clear, 1.0, delta * 2.0)
		return
	# Eller: iki elle tek kürek → omuzların sap üstündeki en yakın noktaları; her ele bir kürek → sap ucu
	var arms := [[rig.arm_l, rig.elbow_l], [rig.arm_r, rig.elbow_r]]
	var targets: Array = [null, null]
	var saplar: Array = [[], []]      # tutulan sapın yönü ve yarıçapı (modelin eli: Rig.temas)
	for i in oars.size():
		var pz = poses[i]
		if pz == null:
			continue
		var t: Vector3 = pz[1]
		var u: Vector3 = pz[2]
		var inboard: float = pz[3]
		if oars[i]["hand"] == "both":
			# Hangi el sapın ucunda: kürekçinin oturuşundan (omuzların kendi yanı). Omuzların anlık yerinden bulununca gövde
			# dönükken ya da ikisi de sapın ucunu geçince eller yer değiştiriyor, kollar göğüste çaprazlanıyordu
			var ara: float = (sg.basis.orthonormalized() * (rig.arm_l.position - rig.arm_r.position)).dot(u)
			var sgn := 1.0 if ara >= 0.0 else -1.0
			var yarim := clampf(absf(ara), EL_ARA, 0.42) * 0.5
			var orta := (((arms[0][0] as Node3D).global_position + (arms[1][0] as Node3D).global_position) * 0.5 - t).dot(u)
			var m := clampf(orta, 0.25 + yarim, inboard - 0.05 - yarim)
			var ds: Array = [m + yarim * sgn, m - yarim * sgn]
			for k in 2:
				targets[k] = t + u * float(ds[k]) + Vector3.UP * 0.02
				saplar[k] = [u, float((pz[0] as Node3D).get_meta("sap_r", 0.04))]
		else:
			var g := t + u * (inboard - 0.07) + Vector3.UP * 0.02
			var dl := (rig.arm_l.global_position - t).length()
			var dr := (rig.arm_r.global_position - t).length()
			var k := 0 if dl < dr else 1
			if targets[k] != null:
				k = 1 - k
			targets[k] = g
			saplar[k] = [u, float((pz[0] as Node3D).get_meta("sap_r", 0.04))]
	# Uzanamıyorsa biraz daha öne eğil
	if body:
		var worst := 0.0
		for k in 2:
			if targets[k] == null:
				continue
			var a: Node3D = arms[k][0]
			var el: Node3D = arms[k][1]
			var ln := (-el.position.y + (el.get_meta("hand", Vector3(0, -0.27, 0)) as Vector3).length()) * a.global_transform.basis.get_scale().x
			worst = maxf(worst, ((targets[k] as Vector3) - a.global_position).length() - ln * 0.97)
		if worst > 0.0:
			body.rotation.x = clampf(lean + worst / 1.1, -0.3, 0.65)
	_bakis(rig, delta, lean)
	reach_miss = 0.0
	var fb := sg.basis.orthonormalized()
	for k in 2:
		if targets[k] == null:
			continue
		var a: Node3D = arms[k][0]
		var sx := signf(a.position.x) if absf(a.position.x) > 0.01 else (1.0 if k == 1 else -1.0)
		reach_miss = maxf(reach_miss, Rig.reach(a, arms[k][1], targets[k], fb * Vector3(sx * 0.7, -0.5, -0.6)))
		rig.temas[k] = [null, (targets[k] as Vector3) - Vector3.UP * 0.02, saplar[k][0], saplar[k][1], Vector3.ZERO, Engine.get_process_frames(), false]


## Kürekçinin bakışı: kendi palasına ve suya, sapa, karşı sıradaki komşusuna; birkaç saniyede bir değişir. Herkes kıça dönük
## oturduğu için oyuncunun gözünün içine kilitlenmiş bakıyorlardı: yakındaki kameraya denk gelen bakış suya kayar
var _bak := Vector2(9.0, 0.0)
func _bakis(rig: Rig, delta: float, lean: float) -> void:
	if rig.head == null or rower.get("talking") == true or rower.get("look_target") != null or oars.is_empty():
		_bak = Vector2(9.0, 0.0)
		return
	var o = oars[0]["node"]
	if not is_instance_valid(o):
		return
	var su := 1.0
	if oars[0]["hand"] == "both":
		su = signf(_lateral(rower, o))
	elif sin(rower.position.z * 7.0 + floorf(GameState.play_time / 5.0) * 2.4) < 0.0:
		su = -1.0
	var kim := absf(rower.position.x * 3.7 + rower.position.z * 5.3)
	var z := GameState.play_time / 4.6 + kim
	var n := fposmod(floorf(z) * 0.618 + kim * 0.37, 1.0)
	var h := Vector2(su * 0.46, 0.05)                 # suya, palasına
	if n > 0.78:
		h = Vector2(-su * 0.4, 0.0)                   # komşusuna
	elif n > 0.5:
		h = Vector2(su * 0.2, 0.2)                    # sapa, ellerine
	var cam := get_viewport().get_camera_3d()
	if cam:
		var y := rower.global_transform.affine_inverse() * cam.global_position
		if y.length() < 9.0 and absf(angle_difference(atan2(y.x, y.z), h.x)) < 0.3:
			h.x = su * 0.5 if absf(angle_difference(atan2(y.x, y.z), su * 0.5)) > 0.3 else -su * 0.4
	if _bak.x > 8.0:
		_bak = h
	_bak = _bak.lerp(h, 1.0 - exp(-delta * 2.6))
	rig.head.rotation = Vector3(_bak.y - lean * 0.55, _bak.x, 0.0)


## Palanın ortası (dünya). Kürek düğümünün yerel +x * side yönünde, "blade" m.
static func blade_point(o: Node3D) -> Vector3:
	return o.to_global(Vector3(float(o.get_meta("side", 1.0)) * float(o.get_meta("blade", 2.5)), 0, 0))


## Bir kürek için su teması: palanın su yüzüne göre yeri izlenir (e["wy"]), aşağı geçişte halka ve damla (+ yakınsa
## şapırtı), suda çekerken arada bir küçük köpük halkası, yukarı çıkışta damla.
func _splash_tick(e: Dictionary, o: Node3D, bl: float, depth: float) -> void:
	var bp := blade_point(o)
	var below := bp.y < water_y + 0.02
	var was: bool = e.get("wet", below)
	e["wet"] = below
	if Vfx._far_from_cam(o, bp, SPLASH_FAR):
		return
	var par := Vfx._fx_root(o)
	if par == null:
		return
	if below and not was:
		Vfx.water_ring(par, bp, water_y, 0.18, 0.9, 1.0, 0.5)
		Vfx.water_drops(par, bp, water_y, 4, 1.4, 0.018)
		var now := Time.get_ticks_msec()
		if now - _snd_t > 350 and not Vfx._far_from_cam(o, bp, 12.0):
			_snd_t = now
			Audio.sfx_at("splash", o, -24.0)
		e["foam_t"] = 0.25
	elif below and depth > 0.5:
		e["foam_t"] = float(e.get("foam_t", 0.25)) - get_process_delta_time()
		if float(e["foam_t"]) <= 0.0:
			e["foam_t"] = 0.32
			Vfx.water_ring(par, bp, water_y, 0.1, 0.45, 0.7, 0.35)
	elif was and not below:
		Vfx.water_drops(par, bp, water_y, 3, 1.0, 0.016)
