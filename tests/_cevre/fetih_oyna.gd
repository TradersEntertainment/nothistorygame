extends Node
## Bölümü ilk kez oynayan biri gibi gerçek tuşlarla oynar ve sıralı kare alır (ışınlanmaz). kapak.sh içinden:
##   --bekle=1 --kodbekle=9999 --kod='load("res://tests/_cevre/fetih_oyna.gd").new().basla(ch, pl, "senaryo.gd", "kare klasörü")'
## Senaryo: "extends RefCounted\nfunc k(o, ch, pl): await …". Günlükte "FO" satırları: süre, evre, yer, hedef, söz.
var ch: Node
var pl: Player
var yer := ""
var n := 0
var gec := true          # açık repliği geçer
var film := 0.0          # > 0: bu kadar sn'de bir kendiliğinden kare
var film_ad := "f"
var t := 0.0
var ek := Callable()     # günlüğe eklenecek bilgi
var _ft := 0.0
var _gt := 0.0
var _yt := 0.0
var _hedef := ""
var _soz := ""
var _cekiyor := false


func basla(c: Node, p: Node, senaryo: String, klasor: String) -> void:
	ch = c
	pl = p
	yer = klasor
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(yer)
	c.get_tree().root.add_child(self)
	c.get_tree().process_frame.connect(_gec_adim)
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(senaryo)
	if g.reload() != OK:
		print("FO SENARYO BOZUK")
		get_tree().quit()
		return
	await g.new().k(self, ch, pl)
	print("FO BITTI %.0f sn" % t)
	get_tree().quit()


var gec_sn := 1.8        # replik en az bu kadar ekranda kalır, sonra geçilir
var _gec_yazi := ""
var _gec_bas := false


## Repliği geçer. Basış karenin en başında olmalı: hud `await process_frame` ile yoklar, _process içindeki basışı görmüyordu
func _gec_adim() -> void:
	if _gec_bas:
		_gec_bas = false
		_gec_tusu(false)
		return
	var h := hud()
	if not gec or h == null or not h.get("line_open") or get_tree().paused:
		_gt = 0.0
		return
	var y := str(h.get("_sub_text").text)
	if y != _gec_yazi:
		_gec_yazi = y
		_gt = 0.0
	_gt += get_process_delta_time()
	if _gt > gec_sn * Engine.time_scale:
		_gt -= 0.25
		_gec_bas = true
		_gec_tusu(true)


## Yük altında Dummy ses sürücüsü ağırlaşıyor (4,8 sn'lik söz 76 sn "çalıyor" görünüyordu): sesin kendi boyu dolunca kesilir,
## böylece filmde ölçülen süre oyuncununkidir
var _ses_ak: AudioStream = null
var _ses_t := 0.0
func _ses_sinir(h: Node, d: float) -> void:
	var v := h.get("_voice") as AudioStreamPlayer if h else null
	if v == null or not v.playing or v.stream == null or get_tree().paused:
		if v == null or not v.playing:
			_ses_ak = null
		return
	if v.stream != _ses_ak:
		_ses_ak = v.stream
		_ses_t = 0.0
	_ses_t += d
	if _ses_t > v.stream.get_length() / maxf(v.pitch_scale, 0.1) + 0.3:
		print("FO ses kesildi: %.1f sn'lik söz %.1f yerinde" % [v.stream.get_length(), v.get_playback_position()])
		v.stop()
		_ses_ak = null


func hud() -> Node:
	return ch.get("hud") if is_instance_valid(ch) else null


func _process(d: float) -> void:
	if not is_instance_valid(pl) or not is_instance_valid(ch) or not pl.is_inside_tree():
		return
	t += d
	var h := hud()
	_ses_sinir(h, d)
	_yt += d
	var hd := str(h.get("_hedef_ham")) if h else ""
	var sz := ""
	if h and h.get("_sub_box") and h.get("_sub_box").visible:
		sz = str(h.get("_sub_text").text).left(46)
	if _yt > 2.0 or hd != _hedef or (sz != "" and sz != _soz):
		_yt = 0.0
		_hedef = hd
		_soz = sz
		var v := h.get("_voice") as AudioStreamPlayer if h else null      # ses gerçekten ilerliyor mu (yük altında Dummy sürücü ağırlaşıyor)
		var ss := " ses=%.1f/%.1f" % [v.get_playback_position(), v.stream.get_length()] if v and v.playing and v.stream else ""
		print("FO %.1f faz=%s yer=%s donuk=%s istem='%s' hedef='%s' soz='%s'%s%s" % [t, ch.get("phase"), pl.global_position.snapped(Vector3.ONE * 0.1), pl.frozen,
			h.prompt_text() if h else "", hd.replace("\n", " / "), sz.replace("\n", " "), ss, " " + str(ek.call()) if ek.is_valid() else ""])
	if film > 0.0:
		_ft += d
		if _ft >= film and not _cekiyor:
			_ft = 0.0
			kare(film_ad)


func bekle(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func kadar(f: Callable, en := 60.0) -> bool:
	var u := 0.0
	while u < en:
		if f.call():
			return true
		await get_tree().process_frame
		u += get_process_delta_time()
	print("FO KADAR DOLDU ", en)
	return false


func evre(ad: Variant, en := 90.0) -> bool:
	var oldu: bool = await kadar(func() -> bool: return (str(ch.get("phase")) in ad) if ad is Array else str(ch.get("phase")) == ad, en)
	if not oldu and en >= 20.0:      # ortak kuyruğu boşuna tutma: evre gelmiyorsa oyuncu da takılmıştır
		print("FO TAKILDI beklenen=%s evre=%s" % [ad, ch.get("phase")])
		await kare("takildi")
		get_tree().quit()
	return oldu


## Tuşla yürür (duvardan geçmez). Varınca true; takılırsa ya da süre dolarsa false
func git(hd: Variant, sure := 25.0, kos := true, yakin := 0.6) -> bool:
	var u := 0.0
	var tak := 0.0
	var son := pl.global_position
	while u < sure:
		var h: Vector3 = hd.call() if hd is Callable else hd
		if Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length() < yakin:
			break
		pl.face(Vector3(h.x, pl.global_position.y + 1.55, h.z))
		Input.action_press("move_forward")
		if kos:
			Input.action_press("sprint")
		await get_tree().process_frame
		var dt := get_process_delta_time()
		u += dt
		tak = tak + dt if pl.global_position.distance_to(son) < 0.3 * dt else 0.0
		son = pl.global_position
		if tak > 2.5:
			print("FO TAKILDI %s -> %s donuk=%s" % [pl.global_position, h, pl.frozen])
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var s: Vector3 = hd.call() if hd is Callable else hd
	return Vector2(s.x - pl.global_position.x, s.z - pl.global_position.z).length() < yakin + 0.2


func bas(ad: String, s := 0.12) -> void:
	# Yalnız olayla basılır: action_press ile aynı karede bekleyen arayüz (seçim kutusu) basışı "yeni" görmüyordu
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(s, false).timeout
	var e2 := InputEventAction.new()
	e2.action = ad
	e2.pressed = false
	Input.parse_input_event(e2)


## Bakışı fare gibi yumuşak çevirir
func bak(p: Vector3, s := 0.5) -> void:
	var u := 0.0
	while u < s:
		var c := pl.camera.global_position
		var d := p - c
		var k := minf(1.0, get_process_delta_time() / maxf(s - u, 0.02))
		pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), k)
		pl.camera.rotation.x = lerpf(pl.camera.rotation.x, atan2(d.y, Vector2(d.x, d.z).length()), k)
		await get_tree().process_frame
		u += get_process_delta_time()


func kare(ad: String) -> void:
	_cekiyor = true
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	n += 1
	im.save_jpg(yer.path_join("%03d_%s_%s_%03d.jpg" % [n, ad, ch.get("phase") if is_instance_valid(ch) else "", int(t)]), 0.88)
	_cekiyor = false


func seri(ad: String, adet: int, ara: float) -> void:
	for i in adet:
		await kare("%s%d" % [ad, i])
		await bekle(ara)


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
