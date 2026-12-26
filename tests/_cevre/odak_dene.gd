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
	c.stop()
	c.queue_free()
	var ok := not yandaki and ondeki and sn > 1.5 and sn < 5.0
	kotu += 0 if ok else 1
	print("ODAK duman: yandaki %s, öndeki %s, %.1f sn sonra açıldı %s" % [yandaki, ondeki, sn, "tamam" if ok else "KÖTÜ"])
