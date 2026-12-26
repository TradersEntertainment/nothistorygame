extends RefCounted
## Bölüm 11'in gece ordugâhı: Tolga'nın bıraktığı izler (tarayıcı onlardan geçerek dolar), kaçanın çadır arkasına giden yolu,
## kapalı pazar, şapkaya konan tavuk. class_name YOK: preload ile.

const Iz := preload("res://scripts/level/zemin_iz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")


## İzler: kapıdan Tolga'ya giden yolda lastik taban izi, kartvizit, peşindeki hayvanın izi. yerler: üç nokta, son: Tolga'nın yeri.
## Dönüş: [[düğüm, ad anahtarı, alt anahtarı], …]; düğümün altında parlayacak ağ var
static func izler(kok: Node3D, yerler: Array, son: Vector3, tavuk: bool) -> Array:
	var hf := func(x: float, z: float) -> float: return CampDay.height(x, z)
	var out: Array = []
	var ayak: Array = []
	var hayvan: Array = []
	for i in yerler.size():
		var p: Vector3 = yerler[i]
		var q: Vector3 = yerler[i + 1] if i + 1 < yerler.size() else son
		var d := ((q - p) * Vector3(1, 0, 1)).normalized()
		Iz.yuru(ayak, [p - d * 1.3, p + d * (1.6 if i != 1 else 0.9)], 0, 1120 + i, 1.0)
		var n := Node3D.new()
		n.name = "Iz%d" % i
		kok.add_child(n)
		n.global_position = Vector3(p.x, CampDay.height(p.x, p.z), p.z)
		match i:
			1:
				# Kartvizit çamura basılmış: 9 cm'lik kart gece görülmez, hafif kalkık durur
				var k := Handover.card_model("sigorta")
				k.scale = Vector3.ONE * 1.35
				k.rotation = Vector3(0.22, 0.7, 0.1)
				k.position = Vector3(0, 0.035, 0)
				n.add_child(k)
				out.append([n, "UI_CH11_IZ_KART", "UI_CH11_IZ_KART_ALT"])
			2:
				var yan := Vector3(-d.z, 0, d.x) * 0.5
				Iz.yuru(hayvan, [p - d * 1.5 + yan, p + d * 1.6 + yan], 2 if tavuk else 1, 1131, 1.0)
				out.append([n, "UI_CH11_IZ_TAVUK" if tavuk else "UI_CH11_IZ_KECI", "UI_CH11_IZ_HAYVAN_ALT"])
			_:
				out.append([n, "UI_CH11_IZ_TABAN", "UI_CH11_IZ_TABAN_ALT"])
	ayak.append_array(hayvan)
	Iz.izler(kok, ayak, Vector3(0.3, 0.8, -0.5).normalized(), hf)
	return out


## Bakan gözle nokta arasında çadır var mı (yandan geçen ışın sayılmaz)
static func ortulu(cadirlar: Array, goz: Vector3, p: Vector3) -> bool:
	var a := Vector2(goz.x, goz.z)
	var b := Vector2(p.x, p.z)
	for c: Node3D in cadirlar:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var m := Vector2(c.global_position.x, c.global_position.z)
		var y := Geometry2D.get_closest_point_to_segment(m, a, b)
		if y.distance_to(m) < float(c.get_meta("yaricap", 1.8)) * 0.75 and y.distance_to(a) > 0.5 and y.distance_to(b) > 0.4:
			return true
	return false


## Kaçanın yolu: en yakın uygun çadırın yanı, sonra arkası. goz: kovalayan; uzak: yanına gidilmeyecek yerler
static func kacis(cadirlar: Array, bas: Vector3, goz: Vector3, uzak: Array) -> Array:
	var en := INF
	var yol: Array = []
	var ters := ((bas - goz) * Vector3(1, 0, 1)).normalized()
	for c: Node3D in cadirlar:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var m := c.global_position
		var d := Vector2(m.x - bas.x, m.z - bas.z).length()
		if d < 7.0 or d > 34.0 or uzak.any(func(u: Vector3) -> bool: return u.distance_to(m) < 15.0):
			continue
		var r := float(c.get_meta("yaricap", 1.8))
		var yon := ((m - bas) * Vector3(1, 0, 1)).normalized()
		var puan := d - 6.0 * yon.dot(ters)
		if puan < en:
			en = puan
			var bak := ((m - goz) * Vector3(1, 0, 1)).normalized()
			var yan := Vector3(-bak.z, 0, bak.x)
			if yan.dot(bas - m) < 0.0:
				yan = -yan
			yol = [m + yan * (r + 1.0) - bak * 0.4, m + bak * (r + 1.1)]
	if yol.is_empty():
		yol = [bas + ters * 9.0, bas + ters * 22.0]
	return yol


## Gece pazar kapalıdır: satıcılar ve müşteriler gitmiş, mallar örtülmüş; tezgâhın dibinde bir bekçi oturur
static func pazar_kapat(day: Node3D) -> void:
	for n in day.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		if n.has_meta("crowd_spec") and mm != null and mm.instance_count > 0:
			var o := (n as Node3D).to_global(mm.get_instance_transform(0).origin)
			if absf(o.x) < 9.6 and o.z > 15.4 and o.z < 18.6:
				(n as Node3D).visible = false
	for n in day.get_children():
		if not n is Node3D:
			continue
		var ad := String(n.name)
		var p := (n as Node3D).position
		if ad.begins_with("PazarMal") or p.y > 0.8 and p.y < 1.3 and absf(p.x) < 9.4 and p.z > 16.3 and p.z < 17.7:
			(n as Node3D).visible = false
	var bez := [Color("a89a7c"), Color("8f866c"), Color("b0a184"), Color("9a8b6c"), Color("a3987e")]
	for i in 5:
		Mutfak.ortu(day, Vector3(-8.0 + i * 4.0, 0.9, 17.0), Vector2(2.2, 0.95), bez[i], 1140 + i)
	var b := Person.new({"coat": Color("6a5a44"), "pants": Color("3a2a1e"), "hat": "turban", "beard": true, "mustache": true})
	b.set_meta("gderi_tip", "osm_isci")
	b.set_meta("no_talk", true)
	b.set_meta("no_chat", true)
	day.add_child(b)
	b.position = Vector3(-6.1, CampDay.height(-6.1, 16.2), 16.2)
	b.rotation.y = PI * 0.92
	b.set_activity("sit_ground")


## Niko'nun tavuğu Nihat'ın şapkasında: kameraya bağlı; siperin ucu ve tavuğun ayakları, kuyruğu kadrajın üst kenarında.
## Dönen düğümün yeri her karede salla() ile oynar
static func sapkada(cam: Camera3D, hen: Chicken) -> Node3D:
	var n := Node3D.new()
	n.name = "SapkadaTavuk"
	cam.add_child(n)
	var siper := Props.cyl(n, 0.205, 0.012, Vector3(0, 0.178, -0.06), Color("2e2e34"), Vector3.ZERO, 40)
	siper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if hen.get_parent():
		hen.get_parent().remove_child(hen)
	n.add_child(hen)
	hen._ah = null           # zemine uyum yok: şapkada
	hen.position = Vector3(0.03, 0.172, -0.33)
	hen.rotation = Vector3(-0.18, 2.5, 0.0)
	hen.scale = Vector3.ONE * 0.8
	return n


static func salla(n: Node3D, t: float, hiz: float) -> void:
	var k := clampf(hiz / 5.0, 0.0, 1.0)
	n.position = Vector3(0, sin(t * 11.0) * 0.010 * k + sin(t * 2.1) * 0.002, 0)
	n.rotation.z = sin(t * 5.5) * 0.05 * k + sin(t * 1.3) * 0.012
	for c in n.get_children():
		if c is Chicken:
			(c as Chicken).flapping = k > 0.75
