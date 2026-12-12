class_name YakinKare
extends Node
## Sahne içi yakın kare (görsel denetim aracı; yalnız YAKINKARE=<klasör> ortam değişkeniyle). Bir kişi denetlenecek bir
## duruşa girince (ör. gösterilen yaprağı tutarken) bölümün kendi sahnesinde, kendi ışığında kareler alınır: önce oyuncunun
## gerçek karesi, sonra önden 3/4, oyuncunun bakış yönünden ve yandan. Oyuncu kamerası sonra geri gelir. Kişi ve etiket
## başına bir kez. Kareler sahibine gitmeden önce inceleme ajanlarına verilir (0.99.144 kuralı: kareler oyunda görüldüğü
## yerde denetlenir, çimenlik deneme sahnesinde değil).

static var _cekilen := {}
# Aynı anda tek çekim: iki istek (ör. konuşma ve gösterme) çakışınca ikisi de aynı kamerayı kullanıyor, kareler birbirinin
# kopyası çıkıyordu. Sonraki istek öncekinin bitmesini bekler.
static var _mesgul := false

static func iste(kisi: Node3D, etiket: String, gecikme := 0.0) -> void:
	if not OS.has_environment("YAKINKARE") or kisi == null or not kisi.is_inside_tree():
		return
	var k := "%d|%s" % [kisi.get_instance_id(), etiket]
	if _cekilen.has(k):
		return
	_cekilen[k] = true
	var n := YakinKare.new()
	kisi.get_tree().root.add_child(n)
	n._cek.call_deferred(kisi, etiket, gecikme)


func _cek(kisi: Node3D, etiket: String, gecikme := 0.0) -> void:
	await get_tree().create_timer(0.2 + gecikme, true, false, true).timeout
	while _mesgul and is_instance_valid(kisi):
		await get_tree().process_frame
	if not is_instance_valid(kisi):
		queue_free()
		return
	_mesgul = true
	# Denetlenen duruş bitince (eşya elden çıktı: el değiştirme, bırakma) kalan açılar çekilmez: kare o duruşu göstermez
	var tut0 := _tutulan(kisi)
	# Eşya duruşunun karesi istenmiş ama beklerken eşya elden çıkmış: boş elin karesi o duruşu göstermez (0.99.144, 10a'da
	# Nihat formu 0,9 sn gösterip Tolga'ya veriyordu, kare 1,2 sn'de çekiliyordu: dört açı da boş el)
	if etiket != "konus" and tut0 == 0:
		print("YAKINKARE atlandi %s %s (eşya beklerken elden çıktı)" % [str(kisi.get_meta("spk", kisi.name)), etiket])
		_mesgul = false
		queue_free()
		return
	# Çekim boyunca sahne durur (duruş yerinde kalır; açılar arasında eşya elden çıkmaz, kişi yürümez); bu düğüm ve
	# zamanlayıcıları durmaz
	var durdu := not get_tree().paused
	if durdu:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
	if etiket == "konus":
		_konus_otur(kisi)
	var vp := get_viewport()
	var eski := vp.get_camera_3d()
	var sahne := str(get_tree().current_scene.name) if get_tree().current_scene else "sahne"
	var dir := OS.get_environment("YAKINKARE")
	DirAccess.make_dir_recursive_absolute(dir)
	var ad := "%s_%s_%s" % [sahne, str(kisi.get_meta("spk", kisi.name)), etiket]
	# Önce oyuncunun gerçek karesi (hiçbir şey gizlenmeden, kendi kamerası ve ekran yazılarıyla): oyuncu tam olarak bunu görür
	await RenderingServer.frame_post_draw
	var img0 := vp.get_texture().get_image()
	if img0 != null and not img0.is_empty():
		img0.save_png(dir.path_join(ad + "_0oyun.png"))
	# Oyuncunun gölge gövdesi (yalnız gölge için; oyuncu kamerası onu görmez): kamera oyuncunun yanına düşünce düz bir
	# levha gibi görünüyordu (12'de Nihat'ın önünde bej levha)
	var gizli: Array = []
	for g in get_tree().root.find_children("ShadowBody", "Node3D", true, false):
		if (g as Node3D).visible:
			(g as Node3D).visible = false
			gizli.append(g)
	# Oyuncu kamerasına bağlı birinci şahıs eşyaları (gösterilen kâğıt, kol): dünyada kameranın önünde dururlar
	if eski != null:
		for g in eski.get_children():
			if g is Node3D and (g as Node3D).visible:
				(g as Node3D).visible = false
				gizli.append(g)
	# Ekran yazıları (diyalog kutusu eli örtüyordu): yakın karede görünmez, sonra geri gelir
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (c as CanvasLayer).visible:
			(c as CanvasLayer).visible = false
			gizli.append(c)
	var kam := Camera3D.new()
	kam.fov = 38.0
	kam.near = 0.05
	# Oyuncunun birinci şahıs eşyası (elde tutulan kâğıt, küp) dünyada kameranın önünde durur: o katman görülmez
	kam.cull_mask &= ~(1 << 18)
	get_tree().root.add_child(kam)
	var acilar := [["on34", Vector3(0.8, 0.3, 1.7)], ["oyuncu", Vector3.INF], ["yan", Vector3(1.6, 0.2, 0.4)]]
	# Atlıda önden ve yakından kamera atın başının/boynunun içine düşüyordu (28o: kadrajın altında beyaz köşeli parçalar,
	# atın başı yakın düzlemde kesik): kamera yana, biraz yukarı ve uzağa
	if _binici(kisi):
		acilar = [["on34", Vector3(1.8, 0.55, 1.2)], ["oyuncu", Vector3.INF], ["yan", Vector3(2.2, 0.35, 0.1)]]
	for i in acilar.size():
		var a: Array = acilar[i]
		if a[1] == Vector3.INF and eski == null:
			continue
		# Kişi yürüyorsa (iç oğlanı eşyayı götürürken) kamera onu her karede izler: bekleme boyunca kayıyor, tutan el
		# ve kâğıt kadrajın dışına düşüyordu (0.99.144, 3yan kareleri). Sahneyi bu çekim durdurduysa kişi kıpırdamaz: açı
		# başına yalnız birkaç kare. Durmuş sahnede de diyalog (HUD, PROCESS_MODE_ALWAYS) ilerliyor; açı başına 270 ms'lik
		# izlemede 3'te konuşma geçip kart elden bırakılıyor, 3yan ve 4oyun açıları çekilmiyordu
		if durdu:
			for f in 3:
				_yerlestir(kam, kisi, a[1], eski)
				kam.current = true
				await get_tree().process_frame
				if not is_instance_valid(kisi):
					break
		else:
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 270:
				_yerlestir(kam, kisi, a[1], eski)
				kam.current = true
				await get_tree().process_frame
				if not is_instance_valid(kisi):
					break
		# Player birinci şahıs eşyalarını başka kamera açıkken kendi katmanına 0,25 sn'de bir taşır
		for f in 2:
			if is_instance_valid(kisi):
				_yerlestir(kam, kisi, a[1], eski)
			await RenderingServer.frame_post_draw
		if not is_instance_valid(kisi) or _tutulan(kisi) != tut0:
			print("YAKINKARE bitti %s (eşya elden çıktı, %d. açıdan sonrası çekilmedi)" % [ad, i + 1])
			break
		var img := vp.get_texture().get_image()
		if img != null and not img.is_empty():
			img.save_png(dir.path_join("%s_%d%s.png" % [ad, i + 1, a[0]]))
	for g in gizli:
		if is_instance_valid(g):
			g.visible = true
	if is_instance_valid(eski):
		eski.current = true
	kam.queue_free()
	if durdu:
		get_tree().paused = false
	# Son olarak yine oyuncunun gerçek karesi (duruş oturmuş, el ve eşya yerinde): oyuncunun asıl gördüğü
	if is_instance_valid(kisi) and _tutulan(kisi) == tut0:
		await get_tree().create_timer(0.3, true, false, true).timeout
		await RenderingServer.frame_post_draw
		var img9 := vp.get_texture().get_image()
		if img9 != null and not img9.is_empty():
			img9.save_png(dir.path_join(ad + "_4oyun.png"))
	_mesgul = false
	queue_free()


## Konuşma karesinde jest oturmuş olsun: durmuş sahnede konuşan kişinin bebeği 30 Hz adımlarla 1,2 sn konuşur gibi
## ilerler, poz kemiklere aktarılır. Test makinesinde (xvfb) ağır sahnede kare ~2,4 sn sürüyor ve Rig'e giden adım
## kısıtlı: 3,5 sn'lik sözde jest yalnız iki karede ilerliyor, ağırlığı 0,33'te kalıyordu; kare de söz bitip kol inerken
## düşüyordu (k22, 43o Fatih: kol dışa savrulmuş görünüyordu). Oyuncu 60 FPS'te jestin oturmuş hâlini görür.
func _konus_otur(kisi: Node3D) -> void:
	var rg = kisi.get("rig")
	if rg == null or not rg.model_kol:
		return
	var mesgul: bool = kisi.get("_busy") == true
	for i in 36:
		rg.update(1.0 / 30.0, true, mesgul)
	var g := kisi.get_node_or_null("GDeri")
	if g != null and g.has_method("poz_aktar"):
		g.poz_aktar()
	print("YAKINKARE konus %s jw=%.2f/%.2f" % [str(kisi.get_meta("spk", kisi.name)), rg.jest_agirlik("r"), rg.jest_agirlik("l")])


## Kameranın bakacağı nokta: göğüs; elde eşya varsa göğüsle eşyanın ortası (tutan el ve kâğıt kadrajın ortasında kalır)
static func _odak(kisi: Node3D) -> Vector3:
	var gogus := kisi.global_position + Vector3.UP * 1.25
	var rg = kisi.get("rig")
	var hn = rg.get("_held") if rg != null else null
	if hn != null and is_instance_valid(hn) and (hn as Node3D).is_inside_tree():
		var e := (hn as Node3D).global_position
		if e.distance_to(gogus) < 1.2:
			return gogus.lerp(e, 0.5)
	return gogus


## Açıya göre kamerayı yerleştirir: o kişinin o anki yönünde ve yerinde (INF: oyuncunun bakış yönünden 1,6 m)
static func _yerlestir(kam: Camera3D, kisi: Node3D, ofs: Vector3, eski: Camera3D) -> void:
	var hedef := _odak(kisi)
	if ofs == Vector3.INF:
		if not is_instance_valid(eski):
			return
		var d: Vector3 = eski.global_position - hedef
		d.y = 0.0
		var bn := _binici(kisi)
		kam.look_at_from_position(hedef + d.normalized() * (2.6 if bn else 1.6) + Vector3.UP * (0.6 if bn else 0.3), hedef, Vector3.UP)
		return
	var gb := kisi.global_basis.orthonormalized()
	var o := gb.x * ofs.x + Vector3.UP * ofs.y + gb.z * ofs.z
	kam.look_at_from_position(hedef + o, hedef, Vector3.UP)


## Atın üstünde mi (Horse.mount: binici atın çocuğu, "ride" pozu)
static func _binici(kisi: Node3D) -> bool:
	var rg = kisi.get("rig")
	return kisi.get_parent() is Horse or (rg != null and rg.activity == "ride")


## Kişinin elindeki eşyanın kimliği (yoksa 0)
static func _tutulan(kisi: Node3D) -> int:
	var rg = kisi.get("rig")
	if rg == null:
		return 0
	var hn = rg.get("_held")
	return (hn as Node).get_instance_id() if hn != null and is_instance_valid(hn) else 0

