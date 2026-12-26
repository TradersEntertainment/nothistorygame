extends RefCounted
## OK UÇUŞU: yaydan çıkan ok kavis çizer, hedefe saplanır (duvar, toprak, kalkan) ya da suya dalar; istenirse önce düşeceği yerde halka daralır.
##   const OkUcusu := preload("res://scripts/combat/ok_ucusu.gd")
##   OkUcusu.at(self, okcu_eli, hedef, {"halka": 1.1, "su": su_kotu, "vurdu": func(yer: Vector3) -> void: …})
## kaynak: Vector3, Node3D ya da Callable() -> Vector3 (ok çıktığı anda okunur). Kendi başına yaşar ve silinir; ayarlar AYAR tablosunda.

const AYAR := {
	"gecik": 0.0,                # yaydan çıkmadan önce (sn)
	"hiz": 36.0,                 # m/sn; uçuş 0,35-1,5 sn arasında kalır
	"sure": 0.0,                 # verilirse uçuş tam bu kadar sürer
	"yay": -1.0,                 # kavisin tepesi (m); eksi: uzaklığa göre
	"gomme": 0.12,               # ucu bu kadar gömülür (m)
	"kalir": 20.0,               # saplı kalma süresi (sn)
	"halka": 0.0,                # >0: hedefte bu sürede daralan uyarı halkası; halka kapanırken ok düşer
	"halka_r": 1.3,
	"halka_renk": Color(1.0, 0.35, 0.25, 0.8),
	"su": INF,                   # su yüzünün kotu: verilirse ok suya girer, kabarcık bırakıp batar
	"dalis": 1.3,                # suda gittiği yol (m)
	"ses": "whoosh_fly", "ses_db": -9.0, "ses_sans": 1.0,
	"vur_ses": "pick_tap", "vur_db": -5.0,
	"toz": 0.3,
	"vurdu": Callable(),         # (yer: Vector3): ok değdiği anda
}
const UC := 0.515                # ağın ucu +z yönünde bu kadar ileride


static func at(host: Node3D, kaynak: Variant, hedef: Vector3, p_ayar := {}) -> Node3D:
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	var su: float = a["su"]
	if su != INF:
		hedef.y = su
	var ok := MeshInstance3D.new()
	ok.name = "Ok"
	ok.mesh = Assault.arrow_mesh()
	ok.material_override = Crowd.material()
	ok.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ok.visible = false
	host.add_child(ok)
	var ilk := _yer(kaynak, hedef)
	var sure: float = a["sure"]
	if sure <= 0.0:
		sure = clampf(ilk.distance_to(hedef) / float(a["hiz"]), 0.35, 1.5)
	var gecik: float = a["gecik"]
	if float(a["halka"]) > 0.0:
		halka(host, hedef, float(a["halka"]), a)
		gecik = maxf(gecik, float(a["halka"]) - sure)
	var yol := {"q": ilk, "yon": Vector3.DOWN}
	var tw := ok.create_tween()
	tw.tween_interval(maxf(0.01, gecik))
	tw.tween_callback(func() -> void:
		yol["q"] = _yer(kaynak, hedef)
		if randf() < float(a["ses_sans"]):
			Audio.sfx_at(a["ses"], ok, float(a["ses_db"]), randf_range(1.1, 1.4)))
	var tepe: float = a["yay"]
	if tepe < 0.0:
		tepe = clampf(ilk.distance_to(hedef) * 0.07, 0.5, 3.0)
	var nokta := func(t: float) -> Vector3:
		return (yol["q"] as Vector3).lerp(hedef, t) + Vector3(0, tepe * 4.0 * t * (1.0 - t), 0)
	tw.tween_method(func(t: float) -> void:
		var yon: Vector3 = (nokta.call(minf(1.0, t + 0.02)) as Vector3) - (nokta.call(maxf(0.0, t - 0.02)) as Vector3)
		if yon.length() > 0.001:
			yol["yon"] = yon.normalized()
		ok.visible = true
		_koy(ok, nokta.call(t), yol["yon"], float(a["gomme"]) if t >= 1.0 else 0.0), 0.0, 1.0, sure)
	tw.tween_callback(func() -> void:
		if su == INF:
			if float(a["toz"]) > 0.0:
				Vfx.dust(host, hedef, float(a["toz"]))
			Audio.sfx_at(a["vur_ses"], ok, float(a["vur_db"]), 1.8)
		else:
			Vfx.water_drops(host, hedef, su, 10, 2.6)
			Vfx.water_ring(host, hedef, su, 0.2, 1.5, 1.1, 0.6)
			Vfx.bubbles(host, hedef + (yol["yon"] as Vector3) * float(a["dalis"]) * 0.6, 0.9, 0.9, 14)
			Audio.sfx_at("splash", ok, -14.0, 1.35)
		if (a["vurdu"] as Callable).is_valid():
			(a["vurdu"] as Callable).call(hedef))
	if su == INF:
		tw.tween_interval(float(a["kalir"]))
	else:
		# Suda hızı kesilir, bir an asılı kalır, sonra ağır ağır batar
		tw.tween_method(func(t: float) -> void: _koy(ok, hedef + (yol["yon"] as Vector3) * float(a["dalis"]) * t, yol["yon"], 0.0), 0.0, 1.0, 0.4) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
		tw.tween_property(ok, "position:y", -2.2, 2.6).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(ok.queue_free)
	return ok


## Uyarı halkası: hedefte sn saniyede daralır (tek başına da çağrılır)
static func halka(host: Node3D, yer: Vector3, sn: float, p_ayar := {}) -> MeshInstance3D:
	var a := (AYAR as Dictionary).merged(p_ayar, true)
	var n := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.1
	tm.rings = 40
	tm.ring_segments = 4
	n.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = a["halka_renk"]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	# İçinde duranın gözüne değen kenarı ekranı boydan boya kırmızı bir levhayla kapatmasın
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.35
	m.distance_fade_max_distance = 1.3
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r: float = a["halka_r"]
	n.scale = Vector3(r, 0.15, r)
	host.add_child(n)
	n.global_position = Vector3(yer.x, (float(a["su"]) if float(a["su"]) != INF else yer.y) + 0.06, yer.z)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(r * 0.25, 0.15, r * 0.25), sn)
	tw.tween_callback(n.queue_free)
	return n


static func _yer(k: Variant, hedef: Vector3) -> Vector3:
	if k is Vector3:
		return k
	if k is Callable:
		return (k as Callable).call() if (k as Callable).is_valid() else hedef + Vector3(0, 8, 0)
	return (k as Node3D).global_position if is_instance_valid(k) else hedef + Vector3(0, 8, 0)


static func _koy(ok: Node3D, uc: Vector3, yon: Vector3, gomme: float) -> void:
	ok.global_transform = Transform3D(Basis.looking_at(-yon, Vector3.UP if absf(yon.y) < 0.95 else Vector3.RIGHT), uc - yon * (UC - gomme))
