class_name Yikim
extends Node3D
## GEDİK: surun vurulan dilimi, 4 aşama (oyundaki level/sur_yikim.gd ile aynı sıra): 0 sağlam · 1 dişler ve üst sıra · 2 yüz taşı dökük,
## beline kadar inmiş · 3 gedik, önünde moloz yamacı. Ağlar pişmiş settedir (gedik_0..3); burada aşama değişir ve taşlar dökülür:
## vur(asama, yer): o aşamada düşen taşlar yerinden kopup iner (tek MultiMesh; fizik motoru yok).

const DUSEN := 72

var saha: Saha
var asama := 0
var _en := 4.0            # pişmiş gediğin yarı eni (m)
var _mm: MultiMesh
var _tas: Array = []      # [konum, hız, dönüş, açısal hız, boy, bekle, durdu]
var _aktif := false


func kur(s: Saha) -> void:
	saha = s
	position = Vector3(s.hedef.x, 0, 0)
	_en = s.t["gedik_yari_en"]
	_goster(0)
	var o := Orgu.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	o.kaya(Vector3.ZERO, 1.0, rng, Orgu.ton(1.0), Rect2(0.07, 0.36, 0.24, 0.14))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = o.ag(Malzeme.dunya("res://doku/tas.jpg", Color(0.98, 0.95, 0.90), 2.0, 0.62))
	_mm.instance_count = DUSEN
	for i in DUSEN:
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.custom_aabb = AABB(Vector3(-30, -12, 5), Vector3(60, 40, 45))
	add_child(mi)


func _goster(a: int) -> void:
	asama = a
	saha.asama = a
	saha.set_.asama("gedik", a)


## Isıtma: bütün aşamalar birden çizilir
func hepsi() -> void:
	saha.set_.asama_hepsi("gedik")


# ------------------------------------------------------------------ biçim
## Bir sütunun bu aşamada kalan üst sınırı (m); x gediğin ortasından
func kalan(x: float, a: int) -> float:
	var h: float = saha.sur["dis_h"]
	var u := absf(x) / _en
	var tirtik := sin(x * 2.7) * 0.28 + sin(x * 6.1 + 1.0) * 0.22
	if u >= 1.0:
		return h + 1.2
	match a:
		0: return h + 1.2
		1: return h - 1.6 + u * 1.6 + tirtik
		2: return h * 0.45 + pow(u, 1.6) * h * 0.5 + tirtik
	return 0.6 + pow(clampf((u - 0.55) / 0.45, 0.0, 1.0), 1.2) * h * 0.8 + tirtik


## Dünya x'inde şu an duran yükseklik (gülle buradan geçer mi)
func kalan_simdi(x: float) -> float:
	var u := x - position.x
	return kalan(u, asama) if absf(u) < _en else 99.0


# ------------------------------------------------------------------ yıkılma
## Aşamayı değiştirir ve düşen taşları salar. yer: güllenin vurduğu nokta (dünya)
func vur(yeni: int, yer: Vector3) -> void:
	var eski := asama
	_goster(clampi(yeni, 0, 3))
	if asama <= eski:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + asama
	_tas.clear()
	var on: float = saha.sur["dis_z"][1]
	var en: float = _en * [0.0, 0.8, 0.95, 1.05][asama]
	var deneme := 0
	while _tas.size() < DUSEN and deneme < 900:
		deneme += 1
		var x := rng.randf_range(-en, en)
		var ust := kalan(x, eski)
		var alt := kalan(x, asama)
		var yuz := rng.randf() < 0.45      # bir kısmı yüzden dökülür
		var y := rng.randf_range(alt, ust) if not yuz else rng.randf_range(maxf(alt - 5.0, -2.0), alt)
		if not yuz and ust - alt < 0.3:
			continue
		var uz := Vector2(x - (yer.x - position.x), y - yer.y).length()
		var it := 9.0 / (1.0 + uz * 0.55)
		var h := Vector3(rng.randf_range(-2.4, 2.4) + (x - yer.x + position.x) * 0.5, rng.randf_range(0.2, 2.2) + it * rng.randf_range(0.3, 0.9), rng.randf_range(1.2, 3.4) + it * rng.randf_range(0.5, 1.3))
		var bek := clampf(uz * 0.055 + rng.randf() * 0.18, 0.0, 0.9)
		_tas.append([Vector3(x, y, on - rng.randf_range(0.0, 0.8)), h, Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), Vector3(rng.randf_range(-7, 7), rng.randf_range(-5, 5), rng.randf_range(-7, 7)),
			rng.randf_range(0.35, 0.95), bek, 0])
		var tugla := rng.randf() < 0.22      # tuğla sırasından kopan parça: küçük, kızıl
		if tugla:
			_tas[-1][4] = rng.randf_range(0.22, 0.42)
		_mm.set_instance_color(_tas.size() - 1, (Color(1.05, 0.52, 0.40) if tugla else Color(1.0, 0.97, 0.90)) * rng.randf_range(0.8, 1.2))
	_aktif = true


## Baştaki aşamaya sessizce geçer (adım atlama, geri sarma)
func kur_asama(a: int) -> void:
	_goster(a)
	for i in DUSEN:
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_aktif = false


## Taşın duracağı yer. Hendek duvarı gibi dik yerde yükselti ızgarası iki yakanın ortasını verir, taş havada asılı kalırdı: orada dibe iner
func _taban(x: float, z: float) -> float:
	var h := saha.zemin_y(x, z)
	var en_az := h
	for q: Vector2 in [Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7)]:
		en_az = minf(en_az, saha.zemin_y(x + q.x, z + q.y))
	return en_az if h - en_az > 1.3 else h


func _process(dt: float) -> void:
	if not _aktif:
		return
	var suren := false
	for i in _tas.size():
		var t: Array = _tas[i]
		if t[6] >= 2:
			continue
		suren = true
		if t[5] > 0.0:
			t[5] -= dt
		else:
			t[1].y -= 11.0 * dt
			t[0] += t[1] * dt
			var w: Vector3 = t[3]
			if w.length() > 0.01:
				t[2] = Basis(w.normalized(), w.length() * dt) * (t[2] as Basis)
			var yer: float = _taban(position.x + t[0].x, t[0].z) + t[4] * 0.28
			if t[0].y < yer:
				t[0].y = yer
				if t[6] == 0 and t[1].y < -3.0:
					t[1] = Vector3(t[1].x * 0.45, -t[1].y * 0.24, t[1].z * 0.5)
					t[3] *= 0.5
					t[6] = 1
				else:
					t[6] = 2
		_mm.set_instance_transform(i, Transform3D((t[2] as Basis).scaled(Vector3.ONE * t[4]), t[0]))
	_aktif = suren
