extends RefCounted
## Soğutulmayan tunç namlunun çatlağı (20o ve 32o'nun büyük topu: LandWalls.build_great_gun, "Pivot" düğümü): namlunun iki
## omzunda kıl payı zikzak iz; yeniyken içi kor gibi, sonra kararır. Sonraki atışta çatlaktan duman sızar.
##   const TuncCatlak := preload("res://scripts/level/tunc_catlak.gd")
##   await TuncCatlak.an(self, gun, k, player)      # çatlama anı: ses, buhar, iz; oyuncu ona döner
##   TuncCatlak.sizdir(self, gun, k)                # atışta çatlaktan duman
const NAMLU_R := 1.07
const ON_Z := -2.9
const ARA_Z := 1.5


static func pivot(gun: Node3D) -> Node3D:
	return gun.find_child("Pivot", true, false) as Node3D


## k'ıncı çatlağın ortası (dünya); yan: -1 sol, 1 sağ
static func yer(gun: Node3D, k: int, yan: float) -> Vector3:
	var pv := pivot(gun)
	return pv.global_transform * Vector3(0.75 * yan, 0.75, ON_Z + 0.8 + k * ARA_Z) if pv else gun.global_position + Vector3(0, 1.8, 0)


static func ciz(gun: Node3D, k: int, yeni := true) -> void:
	var pv := pivot(gun)
	if pv == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("0a0806")
	mat.roughness = 1.0
	if yeni:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.36, 0.08)
		mat.emission_energy_multiplier = 3.0
		pv.create_tween().tween_property(mat, "emission_energy_multiplier", 0.0, 9.0).set_ease(Tween.EASE_IN)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20 + k
	for yan: float in [-1.0, 1.0]:
		var z := ON_Z + k * ARA_Z
		var a := deg_to_rad(38.0 + 10.0 * k)
		for i in 9:
			var a2 := a + rng.randf_range(0.05, 0.13) * (1.0 if i % 2 == 0 else -0.8)
			var z2 := z + rng.randf_range(0.14, 0.24)
			var p := Vector3(sin(a) * yan, cos(a), 0) * NAMLU_R + Vector3(0, 0, z)
			var q := Vector3(sin(a2) * yan, cos(a2), 0) * NAMLU_R + Vector3(0, 0, z2)
			var s := Props.box(pv, Vector3(0.05 * (1.0 - absf(i - 4.0) / 6.5), 0.03, p.distance_to(q) + 0.02), Vector3.ZERO, Color.BLACK)
			var dis := ((p + q) * Vector3(0.5, 0.5, 0)).normalized()
			s.transform = Transform3D(Basis.looking_at(q - p, dis), (p + q) * 0.5)
			s.material_override = mat
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.set_meta("catlak", true)
			a = a2
			z = z2


static func an(host: Node3D, gun: Node3D, k: int, player: Player) -> void:
	ciz(gun, k)
	Audio.sfx("demir", 2.5, 1.24)
	Audio.sfx("kick_metal", -2.0, 0.6)
	Fx.trauma(0.32)
	for i in 3:
		Vfx.steam(host, gun.global_position + Vector3([-0.8, 0.8, 0.0][i], 2.4, -2.4 + 0.6 * i), false, 1.4)
	if GameState.autotest:
		return
	var pv := pivot(gun)
	var yan := 1.0 if pv != null and pv.to_local(player.global_position).x >= 0.0 else -1.0
	await Stage.oyuncu_don(player, yer(gun, k, yan), 0.3)
	await host.get_tree().create_timer(1.1, false).timeout


## Atışta çatlaktan duman ve kıvılcım sızar, birkaç saniye tüter
static func sizdir(host: Node3D, gun: Node3D, adet: int) -> void:
	for k in adet:
		for yan: float in [-1.0, 1.0]:
			var y := yer(gun, k, yan)
			Vfx.explosion(host, y, 0.16)
			for i in 3:
				host.get_tree().create_timer(0.15 + i * 0.8, false).timeout.connect(func() -> void:
					if is_instance_valid(gun) and gun.is_inside_tree():
						Vfx.smoke_wisp(host, y + Vector3(0, 0.1, 0), 1.3))
