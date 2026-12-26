extends Node3D
## Bölümsüz deneme: KepceDaldir. Kepçe elde mi (el-sap uzaklığı), ağzın üstünden mi geçiyor, sonunda dayalı mı kalıyor.
## bassiz.sh res://tests/_cevre/ortak_kepce_dene.tscn
const KD := preload("res://scripts/npc/kepce_daldir.gd")
var k: Node3D
var p: Person
var iz := false


func _ready() -> void:
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kb := BoxShape3D.new()
	kb.size = Vector3(60, 1, 60)
	cs.shape = kb
	z.add_child(cs)
	z.position.y = -0.5
	add_child(z)
	var yon := Vector3(-0.75, 0, -0.66)
	k = KD.kur(self, Vector3.ZERO, yon)
	yaz("dayali")
	p = Person.new({})
	p.position = KD.durak(Vector3.ZERO, yon)
	add_child(p)
	for i in 5:
		await get_tree().process_frame
	p.face_toward(Vector3.ZERO)
	await get_tree().create_timer(0.8).timeout
	iz = true
	var yuk := Node3D.new()
	await KD.cikar(k, p, yuk)
	yaz("cikti")
	print("KD yuk ", yuk.global_position, " kisi ", p.global_position)
	await KD.birak(k, p)
	iz = false
	yaz("birakti")
	print("KD tutus=", p.has_meta("grip_tw"))
	print("KD bitti")
	get_tree().quit()


var _s := 0
func _process(_d: float) -> void:
	_s += 1
	if iz and _s % 6 == 0:
		yaz("yol")


func yaz(ad: String) -> void:
	var a: Dictionary = k.get_meta("kepce")
	var el := k.global_position
	var bas := k.to_global(Vector3(0, 0, 0.58))
	# sapın ağız çemberini geçtiği yerde yükseklik payı
	var pay := 9.0
	for i in 41:
		var q := el.lerp(bas, i / 40.0)
		if absf(Vector2(q.x, q.z).length() - float(a["r"])) < 0.03:
			pay = minf(pay, q.y - float(a["agiz"]))
	var uzak := -1.0
	var kol := "-"
	if p and p.has_meta("grip_tw"):
		var rg := Handover.rig_of(p)
		for e: Array in [["sol", rg.elbow_l], ["sag", rg.elbow_r]]:
			var h: Vector3 = (e[1] as Node3D).to_global(Vector3(0, -0.27, 0.01))
			var d := Geometry3D.get_closest_point_to_segment(h, el, bas).distance_to(h)
			if uzak < 0.0 or d < uzak:
				uzak = d
				kol = e[0]
	print("KD %s el=%s bas=%s agiz_payi=%.3f el_uzak=%.3f %s" % [ad, el.snapped(Vector3.ONE * 0.01), bas.snapped(Vector3.ONE * 0.01), pay, uzak, kol])
