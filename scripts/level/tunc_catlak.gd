extends RefCounted
## Soğutulmayan tunç namlunun çatlağı (32o ve 20o'nun büyük topu: LandWalls.build_great_gun, "Pivot" düğümü): namlunun iki
## yanında zikzak iz; yeniyken içi kor gibi, sonra kararır. Oyuncunun durduğu yere en yakın boyda açılır, görüş oraya yaklaşır.
## Sonraki atışta çatlaktan alev kaçar, top yeniden doldurulurken de tüter.
##   const TuncCatlak := preload("res://scripts/level/tunc_catlak.gd")
##   await TuncCatlak.an(self, gun, k, player)      # çatlama anı: ses, buhar, iz; oyuncu ona döner
##   TuncCatlak.sizdir(self, gun, k)                # atışta çatlaktan alev, ardından duman
##   TuncCatlak.tuter(self, yer, 1.8, 2.5)          # süreli duman
const NAMLU_R := 1.07          # modelin yüzeyi okunamazsa
const BOY := 1.7               # çatlağın boyu (m)
const UC := 2.4                # ortası namlunun ortasından en çok bu kadar uzakta (ağız ve dip dışında)
const ACI := 62.0              # tepeden yana (derece): göz hizasından, yandan da arkadan da görünür
const TUTME := 13.0            # atıştan sonra çatlaktan duman (sn)


static func pivot(gun: Node3D) -> Node3D:
	return gun.find_child("Pivot", true, false) as Node3D


## k'ıncı çatlağın ortası (dünya); yan: -1 sol, 1 sağ
static func yer(gun: Node3D, k: int, yan: float) -> Vector3:
	var pv := pivot(gun)
	var d: Dictionary = pv.get_meta("catlaklar", {}) if pv else {}
	if d.has(k):
		return pv.global_transform * (d[k][0 if yan < 0.0 else 1] as Vector3)
	return gun.global_position + Vector3(0, 1.8, 0)


## Namlunun z0..z1 arasındaki üçgenleri (pivotun yerelinde)
static func _tunc(pv: Node3D, z0: float, z1: float) -> PackedVector3Array:
	var cikan := PackedVector3Array()
	var ters := pv.global_transform.affine_inverse()
	for m: MeshInstance3D in pv.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.has_meta("catlak") or not m.is_visible_in_tree():
			continue
		var f := (ters * m.global_transform) * m.mesh.get_faces()
		for i in range(0, f.size() - 2, 3):
			var a := f[i].z
			var b := f[i + 1].z
			var c := f[i + 2].z
			if maxf(a, maxf(b, c)) > z0 and minf(a, minf(b, c)) < z1:
				cikan.append(f[i])
				cikan.append(f[i + 1])
				cikan.append(f[i + 2])
	return cikan


## Eksenden `yon`a bakınca tuncun dış yüzü (çatlak eski silindirin yarıçapına çiziliyor, modelin içinde kalıyordu)
static func _yuzey(uc: PackedVector3Array, yon: Vector3, z: float) -> Vector3:
	var dis := yon * 1.7 + Vector3(0, 0, z)
	var ic := Vector3(0, 0, z)
	var en := 0.0
	for i in range(0, uc.size() - 2, 3):
		var p: Variant = Geometry3D.segment_intersects_triangle(dis, ic, uc[i], uc[i + 1], uc[i + 2])
		if p != null:
			en = maxf(en, ((p as Vector3) - ic).length())
	return ic + yon * ((en if en > 0.4 else NAMLU_R) + 0.006)


## Kılcal çatlak: içi ıslak kalmış ince, kırık bir çizgi ve çevresinde kuruyan nem
static func _kilcal(pv: Node3D, noktalar: Array, yan: float, rng: RandomNumberGenerator) -> void:
	var yol: Array = []
	for i in noktalar.size() - 1:
		for j in 5:
			var p := (noktalar[i] as Vector3).lerp(noktalar[i + 1], j / 5.0)
			var dis := (p * Vector3(1, 1, 0)).normalized()
			yol.append(p + (Vector3.BACK * rng.randf_range(-0.012, 0.012) + dis.cross(Vector3.BACK) * rng.randf_range(-0.014, 0.014)) * (0.0 if j == 0 else 1.0) + dis * 0.004)
	yol.append((noktalar[-1] as Vector3))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var koyu := Color(0.045, 0.045, 0.035)
	var kesit := func(i: int) -> Array:
		var p: Vector3 = yol[i]
		var dis := (p * Vector3(1, 1, 0)).normalized()
		var en := dis.cross(((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)).normalized())
		var u := float(i) / (yol.size() - 1)
		var w := 0.0022 * sqrt(sin(PI * clampf(u, 0.02, 0.98))) * (1.0 + 0.45 * sin(i * 2.3)) + 0.0006
		var nem := (0.034 + 0.014 * sin(i * 1.7) + 0.01 * sin(i * 0.6)) * sin(PI * clampf(u, 0.03, 0.97))
		return [[p - en * (w + nem), Color(koyu, 0.0), dis], [p - en * w * 1.6, Color(koyu, 0.5), dis], [p - en * w, Color(koyu, 0.95), dis], [p + en * w, Color(koyu, 0.95), dis],
			[p + en * w * 1.6, Color(koyu, 0.5), dis], [p + en * (w + nem), Color(koyu, 0.0), dis]]
	for i in yol.size() - 1:
		var a: Array = kesit.call(i)
		var b: Array = kesit.call(i + 1)
		for k in 5:
			for v: Array in [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1]]:
				st.set_color(v[1])
				st.set_normal(v[2])
				st.add_vertex(v[0])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # göğün parlaması koyu çizgiyi açık griye çeviriyordu
	var mi := MeshInstance3D.new()
	mi.name = "Kilcal_Catlak"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("catlak", true)
	mi.set_meta("yan", yan)
	pv.add_child(mi)


## orta: çatlağın boy ortası (pivotun yerel z'si). kilcal: 34o'da kolonyanın içinde ıslak kaldığı ince çizgi (kor ve kalınlık yok)
static func ciz(gun: Node3D, k: int, orta := -1.2, yeni := true, kilcal := false) -> void:
	var pv := pivot(gun)
	if pv == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0a0806")
	mat.roughness = 1.0
	if yeni:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.36, 0.08)
		mat.emission_energy_multiplier = 4.0
		pv.create_tween().tween_property(mat, "emission_energy_multiplier", 0.0, 12.0).set_ease(Tween.EASE_IN)
	orta = clampf(orta, -UC, UC)
	var uc := _tunc(pv, orta - BOY * 0.5 - 0.3, orta + BOY * 0.5 + 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20 + k
	var ortalar := [Vector3.ZERO, Vector3.ZERO]
	for yan: float in [-1.0, 1.0]:
		var z := orta - BOY * 0.5
		var a := deg_to_rad(ACI - 8.0 + 9.0 * k)
		var p := _yuzey(uc, Vector3(sin(a) * yan, cos(a), 0), z)
		var noktalar := [p]
		for i in 9:
			a += rng.randf_range(0.07, 0.16) * (1.0 if i % 2 == 0 else -0.8)
			z += BOY / 9.0 * rng.randf_range(0.85, 1.15)
			var q := _yuzey(uc, Vector3(sin(a) * yan, cos(a), 0), z)
			if i == 4:
				ortalar[0 if yan < 0.0 else 1] = q
			if kilcal:
				noktalar.append(q)
				p = q
				continue
			var s := Props.box(pv, Vector3(0.075 * (1.0 - absf(i - 4.0) / 6.0), 0.03, p.distance_to(q) + 0.03), Vector3.ZERO, Color.BLACK)
			var dis := ((p + q) * Vector3(0.5, 0.5, 0)).normalized()
			s.transform = Transform3D(Basis.looking_at(q - p, dis), (p + q) * 0.5)
			s.material_override = mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.set_meta("catlak", true)
			p = q
		if kilcal:
			_kilcal(pv, noktalar, yan, rng)
	var d: Dictionary = pv.get_meta("catlaklar", {})
	d[k] = ortalar
	pv.set_meta("catlaklar", d)


static func an(host: Node3D, gun: Node3D, k: int, player: Player) -> void:
	var pv := pivot(gun)
	var bana := pv.to_local(player.global_position) if pv else Vector3.ZERO
	var yan := 1.0 if bana.x >= 0.0 else -1.0
	ciz(gun, k, bana.z)
	Audio.sfx("demir", 2.5, 1.24)
	Audio.sfx("kick_metal", -2.0, 0.6)
	Fx.trauma(0.32)
	var y := yer(gun, k, yan)
	Vfx.sparks(host, y, 2.0)
	for i in 3:
		Vfx.steam(host, y + Vector3(0, 0.5, -0.5 + 0.5 * i), false, 1.0)
	if GameState.autotest:
		return
	# Görüş çatlağa döner ve yaklaşır: birkaç metre öteden de okunur
	player._fov_to(clampf(4.0 / maxf(1.0, player.camera.global_position.distance_to(y)), 0.45, 0.85), 0.45)
	await Stage.oyuncu_don(player, y, 0.35)
	await host.get_tree().create_timer(1.5, false).timeout
	if is_instance_valid(player):
		player._fov_to(1.0, 0.4)


## Süreli duman: `sn` tüter, söner, silinir (Vfx.smoke_wisp kendi başına hiç sönmez: soğutma boyunca her saniye bir tane daha
## ekleniyor, top bölüm sonuna dek tütüyordu)
static func tuter(host: Node3D, at: Vector3, boy: float, sn: float) -> void:
	var d := Vfx.smoke_wisp(host, at, boy)
	var t := d.create_tween()
	t.tween_interval(sn)
	t.tween_callback(func() -> void: d.emitting = false)
	t.tween_interval(d.lifetime + 0.2)
	t.tween_callback(d.queue_free)


## Atışta her çatlaktan alev kaçar; sonra tüter: oyuncu doldurmaya döndüğünde de görür
static func sizdir(host: Node3D, gun: Node3D, adet: int) -> void:
	for k in adet:
		for yan: float in [-1.0, 1.0]:
			var y := yer(gun, k, yan)
			Vfx.explosion(host, y, 0.16)
			tuter(host, y + Vector3(0, 0.05, 0), 1.6, TUTME)
