extends Node
## TEPSİ TAŞIMA: tepsi oyuncunun elinde yere paralel durur, iki avuç altında yan kenarlarını tutar; yürüyünce, dönünce, durunca
## kâselerdeki sıvı çalkalanır, sert dönüşte kenardan damlar. Bakış aşağı inince tepsi karna iner, eller kopmaz.
##   var t := TepsiTasi.kur(player, tepsi)      # tepsi dünyada dururken: yerinden ele gelir; silinince ya da elden çıkınca eller kendisi bırakır
##   await t.koy(host, Transform3D(…), 0.7, 0.9)      # dünyadaki yere bırakır; 4.: gövde bu kadar (m) eğilir. İki avuçta taşınan her yük olur (ekmek, bohça)
## Ayarlar: AYAR tablosu (kur'un üçüncü değeriyle değişir). Kâseler: tepsinin adı "kase" ayarıyla başlayan çocukları.

const Ofis := preload("res://scripts/level/ofis.gd")
const AYAR := {
	"gelis": 0.55, "onde": 0.56, "alcak": 0.262,                    # ele gelme süresi (sn); kameradan öne ve aşağı (m)
	"kenar": 0.228, "el_alt": 0.056,                                # avuçların tepsi ortasından yana ve aşağı uzaklığı (m)
	"kenar_asagi": 0.05,                                            # aşağı bakınca avuçlar bu kadar dışarı kayar: bilek tepsinin içinden geçiyordu
	"yay": 110.0, "sonum": 3.2, "en_cok": 0.17,                     # sıvının yayı, sönümü, en büyük eğimi (rad)
	"damla": 0.145, "damla_ara": 0.5, "damla_ses": "damla",
	"kase": "Kase", "sivi_alt": 0.0195, "sivi_ust": 0.026, "sivi_r": 0.069,      # kâse ağında sıvı yüzeyinin aralığı (corba_kasesi)
	"dogrul": 0.45,                                                 # koyunca doğrulma süresi (sn)
	"iz_kesit": [[0.071, 0.028], [0.066, 0.012], [0.052, 0.002], [0.0, 0.0]], "iz_renk": Color("b98a4a"),
}

var player: Player
var tepsi: Node3D
var ayar: Dictionary
var _bas: Transform3D
var _gel := 0.0
var _adim := 0.0
var _hiz := Vector3.ZERO
var _yon := 0.0
var _sivi: Array[Node3D] = []
var _egim := Vector2.ZERO      # sıvının tepsiye göre eğimi (rad): x öne-arkaya, y yana
var _egim_v := Vector2.ZERO
var _damla_t := 0.0
var _ky := Vector3.INF
var _birak := false
var _once := Vector3.INF      # yükün kameraya göre bir önceki yeri
var _yere := 0.0              # koyarken 0 → 1: avuçlar altından yanlarına kayar
const EL_HIZ := 14.0          # Player._hold_both_tick'in el yumuşatması


static func kur(p: Player, t: Node3D, degis := {}) -> Node:
	if p == null or p.camera == null or t == null:
		return null
	var n: Node = (load("res://scripts/player/tepsi_tasi.gd") as GDScript).new()
	n.name = "TepsiTasi"
	n.player = p
	n.tepsi = t
	n.ayar = AYAR.merged(degis, true)
	n._bas = t.global_transform
	t.set_meta("tut_kip", "yok")      # elleri de tepsiyi de bu parça yönetir
	p.hold_model(t)
	t.global_transform = n._bas
	for k in t.get_children():
		if k is Node3D and String(k.name).begins_with(n.ayar["kase"]):
			var c: Node3D = n._sivi_ayir(k)
			if c:
				n._sivi.append(c)
	n._hiz = p.velocity
	n._yon = p.camera.global_rotation.y
	p.add_child(n)
	Audio.sfx("cloth", -14.0)
	return n


## Yükü dünyadaki yere indirir; bırakılan düğüm host'un çocuğu olur. egil: göz yükle birlikte bu kadar iner, bakış yükü izler
## (Player.duck 0,12 sn'de iniyor: yük kadrajın üstünde kalıyor, boş avuçlar görünüyordu)
func koy(host: Node, hedef: Transform3D, sn := 0.7, egil := 0.0) -> void:
	_birak = true
	var g := tepsi.global_transform
	tepsi.get_parent().remove_child(tepsi)
	host.add_child(tepsi)
	tepsi.global_transform = g
	var goz := player.eye_height
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(a: float) -> void:
		if not is_instance_valid(tepsi):
			return
		tepsi.global_transform = g.interpolate_with(hedef, a)
		_yere = a
		if egil > 0.0:
			player.eye_height = goz - egil * a
			player.face(tepsi.global_position)
			var u := smoothstep(0.0, 0.6, a)
			player.rotation.y = lerp_angle(y0, player.rotation.y, u)
			player.camera.rotation.x = lerpf(x0, player.camera.rotation.x, u), 0.0, 1.0, sn)
	await tw.finished
	if egil > 0.0:
		await get_tree().create_timer(0.15, false).timeout
		player.create_tween().tween_property(player, "eye_height", goz, float(ayar["dogrul"])).set_trans(Tween.TRANS_SINE)
	player.release_both()
	queue_free()


## Eller yükün altında. Oyuncunun el yumuşatması geriden gelir: hedef, yükün kameraya göre hızı kadar öne alınır, avuç yükten ayrılmaz
func _tut(delta: float) -> void:
	var c := player.camera
	var k := c.to_local(tepsi.global_position)
	var on := ((k - _once) / (delta * EL_HIZ)).limit_length(0.2) if _once != Vector3.INF and delta > 0.0 else Vector3.ZERO
	_once = k
	on = tepsi.global_basis.inverse() * (c.global_basis * on)
	var asagi := smoothstep(0.3, 0.8, -c.rotation.x) * (1.0 - _yere)
	var e := Vector3(float(ayar["kenar"]) + 0.02 * _yere + float(ayar["kenar_asagi"]) * asagi, -float(ayar["el_alt"]) * (1.0 - _yere) * (1.0 - 0.45 * asagi), 0.03)
	player.avuclarla(Vector3(-e.x, e.y, e.z) + on, e + on, tepsi)


func _process(delta: float) -> void:
	if _birak:
		if is_instance_valid(tepsi) and tepsi.is_inside_tree():
			_tut(delta)
		return
	if not is_instance_valid(tepsi) or tepsi.is_queued_for_deletion() or tepsi.get_parent() != player.camera:
		player.release_both()
		queue_free()
		return
	if delta <= 0.0:
		return
	_gel = minf(1.0, _gel + delta / float(ayar["gelis"]))
	var c := player.camera
	var y := c.global_rotation.y
	var yaw := Basis(Vector3.UP, y)
	var hiz := Vector2(player.velocity.x, player.velocity.z).length()
	_adim += delta * hiz * 2.5
	# ivme ve dönüş sıvıyı geride bırakır
	var ivme := yaw.inverse() * ((player.velocity - _hiz) / delta)
	_hiz = player.velocity
	var donus := clampf(wrapf(y - _yon, -PI, PI) / delta, -6.0, 6.0)
	_yon = y
	var it := Vector2(clampf(-ivme.z, -14.0, 14.0) * 0.012, clampf(ivme.x, -14.0, 14.0) * 0.012 - donus * 0.035)
	it += Vector2(sin(_adim * 2.0), cos(_adim)) * 0.030 * minf(hiz / 3.0, 1.4)
	var dt := minf(delta, 0.033)      # takılan karede yay patlamasın
	_egim_v += ((it - _egim) * float(ayar["yay"]) - _egim_v * float(ayar["sonum"])) * dt
	_egim = (_egim + _egim_v * dt).limit_length(ayar["en_cok"])
	for k in _sivi:
		if is_instance_valid(k):
			k.rotation = Vector3(_egim.x, 0.0, _egim.y)
	var yatis := Basis(Vector3.RIGHT, -0.20 * _egim.x) * Basis(Vector3.BACK, 0.014 * sin(_adim) - 0.20 * _egim.y)
	var h := Transform3D(yaw * yatis, c.global_position + yaw * Vector3(0.006 * sin(_adim), -float(ayar["alcak"]) + 0.008 * absf(cos(_adim)), -float(ayar["onde"])))
	var ky := c.to_local(h.origin)      # aşağı bakınca karnına iner: eller kenarından kopmaz
	ky.y = minf(ky.y, -0.05)
	_ky = ky if _ky == Vector3.INF else _ky.lerp(ky, minf(1.0, delta * EL_HIZ))      # el yumuşatmasıyla aynı hız: bakış ani inip kalkınca el tepsiden ayrılmaz
	h.origin = c.to_global(_ky)
	tepsi.global_transform = _bas.interpolate_with(h, smoothstep(0.0, 1.0, _gel))
	if _gel > 0.4:
		_tut(delta)
	_damla_t -= delta
	if _egim.length() > float(ayar["damla"]) and _damla_t <= 0.0 and not _sivi.is_empty():
		_damla_t = ayar["damla_ara"]
		var k: Node3D = _sivi[randi() % _sivi.size()]
		var yan := Vector3(-_egim.y, 0, _egim.x).normalized() * 0.08
		Vfx.water_drops(player.get_parent(), k.global_transform.orthonormalized() * (yan + Vector3(0, 0.02, 0)), player.global_position.y + 0.02, 3, 0.5, 0.006)
		Audio.sfx(ayar["damla_ses"], -22.0)


## Kâse modelinin sıvı yüzeyi kâseden ayrılır: kendi başına eğilip çalkalanır; kenarda açılan yere kâsenin iç yüzü konur
func _sivi_ayir(kase: Node3D) -> Node3D:
	var alt: float = ayar["sivi_alt"]
	var ust_y: float = ayar["sivi_ust"]
	for mi: MeshInstance3D in kase.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var dz: Array = mi.mesh.surface_get_arrays(0)
		var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
		if ver.size() < 400 or not dz[Mesh.ARRAY_INDEX] is PackedInt32Array:
			continue
		var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
		var ic := PackedInt32Array()
		var dis := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var sivi := true
			for q in 3:
				var v := ver[ix[t + q]]
				sivi = sivi and v.y > alt and v.y < ust_y and Vector2(v.x, v.z).length() < float(ayar["sivi_r"])
			if sivi:
				ic.append_array([ix[t], ix[t + 1], ix[t + 2]])
			else:
				dis.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if ic.size() < 90:
			continue
		var mal: Material = mi.get_active_material(0)
		var yuz := MeshInstance3D.new()
		for q: Array in [[mi, dis], [yuz, ic]]:
			dz[Mesh.ARRAY_INDEX] = q[1]
			var ag := ArrayMesh.new()
			ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
			ag.surface_set_material(0, mal)
			(q[0] as MeshInstance3D).mesh = ag
		var n := Node3D.new()      # sıvı yüzeyinin ortası
		n.position = Vector3(0, (alt + ust_y) * 0.5 - 0.0005, 0)
		mi.add_child(n)
		n.add_child(yuz)
		yuz.position = -n.position
		yuz.material_override = mi.material_override
		var o: RefCounted = Ofis.new()
		o.torna(Transform3D.IDENTITY, ayar["iz_kesit"], ayar["iz_renk"], 28)      # iç yüzdeki sıvı izi
		o.kur(mi)
		return n
	return null
