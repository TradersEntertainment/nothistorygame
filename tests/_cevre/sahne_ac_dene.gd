extends Node
## SahneAc ve ona bağlı ortak parçalar, dosyası olmayan modelle durmuyor mu (başsız: bassiz.sh res://tests/_cevre/sahne_ac_dene.tscn)
const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const EsyaModel := preload("res://scripts/player/esya_model.gd")
const Props := preload("res://scripts/level/props.gd")
var _hata := 0


func _de(ad: String, tamam: bool) -> void:
	print("SAHNEAC %s %s" % [ad, "tamam" if tamam else "FAIL"])
	if not tamam:
		_hata += 1


func _ready() -> void:
	var yok := SahneAc.ornek("res://assets/models/g/esya/boyle_model_yok.glb")
	_de("olmayan model bos dugum", yok != null and yok.has_meta("model_yok") and yok.get_child_count() == 0)
	yok.free()
	_de("acilir hayir", not SahneAc.acilir("res://assets/models/g/esya/boyle_model_yok.glb"))
	_de("null sahne", SahneAc.dugum(null, "deneme") != null)
	var k := EsyaModel.kur("boyle_model_yok", AABB(Vector3.ZERO, Vector3.ONE * 0.2))
	add_child(k)
	_de("EsyaModel.kur", k != null and k.global_transform.is_finite())
	var n := Node3D.new()
	add_child(n)
	var kutu := Props.box(n, Vector3.ONE * 0.2, Vector3.ZERO, Color.RED)
	_de("degistir eskiyi birakir", EsyaModel.degistir(n, "boyle_model_yok") == null and is_instance_valid(kutu) and not kutu.is_queued_for_deletion())
	# Var olan bir model gerçekten açılıyor mu
	var d := DirAccess.get_files_at("res://assets/models/g/esya")
	for f in d:
		if f.ends_with(".glb.import"):
			var y := "res://assets/models/g/esya/" + f.trim_suffix(".import")
			var v := SahneAc.ornek(y)
			_de("var olan " + f, not v.has_meta("model_yok") and v.get_child_count() > 0)
			v.free()
			break
	print("SAHNEAC AUTOTEST ", "PASS" if _hata == 0 else "FAIL")
	get_tree().quit()
