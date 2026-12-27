extends Node3D
## CIVATA ve ANAHTAR: altı köşe başlı cıvata, üstünde kombine anahtar. E ile çevrilir; anahtar geri gelir gelmez basılan E iki
## tur sayılır, basılı tutulan E ağır ağır çevirir. Gevşeyince düşer, yerde sekip durur.
## Kurulum: var c := Civata.kur(ust, yer, {"tur": 4})   (yer: başın ortası, +z dışarı, y yukarı; ust'ün yerelinde)
##   her karede c.adim(delta, tut, yeni); c.gevsek(); c.sap() elin yeri; c.birak() anahtarı kaldırır, cıvata düşer
## Ayarlar: tur (kaç turda düşer), ara (anahtarın geri gelişi, sn), ritim (iki tur sayılan en geç an), agir (basılı tutunca), zemin
##   ((x, z) -> y, dünyada; verilmezse bölümün YerSor zemini, o da yoksa ışın, o da yoksa ust'ün tabanı), olcu (1 = M16), renk, sikma (true: saat yönünde sıkar)

const YerSor := preload("res://scripts/level/yer_sor.gd")
const ILERI := 0.17            # anahtarın çeviriş süresi (sn)

var tur := 4
var ara := 0.26
var ritim := 0.62
var agir := 0.85
var zemin := Callable()
var yon := 1.0
var don := 0                   # çevrilen tur
var t := 9.0                   # son çevirişten beri
var bas: Node3D
var anahtar: Node3D


static func celik(renk := Color("7d848c"), metal := 0.7, puruz := 0.42) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.metallic = metal
	m.roughness = puruz
	return m


static func kur(ust: Node3D, yer: Transform3D, ayar := {}) -> Node3D:
	var c := new()
	ust.add_child(c)
	c.transform = yer
	for a: String in ["tur", "ara", "ritim", "agir", "zemin"]:
		if ayar.has(a):
			c.set(a, ayar[a])
	c.yon = -1.0 if ayar.get("sikma", false) else 1.0
	c._yap(float(ayar.get("olcu", 1.0)), celik(ayar.get("renk", Color("7d848c"))))
	return c


func _yap(olcu: float, m: Material) -> void:
	bas = Node3D.new()
	add_child(bas)
	var pul := func(r: float, h: float, z: float, kose: int) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = h
		c.radial_segments = kose
		c.rings = 0
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		bas.add_child(mi)
		mi.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, z))
	pul.call(0.0175, 0.013, 0.0085, 6)
	pul.call(0.022, 0.003, 0.0015, 20)
	pul.call(0.0085, 0.06, -0.03, 14)
	anahtar = Node3D.new()
	add_child(anahtar)
	var kr := celik(Color("b9bfc6"), 0.85, 0.25)
	var parca := func(g: Mesh, y: Transform3D) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = g
		mi.material_override = kr
		anahtar.add_child(mi)
		mi.transform = y
	var ts := TorusMesh.new()
	ts.inner_radius = 0.0185
	ts.outer_radius = 0.032
	ts.rings = 28
	ts.ring_segments = 10
	parca.call(ts, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	var sp := CapsuleMesh.new()
	sp.radius = 0.0095
	sp.height = 0.235
	parca.call(sp, Transform3D(Basis.from_scale(Vector3(1, 1, 0.62)), Vector3(0, -0.142, 0)))
	for s: float in [-1.0, 1.0]:      # açık ağız
		var c := CapsuleMesh.new()
		c.radius = 0.008
		c.height = 0.046
		parca.call(c, Transform3D(Basis(Vector3.BACK, s * 0.42) * Basis.from_scale(Vector3(1, 1, 0.8)), Vector3(s * 0.019, -0.276, 0)))
	scale = Vector3.ONE * olcu
	_koy()


func gevsek() -> bool:
	return don >= tur


## Bir kare. Dönen: 0 bir şey olmadı, 1 bir tur, 2 ritim tuttu (iki tur), -1 erken basıldı (anahtar boşa kaydı)
func adim(delta: float, tut: bool, yeni: bool) -> int:
	t += delta
	var s := 0
	if not gevsek():
		if (yeni and t >= ara) or (tut and t >= agir):
			s = 2 if yeni and t < ritim else 1
			don = mini(tur, don + s)
			t = 0.0
			Audio.sfx("demir_kucuk", -12.5 if s == 2 else -15.5, lerpf(1.0, 1.75 + 0.12 * don if s == 2 else 1.35, 0.35))
		elif yeni:
			s = -1
			Audio.sfx("demir_kucuk", -22.5, 1.49)
	_koy()
	return s


## Son tur da bitti, anahtar durdu: artık düşebilir
func hazir() -> bool:
	return gevsek() and t >= 0.24


## Sağ elin tuttuğu yer (dünyada) ve sapın yönü
func sap() -> Array:
	var a := anahtar.global_transform
	return [a * Vector3(0, -0.20, 0), a.basis.y.normalized()]


func _koy() -> void:
	var ileri := clampf(t / ILERI, 0.0, 1.0)
	var geri := clampf((t - ILERI) / (ara - ILERI), 0.0, 1.0)
	var ac := 1.0 - pow(1.0 - ileri, 2.0) - geri
	if t > 5.0:
		ac = 0.0
	var d := (don - 1.0 + ileri) if t < 5.0 and don > 0 else float(don)
	bas.transform = Transform3D(Basis(Vector3.BACK, d * yon), Vector3(0, 0, d * 0.009 * yon))
	anahtar.transform = Transform3D(Basis(Vector3.BACK, 0.55 + ac * yon), Vector3(0, 0, d * 0.009 * yon + 0.0085))


## Anahtar kalkar, cıvata yere düşer (ust'ün altında kalır)
func birak() -> void:
	var ust := get_parent() as Node3D
	var c := bas
	c.reparent(ust, true)
	queue_free()
	var ilk := c.position
	var son := ilk + Vector3(randf_range(-0.12, 0.12), 0, 0) + (transform.basis.z * Vector3(1, 0, 1)).normalized() * 0.30
	var kalin := 0.018 * scale.x
	var yere := func(p: Vector3) -> Vector3:
		var g := ust.to_global(p)
		# ışın cıvatanın hizasından iner; zemin bulunmazsa kurulduğu düğümün tabanı
		g.y = YerSor.y(ust, zemin, g - Vector3(0, 1.2, 0), minf(ust.global_position.y, g.y)) + kalin
		return ust.to_local(g)
	son = yere.call(son)
	var dur: Vector3 = yere.call(Vector3(son.x + 0.10, ilk.y, son.z + 0.12))      # sekip durduğu yer: kaidenin kenarında havada kalmasın
	var tw := c.create_tween()
	var sure := sqrt(maxf(ilk.y - son.y, 0.1) * 2.0 / 9.8)
	tw.tween_method(func(k: float) -> void:
		c.position = Vector3(lerpf(ilk.x, son.x, k), lerpf(ilk.y, son.y, k * k), lerpf(ilk.z, son.z, k))
		c.rotation = Vector3(k * 9.0, 0, k * 4.0), 0.0, 1.0, sure)
	tw.tween_callback(func() -> void: Audio.sfx("land_pot", -16.0, 2.1))
	tw.tween_method(func(k: float) -> void:
		c.position = son.lerp(dur, k) + Vector3(0, 0.09 * sin(PI * k), 0)
		c.rotation = Vector3(PI / 2.0, k * 7.0, 0), 0.0, 1.0, 0.24)
	tw.tween_callback(func() -> void: Audio.sfx("land_pot", -21.0, 2.4))
