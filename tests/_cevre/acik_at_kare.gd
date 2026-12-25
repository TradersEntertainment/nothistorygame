extends Node
## Binilebilir atın kareleri: bölümün içinde düz bir yer bulur, at ve bağlama yeri kurar, bindirir, sürer; oyuncunun gözünden
## ve dışarıdan çeker, kapatır.
##   ET=at_kare SURE=700 bash C:/oyun/arac/kapak.sh 43o --bekle=20 --kodbekle=500 --kod='var n = load("res://tests/_cevre/acik_at_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Çıktı: C:/oyun/kare/kapak/at_*.jpg
const Binek := preload("res://scripts/acikdunya/binek.gd")

var ch: Node
var pl: Player
var hud
var kam: Camera3D
var at


func sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kaydet(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/at_%s.jpg" % ad, 0.92)
	print("KAPAK at_%s hiz=%.1f %s goz=%.2f yer=%s fps=%d" % [ad, at.hiz(), at.yuruyus(), pl.eye_height, at.yer(), Engine.get_frames_per_second()])


func goz(ad: String, egim := 0.0, yan := 0.0, yazi := false) -> void:
	pl.camera.current = true
	if at.binili():
		pl.rotation.y = at.yon() + PI + yan
		at._tas_yazilan = at._tas1
	pl.camera.rotation.x = egim
	if hud:
		hud.visible = yazi
	await sn(0.3)
	await kaydet(ad)


func dis(ad: String, c: Vector3, b: Vector3, fov := 50.0) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	if hud:
		hud.visible = false
	await sn(0.35)
	await kaydet(ad)
	pl.camera.current = true


## Gözün ve atın gövdesinin inip kalkması (m): 1,2 sn boyunca en az, en çok
func salla(ad: String, ms := 1200) -> void:
	var g := Vector2(9, -9)
	var e := Vector2(9, -9)
	var b := Time.get_ticks_msec()
	var n := 0
	while Time.get_ticks_msec() - b < ms:
		await get_tree().process_frame
		n += 1
		var y: float = pl.camera.global_position.y - at.at.global_position.y
		var z: float = (at._gov.transform * at._gov.goz).y
		g = Vector2(minf(g.x, y), maxf(g.y, y))
		e = Vector2(minf(e.x, z), maxf(e.y, z))
	print("KARE sallanti %s: goz %.3f m, eyer %.3f m, %d kare, hiz %.1f, kosu %s" % [ad, g.y - g.x, e.y - e.x, n, at.hiz(), at.at._hm._ks])


func tus(e: String, b: bool) -> void:
	if b:
		Input.action_press(e)
	else:
		Input.action_release(e)


func birak() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump"]:
		Input.action_release(a)


## Görünen ağlardan doluluk (katısı olmayan levha, direk, davul da sayılır): 0,5 m'lik göz → yükseklik dilimleri (25 cm, bit).
## Zemin de kendi diliminde durur; şerit seçerken yalnız yerel zeminin üstündeki dilimlere bakılır, eğimli yer dolu sayılmaz.
var _taban := 0.0

func _bit(y0: float, y1: float) -> int:
	var a := clampi(int(floorf((y0 - _taban) * 4.0)), 0, 62)
	var b := clampi(int(floorf((y1 - _taban) * 4.0)), 0, 62)
	return ((1 << (b - a + 1)) - 1) << a if b - a < 62 else -1


func doluluk(o: Vector3, r: float) -> Dictionary:
	var D := {}
	var say := 0
	_taban = o.y - 5.0
	for n in pl.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree() or at.at.is_ancestor_of(n) or pl.is_ancestor_of(n):
			continue
		var l: Array = []
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			l = [[(n as MeshInstance3D).mesh, (n as Node3D).global_transform]]
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				l.append([mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i)])
		for e: Array in l:
			var kt: AABB = (e[1] as Transform3D) * (e[0] as Mesh).get_aabb()
			if kt.end.x < o.x - r or kt.position.x > o.x + r or kt.end.z < o.z - r or kt.position.z > o.z + r or kt.position.y > o.y + 10.0 or kt.end.y < _taban:
				continue
			if maxf(kt.size.x, kt.size.z) < 3.0 or (n is MultiMeshInstance3D and maxf(kt.size.x, kt.size.z) < 14.0):
				if kt.size.y > 0.3:
					var b := _bit(kt.position.y, kt.end.y)
					for x in range(int(floorf(kt.position.x * 2.0)), int(ceilf(kt.end.x * 2.0)) + 1):
						for z in range(int(floorf(kt.position.z * 2.0)), int(ceilf(kt.end.z * 2.0)) + 1):
							D[Vector2i(x, z)] = int(D.get(Vector2i(x, z), 0)) | b
				continue
			var f := (e[0] as Mesh).get_faces()
			say += f.size()
			for i in range(0, f.size(), 3):
				var a: Vector3 = e[1] * f[i]
				var c: Vector3 = e[1] * f[i + 1]
				var g: Vector3 = e[1] * f[i + 2]
				if minf(a.x, minf(c.x, g.x)) > o.x + r or maxf(a.x, maxf(c.x, g.x)) < o.x - r or minf(a.z, minf(c.z, g.z)) > o.z + r or maxf(a.z, maxf(c.z, g.z)) < o.z - r:
					continue
				var nr := (c - a).cross(g - a)
				if absf(nr.y) > nr.length() * 0.9:
					continue                    # yere yatık yüz: zemin
				# büyük yüz yarım metrede bir örneklenir (çadır bezi, levha)
				var m := clampi(ceili(maxf(a.distance_to(c), maxf(a.distance_to(g), c.distance_to(g))) / 0.5), 1, 24)
				for u in m + 1:
					for v in m + 1 - u:
						var q := a + (c - a) * (float(u) / m) + (g - a) * (float(v) / m)
						var kk := Vector2i(roundi(q.x * 2.0), roundi(q.z * 2.0))
						D[kk] = int(D.get(kk, 0)) | _bit(q.y - 0.12, q.y + 0.12)
	print("KARE dolu goz %d, kose %d" % [D.size(), say])
	return D


## Düz ve en boş koşu şeridi (28 m, 3 m geniş): [başlangıç, yön, dolu göz sayısı]
func yer_bul(o: Vector3) -> Array:
	var dolu := doluluk(o, 62.0)
	var en: Array = []
	var ret := Vector3i.ZERO      # zemin yok ya da eğri, su, katı
	for r: float in [4.0, 10.0, 16.0, 22.0, 30.0, 42.0, 56.0, 75.0, 95.0]:
		if r > 30.0 and not en.is_empty():
			break                       # doluluk 62 m içinde ölçüldü; uzağa yalnız yakında hiç düz yer yoksa bakılır
		for k in 16:
			var a := TAU * k / 16.0
			var p := o + Vector3(sin(a), 0, cos(a)) * r
			for m in 12:
				var y := TAU * m / 12.0
				var f := Vector3(sin(y), 0, cos(y))
				var ys := PackedFloat32Array()
				for s in 11:
					var q := p + f * (s * 2.8 - 2.0)
					var h := Unclip.floor_hit(ch if ch is Node3D else pl, Vector3(q.x, o.y, q.z), 8.0, 9.0)
					if h.is_empty() or (h[1] as Vector3).y < 0.93 or (s > 0 and absf(float(h[0]) - ys[s - 1]) > 0.6):
						ret.x += 1
						break
					if at_su(Vector3(q.x, h[0], q.z)):
						ret.y += 1
						break
					if Unclip.in_solid(pl, Vector3(q.x, h[0], q.z), 0.3):
						ret.z += 1
						break
					ys.append(h[0])
				if ys.size() < 11:
					continue
				var n := 0
				for s in 57:
					var t := minf(s * 0.5 / 2.8, 9.999)
					var h := lerpf(ys[int(t)], ys[int(t) + 1], t - int(t))
					var b := _bit(h + 0.5, h + 2.6)
					for yn: float in [-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5]:
						var q := p + f * (s * 0.5 - 2.0) + Vector3(f.z, 0, -f.x) * yn
						if int(dolu.get(Vector2i(roundi(q.x * 2.0), roundi(q.z * 2.0)), 0)) & b:
							n += 1
				if en.is_empty() or n < int(en[2]):
					en = [Vector3(p.x, lerpf(ys[0], ys[1], 2.0 / 2.8), p.z), y, n]
					if n == 0:
						return en
	print("KARE serit elenen: zemin %d, su %d, kati %d" % [ret.x, ret.y, ret.z])
	return en


func at_su(p: Vector3) -> bool:
	return at != null and at._su(p)


func _process(_d: float) -> void:
	if pl != null and pl.frozen:
		pl.frozen = false            # bölümün açılışı deneme sürerken Tolga'yı kilitlemesin


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pl = ch.get("player")
	hud = ch.get("hud")
	if hud == null:
		hud = get_tree().get_first_node_in_group("hud")
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	kam.cull_mask = pl.camera.cull_mask
	kam.attributes = pl.camera.attributes
	get_tree().create_timer(480.0).timeout.connect(func() -> void: get_tree().quit())
	pl.frozen = false
	var t0 := Time.get_ticks_msec()
	var ata: Node3D = ch if ch is Node3D else get_tree().root.find_children("*", "SiegeField", true, false)[0]
	at = Binek.kur(ata, pl, pl.global_position + Vector3(3, 0, 0), 0.0, {"don": Color("7a4a2c"), "ortu": Color("6a2a26")})
	print("KARE kurulum %d ms, yuzey %s, dunya suyu %s" % [Time.get_ticks_msec() - t0, Audio.step_surface, at._su(pl.global_position)])
	var y := yer_bul(pl.global_position)
	print("KARE yer ", y)
	if y.is_empty() or OS.has_environment("AT_YER"):      # AT_YER: yalnız şerit denemesi (görüntüsüz koşu)
		get_tree().quit()
		return
	var p: Vector3 = y[0]
	var a: float = y[1]
	var f := Vector3(sin(a), 0, cos(a))
	var s := Vector3(-f.z, 0, f.x)      # atın sağı
	at._yerles(p, a)
	at._otla_kur()
	pl.global_position = p - s * 2.1 + f * 0.3 + Vector3(0, 0.05, 0)
	pl.face(p + Vector3(0, 1.3, 0))
	await sn(1.5)
	await goz("01_istem", pl.camera.rotation.x, 0.0, true)
	await dis("02_yandan", p - s * 3.6 + f * 1.2 + Vector3(0, 1.6, 0), p + Vector3(0, 1.1, 0.0) + f * 0.2, 50.0)
	at.bin()
	await sn(0.75)
	await kaydet("03_binerken")
	while not at.binili():
		await get_tree().process_frame
	await sn(0.6)
	await goz("04_ileri", 0.0, 0.0, true)
	await goz("05_biraz_asagi", -0.3)
	await goz("06_eller", -0.62)
	await goz("07_asagi", -1.2)
	await goz("08_yana", -0.6, 1.2)
	await goz("09_arkaya", -0.5, 2.6)
	var r: float = p.y
	await dis("11_binili_yandan", p - s * 3.4 + f * 1.8 + Vector3(0, 1.7, 0), p + Vector3(0, 1.35, 0) + f * 0.2, 50.0)
	await dis("12_binili_onden", p + f * 4.0 - s * 1.2 + Vector3(0, 1.6, 0), p + Vector3(0, 1.4, 0), 45.0)
	pl.camera.current = true
	tus("move_forward", true)
	await sn(1.0)
	await goz("13_adim", -0.12)
	await sn(1.6)
	await goz("14_tiris", -0.12)
	await salla("tiris")
	birak()
	# dörtnal şeridin başından: yoksa hızlanmadan şeridin sonuna varıyor
	at.birak()
	at._yerles(p, a)
	pl.global_position = p - s * 1.4
	await sn(0.2)
	at.bin(true)
	await sn(0.4)
	tus("sprint", true)
	tus("move_forward", true)
	var ts := Time.get_ticks_msec()
	while at.yuruyus() != "dortnal" and Time.get_ticks_msec() - ts < 6000:
		await get_tree().process_frame
	await goz("15_dortnal", -0.1)
	await salla("dortnal", 700)
	birak()
	tus("move_back", true)
	await sn(0.35)
	await goz("16_fren", -0.35)
	birak()
	while at.hiz() > 0.05:
		await get_tree().process_frame
	at.birak()
	at._yerles(p, a)
	pl.global_position = p - s * 1.4
	await sn(0.2)
	at.bin(true)
	await sn(0.4)
	tus("move_forward", true)
	await sn(2.6)
	tus("jump", true)
	for i in 60:
		await get_tree().process_frame
		if at.yer().y > p.y + 0.55:
			break
	tus("jump", false)
	await kaydet("17_atlama")
	await sn(0.6)
	tus("move_left", true)
	await sn(0.8)
	await goz("18_donus", -0.2)
	birak()
	while at.hiz() > 0.05:
		await get_tree().process_frame
	# insanlar: önünde duranlar kenara çekilir
	at.birak()
	at._yerles(p, a)
	pl.global_position = p - s * 1.4
	for i in 5:
		var k := Person.new({"coat": [Color("7a4a2a"), Color("3c5a34"), Color("8a6a4a"), Color("4a4a6a"), Color("6a3a2a")][i], "robe": Color("6a4a3a"), "hat": "turban"})
		ata.add_child(k)
		k.global_position = p + f * (8.0 + i * 1.3) + s * ([0.1, -0.9, 0.7, -0.3, 1.2][i])
		k.rotation.y = a + PI + 0.4 * (i - 2)
	await sn(1.0)
	at.bin(true)
	await sn(0.4)
	await goz("19_insanlar", -0.08)
	tus("move_forward", true)
	await sn(2.4)
	await goz("20_insanlar_cekildi", -0.08)
	birak()
	await sn(1.5)
	# bağlama yeri
	var b: Node3D = Binek.baglama_yeri(ata, p + f * 1.9, a)
	at.birak()
	at._yerles(p - f * 0.05, a)
	pl.global_position = p - s * 2.4 + Vector3(0, 0.05, 0)
	at.bagla(b)
	await sn(2.0)
	await dis("21_bagli", p - s * 3.4 + f * 2.4 + Vector3(0, 1.7, 0), p + f * 0.9 + Vector3(0, 0.95, 0), 50.0)
	await dis("22_bagli_yakin", p - s * 1.6 + f * 2.7 + Vector3(0, 1.55, 0), p + f * 1.6 + Vector3(0, 1.1, 0), 45.0)
	print("KARE bitti yer=%s bagli=%s taban=%.2f" % [at.yer(), at.bagli() != null, r])
	get_tree().quit()
