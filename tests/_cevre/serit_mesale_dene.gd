extends Node3D
## Başsız deneme: gündüz kurulan şehir parçalarında kapı fenerleri ve işaret ateşleri sönük, gece kurulanlarda yanık


func _kur(ad: String) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	match ad:
		"halic_sur": IstHalicSur.build(h, 0.5, 0)
		"fener": IstHalicKapi.build(h, 0.5, 0, "fener")
		"petrion": IstHalicKapi.build(h, 0.5, 0, "petrion")
		"ahirkapi": IstMarmaraKiyi.build_ahirkapi(h, 0.5, 0)
		"kayikhane": IstMarmaraKiyi.build_kayikhane(h, 0.5, 0)
		"bukoleon": IstMarmaraBukoleon.build_bukoleon(h, 0.5, 0)
		"msur": IstMarmaraSur.build_msur(h, 0.5, 0)
	return h


func _ready() -> void:
	var hata := 0
	for gece in [false, true]:
		GModel.gece = gece
		for ad: String in ["halic_sur", "fener", "petrion", "ahirkapi", "kayikhane", "bukoleon", "msur"]:
			var h := _kur(ad)
			await get_tree().process_frame
			var alev := h.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("flame"))
			var imli := alev.filter(func(n: Node) -> bool: return n.has_meta("gece_alevi"))
			var yanan := imli.filter(func(n: Node) -> bool: return (n as Node3D).visible)
			var ok: bool = imli.size() > 0 and yanan.size() == (imli.size() if gece else 0)
			if not ok:
				hata += 1
			print("SERIT ", "tamam " if ok else "HATA ", ad, " gece " if gece else " gunduz ", "alev ", alev.size(), " imli ", imli.size(), " yanan ", yanan.size())
			h.free()
	GModel.gece = false
	print("SERIT BITTI hata=", hata)
	get_tree().quit()
