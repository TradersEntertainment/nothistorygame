extends Node3D
## Yolun ortak parçaları bölümsüz, düz ovada tek satırla kurulur mu: YolYeri (bütün türler), YolKenari, YolIsi, YolTablo.ekle.
## Başsız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yol_parca.tscn          kare: KARE=<klasör> ile pencerede aynı sahne
const YolYeri := preload("res://scripts/acikdunya/yol_yeri.gd")
const YolKenari := preload("res://scripts/acikdunya/yol_kenari.gd")
const Tablo := preload("res://scripts/acikdunya/yol_tablo.gd")
const ARA := 26.0
signal bitti
var hata := 0


func _bak(ad: String, oldu: bool, ek: Variant = "") -> void:
	hata += int(not oldu)
	print("PARCA %s %s %s" % ["tamam" if oldu else "HATA", ad, ek])


func _ready() -> void:
	KumOva.kur(self)
	for i in 3:
		await get_tree().physics_frame
	var cizgi := PackedVector2Array([Vector2(0, -20), Vector2(6, 60), Vector2(-4, 130), Vector2(0, 200)])
	var kenar := YolKenari.kur(self, cizgi, {"tohum": 7})
	_bak("kenar: ağaç ve çiçek kuruldu", kenar.has_node("Agac") and kenar.find_children("Cicek_*", "", false, false).size() >= 3, kenar.get_child_count())
	var yerler: Array = []
	var i := 0
	for t: String in YolYeri.TURLER:
		var ms := Time.get_ticks_msec()
		var n := YolYeri.kur(self, t, Vector3(14.0, 0, i * ARA), {"yon": -PI * 0.5})
		yerler.append(n)
		var ic := n.get_child(0) as Node3D
		_bak("%s kuruldu" % t, ic != null and ic.get_child_count() > 3, "%d düğüm, %d ms" % [ic.get_child_count(), Time.get_ticks_msec() - ms])
		var y := 0.0
		for c in ic.find_children("*", "Person", true, false):
			y = maxf(y, absf((c as Node3D).global_position.y))
		_bak("%s: canlı kişi yerde" % t, y < 0.35, snappedf(y, 0.01))
		i += 1
	var isler := find_children("YolIsi_*", "", true, false)
	_bak("iki iş de kendiliğinden kondu", isler.size() == 2, isler.map(func(n: Node) -> String: return n.name))
	var issiz := YolYeri.kur(self, "kuyu", Vector3(-30, 0, 0), {"is": false})
	_bak("is: false işi koymaz", issiz.find_children("YolIsi_*", "", true, false).is_empty())
	var belge := YolYeri.kur(self, "res://tests/_cevre/_kum_altin.kum", Vector3(-90, 0, 0), {"r": 30.0})
	_bak("yeni tür belgeden kurulur", belge != null and belge.get_child(0).get_child_count() >= 5, belge.get_child(0).get_child_count())
	var yeni := YolYeri.Is.kur(self, "kapi", Vector3(-30, 1, 20), {"istem": "UI_YOLIS_SU", "yap": func(_p: Player, _h: Hud, _n: Node) -> void: pass})
	_bak("yeni iş dışarıdan verilir", yeni.ek["kez"] == 1 and not yeni.bitti(), yeni.ek["istem"])
	# Taşınmış ve döndürülmüş kökün altında da zemin dünya biçimiyle okunur
	var kok := Node3D.new()
	add_child(kok)
	kok.position = Vector3(200, 5, 40)
	kok.rotation.y = 0.7
	var egik := func(x: float, z: float) -> float: return 0.1 * x - 0.05 * z
	var yer := YolYeri.kur(kok, "fici", Vector3(3, 0, -2), {"zemin": egik, "yon": 0.4})
	var g: Vector3 = yer.global_transform * Vector3(1.5, 0, 2.0)
	_bak("eğik zemin dünya biçimiyle okunur", absf(float(yer.call("_yerel_zemin", 1.5, 2.0)) + yer.global_position.y - egik.call(g.x, g.z)) < 0.001, g)
	var n0: int = Tablo.satirlar().size()
	Tablo.ekle({"id": "deneme>1", "m": "kum_a", "n": "kum_b"})
	Tablo.ekle({"id": "deneme>1", "m": "kum_a", "n": "kum_c"})
	_bak("tabloya belgeden satır eklenir, aynı kimlik yerine geçer", Tablo.satirlar().size() == n0 + 1 and String(Tablo.kimlik("deneme>1")["n"]) == "kum_c")
	await _kareler(yerler)
	print("PARCA SONUC hata=%d %s" % [hata, "PASS" if hata == 0 else "FAIL"])
	bitti.emit()
	if get_tree().current_scene == self:
		get_tree().quit()


func _kareler(yerler: Array) -> void:
	var k := Camera3D.new()
	k.fov = 70.0
	add_child(k)
	k.current = true
	for n: Node3D in yerler if OS.has_environment("KARE") else []:
		k.global_position = n.global_position + Vector3(-13.0, 2.45, -9.0)
		k.look_at(n.global_position + Vector3(0, 0.9, 0))
		for j in 40:
			await get_tree().process_frame
		await _cek(n.get("tur"))
	await _isler(k)


func _cek(ad: String) -> void:
	if not OS.has_environment("KARE"):
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/parca_%s.jpg" % [OS.get_environment("KARE"), ad], 0.9)


## İki kısa iş oyuncunun gözünden, gerçek E tuşuyla: bölüm yok, yalnız Player ve Hud
func _isler(k: Camera3D) -> void:
	var pl := Player.new()
	add_child(pl)
	var hud := Hud.new()
	add_child(hud)
	hud.set_fade(0.0)
	pl.global_position = Vector3(0, 0.1, -10)
	k.current = false
	pl.camera.current = true
	await get_tree().create_timer(1.6).timeout      # işler oyuncudan önce kuruldu: saniyede bir arayıp kendileri bağlanır
	for n: Node3D in find_children("YolIsi_*", "Node3D", true, false):
		var su: bool = n.get("tur") == "su"
		if not su and n.get("tur") != "kutuk":
			continue
		var hedef := func() -> Vector3: return n.global_position if su else (n.get("_kutuk") as Node3D).global_position
		var yola := (n.get_parent() as Node3D).global_basis.z.normalized()
		pl.global_position = (hedef.call() as Vector3) + yola * (0.95 if su else 1.3)
		pl.global_position.y = 0.05
		pl.frozen = false
		for i in 30:
			await get_tree().physics_frame
		var en_y := 0.0
		for tur in 1 if su else 3:
			pl.face(hedef.call())
			await get_tree().create_timer(0.5).timeout
			if tur == 0:
				await _cek("is_%s_0" % n.get("tur"))
			for b in [true, false]:
				var e := InputEventAction.new()
				e.action = "interact"
				e.pressed = b
				Input.parse_input_event(e)
				await get_tree().process_frame
			for i in 8:
				await get_tree().create_timer(0.34).timeout
				en_y = maxf(en_y, pl.global_position.y)
				await _cek("is_%s_%d%d" % [n.get("tur"), tur + 1, i])
			var t0 := Time.get_ticks_msec()
			while n.get("_mesgul") and Time.get_ticks_msec() - t0 < 12000:
				await get_tree().process_frame
		_bak("iş boyunca ayak yerde: %s" % n.get("tur"), en_y < 0.3, snappedf(en_y, 0.01))
		_bak("E ile iş bitti: %s" % n.get("tur"), su or n.call("bitti"), [n.get("_kac"), GameState.flags.get("kese", 0)])
