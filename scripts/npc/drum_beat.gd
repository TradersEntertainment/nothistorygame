class_name DrumBeat
extends Node
## Davulcu: göğsünde kayışla asılı iki yüzlü davul (yanları dövülür), sağ elde kalın tokmak, sol elde ince çubuk.
## Eller davulun yüzlerine gerçekten iner (Rig.reach): tokmak "DÜM", çubuk "tek" (mehter usulü: DÜM · tek tek · DÜM · tek).
## Yürürken de çalar (kollar rig'in yürüyüşünden sonra konur). Yakındaysa vuruş sesi duyulur.
## Eskiden davul gövdenin önünde ya da arkasında boşta asılıydı, adam çekiç sallar gibi boşluğa vuruyordu.
##   DrumBeat.attach(kişi)   (Person ya da Soldier; _ready'den sonra). sound false: bölüm kendi davul sesini çalıyorsa
##   (37o: oyuncunun zil vuruşu davulla birlikte duyulur) davulcu sessiz vurur.

const CYCLE := 2.0
const DUM := [0.0, 1.0]
const TEK := [0.5, 0.75, 1.5]
const DRUM_C := Vector3(0, 0.98, 0.36)     # davulun ortası (gövdeye göre)
const HALF := 0.17                          # yüzlerin ortadan uzaklığı (yan yana)

## G38 (GOZ_K43_KOL2 son satır): eller davulun iki yanında, baş hizasına yakın asılı duruyor, tokmakla çubuk göğse bakıyordu; kadro
## modelinde iki dirsek de omuzdan yukarıdaydı ve deriye hiçbir şey değmiyordu. Gerçek çalış: dirsekler gövdenin yanında, aşağıda ve
## geride; ön kol öne uzanır, tokmağın topuzu ve çubuğun ucu yandan deriye iner. Her el için [el, uç] vuruşta ve kalkışta, davulun
## ortasına göre (tokmak +x, çubuk −x yüzünde). GDERI_DAVUL0=1: eskisi
static var CALIS := not OS.has_environment("GDERI_DAVUL0")
## GOZ_K43_KOL3 md. 1 ("bilekler dışa kırık, topuz kasnağın yanında, çubuk iki parmak arasında kısacık"): sap ön kolla neredeyse aynı
## doğrultudaydı; güç tutuşunda sap ele çapraz durduğundan bilek 90-130° kırılıyordu. El derinin yukarısında ve dışında, ön kol
## ileri bakar, sap ona 60-70° çapraz: içe ve aşağı iner, topuz derinin ortasına, çubuk öbür deriye yatar. Kalkışta el yerinden az
## oynar, sap yukarı döner. [el, sapın yönü]
const TOKMAK_VUR := [Vector3(0.484, 0.163, -0.105), Vector3(-0.80, -0.50, 0.33)]
const TOKMAK_KALK := [Vector3(0.50, 0.21, -0.14), Vector3(-0.12, 0.80, 0.56)]
const CUBUK_VUR := [Vector3(-0.338, 0.263, -0.05), Vector3(0.42, -0.85, 0.32)]
const CUBUK_KALK := [Vector3(-0.355, 0.285, -0.06), Vector3(-0.10, -0.94, 0.32)]
const KUTUP := Vector3(0.35, -1.0, -0.6)      # dirsek: dışa, aşağı, geri

var who: Node3D
var _cubuk: Array = [null, null]      # [tokmak, çubuk] (dirsek pivotunun çocukları)
var sound := true
var _t := 0.0
var _c := DRUM_C                      # davulun ortası: kasnak giyenin karnına değer, içine girmez
var _karin := false
var _dum_done := -1
var _tek_done := -1
var _drum: Node3D


static func attach(p: Node3D, color := Color("c8a070"), p_sound := true) -> DrumBeat:
	var d := DrumBeat.new()
	d.who = p
	d.sound = p_sound
	p.add_child(d)
	d._t = randf() * CYCLE
	d._build(color)
	return d


func _body() -> Node3D:
	return who.get("_body") as Node3D


func _build(color: Color) -> void:
	var body := _body()
	if body == null:
		return
	_drum = Node3D.new()
	body.add_child(_drum)
	_drum.position = DRUM_C
	# Gövde (ekseni yana), iki deri yüz, kenar çemberleri, boyundan kayış
	Props.cyl(_drum, 0.25, HALF * 2.0, Vector3.ZERO, color, Vector3(0, 0, 90), 14)
	for sx: float in [-HALF, HALF]:
		Props.cyl(_drum, 0.26, 0.025, Vector3(sx, 0, 0), Color("f0e6cc"), Vector3(0, 0, 90), 14)
		Props.cyl(_drum, 0.265, 0.035, Vector3(sx * 1.04, 0, 0), Color("6a3a1e"), Vector3(0, 0, 90), 14)
	for a in 6:
		var ang := TAU * a / 6.0
		Props.box(_drum, Vector3(HALF * 2.0, 0.012, 0.012), Vector3(0, sin(ang) * 0.255, cos(ang) * 0.255), Color("8a5a2a"))
	if EsyaModel.k38_el(_drum, "davul") == null:      # G38: kasnaklı, sicim gergili davul; kayışı modelde
		Props.box(body, Vector3(0.05, 0.62, 0.02), Vector3(0.0, 1.3, 0.18), Color("5a3a22"), Vector3(-28, 0, 32))
	# Tokmak (sağ el) ve çubuk (sol el): avuçta, önkolun ucundan ileri
	for k in 2:
		var el := who.get("_elbow_r" if k == 0 else "_elbow_l") as Node3D
		if el == null:
			continue
		var hand: Vector3 = el.get_meta("hand", Vector3(0, -0.27, 0.01))
		var st := Node3D.new()
		el.add_child(st)
		st.position = hand
		st.rotation_degrees = Vector3(80, 0, 0)
		_cubuk[k] = st
		if CALIS:
			st.set_meta("dirsek_kutbu", KUTUP * Vector3(1.0 if k == 0 else -1.0, 1.0, 1.0))
		if k == 0:
			Props.cyl(st, 0.018, 0.34, Vector3(0, 0.15, 0), Color("6a4a2c"), Vector3.ZERO, 6)
			Props.ball(st, 0.05, Vector3(0, 0.33, 0), Color("d8c8a0"), Vector3.ONE, 6)
			if EsyaModel.k38_el(st, "davul_tokmagi") != null:
				st.set_meta("esya_tur", "sap")
		else:
			Props.cyl(st, 0.008, 0.4, Vector3(0, 0.18, 0), Color("8a6a40"), Vector3.ZERO, 4)
			if EsyaModel.k38_el(st, "davul_cubugu") != null:
				st.set_meta("esya_tur", "kalem")


## Vuruşa ne kadar yakın: 1 tam vuruş anı (el deride), 0 yukarıda
static func _hit(t: float, beats: Array) -> float:
	var best := 0.0
	for b: float in beats:
		var d := fmod(t - b + CYCLE * 2.0, CYCLE)
		# Vuruştan önce 0,22 sn kalkar-iner, sonra hızla kalkar
		var k := 0.0
		if d < 0.08:
			k = 1.0 - d / 0.08
		elif d > CYCLE - 0.22:
			k = (d - (CYCLE - 0.22)) / 0.22
		best = maxf(best, k)
	return best


func _process(delta: float) -> void:
	if who == null or not is_instance_valid(who) or not who.is_visible_in_tree():
		return
	var body := _body()
	var arm_r := who.get("_arm_r") as Node3D
	var arm_l := who.get("_arm_l") as Node3D
	var el_r := who.get("_elbow_r") as Node3D
	var el_l := who.get("_elbow_l") as Node3D
	if body == null or arm_r == null or arm_l == null:
		return
	_t = fmod(_t + delta, CYCLE)
	if CALIS and not _karin:
		_karna_daya()
	var bx := body.global_transform
	var hr := _hit(_t, DUM)
	var hl := _hit(_t, TEK)
	# Sağ: tokmak sağ yüze (+x) dışarıdan iner; sol: çubuk sol yüze (-x)
	var r_hit := DRUM_C + Vector3(HALF + 0.2, 0.12, 0.05)
	var r_up := DRUM_C + Vector3(HALF + 0.28, 0.42, 0.12)
	var l_hit := DRUM_C + Vector3(-HALF - 0.18, 0.1, 0.06)
	var l_up := DRUM_C + Vector3(-HALF - 0.24, 0.32, 0.14)
	if CALIS:
		_cal(bx, arm_r, el_r, 0, TOKMAK_KALK, TOKMAK_VUR, hr)
		_cal(bx, arm_l, el_l, 1, CUBUK_KALK, CUBUK_VUR, hl)
	else:
		Rig.reach(arm_r, el_r, bx * r_up.lerp(r_hit, hr), bx.basis * Vector3(1.0, -0.6, -0.2))
		Rig.reach(arm_l, el_l, bx * l_up.lerp(l_hit, hl), bx.basis * Vector3(-1.0, -0.6, -0.2))
	# DÜM: yakındaysa duyulur
	var beat := -1
	for i in DUM.size():
		var d := fmod(_t - float(DUM[i]) + CYCLE, CYCLE)
		if d < 0.05:
			beat = i
	if beat >= 0 and beat != _dum_done:
		_dum_done = beat
		var cam := get_viewport().get_camera_3d()
		if sound and cam and cam.global_position.distance_to(who.global_position) < 22.0:
			Audio.sfx_at("davul", who, -7.0)
	elif beat < 0 and _dum_done >= 0 and fmod(_t - float(DUM[_dum_done]) + CYCLE, CYCLE) > 0.3:
		_dum_done = -1
	# TEK: ince çubuk, kısık ve tiz
	var tek := -1
	for i in TEK.size():
		if fmod(_t - float(TEK[i]) + CYCLE, CYCLE) < 0.05:
			tek = i
	if tek >= 0 and tek != _tek_done and sound:
		var kam := get_viewport().get_camera_3d()
		if kam and kam.global_position.distance_to(who.global_position) < 22.0:
			Audio.sfx_at("trampet", who, -15.0)      # ince çubuk
	_tek_done = tek


func _karna_daya() -> void:
	var gd := who.get_node_or_null("GDeri")
	if gd == null or not bool(gd.call("hazir_mi")):
		return
	_karin = true
	_c.z = clampf(float(gd.call("gobek_on", DRUM_C.y)) + 0.268, 0.33, 0.64)
	_drum.position = _c
	_kayis(gd)


## Boyun kayışı giyenin bedenine göre bükülür: halkadan göğse gergin çıkar, omzun üstünden ve ensesinden dolanır (gövdenin yandan
## dışbükey kabuğu). Tek kalıp kayış iri modelde göğsün içinden geçiyor, zayıfta havada duruyordu
const KAYIS_HALKA := Vector3(0.12, 0.222, -0.186)      # davulun ortasına göre (gövde uzayı, +x yanı)
const KAYIS_BOY := 1.7
const KAYIS_PAY := 0.006
static var _kayis_yolu := {}      # model → [halkadan enseye noktalar (+x yanı)]

func _kayis(gd: Node) -> void:
	var sb := EsyaModel.k38_el(_drum, "davul_kayisi") if EsyaModel.var_mi("esya/el/esya_davul_kayisi") else null
	if sb == null:
		return
	var ad := str(gd.get("ad"))
	if not _kayis_yolu.has(ad):
		_kayis_yolu[ad] = _kayis_olc(gd)
	var yari: Array = _kayis_yolu[ad]
	if yari.size() < 3:
		sb.queue_free()
		return
	var yol := PackedVector3Array()
	for p: Vector3 in yari:
		yol.append(p - _c)
	for i in range(yari.size() - 2, -1, -1):
		yol.append(((yari[i] as Vector3) - _c) * Vector3(-1, 1, 1))
	var eg := Curve3D.new()
	eg.bake_interval = 0.01
	for i in yol.size():
		var t := (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]) / 6.0
		eg.add_point(yol[i], -t, t)
	var boy := eg.get_baked_length()
	# Eğri boyunca çerçeve: dış yön gövdenin ekseninden (omuzun içindeki eksen) dışarı
	var ic := Vector3(0, float(yol[yari.size() - 1].y) - 0.1, -_c.z + 0.02)
	for c in sb.find_children("*", "MeshInstance3D", true, false) + ([sb] if sb is MeshInstance3D else []):
		var mi := c as MeshInstance3D
		var g := _drum.global_transform.affine_inverse() * mi.global_transform
		var yeni := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for k in v.size():
				var q := g * v[k]
				var s := clampf(q.y / KAYIS_BOY, 0.0, 1.0) * boy
				var p := eg.sample_baked(s, true)
				var y := (eg.sample_baked(minf(s + 0.02, boy), true) - eg.sample_baked(maxf(s - 0.02, 0.0), true)).normalized()
				var z := p - ic
				z = (z - y * z.dot(y)).normalized()
				var b := Basis(y.cross(z), y, z)
				v[k] = p + b * Vector3(q.x, 0.0, q.z)
				n[k] = (b * (g.basis * n[k])).normalized()
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_TANGENT] = null
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			yeni.surface_set_material(si, mi.get_active_material(si))
		mi.mesh = yeni
		mi.global_transform = _drum.global_transform


## Modelin dinlenmedeki gövdesinden (kol ve baş kemikleri hariç) kayışın +x yanındaki yolu, bebeğin gövde uzayında
func _kayis_olc(gd: Node) -> Array:
	var sk := gd.get("skel") as Skeleton3D
	var bx := _body().global_transform.affine_inverse() * sk.global_transform
	var yanlar := [PackedVector2Array(), PackedVector2Array()]      # (z, y): kayışın geçtiği şerit, iki yanda ayrı
	var arka := PackedVector3Array()
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var kem: Array[Transform3D] = []
		var al := PackedByteArray()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			var nm := sk.get_bone_name(maxi(bi, 0)).to_lower()
			al.append(0 if nm.contains("head") or nm.contains("neck") or nm.contains("arm") or nm.contains("hand") or nm.contains("jaw") else 1)
			kem.append(bx * sk.get_bone_global_rest(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var e := 0
				for j in bpv:
					if we[k * bpv + j] > we[k * bpv + e]:
						e = j
				var bg := bo[k * bpv + e]
				if al[bg] == 0:
					continue
				var w := kem[bg] * v[k]
				if w.y < DRUM_C.y:
					continue
				if absf(w.x) > 0.075 and absf(w.x) < 0.125:
					yanlar[int(w.x > 0.0)].append(Vector2(w.z, w.y))
				if absf(w.x) < 0.21 and w.z < 0.0:
					arka.append(w)
	# Sarığın sırta sarkan ucu gibi tek yanlı çıkıntı sayılmaz: çevresi kısa olan yan
	var yan := PackedVector2Array()
	var en_az := INF
	for q: PackedVector2Array in yanlar:
		var kq := Geometry2D.convex_hull(q) if q.size() > 5 else q
		var cev := 0.0
		for i in kq.size() - 1:
			cev += kq[i].distance_to(kq[i + 1])
		if q.size() > 5 and cev < en_az:
			en_az = cev
			yan = q
	if yan.is_empty():
		return []
	var d := _c + KAYIS_HALKA
	var tepe := -INF
	for p in yan:
		tepe = maxf(tepe, p.y)
	# Enseye sarkan sarık, kukuleta: kürek kemiği hizasından (dış omuz) geride kalan sayılmaz
	var sinir := [INF, INF]
	for w in arka:
		if absf(w.x) > 0.145 and w.y > tepe - 0.16 and w.y < tepe - 0.02:
			sinir[int(w.x > 0.0)] = minf(sinir[int(w.x > 0.0)], w.z)
	var geri := maxf(sinir[0], sinir[1]) - 0.015
	if geri < INF and geri < 0.0:
		var az := PackedVector2Array()
		for p in yan:
			if p.x > geri:
				az.append(p)
		yan = az
		for i in range(arka.size() - 1, -1, -1):
			if arka[i].z < geri:
				arka.remove_at(i)
	# Halkadan omzun arkasına üst kabuk
	yan.append(Vector2(d.z, d.y))
	var kb := Geometry2D.convex_hull(yan)
	kb.remove_at(kb.size() - 1)
	var i0 := 0
	for i in kb.size():
		if kb[i].distance_to(Vector2(d.z, d.y)) < 1e-4:
			i0 = i
	var yol: Array = []
	for yon: int in [1, -1]:
		yol = [Vector3(d.x, d.y, d.z)]
		for i in range(1, kb.size()):
			var p := kb[posmod(i0 + yon * i, kb.size())]
			if (p.y < d.y and i == 1) or (p.x < 0.0 and p.y < tepe - 0.07):
				break
			yol.append(Vector3(0.1, p.y, p.x))
		if yol.size() > 2:
			break
	if yol.size() < 3:
		return []
	# Kabuğun kenarları boyunca eşit aralık, dışa pay; x halkadan omza daralır
	var sik: Array = []
	var top := 0.0
	for i in yol.size() - 1:
		top += (yol[i] as Vector3).distance_to(yol[i + 1])
	var al2 := 0.0
	for i in yol.size() - 1:
		var a: Vector3 = yol[i]
		var b: Vector3 = yol[i + 1]
		var u := a.distance_to(b)
		var say := maxi(1, int(ceil(u / 0.05)))
		var dis := Vector3(0, (b - a).z, -(b - a).y).normalized()
		if dis.dot(Vector3(0, a.y - (tepe - 0.15), a.z)) < 0.0:
			dis = -dis
		for j in say:
			var p := a.lerp(b, j / float(say))
			var o := (al2 + u * j / say) / maxf(top, 0.01)
			p.x = lerpf(d.x, 0.1, smoothstep(0.0, 0.7, o))
			sik.append(p + dis * KAYIS_PAY * smoothstep(0.0, 0.1, o))
		al2 += u
	var son: Vector3 = yol[-1]
	sik.append(Vector3(0.1, son.y, son.z - KAYIS_PAY))
	# Ense: sırtın en arkası, omuz arkasından ortaya (iki yandan az çıkıntılısı)
	var zz := [INF, INF]
	for w in arka:
		if absf(absf(w.x) - 0.045) < 0.03 and absf(w.y - son.y) < 0.03:
			zz[int(w.x > 0.0)] = minf(zz[int(w.x > 0.0)], w.z)
	var z0: float = zz[0] if zz[1] == INF else (zz[1] if zz[0] == INF else maxf(zz[0], zz[1]))
	z0 = minf(z0 if z0 < INF else son.z, son.z)
	sik.append(Vector3(0.05, son.y, lerpf(son.z, z0, 0.8) - KAYIS_PAY))
	sik.append(Vector3(0.0, son.y, z0 - KAYIS_PAY * 1.5))
	return sik


## Bir el: kol ele uzanır, tokmak ya da çubuk avuçtan ucuna doğru döner (uç vuruşta deride)
func _cal(bx: Transform3D, arm: Node3D, el: Node3D, k: int, kalk: Array, vur: Array, w: float) -> void:
	var e := smoothstep(0.0, 1.0, w)
	var h := bx * (_c + (kalk[0] as Vector3).lerp(vur[0], e))
	var yk := (kalk[1] as Vector3).normalized()
	var yv := (vur[1] as Vector3).normalized()
	Rig.reach(arm, el, h, bx.basis * (KUTUP * Vector3(1.0 if k == 0 else -1.0, 1.0, 1.0)))
	var st: Node3D = _cubuk[k] as Node3D if is_instance_valid(_cubuk[k]) else null
	if st == null or not is_instance_valid(st):
		return
	var y := (bx.basis * yk.slerp(yv, e)).normalized()
	var x := (bx.basis.y - y * y.dot(bx.basis.y)).normalized()
	st.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(st.global_basis.get_scale()), h)
