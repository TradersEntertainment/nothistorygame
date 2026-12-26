class_name DoorScenes
extends RefCounted
## Zaman Bürosu kapılarının ardındaki minyatür sahneler. Kullanıcı: "kapılardan içeride önemli olayları ufakça izlesek
## bizim grafiklerle"; 26 Aralık: "bu odaları iyileştir blender ile çalışırsın". Aynı sahnelerin küçüğü salondaki sarmalda döner.
## Sahne yerel ekseni: +z izleyiciye (koridora), x sahnenin genişliği, y kaidenin üstünden yukarı.


## Pişmiş dioramalar. Yapan: C:/oyun/arac/buro_kapi
## (kit.py + y<yıl>.py). Ağ, iskelet ve döngü glb'de; güneş, gölge ve gök ışığı dokuya pişmiş, gölgelendirici ışıksız.
## "sabit"/"ot"/figürler tek dokuyu paylaşır; "fon" oyuncunun göz yüksekliğinden çizilmiş uzak manzaradır (yalnız kapıda).
const KLASOR := "res://assets/models/buro_kapi/"
const DOSYA := {"MÖ 2560": "mo2560", "MÖ 776": "mo776", "MÖ 44": "mo44"}


static func _malzeme(yol: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(KLASOR + "kapi.gdshader")
	m.set_shader_parameter("doku", load(yol))
	return m


static func build(year: String, st: Node3D) -> void:
	var ad: String = DOSYA.get(year, year)
	if not ResourceLoader.exists(KLASOR + ad + ".glb"):
		push_warning("Kapı dioraması yok: " + year)
		return
	var kapi := st.scale.x > 0.6      # salondaki sarmalda küçültülmüş hâli durur: orada fon ve kasa yok
	var d := (load(KLASOR + ad + ".glb") as PackedScene).instantiate() as Node3D
	var m := _malzeme(KLASOR + ad + "_doku.jpg")
	for n: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if kapi:
			n.lod_bias = 64.0      # kapıda sade ağa düşmesin: fonun izdüşümü bükülüyordu
		if n.name.begins_with("fon"):
			n.visible = kapi
			if kapi:
				n.material_override = _malzeme(KLASOR + ad + "_fon.jpg")
		else:
			n.material_override = m
	st.add_child(d)
	if kapi and ResourceLoader.exists(KLASOR + "kasa.glb"):
		var k := (load(KLASOR + "kasa.glb") as PackedScene).instantiate() as Node3D
		for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var km := StandardMaterial3D.new()
			km.albedo_texture = load(KLASOR + "kasa_doku.jpg")
			km.roughness = 0.55
			n.material_override = km
		st.add_child(k)
	for p: AnimationPlayer in d.find_children("*", "AnimationPlayer", true, false):
		var l := p.get_animation_list()
		if l.is_empty():
			continue
		p.get_animation(l[0]).loop_mode = Animation.LOOP_LINEAR
		p.play(l[0])
		p.seek(randf() * p.current_animation_length, true)
		p.pause()
		# Yalnız bakılırken oynar: yirmi kapı ve sarmaldaki yirmi küçük kopya boşuna iskelet hesaplamasın
		var z := Timer.new()
		z.wait_time = 0.35 + randf() * 0.1
		z.autostart = true
		st.add_child(z)
		z.timeout.connect(_uyan.bind(st, p, 7.0 if kapi else 4.5))


static func _uyan(st: Node3D, p: AnimationPlayer, uzak: float) -> void:
	var c := st.get_viewport().get_camera_3d()
	var v := (st.global_position - c.global_position) if c else Vector3.INF
	var oyna := c != null and v.length() < uzak and (v.length() < 1.5 or v.normalized().dot(-c.global_basis.z) > 0.2)
	if oyna and not p.is_playing():
		p.play()
	elif not oyna and p.is_playing():
		p.pause()


# ---------------------------------------------------------------- kapının kendisi (kanat.py): oymalı kanat, pervaz, mine yıl levhası

const SIRA: Array[String] = ["MÖ 2560", "MÖ 776", "MÖ 44", "1215", "1347", "1453", "1455", "1492", "1517", "1687", "1769", "1789",
	"1815", "1903", "1914", "1945", "1969", "1989", "2026", "2150"]


static func kanat_var() -> bool:
	return ResourceLoader.exists(KLASOR + "kanat.glb") and ResourceLoader.exists(KLASOR + "pervaz.glb") and ResourceLoader.exists(KLASOR + "levha.jpg")


static func _isikli(yol: String, pur: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(KLASOR + yol)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = pur
	m.metallic = metal
	return m


## Açıklığın koridor yüzündeki oymalı kasa; yer: duvar yüzünde, açıklığın ortası, zemin
static func pervaz(kok: Node3D, side: int, yer: Vector3) -> void:
	var p := (load(KLASOR + "pervaz.glb") as PackedScene).instantiate() as Node3D
	p.position = yer
	p.rotation.y = PI if side > 0 else 0.0
	for n: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		n.material_override = _isikli("pervaz_doku.jpg", 0.5)
	kok.add_child(p)


## Kanat: kök menteşe düğümü, kanat -z'ye uzanır. Yıl iki yüzde de mine levhada (dokudan: yandan bakınca tırtıklanmaz)
static func kanat(mentese: Node3D, year: String) -> void:
	var k := (load(KLASOR + "kanat.glb") as PackedScene).instantiate() as Node3D
	for p: AnimationPlayer in k.find_children("*", "AnimationPlayer", true, false):
		p.queue_free()
	var ahsap := _isikli("kanat_doku.jpg", 0.5)
	var pirinc := _isikli("kanat_doku.jpg", 0.34, 0.45)
	for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		n.material_override = pirinc if n.name.begins_with("pirinc") else ahsap
	mentese.add_child(k)
	var i := maxi(SIRA.find(year), 0)
	var lm := _isikli("levha.jpg", 0.28)
	lm.uv1_scale = Vector3(0.25, 0.2, 1.0)
	lm.uv1_offset = Vector3(0.25 * (i % 4), 0.2 * floorf(i / 4.0), 0.0)
	for s: float in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.382, 0.152)
		q.mesh = qm
		q.material_override = lm
		q.position = Vector3(s * 0.0245, 1.6325, -0.5)
		q.rotation.y = s * PI * 0.5
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mentese.add_child(q)
