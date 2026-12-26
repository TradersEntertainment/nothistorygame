extends Node3D
## Odak denemesi: göz E kutusunun dışında, içinde (ortasına ve tersine bakarken) ve kişi kutusunun içindeyken istem.
##   N=200 SURE=120 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/odak_dene.tscn
var kotu := 0


func _ready() -> void:
	var zemin := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(20, 1, 20)
	sh.shape = bs
	sh.position.y = -0.5
	zemin.add_child(sh)
	add_child(zemin)
	var pl := Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, 3.0)
	var kutu := Props.interactable(self, "is_yeri", Vector3(1.6, 2.2, 1.6), Vector3(0, 1.0, 0))
	await _bak(pl, Vector3(0, 0.05, 2.2), Vector3(0, 1.0, 0), "is_yeri", "dışarıdan")
	await _bak(pl, Vector3(0, 0.05, 0.5), Vector3(0, 1.0, 0), "is_yeri", "içeriden ortaya")
	await _bak(pl, Vector3(0, 0.05, 0.5), Vector3(0, 1.6, 5), "", "içeriden dışarıya")
	kutu.set_meta("interact_id", "npc:x")
	await _bak(pl, Vector3(0, 0.05, 0.5), Vector3(0, 1.0, 0), "", "kişi kutusunun içinden")
	await _e_sahibi(pl)
	await _tespit_kur(pl)
	await _duman_bekle(pl)
	_isaret_yakin()
	print("ODAK_DENE ", "PASS" if kotu == 0 else "FAIL")
	get_tree().quit(kotu)


func _bak(pl: Player, yer: Vector3, nokta: Vector3, beklenen: String, ad: String) -> void:
	pl.global_position = yer
	pl.velocity = Vector3.ZERO
	pl.face(nokta)
	for i in 12:
		await get_tree().physics_frame
	var ok := pl.focus_id == beklenen
	kotu += 0 if ok else 1
	print("ODAK %s: \"%s\" beklenen \"%s\" %s" % [ad, pl.focus_id, beklenen, "tamam" if ok else "KÖTÜ"])


## Donukken E kimin: istem donukken yazıldıysa işin; serbestken yazılıp ekranda kalan istem sözün önüne geçmez
func _e_sahibi(pl: Player) -> void:
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	hud.line_open = true
	for d: Array in [[true, "donukken yazıldı", 1], [false, "serbestken yazıldı, sonra dondu", 2]]:
		pl.frozen = false
		hud.set_prompt("")
		pl.frozen = d[0]
		hud.set_prompt("[E] Deneme")
		pl.frozen = true
		hud.set_prompt("[E] Deneme")
		var kim: int = hud.tus._bak(Time.get_ticks_msec())[0]
		kotu += 0 if kim == d[2] else 1
		print("ODAK E sahibi, %s: %d beklenen %d %s" % [d[1], kim, d[2], "tamam" if kim == d[2] else "KÖTÜ"])
	hud.line_open = false


## Tek satırlık tespit makinesi: nokta hedefle kurulur, çekilince yol döner; süre dolunca "" döner ve makine sahneden çıkar
func _tespit_kur(pl: Player) -> void:
	pl.frozen = false
	var eski := GameState.autotest
	GameState.autotest = true
	var c := TespitCam.kur(self, pl.global_position + Vector3(0, 1.5, -6.0), "siege22", {"max_dist": 20.0, "cone_deg": 12.0})
	var ayar_ok := c.max_dist == 20.0 and c.cone_deg == 12.0 and c.target is Node3D
	await c.bekle(8.0)
	var cekildi := c.done
	GameState.autotest = false
	var d := TespitCam.kur(self, pl.global_position + Vector3(0, 1.5, 60.0), "siege22", {"max_dist": 5.0})
	var yol := await d.bekle(0.5)
	GameState.autotest = eski
	await get_tree().process_frame
	await get_tree().process_frame
	var ok := ayar_ok and cekildi and yol == "" and not is_instance_valid(c) and not is_instance_valid(d)
	kotu += 0 if ok else 1
	print("ODAK tespit kur: ayar %s, çekildi %s, süre dolunca \"%s\", kalktı %s %s" % [ayar_ok, cekildi, yol, not is_instance_valid(d), "tamam" if ok else "KÖTÜ"])


## Top atıldıktan sonra fotoğraf: önde barut dumanı varken deklanşör kapalı, dağılınca açılır; yandaki duman engellemez
func _duman_bekle(pl: Player) -> void:
	var hedef := pl.global_position + Vector3(0, 1.5, -60.0)
	pl.look_at(Vector3(hedef.x, pl.global_position.y, hedef.z))
	Vfx.gun_blast(self, pl.global_position + Vector3(25.0, 1.5, -10.0), 1.0, Vector3.INF, true)
	var c := TespitCam.kur(self, hedef, "siege22", {"max_dist": 100.0})
	await get_tree().process_frame
	var yandaki: bool = c._dumanda(pl.camera.global_position, hedef)
	Vfx.gun_blast(self, pl.global_position + Vector3(0, 1.5, -10.0), 1.0, Vector3.INF, true)
	var ondeki: bool = c._dumanda(pl.camera.global_position, hedef)
	var t0 := Time.get_ticks_msec()
	while c._dumanda(pl.camera.global_position, hedef) and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
	var sn := (Time.get_ticks_msec() - t0) / 1000.0
	# 12 m öteye çarpışmasız geniş bir levha iner: uzak hedefte önü kapalı sayılır; kalkınca açılır
	var levha := Node3D.new()
	levha.add_to_group("gorus_orter")
	levha.set_meta("kutu", AABB(Vector3(-3.7, -2.0, -0.3), Vector3(7.4, 4.2, 0.6)))
	add_child(levha)
	levha.global_position = pl.camera.global_position + Vector3(0, 0, -12.0)
	c._dist = 60.0
	c._kap_t = 0.0
	var ortuk: bool = c._onu_kapali(0.0)
	levha.global_position.y += 6.0
	c._kap_t = 0.0
	var acildi: bool = not c._onu_kapali(0.0)
	kotu += 0 if ortuk and acildi else 1
	print("ODAK levha: önde kapalı %s, kalkınca açık %s %s" % [ortuk, acildi, "tamam" if ortuk and acildi else "KÖTÜ"])
	c.stop()
	c.queue_free()
	var ok := not yandaki and ondeki and sn > 1.5 and sn < 5.0
	kotu += 0 if ok else 1
	print("ODAK duman: yandaki %s, öndeki %s, %.1f sn sonra açıldı %s" % [yandaki, ondeki, sn, "tamam" if ok else "KÖTÜ"])


## Hedef işareti: eşyada 1,2 m'de, kişide 4 m'de gizlenir; bölümün elle verdiği uzaklık geçerli kalır
func _isaret_yakin() -> void:
	var m := ObjectiveMarker.new()
	add_child(m)
	var kisi := Node3D.new()
	kisi.add_to_group("persons")
	add_child(kisi)
	kisi.global_position = Vector3(6, 0, 0)
	var esya := m._gizlenme(Vector3(2, 1, 0))
	var insan := m._gizlenme(Vector3(6, 1.8, 0))
	m.hide_near = 2.4
	var elle := m._gizlenme(Vector3(6, 1.8, 0))
	var ok := is_equal_approx(esya, 1.2) and is_equal_approx(insan, 4.0) and is_equal_approx(elle, 2.4)
	kotu += 0 if ok else 1
	print("ODAK işaret: eşya %.1f, kişi %.1f, elle %.1f %s" % [esya, insan, elle, "tamam" if ok else "KÖTÜ"])
	m.set_target(Vector3.INF)
	var yok: bool = m.target_position() == null
	kotu += 0 if yok else 1
	print("ODAK işaret: sonsuz yer = yer yok %s" % ("tamam" if yok else "KÖTÜ"))
	m.queue_free()
	kisi.queue_free()
	# Çukurdaki oyuncu, yukarıdaki hedef: önce merdivenin dibi; yukarıdayken ve merdiven inilir değilken hedefin kendisi
	var l := Ladder.new(4.6, 12.0)
	add_child(l)
	l.global_position = Vector3(5, -3.6, 5)
	var hedef := Vector3(-3, 1.1, -3)
	var cukur := ObjectiveMarker.merdiven_sec(Vector3(0, -3.6, 0), hedef, [l]) == l
	var ustte := ObjectiveMarker.merdiven_sec(Vector3(0, 0, 0), hedef, [l]) == null
	var inis0 := ObjectiveMarker.merdiven_sec(Vector3(0, 0.9, 0), Vector3(0, -2.6, 0), [l]) == null
	l.inilir = true
	var inis1 := ObjectiveMarker.merdiven_sec(Vector3(0, 0.9, 0), Vector3(0, -2.6, 0), [l]) == l
	var m_ok := cukur and ustte and inis0 and inis1
	kotu += 0 if m_ok else 1
	print("ODAK merdivenle: çukurdan %s, üstte %s, inilmez %s, inilir %s %s" % [cukur, ustte, inis0, inis1, "tamam" if m_ok else "KÖTÜ"])
	l.queue_free()
