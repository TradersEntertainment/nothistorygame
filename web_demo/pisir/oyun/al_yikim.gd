extends RefCounted
## AL_YIKIM: gedik diliminin dört aşaması (sağlam, dişler, yüz taşı, gedik) ayrı ayrı: ham/asama0..3.bin, her aşamanın karesi.
## Sonra gece: gece ışığı, gece kareleri, koşu yolunun gece eklenen eşyası (ham/gece_ek.bin), gediğin tepesinden uzak halka.
## Kurulum: `await a.al(o)`; al_set.gd'nin capalar(), halka() ve yukselti()'sini kullanır (o.set_).

var o


func _dilim(ad: String, once: Array) -> void:
	var y: Node3D = o.ch.yikim
	var d = o.dokum_ac(ad)
	var l: Array = o.gorunenler(y)
	for r in y._rampa:
		if is_instance_valid(r) and (r as Node3D).is_visible_in_tree():
			if r is GeometryInstance3D:
				l.append(r)
			l.append_array(o.gorunenler(r))
	for n: Node3D in l:
		if not n in once:
			d.dugum(n)
	d.bitir(ad)
	o.at()


func al(p_o, _k := {}) -> void:
	o = p_o
	var tn: Dictionary = o.tanim
	var y = o.ch.yikim
	_dilim("asama0", [])
	var yer: Vector3 = o.ch.sur.gedik() + Vector3(0, 4.0, 1.3)
	for a in [1, 2, 3]:
		o.kamera_koy(tn["kameralar"]["yikim"][0])
		y.ilerle(yer)
		await o.bekle(1.1)
		await RenderingServer.frame_post_draw
		o.agac.root.get_viewport().get_texture().get_image().save_jpg(o.KARE + "oyun_cokme_%d.jpg" % a, 0.9)
		await o.bekle(6.5)      # taşlar yerine otursun, toz dağılsın, düşenler kalksın
		_dilim("asama%d" % a, [])
		var gizli: Array = o.set_.kisileri_gizle()
		for k: Dictionary in tn["kameralar"]["yikim"]:
			await o.cek(k, "oyun_a%d_" % a)
		o.set_.goster(gizli)
		o.biten("yikim_%d" % a)
	await o.set_.yukselti("3")
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.biten("yikim")


func gece(p_o, _k := {}) -> void:
	o = p_o
	var tn: Dictionary = o.tanim
	var once := {}
	for n: Node in o.gorunenler(o.agac.root):
		once[n.get_instance_id()] = true
	load("res://scripts/level/savas_alani.gd").rampa(o.ch.walls)
	o.ch._make_night()
	await o.bekle(2.5)
	o.bilgi["isik_gece"] = o.isik_al()
	var d = o.dokum_ac("gece_ek")
	for n: Node3D in o.gorunenler(o.agac.root):
		if not once.has(n.get_instance_id()):
			d.dugum(n)
	d.bitir("gece_ek")
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.biten("gece_ek")
	var gizli: Array = o.set_.kisileri_gizle()
	for k: Dictionary in tn["kameralar"]["gece"]:
		await o.cek(k, "oyun_gece_")
	# Koşu yolunun yer örtüsü kameraya bağlı akar: yalnız otlar yeniden alınır
	var e = o.dokum_ac("kosu_ot")
	for n: Node3D in o.gorunenler(o.agac.root):
		if str(n.name).begins_with("Ortu_"):
			e.dugum(n)
	e.bitir("kosu_ot")
	o.biten("gece_kare")
	for h: Dictionary in tn["halkalar"].get("gece", []):
		await o.set_.halka(h)
	o.set_.goster(gizli)
	o.json_yaz(o.HAM + "bilgi.json", o.bilgi)
	o.biten("gece")
