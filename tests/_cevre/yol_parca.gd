extends Node3D
## Yolun ortak parçaları bölümsüz, düz ovada tek satırla kurulur mu: YolYeri (bütün türler), YolKenari, YolIsi, YolTablo.ekle.
## Başsız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yol_parca.tscn          kare: KARE=<klasör> ile pencerede aynı sahne
const YolYeri := preload("res://scripts/acikdunya/yol_yeri.gd")
const YolKenari := preload("res://scripts/acikdunya/yol_kenari.gd")
const Tablo := preload("res://scripts/acikdunya/yol_tablo.gd")
const ARA := 26.0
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
	var n0: int = Tablo.satirlar().size()
	Tablo.ekle({"id": "deneme>1", "m": "kum_a", "n": "kum_b"})
	Tablo.ekle({"id": "deneme>1", "m": "kum_a", "n": "kum_c"})
	_bak("tabloya belgeden satır eklenir, aynı kimlik yerine geçer", Tablo.satirlar().size() == n0 + 1 and String(Tablo.kimlik("deneme>1")["n"]) == "kum_c")
	if OS.has_environment("KARE"):
		await _kareler(yerler)
	print("PARCA SONUC hata=%d %s" % [hata, "PASS" if hata == 0 else "FAIL"])
	get_tree().quit()


func _kareler(yerler: Array) -> void:
	var k := Camera3D.new()
	k.fov = 70.0
	add_child(k)
	k.current = true
	for n: Node3D in yerler:
		k.global_position = n.global_position + Vector3(-13.0, 2.45, -9.0)
		k.look_at(n.global_position + Vector3(0, 0.9, 0))
		for j in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/parca_%s.jpg" % [OS.get_environment("KARE"), n.get("tur")], 0.88)
