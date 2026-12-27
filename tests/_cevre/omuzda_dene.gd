extends Node3D
## omuzda_insan.gd kendi başına yürüyor mu (bölümsüz): eğimli zeminde üç noktalı yolda gidip gelir; ayak, yük ve aralık ölçülür.
## bassiz.sh res://tests/_cevre/omuzda_dene.tscn

func _egim(x: float, _z: float) -> float:
	return 0.1 * x


func _ready() -> void:
	var a := Person.new({"coat": Color("7a5a3a"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true})
	var b := Person.new({"coat": Color("3a6b3a"), "pants": Color("3a2a1e"), "hat": "turban", "beard": true})
	var c := Person.new({"coat": Color("6a4a5a"), "pants": Color("2a2a30"), "hat": "none"})
	var yol: Array = [Vector3(0, 0, 0), Vector3(4, 0.4, 0), Vector3(4, 0.4, 3)]
	var t: Node3D = preload("res://scripts/npc/omuzda_insan.gd").kur(self, [a, b], c, {"yol": yol, "zemin": _egim})
	Engine.time_scale = 4.0
	var gecti := 0.0
	var en_ara := Vector2(99, 0)
	var en_boy := Vector2(99, 0)
	var en_yer := 0.0
	var ug := {}
	while gecti < 40.0:
		await get_tree().process_frame
		gecti += get_process_delta_time()
		var ara: float = Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length()
		en_ara = Vector2(minf(en_ara.x, ara), maxf(en_ara.y, ara))
		var boy: float = c.position.y - t.orta.y
		en_boy = Vector2(minf(en_boy.x, boy), maxf(en_boy.y, boy))
		en_yer = maxf(en_yer, absf(t.orta.y - _egim(t.orta.x, t.orta.z)))
		for i in yol.size():
			if Vector2(t.orta.x - yol[i].x, t.orta.z - yol[i].z).length() < 0.2:
				var l: Array = ug.get_or_add(i, [])
				if l.is_empty() or gecti - float(l[-1]) > 2.0:
					l.append(snappedf(gecti, 0.1))
	print("OMUZDA aralik ", en_ara, " yuk boyu ", en_boy, " zeminden sapma ", snappedf(en_yer, 0.001), " ugradigi ", ug, " is ", a.rig.activity, "/", b.rig.activity)
	t.birak()
	await get_tree().process_frame
	print("OMUZDA birakinca is '", a.rig.activity, "' yuk imi ", a.has_meta("shoulder_load"))
	var tamam: bool = en_ara.x > 0.98 and en_ara.y < 1.02 and en_yer < 0.02 and ug.get(2, []).size() > 0 and ug.get(0, []).size() > 1 and not a.has_meta("shoulder_load")
	print("OMUZDA ", "GECTI" if tamam else "KALDI")
	get_tree().quit()
