extends Node3D
## Bez bebek duvar dibinde: mazgalın ve kapı dişinin yanında ölen kişi yerinde yığılmalı, duvarın tepesine fırlamamalı, havada kalmamalı.
## 28 Aralık denetimi (30o): kalça yolun 1,7-4,6 m üstünde takla atıyor, biri mazgalın üstünde asılı kalıyordu.
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yigilma_duvar.tscn
const TUR := 5
const KISI := 6


func _kutu(boy: Vector3, yer: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boy
	s.shape = k
	b.add_child(s)
	var m := MeshInstance3D.new()
	var a := BoxMesh.new()
	a.size = boy
	m.mesh = a
	b.add_child(m)
	add_child(b)
	b.position = yer


func _ready() -> void:
	_kutu(Vector3(60, 0.4, 3.6), Vector3(0, -0.2, -0.4))              # sur yolu: z -2,2 … 1,4
	_kutu(Vector3(60, 1.0, 0.6), Vector3(0, 0.5, 1.1))                # korkuluk
	for i in 30:
		_kutu(Vector3(1.1, 0.95, 0.6), Vector3(-28.0 + i * 1.9, 1.475, 1.1))      # dişler (tepe 1,95)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2, -6)
	cam.look_at(Vector3(0, 1, 0))
	cam.current = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	for yol: String in ["res://tests/_cevre/yigilma_eski_k3.gd", "res://scripts/npc/yigilma.gd"]:
		if ResourceLoader.exists(yol):
			await _olc(load(yol), "ESKI" if yol.contains("eski") else "YENI")
	get_tree().quit()


func _olc(Yigilma: GDScript, ad: String) -> void:
	seed(1453)
	var kotu := 0
	var en := 0.0
	var asili := 0
	var gomuk := 0
	var delik := 0
	var sur := 0.0
	for t in TUR:
		var l: Array = []
		for i in KISI:
			var p := Soldier.new(Color("7a2a24"), "stand", "helm")
			add_child(p)
			p.position = Vector3(-12.0 + i * 4.0 + randf_range(-0.9, 0.9), 0, randf_range(0.25, 0.62))
			p.rotation.y = randf() * TAU
			l.append(p)
		await get_tree().process_frame
		await get_tree().process_frame
		var yl: Array = []
		var tp: Array = []
		for p: Node3D in l:
			var a := randf_range(-1.2, 1.2)
			var d := Vector3(sin(a), 0, cos(a)) * randf_range(1.2, 3.5)      # dışarı, duvara doğru
			yl.append(Yigilma.baslat(p, {"itme": d * 0.85, "h": 1.35, "v0": d * 0.3}))
			tp.append(0.0)
		var u := 0.0
		while u < 4.0:
			await get_tree().process_frame
			u += get_process_delta_time()
			for i in yl.size():
				if yl[i] == null:
					continue
				var q: PackedVector3Array = yl[i].p
				tp[i] = maxf(tp[i], (q[0].y + q[1].y) * 0.5)
		for i in yl.size():
			if yl[i] == null:
				print("YD yok")
				continue
			var q: PackedVector3Array = yl[i].p
			var son := (q[0].y + q[1].y) * 0.5
			var govde := (q[0] + q[1] + q[2] + q[3]) * 0.25
			en = maxf(en, tp[i])
			sur = maxf(sur, yl[i].t)
			if tp[i] > 1.35:
				kotu += 1
			if son > 0.75:
				asili += 1
			var en_z := -9.0      # korkuluğun iç yüzü z 0,8, dış yüzü 1,4
			for v in q:
				en_z = maxf(en_z, v.z)
			gomuk += 1 if en_z > 0.98 else 0
			delik += 1 if en_z > 1.4 else 0
			print(ad + " YD tur=%d i=%d tepe=%.2f son=%.2f govde=%s dondu=%s t=%.2f" % [t, i, tp[i], son, govde.snapped(Vector3.ONE * 0.01), yl[i].dondu, yl[i].t])
		for p in l:
			p.queue_free()
	print("YIGILMA_DUVAR " + ad + " %s firlayan=%d asili=%d tasta=%d oteden_cikan=%d / %d en_yuksek=%.2f en_uzun=%.2f" % ["PASS" if kotu == 0 and asili == 0 and gomuk == 0 else "FAIL", kotu, asili, gomuk, delik, TUR * KISI, en, sur])
