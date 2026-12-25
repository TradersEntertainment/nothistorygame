extends Node
## AÇIK DÜNYA · KİŞİ DEĞİŞİMİ (Tolga, Nihat, Hikmet). Oyuncu işini bitirince kamera omzundan geriye çekilip yükselir, kişi
## aşağıda kalır, görüntüyü bulut (kapalı yerde duman) örter; sahne o örtünün içinde değişir; kamera öbür kişinin üstüne iner
## ve gözüne girer. Kapanma 2,3 + açılma 2,4 sn, hazırlığıyla 5 sn; arada yalnız yükleme beklenir. Örtü ve sahne değişimi örtülü geçişindir
## (ortulu_gecis.gd, tur "sis"): kayıt, anket, şema kuralları ve bölümün başlık yazısı aynen çalışır, burası yalnız kamera.
##
## ARAYÜZ   const KISI := preload("res://scripts/acikdunya/kahraman_degis.gd")
##   KISI.gec(hedef, ek) → Node   hedef: sahne yolu ya da bölüm kimliği ("4"). null: süren geçiş var ya da oynatılmaz
##     (otomatik test, çekim, başsız kip: sahne hemen değişir)
##   ek (hepsi isteğe bağlı): yukseklik 24 (m) · geri 5 (m) · govde true (aşağıda kalan kişi görünür) · yazi "" (bulutun içinde) ·
##     isik Color (bulutun rengi) · jump, girdap, degistir, varis, donus: ortulu_gecis.gec'in ekleri (degistir: aynı dünyada
##     yalnız kişi değişir)
## Sinyal: ortuldu · indi (kamera yeni kişinin gözünde) · bitti
## Kamerayı yeni bölüm kendi alırsa (açılış sahnesi) iniş hemen bırakılır. class_name yok: preload ile kullanılır.

signal ortuldu
signal indi
signal bitti

const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const VM_KATMAN := 1 << 18       # oyuncunun elleri (Player.VM_LAYER)
const CIKIS := 2.3               # sn (ortulu_gecis'e "sure" ile verilir); kişinin giydirilmesiyle (0,15–0,3) toplam 5 sn
const INIS := 2.4
const BULUT := [1.30, 0.10, 1.00]      # sn: çıkarken bulut bu anda basar · inerken bu anda çekilir, bu anda bitmiştir

enum Evre { HAZIR, CIKAR, ORTULU, INER, BITTI }

static var _tek: Node

var hedef := ""
var ek := {}
var evre := Evre.HAZIR
var _g: Node
var _kam: Camera3D
var _pl: Player
var _govde: Person
var _hud: Hud
var _bas := Transform3D.IDENTITY
var _ayak := Vector3.ZERO
var _tavan := 24.0
var _t := 0.0
var _fov := 70.0
var _yazi: Label
var _olc := [0.0, 0.0, 0.0]      # ölçüm (ms): çıkış, iniş, en uzun kare


static func suren() -> Node:
	return _tek if is_instance_valid(_tek) else null


static func gec(p_hedef: String, p_ek := {}) -> Node:
	var yol := p_hedef if p_hedef == "" or p_hedef.begins_with("res://") else "res://scenes/chapter%s.tscn" % p_hedef
	var kendi: bool = p_ek.get("degistir") is Callable
	if suren() != null or GECIS.suren() != null or GameState.changing or (yol == "" and not kendi):
		return null
	var agac := Engine.get_main_loop() as SceneTree
	if not GameState._perde_olur():
		if kendi:
			(p_ek["degistir"] as Callable).call()
		else:
			GameState.change_scene(yol, bool(p_ek.get("jump", true)))
		return null
	var k: Node = (load("res://scripts/acikdunya/kahraman_degis.gd") as GDScript).new()
	_tek = k
	k.name = "KahramanDegis"
	k.hedef = yol
	k.ek = p_ek.duplicate()
	agac.root.add_child(k)
	k._basla()
	return k


func _basla() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 200           # oyuncunun kamerası o karede yazıldıktan sonra
	_pl = _bul("player") as Player
	_hud = _bul("hud") as Hud
	if hedef != "":
		GECIS.hazirla(hedef, ek)
	if _pl == null or _pl.camera == null or not _pl.camera.current:
		_cikar()                     # oyuncunun gözünden bakılmıyor (ara sahne): yalnız örtü
		return
	_pl.frozen = true
	_pl.velocity = Vector3.ZERO
	await _govde_kur()
	_kam_kur()
	_cikar()


## Aşağıda kalan kişi: oyuncunun o anki kılığı (ayna ve fotoğraf kipindeki model). Modeli ilk karelerde giydirilir, beklenir
func _govde_kur() -> void:
	if not bool(ek.get("govde", true)):
		return
	_govde = _pl._me_person()
	_govde.set_meta("no_talk", true)
	_govde.set_meta("no_chat", true)
	_pl.get_parent().add_child(_govde)
	_govde.remove_from_group("persons")
	_govde.global_position = _pl.global_position
	_govde.rotation.y = _pl.global_rotation.y + PI
	_govde.visible = false
	var t := Time.get_ticks_msec()
	while _govde.find_child("GDeriModel", true, false) == null and Time.get_ticks_msec() - t < 250:
		await get_tree().process_frame
		if not is_instance_valid(_govde):
			return


func _kam_kur() -> void:
	if not is_instance_valid(_pl) or not _pl.is_inside_tree():
		return
	var ana := _pl.camera
	if _kam == null:
		_kam = Camera3D.new()
		_kam.name = "KisiKamerasi"
		add_child(_kam)
	_fov = ana.fov
	_kam.fov = ana.fov
	_kam.near = ana.near
	_kam.far = maxf(ana.far, 600.0)
	_kam.keep_aspect = ana.keep_aspect
	_kam.attributes = ana.attributes
	_kam.environment = ana.environment
	_kam.cull_mask = ana.cull_mask & ~VM_KATMAN & ~(1 << 19)
	_bas = ana.global_transform.orthonormalized()
	_ayak = _pl.global_position
	_kam.global_transform = _bas
	_kam.current = true
	# Kapalı yerde (oda, tünel, mahzen) kamera tavanın altında kalır: örtü duman olur
	_tavan = float(ek.get("yukseklik", 24.0))
	var q := PhysicsRayQueryParameters3D.create(_bas.origin, _bas.origin + Vector3.UP * (_tavan + 1.0), 1)
	q.exclude = [_pl.get_rid()]
	var r := _pl.get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		_tavan = maxf(0.4, float((r["position"] as Vector3).y) - _bas.origin.y - 0.5)


func kapali_yer() -> bool:
	return _tavan < 7.0


func _cikar() -> void:
	evre = Evre.CIKAR
	_t = 0.0
	if _hud and _kam:
		_hud.visible = false         # hedef yazısı ve işaret aşağıda kalır
	var o := {"tur": "sis", "oyala": "yok", "yuru": false, "eldeki": false, "donus": false, "jump": true, "sure": [CIKIS, INIS]}
	if kapali_yer():
		o["isik"] = Color(0.46, 0.42, 0.37)
	for a: String in ["jump", "girdap", "degistir", "varis", "donus", "isik", "isik_yeni", "dosyalar", "sakla", "ipucu"]:
		if ek.has(a):
			o[a] = ek[a]
	if _yol_yok():
		o["donus"] = false
	_g = GECIS.gec(hedef if hedef != "" else _su_an(), o)
	if _g == null:
		_birak()
		return
	Audio.sfx("whoosh_fly", -13.0, 0.62)
	_g.kapandi.connect(_ortuldu)
	_g.sahne_hazir.connect(_yeni_sahne)
	_g.acildi.connect(_inis_basla)


func _yol_yok() -> bool:
	return hedef == ""


## Aynı dünyada kişi değişimi (degistir): örtülü geçiş bir sahne yolu ister, açılmaz
func _su_an() -> String:
	var sc := get_tree().current_scene
	return sc.scene_file_path if sc != null and sc.scene_file_path != "" else "res://scenes/chapter1.tscn"


# ---------------------------------------------------------------- kamera

## e: 0 gözde, 1 en yukarıda. Önce omzun ardına çekilir (başın içinden yukarı çıkılmaz), sonra yükselir
func _yer_ver(e: float, goz: Transform3D) -> void:
	var one := -goz.basis.z
	one.y = 0.0
	one = one.normalized() if one.length() > 0.01 else Vector3.FORWARD
	var geri := float(ek.get("geri", 5.0)) if not kapali_yer() else 1.6
	var omuz := smoothstep(0.0, 0.10, e)
	var y := _tavan * pow(e, 1.25)
	var p := goz.origin - one * (0.95 * omuz + geri * smoothstep(0.05, 0.9, e)) + Vector3.UP * (0.28 * omuz + y)
	# Aşağıdaki kişiye bakar; yükseldikçe dikleşir
	var bak := goz.origin + Vector3(0, -0.35, 0)
	var u := (bak - p)
	var hedef_b := _bas_bak(u if u.length() > 0.05 else one, one)
	var k := smoothstep(0.0, 0.16, e)
	_kam.global_transform = Transform3D(Basis(goz.basis.get_rotation_quaternion().slerp(hedef_b.get_rotation_quaternion(), k)), p)
	_kam.fov = lerpf(_fov, maxf(_fov, 62.0), smoothstep(0.0, 0.3, e))
	if is_instance_valid(_govde):
		_govde.visible = _kam.global_position.distance_to(goz.origin) > 0.62


## Başlığın kenarı (Hud.fez) gözün önündedir: kamera gökteyken görünmez, göze girerken gelir. visible bölümün durumudur, ellenmez
func _fes(v: float) -> void:
	if is_instance_valid(_hud) and is_instance_valid(_hud.fez):
		var y: Object = _hud.fez.get("_yuzey")      # başlık kendi katmanında çizilir: Hud.fez'in saydamlığı ona geçmez
		if is_instance_valid(y):
			(y as CanvasItem).modulate.a = v


## Bulutun yoğunluğu: örtülü geçişin süresi değişmez (oyuncunun serbest kalması ona bağlı), yalnız eğrisi. Bu düğüm sonra
## çalışır (process_priority 200): aynı karede onun çizdiğinin üstüne yazar. Böylece yükselirken aşağıdaki kişi açık havada görünür
func _sis(v: float) -> void:
	if not is_instance_valid(_g) or _g.evre == _g.Evre.ORTULU:
		return
	var c: Object = _g.get("_c")
	if is_instance_valid(c) and c.has_method("ciz"):
		c.ciz(v, 0.0)


static func _bas_bak(u: Vector3, one: Vector3) -> Basis:
	var z := -u.normalized()
	var x := one.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x).normalized(), z).orthonormalized()


func _process(d: float) -> void:
	if get_tree().paused:
		return
	if evre == Evre.CIKAR or evre == Evre.INER:
		_olc[1 if evre == Evre.INER else 0] += d * 1000.0
		_olc[2] = maxf(_olc[2], d * 1000.0)
	match evre:
		Evre.CIKAR:
			if _kam == null:
				return
			_t += minf(d, 0.1)
			var k := clampf(_t / CIKIS, 0.0, 1.0)
			_yer_ver(pow(k, 1.9), _bas)
			_sis(smoothstep(BULUT[0], CIKIS, _t))
		Evre.INER:
			_in(d)


func _ortuldu() -> void:
	ortuldu.emit()
	evre = Evre.ORTULU
	if String(ek.get("yazi", "")) != "":
		_yaz(String(ek["yazi"]))
	if ek.get("degistir") is Callable:      # sahne kalıyor: eski gövde ve kamera burada kalkar
		if is_instance_valid(_govde):
			_govde.queue_free()
		_govde = null


func _yaz(t: String) -> void:
	var c := CanvasLayer.new()
	c.layer = 121
	add_child(c)
	_yazi = Label.new()
	_yazi.text = t
	_yazi.set_anchors_preset(Control.PRESET_FULL_RECT)
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_yazi.add_theme_font_override("font", load(Hud.FONT_TITLE))
	_yazi.add_theme_font_size_override("font_size", 40)
	_yazi.add_theme_color_override("font_color", Color("fff6e2"))
	_yazi.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.10, 0.75))
	_yazi.add_theme_constant_override("outline_size", 10)
	_yazi.modulate.a = 0.0
	c.add_child(_yazi)
	_yazi.create_tween().tween_property(_yazi, "modulate:a", 1.0, 0.4)


func _yeni_sahne(_sc: Node) -> void:
	_pl = _bul("player") as Player
	_hud = _bul("hud") as Hud
	if _hud:
		_hud.visible = true


## Örtü açılmaya başladı: bölüm kendi kamerasını açtıysa karışılmaz
func _inis_basla() -> void:
	if _yazi:
		_yazi.create_tween().tween_property(_yazi, "modulate:a", 0.0, 0.5)
	if _pl == null or not is_instance_valid(_pl) or not _pl.is_inside_tree():
		_birak()
		return
	var simdi := get_viewport().get_camera_3d()
	if simdi != null and simdi != _pl.camera and simdi != _kam:
		_birak()
		return
	if simdi == _kam:
		_pl.camera.make_current()
	_kam_kur()
	evre = Evre.INER
	_t = 0.0
	_yer_ver(1.0, _bas)
	_fes(0.0)
	Audio.sfx("whoosh_fly", -16.0, 0.5)
	if bool(ek.get("govde", true)):
		_govde = _pl._me_person()
		_govde.set_meta("no_talk", true)
		_govde.set_meta("no_chat", true)
		_pl.get_parent().add_child(_govde)
		_govde.remove_from_group("persons")
		_govde.global_position = _pl.global_position
		_govde.rotation.y = _pl.global_rotation.y + PI


func _in(d: float) -> void:
	if not is_instance_valid(_pl) or not _pl.is_inside_tree() or not is_instance_valid(_kam) or not _kam.current:
		_birak()                     # bölüm kamerayı aldı ya da sahne gitti
		return
	_t += minf(d, 0.1)
	var k := clampf(_t / INIS, 0.0, 1.0)
	# Bölüm bu sırada oyuncuyu döndürebilir, yürütebilir: her karede o anki gözüne inilir
	_bas = _pl.camera.global_transform.orthonormalized()
	_ayak = _pl.global_position
	if is_instance_valid(_govde):
		_govde.global_position = _ayak
		_govde.rotation.y = _pl.global_rotation.y + PI
	_yer_ver(1.0 - smoothstep(0.0, 1.0, k), _bas)
	_sis(1.0 - smoothstep(BULUT[1], BULUT[2], _t))
	_fes(smoothstep(0.86, 1.0, k))
	if k >= 1.0:
		_pl.camera.make_current()
		indi.emit()
		_birak()


func _birak() -> void:
	if evre == Evre.BITTI:
		return
	evre = Evre.BITTI
	if is_instance_valid(_govde):
		_govde.queue_free()
	if is_instance_valid(_kam) and _kam.current and is_instance_valid(_pl) and _pl.is_inside_tree():
		_pl.camera.make_current()
	if is_instance_valid(_hud):
		_hud.visible = true
	_fes(1.0)
	print("KISIDEG %s cikis_ms=%d inis_ms=%d en_uzun_kare_ms=%d" % [hedef.get_file().get_basename(), _olc[0], _olc[1], _olc[2]])
	_tek = null
	bitti.emit()
	queue_free()


func _bul(g: String) -> Node:
	var sc := get_tree().current_scene
	for n in get_tree().get_nodes_in_group(g):
		if not n.is_queued_for_deletion() and (sc == null or sc == n or sc.is_ancestor_of(n)):
			return n
	return null


func _exit_tree() -> void:
	if _tek == self:
		_tek = null
