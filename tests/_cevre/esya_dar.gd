extends Node3D
## Küçük sahne (sıraya girmez, dar pencere): kişinin elindeki eşyanın gelişi ve gidişi (ElEsya) kare kare.
##   godot --path . --fixed-fps 30 --resolution 960x540 res://tests/_cevre/esya_dar.tscn [-- durum,durum]  → kare/ajan/tarayici/esya/<durum>_NN.jpg
const OUT := "C:/oyun/kare/ajan/tarayici/esya/"
const ARA := 2                  # kaç karede bir resim (30 k/sn'de 0,067 sn)

var kisi: Person
var kam: Camera3D
var masa_y := 0.74
var _ad := ""
var _n := 0
var _k := 0
var _resim: Array = []


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("4a5866")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.75
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation = Vector3(-0.8, 0.5, 0)
	g.shadow_enabled = true
	add_child(g)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	yer.add_child(cs)
	add_child(yer)
	Props.box(self, Vector3(12, 0.1, 12), Vector3(0, -0.05, 0), Color("8a8272"))
	Props.box(self, Vector3(0.6, 0.05, 0.5), Vector3(0.45, masa_y - 0.025, 0.55), Color("6a4a30"))
	kam = Camera3D.new()
	kam.fov = 40.0
	add_child(kam)
	kam.look_at_from_position(Vector3(-0.35, 1.45, 2.7), Vector3(0.12, 1.02, 0))
	kam.current = true
	kisi = Person.new((PortraitLooks.LOOKS["SPK_NIHAT"] as Dictionary).duplicate())
	kisi.set_meta("spk", "SPK_NIHAT")
	kisi.set_meta("no_chat", true)
	add_child(kisi)
	RenderingServer.frame_post_draw.connect(_cek)
	await get_tree().create_timer(2.5).timeout
	var ist := OS.get_cmdline_user_args()
	var hepsi := ["asker", "hikmet", "cebe", "kusaktan", "koy", "masadan", "oku", "degis", "bas"]
	for d: String in (hepsi if ist.is_empty() else Array(ist[0].split(","))):
		print("DAR ", d, " elde=", kisi.rig._held, " lock=", kisi.rig.lock)
		await call("_d_" + d)
		_dur()
		await _bekle(0.8)
	print("DAR bitti lock=", kisi.rig.lock)
	get_tree().quit()


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _bas(ad: String) -> void:
	_ad = ad
	_n = 0
	_k = 0


func _dur() -> void:
	for r: Array in _resim:
		(r[1] as Image).save_jpg(OUT + str(r[0]) + ".jpg", 0.9)
	_resim.clear()
	_ad = ""


func _cek() -> void:
	if _ad == "" or DisplayServer.get_name() == "headless":
		return
	if _k % ARA == 0:
		_olc()
		_resim.append(["%s_%02d" % [_ad, _n], get_viewport().get_texture().get_image()])
		_n += 1
	_k += 1


## Avuçta duran eşyanın avuç ortasından farkı (mm): düzlem içinde ve normal boyunca
var _olculen: Node3D

func _olc() -> void:
	var k: Node3D = _olculen if is_instance_valid(_olculen) else kisi
	var gd := k.get_node_or_null("GDeri")
	if gd == null or k.rig._held == null or not is_instance_valid(k.rig._held):
		return
	for z: Dictionary in gd._zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			var d: Vector3 = gd.avuc_farki(z, k.rig._held)
			if d != Vector3.INF:
				var n: Vector3 = gd.avuc_yeri(z)[1]
				print("DAR AVUC %s_%02d yatay=%d dik=%d yukari=%.2f parmak=%s deri=%s" % [_ad, _n, (d - n * d.dot(n)).length() * 1000, d.dot(n) * 1000, n.y, z.get("kv_poz", ""), str(z.get("avuc_h"))])


func _kol_yaz() -> void:
	var hn: Node3D = kisi.rig._held
	if hn == null:
		return
	print("DAR KOL arm=", kisi._arm_r.rotation, " dirsek=", kisi._elbow_r.rotation, " kap=", hn.position, " x0=", hn.get_meta("gd_kay_x", [0])[0], " el=", hn.global_position - kisi.global_position,
		" don=", hn.global_rotation, " govde=", kisi.rig.body.rotation, " bilek=", kisi.get_node("GDeri").el_cizilen("r") - kisi.global_position)


## Avuç üstü eşyalar tek tek (Person)
func _d_avuc() -> void:
	for id in ["cube", "chickpeas", "tape", "powerbank", "cay", "phone"]:
		kisi.rig.birak_ham()
		await _bekle(0.5)
		var m: Node3D = Handover.tea_glass() if id == "cay" else Handover.item_model(id)
		kisi.hold_item(m, false, false)
		await _bekle(1.6)
		_bas("avuc_" + id)
		for a in 3:      # yakından: önden üstten, içten, dıştan
			var el: Vector3 = kisi.get_node("GDeri").el_cizilen("r")
			kam.look_at_from_position(el + [Vector3(0.1, 0.34, 0.42), Vector3(-0.5, 0.12, 0.2), Vector3(0.5, 0.1, 0.1)][a], el + Vector3(0, 0.03, 0))
			await _bekle(0.14)
		_dur()
	kisi.rig.birak_ham()
	kam.look_at_from_position(Vector3(-0.35, 1.45, 2.7), Vector3(0.12, 1.02, 0))


## Tek model, tek küp (yakından): ayar "model=ad,ad"
func _d_model() -> void:
	kisi.visible = false
	for ad: String in OS.get_cmdline_user_args()[1].split(","):
		var k := Person.new({"coat": Color("6a5a4a")})
		k.set_meta("gderi_model", ad)
		k.set_meta("no_chat", true)
		add_child(k)
		_olculen = k
		await _bekle(1.2)
		k.rig.tut_ham(Handover.item_model("cube"), false, false)
		await _bekle(1.0)
		_bas("model_" + ad)
		for a in 2:
			var el: Vector3 = k.get_node("GDeri").el_cizilen("r")
			kam.look_at_from_position(el + [Vector3(0.1, 0.34, 0.42), Vector3(-0.5, 0.12, 0.2)][a], el + Vector3(0, 0.03, 0))
			await _bekle(0.14)
		_dur()
		k.queue_free()
	kisi.visible = true


## Person olmayanlar: küp kuşaktan çıkar, kuşağa döner
func _d_asker() -> void:
	await _baskasi(Soldier.new(), "asker")


func _d_hikmet() -> void:
	await _baskasi(Hikmet.new(), "hikmet")


func _baskasi(k: Node3D, ad: String) -> void:
	kisi.visible = false
	add_child(k)
	_olculen = k
	k.global_transform = kisi.global_transform
	await _bekle(1.0)
	_bas(ad)
	k.rig.hold_item(Handover.item_model("cube"), false, false)
	await _bekle(0.9)
	var m: Node3D = ElEsya._tutulan(k.rig)
	k.rig.release_item()
	m.queue_free()
	await _bekle(1.0)
	print("DAR ", ad, " elde=", k.rig._held, " lock=", k.rig.lock)
	_dur()
	k.queue_free()
	kisi.visible = true


func _d_cebe() -> void:
	kisi.rig.tut_ham(Handover.form_model(), false, false)
	await _bekle(1.0)
	_bas("cebe")
	var m := ElEsya.eldeki(kisi)
	kisi.release_item()
	m.queue_free()      # sahnelerin çoğu böyle siler
	await _bekle(1.2)


func _d_kusaktan() -> void:
	_bas("kusaktan")
	kisi.hold_item(Handover.card_model(), false, false)
	await _bekle(1.3)
	kisi.rig.birak_ham()


func _d_koy() -> void:
	var m := Handover.form_model()
	kisi.rig.tut_ham(m, true, false)
	await _bekle(1.0)
	_bas("koy")
	ElEsya.koy(kisi, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.3, masa_y + 0.004, 0.42)))
	await _bekle(1.5)


func _d_masadan() -> void:
	var m := Handover.item_model("cube")
	add_child(m)
	m.global_position = Vector3(0.3, masa_y + 0.03, 0.42)
	await _bekle(0.3)
	_bas("masadan")
	ElEsya.al(kisi, m)
	for i in 6:
		await _bekle(0.37)
		_kol_yaz()


func _d_oku() -> void:
	kisi.rig.birak_ham()
	await _bekle(0.5)
	_bas("oku")
	kisi.hold_item(Handover.form_model(), true)
	await _bekle(2.0)


func _d_degis() -> void:
	if ElEsya.eldeki(kisi) == null:
		kisi.rig.tut_ham(Handover.form_model(), true, false)
		await _bekle(0.8)
	_bas("degis")
	var eski := ElEsya.eldeki(kisi)
	kisi.release_item()
	eski.queue_free()
	var yeni := Handover.card_model()
	kisi.hold_item(yeni, false, false)
	await _bekle(1.3)
	kisi.rig.birak_ham()


func _d_bas() -> void:
	await _bekle(0.4)
	_bas("bas")
	ElEsya.bas(kisi, Vector3(0.3, masa_y, 0.42), func() -> void:
		Props.ball(self, 0.028, Vector3(0.3, masa_y, 0.42), Color("a8182a"), Vector3(1.0, 0.16, 0.9), 14))
	await _bekle(1.5)
