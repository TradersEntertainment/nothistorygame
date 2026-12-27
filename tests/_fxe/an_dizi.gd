extends "res://scripts/npc/yakin_dizi.gd"
## W20 FX-E (3. tur, #3d): hareket şeridi aracının (yakin_dizi.gd, değişmedi) devir ve bırakış anlarını da çeken test sürümü.
## tests/_fxe/bolum_kare.tscn otomatik yüklenen YakinDizi'nin yerine kurar. Ek anlar (DIZI_AN):
##   al    : kişi kendisine uzatılan eşyaya uzanmaya başlar (Person._uzan_w; receive_item, receive_from, Handover.pass_to)
##   ver   : kişi elindeki eşyayı uzatır (Person._devir_veren)
##   yuk   : DIZI_YUK türü yükü (earth, barrel, sack...) kucağında taşıyan kişi yürürken (kişi başına bir kez)
##   birak : tepsi masaya bırakılır (Chapter3.tepsi_koy*: tutuş düğümünde "fxe_koy" metası)
## DIZI_HIZLI=0 değilse çekim dışında ana görüntünün 3B çizimi kapalıdır: yazılım çiziminde (xvfb, yük 14) 23'ün karesi 11 sn
## sürüyor, bölüm devir anına varmıyordu. Çekilen kareler etkilenmez: açıların kendi kamerası, "ekran" açısında ana görüntü açılır.
var _onceki := {}
var _hizli := true


func _ready() -> void:
	super._ready()
	_hizli = OS.get_environment("DIZI_HIZLI") != "0"


func _process(delta: float) -> void:
	if _hizli and not _aktif:
		get_tree().root.disable_3d = true
	super._process(delta)


func _basla(c: Node3D, an: String, notu: String) -> void:
	if _hizli and "ekran" in acilar:
		get_tree().root.disable_3d = false
	super._basla(c, an, notu)


func _tetik() -> Array:
	var aday := super._tetik()
	for c in _kisiler:
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var rg = c.get("rig")
		var hn = rg.get("_held") if rg != null else null
		var uz = c.get("_uzan_w")
		var s := {"al": uz != null and float(uz) > 0.0, "ver": c.get("_devir_veren") == true,
			"birak": hn != null and is_instance_valid(hn) and (hn as Node).has_meta("fxe_koy")}
		var yk = c.get("_carried")
		if "yuk" in anlar and yk is Node3D and is_instance_valid(yk):
			var yer: Vector3 = c.global_position
			var once: Vector3 = c.get_meta("fxe_yer", yer)
			c.set_meta("fxe_yer", yer)
			s["yuk"] = _onceki.get(c.get_instance_id(), {}).get("yuk", false) or (yer.distance_to(once) > 0.004
					and str((yk as Node3D).get_meta("yuk_tur", "")) == OS.get_environment("DIZI_YUK"))
		var o: Dictionary = _onceki.get(c.get_instance_id(), {})
		for an: String in s:
			if s[an] and not o.get(an, false) and an in anlar:
				aday.append([1, c, an, an])
		_onceki[c.get_instance_id()] = s
	return aday
