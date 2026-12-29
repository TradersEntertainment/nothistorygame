class_name Oyuncu
extends Node3D
## OYUNCU: tek kamera, birkaç kip. "serbest": yürür (fizik motoru yok; dikdörtgen sınır ve engel daireleri). Öbür kiplerde kamerayı
## adım sürer: kamera(f, sn) → f(dt) her karede dünya duruşunu verir, geçiş yumuşaktır. Sarsıntı ve görüş darbesi Efekt'ten gelir.

var a: Dictionary
var saha: Saha
var girdi: Girdi
var efekt: Efekt
var ses: Ses
var kam: Camera3D
var el: El
var yer := Vector3.ZERO           # ayak (dünya)
var bas_yon := 0.0                # radyan
var bas_egim := 0.0
var agir := false                 # gülle taşırken yavaş
var kilit := false                # yürüyemez, bakabilir
var engeller: Array = []          # [Vector2 merkez, Vector2 yarı boy, dönüş] kutular (dünya x-z)
var hiz := 0.0
var _f: Callable
var _gec_t := 1.0
var _gec_sn := 0.45
var _gec_bas := Transform3D.IDENTITY
var _faz := 0.0
var _adim := 0.0
var _gur := FastNoiseLite.new()
var _t := 0.0
var _itme := Vector3.ZERO
var fov := 0.0                    # adımın istediği görüş açısı (0: olağan)
var uzan := Vector3.ZERO          # yürürken gözün ek kayması (dünya): namlunun üstüne uzanma, yere sinme
var _fov := 0.0
var salinim := 0.0                # koşu sallantısı 0..1 (gece hücumu): baş iki yana yatar, omuzlar gider gelir
var adim_sesi := "adim"


func kur(ayar: Dictionary, s: Saha, g: Girdi, e: Efekt, se: Ses) -> void:
	a = ayar
	saha = s
	girdi = g
	efekt = e
	ses = se
	kam = Camera3D.new()
	kam.fov = a["fov"]
	_fov = a["fov"]
	kam.near = 0.08
	kam.far = 900.0
	add_child(kam)
	el = El.new()
	kam.add_child(el)
	el.kur()
	kam.make_current()
	_gur.frequency = 0.9
	_gur.noise_type = FastNoiseLite.TYPE_SIMPLEX
	process_priority = 10


func isinla(p: Vector3, bakilan: Vector3) -> void:
	yer = p
	bak(bakilan)


func bak(p: Vector3) -> void:
	var d := p - (yer + Vector3(0, a["goz"], 0))
	bas_yon = atan2(-d.x, -d.z)
	bas_egim = atan2(d.y, Vector2(d.x, d.z).length())


func goz() -> Vector3:
	return yer + Vector3(0, a["goz"], 0)


## Kamerayı bir işleve verir; boş Callable: serbest yürüyüşe döner
func kamera(f: Callable, sn := 0.45) -> void:
	_gec_bas = _son_durus
	_f = f
	_gec_t = 0.0
	_gec_sn = maxf(sn, 0.001)


func serbest(sn := 0.45) -> void:
	kamera(Callable(), sn)


func it(v: Vector3) -> void:
	_itme = v


var _son_durus := Transform3D.IDENTITY

func _process(dt: float) -> void:
	var gdt := dt / maxf(Engine.time_scale, 0.05)
	_t += gdt
	hiz = 0.0
	Figuran.goz = yer
	if not _f.is_valid():
		var f: float = a["fare"]
		bas_yon -= deg_to_rad(girdi.bakis.x * f)
		bas_egim = clampf(bas_egim - deg_to_rad(girdi.bakis.y * f), -1.35, 1.35)
		if not kilit:
			_yuru(dt)
	if _itme.length() > 0.02:
		yer = _it(yer, _itme * dt)
		_itme = _itme.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * dt))
	var d: Transform3D
	if _f.is_valid():
		d = _f.call(dt)
	else:
		d = Transform3D(Basis.from_euler(Vector3(bas_egim, bas_yon, 0)), goz() + uzan + Vector3(0, absf(sin(_faz)) * 0.045 - 0.02, 0) * clampf(hiz / 3.0, 0.0, 1.0))
		if salinim > 0.0:
			var k := salinim * clampf(hiz / 5.0, 0.0, 1.0)
			d.basis = d.basis * Basis.from_euler(Vector3(absf(sin(_faz)) * -0.016, sin(_faz) * 0.012, sin(_faz) * 0.020) * k)
			d.origin += d.basis * Vector3(sin(_faz) * 0.05, absf(sin(_faz)) * 0.055 - 0.03, 0.0) * k
	if _gec_t < 1.0:
		_gec_t = minf(1.0, _gec_t + gdt / _gec_sn)
		d = _gec_bas.interpolate_with(d, smoothstep(0.0, 1.0, _gec_t))
	_son_durus = d
	var s := efekt.sars * efekt.sars
	if s > 0.0001:
		var x := _t * 26.0
		d.basis = d.basis * Basis.from_euler(Vector3(_gur.get_noise_2d(x, 0.0) * 0.085, _gur.get_noise_2d(0.0, x) * 0.075, _gur.get_noise_2d(x, x) * 0.11) * s)
		d.origin += d.basis * Vector3(_gur.get_noise_2d(x, 40.0), _gur.get_noise_2d(40.0, x), 0) * 0.22 * s
	kam.global_transform = d
	_fov = lerpf(_fov, fov if fov > 0.0 else float(a["fov"]), 1.0 - exp(-7.0 * gdt))
	kam.fov = _fov + efekt.fov_ek
	el.yuruyus(hiz, dt)


func _yuru(dt: float) -> void:
	var v := girdi.yon
	if v.length_squared() < 0.01:
		return
	v = v.limit_length(1.0)
	var h: float = a["kos"] if girdi.basili("kos") and not agir else a["hiz"]
	if agir:
		h *= float(a["agir"])
	var d := Basis(Vector3.UP, bas_yon) * Vector3(v.x, 0, -v.y) * h
	var eski := yer
	yer = _it(yer, d * dt)
	hiz = (yer - eski).length() / maxf(dt, 0.0001)
	_faz += hiz * dt * 1.9
	_adim += hiz * dt
	if _adim > (1.55 if h > 4.0 else 1.25):
		_adim = 0.0
		ses.cal(adim_sesi, -17.0 + 6.0 * salinim, 0.9 if agir else 1.0)


func _it(p: Vector3, d: Vector3) -> Vector3:
	var q := p + d
	var s: Array = a["sinir"]
	q.x = clampf(q.x, saha.top_yeri.x + s[0], saha.top_yeri.x + s[1])
	q.z = clampf(q.z, saha.top_yeri.z + s[2], saha.top_yeri.z + s[3])
	for e: Array in engeller:      # kutu engel: en yakın kenardan dışarı kayar
		var y := (Vector2(q.x, q.z) - (e[0] as Vector2)).rotated(-float(e[2]))
		var k: Vector2 = (e[1] as Vector2) + Vector2(0.30, 0.30)
		if absf(y.x) < k.x and absf(y.y) < k.y:
			if k.x - absf(y.x) < k.y - absf(y.y):
				y.x = k.x * (1.0 if y.x >= 0.0 else -1.0)
			else:
				y.y = k.y * (1.0 if y.y >= 0.0 else -1.0)
				y.x += _dolan(e, k, y, d)
			var g := y.rotated(float(e[2])) + (e[0] as Vector2)
			q.x = g.x
			q.z = g.y
	q = Figuran.it(q)      # kişilerin içinden geçilmez
	q.y = saha.zemin_y(q.x, q.z)
	return q


## Adım "dolan" verdiyse (0..1): engelin yüzüne yüklenen oyuncu orada kalmaz, yakın ucuna doğru kayıp yanından geçer
func _dolan(e: Array, k: Vector2, y: Vector2, d: Vector3) -> float:
	var g: float = a.get("dolan", 0.0)
	var h := Vector2(d.x, d.z).rotated(-float(e[2]))
	if g <= 0.0 or absf(h.y) < absf(h.x):
		return 0.0
	var yn := 1.0 if y.x >= 0.0 else -1.0
	var s: Array = a["sinir"]
	var uc := Vector2(k.x * yn, y.y).rotated(float(e[2])) + (e[0] as Vector2) - Vector2(saha.top_yeri.x, saha.top_yeri.z)
	if uc.x < s[0] or uc.x > s[1]:      # o uç sahanın dışında: öbür yandan
		yn = -yn
	return yn * g * h.length()
