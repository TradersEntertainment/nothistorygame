extends RefCounted
## KIZ KULESİ, eski dünya (scripts/world/horn_world.gd `_monuments`, damalis): P12'nin kiz_kulesi_b'si, su yerel y 0.
## Eski kutular (Props: adacık, taban, gövde, dört mazgal) horn_world.gd'nin doğrudan çocuğudur ve çarpışmaları yoktur: `layers = 0`.
const SEMT := "Kız Kulesi (Damalis)"
const BOLUM := []
const DUNYA := "eski"
const PARCA := ["kiz_kulesi_b"]
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const ESLE := preload("res://scripts/world/ist/semt/ozel_s3_esle.gd")
const Kule := preload("res://scripts/world/ist/semt/ozel_kiz_kulesi.gd")


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not S3.tam(PARCA):
		return
	var d: Node = ebeveyn
	var horn: HornWorld = null
	while d != null and horn == null:
		for c in d.get_children():
			if c is HornWorld:
				horn = c
		d = d.get_parent()
	if horn == null:      # Haliç dünyası kurulmayan bölüm: Kız Kulesi de yok
		return
	var yer: Vector3 = World1453.LANDMARKS["damalis"]
	var n := 0
	for c in horn.get_children():
		if c is MeshInstance3D and Vector2(c.position.x - yer.x, c.position.z - yer.z).length() < 4.0:
			(c as MeshInstance3D).layers = 0
			n += 1
	if n == 0:      # eski kutular pişmiş bir ağa karışmışsa üst üste binmesin
		push_error("SEMT KIZ KULESI eski çizim bulunamadı")
		return
	# modelin su çizgisi yerel 0; eski dünyanın denizi −1,6
	var k := Kule._ada(ebeveyn, "kiz_kulesi_b", Vector3(yer.x, World1453.SEA_Y, yer.z), 70.0, 255.0)
	S3.isaretle(k)
	k.add_child(ESLE.new())
