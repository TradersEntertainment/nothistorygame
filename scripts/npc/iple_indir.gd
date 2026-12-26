extends Node3D
## Kişiyi iple indirir: ilmek koltuk altından dolanır, ip kenarın üstünden geçip oyuncunun iki yumruğuna gergin gider, kişi iki eliyle
## ipi tutar, ayakları boşlukta sallanır; bırakılınca ip düşüp ayakucuna yığılır.
## Kur: var ip := IpleIndir.kur(sahne, kisi, {"oyuncu": player, "kenar": Vector3(..), "disa": Vector3(-1, 0, 0)})
##      her karede ip.tik(dt, salıyor_mu) · yere varınca ip.birak() · hemen kaldırmak için ip.kaldir()
##      Kendi başına: IpleIndir.kur(sahne, kisi, {"ust": Vector3(..), "hedef": Vector3(..), "sure": 6.0}); varınca indi yayılır
## Ayar: oyuncu ya da ust (ipin bağlı olduğu nokta) · kenar, disa (ipin sürtündüğü kenar ve dışarı yönü) · r, renk (ip) ·
##      hedef, sure · olcu (göğsün eni ve derinliği, çocuğa oranla; verilmezse kişinin modelinden ölçülür)

signal indi

const IP_R := 0.012
const IP_RENK := Color("a08a5a")
const EL_HIZ := 7.0            # el değiştirme hızı
const EL_BOY := 0.03
const EL_ON := Vector3(-0.035, -0.15, -0.66)       # oyuncunun yumrukları, kameranın yerelinde: ikisi de kadrajda
const EL_ARKA := Vector3(0.05, -0.215, -0.49)
const IP_UCU := Vector3(0.1, -0.3, 0.16)           # geride kalan uç
const TUTUS := [0.08, 0.2]     # kişinin iki eli düğümden ne kadar yukarıda
## Bacakların salınımı: [duruş (kalça), duruş (diz), gecikme]
const BACAK := [[-0.34, 0.62, 0.0], [-0.14, 0.42, 2.1]]
const SALINIM := 3.1
const DUSUS := 1.9             # ipin düşüp yığılması (sn)
## İlmek: göğsün çevresi, Spine02 kemiğinin ekseninde (çocuk modelinden ölçüldü; önden başlar, 15°'de bir)
const ILMEK: Array[Vector3] = [Vector3(0.005, 0.037, -0.117), Vector3(-0.035, 0.038, -0.112), Vector3(-0.063, 0.038, -0.102),
	Vector3(-0.088, 0.037, -0.091), Vector3(-0.112, 0.034, -0.069), Vector3(-0.130, 0.031, -0.043), Vector3(-0.145, 0.026, -0.005),
	Vector3(-0.152, 0.024, 0.031), Vector3(-0.145, 0.024, 0.062), Vector3(-0.124, 0.024, 0.086), Vector3(-0.093, 0.023, 0.106),
	Vector3(-0.050, 0.021, 0.119), Vector3(0.000, 0.019, 0.125), Vector3(0.042, 0.017, 0.122), Vector3(0.082, 0.014, 0.112),
	Vector3(0.121, 0.011, 0.098), Vector3(0.147, 0.010, 0.080), Vector3(0.159, 0.008, 0.046), Vector3(0.155, 0.010, 0.004),
	Vector3(0.140, 0.016, -0.041), Vector3(0.113, 0.024, -0.078), Vector3(0.076, 0.031, -0.105), Vector3(0.042, 0.034, -0.114)]
const DUGUM := Vector3(-0.03, 0.045, -0.142)      # göğsün önünde
const KEMIK := "Spine02"
const GOGUS := Vector2(0.262, 0.245)      # ILMEK'in ölçüldüğü göğsün eni ve derinliği
const KEMIKSIZ := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.005, 0.985, 0.005))      # iskelet yoksa

var kisi: Person
var oyuncu: Player
var ust := Vector3.INF
var kenar := Vector3.INF
var disa := Vector3.ZERO
var r := IP_R
var olcu := Vector3.ONE
var ip: MeshInstance3D        # düğümden ellere çıkan ip
var ilmek: Node3D

var _renk := IP_RENK
var _hedef := Vector3.INF
var _bas := Vector3.ZERO
var _sure := 0.0
var _t := 0.0
var _faz := 0.0
var _el: Array = [Vector3(0.03, 1.1, 0.19), Vector3(0.03, 1.24, 0.2)]      # kişinin ipi tuttuğu yerler (kendi yerelinde)
var _bacak: Tween
var _iskelet: Skeleton3D
var _olc_kendi := true
var _dusen: Array = []         # bırakılan ipin ilk çizgisi
var _dus_t := 0.0


static func kur(host: Node3D, k: Person, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/npc/iple_indir.gd").new()
	n.kisi = k
	n.oyuncu = ayar.get("oyuncu")
	n.ust = ayar.get("ust", Vector3.INF)
	n.kenar = ayar.get("kenar", Vector3.INF)
	n.disa = (ayar.get("disa", Vector3.ZERO) as Vector3).normalized()
	n.r = float(ayar.get("r", IP_R))
	var o: Vector2 = ayar.get("olcu", Vector2.ZERO)
	n._olc_kendi = o == Vector2.ZERO
	n.olcu = Vector3(o.x, 1.0, o.y) if o != Vector2.ZERO else Vector3.ONE
	n._renk = ayar.get("renk", IP_RENK)
	n._hedef = ayar.get("hedef", Vector3.INF)
	n._sure = float(ayar.get("sure", 0.0))
	host.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	n._bagla()
	return n


func _bagla() -> void:
	_bas = kisi.global_position
	ip = Stage.rope(self, Vector3.ZERO, Vector3.UP, 0.0, r, _renk)
	ilmek = Node3D.new()
	kisi.add_child(ilmek)
	ilmek.transform = _gogus()
	_ilmek_kur()
	kisi.set_meta("no_ground", true)      # ayağı boşlukta: bacağı aşağıdaki salınımdan
	Stage.grip_hold(kisi, kisi, _el, -1.0, 0.0, {"r": r})
	var rg := kisi.rig
	if rg == null or Stage.fast():
		return
	_bacak = kisi.create_tween().set_loops()
	_bacak.tween_method(func(t: float) -> void:
		var k := 0
		for b: Array in [[rg.leg_l, rg.knee_l], [rg.leg_r, rg.knee_r]]:
			if is_instance_valid(b[0]):
				(b[0] as Node3D).rotation.x = float(BACAK[k][0]) + 0.09 * sin(t + float(BACAK[k][2]))
			if is_instance_valid(b[1]):
				(b[1] as Node3D).rotation.x = float(BACAK[k][1]) + 0.12 * sin(t + float(BACAK[k][2]) - 0.8)
			k += 1, 0.0, TAU, SALINIM)


## İlmek ve düğüm, göğsün ölçüsüne göre
func _ilmek_kur() -> void:
	for c in ilmek.get_children():
		c.queue_free()
	var cev: Array = []
	for n: Vector3 in ILMEK:
		cev.append(n * olcu + Vector3(n.x, 0, n.z).normalized() * r)
	# Düğümden çıkar, göğsü dolanır, düğüme döner; üstünde iki dar sarım
	var d := DUGUM * olcu
	var tur: Array = [d]
	tur.append_array(cev.slice(2))
	tur.append(cev[0])
	tur.append(d + Vector3(0.004, -0.004, 0.0))
	Stage.rope_to(Stage.rope(ilmek, Vector3.ZERO, Vector3.UP, 0.0, r, _renk), tur)
	var sarim: Array = []
	for i in 25:
		var a := i / 24.0 * TAU * 2.0
		sarim.append(d + Vector3(cos(a) * r * 1.7, -r * 1.4 + r * 2.6 * i / 24.0, sin(a) * r * 1.7))
	Stage.rope_to(Stage.rope(ilmek, Vector3.ZERO, Vector3.UP, 0.0, r * 0.85, _renk), sarim)


func _process(dt: float) -> void:
	if _sure <= 0.0 or _hedef == Vector3.INF or not is_instance_valid(kisi) or not is_instance_valid(ip):
		return
	_t = minf(1.0, _t + dt / _sure)
	kisi.global_position = _bas.lerp(_hedef, _t)
	tik(dt, true)
	if _t >= 1.0:
		_sure = 0.0
		birak()
		indi.emit()


## Her kare: ip düğümden kenara, oradan oyuncunun iki yumruğuna (ya da bağlı olduğu noktaya) gergin. salar: eller sırayla ileri verir
func tik(dt: float, salar: bool) -> void:
	if not is_instance_valid(ip) or not is_instance_valid(kisi):
		return
	var g := _gogus()
	ilmek.transform = g
	var dugum := kisi.to_global(g * (DUGUM * olcu))
	var uc: Array = [ust]
	if is_instance_valid(oyuncu):
		if salar:
			_faz += dt * EL_HIZ
		var kay := sin(_faz) * EL_BOY
		var sol := EL_ON - Vector3(0, 0, kay)
		var sag := EL_ARKA + Vector3(0, 0, kay)
		oyuncu.iki_tut(sol, sol - sag, sag, sol - sag)
		uc = [_yumruk(oyuncu.free_hand, sol), _yumruk(oyuncu.hand, sag), oyuncu.camera.to_global(sag + IP_UCU)]
	var pts: Array = [dugum]
	if kenar != Vector3.INF and disa != Vector3.ZERO:      # ip kenarın içinden geçmez, üstünde kırılır
		var ka := ((uc[0] as Vector3) - kenar).dot(disa) - r
		var kd := (dugum - kenar).dot(disa) - r
		if ka < 0.0 and kd > 0.0:
			var q := (uc[0] as Vector3).lerp(dugum, ka / (ka - kd))
			if q.y < kenar.y + r:
				pts.append(Vector3(q.x, kenar.y + r, q.z))
	pts.append_array(uc)
	var yon: Vector3 = kisi.global_transform.basis.inverse() * ((pts[1] as Vector3) - dugum).normalized()
	var dl := kisi.to_local(dugum)
	for i in 2:
		_el[i] = dl + yon * float(TUTUS[i])
	Stage.rope_to(ip, pts)


## Yere vardı: oyuncu ipi bırakır, ip kenardan aşağı düşüp kişinin ayakucuna yığılır
func birak() -> void:
	_coz()
	if not is_instance_valid(ip) or Stage.fast():
		return
	var son := ust
	if kenar != Vector3.INF:
		son = Vector3(0, 0.12, 0) - disa * 0.055 + kenar
	elif is_instance_valid(oyuncu):
		son = oyuncu.camera.to_global(EL_ON)
	_dusen = Stage.sag_points((ip.get_meta("rope_pts") as Array)[0], son, 0.0, 14)
	_dus_t = 0.0
	if not get_tree().process_frame.is_connected(_dus):
		get_tree().process_frame.connect(_dus)


## Bırakıldıktan sonra: ip düşer, ilmek kişinin göğsünde kalır. Kare başında okunur: serbest kişinin iskeleti karenin sonunda
## yerine oturuyor, ortasında okununca halka göğsün 20 cm yanında duruyordu
func _dus() -> void:
	if not is_inside_tree() or not is_instance_valid(kisi) or not is_instance_valid(ip) or not is_instance_valid(ilmek):
		return
	ilmek.transform = _gogus()
	if _dus_t > DUSUS or get_tree().paused:
		return
	_dus_t += get_process_delta_time()
	var t := _dus_t
	var d := kisi.to_global(ilmek.transform * (DUGUM * olcu))
	var ps: Array = []
	for i in _dusen.size():
		var u := float(i) / (_dusen.size() - 1)
		var p: Vector3 = _dusen[i] + disa * u * minf(t, 0.8) * 0.9
		p.y -= 4.9 * t * t
		# Yerdeki yığın: düğümden sarkan uç, sonra ayakucunda iki halka
		var yer := kisi.global_position - disa * 0.42 + Vector3(cos(u * 11.0) * 0.17, r, sin(u * 11.0) * 0.17)
		var k := minf(u * 3.0, 1.0)
		var sark := lerpf(d.y, yer.y, k)
		if p.y <= sark:
			p = Vector3(lerpf(d.x, yer.x, k), sark, lerpf(d.z, yer.z, k))
		ps.append(p if i > 0 else d)
	Stage.rope_to(ip, ps)


func kaldir() -> void:
	_coz()
	if is_instance_valid(ilmek):
		ilmek.queue_free()
	if is_inside_tree():
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(ilmek) and not ilmek.is_queued_for_deletion():
		ilmek.queue_free()


func _coz() -> void:
	if is_instance_valid(oyuncu):
		oyuncu.release_both()
	if _bacak:
		_bacak.kill()
		_bacak = null
	if is_instance_valid(kisi):
		Stage.grip_release(kisi)
		if kisi.has_meta("no_ground"):
			kisi.remove_meta("no_ground")


static var _olculen := {}

## Göğsün boyu modelden: koltuk altı hizasında göğüs kemiğine bağlı köşelerin eni ve derinliği (model başına bir kez)
func _olc() -> Vector3:
	for mi: MeshInstance3D in kisi.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null or mi.get_node_or_null(mi.skeleton) != _iskelet:
			continue
		if _olculen.has(mi.mesh):
			return _olculen[mi.mesh]
		var bi := -1
		for b in mi.skin.get_bind_count():
			if mi.skin.get_bind_name(b) == KEMIK or mi.skin.get_bind_bone(b) == _iskelet.find_bone(KEMIK):
				bi = b
		if bi < 0:
			continue
		var bag := mi.skin.get_bind_pose(bi).scaled(Vector3.ONE * _iskelet.global_basis.get_scale().x / kisi.global_basis.get_scale().x)
		var mn := Vector3.INF
		var mx := -Vector3.INF
		for sf in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(sf)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var kat := bo.size() / maxi(1, v.size())
			for i in v.size():
				var c := bag * v[i]
				if c.y < -0.02 or c.y > 0.065:
					continue
				for j in kat:
					if bo[i * kat + j] == bi and w[i * kat + j] >= 0.35:
						mn = mn.min(c)
						mx = mx.max(c)
		if mx.x > mn.x:
			var en := clampf((mx.x - mn.x) / GOGUS.x, 0.8, 1.6)
			var o := Vector3(en, 1.0, clampf((mx.z - mn.z) / GOGUS.y, 0.8, en))      # sırttaki sadak, çanta derinliği büyütmez
			_olculen[mi.mesh] = o
			return o
	return Vector3.ONE


## Göğüs kemiğinin kişinin yerelindeki yeri (ilmek gövdeyle birlikte oynar)
func _gogus() -> Transform3D:
	if not is_instance_valid(_iskelet):
		for s: Skeleton3D in kisi.find_children("*", "Skeleton3D", true, false):
			if s.find_bone(KEMIK) >= 0:
				_iskelet = s
		if is_instance_valid(_iskelet) and _olc_kendi:      # model sonradan giyilebilir: ilmek o zaman göğse göre kurulur
			olcu = _olc()
			if is_instance_valid(ilmek) and ilmek.get_child_count() > 0 and not olcu.is_equal_approx(Vector3.ONE):
				_ilmek_kur()
	if not is_instance_valid(_iskelet):
		return KEMIKSIZ
	var t := kisi.global_transform.affine_inverse() * _iskelet.global_transform * _iskelet.get_bone_global_pose(_iskelet.find_bone(KEMIK))
	t.basis = t.basis.orthonormalized()
	return t


## Yumruğun içi: el henüz görünmüyorsa gideceği yer
func _yumruk(n: Node3D, p: Vector3) -> Vector3:
	return n.global_transform * Player.YUMRUK if is_instance_valid(n) and n.is_visible_in_tree() else oyuncu.camera.to_global(p)
