extends RefCounted
## Zaman Bürosu'nun yeni odaları: Blender'da kodla modellenmiş, ışığı pişmiş (devir/blender/buro). Eski Props kutularının
## yerine geçer; etkileşimler, çarpışmalar, yazılar ve hareket eden düğümler Bureau'nundur.
const MM := preload("res://scripts/level/mekan_model.gd")
const KATMAN := 1 << 16          # büro ağları: eski dolgu lambaları bunlara değmez (ışıkları pişmiş)
const YOL := "buro"
const LAMBA := Vector3(0, 2.53, 3.0)


static func acik() -> bool:
	return (OS.get_environment("CEVRE3D") == "1" or OS.has_feature("cevre3d")) and ResourceLoader.exists(MM.KOK + YOL + "/oda.glb")


## Nihat'ın odası. yeni: _build_office'in eklediği düğümler
static func ofis(b: Bureau, yeni: Array) -> void:
	var g := float(OS.get_environment("BISIK")) if OS.has_environment("BISIK") else 1.0
	var kabuk: Array[MeshInstance3D] = []
	for n: Node in yeni:
		for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if not mi.material_override is ShaderMaterial:      # zaman penceresinin manzarası kalır
				mi.visible = false
				if n is StaticBody3D and _duvar((n as StaticBody3D).position):
					kabuk.append(mi)
		if n is OmniLight3D:
			(n as OmniLight3D).visible = false      # kişiler de odanın kendi lambasını alır
	var o := b.global_position
	var yn := MM.KOK + YOL + "/yansima.exr"
	var sec := {"isik_guc": g, "yayin_guc": 5.0, "yansi": load(yn) if ResourceLoader.exists(yn) else null, "yansi_guc": g, "diz": 0.9,
		"kutu_a": o + Vector3(-3, 0, 0), "kutu_b": o + Vector3(3, 3, 6), "kutu_o": o + Vector3(0, 1.5, 2.2),
		"lamba": o + LAMBA, "sapka": Vector2(0.12, 0.72)}
	# Gölgeyi görünen ağ değil sadeleştirilmiş gövde atar (lambanın altı yüzüne altı kez çiziliyordu); odanın kabuğu yerine eski
	# duvar kutuları (görünmez, yalnız gölge): ışık koridora sızmaz. Abajurun kesimi gölgelendiricide (yumuşak sınır).
	for ad: String in ["oda", "zemin", "duvar", "mob", "esya", "yer"]:
		_ekle(b, ad, sec, false)
	for ad: String in ["mob_g", "esya_g"]:
		var gm := MeshInstance3D.new()
		gm.name = "G_" + ad
		gm.mesh = MM.ag(YOL, ad)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		gm.set_meta("model", true)
		b.add_child(gm)
	for m: MeshInstance3D in kabuk:
		m.visible = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# Hareket edenler: düğümün içine (yerel merkezler aynı)
	_ekle(b._of_drawer, "cekmece", sec, true)
	_ekle(b._of_stamp_node, "damga", sec, false)
	var kl := _ekle(b._of_lever, "kol", sec, false)
	if kl:
		kl.position.y = -0.018
	_ekle(b._of_ring, "saathalka", sec, false)
	_ekle(b._of_cal, "takvim", sec, false)
	_ekle(b._of_founder, "kurucu", sec, false)
	_ekle(b.file_node, "dosya", sec, false)
	_ekle(b.capsule, "kapsul", sec, false)
	_ekle(b._of_globe, "kure", sec, true)
	for s: Node3D in b._of_slats:
		s.visible = true
		(s as MeshInstance3D).mesh = MM.ag(YOL, "cita")
		(s as MeshInstance3D).material_override = MM.ic_malzeme(YOL, "cita", sec)
		(s as MeshInstance3D).layers = KATMAN
	# Sarkıt: tek gerçek zamanlı lamba (kişilerin ve eşyanın gölgesi); dolaylı payı pişmiş
	var l := OmniLight3D.new()
	l.name = "SarkitModel"
	l.position = LAMBA
	l.light_color = Color("ffc684")
	l.light_energy = 4.6 * g
	l.omni_range = 9.0
	l.omni_attenuation = 2.0
	l.light_cull_mask = KATMAN
	l.light_specular = 0.10
	l.shadow_enabled = true
	l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	l.shadow_blur = 1.4
	b.add_child(l)
	# Kişiye aynı yerden ayrı pay: başı ampule 1 m kalan kişi, 2,5 m aşağıdaki yere göre altı kat ışık alıp yanıyordu. Gölgesi
	# yine yukarıdaki lambadan düşer.
	var k := OmniLight3D.new()
	k.name = "SarkitKisi"
	k.position = LAMBA
	k.light_color = Color("ffb566")
	k.light_energy = 1.9 * g
	k.omni_range = 9.0
	k.omni_attenuation = 1.0
	k.light_specular = 0.4
	k.light_cull_mask = 0xFFFFFFFF ^ KATMAN
	b.add_child(k)
	# Zaman penceresinin moru ve turuncusu kişinin o yana bakan omzuna, şapkasına vurur (odanın payı pişmiş)
	for e: Array in [[Vector3(2.75, 1.9, 2.3), Color("b060ff"), 1.1], [Vector3(2.75, 1.2, 3.9), Color("ff7a48"), 1.3]]:
		var p := OmniLight3D.new()
		p.name = "PencereKisi"
		p.position = e[0]
		p.light_color = e[1]
		p.light_energy = e[2] * g
		p.omni_range = 4.2
		p.omni_attenuation = 1.1
		p.light_specular = 0.8
		p.light_cull_mask = 0xFFFFFFFF ^ KATMAN
		b.add_child(p)


## Odanın dış kabuğundan mı (duvar, tavan)? Merkezi iç yüzün dışında kalan katılar
static func _duvar(p: Vector3) -> bool:
	return absf(p.x) > Bureau.OFFICE_W * 0.5 or p.z < 0.0 or p.z > Bureau.OFFICE_D or p.y > Bureau.OFFICE_H


static func _ekle(ust: Node3D, ad: String, sec: Dictionary, golge: bool) -> MeshInstance3D:
	var ag := MM.ag(YOL, ad)
	if ag == null or not is_instance_valid(ust):
		return null
	var mi := MeshInstance3D.new()
	mi.name = "M_" + ad
	mi.mesh = ag
	mi.material_override = MM.ic_malzeme(YOL, ad, sec)
	mi.layers = KATMAN
	mi.set_meta("model", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi


## Tüpten fırlayan kapsül (kolu çekince). Yeni model yoksa false
static func kapsul(ust: Node3D) -> bool:
	if not acik():
		return false
	var o := ust.global_position if ust.is_inside_tree() else Vector3.ZERO
	return _ekle(ust, "kapsul", {"yayin_guc": 0.0, "diz": 0.9, "kutu_a": o - Vector3(3, 3, 3), "kutu_b": o + Vector3(3, 3, 3), "kutu_o": o}, false) != null
