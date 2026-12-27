extends Node
## DİZE EĞİLME: kişi belden eğilir, iki avucunu kendi dizlerinin üstüne koyar, bekler, doğrulur (saf hâlinde rükû; soluklanan kişi).
## Kur:  DizeEgil.kur(kisi, {ayar}) -> Tween   ·   DizeEgil.saf([kisi, …], {ayar})   hepsi birlikte, küçük gecikmeyle
##       DizeEgil.kiyam([kisi, …])   ayağa kalkar, sonra ellerini önünde bağlar
## Ayar: egim (rad) · in, tut, kalk (sn) · pay (safta kişiden kişiye en çok gecikme, sn) · son (doğrulunca verilecek etkinlik)

const Ik := preload("res://scripts/level/el_ik.gd")
const AYAR := {"egim": 1.35, "in": 0.9, "tut": 1.6, "kalk": 0.8, "pay": 0.3, "son": ""}
const TUT := Vector2(0.35, 0.95)                  # el, eğilmenin bu payları arasında dize varır
const DIZ_ON := 0.09                              # avucun diz ekleminden öne açıklığı (m; kumaşıyla birlikte)
const BILEK_YUK := 0.075                          # bileğin diz ekleminden yüksekliği (m)
const YANA := 0.02                                # parmaklar dizin biraz dışına
const YAKIN := 9.0                                # kameraya bundan yakın kişinin eli dize kesin konur (m; kişi başı ~0,3 ms)
const KOL := Vector3(0.5, 0.0, 0.05)              # uzaktakinin kolu yalnız bu açıyla dize doğru geri gelir (rad; z dışa)
const DIRSEK := -0.2
const BAGLI := "hands_behind"                     # kadro modelinde eller önde, göbeğin üstünde bağlı (GDeri.EL_AKT)
const KALKIS := 0.9                               # oturan önce doğrulur, elleri bu kadar sonra bağlanır (sn)

var kisi: Person
var egim := 1.35


static func saf(kisiler: Array, ayar := {}) -> void:
	var pay: float = ayar.get("pay", AYAR["pay"])
	for k in kisiler:
		if is_instance_valid(k):
			kur(k, ayar.merged({"in": float(ayar.get("in", AYAR["in"])) + randf() * pay}, true))


## Oturandan doğrudan el bağlamaya geçilmez: Rig bacakları yalnız boş etkinlikte açar, kişi bağdaşta kalırdı
static func kiyam(kisiler: Array) -> void:
	for k in kisiler:
		if not is_instance_valid(k):
			continue
		var p := k as Person
		p.set_activity("")
		p.create_tween().tween_callback(func() -> void:
			if p.activity == "" and p.rig and p.rig.lock == 0:
				p.set_activity(BAGLI)).set_delay(KALKIS)


static func kur(p_kisi: Person, p_ayar := {}) -> Tween:
	var a := AYAR.merged(p_ayar, true)
	var rg := p_kisi.rig
	if rg == null:
		return null
	p_kisi.set_activity("")
	rg.lock += 1
	var el := new()
	el.kisi = p_kisi
	el.egim = a["egim"]
	p_kisi.add_child(el)
	var kol := []
	for u: Array in [[rg.arm_r, KOL], [rg.arm_l, KOL * Vector3(1, 1, -1)], [rg.elbow_r, Vector3(DIRSEK, 0, 0)], [rg.elbow_l, Vector3(DIRSEK, 0, 0)]]:
		if u[0] != null:
			kol.append([u[0], (u[1] as Vector3) * Vector3(0, 0, 1), u[1]])
	var tw := p_kisi.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(rg, "bel_egim", float(a["egim"]), float(a["in"]))
	for u: Array in kol:
		tw.parallel().tween_property(u[0], "rotation", u[2], float(a["in"]))
	tw.tween_interval(float(a["tut"]))
	tw.tween_property(rg, "bel_egim", 0.0, float(a["kalk"]))
	for u: Array in kol:
		tw.parallel().tween_property(u[0], "rotation", u[1], float(a["kalk"]))
	tw.tween_callback(func() -> void:
		rg.lock = maxi(0, rg.lock - 1)
		if a["son"] != "":
			p_kisi.set_activity(a["son"])
		el.queue_free())
	return tw


## Derinin son yazımından sonra, çizimden hemen önce (başsızda bir sonraki karenin başı)
func _process(_dt: float) -> void:
	var s: Signal = get_tree().process_frame if DisplayServer.get_name() == "headless" else RenderingServer.frame_pre_draw
	if not s.is_connected(_eller):
		s.connect(_eller, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	for s: Signal in [get_tree().process_frame, RenderingServer.frame_pre_draw]:
		if s.is_connected(_eller):
			s.disconnect(_eller)


func _eller() -> void:
	if not is_inside_tree() or not is_instance_valid(kisi) or not kisi.is_visible_in_tree():
		return
	var w := smoothstep(TUT.x, TUT.y, kisi.rig.bel_egim / egim)
	var kam := get_viewport().get_camera_3d()
	if w <= 0.0 or (kam and kam.global_position.distance_to(kisi.global_position) > YAKIN):
		return
	var gd := kisi.get_node_or_null("GDeri")
	var on := kisi.global_basis.z.normalized()
	var sag := kisi.global_basis.x.normalized()
	var olc := kisi.scale.y
	var son := {}
	for y: String in ["r", "l"]:
		var k := Ik.kol(gd, y)
		if k.is_empty():
			return
		var yan := signf((Ik.omuz(k) - kisi.global_position).dot(sag))
		var diz := _diz(gd, sag * yan)
		if diz == Vector3.INF:
			return
		var f := (Vector3.DOWN + sag * yan * 0.12 - on * 0.12).normalized()
		var n := (-on - f * (-on).dot(f)).normalized()
		Ik.uygula(k, diz + (on * DIZ_ON + Vector3.UP * BILEK_YUK + sag * yan * YANA) * olc, (sag * yan - on * 0.4).normalized(), f,
				n.cross(f) if yan > 0.0 else f.cross(n), w)
		son = k
	Ik.bitir(son)


## `yon` tarafındaki dizin dünya yeri
func _diz(gd: Node, yon: Vector3) -> Vector3:
	var en := -INF
	var yer := Vector3.INF
	for z: Dictionary in gd._zincir:
		if z["tur"] == "bacak":
			var d: Vector3 = gd.skel.global_transform * gd.skel.get_bone_global_pose(z["kem"][1]).origin
			if d.dot(yon) > en:
				en = d.dot(yon)
				yer = d
	return yer
