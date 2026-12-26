extends RefCounted
## YERE EĞİLİP İTME: kişi yerdeki yüke (kalas, sandık, kütük) belden eğilir, iki eli yükün üstünde kalır; yük kalkınca doğrulur.
## Kurulum: her karede  var kay := YereIt.sur(kisi, nokta, dt)  (nokta: ellerin duracağı yer, dünyada); bitince YereIt.birak(kisi)
##   Dönen kayma, ellerin noktaya gelmesi için kişinin yerine eklenir. Kişinin yönünü ve yerini çağıran verir (yüzü yüke dönük).
## Ayarlar: aşağıdaki sayılar. Eğim avucun ölçülen yüksekliğinden bulunur, kişinin boyuna göre ayar istemez.

const EGIK := 1.25             # belin en büyük eğimi (rad), kalçanın en çok alçalması (m)
const COK := 0.3
const KOL := Vector2(-0.9, 0.05)      # üst kolun açısı: ayakta öne, eğilince aşağı (rad)
const HIZ := 7.0               # eğimin avuçla nokta arasındaki farka uyuşu (1/sn) ve en hızlı eğilme (tam eğim, 1/sn)
const HIZ_EN := 2.4
const KAY_EN := 0.45           # yerine eklenen en büyük kayma (m)
const DOGRUL := 0.45           # bırakınca doğrulma (sn)


static func sur(kisi: Node3D, nokta: Vector3, dt: float) -> Vector3:
	var rig = kisi.get("rig")
	if rig == null:
		return Vector3.ZERO
	rig.activity = "push"
	var u := float(kisi.get_meta("yere_it", 0.0))
	var kay: Vector3 = kisi.get_meta("yere_it_kay", Vector3.ZERO)
	var av := _avuc(kisi)
	if av == Vector3.INF:      # modelsiz kişi: ölçü yok, yüksekliğe göre eğilir
		u = move_toward(u, clampf(1.1 - (nokta.y - kisi.global_position.y), 0.0, 1.0), dt * 2.0)
	else:
		u = clampf(u + clampf((av.y - nokta.y) * minf(HIZ * dt, 0.7), -HIZ_EN * dt, HIZ_EN * dt), 0.0, 1.0)
		var f := nokta - av
		f.y = 0.0
		kay = (kay + f * minf(dt * 4.0, 0.5)).limit_length(KAY_EN)
	kisi.set_meta("yere_it", u)
	kisi.set_meta("yere_it_kay", kay)
	_yaz(rig, u)
	return kay


static func birak(kisi: Node3D) -> void:
	var rig = kisi.get("rig")
	if rig == null or not kisi.has_meta("yere_it"):
		return
	var u := float(kisi.get_meta("yere_it"))
	kisi.remove_meta("yere_it")
	kisi.remove_meta("yere_it_kay")
	var tw := kisi.create_tween()
	tw.tween_method(func(v: float) -> void:
		if not kisi.has_meta("yere_it"):      # bu arada yeniden eğildiyse karışmaz
			_yaz(rig, v, false), u, 0.0, DOGRUL * maxf(u, 0.1)).set_trans(Tween.TRANS_SINE)


static func _yaz(rig, u: float, kol := true) -> void:
	rig.bel_egim = EGIK * u
	rig.bel_cok = COK * u * u
	if kol:
		for a: Node3D in [rig.arm_r, rig.arm_l]:
			if a:
				a.rotation.x = lerpf(KOL.x, KOL.y, u)


## İki avucun ortası (giyilen modelden, son çizilen kare)
static func _avuc(kisi: Node3D) -> Vector3:
	var g := kisi.get_node_or_null("GDeri")
	if g == null or not g.has_method("avuc"):
		return Vector3.INF
	var r: Vector3 = (g.avuc("r") as Array)[1]
	var l: Vector3 = (g.avuc("l") as Array)[1]
	return (r + l) * 0.5 if r.is_finite() and l.is_finite() else Vector3.INF
